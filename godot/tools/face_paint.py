"""Paints what all heads share: assets/textures/face.png (lips, brows and lashes, warmth, the line of the mouth), beard.png (where a beard, a goatee
and a moustache grow) and lines.png (wrinkles, and the folds round the mouth and eyes). Usage: python3 tools/face_paint.py <MakeHuman data folder>; see tools/heads.py.
"""
from PIL import ImageDraw
from scipy.interpolate import LinearNDInterpolator
from scipy.ndimage import gaussian_filter

from heads import *

W,H=2048,1408
s=(np.arange(W)+.5)/W; t=(np.arange(H)+.5)/H
front=(np.abs(UV[:,0]-.5)<.46)&(DARK==0)&(ref[used][:,1]>-.155)
f=LinearNDInterpolator(UV[front],ref[used][front][:,:2])
gs,gt=np.meshgrid(s[::4],t[::4]); P=f(gs,gt)
def big(a,fill): 
    a=np.where(np.isnan(a),fill,a).astype(np.float32); return np.asarray(Image.fromarray(a).resize((W,H),Image.BICUBIC))
nan=np.isnan(P[...,0])
X=big(P[...,0],9.);Y=big(P[...,1],9.)
bad=np.asarray(Image.fromarray(nan.astype(np.uint8)*255).resize((W,H)))>10
X=np.where(bad,np.sign(np.linspace(-1,1,W))[None]*.2,X); Y=np.where(bad,(HIGH-t*(HIGH-LOW))[:,None],Y)
ax=np.abs(X); st=F.step
# lips
q=np.clip(ax/.0232,0,1)
line=-.0630-.0016*q**3+.0004*np.cos(X*500)*(1-q)
up=.0074*(1-q**1.9)*(1-.17*np.exp(-(X/.0034)**2)); low=.0104*(1-q**2.6)
u=np.where(Y>line,(Y-line)/np.maximum(up,1e-5),(line-Y)/np.maximum(low,1e-5))
lips=(1-st(.80,1.10,u))*(q<1)
lips=gaussian_filter(lips.astype(np.float32),2.5)
seam=np.exp(-((Y-line)/.0007)**2)*(1-st(.90,.995,q))
# warmth: cheeks, nose, round the nostrils, under the eyes
g=lambda x,y,rx,ry:np.exp(-(((ax-x)/rx)**2+((Y-y)/ry)**2))
warm=.55*g(.043,-.028,.017,.015)+.55*g(0,-.030,.013,.010)+.35*g(.014,-.036,.006,.007)+.30*g(.030,-.0060,.014,.0045)+.25*g(0,-.092,.014,.010)
warm=np.clip(warm,0,1)
rng=np.random.default_rng(4)
# brows and lashes: hairs, drawn four times as large
k=2; im=Image.new('L',(W*k,H*k),0); d=ImageDraw.Draw(im)
from scipy.spatial import cKDTree
from scipy.ndimage import binary_dilation
bad=binary_dilation(bad,iterations=24)
ok=~bad[::2,::2]; sx,sy=np.meshgrid(s[::2],t[::2]); T=cKDTree(np.stack([X[::2,::2][ok],Y[::2,::2][ok]],-1)); SP=np.stack([sx[ok],sy[ok]],-1)
def px(p): return SP[T.query(p)[1]]*[W*k,H*k]
def px_fine(P0):  # smooth the look-up
    dd,ii=T.query(P0,k=4); w=1/np.maximum(dd,1e-7); return (SP[ii]*w[...,None]).sum(-2)/w.sum(-1)[...,None]*[W*k,H*k]
