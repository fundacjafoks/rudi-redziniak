#!/usr/bin/env python3
"""Tnie plaski PNG postaci (poza stojaca) na czesci i buduje szkielet Godot 4.
Cieci: proste linie wg punktow orientacyjnych (1024-skala, skalowane do rozmiaru obrazu). Bez doryswywania zaslonietych fragmentow.
Uzycie: python3 tnij_postac.py <katalog_assets_characters>"""
import os, json, sys, cv2, numpy as np
from PIL import Image
UP='/mnt/user-data/uploads/1000059%s.png'
# domyslny wzor (skala 1024): neck=glowa|szyja, sh=gora ramion, el=lokiec, wr=nadgarstek, hand=koniec dloni,
# hip=biodra, knee, ank=kostka, tl/tr=wewnetrzne krawedzie ramion, gap=srodek miedzy nogami, tail=('l'|'r'|None, x_max, y_min)
D=dict(neck=410,sh=420,el=590,wr=665,hand=765,hip=700,knee=815,ank=925,tl=400,tr=650,gap=520,tail=('l',390,765))
C={ # id, nazwa, nadpisania
 'pig_sweter':('699',{}), 'pig_kardigan':('700',{}), 'pig_ogrodniczki':('696',{}), 'pig_cetkowany':('697',{}),
 'szop':('695',dict(tail=('l',372,745))),
 'rys':('694',dict(neck=430,sh=432,tail=('l',385,770))),
 'wydra':('693',dict(neck=440,sh=455,el=585,wr=680,hand=760,hip=705,knee=850,ank=910,tail=('l',395,770))),
 'sarna':('685',dict(neck=395,sh=412,el=585,wr=680,hand=745,hip=695,knee=800,ank=905,tl=405,tr=640,tail=('l',395,750))),
 'kret':('684',dict(neck=430,sh=445,wr=660,hand=760,knee=820,tail=('l',385,775))),
 'wilk':('683',dict(neck=435,sh=442,tail=('l',390,750))),
 'wiewiorka':('674',dict(neck=480,sh=492,el=640,wr=705,hand=775,hip=735,knee=830,ank=885,tl=360,tr=605,gap=510,tail=[('r',690,270),('rb',640,490)])),
 'borsuk':('681',dict(tail=('l',390,750))),
 'dzik':('682',dict(tail=('l',385,750))),
 'niedzwiedz':('666',dict(neck=355,sh=385,el=560,wr=640,hand=745,hip=690,knee=820,ank=930,tl=390,tr=650,tail=(None,0,0))),
 'zyrafa':('662',dict(neck=295,sh=420,el=555,wr=660,hand=745,hip=640,knee=785,ank=900,tl=385,tr=625,gap=510,tail=('l',400,760))),
 'zajac':('645',dict(neck=410,sh=432,el=560,wr=655,hand=715,hip=665,knee=810,ank=930,tl=410,tr=645,tail=(None,0,0))),
 'mysz':('648',dict(neck=395,sh=412,el=570,wr=660,hand=705,hip=660,knee=810,ank=925,tl=400,tr=640,tail=[('l',365,700),('l',395,800)])),
 'chomik':('646',dict(neck=355,sh=385,el=600,wr=680,hand=710,hip=650,knee=800,ank=910,tl=395,tr=645,tail=(None,0,0))),
 'sowa':('651',dict(neck=390,sh=412,el=580,wr=700,hand=785,hip=680,knee=800,ank=905,tl=390,tr=640,tail=('l',390,785))),
 'bobr':('668',dict(tail=('l',390,765))),
}
LB=['head','neck','torso','left_upper_arm','left_forearm','left_hand','right_upper_arm','right_forearm','right_hand',
    'left_upper_leg','left_lower_leg','left_foot','right_upper_leg','right_lower_leg','right_foot','tail']
# kolejnosc rysowania (od tylu)
ORDER=['tail','right_foot','right_lower_leg','right_upper_leg','left_foot','left_lower_leg','left_upper_leg',
       'right_hand','right_forearm','right_upper_arm','left_hand','left_forearm','left_upper_arm','head','neck','torso']
# zakladki: czesc -> (rodzic, szerokosc w px skali 1024)
EXT={'head':('neck',22),'neck':('torso',22),'left_upper_arm':('torso',26),'right_upper_arm':('torso',26),
     'left_forearm':('left_upper_arm',22),'right_forearm':('right_upper_arm',22),'left_hand':('left_forearm',18),'right_hand':('right_forearm',18),
     'left_upper_leg':('torso',30),'right_upper_leg':('torso',30),'left_lower_leg':('left_upper_leg',24),'right_lower_leg':('right_upper_leg',24),
     'left_foot':('left_lower_leg',18),'right_foot':('right_lower_leg',18),'tail':('*',36)}
