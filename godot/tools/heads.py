"""The heads, from the public-domain (CC0) human model of MakeHuman: https://github.com/makehumancommunity/makehuman, folder makehuman/data.
Usage: python3 tools/heads.py <that data folder> <folder> [which faces, counted from 0]   then tools/hair.py and tools/figure.tscn with the same <folder>.
Run tools/face_paint.py <that data folder> first if the pictures face.png and beard.png in assets/textures are to change.
Needs numpy, scipy and Pillow.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

import figure as F

D=os.path.join(sys.argv[1],'')
TEX=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/textures/')

def load():
    V=[];F={};g=''
    for l in open(D+'3dobjs/base.obj'):
        s=l.split()
        if not s: continue
        if s[0]=='v': V.append([float(x) for x in s[1:4]])
        elif s[0]=='g': g=s[1]
        elif s[0]=='f': F.setdefault(g,[]).append([int(q.split('/')[0])-1 for q in s[1:]])
    return np.array(V),{k:np.array(f) for k,f in F.items()}
BASE,G=load()
import glob
WHERE={os.path.basename(p)[:-7]:p for p in glob.glob(D+'targets/**/*.target',recursive=True)}
def target(n):
    o=np.zeros_like(BASE)
    for l in open(WHERE[n]):
        if l[0]=='#' or not l.strip(): continue
        s=l.split(); o[int(s[0])]=[float(x) for x in s[1:4]]
    return o
_c={}
def morph(spec):
    v=BASE.copy()
    for n,w in spec.items():
        for m in ([n] if n in WHERE else ['l-'+n,'r-'+n]):
            if m not in _c: _c[m]=target(m)
            v=v+w*_c[m]
    return v
def person(race,sex,age=0.0,fat=0.0,muscle=0.0,**more):
    """race: weights of caucasian, asian, african; sex 0 female 1 male; age 0 young 1 old"""
    s={}
    R=dict(zip(('caucasian','asian','african'),race))
    for g,gw in (('female',1-sex),('male',sex)):
        for a,aw in (('young',1-age),('old',age)):
            if gw*aw==0: continue
            for r,rw in R.items():
                if rw: s[f'{r}-{g}-{a}']=rw*gw*aw
            for m,mw in (('averagemuscle',1-abs(muscle)),('maxmuscle' if muscle>0 else 'minmuscle',abs(muscle))):
                for f,fw in (('averageweight',1-abs(fat)),('maxweight' if fat>0 else 'minweight',abs(fat))):
                    n=f'universal-{g}-{a}-{m}-{f}'
                    if mw*fw and n in WHERE: s[n]=s.get(n,0)+gw*aw*mw*fw
    more={'mouth_angles_up':.5,'eye_height2_incr':.25,**more}
    for k,w in more.items(): s[k.replace('_','-')]=w
    return s
PEOPLE=[
 person((1,0,0),1, chin_prominent_incr=.4, nose_scale_depth_incr=.2),
 person((.9,0,.1),1,.25,.55, head_round=.6, nose_volume_incr=.5, neck_double_incr=.3),
 person((1,0,0),1,.45,-.3, head_rectangular=.6, nose_hump_incr=.5, cheek_bones_incr=.5, nose_scale_vert_incr=.4),
 person((.9,.1,0),0,.0,0, mouth_lowerlip_volume_incr=.3, cheek_bones_incr=.3),
 person((1,0,0),1,.2,.1,.6, head_square=.7, chin_width_incr=.5, chin_cleft_incr=.4),
 person((0,0,1),1,.1, chin_bones_incr=.3),
 person((0,.1,.9),0,.0, cheek_bones_incr=.3),
 person((0,1,0),1,.1, head_oval=.3),
 person((.1,.9,0),0,.05, head_round=.2),
 person((.45,.1,.45),1,.0, nose_curve_convex=.3, cheek_bones_incr=.3),
 person((1,0,0),0,.75,.3, nose_scale_vert_incr=.2),
 person((.6,.2,.2),1,.95,.1, nose_hump_incr=.3, ear_scale_incr=.4),
 # women, as 3, 6, 8 and 10 are
 person((1,0,0),0,.0, head_oval=.5, cheek_bones_incr=.35, mouth_upperlip_volume_incr=.25, mouth_lowerlip_volume_incr=.25, nose_scale_vert_decr=.2),
 person((.5,0,.5),0,.05, head_oval=.3, cheek_bones_incr=.4, mouth_lowerlip_volume_incr=.2),
 person((.1,.9,0),0,.0,-.2, head_invertedtriangular=.4, cheek_bones_incr=.3, chin_width_decr=.3),
 person((.75,.25,0),0,.25,.2, head_square=.35, eye_scale_incr=.15, mouth_scale_horiz_incr=.3),
 person((0,.05,.95),0,.35,.3, head_round=.4, cheek_volume_incr=.3),
 person((1,0,0),0,.45,0, head_diamond=.35, nose_hump_incr=.25, mouth_laugh_lines_in=.3),
]
def frame_of(v):
    """from decimetres, facing +z, to metres round the head's middle, facing -z, with the eyes in one place"""
    e=[v[np.unique(G[f'helper-{s}-eye'])] for s in 'lr']
    c=[(a.min(0)+a.max(0))/2 for a in e]; m=(c[0]+c[1])/2
    return m,c
