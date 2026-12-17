"""Offline synthesis for Ninth Circle. Needs NumPy, SciPy and FFmpeg with Vorbis."""
from pathlib import Path
import subprocess, wave, math
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

out = Path(__file__).resolve().parents[1] / 'sound'
out.mkdir(parents=True, exist_ok=True)
sr = 32000
rng = np.random.default_rng(907)
pi = np.pi
sin = np.sin
exp = np.exp
tau = 2*pi
def clock(sec): return np.arange(round(sec*sr)) / sr
def hz(midi): return 440 * 2**((midi-69)/12)
def band(x,lo,hi):
    return sosfilt(butter(2,[lo,hi],btype='bandpass',fs=sr,output='sos'), x)
def hush(t,lo,hi):
    x = band(rng.normal(0,1,len(t)),lo,hi)
    return x / max(1e-5,x.std())
def phase(f): return tau/sr*np.cumsum(f)
def ease(x): return .5-.5*np.cos(pi*np.clip(x,0,1))
def env(t,att=.003,rel=.01): return ease(t/att)*ease((t[-1]-t)/rel)
def ping(t,f,d,att=.003,over=1):
    a = tau*f*t
    return env(t,att)*exp(-t/d)*(sin(a)+over*(.27*sin(a*2.002)+.12*sin(a*3.04)+.035*sin(a*5.025)))
def slide(dst,src,start,gain=1):
    i = round(start*sr)
    n = min(len(src),len(dst)-i)
    if n>0: dst[i:i+n] += gain * src[:n]
def space(x,mix,room,loop=False):
    # Early reflections followed by diffuse colored noise. Circular tails for music.
    t = clock(room)
    impulse = hush(t,165,4000)*env(t,.076)*exp(-t/(room*.16))
    impulse /= np.linalg.norm(impulse)
    for dB,off in [(.38,.031),(-.29,.047),(.21,.078),(-.18,.134),(.13,.178)]:
        impulse[round((off+rng.uniform(-.009,.009))*sr)]+=dB
    wet = fftconvolve(x,impulse)
    if loop: wet[:len(impulse)-1] += wet[len(x):]
    return x+mix*wet[:len(x)]
def save(name,x,rms,limit,vorbis=False,loop=False,q=3):
    if x.ndim == 1:
        x = band(x,36,14200)
        x *= env(np.arange(len(x))/sr,.001,.035)
    x = limit*np.tanh(x*rms/np.sqrt(np.mean(x*x))/limit)
    if not loop:
        curtain = ease(np.arange(len(x))[::-1]/(sr*.029))
        x *= curtain[:,None] if x.ndim==2 else curtain
    y = np.rint(x*32767).astype('<i2')
    chans = 2 if x.ndim==2 else 1
    if vorbis:
        target = out / (name+'.ogg')
        subprocess.run(['ffmpeg','-nostdin','-v','error','-f','s16le','-ar',str(sr),'-ac',str(chans),'-i','pipe:0','-c:a','libvorbis','-q:a',str(q),'-y',str(target)],input=y.tobytes(),check=True)
    else:
        target = out / (name+'.wav')
        with wave.open(str(target),'wb') as fp:
            fp.setnchannels(chans)
            fp.setsampwidth(2)
            fp.setframerate(sr)
            fp.writeframes(y.tobytes())
    print(name,round(len(x)/sr,3),'s',round(20*np.log10(np.sqrt(np.mean(x*x))),1),'dB RMS',round(20*np.log10(abs(x).max()),1),'dB pk',target.stat().st_size)
def drum(f=78,skin=.8):
    t = clock(1.35)
    a = tau*(f*t+f*(.32*.043*(1-exp(-t/.043))+.65*.004*(1-exp(-t/.004))))
    drum = (sin(a)*exp(-t/.185)+.54*sin(a*1.53)*exp(-t/.114)+.33*sin(a*2.12)*exp(-t/.089)+.18*sin(a*2.38)*exp(-t/.052))
    impact = .33*hush(t,92,780)*exp(-t/.026)+.22*hush(t,340,2600)*exp(-t/.006)
    return env(t,.0016)*np.tanh(drum*1.05+impact*skin)
