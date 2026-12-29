"""Trailer „How it changed“: HTML → Three.js → první Godot → dnešní verze. Vypravěč t01–t20 (hlas/), české titulky.
python build_evolution.py <složka záběrů> <hlas> <výstup.mp4>  – záběry viz SRC níže; plán a střihy v S."""
import sys, os, json, subprocess, numpy as np, soundfile as sf
from concurrent.futures import ThreadPoolExecutor
from scipy.signal import butter, lfilter
E,VO,OUT=sys.argv[1:4]; R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W=E+'/seg'; os.makedirs(W,exist_ok=True)
P='/home/user/Project/'; FONT=R+'/NaV1/fonts/mono.ttf'; SR=44100
SRC=json.load(open(E+'/src.json'))      # jméno → [soubor, posun v s]
PL=json.load(open(E+'/plan.json'))      # [{vo, cs, tag, vhs, clips:[[zdroj, od, délka(váha), crop?]], pad, min}]
def run(a): subprocess.run(['ffmpeg','-nostdin','-v','error','-y']+a,check=True)
def dur(f): return float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f]))
def esc(t): return t.replace('\\','\\\\').replace(':','\\:').replace("'",'\u2019').replace(',','\\,').replace('%','\\%')
# ---------------------------------------------------------------- časová osa
t=0.; segs=[]
for q in PL:
    d=(dur(f"{VO}/{q['vo']}.mp3") if q.get('vo') else 0)+q.get('pad',.35)+q.get('lead',0); d=max(d,q.get('min',0)); d=round(d*30)/30
    tot=sum(c[2] for c in q['clips']); left=d
    for i,c in enumerate(q['clips']):
        k=round(d*c[2]/tot*30)/30 if i<len(q['clips'])-1 else left; left-=k
        segs.append(dict(q=q,c=c,t=t+d-left-k,d=k,first=i==0,qd=d,off=d-left-k))
    q['t']=t; q['d']=d; t+=d
T=t; print('délka',round(T,1))
def make(i):
    s=segs[i]; q=s['q']; c=s['c']; f,o=SRC[c[0]] if c[0]!='black' else (None,0); d=s['d']; opt=c[3] if len(c)>3 else {}
    vf='scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720'
    if opt.get('crop'): a,b,x,y=opt['crop']; vf=f'crop=iw*{a}:ih*{b}:iw*{x}:ih*{y},'+vf     # odstřihne staré titulky
    if c[0] in 'HT': vf+=',eq=gamma=1.35:saturation=1.2'     # webové verze jsou tmavé
    if opt.get('zoom'): vf+=f",scale=w='1280*(1+{opt['zoom']}*t/{d})':h=-2:eval=frame,crop=1280:720"
    vf+=',fps=30,setsar=1'
    v=q.get('vhs',0)
    if v: vf+=f",rgbashift=rh={int(2+3*v)}:bh=-{int(2+3*v)},noise=alls={int(8+16*v)}:allf=t,drawgrid=w=iw:h=3:t=1:c=black@{.10+.12*v:.2f}"
    if opt.get('bw'): vf+=',hue=s=0,eq=contrast=1.25'
    if opt.get('txt'):
        for (tx,y,sz,col) in opt['txt']: vf+=f",drawtext=fontfile={FONT}:text='{esc(tx)}':fontsize={sz}:fontcolor={col}:x=(w-tw)/2:y={y}"
    if q.get('cs') and c[0]!='black': vf+=',drawbox=x=0:y=0:w=iw:h=62:c=black:t=fill,drawbox=x=0:y=ih-122:w=iw:h=122:c=black:t=fill'     # pruhy: titulky se neperou s texty her
    if q.get('tag'): vf+=f",drawtext=fontfile={FONT}:text='{esc(q['tag'])}':fontsize=26:fontcolor=0xff4fd8:x=40:y=19"
    if q.get('cs'):
        ls=q['cs'].split('|')
        for j,l in enumerate(ls): vf+=f",drawtext=fontfile={FONT}:text='{esc(l)}':fontsize=28:fontcolor=white:borderw=3:bordercolor=black:x=(w-tw)/2:y=h-{(74 if len(ls)==1 else 54)+(len(ls)-1-j)*38}"
    vf+=',format=yuv420p'
    src=['-f','lavfi','-t',str(d+.2),'-i','color=0x050506:s=1280x720:r=30'] if f is None else ['-ss',f'{o+c[1]:.3f}','-i',f]
    run(src+['-an','-vf',vf,'-frames:v',str(round(d*30)),'-c:v','libx264','-preset','veryfast','-threads','1','-crf','19',f'{W}/{i:03d}.mp4'])
