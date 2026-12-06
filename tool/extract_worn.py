#!/usr/bin/env python3
"""Cuts one worn item out of a painting of the hero, as a layer for the game.

Give it the bare hero (assets/images/hero_base.png) and the same picture
edited so the hero wears one item. Whatever changed is the item: it is kept,
everything else is made transparent, in the base's frame, so the game can
stack the layers on the bare hero (lib/ui/battle_hero.dart, wornPaintings).

    python tool/extract_worn.py assets/images/worn_cap.png \
        assets/images/hero_base.png path/to/hero_with_cap.png

A picture of another size is scaled to the base's width with the feet on
its bottom edge. --box keeps only changes inside a box, to take one item out
of a picture that has several (the fully geared assets/images/hero.png).

The edit must keep the hero where he is. If most of the figure changed, the
editor redrew him and the layer will not line up: the script says so and
writes nothing.
"""
import argparse
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def fit(worn_img, size):
    """The edit in the base's frame: as wide as the base, feet on its bottom
    edge (the base may have room added above the head)."""
    if worn_img.size == size:
        return worn_img
    height = round(worn_img.height * size[0] / worn_img.width)
    scaled = worn_img.resize((size[0], height), Image.LANCZOS)
    framed = Image.new('RGBA', size, (0, 0, 0, 0))
    framed.paste(scaled, (0, size[1] - height))
    return framed


def load(picture):
    """A path, or a picture already open."""
    if isinstance(picture, Image.Image):
        return picture.convert('RGBA')
    return Image.open(picture).convert('RGBA')


def extract(base_path, worn_path, threshold=28, boxes=(), max_share=0.6, behind=False):
    base_img = load(base_path)
    worn_img = fit(load(worn_path), base_img.size)
    base = np.asarray(base_img).astype(np.float32)
    worn = np.asarray(worn_img).astype(np.float32)

    # Compare colour where either picture shows something, and coverage.
    seen = np.maximum(base[..., 3], worn[..., 3]) / 255
    diff = np.abs(base[..., :3] - worn[..., :3]).max(-1) * seen
    diff = np.maximum(diff, np.abs(base[..., 3] - worn[..., 3]))
    diff = ndi.median_filter(diff, 3)
    changed = diff > threshold
    if boxes:
        inside = np.zeros(changed.shape, bool)
        for left, top, right, bottom in boxes:
            inside[top:bottom, left:right] = True
        changed &= inside
    changed = ndi.binary_opening(changed, np.ones((3, 3)))
    lab, count = ndi.label(changed)
    if count == 0:
        sys.exit('Nothing changed between the two pictures.')
    areas = ndi.sum(changed, lab, range(1, count + 1))
    changed = np.isin(lab, 1 + np.flatnonzero(areas >= areas.max() * 0.02))
    changed = ndi.binary_fill_holes(ndi.binary_closing(changed, np.ones((5, 5))))

    figure = base[..., 3] > 128
    share = (changed & figure).sum() / max(figure.sum(), 1)
    if share > max_share:
        sys.exit(f'{share:.0%} of the hero changed: the edit redrew him, so the '
                 'layer would not line up. Edit again, asking to keep everything '
                 'else exactly the same.')

    alpha = ndi.gaussian_filter(ndi.binary_dilation(changed, iterations=1).astype(np.float32), 1)
    alpha = np.clip(alpha, 0, 1) * worn[..., 3] / 255
    if behind:
        # Only around the body: the item is behind the hero.
        alpha *= 1 - base[..., 3] / 255
    # Clear the colour where nothing shows, so the PNG stays small.
    rgb = worn[..., :3] * (alpha[..., None] > 0)
    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, 'RGBA'), share


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('base')
    ap.add_argument('worn')
    ap.add_argument('--threshold', type=int, default=28)
    ap.add_argument('--box', action='append', default=[],
                    help='left,top,right,bottom: keep only changes inside (repeatable)')
    ap.add_argument('--max-share', type=float, default=0.6)
    ap.add_argument('--behind', action='store_true',
                    help='the item is behind the hero: keep it only around him')
    args = ap.parse_args()
    boxes = [tuple(int(v) for v in b.split(',')) for b in args.box]
    layer, share = extract(args.base, args.worn, args.threshold, boxes, args.max_share, args.behind)
    layer.save(args.out, optimize=True)
    print(f'{args.out}: {share:.0%} of the hero is the item')


if __name__ == '__main__':
    main()
