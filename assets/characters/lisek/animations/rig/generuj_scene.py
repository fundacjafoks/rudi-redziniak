#!/usr/bin/env python3
"""Generuje scene Godot 4 (lisek_rig.tscn) ze szkieletem Skeleton2D/Bone2D z warstw PNG.
Uzycie: python3 generuj_scene.py <katalog_lisek> [wariant]   (assets/characters/lisek, zawierajacy sprites/layers i animations/rig)
Nazwy: *_l / ear_l / eye_l = strona lewa NA OBRAZKU (prawa postaci); left_* / right_* = strony postaci."""
import sys, os, json, shutil
base = sys.argv[1] if len(sys.argv) > 1 else '.'
VAR = sys.argv[2] if len(sys.argv) > 2 else ''     # np. 'jeans' -> wariant ubrania
SUF = ('_' + VAR) if VAR else ''
RES = f'res://assets/characters/lisek/animations/rig/tekstury{SUF}/'
wp = os.path.join(base, 'sprites', 'layers')
meta = json.load(open(os.path.join(wp, '_rozdzielone' + SUF, 'pozycje_rozdzielone.json')))['layers']
exp = os.path.join(base, 'animations', 'rig'); tex = os.path.join(exp, 'tekstury' + SUF); os.makedirs(tex, exist_ok=True)

# ---- kosci: nazwa -> (rodzic, pivot we wspolrzednych plotna 1024x1024) ----
BONES = {
 'hip': (None, (527, 655)), 'torso': ('hip', (527, 640)), 'neck': ('torso', (527, 395)),
 'head': ('neck', (520, 352)), 'ear_l': ('head', (431, 182)), 'ear_r': ('head', (608, 162)),
 'tail': ('hip', (395, 770)),
 'left_upper_arm': ('torso', (630, 455)), 'left_forearm': ('left_upper_arm', (638, 518)), 'left_hand': ('left_forearm', (650, 618)),
 'right_upper_arm': ('torso', (410, 420)), 'right_forearm': ('right_upper_arm', (385, 530)), 'right_hand': ('right_forearm', (400, 628)),
 'left_upper_leg': ('hip', (580, 650)), 'left_lower_leg': ('left_upper_leg', (575, 810)), 'left_foot': ('left_lower_leg', (575, 905)),
 'right_upper_leg': ('hip', (485, 650)), 'right_lower_leg': ('right_upper_leg', (470, 820)), 'right_foot': ('right_lower_leg', (445, 912)),
}
# sprite -> kosc
SPR = {'tail': 'tail', 'torso_clothes': 'torso', 'neck': 'neck', 'head_base': 'head', 'hair': 'head',
       'eye_l': 'head', 'eye_r': 'head', 'brow_l': 'head', 'brow_r': 'head', 'nose': 'head', 'mouth': 'head',
       'ear_l': 'ear_l', 'ear_r': 'ear_r'}
for n in BONES:
    if n not in SPR and n in meta: SPR[n] = n
# kolejnosc rysowania (od tylu): ogon, uszy, glowa, szyja, nogi, ramiona, KOSZULA (zaslania stawy), przedramiona, dlonie, twarz, wlosy
order = ['tail', 'ear_l', 'ear_r', 'head_base', 'neck',
         'right_upper_leg', 'right_lower_leg', 'right_foot', 'left_upper_leg', 'left_lower_leg', 'left_foot',
         'right_upper_arm', 'left_upper_arm', 'torso_clothes',
         'right_forearm', 'right_hand', 'left_forearm', 'left_hand',
         'eye_l', 'eye_r', 'brow_l', 'brow_r', 'nose', 'mouth', 'hair']
order = [n for n in order if n in SPR]
Z = {n: i for i, n in enumerate(order)}

# tekstury
for n in SPR:
    src = os.path.normpath(os.path.join(wp, '_rozdzielone' + SUF, meta[n]['file']))
    shutil.copy(src, os.path.join(tex, n + '.png'))

def path_of(b):
    p = []
    while b: p.append(b); b = BONES[b][0]
    return 'Skeleton2D/' + '/'.join(reversed(p))
OFF = (-527, -987)   # (0,0) sceny = srodek stop postaci

ext = [f'[ext_resource type="Texture2D" path="{RES}{n}.png" id="t_{n}"]' for n in order]
# ---- animacje ----
def track(i, path, times, vals, T):
    ts = ', '.join(str(t) for t in times); tr = ', '.join('1' for _ in times)
    return (f'tracks/{i}/type = "value"\ntracks/{i}/imported = false\ntracks/{i}/enabled = true\n'
            f'tracks/{i}/path = NodePath("{path}:{T}")\ntracks/{i}/interp = 1\ntracks/{i}/loop_wrap = true\n'
            f'tracks/{i}/keys = {{\n"times": PackedFloat32Array({ts}),\n"transitions": PackedFloat32Array({tr}),\n"update": 0,\n"values": [{", ".join(str(v) for v in vals)}]\n}}\n')
