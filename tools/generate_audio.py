import numpy as np, wave, os, subprocess, sys
from scipy.signal import butter, sosfilt
SR=44100
OUT=sys.argv[1] if len(sys.argv) > 1 else 'audio'
TMP='/tmp/oskolki_mira_audio_build'
os.makedirs(OUT,exist_ok=True)
os.makedirs(TMP,exist_ok=True)
rng=np.random.default_rng(20261223)

def save_wav(name, x, sr=SR):
    x=np.asarray(x,dtype=np.float32)
    if x.ndim==1: x=np.stack([x,x],axis=1)
    x=np.clip(x,-0.98,0.98)
    p=os.path.join(TMP,f'{name}.wav')
    with wave.open(p,'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((x*32767).astype('<i2').tobytes())
    ogg=f'{OUT}/{name}.ogg'
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',p,'-c:a','libvorbis','-q:a','4',ogg],check=True)
    print(name, os.path.getsize(ogg))

# Original ambient soundtrack: layered pads, delicate plucked notes and airy texture.
dur=36.0
n=int(SR*dur)
t=np.arange(n,dtype=np.float32)/SR
chords=[
    [196.00,246.94,293.66,369.99],
    [164.81,196.00,246.94,293.66],
    [130.81,164.81,196.00,246.94],
    [146.83,185.00,220.00,293.66],
]
pad=np.zeros(n,dtype=np.float32)
for sec in range(4):
    mask=(t>=sec*9)&(t<(sec+1)*9)
    for k,f in enumerate(chords[sec]):
        amp=[0.060,0.052,0.045,0.030][k]
        phase=2*np.pi*f*t[mask]
        pad[mask]+=amp*np.sin(phase)
        pad[mask]+=amp*0.26*np.sin(phase*0.5+0.3)
        pad[mask]+=amp*0.22*np.sin(phase*1.003+0.6)
        pad[mask]+=amp*0.08*np.sin(phase*2.0+0.2)
noise=rng.normal(0,1,n).astype(np.float32)
sos=butter(3,[150,1400],btype='bandpass',fs=SR,output='sos')
air=sosfilt(sos,noise).astype(np.float32)
air/=max(np.max(np.abs(air)),1e-6)
slow=0.65+0.35*np.sin(2*np.pi*0.035*t+0.8)
notes=[392.00,493.88,587.33,493.88,440.00,493.88,587.33,659.25,
       329.63,392.00,493.88,392.00,349.23,440.00,523.25,440.00,
       392.00,493.88,587.33,659.25,440.00,523.25,587.33,523.25,
       440.00,493.88,587.33,493.88,369.99,440.00,554.37,440.00]
plucks=np.zeros(n,dtype=np.float32)
beat=1.125
for b in range(int(dur/beat)):
    start=int(b*beat*SR)
    end=min(n,start+int(1.15*SR))
    if end<=start: continue
    local=np.arange(end-start,dtype=np.float32)/SR
    note=notes[b%len(notes)]
    decay=np.exp(-local*3.8)*(1-np.exp(-local*45))
    tone=np.sin(2*np.pi*note*local)+0.34*np.sin(2*np.pi*note*2.01*local+0.2)+0.11*np.sin(2*np.pi*note*3.98*local)
    plucks[start:end]+=tone.astype(np.float32)*decay.astype(np.float32)*0.065
bells=np.zeros(n,dtype=np.float32)
for b in [3,7,11,15,19,23,27,31]:
    start=int(b*beat*SR)
    if start>=n: continue
    end=min(n,start+int(2.5*SR))
    local=np.arange(end-start,dtype=np.float32)/SR
    f=[783.99,659.25,587.33,880.0][(b//4)%4]
    bell=(np.sin(2*np.pi*f*local)+0.45*np.sin(2*np.pi*f*2.76*local)+0.18*np.sin(2*np.pi*f*4.12*local))*np.exp(-local*2.2)
    bells[start:end]+=bell.astype(np.float32)*0.028
base=pad+plucks+bells+air*slow*0.012
left=base+np.roll(air,int(0.013*SR))*0.008
right=base+np.roll(air,int(0.021*SR))*0.008
st=np.stack([left,right],axis=1)
fade=int(0.8*SR)
fade_curve=np.ones(n,dtype=np.float32)
fade_curve[:fade]=np.linspace(0,1,fade,dtype=np.float32)
fade_curve[-fade:]=np.linspace(1,0,fade,dtype=np.float32)
st*=fade_curve[:,None]
st*=0.68/max(np.max(np.abs(st)),1e-6)
save_wav('island_theme',st)

def sfx_wood():
    dur=0.48; t=np.arange(int(SR*dur))/SR
    n=rng.normal(0,1,len(t)).astype(np.float32)
    low=np.sin(2*np.pi*(105+22*np.exp(-t*18))*t)*np.exp(-t*15)
    high=sosfilt(butter(3,1700,btype='highpass',fs=SR,output='sos'),n).astype(np.float32)
    crack=high*np.exp(-t*29)
    creak=np.sin(2*np.pi*730*t+0.6*np.sin(2*np.pi*8*t))*np.exp(-t*10)
    return low*0.45+crack*0.10+creak*0.09
save_wav('sfx_wood',sfx_wood())

def sfx_stone():
    dur=0.52; t=np.arange(int(SR*dur))/SR
    n=rng.normal(0,1,len(t)).astype(np.float32)
    hp=sosfilt(butter(3,900,btype='highpass',fs=SR,output='sos'),n).astype(np.float32)
    impact=np.exp(-t*19)
    ring=(np.sin(2*np.pi*620*t)+0.45*np.sin(2*np.pi*947*t)+0.25*np.sin(2*np.pi*1310*t))*np.exp(-t*7)
    return hp*impact*0.13+ring*0.20
save_wav('sfx_stone',sfx_stone())

def sfx_berries():
    dur=0.42; t=np.arange(int(SR*dur))/SR
    n=rng.normal(0,1,len(t)).astype(np.float32)
    band=sosfilt(butter(3,[600,5000],btype='bandpass',fs=SR,output='sos'),n).astype(np.float32)
    rustle=band*(np.exp(-t*7)*0.18)
    pops=np.zeros_like(t)
    for stt in [0.04,0.13,0.22,0.29]:
        idx=int(stt*SR); end=min(len(t),idx+int(.045*SR)); q=np.arange(end-idx)/SR
        pops[idx:end]+=np.sin(2*np.pi*(900-300*q/.045)*q)*np.exp(-q*85)*0.16
    return rustle+pops
save_wav('sfx_berries',sfx_berries())

def sfx_crystal():
    dur=0.92; t=np.arange(int(SR*dur))/SR
    out=np.zeros_like(t)
    for j,(f,delay,amp) in enumerate([(1046.5,0,.20),(1318.5,.07,.14),(1568,.15,.11),(2093,.23,.065)]):
        q=np.maximum(0,t-delay)
        out+=amp*(np.sin(2*np.pi*f*q)+.22*np.sin(2*np.pi*f*2.003*q))*np.exp(-q*(3.3+j*.25))*(t>=delay)
    return out
save_wav('sfx_crystal',sfx_crystal())

def sfx_build():
    dur=1.05; t=np.arange(int(SR*dur))/SR
    out=np.zeros_like(t)
    for stt,f,a in [(0.04,170,.28),(.22,230,.22),(.44,135,.20)]:
        q=np.maximum(0,t-stt)
        out+=a*np.sin(2*np.pi*f*q)*np.exp(-q*18)*(t>=stt)
    q=np.maximum(0,t-.48)
    env=np.exp(-q*2.8)*(t>=.48)
    out+=env*(.10*np.sin(2*np.pi*392*q)+.075*np.sin(2*np.pi*493.88*q)+.055*np.sin(2*np.pi*587.33*q))
    return out
save_wav('sfx_build',sfx_build())

def sfx_deny():
    dur=.22; t=np.arange(int(SR*dur))/SR
    freq=230-75*(t/dur)
    phase=2*np.pi*np.cumsum(freq)/SR
    noise=rng.normal(0,1,len(t)).astype(np.float32)
    return np.sin(phase)*np.exp(-t*20)*.20+noise*np.exp(-t*34)*.025
save_wav('sfx_deny',sfx_deny())

def sfx_new_day():
    dur=1.45; t=np.arange(int(SR*dur))/SR
    out=np.zeros_like(t)
    for stt,f,a in [(0.0,523.25,.17),(.20,659.25,.15),(.43,783.99,.13)]:
        q=np.maximum(0,t-stt)
        out+=a*(np.sin(2*np.pi*f*q)+.25*np.sin(2*np.pi*f*2.7*q))*np.exp(-q*2.7)*(t>=stt)
    return out
save_wav('sfx_new_day',sfx_new_day())