for sd in (-1,1):
    n=520
    a=rng.random(n)**.9; mid=np.interp(a,[0,.25,.6,.85,1],[.0175,.0205,.0245,.0235,.0205]); half=np.interp(a,[0,.1,.5,1],[.0024,.0036,.0030,.0008])
    r=rng.uniform(-1,1,n); x=.0125+a*.0385; y=mid+r*half
    ang=np.interp(a,[0,.2,.5,1],[1.25,.75,.30,-.25])-r*.35+rng.normal(0,.12,n); L=rng.uniform(.0045,.0085,n)*np.interp(a,[0,.6,1],[.9,1.1,.8])
    pts=np.stack([np.stack([sd*(x+np.cos(ang)*L*z+.0),y+np.sin(ang)*L*z-.0012*z*z],-1) for z in (0,.5,1)],1)
    PX=px_fine(pts)
    for p in PX:
        if np.abs(np.diff(p,axis=0)).max()>90: continue
        c=int(rng.integers(120,235)); d.line([tuple(p[0]),tuple(p[1])],fill=c,width=3); d.line([tuple(p[1]),tuple(p[2])],fill=int(c*.7),width=2)
brow=np.asarray(im.resize((W,H),Image.BOX)).astype(np.float32)/255
soft=np.zeros_like(X); a=np.clip((ax-.0125)/.0385,0,1); mid=np.interp(a,[0,.25,.6,.85,1],[.0175,.0205,.0245,.0235,.0205]); half=np.interp(a,[0,.1,.5,1],[.0024,.0036,.0030,.0008])
soft=np.exp(-((Y-mid-.0008)/(half*1.1))**2)*(ax>.011)*(ax<.0525)
brow=np.clip(brow*1.0+.30*soft,0,1)
# the roots of the lashes, along the lids
for hi,cx,ys,wd,much in ((1,[.0165,.021,.028,.035,.040,.0425],[.0020,.0052,.0068,.0064,.0046,.0030],.0010,.85),(0,[.020,.028,.036,.0415],[-.0008,-.0016,-.0010,.0016],.0006,.35)):
    yl=np.interp(ax,cx,ys)
    brow=np.maximum(brow,much*np.exp(-((Y-yl)/wd)**2)*st(cx[0],cx[0]+.004,ax)*(1-st(cx[-1],cx[-1]+.0015,ax)))
# beards
rough=gaussian_filter(rng.normal(0,1,X.shape),6); rough=rough/rough.std()*.0012
Yr=Y+rough; axr=ax+rough
lipmask=1-st(.35,.75,(1-st(.95,1.25,u))*(q<1))
top=np.interp(axr,[0,.021,.030,.045,.058,.066,.073,.082],[-.0765,-.066,-.060,-.053,-.040,-.022,.000,.006])
bot=np.interp(axr,[0,.030,.048,.062,.072,.080],[-.118,-.111,-.098,-.080,-.062,-.055])
zone=(1-st(-.003,.0015,Yr-top))*st(-.004,.004,Yr-bot)*(1-st(1.20,1.52,np.abs(np.linspace(0,1,W)-.5)[None]*2*SPAN+rough*20+np.clip(-.03-Y,0,.05)*3)) # thins out towards the ear and the corner of the jaw
cy=.0024+np.interp(axr,[0,.004,.012,.020,.028],[-.0505,-.0495,-.0505,-.0550,-.0640]); hh=np.interp(axr,[0,.004,.012,.020,.028],[.0038,.0046,.0046,.0036,.0014])
tache=np.clip((1-np.abs(Y+rough*.3-cy)/hh)*2.2,0,1)*(ax<.0285)
link=np.clip((1-np.abs(axr-np.interp(Y,[-.09,-.075,-.060],[.021,.0265,.0275]))/.0036)*2.0,0,1)*(Y<-.0595)*(Y>-.092)
chin=np.clip((1-((axr/.0225)**2+((Yr+.0960)/.0195)**2))*4,0,1)
under=1-.8*g(.015,-.0785,.007,.0045)
beard=np.clip(np.maximum(np.maximum(zone,tache),link),0,1)*lipmask*under
goat=np.clip(np.maximum(np.maximum(chin,tache),link),0,1)*lipmask
noLip=lipmask
G2=[gaussian_filter(z.astype(np.float32),3.5) for z in (beard,goat,tache*noLip)]
for z in G2: z[bad]=0
A=np.stack([lips,brow,warm,seam],-1); A[bad]=0
for z in (A,):  # nothing at the edges, where the back of the head is
    z[:, :6]=0; z[:, -6:]=0; z[:6]=0; z[-6:]=0
