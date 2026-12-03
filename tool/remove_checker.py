#!/usr/bin/env python3
"""Removes a baked-in transparency checkerboard from generated item art.

Image generators often paint the grey "transparent" checkerboard into the
picture instead of leaving real alpha. Two passes:

1. Grid: find the checker tiles (flat, and alternating light/dark with
   their neighbours even under a shadow or glow), estimate every tile's
   background colour, and call pixels that match it background.
2. Rim: the painted grid drifts a little, and tiles in the object's shadow
   are darker than any sure tile, so a band of checker survives around the
   object. Near the background found so far, learn the local light and dark
   colours, let them creep into the shadow, and clear what matches.

What is left is written as a square RGBA PNG.

    python tool/remove_checker.py OUT.png IN.webp [--tiles 50] [--size 512]
"""
import argparse

import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def tile_bounds(i, n, size):
    t = size / n
    return int(np.ceil(i * t)) + 3, int((i + 1) * t) - 3


def checker_tiles(a, n):
    """Median colour of every tile and which tiles are checkerboard.

    Around a background tile, flat tiles fit  colour = gain * base + offset
    with the base light/dark value of their parity. A flat patch of the
    object has no light/dark step (gain near 0) or does not fit."""
    h, w, _ = a.shape
    med = np.zeros((n, n, 3), np.float32)
    flat = np.zeros((n, n), bool)
    for i in range(n):
        y0, y1 = tile_bounds(i, n, h)
        for j in range(n):
            x0, x1 = tile_bounds(j, n, w)
            t = a[y0:y1, x0:x1]
            med[i, j] = np.median(t.reshape(-1, 3), 0)
            # Flat once a soft shadow's slope is taken out.
            yy, xx = np.indices(t.shape[:2])
            design = np.column_stack([yy.ravel(), xx.ravel(), np.ones(yy.size)])
            lum = t.mean(-1).ravel()
            coef = np.linalg.lstsq(design, lum, rcond=None)[0]
            flat[i, j] = (lum - design @ coef).std() < 4 and t.reshape(-1, 3).std(0).max() < 14
    parity = np.indices((n, n)).sum(0) % 2
    lum = med.mean(-1)
    corner = np.zeros((n, n), bool)
    corner[:3, :3] = corner[:3, -3:] = corner[-3:, :3] = corner[-3:, -3:] = True
    base = np.array([np.median(lum[corner & (parity == p)]) for p in (0, 1)])
    step = abs(base[0] - base[1])
    plain = np.zeros((n, n), bool)
    for i in range(n):
        for j in range(n):
            if not flat[i, j]:
                continue
            ys, xs = np.nonzero(flat[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2])
            ys, xs = ys + max(i - 1, 0), xs + max(j - 1, 0)
            par = parity[ys, xs]
            if (par == 0).sum() < 2 or (par == 1).sum() < 2:
                continue
            x = base[par]
            fit = np.polyfit(x, lum[ys, xs], 1)
            resid = np.abs(np.polyval(fit, x) - lum[ys, xs]).max()
            plain[i, j] = fit[0] > 0.25 and resid < 0.2 * step + 4
    light = int(base[1] > base[0])
    return med, plain, parity, light


def fill_parity(med, plain, parity):
    """Estimates every tile's background colour from plain tiles of the same
    parity, widening the search where the object hides them."""
    n = med.shape[0]
    est = np.zeros_like(med)
    for p in (0, 1):
        use = plain & (parity == p)
        known = np.zeros((n, n), bool)
        for sigma in (1.5, 3, 6, 12, 24):
            den = ndi.gaussian_filter(use.astype(np.float32), sigma)
            num = np.stack([ndi.gaussian_filter(med[..., c] * use, sigma) for c in range(3)], -1)
            fresh = (den > 1e-3) & ~known & (parity == p)
            est[fresh] = num[fresh] / den[fresh, None]
            known |= fresh
        est[use] = med[use]
    return est


def local_field(a, mask, sigma):
    """Mean colour of the masked pixels around every point, and how much
    masked support it had."""
    m = mask.astype(np.float32)
    den = ndi.gaussian_filter(m, sigma)
    num = np.stack([ndi.gaussian_filter(a[..., c] * m, sigma) for c in range(3)], -1)
    return num / np.maximum(den, 1e-6)[..., None], den


def grid_pass(a, n):
    h, w, _ = a.shape
    med, plain, parity, light = checker_tiles(a, n)
    est = fill_parity(med, plain, parity)
    ty = np.minimum((np.arange(h) * n / h).astype(int), n - 1)
    tx = np.minimum((np.arange(w) * n / w).astype(int), n - 1)
    bg = est[ty][:, tx]
    bg = np.stack([ndi.gaussian_filter(bg[..., c], 0.8) for c in range(3)], -1)
    diff = np.abs(a - bg).max(-1)
    match = diff < 20
    # Background is what matches and joins a sure checker tile; a stray
    # match inside the object (a dark fold that equals a tile) is not.
    sure = np.zeros((h, w), bool)
    for i, j in zip(*np.nonzero(plain)):
        y0, y1 = tile_bounds(i, n, h)
        x0, x1 = tile_bounds(j, n, w)
        sure[y0:y1, x0:x1] = True
    lab, _ = ndi.label(match)
    seeds = np.unique(lab[sure & match])
    back = np.isin(lab, seeds[seeds > 0])
    is_light = back & (parity[ty][:, tx] == light) & (diff < 10)
    is_dark = back & (parity[ty][:, tx] != light) & (diff < 10)
    return back, is_light, is_dark


