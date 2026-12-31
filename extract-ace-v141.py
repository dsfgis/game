"""Cut the V141 card effects from the supplied gameplay clip, plus local foley.
Run with the reference mp4 as the only argument. No voice or soundtrack stems."""
from pathlib import Path
import argparse, subprocess, wave
import numpy as np

base=Path(__file__).resolve().parent
ff=base/'.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
out=base/'Audio-V141'
out.mkdir(exist_ok=True)
parser=argparse.ArgumentParser()
parser.add_argument('recording',type=Path)
path=parser.parse_args().recording
fs=44100

def trim(p,t,n):
    x=np.frombuffer(subprocess.check_output([str(ff),'-v','error','-i',str(p),'-vn','-ss',str(t),'-t',str(n+.002),
        '-ac','1','-ar',str(fs),'-f','f32le','pipe:1']),'<f4').astype(float)
    return np.pad(x,(0,max(0,round(n*fs)-len(x))))[:round(n*fs)]

def shape(x,lo,hi):
    f=np.fft.rfftfreq(len(x),1/fs)
    y=np.fft.rfft(x)/np.sqrt((1+(lo/np.maximum(f,1))**6)*(1+(f/hi)**8))
    return np.fft.irfft(y,len(x))

def fade(x,a=.001,b=.018):
    t=np.arange(len(x))/fs
    return x*np.sin(.5*np.pi*np.clip(np.minimum(t/a,t[::-1]/b),0,1))**2

def rms(x): return np.sqrt(np.mean(x*x))
def norm(x,g): return x*g/max(.0000001,rms(x))
def speed(x,p):
    return np.interp(np.arange(0,len(x)-1,p),np.arange(len(x)),x)
def place(dst,t,x,p=1):
    i=round(t*fs)
    if p!=1: x=speed(x,p)
    n=min(len(dst)-i,len(x))
    dst[i:i+n]+=x[:n]

def save(p,x):
    with wave.open(str(p),'wb') as w:
        w.setparams((1,2,fs,0,'NONE',''))
        w.writeframes(np.round(np.clip(x,-1,1)*32767).astype('<i2').tobytes())

bank={}
def put(name,x,g):
    z=norm(fade(x),g)
    z*=min(1,.54/max(abs(z)))
    save(out/(name+'.wav'),z)
    bank[name]=z
    print(name,len(z),'samples peak %.3f rms %.3f'%(max(abs(z)),rms(z)))

# Align three occurrences of each attack to reduce unrelated room noise.
def take(times,d,lo):
    clips=[shape(trim(path,t,d),lo,15300) for t in times]
    ref=clips[0]
    for j,q in enumerate(clips[1:],1):
        offset=max(range(-16,17),key=lambda i: np.dot(ref,np.roll(q,i)))
        clips[j]=np.roll(q,offset)
    return np.mean(clips,axis=0)

deal=take([9.24,8.606032,9.944966],.152,150)
deal=.65*deal+.35*shape(trim(path,9.24,.152),150,15000)
cut=take([9.46,8.798662,10.1],.156,95)
put('aceDeal',fade(deal,.001,.032),.048)
put('aceCut',fade(cut[:round(.112*fs)],.001,.026),.064)
# Four related double-hit cues. Each file has a fast entry, an exit at 55 ms
# and the corresponding shimmer when the card turns upright above the target.
def local(v,id,t,d,lo,hi):
    return fade(shape(trim(base/('Audio-V'+str(v))/(id+'.wav'),t,d),lo,hi),.004,.028)
body=local(41,'hit',0,.101,74,460)
air=local(119,'drillZip',.016,.193,1700,14000)
foil=local(45,'crack',.003,.19,1980,13200)
layers=[
 ('aceClub',local(119,'drillSnap',.013,.157,580,12600),1.22,1.20),
 ('aceHeart',local(41,'burn',.014,.293,180,6900),1.24,.94),
 ('aceDiamond',local(41,'freeze',.017,.31,790,14800),1.42,1.53),
 ('aceSpade',local(41,'blueBurn',.018,.32,450,12800),1.58,1.64)]
for cue,layer,pitch,edge in layers:
    y=np.zeros(round(fs*.32))
    place(y,0,norm(cut,.074))
    place(y,.026,norm(body,.032),.86)
    place(y,.051,norm(air,.013),edge)
    place(y,.072,norm(layer,.024),pitch)
    place(y,.113,norm(foil,.009),edge)
    place(y,.166,norm(shape(deal,3000,14500),.008),1.29)
    put(cue,fade(y,.001,.054),.062)
# Use the actual gains and pitch in the demo and check close-range overlaps.
def volley(cue,travel,enhanced=True):
    y=np.zeros(fs)
    for j in (0,1):
        t=j*8/60
        place(y,t,.86*bank['aceDeal'],1.09 if j else 1)
        place(y,t+travel,(1.08 if enhanced else .9)*bank[cue] if j else .94*bank['aceCut'],
              (1 if enhanced else 1.1) if j else 1.04)
    return y
demo=np.zeros(round(6.32*fs))
peaks=[]
for j,(name,*_) in enumerate(layers):
    place(demo,.11+j*1.56,volley(name,.383))
    peaks.append(max(np.max(abs(volley(name,d,h))) for d in np.arange(0,.606,.0025) for h in [True,False]))
assert max(peaks)<.95,peaks
print('overlap check',np.round(peaks,3))
save(base/'V141-Ace.wav',demo)