def bell(f,d=1.3):
    t = clock(d*4.8)
    x = t*0
    for r,v,rate in [(1,.94,1),(1.004,.43,.8),(2.01,.23,.48),(2.72,.2,.44),(3.98,.12,.32),(5.46,.10,.23),(7.94,.04,.07)]:
        if f*r<14350:
            x+= v*sin(tau*f*r*t)*exp(-t/(rate*d))
    return env(t,.004)*x
def wood(f):
    t = clock(.4)
    return env(t,.0009)*(sin(tau*f*t)*exp(-t/.043)+.53*sin(tau*f*1.815*t)*exp(-t/.022)+.32*hush(t,330,3800)*exp(-t/.006))
def wash(t,mid,width,low,hi):
    r = (t-mid)/width
    return hush(t,low,hi)*np.exp(-.5*r*r)*env(t,.006)
def whoosh(d,center,width,tone,reverse=False):
    t = clock(d)
    k = np.clip(t/(center*2.7),0,1)
    if reverse: k = 1-k
    f = tone*(.42+1.97*(1-k)**2)
    a = phase(f)
    core = sin(a)*.40 + .29*sin(1.03*a)+.24*sin(2.21*a)
    x = (core+.28*hush(t,85,460))*exp(-.54*((t-center)/width)**2)
    x += .23*wash(t,center*.81,width*.68,600,6320)
    x += .18*wash(t,center*1.3,width*.88,200,950)
    return env(t,.012)*x
def steel(d,f,sustain):
    t = clock(d)
    x = t*0
    for ratio,level,decay in [(1,.75,.25),(1.72,.98,1),(2.74,.6,.71),(3.92,.46,.5),(4.75,.33,.24),(6.25,.39,.3),(7.1,.17,.09),(8.45,.27,.14),(11.04,.15,.08),(12.55,.19,.15)]:
        if f*ratio<13500:
            x += sin(tau*f*ratio*t)*level*exp(-t/(sustain*decay))
    return env(t,.0008)*x
