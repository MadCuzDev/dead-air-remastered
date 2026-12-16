"""Procedural surface synthesis in material space. Run from project root."""
import numpy as np
from scipy import ndimage as nd
from PIL import Image,ImageDraw
R=np.random.default_rng(603)
N=1536
y,x=np.mgrid[:N,:N].astype('f')/N
def noise(n,m=None):
 m=m or n
 return nd.map_coordinates(R.standard_normal((n,m),dtype='f'),[y*n,x*m],order=1,mode='grid-wrap')
def fb(n):
 return sum(noise(n*2**i)*(.71**i) for i in range(7))
def sat(x):return np.clip(x,0,1)
def blend(a,b,t):return a+(np.array(b,dtype='f')-a)*t[:,:,None]
def tint(rgb,f):return np.array(rgb,dtype='f')*f[:,:,None]
def save(k,c):
 im=Image.fromarray(np.uint8(np.clip(c,0,255)))
 im.save('game/art/'+k+'.jpg',quality=95,subsampling=0)
def bump(k,c,h,rough):
 save(k,c)
 dy,dx=np.gradient(nd.gaussian_filter(h,.72,mode='wrap'))
 v=1/np.sqrt(1+dx*dx+dy*dy)
 save(k+'_nr',np.dstack([127-126*dx*v,127+126*dy*v,sat(rough)*255]))
def line(x,w,n=1):return sat((w-np.abs((x*n+.5)%1-.5)/n)*N+.5)
def spots(x,y,r):return sat((r-np.hypot(x,y))*N+.5)
def cuts():
 img=Image.new('L',(N,N))
 d=ImageDraw.Draw(img)
 for j in range(1800):
  a,b=R.integers(0,N,2); r=R.exponential(.021)*N
  d.line((a,b,a+r*np.cos(j),b+r*np.sin(j)),int(R.uniform(30,233)),int(R.uniform(1,2.6)))
 return np.asarray(img,dtype='f')/255
p=fb(9); q=fb(32); g=noise(N)
sc=cuts(); stain=fb(4); s=fb(15); drip=noise(5,165)+noise(3,63)+noise(13,650)*.6
crack=sat((p+.52*q+g*.2-1.83)*3)
rust=tint([118,56,26],1+q*.22+p*.12+g*.085)
# Weathered brushed metal and leather variation for small-scale geometry.
save('patina',np.dstack([125+35*p+14*q+20*g,255*sat(crack+sc*.62),126+34*q+25*g+16*noise(855,5)]))
# Rolled pressure hull. Rounded panel joints, drip lines and exposed oxide.
for name,accent in [('hull',[48,82,82]),('hull2',[126,54,25])]:
 seam=np.maximum(line(x,.002,3),line(y-.12,.002,2))
 rim=np.maximum(line(x,.006,3),line(y-.12,.006,2))
 dist=np.minimum(np.abs((x*3+.5)%1-.5)/3,np.abs(((y-.12)*2+.5)%1-.5)/2)
 bleed=np.exp(-dist*52)
 runs=sat((drip-.76+p*.2)*1.5)*np.exp(-((y-.12)% .5)*6)
 edge=sat(bleed*(1.6+.46*p+q*.4))
 paint=sat((.5-y)*N)
 c=blend(tint(accent,1+.093*q),[156,151,132],paint)
 stripe=sat((.012-abs(y-.475))*N)
 c=blend(c,[201,119,43],stripe)
 oxide=sat(crack*.45+edge*sat((1+q+p)*.85)+.8*runs)
 c=blend(c,rust,oxide)
 c=blend(c,[38,32,29],seam)
 c=blend(c,[185,176,144],sc*.43)
 c*=np.clip(1+.06*p+.065*q+g*.048-.3*bleed-.4*runs-.52*np.exp(-y*17)-.78*np.exp(-(1-y)*10),.12,1.6)[:,:,None]
 bolt=spots(abs(x*3%1-.5)-.45,abs((y-.12)*2%1-.5)-.458,.014)
 c=blend(c,[56,52,48],bolt)
 bump(name,c,.28*p+.14*q+.057*g+.2*rim-5*seam-.46*oxide-.56*sc+2.5*bolt,.54+.06*q+.05*p-.31*runs)
# Wet anti-slip steel, lapped seams, diamond tread and drains.
strip=abs(x-.5)
joint=np.maximum(line(x,.0023,3),line(y,.0023,3))
rim=np.maximum(line(x,.006,3),line(y,.006,3))
c=tint([77,83,83],1+.1*p+.12*q+.08*g)
c=blend(c,[28,32,31],rim*.72)
c=blend(c,[16,18,19],joint)
r=abs((x*3)%1-.5)-.456
o=abs((y*3)%1-.5)-.456
bolts=spots(r,o,.015)
c=blend(c,[24,25,25],spots(r,o,.025));c=blend(c,[99,103,100],bolts)
label=(line(x-.183,.009)+line(x+.183,.009)+line(x-.207,.002)+line(x+.207,.002))
label*=sat(1.1+q*.56-sc-2*crack)
c=blend(c,[212,143,50],label)
drain=(strip>.427)&(strip<.486)
slot=drain*line(y,.0064,48)
c=blend(c,[12,17,16],slot)
tread=sat((.003-np.abs((x+y+.015)% .03-.015))*N)*sat((.009-np.abs((x-y+.015)% .03-.015))*N)*(strip>.338)*(strip<.416)
c=blend(c,[120,131,125],tread*.75)
c=blend(c,rust,crack*.69)
c=blend(c,[147,154,141],sc*.4)
puddle=sat((stain+.21*p+.07*q+.48)*6)*sat((.425-strip)*55)
c*= (1-.41*puddle-.15*rim)[:,:,None]
h=(.48*p+.2*q+.086*g-.3*sc+.08*noise(1500,45))*(1-.976*puddle)+.47*puddle
h+= -3*joint-1.1*rim+1.85*bolts-3*slot+1.3*tread+.25*label
bump('plate',c,h,(.4+.081*q+.04*p)*(1-.82*puddle)+.04+.15*slot)
# Low-frequency fields for steam and spray
save('vapor',np.dstack([sat(.4+p*.26),sat(.48+stain*.28),sat(.5+s*.22)])*255)
