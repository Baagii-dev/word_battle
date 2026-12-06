#!/usr/bin/env python3
"""Makes the bare painted hero and the worn layers the game stacks on him.

    python tool/place_worn.py [ids...] [--preview out.png]

Sources, in tool/art/ (generated pictures, one pose):

* hero_bare.png: the hero in a plain grey tunic and felt boots, empty hands.
* hero_deel.png: the same picture wearing the blue deel.
* hero_geared.png: the fully geared hero (fur hat, bow, armour, sabre), a
  separate painting in nearly the same pose, smaller in its frame.
* hero_boots.png: the pair of leather boots, cut out of a painting of him.

Every output is one frame, FRAME (930 x 2180): the bare hero scaled to 930
wide, feet at the bottom, TOP transparent rows above his head so tall hats
fit. assets/images/hero_base.png is the bare hero; assets/images/worn_<id>.png
is transparent but for the item (lib/ui/battle_hero.dart stacks them;
wornPaintings lists them). All coordinates below are pixels of that frame.

* deel: what hero_deel.png changed (tool/extract_worn.py).
* cap, bow: what hero_geared.png changed, inside boxes.
* mail: the deel with hero_geared.png's armour over it.
* boots: each boot of hero_boots.png fitted over a felt boot.
* PLACES: items no painting has on him are their item picture
  (assets/images/item_<id>.png), scaled and placed; the sword and the
  axe go in his right fist, which is drawn again over the grip.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

from extract_worn import extract

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / 'tool' / 'art'
IMAGES = ROOT / 'assets' / 'images'
FRAME = (930, 2180)
TOP = 180

# How each source sits on hero_bare.png (in its own pixels): scale, then
# offset. Found by matching the face.
REGISTER = {
    'hero_bare': (1, 0, 0),
    'hero_deel': (1.005, -2, -2),
    'hero_geared': (1.5025, -386, -22),
}

# id: boxes (left, top, right, bottom) to compare the painting and the bare
# hero in, and whether the item is behind the body.
CUT = {
    'deel': dict(source='hero_deel', boxes=[(0, 470, 930, 1765)], max_share=0.9),
    'cap': dict(source='hero_geared', boxes=[(330, 150, 690, 415)]),
    'bow': dict(source='hero_geared', boxes=[(120, 150, 350, 640)], behind=True),
}

# The armour, from hero_geared.png: shoulders to its lower edge, but not his
# right arm (on the left of the picture), which holds the sabre out.
ARMOUR = [(300, 520), (640, 520), (900, 700), (900, 1340), (330, 1340),
          (330, 820), (150, 820), (150, 640)]
# Where the belt is: below it, the armour's skirt.
SKIRT_TOP = 1150

# Felt boots in hero_bare.png (left, top, right, bottom) and the leather boot
# drawn over each, as a box in hero_boots.png. The leather boot is a little
# bigger, so no felt shows.
BOOTS = [
    dict(src=(0, 0, 300, 305), to=(176, 1738, 432, 2180)),
    dict(src=(300, 0, 639, 305), to=(562, 1733, 902, 2128)),
]
# Where the felt boots start, below the trousers.
FELT_TOP = 1755

# id: its pieces. Each is an outline in the item picture's pixels (`poly`,
# all of it if left out), maybe mirrored, scaled by `scale` so that the item
# point `at` lands on the hero point `to`.
HELMET = [(285, 40), (740, 40), (740, 560), (835, 560), (845, 910), (540, 910),
          (540, 582), (285, 582)]
PLACES = {
    # Mirrored, its lamellar guard falls over the hair at the back of the
    # head; the brim sits above the brows.
    'helmet': [dict(poly=HELMET, mirror=True, scale=0.55, at=(507, 578), to=(500, 330))],
    'amulet': [dict(mirror=False, scale=0.16, at=(512, 512), to=(510, 720))],
    'snuff': [dict(mirror=False, scale=0.19, at=(512, 512), to=(600, 1170))],
    # Weapons in his right hand (the left of the picture): the grip goes
    # through his fist, which is drawn again over it (HAND).
    # The sabre, turned over, points down and forward like hero.png's.
    'sword': [dict(mirror=False, rotate=180, scale=0.7, at=(735, 710), to=(222, 1228), grip=True)],
    # The axe hangs head down, its blade forward, held near the end.
    'axe': [dict(mirror=False, flip=True, rotate=-12, scale=0.62, at=(232, 790), to=(222, 1228),
                 grip=True)],
}
# His right fist in hero_bare.png (left, top, right, bottom).
HAND = (150, 1140, 300, 1310)


def frame(name):
    """A source picture in FRAME."""
    im = Image.open(ART / f'{name}.png').convert('RGBA')
    s, dx, dy = REGISTER[name]
    k = s * FRAME[0] / Image.open(ART / 'hero_bare.png').width
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new('RGBA', FRAME, (0, 0, 0, 0))
    out.paste(im, (round(dx * k / s), round(dy * k / s) + TOP), im)
    return out


def cut(item_id, base):
    spec = CUT[item_id]
    layer, _ = extract(base, frame(spec['source']), boxes=spec['boxes'],
                       max_share=spec.get('max_share', 0.6), behind=spec.get('behind', False))
    return layer


def armour(deel):
    """The deel with the armour (and its sash and right hand) over it."""
    keep = Image.new('L', FRAME, 0)
    ImageDraw.Draw(keep).polygon(ARMOUR, fill=255)
    geared = frame('hero_geared')
    a = np.asarray(geared).copy()
    # Below the belt the armour hangs over the robe: there only the plates
    # are kept, so hero_geared.png's robe does not end in a line across
    # the deel's.
    f = a.astype(np.float32)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    robe = (b > r + 35) & (b > g + 10) | (r > 150) & (g > 110) & (b < g - 25)
    hy = np.indices(robe.shape)[0]
    plates = ~(robe & (hy > SKIRT_TOP))
    plates = ndi.binary_opening(plates, np.ones((5, 5))) | (hy <= SKIRT_TOP)
    keep = np.asarray(keep).astype(np.float32) * plates
    soft = ndi.gaussian_filter(keep, 1.5)
    a[..., 3] = (a[..., 3] * soft / 255).astype(np.uint8)
    out = deel.copy()
    out.alpha_composite(Image.fromarray(a, 'RGBA'))
    return out


def stretch(boot, felt):
    """[boot] (RGBA array) with every row widened to cover [felt] (a mask)
    too: the felt boots are bulkier than the leather ones."""
    out = boot.copy()
    cover = boot[..., 3] > 128
    for y in np.flatnonzero(felt.any(1) & cover.any(1)):
        have = np.flatnonzero(cover[y])
        need = np.flatnonzero(felt[y])
        l0, r0 = have[0], have[-1]
        l1, r1 = min(l0, need[0] - 2), max(r0, need[-1] + 2)
        if (l1, r1) == (l0, r0) or r0 - l0 < 4:
            continue
        x = np.arange(l1, r1 + 1)
        src = l0 + (x - l1) * (r0 - l0) / (r1 - l1)
        for c in range(4):
            out[y, l1:r1 + 1, c] = np.interp(src, np.arange(boot.shape[1]), boot[y, :, c])
    return out


def boots(base):
    pair = Image.open(ART / 'hero_boots.png').convert('RGBA')
    felt = np.asarray(base)[..., 3] > 100
    layer = Image.new('RGBA', FRAME, (0, 0, 0, 0))
    for boot in BOOTS:
        im = pair.crop(boot['src'])
        im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox())
        left, top, right, bottom = boot['to']
        im = im.resize((right - left, bottom - top), Image.LANCZOS)
        stamp = Image.new('RGBA', FRAME, (0, 0, 0, 0))
        stamp.paste(im, (left, top), im)
        mine = np.zeros(felt.shape, bool)
        mine[FELT_TOP:, left - 40:right + 40] = True
        stamp = stretch(np.asarray(stamp).astype(np.float32), felt & mine)
        layer.alpha_composite(Image.fromarray(stamp.astype(np.uint8), 'RGBA'))
    return layer


def place(item_id, base):
    item = Image.open(IMAGES / f'item_{item_id}.png').convert('RGBA')
    layer = Image.new('RGBA', FRAME, (0, 0, 0, 0))
    for part in PLACES[item_id]:
        im = item
        if 'poly' in part:
            keep = Image.new('L', im.size, 0)
            ImageDraw.Draw(keep).polygon(part['poly'], fill=255)
            a = np.asarray(im).copy()
            a[..., 3] = np.minimum(a[..., 3], np.asarray(keep))
            im = Image.fromarray(a, 'RGBA')
        ax, ay = part['at']
        if part['mirror']:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
            ax = im.width - 1 - ax
        if part.get('flip'):
            im = im.transpose(Image.FLIP_TOP_BOTTOM)
            ay = im.height - 1 - ay
        if part.get('rotate'):
            # Counterclockwise about the centre, grown to fit.
            t = np.radians(part['rotate'])
            cx, cy = im.width / 2, im.height / 2
            im = im.rotate(part['rotate'], Image.BICUBIC, expand=True)
            ax, ay = (im.width / 2 + (ax - cx) * np.cos(t) + (ay - cy) * np.sin(t),
                      im.height / 2 - (ax - cx) * np.sin(t) + (ay - cy) * np.cos(t))
        s = part['scale']
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        tx, ty = part['to']
        # paste() clips at the edges; alpha_composite() needs it inside.
        stamp = Image.new('RGBA', FRAME, (0, 0, 0, 0))
        stamp.paste(im, (round(tx - ax * s), round(ty - ay * s)), im)
        layer.alpha_composite(stamp)
        if part.get('grip'):
            layer.alpha_composite(fist(base))
    return layer


def fist(base):
    """The bare hero's right hand alone: its skin, softened at the edge."""
    a = np.asarray(base).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    skin = (a[..., 3] > 200) & (r > 110) & (r > g + 12) & (g > b) & (r - b > 40)
    left, top, right, bottom = HAND
    box = np.zeros(skin.shape, bool)
    box[top:bottom, left:right] = True
    skin = ndi.binary_fill_holes(ndi.binary_closing(skin & box, np.ones((5, 5)))) & box
    lab, count = ndi.label(skin)
    if count:
        areas = ndi.sum(skin, lab, range(1, count + 1))
        skin = lab == 1 + int(np.argmax(areas))
    alpha = ndi.gaussian_filter(skin.astype(np.float32), 1) * a[..., 3] / 255
    return Image.fromarray(np.dstack([a[..., :3], alpha * 255]).astype(np.uint8), 'RGBA')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('ids', nargs='*', default=[*CUT, 'mail', 'boots', *PLACES])
    ap.add_argument('--preview')
    args = ap.parse_args()
    base = frame('hero_bare')
    base.save(IMAGES / 'hero_base.png', optimize=True)
    shots = []
    for item_id in args.ids:
        if item_id == 'mail':
            layer = armour(cut('deel', base))
        elif item_id == 'boots':
            layer = boots(base)
        elif item_id in CUT:
            layer = cut(item_id, base)
        else:
            layer = place(item_id, base)
        layer.save(IMAGES / f'worn_{item_id}.png', optimize=True)
        if args.preview:
            shot = Image.new('RGBA', FRAME, (40, 48, 60, 255))
            shot.alpha_composite(base)
            shot.alpha_composite(layer)
            shots.append(shot.resize((FRAME[0] // 3, FRAME[1] // 3)))
    if args.preview and shots:
        sheet = Image.new('RGBA', (sum(s.width for s in shots), shots[0].height))
        x = 0
        for s in shots:
            sheet.paste(s, (x, 0))
            x += s.width
        sheet.save(args.preview)


if __name__ == '__main__':
    main()