def fit(v,scale=.1):
    m,c=frame_of(v)
    f=lambda a:(np.asarray(a)-m)*scale*[-1,1,-1]+[0,.004,-.0665]
    return f(v),[f(x) for x in c]
SPAN,LOW,HIGH=1.75,-.16,.08
body=G['body']
# only the outside: MakeHuman's own map keeps the mouth's inside and the eye sockets apart
vt=[];FT=[];g=''
for l in open(D+'3dobjs/base.obj'):
    s=l.split()
    if not s: continue
    if s[0]=='vt': vt.append([float(x) for x in s[1:3]])
    elif s[0]=='g': g=s[1]
    elif s[0]=='f' and g=='body': FT.append([int(q.split('/')[1])-1 for q in s[1:]])
vt=np.array(vt); uvm=vt[np.array(FT)].mean(1)
ref,_=fit(morph(person((.5,.25,.25),.5)))
bc=ref[body].mean(1)
socket=(uvm[:,0]<.17)&(uvm[:,1]>.52)&(uvm[:,1]<.66)&(bc[:,1]>-.05)
mouth=(uvm[:,1]<.14)&(uvm[:,0]>.7)&(bc[:,1]>-.12)
out=~socket&(~mouth|(np.abs(bc-[0,-.063,-.075]).max(1)<.035))
keep=out&(ref[body][...,1].max(1)>-.215)
inside=mouth[keep]; quads=body[keep]
keep=(ref[quads][...,1].min(1)>-.24)&(np.abs(ref[quads][...,0]).max(1)<.13)
quads=quads[keep]; inside=inside[keep]
used,inv=np.unique(quads,return_inverse=True); Q=inv.reshape(-1,4)
def uv_of(p):
    a=np.arctan2(p[...,0],-(p[...,2]-.012)); return np.stack([np.clip(a/(2*SPAN)+.5,0,1),np.clip((HIGH-p[...,1])/(HIGH-LOW),0,2)],-1)
UV=uv_of(ref[used]); DARK=np.zeros(len(used)); DARK[np.unique(Q[inside])]=1; RIM=np.zeros(len(used)); RIM[np.intersect1d(np.unique(Q[inside]),np.unique(Q[~inside]))]=.6; DARK[np.unique(Q[~inside])]=0; UV[DARK>0]=[0,0]
_r=ref[used]; LIPS=np.where((np.abs(_r[:,0])<.004)&(np.abs(_r[:,1]+.0632)<.0016)&(_r[:,2]<-.075))[0]; LIPS=LIPS[np.argsort(_r[LIPS,2])[:4]]
def normals(v,q):
    n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); o=np.zeros_like(v)
    for i in range(4): np.add.at(o,q[:,i],n)
    return o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-12)
