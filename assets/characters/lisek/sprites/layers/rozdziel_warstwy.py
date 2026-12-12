#!/usr/bin/env python3
"""Rozdziela warstwy lisa: ogon z torsa oraz uszy/oczy/brwi/nos/usta z glowy.
Uzycie: python3 rozdziel_warstwy.py <katalog_warstwy_png>
Wymaga: pillow, numpy, opencv-python. Czyta _przyciete/ i pozycje_warstw.json."""
import sys, json, os
import numpy as np, cv2
from PIL import Image

root = sys.argv[1] if len(sys.argv) > 1 else '.'
cut = os.path.join(root, '_przyciete')
meta = json.load(open(os.path.join(root, 'pozycje_warstw.json')))
L = meta['layers']
out = os.path.join(root, '_rozdzielone'); os.makedirs(out, exist_ok=True)
new = {}

def save(name, arr, x, y, z):
    ys, xs = np.where(arr[..., 3] > 0)
    if len(xs) == 0: print('PUSTE', name); return
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    crop = arr[y0:y1, x0:x1]
    Image.fromarray(crop).save(os.path.join(out, f'{name}.png'))
    new[name] = dict(file=f'{name}.png', x=int(x + x0), y=int(y + y0),
                     width=int(x1 - x0), height=int(y1 - y0), z_order=z)

def load(n): return np.array(Image.open(os.path.join(cut, L[n]['file'])).convert('RGBA'))

# ---- TORSO -> tulow + ogon (osobne spojne plamy alfa) ----
t = load('torso'); tx, ty = L['torso']['x'], L['torso']['y']
n, lab, st, _ = cv2.connectedComponentsWithStats((t[..., 3] > 8).astype(np.uint8), 8)
comps = sorted(range(1, n), key=lambda i: -st[i, cv2.CC_STAT_AREA])
tail_id = max(comps[:2], key=lambda i: st[i, cv2.CC_STAT_TOP])      # nizej = ogon
body = t.copy(); tail = t.copy()
is_tail = (lab == tail_id)
tail[~is_tail] = 0; body[is_tail] = 0
save('tail', tail, tx, ty, -1)       # z=-1: ogon ZA cialem
save('torso_clothes', body, tx, ty, 3)

# ---- GLOWA ----
h = load('head'); hx, hy = L['head']['x'], L['head']['y']
H, W = h.shape[:2]
def poly(pts):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.array(pts, np.int32)], 1); return m.astype(bool)

ear_l_cut = poly([(-5,-5),(125,-5),(112,66),(43,163),(-5,163)])
ear_l_ext = poly([(-5,-5),(132,-5),(124,72),(53,172),(-5,172)])
ear_r_cut = poly([(225,-5),(318,-5),(318,138),(283,136),(252,100),(228,46)])
ear_r_ext = poly([(218,-5),(318,-5),(318,148),(280,146),(246,110),(222,58)])

base = h.copy()
for cutm, extm, name in [(ear_l_cut, ear_l_ext, 'ear_l'), (ear_r_cut, ear_r_ext, 'ear_r')]:
    e = h.copy(); e[~extm] = 0
    save(name, e, hx, hy, 0)          # z=0: ucho ZA glowa
    base[cutm] = 0

# elementy twarzy: kopie na wierzch (glowa zostaje cala pod spodem)
rgb = h[..., :3].astype(int); R, G, B = rgb[..., 0], rgb[..., 1], rgb[..., 2]
orange = (R - B > 70) & (R > G) & (G > B) & (R > 120)
dark = rgb.max(-1) < 95
greenish = (G > R + 15) & (G > B + 15)
whitish = (rgb.min(-1) > 150) & ((rgb.max(-1) - rgb.min(-1)) < 40)
def feature(box, kinds):
    x0, y0, x1, y1 = box
    m = np.zeros((H, W), bool); sub = np.zeros_like(m); sub[y0:y1, x0:x1] = True
    for k in kinds: m |= k
    m &= sub & (h[..., 3] > 0)
    m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    if n < 2: return np.zeros((H, W), bool)
    keep = np.isin(lab, [i for i in range(1, n) if st[i, cv2.CC_STAT_AREA] > 25])
    ff = keep.astype(np.uint8).copy()
    cnts, _ = cv2.findContours(ff, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    filled = np.zeros_like(ff); cv2.drawContours(filled, cnts, -1, 1, -1)
    return cv2.dilate(filled, np.ones((3, 3), np.uint8)).astype(bool)

feats = {
 'eye_l':  ((100, 172, 192, 220), [dark, greenish, whitish]),
 'eye_r':  ((226, 170, 290, 214), [dark, greenish, whitish]),
 'brow_l': ((95, 100, 192, 152),  [dark]),
 'brow_r': ((228, 100, 290, 145), [dark]),
 'nose':   ((222, 225, 290, 272), [dark]),
 'mouth':  ((105, 222, 262, 292), [dark]),
}
masks = {k: feature(*v) for k, v in feats.items()}
masks['mouth'] &= ~masks['nose']
for k, m in masks.items():
    f = h.copy(); f[~m] = 0; save(k, f, hx, hy, 5)

save('head_base', base, hx, hy, 2)   # glowa bez uszu; oczy/brwi/nos/usta wciaz namalowane (podkladka)

# ---- reszta bez zmian ----
for n_, m in L.items():
    if n_ in ('torso', 'head', 'hair'): continue
    new[n_] = dict(m, file=os.path.join('..', '_przyciete', m['file']))
save('hair', load('hair'), L['hair']['x'], L['hair']['y'], 6)
json.dump({'canvas': meta['canvas'], 'layers': new}, open(os.path.join(out, 'pozycje_rozdzielone.json'), 'w'), indent=2)
print('OK:', ', '.join(new))
