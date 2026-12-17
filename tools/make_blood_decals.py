# Purpose: (depth pass 2026-12-17, zombie-island decorations) draws the three blood-stain decal textures of the overrun
# island villages into assets/decor/ (RGBA, 512 px): blood_pool, blood_splatter, blood_drag. Dark, drying at the rim.
# Run: python3 tools/make_blood_decals.py   Dependencies: numpy, opencv-python, Pillow.
import os
import numpy as np, cv2
from PIL import Image
N=512
def noise(seed, scale):
    r=np.random.default_rng(seed); acc=np.zeros((N,N),np.float32); amp=1.0; tot=0
    for o in range(5):
        s=max(2,int(N/scale*2**o)); g=r.random((s,s)).astype(np.float32)
        acc+=cv2.resize(g,(N,N),interpolation=cv2.INTER_CUBIC)*amp; tot+=amp; amp*=0.5
    return acc/tot
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)/N-0.5
def colour(mask, seed):
    n=noise(seed+50,6)
    edge=cv2.GaussianBlur(mask,(0,0),6); dry=np.clip((mask-edge)*4+0.0,0,1)  # darker drying rim
    dark=np.clip(0.55+0.5*n-0.35*dry,0.2,1.0)
    rgb=np.stack([0.3*dark,0.035*dark,0.025*dark],-1)  # stored as seen on screen: dark, dried red
    a=np.clip(mask,0,1)*np.clip(0.75+0.3*n,0,1)
    img=np.concatenate([rgb,a[...,None]],-1)
    return (np.clip(img,0,1)*255).astype(np.uint8)
def blobs(seed, centres):
    m=np.zeros((N,N),np.float32)
    for cx,cy,r in centres:
        m=np.maximum(m,np.clip(1-np.hypot(xx-cx,yy-cy)/r,0,1))
    n=noise(seed,5)
    return np.clip((m+ (n-0.5)*0.9 -0.18)*7,0,1)*np.clip(m*12,0,1)
r=np.random.default_rng(1)
pool=blobs(3,[(0,0,0.33),(0.12,0.08,0.2),(-0.14,-0.06,0.18)]+[(r.uniform(-.42,.42),r.uniform(-.42,.42),r.uniform(.015,.035)) for _ in range(14)])
r=np.random.default_rng(2)
spl=[(0.0,0.0,0.14)]
for _ in range(60):
    a=r.uniform(0,6.28); d=r.uniform(0.08,0.44)**1.2; spl.append((np.cos(a)*d,np.sin(a)*d,r.uniform(0.008,0.04)*(1.1-d)))
splat=blobs(4,spl)
r=np.random.default_rng(3)
drag=[]
for k in range(40):
    t=k/39; drag.append((-0.38+0.76*t, 0.08*np.sin(t*5)+r.uniform(-.02,.02), 0.11*(1-0.6*t)+r.uniform(0,0.02)))
dm=blobs(5,drag)
g=np.random.default_rng(9).random((N,8)).astype(np.float32); streak=cv2.resize(g,(N,N),interpolation=cv2.INTER_CUBIC)  # streaks along the drag
streak=np.clip((streak-0.3)*2.2,0,1)
dm=np.clip(dm*(0.55+0.45*streak),0,1)
for name,m,s in (("blood_pool",pool,10),("blood_splatter",splat,11),("blood_drag",dm,12)):
    Image.fromarray(colour(m.astype(np.float32),s),'RGBA').save(os.path.join(os.path.dirname(__file__),'..','assets','decor','%s.png'%name))