Image.fromarray((np.clip(A,0,1)*255).astype(np.uint8)).save(TEX+'face.png')
B=np.stack(G2,-1); B[:,:6]=0;B[:,-6:]=0;B[:6]=0;B[-6:]=0
Image.fromarray((np.clip(B,0,1)*255).astype(np.uint8)).resize((512,352),Image.BOX).save(TEX+'beard.png')

# lines in the skin: each is a path of (x, y) in metres on one side of the face, with how deep and how wide it is
lined=np.zeros_like(X)
def crease(pts,deep,wide,wobble=.0004,both=True):
    global lined
    pts=np.array(pts); t_=np.linspace(0,1,700); k=np.linspace(0,1,len(pts))
    from scipy.interpolate import PchipInterpolator
    c=np.stack([PchipInterpolator(k,pts[:,j])(t_) for j in (0,1)],-1); c+=np.stack([np.sin(t_*17+pts[0,1]*900),np.cos(t_*13+pts[0,0]*900)],-1)*wobble
    d=np.full(X.shape,9.); f=np.zeros(X.shape)
    lo,hi=c.min(0)-wide*5,c.max(0)+wide*5; A_=ax if both else X
    in_=(A_>lo[0])&(A_<hi[0])&(Y>lo[1])&(Y<hi[1])&~bad
    dd,ii=cKDTree(c).query(np.stack([A_[in_],Y[in_]],-1))
    ends=np.sin(np.pi*t_)**.8
    lined[in_]-=deep*ends[ii]*np.exp(-(dd/wide)**2)
for y,dp in ((.0400,.9),(.0475,1.0),(.0555,.8),(.0630,.5)): crease([(-.040,y-.004),(-.022,y+.001),(0,y-.0012),(.021,y+.0012),(.041,y-.0035)],.00045*dp,.0011,.0007,False)  # the forehead
crease([(.0052,.0175),(.0062,.0235),(.0056,.0300)],.00050,.0011)  # between the brows
for a in ((.0050,.0085),(.0035,.0030),(.0010,-.0040),(.0000,-.0085)): crease([(.0455,a[0]),(.0500,(a[0]+a[1])/2+.0006),(.0560,a[1])],.00035,.0008,.0002)  # beside the eyes
crease([(.0160,-.0060),(.0230,-.0105),(.0320,-.0115),(.0400,-.0075)],.00055,.0016,.0002)  # under them
crease([(.0180,-.0120),(.0260,-.0170),(.0350,-.0175)],.00030,.0016,.0002)
crease([(.0165,-.0370),(.0225,-.0450),(.0275,-.0560),(.0290,-.0660)],.00100,.0022,.0002)  # from the nose to the corners of the mouth
crease([(.0265,-.0660),(.0280,-.0740),(.0265,-.0820)],.00060,.0018,.0002)
crease([(0,-.0815),(.0080,-.0822),(.0150,-.0850)],.00060,.0022,.0001)  # over the chin
for y in (-.122,-.135): crease([(-.050,y+.006),(-.025,y),(0,y-.002),(.025,y),(.050,y+.006)],.00055,.0014,.0006,False)
# lips are ribbed
ribs=gaussian_filter(rng.normal(0,1,X.shape).astype(np.float32),(16,1.6)); ribs/=ribs.std()
lined+=lips*ribs*.00007
lined=gaussian_filter(lined,1.0)
px,py=.27/W,.24/H
gx=(np.roll(lined,-1,1)-np.roll(lined,1,1))/(2*px); gy=-(np.roll(lined,-1,0)-np.roll(lined,1,0))/(2*py)
light=np.clip(.909+gaussian_filter(lined,2)*260,.35,1)
L=np.stack([gx*.5+.5,gy*.5+.5,light],-1); L[bad]=[.5,.5,.909]
Image.fromarray((np.clip(L,0,1)*255+.5).astype(np.uint8)).resize((1024,704),Image.BOX).save(TEX+'lines.png')