def anim(aid, name, length, tracks):
    s = f'[sub_resource type="Animation" id="{aid}"]\nresource_name = "{name}"\nlength = {length}\nloop_mode = 1\nstep = 0.05\n'
    for i, (b, T, times, vals) in enumerate(tracks): s += track(i, path_of(b), times, vals, T)
    return s
hp = BONES['hip'][1]
idle = [('torso', 'rotation', [0, 1, 2], [0.0, 0.02, 0.0]),
        ('head', 'rotation', [0, 1, 2], [0.0, -0.04, 0.0]),
        ('tail', 'rotation', [0, 1, 2], [0.06, -0.08, 0.06]),
        ('ear_l', 'rotation', [0, 0.8, 1.0, 2], [0.0, 0.0, -0.12, 0.0]),
        ('left_upper_arm', 'rotation', [0, 1, 2], [0.0, 0.03, 0.0]),
        ('right_upper_arm', 'rotation', [0, 1, 2], [0.0, -0.03, 0.0])]
walk = [('hip', 'position', [0, 0.25, 0.5, 0.75, 1], [f'Vector2({hp[0]}, {hp[1]})', f'Vector2({hp[0]}, {hp[1]-8})', f'Vector2({hp[0]}, {hp[1]})', f'Vector2({hp[0]}, {hp[1]-8})', f'Vector2({hp[0]}, {hp[1]})']),
        ('left_upper_leg', 'rotation', [0, 0.5, 1], [0.25, -0.25, 0.25]),
        ('right_upper_leg', 'rotation', [0, 0.5, 1], [-0.25, 0.25, -0.25]),
        ('left_lower_leg', 'rotation', [0, 0.25, 0.5, 1], [0.0, 0.0, -0.4, 0.0]),
        ('right_lower_leg', 'rotation', [0, 0.5, 0.75, 1], [-0.4, 0.0, 0.0, -0.4]),
        ('left_upper_arm', 'rotation', [0, 0.5, 1], [-0.18, 0.18, -0.18]),
        ('right_upper_arm', 'rotation', [0, 0.5, 1], [0.18, -0.18, 0.18]),
        ('tail', 'rotation', [0, 0.5, 1], [0.1, -0.1, 0.1]),
        ('head', 'rotation', [0, 0.25, 0.5, 0.75, 1], [0.0, 0.02, 0.0, 0.02, 0.0])]
subs = [anim('a_idle', 'idle', 2.0, idle), anim('a_walk', 'walk', 1.0, walk),
        '[sub_resource type="AnimationLibrary" id="lib"]\n_data = {\n"idle": SubResource("a_idle"),\n"walk": SubResource("a_walk")\n}']

# ---- wezly ----
nodes = ['[node name="LisekBazowy" type="Node2D"]', '',
         '[node name="Skeleton2D" type="Skeleton2D" parent="."]', f'position = Vector2({OFF[0]}, {OFF[1]})', '']
def parent_str(b): return path_of(b)
for b, (par, (x, y)) in BONES.items():
    lx, ly = (x, y) if par is None else (x - BONES[par][1][0], y - BONES[par][1][1])
    nodes += [f'[node name="{b}" type="Bone2D" parent="{path_of(par) if par else "Skeleton2D"}"]',
              f'position = Vector2({lx}, {ly})', f'rest = Transform2D(1, 0, 0, 1, {lx}, {ly})', '']
    for n in [s for s, bb in SPR.items() if bb == b]:
        sx, sy = meta[n]['x'] - x, meta[n]['y'] - y
        nodes += [f'[node name="spr_{n}" type="Sprite2D" parent="{path_of(b)}"]', f'z_index = {Z[n]}',
                  f'position = Vector2({sx}, {sy})', f'texture = ExtResource("t_{n}")', 'centered = false', '']
nodes += ['[node name="AnimationPlayer" type="AnimationPlayer" parent="."]',
          'libraries = {\n"": SubResource("lib")\n}', 'autoplay = "idle"', '']
head = f'[gd_scene load_steps={len(ext)+len(subs)+1} format=3]\n'
open(os.path.join(exp, f'lisek_rig{SUF}.tscn'), 'w', encoding='utf-8').write(head + '\n' + '\n'.join(ext) + '\n\n' + '\n\n'.join(subs) + '\n\n' + '\n'.join(nodes))
json.dump({'bones': {b: {'parent': p, 'pivot': list(v)} for b, (p, v) in BONES.items()}, 'z_index': Z, 'sprites': {n: SPR[n] for n in SPR}},
          open(os.path.join(exp, 'kosci.json'), 'w'), indent=2)
print('OK', len(ext), 'tekstur,', len(BONES), 'kosci')
