import numpy as np
from scipy import ndimage as nd,signal
from scipy.io import wavfile
from PIL import Image
rng=np.random.default_rng(224)
n=768
y,x=np.mgrid[0:n,0:n]/n
def noise(a,b=None):
 b=b or a
 return nd.map_coordinates(rng.normal(size=(a,b)),[y*a,x*b],mode='grid-wrap',order=1)
p=noise(6)*.4+noise(16)*.3+noise(50)*.22+noise(180)*.17+noise(n)*.13
q=noise(8,180)*.25+noise(3,64)*.3+noise(64)*.2+noise(n)*.15
def save(k,c):
 Image.fromarray(np.clip(c,0,255).astype('uint8')).save('game/art/'+k+'.jpg',quality=94)
def paint(c,mask,col):
 c[mask]=col
for k in ['wall','deck','roof','iron','hazard']:
 c=np.empty((n,n,3))
 c[:]=[120,126,119]
 if k=='wall':
  c[:]=[171,164,132]
  paint(c,y>.55,[43,84,80]);paint(c,abs(y-.52)<.012,[158,68,32])
  paint(c,(x%.25<.003)|(y%.125<.004),[64,67,61])
  paint(c,(x%.25>.247)|(y%.125>.122),[145,142,124])
  c*=np.clip(1.1-np.exp(-y*9)*.82-np.exp((y-1)*10)*.93,.18,1)[:,:,None]
  q2=q+np.exp(-y*8)*noise(3,110)*.8
 elif k=='deck':
  c[:]=[84,88,83]
  paint(c,((x%.5)<.006)|((y%.5)<.006),[22,24,23])
  paint(c,(abs(x-.5)>.41)&(abs(x-.5)<.43)&(p<.45),[219,159,55])
  paint(c,((abs(x%.5-.25)-.22)**2+(abs(y%.5-.25)-.22)**2)<.00004,[23,25,23])
  paint(c,(abs(x-.5)<.062)&(y%.021<.013),[17,19,16])
  q2=noise(55)*.15
 elif k=='roof':
  c[:]=[62,65,62];paint(c,x%.0625<.008,[35,35,35])
  q2=q
 else:
  c[:]=[143,126,102]
  if k=='hazard':
   c[:]=[247,156,44];paint(c,(x+y)%.25<.125,[20,19,16])
  q2=q
 c*=np.clip(1+p[:,:,None]*.27+q2[:,:,None]*.33,.08,1.5)
 rust=np.clip((p+q2*.7-.57)*3,0,1)[:,:,None]
 c=c*(1-rust)+rust*np.array([108,49,22])*np.clip(.85+q[:,:,None],.18,1.35)
 save(k,c)
r=np.hypot(x-.5,y-.5)*2
Image.fromarray(np.uint8(np.clip(255*(np.exp(-r*5)-.007)*(1-r),0,255))).resize((128,128)).save('game/art/glow.png')
fs=24000
def init(t):
 global s,w
 s=np.arange(int(fs*t))/fs
 w=rng.normal(size=len(s))
def band(a,b):return signal.sosfilt(signal.butter(3,[a,b],fs=fs,btype='bandpass',output='sos'),w)*np.sqrt(fs/(b-a))
def tone(h):return np.sin(2*np.pi*h*s)
def send(name,z,gain=.8,rev=.3):
 if rev:
  impulse=rng.normal(size=fs*2)*np.exp(-np.arange(fs*2)/fs*3.6)*.013
  impulse[0]=0
  z=np.pad(z,(0,len(impulse)-1))+signal.fftconvolve(z,impulse)*rev
 z*=np.clip(scaled:=np.minimum(np.arange(len(z)),np.arange(len(z))[::-1])/120,0,1)
 wavfile.write('game/audio/'+name+'.wav',fs,np.int16(32000*z/np.max(abs(z))*gain))
init(24)
send('drone',.55*tone(48)+.35*tone(48.25)+.13*tone(96)+.09*tone(145)+band(32,88)*.38+band(150,520)*.08+band(560,810)*.03*(1+tone(.125))+band(2700,7000)*.014+tone(293+.16*tone(.17))*.07, .59,0)
init(.38)
send('step',(band(60,180)*2+band(1400,3900)*.28)*np.exp(-s*17)+band(450,1800)*.23*np.exp(-((s-.09)*22)**2),.65,.24)
send('switch',w*np.exp(-s*62)+tone(643)*np.exp(-s*48),.5)
send('ping',tone(780)*np.exp(-s*10)+tone(1170)*np.exp(-s*12),.6)
init(3.1)
send('lock',sum(tone(v)*np.exp(-abs(s-i*.135)*3.3)*(s>=i*.135) for i,v in enumerate([330,495,660,990]))+band(80,250)*np.exp(-s*9),.7,.7)
send('impact',band(35,89)*np.exp(-s*3)+.7*band(120,720)*np.exp(-s*5)+sum(tone(h)*np.exp(-s*2)*.19 for h in [122,223,251,369,570]),1,.9)
send('whisper',band(580,2700)*(.3+tone(4.2)*.24)*np.sin(s)**2+tone(166+tone(1.8)*.5)*.13,.45,1)
send('scream',np.tanh(1.5*tone(91-13*s+tone(11)*.3)+tone(203-24*s)+tone(327-45*s)+band(120,670)*.48)*np.exp(-s*.9)+band(1600,4700)*.28*np.exp(-s*2),.9,.67)
init(1.7)
send('static',band(200,3500)*(.6+.15*tone(12)),.35,0)
send('pulse',tone(51)*(np.exp(-s*15)+.7*np.exp(-abs(s-.18)*20)),.94,.18)