def rim_pass(a, back, is_light, is_dark, rounds=8, near=20):
    h, w, _ = a.shape
    tile = max(h, w) // 45
    band = ndi.binary_dilation(back, iterations=3 * tile) & ~ndi.binary_erosion(back, iterations=tile)
    # Tile insides are smooth; the object is textured. Only smooth pixels
    # may join, and a light pixel must stay clearly lighter than the dark
    # colour, so the fields cannot creep along a dark strap or handle.
    lum = a.mean(-1)
    rough = np.sqrt(np.maximum(ndi.uniform_filter(lum * lum, 5) - ndi.uniform_filter(lum, 5) ** 2, 0))
    smooth = rough < 3
    step = np.median(lum[is_light]) - np.median(lum[is_dark])
    k = max(h, w) // 16
    corners = np.concatenate([a[:k, :k], a[:k, -k:], a[-k:, :k], a[-k:, -k:]]).reshape(-1, 3)
    cut = (corners.mean(-1).min() + corners.mean(-1).max()) / 2
    light0 = np.median(corners[corners.mean(-1) > cut], 0)
    dark0 = np.median(corners[corners.mean(-1) <= cut], 0)
    pocket = smooth & ~back
    pl = pocket & (np.abs(a - light0).max(-1) < 10)
    pd = pocket & (np.abs(a - dark0).max(-1) < 10)
    pair = ndi.maximum_filter(pl, tile) & ndi.maximum_filter(pd, tile)
    is_light = is_light | pl & pair
    is_dark = is_dark | pd & pair
    band = band | ndi.binary_dilation(pl & pair | pd & pair, iterations=tile)
    for _ in range(rounds):
        lf, ls = local_field(a, is_light, tile * 0.6)
        df, ds = local_field(a, is_dark, tile * 0.6)
        dl = np.abs(a - lf).max(-1)
        dd = np.abs(a - df).max(-1)
        grow = ndi.binary_dilation(is_light | is_dark, iterations=tile // 3) & band
        apart = lum - df.mean(-1) > 0.4 * step
        is_light = is_light | ((dl < near) & (dl < dd) & (ls > 0.02) & grow & smooth & apart)
        is_dark = is_dark | ((dd < near * 0.6) & (dd <= dl) & (ds > 0.02) & grow & smooth)
    # Anti-aliased tile edges: a blend of the two colours.
    span = lf - df
    t = np.clip(((a - df) * span).sum(-1) / np.maximum((span * span).sum(-1), 1), 0, 1)
    blend = df + t[..., None] * span
    dseg = np.abs(a - blend).max(-1)
    both = ndi.maximum_filter(is_light, tile) & ndi.maximum_filter(is_dark, tile)
    cand = back | ((is_light | is_dark | (dseg < 8) & ~ndi.binary_erosion(~(is_light | is_dark), iterations=3)) & both & band)
    lab, count = ndi.label(cand)
    seeds = np.unique(lab[back])
    # Pockets the object closes off (inside a cord loop) never touch the
    # outer background; keep those that plainly hold both tile colours.
    nl = ndi.sum(is_light, lab, range(1, count + 1))
    nd = ndi.sum(is_dark, lab, range(1, count + 1))
    keep = np.union1d(seeds[seeds > 0], 1 + np.flatnonzero((nl > 150) & (nd > 150)))
    back = np.isin(lab, keep)
    dist = np.minimum(np.minimum(dl, dd), dseg)
    bg = np.where((dl < dd)[..., None], lf, df)
    bg = np.where((dseg < np.minimum(dl, dd))[..., None], blend, bg)
    return back, dist, bg


def remove(src, n=50, size=512):
    a = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)
    back, is_light, is_dark = grid_pass(a, n)
    back, dist, bg = rim_pass(a, back, is_light, is_dark)

    obj = ndi.binary_opening(~back, np.ones((3, 3)))
    lab, count = ndi.label(obj)
    areas = ndi.sum(obj, lab, range(1, count + 1))
    obj = np.isin(lab, 1 + np.flatnonzero(areas >= max(400, areas.max() * 0.01)))
    holes, hcount = ndi.label(ndi.binary_fill_holes(obj) & ~obj)
    hareas = ndi.sum(holes > 0, holes, range(1, hcount + 1))
    obj |= np.isin(holes, 1 + np.flatnonzero(hareas < 300))

    # Soft edge: fully opaque inside, at the rim follow how far the pixel is
    # from the background.
    rim = obj & ~ndi.binary_erosion(obj, iterations=2)
    alpha = obj.astype(np.float32)
    alpha[rim] = np.clip((dist[rim] - 6) / 40, 0, 1)
    alpha = np.clip(ndi.gaussian_filter(alpha, 0.6) * ndi.binary_dilation(obj), 0, 1)

    # Take the background colour back out of half-transparent edge pixels.
    al = np.maximum(alpha, 1e-3)[..., None]
    rgb = np.clip(np.where(alpha[..., None] > 0.05, (a - (1 - al) * bg) / al, a), 0, 255)

    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    ys, xs = np.nonzero(alpha > 0.02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    side = int(max(y1 - y0, x1 - x0) * 1.08)
    canvas = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    canvas.paste(Image.fromarray(out[y0:y1, x0:x1], 'RGBA'),
                 ((side - (x1 - x0)) // 2, (side - (y1 - y0)) // 2))
    return canvas.resize((size, size), Image.LANCZOS)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('src')
    ap.add_argument('--tiles', type=int, default=50)
    ap.add_argument('--size', type=int, default=512)
    args = ap.parse_args()
    remove(args.src, args.tiles, args.size).save(args.out, optimize=True)


if __name__ == '__main__':
    main()