def split(v,q,extra=()):
    """One round of Catmull-Clark, so that the outline is smooth."""
    fc=v[q].mean(1); E={}; mid=[];ef=[]
    eid=np.empty(q.shape,int)
    for i,f in enumerate(q):
        for j in range(4):
            k=tuple(sorted((f[j],f[(j+1)%4])))
            if k not in E: E[k]=len(E); ef.append([])
            eid[i,j]=E[k]; ef[E[k]].append(i)
    e=np.array(list(E)); m=v[e].mean(1); edge=np.array([len(x)<2 for x in ef])
    fe=np.array([fc[x].mean(0) for x in ef]); ep=np.where(edge[:,None],m,(m+fe)/2)
    n=len(v); val=np.zeros(n); Fs=np.zeros_like(v); R=np.zeros_like(v); cnt=np.zeros(n)
    for j in range(4): np.add.at(Fs,q[:,j],fc); np.add.at(cnt,q[:,j],1)
    for j in range(2): np.add.at(R,e[:,j],m); np.add.at(val,e[:,j],1)
    Fs/=cnt[:,None]; R/=val[:,None]; k=val[:,None]; nv=(Fs+2*R+(k-3)*v)/k
    b=np.zeros(n,bool); b[e[edge].ravel()]=True
    Bs=np.zeros_like(v); bc=np.zeros(n)
    for j in range(2): np.add.at(Bs,e[edge][:,j],m[edge]); np.add.at(bc,e[edge][:,j],1)
    nv[b]=(v[b]+Bs[b]/bc[b][:,None])/2
    a=n+len(e)
    o=[np.stack([q[:,j],n+eid[:,j],a+np.arange(len(q)),n+eid[:,(j-1)%4]],-1) for j in range(4)]
    return np.concatenate([nv,ep,fc]),np.concatenate(o),(e,)
