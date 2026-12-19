"""Procedural SFX, ambience and music (stdlib only). Output: assets/audio/*.wav (22.05kHz mono 16-bit)."""
import wave, struct, math, random, os
SR=22050
OUT=os.path.join(os.path.dirname(__file__),'..','..','assets','audio')
os.makedirs(OUT,exist_ok=True)
rnd=random.Random(7)
def save(name,buf,vol=0.8):
    peak=max(1e-6,max(abs(x) for x in buf))
    k=vol/peak if peak>vol else 1.0
    with wave.open(os.path.join(OUT,name+'.wav'),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,x*k))*32000)) for x in buf))
def env(i,n,a=0.01,r=None):
    t=i/SR;T=n/SR;r=r if r is not None else T
    e=min(1,t/a) if a>0 else 1
    return e*max(0,1-(t)/r) if r>0 else e
def noise(): return rnd.uniform(-1,1)
def lp(buf,k):
    o=[];y=0
    for x in buf: y+=k*(x-y);o.append(y)
    return o
def tone(f,dur,wave_='sine',a=0.005,r=None,vib=0,fend=None):
    n=int(SR*dur);o=[];ph=0
    for i in range(n):
        ff=f if fend is None else f+(fend-f)*i/n
        ff*=1+vib*math.sin(i/SR*30)
        ph+=2*math.pi*ff/SR
        s=math.sin(ph) if wave_=='sine' else (1 if math.sin(ph)>0 else -1)*0.5 if wave_=='sq' else (2*((ph/(2*math.pi))%1)-1)*0.6
        o.append(s*env(i,n,a,r))
    return o
def mix(*bs):
    n=max(len(b) for b in bs);o=[0]*n
    for b in bs:
        for i,x in enumerate(b): o[i]+=x
    return o
def noise_burst(dur,k=0.3,a=0.002,r=None,amp=1):
    n=int(SR*dur);return lp([noise()*env(i,n,a,r)*amp for i in range(n)],k)
def pad(b,dur): return b+[0]*(int(SR*dur)-len(b))

save('step',noise_burst(0.06,0.15,0.001,0.05),0.35)
save('swing',[x*math.sin(i/len(noise_burst(0.18,0.5))*math.pi) for i,x in enumerate(noise_burst(0.18,0.5,0.01,0.2))],0.5)
save('hit',mix(noise_burst(0.12,0.35,0.001,0.1),tone(120,0.12,'sine',0.001,0.12,fend=60)),0.8)
save('hurt',mix(noise_burst(0.15,0.25,0.001,0.15),tone(200,0.2,'sq',0.001,0.2,fend=90)),0.7)
save('dodge',[x for x in noise_burst(0.2,0.08,0.05,0.2)],0.4)
save('coin',mix(tone(1320,0.12,'sine',0.001,0.12),pad([0]*int(SR*0.06)+tone(1760,0.2,'sine',0.001,0.2),0.26)),0.5)
save('pick',tone(880,0.1,'sine',0.001,0.1,fend=1320),0.4)
save('click',tone(700,0.03,'sq',0.001,0.03),0.25)
save('open',tone(400,0.08,'sine',0.002,0.08,fend=600),0.3)
save('magic',mix(tone(600,0.35,'sine',0.01,0.35,fend=1400,vib=0.02),noise_burst(0.35,0.6,0.01,0.35,0.3)),0.5)
save('nova',mix(tone(300,0.6,'saw',0.01,0.6,fend=80),noise_burst(0.6,0.2,0.005,0.6)),0.7)
save('ward',mix(tone(520,0.6,'sine',0.05,0.6,vib=0.03),tone(780,0.6,'sine',0.05,0.6)),0.4)
save('door',mix(tone(90,0.25,'sq',0.005,0.25,fend=70),noise_burst(0.25,0.1,0.005,0.2)),0.5)
save('sleep',mix(*[pad([0]*int(SR*0.25*i)+tone(f,0.6,'sine',0.02,0.6),1.4) for i,f in enumerate([523,440,349,262])]),0.4)
save('level',mix(*[pad([0]*int(SR*0.09*i)+tone(f,0.35,'sine',0.005,0.35),0.8) for i,f in enumerate([523,659,784,1047])]),0.5)
save('die',mix(tone(220,1.2,'saw',0.01,1.2,fend=55),noise_burst(1.0,0.05,0.01,1.0,0.5)),0.6)
save('alert',mix(tone(880,0.12,'sq',0.002,0.12),pad([0]*int(SR*0.15)+tone(880,0.12,'sq',0.002,0.12),0.3)),0.35)
save('kill',mix(noise_burst(0.3,0.2,0.001,0.3),tone(160,0.3,'sine',0.001,0.3,fend=40)),0.7)
save('howl',tone(420,1.2,'sine',0.15,1.2,fend=620,vib=0.04),0.35)
save('growl',lp([noise()*0.8*env(i,int(SR*0.5),0.05,0.5)*(0.6+0.4*math.sin(i/SR*2*math.pi*28)) for i in range(int(SR*0.5))],0.08),0.5)
save('windup',tone(300,0.3,'sq',0.01,0.3,fend=500),0.25)
save('parry',mix(tone(1600,0.4,'sine',0.001,0.4),tone(2400,0.25,'sine',0.001,0.25),noise_burst(0.05,0.8)),0.6)
save('block',mix(tone(500,0.12,'sq',0.001,0.12,fend=300),noise_burst(0.08,0.5)),0.5)
save('eat',mix(*[pad([0]*int(SR*0.12*i)+noise_burst(0.07,0.2,0.002,0.07),0.4) for i in range(3)]),0.4)
save('potion',tone(500,0.3,'sine',0.01,0.3,fend=900,vib=0.05),0.4)
save('drink',mix(*[pad([0]*int(SR*0.15*i)+tone(300+i*40,0.1,'sine',0.005,0.1,fend=200),0.5) for i in range(3)]),0.4)
save('equip',mix(noise_burst(0.1,0.4),tone(900,0.08,'sq',0.001,0.08)),0.35)
save('fire',noise_burst(0.5,0.12,0.05,0.5),0.4)
save('rune',tone(660,0.4,'sine',0.005,0.4,vib=0.02),0.35)
save('thunder',mix(noise_burst(2.6,0.04,0.004,2.6,1.0),noise_burst(0.25,0.3,0.001,0.25,0.6),tone(45,2.4,'sine',0.02,2.4,fend=30)),0.8)
save('crow',mix(tone(620,0.16,'saw',0.005,0.16,fend=420),pad([0]*int(SR*0.22)+tone(600,0.16,'saw',0.005,0.16,fend=400),0.4)),0.35)
save('place',mix(tone(150,0.12,'sine',0.001,0.12),noise_burst(0.08,0.2)),0.5)