def fx():
    def cue(name,x,level=.105,wet=.13,limit=.74):
        save(name,space(x,wet,.53 if len(x)<sr else 1.55),level,limit,vorbis=len(x)>1.3*sr,q=5)
    t = clock(.52)
    x = whoosh(.52,.066,.043,260)+.28*wash(t,.064,.022,1500,12100)
    slide(x,steel(.42,1090,.102),.057,.11)
    cue('slash',x,.108,.14)
    t = clock(.63)
    x = whoosh(.63,.07,.049,160)+.36*wash(t,.049,.031,400,5200)
    slide(x,steel(.55,685,.176),.039,.18)
    x += .55*ping(t,105,.1,.021)
    cue('thrust',x,.108)
    t = clock(.52)
    x = whoosh(.52,.06,.054,107)+.35*wash(t,.14,.07,355,1450)+.12*wash(t,.18,.082,2300,8200)
    cue('dash',x,.105,.22)
    t = clock(.5)
    x = whoosh(.5,.09,.058,156,True)+.74*ping(t,85,.08)+.16*wash(t,.034,.023,430,2050)
    cue('jump',x,.106,.15)
    t = clock(.88)
    x = .46*wash(t,.08,.065,120,830)+.19*wash(t,.13,.093,1400,6600)
    slide(x,drum(61),0,1.30)
    slide(x,drum(107),.024,.72)
    for _ in range(30):
        slide(x,wood(rng.uniform(540,2300)),.042+rng.exponential(.057),rng.uniform(.022,.10))
    cue('land',x,.127,.13)
    t = clock(.72)
    x = .48*wash(t,.022,.019,2200,9100)+.20*wash(t,.085,.04,880,4400)
    slide(x,drum(106),0,1.72)
    slide(x,steel(.65,604,.138),.004,.66)
    slide(x,wood(1520),.012,.35)
    cue('hit',x,.116,.16)
    t = clock(.74)
    x = .7*wash(t,.041,.032,440,2600)+.16*wash(t,.03,.019,2300,8300)
    slide(x,drum(68),0,1.85)
    slide(x,steel(.62,355,.089),.015,.42)
    slide(x,wood(325),.003,1.2)
    x += .72*sin(phase(60+220*exp(-t/.13)))*exp(-t/.18)
    cue('hurt',np.tanh(x*.94),.151,.12)
    t = clock(.61)
    x = .8*ping(t,882,.122,.003,.44)+.41*ping(t,1320,.09)
    slide(x,bell(1320,.088),.068,.58)
    x += wash(t,.032,.014,1100,8500)*.13
    cue('warn',x,.079,.11,.58)
    t = clock(.89)
    x = whoosh(.89,.106,.078,136)+.18*wash(t,.09,.053,300,2700)
    slide(x,drum(65,.65),.071,.78)
    slide(x,steel(.78,397,.13),.09,.15)
    cue('heavy',x,.116,.2)
    t = clock(1.09)
    x = steel(1.09,840,.226)*.53+.18*wash(t,.044,.023,1250,4800)
    slide(x,bell(hz(86),.198),.022,.46)
    slide(x,bell(hz(93),.25),.105,.44)
    slide(x,drum(95),.019,.5)
    cue('counter',x,.102,.22)
    t = clock(1.1)
    x = .32*wash(t,.092,.074,390,5200)+.36*wash(t,.19,.13,132,830)
    slide(x,steel(.77,426,.154),.032,.23)
    for i in range(4):
        slide(x,wood(675-i*122),.117*i,.32/(1+i))
    cue('death',x,.072,.20)
    x = clock(.51)*0
    slide(x,wood(951),0,.47)
    slide(x,bell(hz(86),.117),.011,.47)
    cue('select',x,.084,.16,.56)
    def sting(name,notes,d,base,level,drums):
        t = clock(d)
        x = .13*wash(t,.13,.093,114,800)
        for off,n,vol,decay in notes:
            slide(x,bell(hz(n),decay),off,vol)
        for off,f,g in drums:
            slide(x,drum(f),off,g)
        if base:
            x += .29*ping(t,hz(base),.89,.044)
        cue(name,x,level,.25)
    sting('start',[(.028,62,.54,.59),(.117,69,.24,.44)],1.62,38,.110,[(.02,84,.84)])
    sting('boss',[(.033,38,.79,.91),(.074,39,.34,.63),(.19,62,.29,.58)],2.65,26,.134,[(0,59,1.16),(.15,108,.68),(.229,96,.54),(.32,58,1.04)])
    sting('phase',[(.037,57,.41,.57),(.145,63,.46,.67),(.3,70,.21,.91)],2.38,39,.141,[(0,74,1.02),(.08,92,.69),(.151,68,.82),(.234,80,.66),(.32,58,1.14)])
    sting('win',[(0,62,.48,1.36),(.211,69,.35,1.05),(.422,74,.42,.74),(.80,81,.18,1.22),(.80,50,.62,1.48)],4.6,38,.108,[(0,82,.73),(.8,74,.72)])
    sting('lose',[(0,50,.57,1.13),(.31,46,.44,1.04),(.69,45,.5,1.14),(.7,38,.68,1.29)],3.88,38,.105,[(.01,76,.75)])
class Circle:
    def __init__(self,sec):
        self.t = clock(sec)
        self.x = np.zeros((len(self.t),2))
    def add(self,note,off,vol,pan):
        i = round(off*sr)%len(self.t)
        wet = note[:,None]*np.array([np.cos((1+pan)*pi/4),np.sin((1+pan)*pi/4)])*vol
        first = min(len(wet),len(self.t)-i)
        self.x[i:i+first] += wet[:first]
        if first!=len(wet): self.x[:len(wet)-first] += wet[first:]
    def finalize(self,name,level=.098,mix=.25):
        for i in [0,1]:
            self.x[:,i] = space(self.x[:,i],mix,2.64,True)
        save(name,self.x,level,.6,True,True,3)
