#!/usr/bin/env python3
"""Prepares the screens in design.json for a Figma file: see README.md here.

  python3 tool/figma/to_figma.py pending           pictures still to upload
  python3 tool/figma/to_figma.py upload URL_FILE   upload them to these URLs
  python3 tool/figma/to_figma.py pack              write screendata.svg
"""
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
DESIGN = HERE / 'design.json'
PICTURES = HERE / 'pictures'
# Picture name -> its image in the Figma file it was uploaded to.
HASHES = HERE / 'hashes.json'
PACKED = HERE / 'screendata.svg'
# Pictures are sent nowhere else.
UPLOADS = 'https://mcp.figma.com/mcp/upload/'


def layers(design):
    """Every layer of every screen."""
    stack = [node for screen in design['screens'] for node in screen['c']]
    while stack:
        node = stack.pop()
        yield node
        stack.extend(node.get('c', []))


def used(design):
    return sorted({n['src'] for n in layers(design) if n['t'] == 'image'})


def pending(design, hashes):
    return [name for name in used(design) if name not in hashes]


def upload(design, hashes, url_file):
    urls = Path(url_file).read_text().split()
    if not all(url.startswith(UPLOADS) for url in urls):
        sys.exit(f'Every URL must start with {UPLOADS}')

    def send(pair):
        name, url = pair
        run = subprocess.run(
            ['curl', '-sS', '-m', '120', '-X', 'POST', '-F',
             f'file=@{PICTURES / name};type=image/png', url],
            capture_output=True,
            text=True,
        )
        try:
            return name, json.loads(run.stdout), run.stdout
        except ValueError:
            return name, {}, run.stdout + run.stderr

    with ThreadPoolExecutor(6) as pool:
        for name, reply, raw in pool.map(send, zip(pending(design, hashes), urls)):
            if reply.get('success'):
                hashes[name] = reply['imageHash']
            else:
                print(f'{name} failed: {raw[:200]}')
    HASHES.write_text(json.dumps(hashes, indent=1, sort_keys=True))
    print(f'{len(pending(design, hashes))} pictures left to upload')


def icon_outlines(names):
    """SVG paths of Material icons in a 24 x 24 box, from Flutter's font."""
    try:
        from fontTools.pens.svgPathPen import SVGPathPen
        from fontTools.pens.transformPen import TransformPen
        from fontTools.ttLib import TTFont
    except ImportError:
        sys.exit('Needs fontTools: pip install fonttools')
    root = os.environ.get('FLUTTER_ROOT')
    if not root:
        flutter = shutil.which('flutter')
        if not flutter:
            sys.exit('Set FLUTTER_ROOT or put flutter on the PATH')
        root = Path(flutter).resolve().parent.parent
    root = Path(root)
    source = (root / 'packages/flutter/lib/src/material/icons.dart').read_text()
    font = TTFont(
        root / 'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    )
    scale = 24 / font['head'].unitsPerEm
    ascent = font['hhea'].ascent
    cmap = font.getBestCmap()
    glyphs = font.getGlyphSet()
    outlines = {}
    for name in names:
        found = re.search(
            rf'static const IconData {name} = IconData\(\s*(0x[0-9a-f]+)', source
        )
        if not found:
            sys.exit(f'No Material icon called {name}')
        pen = SVGPathPen(glyphs, lambda v: f'{v:.2f}'.rstrip('0').rstrip('.'))
        # Fonts count upwards from the baseline, SVG downwards from the top.
        flip = (scale, 0, 0, -scale, 0, ascent * scale)
        glyphs[cmap[int(found.group(1), 16)]].draw(TransformPen(pen, flip))
        outlines[name] = pen.getCommands()
    return outlines


def ascii_json(value):
    """JSON without a space or non-ASCII letter, so that an SVG text keeps it
    exactly."""
    text = json.dumps(value, ensure_ascii=True, separators=(',', ':'))
    for char in ' <>&':
        text = text.replace(char, f'\\u{ord(char):04x}')
    return text


def pack(design, hashes):
    left = pending(design, hashes)
    if left:
        sys.exit(f'{len(left)} pictures are not uploaded yet')
    for node in layers(design):
        if node['t'] == 'image':
            node['src'] = hashes[node['src']]
    icons = sorted({n['n'] for n in layers(design) if n['t'] == 'icon'})
    items = [{'icons': icon_outlines(icons)}, *design['screens']]
    texts = ''.join(
        f'<text x="0" y="{i * 6 + 5}" font-family="Nunito" font-size="1" '
        f'fill="#000000">{ascii_json(item)}</text>'
        for i, item in enumerate(items)
    )
    PACKED.write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" width="100" '
        f'height="{len(items) * 6 + 10}">{texts}</svg>'
    )
    print(f'{PACKED}: {len(design["screens"])} screens, '
          f'{PACKED.stat().st_size // 1024} KB')


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else None
    if (command, len(sys.argv)) not in (('pending', 2), ('upload', 3), ('pack', 2)):
        sys.exit(__doc__)
    design = json.loads(DESIGN.read_text())
    # No pictures at all: a design.json from before they were exported.
    names = used(design)
    if not names or not all((PICTURES / name).is_file() for name in names):
        sys.exit('Run first: flutter test tool/export_screens_test.dart')
    hashes = json.loads(HASHES.read_text()) if HASHES.exists() else {}
    if command == 'pending':
        print(f'{len(pending(design, hashes))} of {len(used(design))} '
              'pictures to upload')
    elif command == 'upload':
        upload(design, hashes, sys.argv[2])
    else:
        pack(design, hashes)


if __name__ == '__main__':
    main()