with ThreadPoolExecutor(int(os.environ.get('J','4'))) as ex: list(ex.map(make,range(len(segs))))
open(W+'/l.txt','w').write(''.join(f"file '{W}/{i:03d}.mp4'\n" for i in range(len(segs))))
# ---------------------------------------------------------------- zvuk
N=int((T+.5)*SR); M=np.zeros(N); V=np.zeros(N); X=np.zeros(N); rng=np.random.default_rng(3)
def load(f,ss=0,d=None):
    a=['ffmpeg','-nostdin','-v','error']+(['-ss',str(ss)] if ss else [])+(['-t',str(d)] if d else [])+['-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-']
    return np.frombuffer(subprocess.check_output(a),np.float32).astype(float)
def put(b,x,at,g=1.):
    i=int(at*SR); x=x[:max(0,N-i)]; b[i:i+len(x)]+=x*g
def flt(x,f,k): B,A=butter(2,np.array(f)/(SR/2),k); return lfilter(B,A,x)
def fade(x,a,b): n=len(x); x=x.copy(); i=int(a*SR); j=int(b*SR); x[:i]*=np.linspace(0,1,i); x[n-j:]*=np.linspace(1,0,j); return x
at={q['id']:q['t'] for q in PL if 'id' in q}
def norm(x): return x/(np.sqrt(np.mean(x**2))+1e-9)*.10
hp=norm(load(E+'/bed/tape_happy.ogg')); dk=norm(load(E+'/bed/tape_dark.ogg')); pu=norm(load(E+'/bed/tape_pulse.ogg'))
b=at['break']; body=np.concatenate([hp[:int(45.7*SR)]]*2)[:int((b+1.2)*SR)]
n=int(1.2*SR); j=int(b*SR); pos=np.cumsum(np.linspace(1,0,n)); stop=np.interp(pos,np.arange(n),body[j:j+n]); put(M,np.concatenate([body[:j],stop]),0,.62)      # pásek se zastaví
z=at['now']; e=at['many']; put(M,fade(dk[:int((e-z+1.0)*SR)],2.,1.),z,.75)
u=norm(load(R+'/NaV4_OriginalStory/audio/unc_rewind.ogg')); put(M,fade(u[:int((z-b)*SR)],.8,.6),b+1.0,.6)
l=at['last']; put(M,fade(pu[:int((l-e)*SR)],.1,.05),e,.85)
f=at['end']; u2=norm(load(R+'/NaV4_OriginalStory/audio/unc_nbunny.ogg')); put(M,fade(u2[int(6*SR):int((6+T-l)*SR)],.3,.8),l,.8)
duck=np.ones(N)
for q in PL:
    if not q.get('vo'): continue
    x=load(f"{VO}/{q['vo']}.mp3"); k=int(q['vo'][1:]); x=flt(x,[150,5600],'band'); x=np.tanh(x/abs(x).max()*1.7)*.80; tt=np.arange(len(x))/SR
    w=.0010+(.0016 if k>=9 else 0); x=np.interp(tt+w*np.sin(2*np.pi*.8*tt),tt,x)
    s=q['t']+q.get('lead',0); put(V,x,s,1.)
    if k>=9:
        for dl,g in((.09,.22),(.19,.14),(.31,.09)): put(V,flt(x,2200,'low'),s+dl,g*(1.6 if k>=15 else 1))
    if k>=15:     # pod hlasem šeptá hlubší dvojník
        lo=np.interp(np.arange(int(len(x)/.80))*.80,np.arange(len(x)),x); put(V,flt(lo,900,'low'),s+.03,.30)
    i=int(s*SR); duck[max(0,i-int(.15*SR)):i+len(x)+int(.1*SR)]=.42
duck=np.convolve(duck,np.ones(6000)/6000,'same')
sfx=lambda n,g=4: load(f'{R}/NaV{g}_OriginalStory/sfx/{n}.wav')
for q in PL:
    for (n,o,g) in q.get('sfx',[]): put(X,sfx(n) if ':' not in n else sfx(n[2:],int(n[0])),q['t']+o,g)
for s in segs:
    o=s['c'][3] if len(s['c'])>3 else {}
    if o.get('snd'): x=load(SRC[s['c'][0]][0],SRC[s['c'][0]][1]+s['c'][1],s['d']); put(X,fade(x,.02,.05),s['t'],o['snd'])
hiss=flt(rng.standard_normal(N),[900,7000],'band')*.004; mx=np.tanh((M*duck*1.0+V*.95+X*.8+hiss)*1.1)*.92
sf.write(W+'/a.wav',mx,SR)
run(['-f','concat','-safe','0','-i',W+'/l.txt','-i',W+'/a.wav','-c:v','libx264','-preset','fast','-crf','25','-maxrate','3200k','-bufsize','8000k','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',OUT]); print(OUT,dur(OUT))
