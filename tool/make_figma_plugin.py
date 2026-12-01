#!/usr/bin/env python3
"""Packs the exported screens into a Figma development plugin and SVG files.

  flutter test tool/export_screens_test.dart   # refreshes tool/figma/design.json
  python3 tool/make_figma_plugin.py
  node tool/figma/smoke_test.js                # checks the plugin without Figma
"""
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape, quoteattr

ROOT = Path(__file__).resolve().parent.parent
PLUGIN = ROOT / 'figma_plugin'
SVG = ROOT / 'docs' / 'figma_svg'

MANIFEST = {
    'name': 'Үгийн Баатар — дизайн үүсгэгч',
    'id': 'ugiin-baatar-design-builder',
    'api': '1.0.0',
    'main': 'code.js',
    'editorType': ['figma'],
    'documentAccess': 'dynamic-page',
    'networkAccess': {'allowedDomains': ['none']},
}


def split(hex_color):
    return hex_color[:7], int(hex_color[7:], 16) / 255 if len(hex_color) == 9 else 1


def paint(attribute, hex_color):
    color, alpha = split(hex_color)
    extra = f' {attribute}-opacity="{alpha:.3f}"' if alpha < 1 else ''
    return f'{attribute}="{color}"{extra}'


ICONS = {}


def read_icons(runtime):
    block = runtime[runtime.index('const ICONS = {'):runtime.index('};', runtime.index('const ICONS = {'))]
    for line in block.splitlines()[1:]:
        name, _, value = line.strip().rstrip(',').partition(': ')
        if value:
            ICONS[name] = value.strip("'")


def placed(body, view_box, x, y, w, h):
    """A drawing as a transformed group: importers differ on nested <svg>."""
    left, top, width, height = (float(v) for v in view_box.split())
    scale = min(w / width, h / height)
    dx = x + (w - width * scale) / 2 - left * scale
    dy = y + (h - height * scale) / 2 - top * scale
    return f'<g transform="translate({dx:.3f} {dy:.3f}) scale({scale:.5f})">{body}</g>'


def styled(row, offset, runs):
    """The row's text with the runs that fall on it as nested spans."""
    out, at = [], 0
    for run in sorted(runs, key=lambda r: r['start']):
        start = max(run['start'] - offset, at)
        end = min(run['end'] - offset, len(row))
        if start >= end:
            continue
        underline = ' text-decoration="underline"' if run['underline'] else ''
        out.append(escape(row[at:start]))
        out.append(f'<tspan {paint("fill", run["fill"])} font-weight="{run["weight"]}"{underline}>{escape(row[start:end])}</tspan>')
        at = end
    out.append(escape(row[at:]))
    return ''.join(out)


def element(layer, art, defs):
    t = layer['t']
    x, y, w, h = layer['x'], layer['y'], layer['w'], layer['h']
    if t in ('frame', 'rect'):
        attrs = ''
        if 'grad' in layer:
            gid = f'g{len(defs)}'
            stops = ''.join(f'<stop offset="{p}" {paint("stop-color", c).replace("stop-color-opacity", "stop-opacity")}/>'
                            for p, c in layer['grad'])
            defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">{stops}</linearGradient>')
            attrs = f'fill="url(#{gid})"'
        elif 'fill' in layer:
            attrs = paint('fill', layer['fill'])
        r = layer.get('r', 0)
        shape = ''
        if attrs:
            shape = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" {attrs}/>'
        inner = ''.join(element(c, art, defs) for c in layer.get('c', []))
        if 'stroke' in layer:
            s = layer['sw']
            inner += (f'<rect x="{x + s / 2}" y="{y + s / 2}" width="{max(w - s, 0)}" height="{max(h - s, 0)}" '
                      f'rx="{max(r - s / 2, 0)}" fill="none" {paint("stroke", layer["stroke"])} stroke-width="{s}"/>')
        opacity = f' opacity="{layer["opacity"]}"' if 'opacity' in layer else ''
        clip = ''
        if layer.get('clip'):
            cid = f'c{len(defs)}'
            defs.append(f'<clipPath id="{cid}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/></clipPath>')
            clip = f' clip-path="url(#{cid})"'
        return f'<g id={quoteattr(layer["n"])}{opacity}{clip}>{shape}{inner}</g>'
    if t == 'text':
        rows = layer.get('rows', [layer['n']])
        centred = layer['align'] == 'center' or 'rows' not in layer
        tx = x + w / 2 if centred else x
        top = y + h / 2 - len(rows) * layer['line'] / 2
        lines, offset = [], 0
        for i, row in enumerate(rows):
            baseline = top + i * layer['line'] + layer['line'] / 2 + layer['size'] * 0.36
            lines.append(f'<tspan x="{tx:.2f}" y="{baseline:.2f}">{styled(row, offset, layer.get("runs", []))}</tspan>')
            offset += len(row) + 1
        anchor = ' text-anchor="middle"' if centred else ''
        return (f'<text xml:space="preserve" font-family="Roboto" font-size="{layer["size"]}" '
                f'font-weight="{layer["weight"]}" {paint("fill", layer["fill"])}{anchor}>{"".join(lines)}</text>')
    if t == 'art':
        svg = art[layer['art']]
        view_box = re.search(r'viewBox="([^"]+)"', svg)[1]
        body = svg[svg.index('>') + 1:svg.rindex('</svg>')]
        return placed(body, view_box, x, y, w, h)
    if t == 'icon':
        return placed(f'<path {paint("fill", layer["fill"])} d="{ICONS[layer["n"]]}"/>',
                      '0 0 24 24', x, y, w, h)
    raise ValueError(t)


def main():
    design = json.loads((ROOT / 'tool' / 'figma' / 'design.json').read_text(encoding='utf-8'))
    runtime = (ROOT / 'tool' / 'figma' / 'runtime.js').read_text(encoding='utf-8')
    PLUGIN.mkdir(exist_ok=True)
    (PLUGIN / 'manifest.json').write_text(
        json.dumps(MANIFEST, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    # Importers differ on #RRGGBBAA, so write transparency as an opacity.
    design['art'] = [
        re.sub(r'(fill|stroke)="(#[0-9A-Fa-f]{8})"', lambda m: paint(m[1], m[2]), svg)
        for svg in design['art']
    ]
    data = json.dumps(design, ensure_ascii=False, separators=(',', ':'))
    (PLUGIN / 'code.js').write_text(
        '// Generated by tool/make_figma_plugin.py. Do not edit.\n'
        f'const DESIGN = {data};\n\n{runtime}', encoding='utf-8')

    read_icons(runtime)
    width, height = design['width'], design['height']
    for screen in design['screens']:
        defs = []
        body = ''.join(element(layer, design['art'], defs) for layer in screen['c'])
        folder = SVG / screen['theme']
        folder.mkdir(parents=True, exist_ok=True)
        (folder / f'{screen["id"]}.svg').write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:g}" height="{height:g}" viewBox="0 0 {width:g} {height:g}">'
            f'<defs>{"".join(defs)}</defs><rect width="{width:g}" height="{height:g}" {paint("fill", screen["fill"])}/>'
            f'{body}</svg>\n', encoding='utf-8')
    print(f'{len(design["screens"])} screens → {PLUGIN.name}/ and {SVG.relative_to(ROOT)}/')


if __name__ == '__main__':
    main()
