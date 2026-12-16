"""Mesh authoring toolkit. Y up, +Z faces the viewer. Units in metres."""
import numpy as np, math,struct,os
from math import sin,cos,pi,tau
from scipy.spatial.transform import Rotation
from scipy.interpolate import CubicSpline
R=np.random.default_rng(925)
A=np.array
def unit(a):return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1.e-10)
def mat(rgb,r=.44,m=.3):return (*[int(rgb[i:i+2],16)/255 for i in (0,2,4)],r,m)
black=mat('101417',.52,.17); rubber=mat('1d2021',.66,0);steel=mat('929189',.36,.8);iron=mat('414647',.43,.64);orange=mat('ce5922',.41,.27);ivory=mat('cfc8ad',.41,.26); brass=mat('ba8346',.35,.64);yellow=mat('da9125');teal=mat('336160');red=mat('91291c'); cloth=mat('323532',.82,0);cyan=mat('64ffde',-3);amber=mat('ff742a',-4); white=mat('fff1cd',-3)
V=[];F=[];count=0
def emit(v,n,f,c,edge=0):
 global count
 v=v.reshape(-1,3); n=unit(n.reshape(-1,3))
 f=np.asarray(f).reshape(-1,3)
 a,b,d=v[f].transpose(1,0,2)
 flip=(np.cross(b-a,d-a)*n[f].sum(axis=1)).sum(axis=1)>0
 f[flip]=f[flip,::-1]
 attr=np.zeros((len(v),6));attr[:,:3]=c[:3]; attr[:,3]=edge;attr[:,4:]=c[3:]
 V.append(np.hstack([v,n,attr]));F.append(f+count);count+=len(v)
def save(k):
 global count
 v=np.vstack(V).astype('<f4');f=np.vstack(F).astype('<i4')
 assert np.isfinite(v).all()
 with open('game/models/'+k+'.meshdata','wb') as h:
  h.write(struct.pack('<ii',len(v),f.size))
  for a in (v[:,:3],v[:,3:6],v[:,6:10],v[:,10:12],f):h.write(a.tobytes())
 print(k,len(f),flush=True)
 V.clear();F.clear();count=0
def grid(i,j,loop=True):
 a,b=np.mgrid[:i-1,:(j if loop else j-1)]
 p=a*j+b;q=a*j+(b+1)%j
 return np.stack([p,q,q+j,p,q+j,p+j],-1).reshape(-1,3)
def box(p,s,c=steel,r=0,rot=(0,0,0)):
 e=A(s)*.5; r=min(r,min(e)*.95);m=Rotation.from_euler('xyz',rot).as_matrix()
 # Sample a rounded cuboid by projecting its faces to a fillet.
 for axis in range(3):
  a,b=(axis+1)%3,(axis+2)%3
  def span(size):return [-size,-size+r,size-r,size] if r else [-size,size]
  aa,bb=np.meshgrid(span(e[a]),span(e[b]))
  for sign in [-1,1]:
   v=np.empty((aa.size,3));v[:,axis]=e[axis]*sign;v[:,a]=aa.ravel();v[:,b]=bb.ravel()
   n=np.zeros_like(v);n[:,axis]=sign
   if r:
    anchor=np.clip(v,-e+r,e-r);n=unit(v-anchor);v=anchor+n*r
   emit(p+v@m.T,n@m.T,grid(*aa.shape,False),c,(1-abs(n[:,axis]))*2.5)
def tube(path,r,c=iron,k=10,samples=0,cap=True):
 v=np.array(path,dtype=float)
 rad=np.broadcast_to(r,(len(v),))
 if samples:
  u=np.arange(len(v));w=np.linspace(0,len(v)-1,samples)
  v=CubicSpline(u,v,axis=0)(w);rad=np.interp(w,u,rad)
 t=unit(np.gradient(v,axis=0))
 h=np.eye(3)[abs(t[0]).argmin()]
 z=[]
 for d in t:
  h=unit(h-d*np.dot(d,h));z.append(h)
 z=A(z);q=np.cross(t,z)
 a=np.arange(k)*tau/k
 n=z[:,None,:]*np.cos(a)[None,:,None]+q[:,None,:]*np.sin(a)[None,:,None]
 pts=v[:,None,:]+rad[:,None,None]*n
 slope=np.gradient(rad)/np.maximum(np.linalg.norm(np.gradient(v,axis=0),axis=1),1e-7)
 emit(pts,n-t[:,None,:]*slope[:,None,None],grid(len(v),k),c)
 if cap:
  for i in [0,-1]:
   emit(pts[i],np.tile(t[i]*(-1 if i==0 else 1),(k,1)),[[0,j,j+1] for j in range(1,k-1)],c)
def tor(p,r,w,c=steel,axis=2,k=32,l=8,ratio=1):
 a=np.arange(k+1)*tau/k
 v=np.tile(p,(k+1,1)).astype(float)
 v[:,(axis+1)%3]+=np.cos(a)*r;v[:,(axis+2)%3]+=np.sin(a)*r*ratio
 tube(v,w,c,l,cap=False)
def form(rings,c,k=32,samples=0,crinkle=0):
 # Rings are y, x radius, z radius, offset x, offset z.
 data=np.array([list(a)+[0.]*(5-len(a)) for a in rings],float)
 if samples:data=CubicSpline(np.arange(len(data)),data,axis=0)(np.linspace(0,len(data)-1,samples))
 y,w,d,x,z=data.T[:,:,None]
 a=np.arange(k)[None,:]*tau/k
 wrinkle=1+crinkle*(.52*np.sin(y*115+3*np.cos(a*3+y*10))+.21*np.sin(y*281+a*4)+.32*np.cos(a*12+y*15))
 v=np.stack([x+w*np.cos(a)*wrinkle,y+0*a,z+d*np.sin(a)*wrinkle],2)
 n=np.cross(np.gradient(v,axis=0),np.roll(v,-1,axis=1)-np.roll(v,1,axis=1))
 emit(v,n,grid(len(data),k),c)
def ell(p,s,c=black,rot=(0,0,0),k=20):
 a=np.arange(k)*tau/k;b=np.linspace(.001,pi-.001,k//2+1)[:,None]
 n=np.stack([np.cos(a)*np.sin(b),np.cos(b)+a*0,np.sin(a)*np.sin(b)],-1)
 m=Rotation.from_euler('xyz',rot).as_matrix()
 emit(p+(n*s)@m.T,(n/s)@m.T,grid(len(b),k),c)
def screw(x,y,z,r=.012):
 tube([(x,y,z),(x,y,z+r*.5)],r,steel,6)
 box((x,y,z+.51*r),(1.32*r,.24*r,.08*r),black,0,(0,0,x+y))
