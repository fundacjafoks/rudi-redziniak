#!/usr/bin/env python3
"""Z czesci.json (po tnij_postac.py) buduje scene Godot 4: <postac>_rig.tscn (Skeleton2D + Bone2D, idle/walk).
Uzycie: python3 buduj_rig.py <katalog_assets_characters>"""
import os, sys, json, shutil
root = sys.argv[1] if len(sys.argv) > 1 else 'characters'
ORDER_BONES = ['hip','torso','neck','head','tail','left_upper_arm','left_forearm','left_hand','right_upper_arm','right_forearm','right_hand',
               'left_upper_leg','left_lower_leg','left_foot','right_upper_leg','right_lower_leg','right_foot']
PARENT = {'hip':None,'torso':'hip','neck':'torso','head':'neck','tail':'hip','left_upper_arm':'torso','left_forearm':'left_upper_arm','left_hand':'left_forearm',
          'right_upper_arm':'torso','right_forearm':'right_upper_arm','right_hand':'right_forearm','left_upper_leg':'hip','left_lower_leg':'left_upper_leg',
          'left_foot':'left_lower_leg','right_upper_leg':'hip','right_lower_leg':'right_upper_leg','right_foot':'right_lower_leg'}
def build(name):
    base = os.path.join(root, name); L = os.path.join(base, 'animations', 'rig', 'tekstury'); RJ = os.path.join(base, 'animations', 'rig')
    d = json.load(open(os.path.join(RJ, 'czesci.json'))); P = d['landmarks']; s = d['scale']; parts = d['parts']
    cx = lambda n: parts[n]['x'] + parts[n]['width'] / 2
    piv = {}
    gap = P['gap'] * s; hipy = P['hip'] * s
    piv['hip'] = (gap, hipy); piv['torso'] = (gap, hipy - 15 * s)
    top = 'torso'
    if 'neck' in parts: piv['neck'] = (cx('neck'), P['sh'] * s); top = 'neck'
    piv['head'] = (cx('head') if 'neck' not in parts else cx('neck'), (P['neck'] - 10) * s)
    for sd in ('left', 'right'):
        if sd + '_upper_arm' in parts: piv[sd + '_upper_arm'] = (cx(sd + '_upper_arm'), (P['sh'] + 20) * s)
        if sd + '_forearm' in parts: piv[sd + '_forearm'] = (cx(sd + '_forearm'), P['el'] * s)
        if sd + '_hand' in parts: piv[sd + '_hand'] = (cx(sd + '_hand'), P['wr'] * s)
        if sd + '_upper_leg' in parts: piv[sd + '_upper_leg'] = (cx(sd + '_upper_leg'), hipy + 15 * s)
        if sd + '_lower_leg' in parts: piv[sd + '_lower_leg'] = (cx(sd + '_lower_leg'), P['knee'] * s)
        if sd + '_foot' in parts: piv[sd + '_foot'] = (cx(sd + '_foot'), P['ank'] * s)
    if 'tail' in parts:
        t = parts['tail']; tl = P['tail'] if isinstance(P['tail'], tuple) else P['tail'][0]
        piv['tail'] = ((t['x'] + t['width'] - 12 * s, t['y'] + 20 * s) if tl[0] == 'l' else (t['x'] + 25 * s, t['y'] + t['height'] - 60 * s))
    bones = [b for b in ORDER_BONES if b in piv]
    par = {}
    for b in bones:
        p = PARENT[b]
        while p and p not in piv: p = PARENT[p]
        par[b] = p
    # sprite -> kosc (nazwa czesci = nazwa kosci)
    feet_bottom = max(parts[n]['y'] + parts[n]['height'] for n in parts)
    OFF = (-round(gap), -round(feet_bottom))
    rel = lambda b: piv[b] if par[b] is None else (piv[b][0] - piv[par[b]][0], piv[b][1] - piv[par[b]][1])
    def path_of(b):
        p = []
        while b: p.append(b); b = par[b]
        return 'Skeleton2D/' + '/'.join(reversed(p))
    rig = os.path.join(base, 'animations', 'rig'); tex = os.path.join(rig, 'tekstury'); os.makedirs(tex, exist_ok=True)
    RES = f'res://assets/characters/{name}/animations/rig/tekstury/'
    order = sorted(parts, key=lambda n: parts[n]['z_index']); Z = {n: i for i, n in enumerate(order)}
    ext = [f'[ext_resource type="Texture2D" path="{RES}{n}.png" id="t_{n}"]' for n in order]
    def track(i, path, times, vals, T):
        ts = ', '.join(str(t) for t in times); tr = ', '.join('1' for _ in times)
        return (f'tracks/{i}/type = "value"\ntracks/{i}/imported = false\ntracks/{i}/enabled = true\ntracks/{i}/path = NodePath("{path}:{T}")\n'
                f'tracks/{i}/interp = 1\ntracks/{i}/loop_wrap = true\ntracks/{i}/keys = {{\n"times": PackedFloat32Array({ts}),\n"transitions": PackedFloat32Array({tr}),\n"update": 0,\n"values": [{", ".join(str(v) for v in vals)}]\n}}\n')
    def anim(aid, nm, ln, tracks):
        out = f'[sub_resource type="Animation" id="{aid}"]\nresource_name = "{nm}"\nlength = {ln}\nloop_mode = 1\nstep = 0.05\n'
        k = 0
        for b, T, times, vals in tracks:
            if b in piv: out += track(k, path_of(b), times, vals, T); k += 1
        return out
    hx, hy = piv['hip']; r = lambda v: round(v, 1)
    idle = [('torso','rotation',[0,1,2],[0.0,0.02,0.0]),('head','rotation',[0,1,2],[0.0,-0.04,0.0]),('tail','rotation',[0,1,2],[0.06,-0.08,0.06]),
            ('left_upper_arm','rotation',[0,1,2],[0.0,0.03,0.0]),('right_upper_arm','rotation',[0,1,2],[0.0,-0.03,0.0])]
    V = lambda dy: f'Vector2({r(hx)}, {r(hy+dy)})'
    walk = [('hip','position',[0,0.25,0.5,0.75,1],[V(0),V(-8*s),V(0),V(-8*s),V(0)]),
            ('left_upper_leg','rotation',[0,0.5,1],[0.2,-0.2,0.2]),('right_upper_leg','rotation',[0,0.5,1],[-0.2,0.2,-0.2]),
            ('left_lower_leg','rotation',[0,0.25,0.5,1],[0.0,0.0,-0.4,0.0]),('right_lower_leg','rotation',[0,0.5,0.75,1],[-0.4,0.0,0.0,-0.4]),
            ('left_upper_arm','rotation',[0,0.5,1],[-0.15,0.15,-0.15]),('right_upper_arm','rotation',[0,0.5,1],[0.15,-0.15,0.15]),
            ('tail','rotation',[0,0.5,1],[0.1,-0.1,0.1]),('head','rotation',[0,0.25,0.5,0.75,1],[0.0,0.02,0.0,0.02,0.0])]
    subs = [anim('a_idle','idle',2.0,idle), anim('a_walk','walk',1.0,walk),
            '[sub_resource type="AnimationLibrary" id="lib"]\n_data = {\n"idle": SubResource("a_idle"),\n"walk": SubResource("a_walk")\n}']
    nodes = [f'[node name="{name}" type="Node2D"]', '', '[node name="Skeleton2D" type="Skeleton2D" parent="."]', f'position = Vector2({OFF[0]}, {OFF[1]})', '']
    for b in bones:
        lx, ly = rel(b); lx, ly = r(lx), r(ly)
        nodes += [f'[node name="{b}" type="Bone2D" parent="{path_of(par[b]) if par[b] else "Skeleton2D"}"]', f'position = Vector2({lx}, {ly})', f'rest = Transform2D(1, 0, 0, 1, {lx}, {ly})', '']
        if b in parts:
            sx, sy = parts[b]['x'] - piv[b][0], parts[b]['y'] - piv[b][1]
            nodes += [f'[node name="spr_{b}" type="Sprite2D" parent="{path_of(b)}"]', f'z_index = {Z[b]}', f'position = Vector2({r(sx)}, {r(sy)})', f'texture = ExtResource("t_{b}")', 'centered = false', '']
    nodes += ['[node name="AnimationPlayer" type="AnimationPlayer" parent="."]', 'libraries = {\n"": SubResource("lib")\n}', 'autoplay = "idle"', '']
    head = f'[gd_scene load_steps={len(ext)+len(subs)+1} format=3]\n'
    open(os.path.join(rig, f'{name}_rig.tscn'), 'w', encoding='utf-8').write(head + '\n' + '\n'.join(ext) + '\n\n' + '\n\n'.join(subs) + '\n\n' + '\n'.join(nodes))
    json.dump(dict(bones={b: dict(parent=par[b], pivot=list(piv[b])) for b in bones}, z=Z, scale=s, canvas=d['canvas']), open(os.path.join(rig, 'kosci.json'), 'w'), indent=1)
    return len(bones)
if __name__ == '__main__':
    for n in sorted(os.listdir(root)):
        if os.path.isdir(os.path.join(root, n)): print(n, build(n), 'kosci')