def lin(a,q,e): return np.concatenate([a,a[e].mean(1),a[q].mean(1)])
def mesh(i):
    v,c=fit(morph(PEOPLE[i])); v=v[used]
    # hats and hair are made for one skull: what sticks out of it above the brow goes in
    w=F.step(.036,.072,v[:,1]); w=np.maximum(w,F.step(.015,.05,v[:,2])*F.step(-.035,.01,v[:,1]))
    for _ in range(3):
        d=F.skull(v)+.0005; n=np.stack([F.skull(v+a)-F.skull(v-a) for a in np.eye(3)*1e-3],-1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
        v=v-n*(np.clip(d,-.006,1)*w)[:,None]
    # the clothes are made for one neck too
    w=F.step(-.105,-.150,v[:,1]); low=lambda p: F.neck(p)+.0012+.0030*F.step(-.130,-.165,p[...,1])
    for _ in range(4):
        d=low(v); n=np.stack([low(v+a)-low(v-a) for a in np.eye(3)*1e-3],-1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
        v=v-n*(np.clip(d,-.004,1)*w)[:,None]
    return v,c
def write(i,v,c,q,uv,dark):
    n=normals(v,q); t=np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
    out=np.einsum('ij,ij->i',np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]),n[t].sum(1))
    if (out>0).mean()>.5: t=t[:,::-1]
    if np.mean(np.einsum('ij,ij->i',n,v-[0,0,.0]))<0: n=-n; t=t[:,::-1]
    out=np.einsum('ij,ij->i',np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]),n[t].sum(1))
    t=np.where(out[:,None]>0,t[:,::-1],t)
    # behind the lips: nothing can be seen through them
    m=v[LIPS].mean(0); a,e=np.meshgrid(np.linspace(0,np.pi,17),np.linspace(-np.pi/2,np.pi/2,9),indexing='ij')
    s=np.stack([-np.cos(a)*np.cos(e),np.sin(e),-np.sin(a)*np.cos(e)],-1).reshape(-1,3)
    k0=len(v); v=np.concatenate([v,m+[0,0,.0255]+s*[.0265,.008,.022]]); n=np.concatenate([n,s]); uv=np.concatenate([uv,np.zeros((len(s),2))]); dark=np.concatenate([dark,np.ones(len(s))])
    j=(np.arange(16)[:,None]*9+np.arange(8)).ravel()+k0; f=np.concatenate([np.stack([j,j+1,j+9],-1),np.stack([j+1,j+10,j+9],-1)]); t=np.concatenate([t,f,f[:,::-1]])
    b=F.on_neck(v); top=np.argsort(-b,1)[:,:4]; k=np.take_along_axis(b,top,1); k/=k.sum(1,keepdims=True)
    o={'v':v.round(5).ravel().tolist(),'n':n.round(3).ravel().tolist(),'t':t.ravel().tolist(),'c':np.stack([dark,dark*0,dark*0],-1).round(2).ravel().tolist(),'uv':uv.round(5).ravel().tolist(),'b':top.ravel().tolist(),'w':k.round(3).ravel().tolist(),'at':F.HEAD}
    json.dump(o,open(f'{sys.argv[2]}/face_{i}.json','w'))
    # the part where a beard can grow, on its own
    g=GROW[np.clip((uv[:,1]*GROW.shape[0]).astype(int),0,GROW.shape[0]-1),np.clip((uv[:,0]*GROW.shape[1]).astype(int),0,GROW.shape[1]-1)].max(-1)*(1-dark)
    tt=t[(g[t]>8).any(1)&(dark[t]<.4).all(1)]; u2,iv=np.unique(tt,return_inverse=True)
    o={'v':v[u2].round(5).ravel().tolist(),'n':n[u2].round(3).ravel().tolist(),'t':iv.ravel().tolist(),'c':[0]*(len(u2)*3),'uv':uv[u2].round(5).ravel().tolist()}
    json.dump(o,open(f'{sys.argv[2]}/fuzz_{i}.json','w'))
    return len(v),len(t)
def ear(v):
    """Where the arm of glasses goes: over the top of the ear, close to the head, and how wide the head is on the way there."""
    r=v[(v[:,0]>0)&(v[:,2]>-.002)&(v[:,2]<.036)&(np.abs(v[:,1])<.04)]
    e=r[F.skull(r)>.0045]; top=e[np.argmax(e[:,1])]
    by=r[(np.hypot(r[:,2]-top[2],r[:,1]-top[1]-.006)<.011)&(F.skull(r)<.003)]
    w=v[(np.abs(v[:,1]-top[1])<.010)&(v[:,2]>-.070)&(v[:,2]<-.004)]
    return np.array([by[:,0].max()+.0026,top[1]+.0022,top[2]]),np.abs(w[:,0]).max()
if __name__=='__main__':
    GROW=np.asarray(Image.open(TEX+'beard.png'))
    eyes=[]; ears=[]; wide=[]
    for i in [int(a) for a in sys.argv[3:]] or range(len(PEOPLE)):
        v,c=mesh(i); v2,q2,(e,)=split(v,Q); print(i,write(i,v2,c,q2,lin(UV,Q,e),np.maximum((lin(DARK,Q,e)>.4)*1.0,lin(RIM,Q,e))))
        a,b=ear(v); ears.append(a.round(4).tolist()); wide.append(round(float(b),4))
        eyes.append([round(float(x),4) for x in np.abs(c[1])*[1,1,-1]])
    print('eyes',eyes); print('ears',ears); print('wide',wide)  # EYES, EARS and WIDE in scripts/figure.gd
