#!/usr/bin/env python3
"""Tworzy wariant ubrania warstw: niebieska koszula, jeansy, bez krawata.
Uzycie: python3 przebarw_ubranie.py <katalog_layers> [nazwa_wariantu=jeans]
Wynik: <katalog_layers>/_rozdzielone_<wariant>/ (PNG + pozycje_rozdzielone.json)"""
import sys, os, json, numpy as np, cv2
from PIL import Image
root = sys.argv[1]; var = sys.argv[2] if len(sys.argv) > 2 else 'jeans'
src_dir = os.path.join(root, '_rozdzielone'); out_dir = os.path.join(root, '_rozdzielone_' + var); os.makedirs(out_dir, exist_ok=True)
meta = json.load(open(os.path.join(src_dir, 'pozycje_rozdzielone.json')))
SHIRT = {'torso_clothes', 'left_upper_arm', 'right_upper_arm', 'left_forearm', 'right_forearm', 'left_hand', 'right_hand'}
PANTS = {'left_upper_leg', 'left_lower_leg', 'left_foot', 'right_upper_leg', 'right_lower_leg', 'right_foot'}

def recolor(a, shirt, pants):
    rgb, alpha = a[..., :3], a[..., 3]
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV_FULL).astype(np.float32)
    H = hsv[..., 0] / 255 * 360; S = hsv[..., 1] / 255; V = hsv[..., 2] / 255
    ms = (H > 55) & (H < 120) & (S > 0.2) & (alpha > 0) if shirt else np.zeros_like(alpha, bool)
    mp = (H > 15) & (H < 60) & (S > 0.08) & (S < 0.5) & (V > 0.3) & (alpha > 0) if pants else np.zeros_like(alpha, bool)
    o = hsv.copy()
    o[..., 0] = np.where(ms, 213 / 360 * 255, np.where(mp, 218 / 360 * 255, o[..., 0]))
    o[..., 1] = np.where(ms, np.clip(S * .62 + .05, 0, 1) * 255, np.where(mp, np.clip(.42 + (.75 - V) * .6, .35, .75) * 255, o[..., 1]))
    o[..., 2] = np.where(ms, np.clip(V * .93, 0, 1) * 255, np.where(mp, np.clip(V * .62, 0, 1) * 255, o[..., 2]))
    res = cv2.cvtColor(o.astype(np.uint8), cv2.COLOR_HSV2RGB_FULL)
    m = cv2.GaussianBlur((ms | mp).astype(np.float32), (0, 0), .8)[..., None]
    return (res * m + rgb * (1 - m)).astype(np.uint8), ms

def remove_tie(a, shirt_mask_before):
    rgb, alpha = a[..., :3].copy(), a[..., 3]
    hsv = cv2.cvtColor(a[..., :3], cv2.COLOR_RGB2HSV_FULL).astype(np.float32)
    H = hsv[..., 0] / 255 * 360; S = hsv[..., 1] / 255
    tie = ((H > 185) & (H < 250) & (S > .3) & (alpha > 0)).astype(np.uint8)
    tie = cv2.morphologyEx(tie, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(tie, 8)
    if n < 2: return a
    big = max(range(1, n), key=lambda i: st[i, cv2.CC_STAT_AREA]); tie = (lab == big).astype(np.uint8)
    mask = cv2.dilate(tie, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11))) & (alpha > 0)
    fill = rgb.copy(); ref = (alpha > 0) & (mask == 0)
    fill[alpha == 0] = rgb[ref].mean(0).astype(np.uint8)
    res = cv2.cvtColor(cv2.inpaint(cv2.cvtColor(fill, cv2.COLOR_RGB2BGR), mask.astype(np.uint8) * 255, 9, cv2.INPAINT_TELEA), cv2.COLOR_BGR2RGB)
    rgb[mask > 0] = res[mask > 0]
    return np.dstack([rgb, alpha])

new = {}
for n, m in meta['layers'].items():
    if n == 'background': continue
    p = os.path.normpath(os.path.join(src_dir, m['file']))
    a = np.array(Image.open(p).convert('RGBA'))
    if n == 'torso_clothes': a = remove_tie(a, None)      # najpierw krawat (rozpoznawany po oryginalnym kolorze)
    if n in SHIRT or n in PANTS:
        rgb, ms = recolor(a, n in SHIRT, n in PANTS); a = np.dstack([rgb, a[..., 3]])
    Image.fromarray(a).save(os.path.join(out_dir, n + '.png'))
    new[n] = dict(m, file=n + '.png')
json.dump({'canvas': meta['canvas'], 'layers': new}, open(os.path.join(out_dir, 'pozycje_rozdzielone.json'), 'w'), indent=2)
print('OK', len(new))