def breeze():
    """Soft moving air and distant D/A/G wind bells above the sundial."""
    period = 19.2
    c = Circle(period)
    tt = clock(period + .65)
    theta = tau * tt / period
    fade = ease(clock(.65) / .65)
    body = .36*hush(tt,130,340) + .30*hush(tt,240,560)
    for i in [0,1]:
        gusts = .73 + .18*sin(2*theta+.43*i) + .13*sin(3*theta-.65*i) + .07*sin(7*theta)
        air = .22*hush(tt,320,1020) + .093*hush(tt,920,2900) + .037*hush(tt,2750,6300)
        sails = hush(tt,550,1820) * (.025 + .09*ease(sin(5*theta+.68*i)))
        r = (body + air)*gusts + sails
        # Blend each channel into its own pre-roll to avoid a seam.
        r[-len(fade):] = r[-len(fade):]*(1-fade) + r[:len(fade)]*fade
        c.x[:,i] = r[len(fade):]
    for off,note,vol,pan in [(.98,74,.39,-.42), (4.73,69,.32,.57), (8.13,79,.25,-.18),
                            (12.78,74,.37,.38), (16.47,69,.31,-.59)]:
        tone = bell(hz(note),.87)
        tone *= ease(np.arange(len(tone))/(.034*sr))
        c.add(tone,off,vol,pan)
        c.add(tone,off+.145,vol*.21,-pan)
    # Preserve the resource path and import UID of the original ambience.
    c.finalize('rain',.105,.18)
def strings(m,d):
    f = hz(m)
    t = clock(d)
    layers=t*0
    for _ in range(4):
        a = phase(f*(1+rng.uniform(-.006,.006)+.0017*sin(tau*rng.uniform(.9,1.7)*t)))+rng.uniform(0,tau)
        for harmonic,vol in enumerate([1,.57,.35,.16,.12,.1,.083,.04],1):
            layers += vol*sin(a*harmonic+rng.uniform(0,tau))
    return env(t,d*.38,d*.53)*layers*.39
def reed(m,d,bend):
    t = clock(d)
    f = hz(m)
    a = phase(f*(1+bend*exp(-t/.053)+.0055*sin(5.25*tau*t)*ease(t/.28)))+.011*hush(t,23,120)
    tone = sin(a)+.33*sin(a*2+.41)+.15*sin(a*3+.8)+.067*sin(a*4)
    air = .116*hush(t,f*1.8,f*3.2)+.066*hush(t,1350,7600)
    return (env(t,.107,.29)*(tone+air)*(1+.07*sin(5.24*tau*t))+.21*wash(t,.05,.04,600,2400))
def pluck(m):
    t = clock(2.6)
    f = hz(m)
    a = phase(f*(1+.017*exp(-t/.018)+.0021*sin(tau*4.6*t)))
    tone = .134*hush(t,330,6450)*exp(-t/.008)
    for i,v in enumerate([.94,.78,.27,.37,.42,.24,.09,.085,.056,.1],1):
        tone += sin(a*i*(1+i*i*.00015)+.27)*v*exp(-t*(1.59+i*.93))
    return env(t,.0019)*tone