def ambience(name,dur,birds=0,crickets=0,wind=0.3,fire=0):
    n=int(SR*dur);w=lp([noise() for _ in range(n)],0.01);o=[x*wind*3 for x in w]
    for b in range(birds):
        t0=rnd.uniform(0,dur-1);f=rnd.uniform(2000,3400)
        for k in range(rnd.randint(2,5)):
            seg=tone(f*rnd.uniform(.9,1.15),0.08,'sine',0.005,0.08,fend=f*1.3)
            st=int((t0+k*0.11)*SR)
            for i,x in enumerate(seg):
                if st+i<n: o[st+i]+=x*0.12
    if crickets:
        for i in range(n):
            t=i/SR
            o[i]+=math.sin(2*math.pi*4200*t)*0.04*(1 if (t*28)%1<0.4 else 0)*(1 if (t*0.7)%1<0.55 else 0)
    if fire:
        for _ in range(int(dur*6)):
            st=rnd.randint(0,n-500)
            for i,x in enumerate(noise_burst(0.02,0.5)): o[st+i]+=x*0.15
    # crossfade loop seam
    f=int(SR*0.5)
    for i in range(f): o[i]=o[i]*(i/f)+o[n-f+i]*(1-i/f)
    save(name,o[:n-f],0.35)
ambience('amb_day',16,birds=14,wind=0.25)
ambience('amb_night',16,crickets=1,wind=0.2)
ambience('amb_indoor',12,wind=0.06,fire=1)

def music(name,bars,tempo,scale,prog,seed):
    r=random.Random(seed);beat=60/tempo;n=int(SR*beat*4*bars);o=[0.0]*n
    def pluck(f,st,dur,amp):
        s=int(st*SR);m=int(dur*SR)
        for i in range(m):
            if s+i>=n: break
            t=i/SR
            o[s+i]+=amp*math.exp(-t*4.5)*(math.sin(2*math.pi*f*t)+0.4*math.sin(4*math.pi*f*t)+0.15*math.sin(6*math.pi*f*t))
    def padn(f,st,dur,amp):
        s=int(st*SR);m=int(dur*SR)
        for i in range(m):
            if s+i>=n: break
            t=i/SR;e=min(1,t/0.6)*min(1,(dur-t)/0.6)
            o[s+i]+=amp*e*(math.sin(2*math.pi*f*t)+0.5*math.sin(2*math.pi*f*1.003*t))
    for b in range(bars):
        root=prog[b%len(prog)]
        for k,iv in enumerate([0,2,4]):
            padn(scale[(root+iv)%len(scale)]/2,b*4*beat,4*beat,0.05)
        pluck(scale[root%len(scale)]/4,b*4*beat,2,0.18)
        pluck(scale[(root+4)%len(scale)]/4,(b*4+2)*beat,2,0.12)
        for q in range(8):
            if r.random()<0.6:
                deg=root+r.choice([0,2,4,5,7])
                f=scale[deg%len(scale)]*(2 if deg>=len(scale) else 1)
                pluck(f,(b*4+q*0.5)*beat,1.2,0.11)
    save(name,lp(o,0.5),0.5)
D=[293.7,329.6,349.2,392.0,440.0,466.2,523.3]   # D dorian-ish
music('music_town',16,84,D,[0,3,5,4],3)
music('music_title',8,64,[220,246.9,261.6,293.7,329.6,349.2,392.0],[0,5,3,4],9)
print('audio ok')
