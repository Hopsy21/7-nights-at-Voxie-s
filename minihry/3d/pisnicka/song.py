"""Voxieho písnička pro animaci THE LAST CAKE (vlastní text i melodie).
Hlas: espeak-ng přeladěný přes WORLD na noty. Použití: python song.py <výstupní složka>"""
import sys, ctypes, numpy as np, pyworld as pw, espeakng_loader as el, soundfile as sf
from scipy.signal import butter, lfilter
SR=44100; BPM=132; B=60/BPM; OUT=sys.argv[1]
N=lambda m:440*2**((m-69)/12)
# ---------------------------------------------------------------- hlas
L=ctypes.CDLL(el.get_library_path()); buf=[]
ESR=L.espeak_Initialize(1,0,el.get_data_path().encode(),0)
CB=ctypes.CFUNCTYPE(ctypes.c_int,ctypes.POINTER(ctypes.c_short),ctypes.c_int,ctypes.c_void_p)
def _cb(w,n,e):
    if w and n>0: buf.append(np.ctypeslib.as_array(w,(n,)).copy())
    return 0
cb=CB(_cb); L.espeak_SetSynthCallback(cb); L.espeak_SetVoiceByName(b"en-us"); L.espeak_SetParameter(1,125,0)
def say(w):
    buf.clear(); s=w.encode(); L.espeak_Synth(s,len(s)+1,0,0,0,1,None,None); L.espeak_Synchronize()
    x=np.concatenate(buf).astype(float)/32768; i=np.where(abs(x)>.012)[0]; return x[max(0,i[0]-150):i[-1]+400]