def score(name,bpm,power):
    b = 60/bpm
    c = Circle(32*b)
    def note(src,beat,volume,pan=0):
        c.add(src,b*beat,volume,pan)
    # D, Eb, G, A, Bb. Drone and pentatonic motif.
    for j,base in enumerate([38,34,38,33]):
        note(strings(base,b*11),j*8-1.5,.53+.035*power,-.08)
        note(strings(45 if j%2==0 else 41 if j==1 else 43,b*12),j*8-1.7,.29,.30)
        note(strings(50 if j!=3 else 51,b*9),j*8,.21,-.5)
        if power>1:
            note(strings(base+12,b*7),j*8+.5,.21,.39)
    for i,v in enumerate([62,69,63,62]):
        note(bell(hz(v),1.42),i*8+.04,.27 if i%2==0 else .16,-.21+i*.17)
    a = [(0,50,.54),(1.5,57,.41),(2,62,.49),(3.5,63,.31),(5,62,.32),(5.75,57,.23),
         (8,46,.41),(9.5,53,.28),(10,58,.42),(13,57,.35),(14,55,.29),
         (16,50,.47),(17.5,57,.34),(18,62,.53),(19,67,.34),(19.5,69,.36),(21,70,.29),(22.5,69,.24),
         (24,45,.48),(25.5,52,.33),(26,57,.40),(27.5,63,.31),(28,62,.37),(29.5,57,.23)]
    for beat,n,v in a:
        note(pluck(n),beat+rng.uniform(.01,.035),v,-.28)
        note(pluck(n),beat+.762,v*.15,.53)
    melody = [
      [(3.5,69,1.1),(5,67,1.2),(6.25,62,2.6),(12.5,63,1.35),(14,62,2.28),(19,69,.73),(19.75,70,1.03),(21,74,2.55),(25,69,1.4),(26.5,67,.68),(27.25,63,1.3),(28.75,62,2.1)],
      [(6,62,1.4),(7.5,67,1.84),(9.5,69,1.2),(11,70,1.54),(13.5,69,1.75),(15.5,67,1.18),(21,74,1.61),(22.75,70,1.31),(24.15,69,2.4),(28,63,1.18),(29.5,62,1.72)],
      [(2,57,2),(4.5,63,1.1),(5.75,62,2.1),(9,58,1.4),(10.5,57,1.9),(13,55,2.2),(18,62,1.56),(20,69,1.81),(22,70,1.55),(24.25,69,1.24),(26,67,1.6),(28,63,1.94)],
      [(2.75,74,2),(5,70,1.2),(6.5,69,2.15),(9.25,67,1.6),(11,69,1.84),(13,63,2.71),(18,74,1.65),(20,75,1.24),(21.5,74,1.62),(24,69,2),(26.25,67,1.56),(28,63,2.29)]
    ][power]
    for beat,n,d in melody:
        tone = reed(n,b*d,rng.uniform(-.094,-.034))
        note(tone,beat,.285,.17)
        note(tone,beat+.765,.048,-.54)
    for bar in range(8):
        k = bar*4
        if power==0:
            if bar%2==0: note(drum(72),k,.44)
            if bar in (3,7): note(wood(420),k+2.5,.14,.46)
            continue
        note(drum(66),k,.83+power*.1)
        if bar%2==1:
            note(drum(86),k+1.5,.45,-.23)
            note(drum(71),k+2.5,.66)
        else:
            note(drum(92),k+1.75,.25,.25)
            note(drum(73),k+2,.74)
        if bar in (3,7):
            for i in range(3): note(drum(94-i*7),k+3.25+i*.25,.23+i*.10,.20)
        note(wood(402),k+1,.21,-.32)
        note(wood(332),k+3,.23,.43)
        if power>=2:
            for off,v in [(.75,.37),(1,.62),(2.75,.43),(3.5,.31)]:
                note(drum(108),k+off,v,.32)
            note(pluck(50 if bar not in (6,7) else 45),k+2.5,.28,.33)
        if power>=3:
            for j in range(8):
                note(drum([105,112,129][j%3],1.37),k+j*.5+.015,.39 if j%3==0 else .21,-.43)
                note(pluck([62,57,50,57][j%4]+(1 if bar%4==3 else 0)),k+j*.5+.04,.15,.39)
            if bar%2==0:
                note(wood(523),k+.5,.17,.24)
                note(wood(456),k+2.5,.13,.35)
    c.finalize(name,.104,.24)
if __name__ == '__main__':
    fx()
    breeze()
    # Keep the score's original random sequence independent of changes to ambience.
    rng.bit_generator.state = {
        'bit_generator':'PCG64',
        'state':{'state':155764492259886899226140142351774459283,
                 'inc':14842611272918606591863547536148092791},
        'has_uint32':0, 'uinteger':0
    }
    for j,(name,bpm) in enumerate([('title',72),('battle',95),('duel',110),('fury',131)]):
        score(name,bpm,j)