def clean(a):
    import cv2
    m=(a[...,3]>12).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m,8)
    main=1+np.argmax(st[1:,cv2.CC_STAT_AREA]); near=cv2.dilate((lab==main).astype(np.uint8),np.ones((61,61),np.uint8))>0
    keep=np.zeros(n,bool)
    for i in range(1,n):
        if st[i,cv2.CC_STAT_AREA]>=250 and (i==main or (lab==i)[near].any()): keep[i]=True
    a=a.copy(); a[~keep[lab]]=0; a[a[...,3]<=12]=0; return a
def labels(P,sh,sz):
    s=sz/1024; Y,X=np.mgrid[0:sz,0:sz]/s
    lab=np.full((sz,sz),-1,int); idx={n:i for i,n in enumerate(LB)}
    def put(mask,n): lab[(lab<0)&mask]=idx[n]
    for td in ([P['tail']] if isinstance(P['tail'],tuple) else P['tail']):
        if td[0]=='l': put((X<td[1])&(Y>=td[2]),'tail')
        elif td[0]=='r': put((X>=td[1])&(Y>=td[2]),'tail')
        elif td[0]=='rb': put((X>=td[1])&(Y<td[2])&(Y>=270),'tail')   # prawy ogon: tylko powyzej y
    for side,inner in (('left',X<P['tl']),('right',X>P['tr'])):
        reg=inner&(Y>=P['sh'])&(Y<P['hand'])
        put(reg&(Y<P['el']),side+'_upper_arm'); put(reg&(Y>=P['el'])&(Y<P['wr']),side+'_forearm'); put(reg&(Y>=P['wr']),side+'_hand')
    put(Y<P['neck'],'head'); put(Y<P['sh'],'neck'); put(Y<P['hip'],'torso')
    for side,m in (('left',X<P['gap']),('right',X>=P['gap'])):
        put(m&(Y<P['knee']),side+'_upper_leg'); put(m&(Y>=P['knee'])&(Y<P['ank']),side+'_lower_leg'); put(m&(Y>=P['ank']),side+'_foot')
    return lab
def cut(name,root):
    fid,ov=C[name]; P=dict(D,**ov); src=os.path.join(root,name,name+'_baza.png'); im=Image.open(src if os.path.exists(src) else UP%fid).convert('RGBA')
    if im.size[0]>1024:
        im=im.resize((1024,1024),Image.LANCZOS); os.makedirs(os.path.dirname(src),exist_ok=True); im.save(src)   # ujednolicenie skali do 1024
    a=np.array(im); sz=a.shape[0]
    a=clean(a); alpha=a[...,3]; lab=labels(P,None,sz); lab[alpha==0]=-1
    rig=os.path.join(root,name,'animations','rig'); out=os.path.join(rig,'tekstury'); os.makedirs(out,exist_ok=True); parts={}
    for i,n in enumerate(LB):
        m=lab==i
        if m.sum()<200: continue
        own=m.copy()
        if n in EXT:
            pn,w=EXT[n]
            if pn!='*' and LB.index(pn) not in np.unique(lab): pn='torso'
            k=max(1,int(w*sz/1024)); dil=cv2.dilate(m.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+1,2*k+1)))>0
            m=m|(dil&((lab>=0)&(lab!=i) if pn=='*' else (lab==LB.index(pn))))
        ys,xs=np.where(m); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
        p=a.copy(); p[~m]=0; Image.fromarray(p[y0:y1,x0:x1]).save(os.path.join(out,n+'.png'))
        parts[n]=dict(file=n+'.png',x=int(x0),y=int(y0),width=int(x1-x0),height=int(y1-y0))
    s=sz/1024
    for k,(n,pr) in enumerate([(n,None) for n in ORDER]):
        if n in parts: parts[n]['z_index']=k
    # sprawdzenie: czesci sklejone == oryginal
    comp=np.zeros_like(a)
    for n,m in parts.items():
        t=np.array(Image.open(os.path.join(out,m['file']))); h,w=t.shape[:2]; reg=comp[m['y']:m['y']+h,m['x']:m['x']+w]
        reg[t[...,3]>0]=t[t[...,3]>0]
    diff=int(((comp[...,3]>0)!=(alpha>0)).sum())
    json.dump(dict(canvas=[sz,sz],scale=s,landmarks=P,parts=parts),open(os.path.join(rig,'czesci.json'),'w'),indent=1)
    return parts,P,sz,diff
if __name__=='__main__':
    root=sys.argv[1] if len(sys.argv)>1 else 'characters'
    for n in C:
        parts,P,sz,diff=cut(n,root); print(n,sz,len(parts),'czesci, roznica pikseli (alfa):',diff)