def sing(w,notes,dur,form=.84):
    x=say(w); f0,t=pw.harvest(x,ESR,f0_floor=60,f0_ceil=400); sp=pw.cheaptrick(x,f0,t,ESR); ap=pw.d4c(x,f0,t,ESR)
    n=len(f0); m=int(dur/.005); on=min(int(.09/.005),n//3)         # začátek slova (souhláska) se neroztahuje
    src=np.interp(np.arange(m),[0,min(on,m//3),m-min(on,m//3),m-1],[0,on,n-1-on,n-1]).round().astype(int).clip(0,n-1)
    f=np.zeros(m); v=f0[src]>0; k=np.array_split(np.arange(m),len(notes))
    for q,no in zip(k,notes): f[q]=N(no)
    f=np.convolve(np.pad(f,8,'edge'),np.ones(9)/9,'same')[8:-8]*(1+.010*np.sin(np.arange(m)*.005*2*np.pi*5.4)*np.linspace(0,1,m)); f[~v]=0
    K=sp.shape[1]; w_=np.clip(np.arange(K)/form,0,K-1); S=np.array([np.interp(w_,np.arange(K),r) for r in sp[src]]); A=np.array([np.interp(w_,np.arange(K),r) for r in ap[src]])
    y=pw.synthesize(f.astype(float),np.ascontiguousarray(S),np.ascontiguousarray(A),ESR); y/=abs(y).max()+1e-9
    return np.interp(np.arange(int(len(y)*SR/ESR))*ESR/SR,np.arange(len(y)),y)
# ---------------------------------------------------------------- nástroje
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/a)*np.exp(-t/d)
def reed(m,d,v=.16):                # kolotočářské varhany
    n=int(d*SR); t=np.arange(n)/SR; f=N(m)*(1+.004*np.sin(2*np.pi*6*t)); p=2*np.pi*np.cumsum(f)/SR
    return v*sum(np.sin(p*k)/k**1.25 for k in(1,2,3,4,6))*np.minimum(1,t/.012)*np.minimum(1,(d-t)/.04).clip(0)
def bell(m,d=.9,v=.12): n=int(d*SR); t=np.arange(n)/SR; return v*env(n,.002,.28)*(np.sin(2*np.pi*N(m)*t)+.5*np.sin(2*np.pi*N(m)*2.76*t)*np.exp(-t*9)+.25*np.sin(2*np.pi*N(m)*5.4*t)*np.exp(-t*18))
def tuba(m,d=.3,v=.34): n=int(d*SR); t=np.arange(n)/SR; return v*env(n,.01,.16)*(np.sin(2*np.pi*N(m)*t)+.5*np.sin(4*np.pi*N(m)*t)+.22*np.sin(6*np.pi*N(m)*t))
R=np.random.default_rng(7)
def kick(): n=int(.2*SR); t=np.arange(n)/SR; return .5*np.sin(2*np.pi*(55*t+4*(1-np.exp(-t*30))))*np.exp(-t*16)
def snare(): n=int(.14*SR); return .16*R.standard_normal(n)*np.exp(-np.arange(n)/SR*28)
def clap(): n=int(.12*SR); b_,a_=butter(2,[900/(SR/2),3200/(SR/2)],'band'); return lfilter(b_,a_,R.standard_normal(n))*np.exp(-np.arange(n)/SR*34)*.5
def add(y,x,t): i=int(t*SR); x=x[:max(0,len(y)-i)]; y[i:i+len(x)]+=x
CH={'C':(36,43,[60,64,67]),'F':(41,36,[60,65,69]),'G':(43,38,[59,62,67]),'Am':(45,40,[60,64,69]),'E':(40,47,[59,64,68]),'Dm':(38,45,[62,65,69])}
def band(y,t0,chords,mel=None,claps=False):
    """každý akord 4 doby: bum-ca-bum-ca"""
    for i,c in enumerate(chords):
        a,b,tr=CH[c]; t=t0+i*4*B
        for q in range(4):
            add(y,tuba(a if q%2==0 else b),t+q*B)if q%2==0 else [add(y,reed(n,B*.42,.055),t+q*B)for n in tr]
            add(y,kick()if q%2==0 else snare(),t+q*B); add(y,snare()*.35,t+(q+.62)*B)
            if claps and q%2: add(y,clap(),t+q*B)
    for t,n in(mel or []): add(y,bell(n+12),t0+t*B); add(y,reed(n+12,B*.7,.05),t0+t*B)
def verse(y,vo,t0,lines,lead=True):
    for i,(ws) in enumerate(lines):
        q=0
        for w,ns in ws:
            d=len(ns)*B*(1.55 if q+len(ns)==7 else .97); add(vo,sing(w,[n-12 for n in ns],d),t0+(i*8+q)*B)
            for j,n in enumerate(ns): add(y,bell(n+12,.5,.05),t0+(i*8+q+j)*B)
            q+=len(ns)
        for j,n in enumerate((79,76,72)): lead and i<len(lines)-1 and add(y,bell(n+5*(i%2),.4,.07),t0+(i*8+7+j/3)*B)
def mix(y,vo,wow=.0018):
    dl=int(.021*SR); vo=vo+.35*np.pad(vo,(dl,0))[:len(vo)]; vo=np.tanh(vo*1.5)*.62
    r=np.zeros(len(vo))
    for d,g in((.041,.22),(.067,.17),(.103,.12)): k=int(d*SR); r+=g*np.pad(vo+y*.5,(k,0))[:len(vo)]
    z=y*.75+vo*.62+r; b_,a_=butter(2,[110/(SR/2),6200/(SR/2)],'band'); z=lfilter(b_,a_,z)       # kazeta: ořezané pásmo, kolísání, šum
    t=np.arange(len(z))/SR; z=np.interp(t+wow*np.sin(2*np.pi*.7*t)+wow*.25*np.sin(2*np.pi*6.3*t),t,z)+R.standard_normal(len(z))*.004
    return z/abs(z).max()*.86
V1=[[('hey',[67]),('hey',[67]),('children',[69,67]),('gather',[64,60]),('round',[62])],
    [('hear',[65]),('that',[65]),('silly',[67,65]),('Voxie',[62,59]),('sound',[60])],
    [('clap',[67]),('your',[67]),('hands',[69]),('and',[67]),('stomp',[72]),('your',[71]),('feet',[69])],
    [('take',[67]),('your',[65]),('place',[64]),('and',[62]),('take',[64]),('a',[62]),('seat',[60])]]
V2=[[('who',[67]),('wants',[67]),('cake',[69]),("i've",[67]),('got',[64]),('a',[60]),('slice',[62])],
    [('pink',[65]),('and',[65]),('sweet',[67]),('and',[65]),('oh',[62]),('so',[59]),('nice',[60])],
    [('one',[67]),('for',[67]),('you',[69]),('and',[67]),('one',[72]),('for',[71]),('me',[69])],
    [('blow',[67]),('the',[65]),('candles',[64,62]),('one',[64]),('two',[62]),('three',[60])]]
V3=[[('everybody',[72,72,71,69]),('sing',[69]),('a',[67]),('long',[65])],
    [('Voxie',[71,71]),('knows',[69]),('your',[67]),('favorite',[67,65]),('song',[64])],
    [('never',[69,69]),('leave',[67]),('and',[65]),('never',[64,62]),('grow',[65])],
    [('stay',[67]),('with',[67]),('us',[69]),('and',[71]),('watch',[72]),('the',[74]),('show',[76])]]
CV=['C','G','F','C','F','Am','G','C']; CC=['F','F','G','C','Dm','F','G','C']
FAN=[(0,72),(1,76),(1.5,76),(2,79),(3,76)]
def new(beats): n=int((beats*B+1.2)*SR); return np.zeros(n),np.zeros(n)
def save(n,z,out=None):               # po kouscích, libsndfile na dlouhém OGG padá
    with sf.SoundFile(f'{out or OUT}/{n}.ogg','w',SR,1,format='OGG',subtype='VORBIS') as f: [f.write(z[i:i+20000].astype(np.float32)) for i in range(0,len(z),20000)]
    print(n,round(len(z)/SR,2))
def main():
    y,v=new(36); band(y,0,['C'],FAN); band(y,4*B,CV,claps=True); verse(y,v,4*B,V1); save('last_cake_1',mix(y,v))
    y,v=new(36); band(y,0,['G'],[(0,74),(1,71),(2,74),(3,77)]); band(y,4*B,CV,claps=True); verse(y,v,4*B,V2); save('last_cake_2',mix(y,v))
    # refrén: na posledním slově vypadne proud (pásek doběhne)
    y,v=new(32); band(y,0,CC,claps=True); verse(y,v,0,V3); z=mix(y,v); c=int(30*B*SR); m=int(1.9*SR); s=np.linspace(1,0,m)**1.4; p=c+np.cumsum(s)
    save('last_cake_3',np.concatenate([z[:c],np.interp(p,np.arange(len(z)),z)*np.linspace(1,.2,m)]))
    # podklad pod vzpomínky: stejná písnička, pomalá a zatuchlá
    y,v=new(32)
    for i,c in enumerate(CV):
        a,b_,tr=CH[c]; add(y,tuba(a,.7,.3),i*4*B); [add(y,bell(n+12,1.3,.09),(i*4+q)*B)for q,n in enumerate((tr[0],tr[1],tr[2],tr[1]))]
    z=mix(y,v,.006)[:int(32*B*SR)]; t=np.arange(int(len(z)/.62))*.62; z=np.interp(t+260*np.sin(t/SR*2*np.pi*.33),np.arange(len(z)),z); b_,a_=butter(2,1500/(SR/2)); save('last_cake_bed',lfilter(b_,a_,z)*.75)
    # konec: prázdný oblek
    y,v=new(12); [add(y,bell(n+12,1.4,.10),i*B*1.5)for i,n in enumerate((67,67,69,67,64,60))]; 
    for i,(w,n) in enumerate((('who',[67]),('wants',[67]),('cake',[60]))): add(v,sing(w,[n[0]-12],B*(1.4 if i<2 else 3),.76),(1+i*1.6)*B)
    z=mix(y,v,.012); t=np.arange(int(len(z)/.68))*.68; save('last_cake_4',np.interp(t,np.arange(len(z)),z))
if __name__=='__main__': main()
