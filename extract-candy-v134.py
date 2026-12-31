"""Extract isolated game cues from two supplied recordings. Only short effect windows are read."""
import argparse, subprocess, wave
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parent
out = root / 'Audio-V134'
out.mkdir(exist_ok=True)
parser = argparse.ArgumentParser()
parser.add_argument('ordinary', type=Path)
parser.add_argument('fifth', type=Path)
args = parser.parse_args()
ff = root / '.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
fs = 44100

def take(path, t, length):
    n = round(length * fs)
    command = [str(ff), '-v', 'error', '-i', str(path), '-vn', '-ss', str(t), '-t', str(length+.002),
               '-ac', '1', '-ar', str(fs), '-f', 'f32le', 'pipe:1']
    y = np.frombuffer(subprocess.check_output(command), '<f4').astype('float64')
    return np.pad(y, (0, max(0, n-len(y))))[:n]

def filter_cue(x, low, high):
    f = np.fft.rfftfreq(len(x), 1/fs)
    a = 1/np.sqrt((1+(low/np.maximum(f,1))**6)*(1+(f/high)**8))
    return np.fft.irfft(np.fft.rfft(x)*a, len(x))

def envelope(x, a=.003, b=.031):
    t = np.arange(len(x))/fs
    return x*np.sin(.5*np.pi*np.clip(np.minimum(t/a,t[::-1]/b),0,1))**2

def mix(x, target):
    return x*target/np.mean(x*x)**.5

def save(name, x):
    x = x*min(1, .60/max(abs(x)))
    with wave.open(str(out/(name+'.wav')), 'wb') as w:
        w.setparams((1, 2, fs, 0, 'NONE', ''))
        w.writeframes(np.round(x*32767).astype('<i2').tobytes())
    print(name, len(x), 'samples peak=%.3f rms=%.3f'%(max(abs(x)),np.mean(x*x)**.5))

# Identical short pop in the two clips. Align each direct attack before averaging
# so the surrounding noise cancels without doubling the transient.
def cleaned(samples):
    ref = samples[0]
    aligned = []
    for y in samples:
        shift = max(range(-3,4), key=lambda i: np.dot(ref,np.roll(y,i)))
        aligned.append(np.roll(y,shift))
    return np.mean(aligned, axis=0)

fire = cleaned([take(args.ordinary,t,.140) for t in (12.478,13.982,17.310,18.718)]
               + [take(args.fifth,t,.140) for t in (3.3092,12.2052)])
fire = mix(envelope(filter_cue(fire,92,14500)),.051)
save('candyFire',fire)
# Big shots use the same pop. Keep the short lower layer from two launches,
# cutting off before the overlapping UI tone.
body = cleaned([take(args.ordinary,t,.140) for t in (25.214,43.742)])
body = mix(envelope(filter_cue(body,88,345),.009,.057),.026)
save('candyBig', envelope(1.14*fire+body,.001,.014))
# Preserve the double sugar crackle. Seat the old pea impact just under the
# first chip, with a second, quieter fragment from a separate contact.
sugar = mix(filter_cue(take(args.ordinary,19.140,.155),155,14800),.042)
chip = mix(filter_cue(take(args.ordinary,16.922,.155),165,11500),.018)
hit = mix(filter_cue(take(root/'Audio-V41/hit.wav',0,.155),65,1900),.030)
save('candyHit',mix(envelope(sugar+chip+hit,.0025,.035),.056))

def audition():
    def get(name):
        with wave.open(str(out/(name+'.wav')), 'rb') as w:
            return np.frombuffer(w.readframes(w.getnframes()),'<i2') / 32768.
    normal, big, hit = [get(n) for n in ['candyFire','candyBig','candyHit']]
    track = np.zeros(int(5.45*fs))
    def play(clip, start, level, pitch=1):
        i = round(start*fs)
        if pitch != 1:
            clip = np.interp(np.arange(0,len(clip),pitch),np.arange(len(clip)),clip)
        track[i:i+len(clip)] += clip * level
    play(normal,.16,.94)
    play(hit,.50,1.06)
    for i in range(5):
        t = 1.30 + i*8/60
        play(normal,t,.94*.76*(1 if not i else .89))
        play(hit,t+.31,1.06*(.99+.032*i)*(1 if not i else .76))
    for i in range(8):
        t = 3.12+.10*i+(.1 if i>=4 else 0)
        play(normal,t,.94*(.52 if i<4 else .68))
        if i not in (2,5):
            play(hit,t+.265,1.06*.76)
    play(big,4.17,.88*1.18)
    play(hit,4.56,1.06*1.34,.87)
    with wave.open(str(root/'V134-Candy.wav'),'wb') as w:
        w.setparams((1,2,fs,0,'NONE',''))
        w.writeframes(np.round(track*.84/max(abs(track))*32767).astype('<i2').tobytes())
audition()

