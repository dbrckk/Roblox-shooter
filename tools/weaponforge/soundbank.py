"""Generate original mono game cues from noise, modal resonances and pitch sweeps."""
import sys,wave
from pathlib import Path
import numpy as np

def generate(folder):
    folder.mkdir(exist_ok=True,parents=True)
    hz=48000
    bank=dict(AssaultRifle=(117,0.31,2110),VectorSMG=(157,0.21,3570),
              Marksman=(85,0.49,1490),Revolver=(95,0.38,2270),Pistol=(152,0.24,2830),
              Shotgun=(65,0.57,930),Sniper=(78,0.76,1760),Frag=(48,1.35,560),
              Knife=(350,0.33,4100),Smoke=(290,1.6,810))
    for seed,(key,(bass,duration,ring)) in enumerate(bank.items()):
        rng=np.random.default_rng(42+seed)
        t=np.arange(int(hz*duration))/hz
        noise=rng.standard_normal(len(t))
        def smooth(n):
            return np.convolve(noise,np.ones(n)/np.sqrt(n),'same')
        def tone(freq):
            return np.sin(2*np.pi*t*freq)
        if key=='Smoke':
            y=(smooth(5)-smooth(30)*.4)*(1-np.exp(-75*t))*np.exp(-1.9*t)
        elif key=='Knife':
            y=smooth(9)*np.exp(-((t-.085)/.045)**2)+.32*tone(ring)*np.exp(-24*t)
        else:
            body=np.sin(2*np.pi*bass*(t+.012*(1-np.exp(-t*145))))
            y=(body+.58*smooth(38))*np.exp(-11*t/duration)
            y+=.81*noise*np.exp(-230*t)+.54*smooth(9)*np.exp(-18*t/duration)
            y+=.13*tone(ring)*np.exp(-50*t)
            if key!='Frag':
                u=np.maximum(0,t-duration*.21)
                y+=.23*(u>0)*(noise+tone(ring*.64))*np.exp(-175*u)
            else:
                y+=.55*smooth(84)*np.exp(-4*t)
            for lag,gain in ((.023,.21),(.046,.13),(.082,.08)):
                d=int(hz*lag)
                y[d:]+=gain*y[:-d]
        y=np.tanh(y)*np.minimum(1,t*9000)*np.minimum(1,(duration-t)*85)
        with wave.open(str(folder/(key+'.wav')),'wb') as f:
            f.setparams((1,2,hz,0,'NONE','NONE'))
            f.writeframes((y*26000).astype('<i2').tobytes())

if __name__=='__main__':
    generate(Path(sys.argv[1]))
