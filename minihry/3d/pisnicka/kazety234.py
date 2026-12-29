"""Písničky pro VHS kazety her 2, 3 a 4 (vlastní texty i melodie). python kazety234.py <výstup> [jméno…]
Text i takty bere z data/tapes.json dané hry, stejná stavba jako kazety.py: 16 + 32 + 16 + 32 + 8 dob."""
import sys, json, os, numpy as np, song as S, kazety as K
from kazety import C, add, ks, chug, lead, hat, saw, vib, voice, setvoice, lp, bell
SR=S.SR; R=S.R
Am=['Am','E','Dm','Am','Am','E','F','E']; Am2=['Am','Am','Dm','E','F','Am','E','Am']; Cd=['C','C','F','G','C','Am','G','C']; Cd2=['F','C','G','C','Am','E','Dm','Am']; Ro=['Am','Am','G','G','F','G','Am','E']; Ro2=['F','G','C','Am','F','G','E','Am']
mAm=[[69,64,69,72,71,68,64],[65,69,65,62,64,60,57],[69,64,69,72,71,68,64],[65,69,72,69,68,71,68]]; mAm2=[[69,72,76,72,71,69,64],[74,69,74,77,76,71,68],[65,69,65,69,69,64,60],[64,68,71,68,69,64,57]]
# druhá mollová melodie (klesavá) a její refrén
nAm=[[72,71,69,64,69,71,72],[71,68,64,64,68,69,71],[74,72,69,65,69,72,69],[69,68,69,71,72,71,69]]; nAm2=[[76,76,72,69,72,74,76],[76,74,72,69,71,72,69],[77,76,74,69,74,72,71],[68,68,71,74,71,68,64]]
mC=[[67,64,67,72,71,67,64],[65,69,72,69,71,69,67],[64,67,72,67,69,72,69],[71,69,67,65,64,62,60]]; mC2=[[69,72,69,65,67,72,67],[67,71,74,71,72,67,64],[69,72,69,64,68,71,68],[65,65,69,65,64,60,57]]
mR=[[69,69,69,72,69,67,69],[67,67,67,71,67,64,67],[65,65,69,69,67,67,71],[72,72,71,69,71,68,64]]; mR2=[[72,72,69,72,71,69,67],[72,72,76,72,72,71,69],[69,69,69,72,71,67,67],[71,71,72,74,72,71,69]]
def swing(y,t,i,c):       # rozladěná pouť
    a,b,tr=C[c]; B=S.B
    for q in range(4): add(y,S.tuba(a if q%2==0 else b,.4,.34),t+q*B); add(y,S.kick()*.8,t+q*B) if q%2==0 else add(y,S.snare()*.6,t+q*B); [add(y,S.reed(n+R.uniform(-.25,.25),B*.34,.055),t+(q+.6)*B) for n in tr]
    if i<4 or 12<=i<16: [add(y,bell(n+12+R.uniform(-.2,.2),1.2,.07),t+q*B) for q,n in enumerate((tr[2],tr[1],tr[2],tr[0]))]
def box(y,t,i,c):         # hrací skříňka
    a,b,tr=C[c]; B=S.B
    for q,n in enumerate((tr[0],tr[1],tr[2],tr[1]+12,tr[2],tr[1],tr[2],tr[1])): add(y,bell(n+12,1.3,.075),t+q*B/2)
    if i>1: add(y,S.tuba(a,.8,.24),t); [add(y,saw(n-12,4*B,.035),t) for n in tr]
    if i>=16: add(y,S.kick()*.4,t); add(y,S.kick()*.4,t+2*B); add(y,hat(.07),t+B); add(y,hat(.07),t+3*B)
def smoke(y,t,i,c):       # kouř: táhlé tóny a šum
    a,b,tr=C[c]; B=S.B; add(y,S.tuba(a-12 if a>43 else a,1.6,.36),t); [add(y,saw(n-12,4*B,.07),t) for n in tr]; [add(y,vib(n+12,B*2.2,.08),t+(q+.5)*B) for q,n in((0,tr[2]),(2,tr[1]))]
    add(y,S.kick()*.7,t); add(y,S.kick()*.4,t+B*.35); n=R.standard_normal(int(2*B*SR)); add(y,lp(n,900)*np.sin(np.linspace(0,np.pi,len(n)))*.05,t+2*B)
def rock(y,t,i,c):        # rock s vypadávající kapelou
    a,b,tr=C[c]; B=S.B
    if 20<=i<22: [add(y,ks(n,B*2,.5)*.2,t+q*B) for q,n in enumerate((tr[0],tr[1],tr[2],tr[1]))]; return
    for q in range(8):
        if R.random()<.13: continue
        add(y,chug(a-(0 if a<43 else 12),B*(.46 if q in(0,3,6) else .22),.20,14),t+q*B/2)
    for q in range(4): add(y,S.kick()*1.2,t+q*B) if q%2==0 else add(y,S.snare()*1.5,t+q*B); add(y,hat(.12),t+q*B)
    if i<4 or 12<=i<16 or i>=24: [add(y,lead(n-R.choice([0,0,1]),B*.48,.10),t+q*B) for q,n in[(0,81),(1,81),(1.5,79),(2,81),(3,76)]]
def march(y,t,i,c):       # rezavý pochod
    a,b,tr=C[c]; B=S.B
    for q in range(4): add(y,S.tuba(a if q%2==0 else b,.5,.4),t+q*B); add(y,S.kick()*1.1,t+q*B); add(y,S.snare()*(.8 if q%2 else .25),t+q*B)
    [add(y,ks(n-12,B*.7,.6)*.24,t+q*B) for q in(1,3) for n in tr]; [add(y,saw(n-12,4*B,.05),t) for n in tr]
    m=R.standard_normal(int(.12*SR)); add(y,lp(np.sin(2*np.pi*2100*np.arange(len(m))/SR)*np.exp(-np.arange(len(m))/SR*40),5000)*.10,t+3.5*B)
def jingle(y,t,i,c):      # televizní reklama
    a,b,tr=C[c]; B=S.B
    for q in range(4): add(y,S.tuba(a if q%2==0 else b,.3,.34),t+q*B); add(y,S.kick(),t+q*B) if q%2==0 else add(y,S.clap()*1.2,t+q*B); add(y,hat(.1),t+(q+.5)*B); [add(y,S.reed(n,B*.25,.07),t+(q+.5)*B) for n in tr]
    if i<4 or 12<=i<16 or i>=24: [add(y,bell(n+12,.6,.10),t+q*B/2) for q,n in enumerate((tr[0],tr[1],tr[2],tr[0]+12,tr[2],tr[1],tr[2],tr[0]+12))]
def disco(y,t,i,c):       # DJ Rewind
    a,b,tr=C[c]; B=S.B; e=i>=20
    for q in range(4): add(y,S.kick()*1.2,t+q*B); add(y,hat(.15),t+(q+.5)*B); [add(y,chug(a+(12 if k%2 else 0)-(0 if a<43 else 12),B*.22,.12,4),t+(q+k*.5)*B) for k in(0,1)]
    add(y,S.clap(),t+B); add(y,S.clap(),t+3*B)
    [add(y,vib(n+(11 if e and k%3==2 else 12),B*.4,.10),t+k*B/2) for k,n in enumerate((tr[0],tr[2],tr[1],tr[2],tr[0]+12,tr[2],tr[1],tr[2]))]
    if i%4==3: s=np.arange(int(.8*B*SR))/SR; add(y,lp(np.sin(2*np.pi*(900*s+500*np.sin(2*np.pi*5*s)))*R.standard_normal(len(s)),3000)*.16,t+3*B)
ST={'swing':(swing,(nAm,Am,nAm2,Am2),-15,.78),'box':(box,(mC,Cd,mC2,Cd2),0,1.10),'smoke':(smoke,(nAm,Am,mAm2,Am2),-2,1.16),'rock':(rock,(mR,Ro,mR2,Ro2),-7,.94),'march':(march,(mAm,Am,mAm2,Am2),-19,.70),
    'dream':(smoke,(mAm,Am,nAm2,Am2),-15,.80),'jingle':(jingle,(mC,Cd,mC2,Cd2),-9,.92),'growl':(march,(nAm,Am,mAm2,Am2),-21,.66),'hop':(box,(mAm,Am,nAm2,Am2),-14,.84),'disco':(disco,(mR,Ro,mR2,Ro2),-9,1.0)}
WHISPER={'smoke':(.4,.06),'march':(.8,.3),'dream':(.7,.3),'growl':(.9,.3),'hop':(.5,.2),'swing':(.25,.08)}
def wob(z,a=.004):        # pásek táhne
    t=np.arange(len(z))/SR; return np.interp(np.arange(len(z))+a*SR*np.sin(2*np.pi*.45*t)+a*.4*SR*np.sin(2*np.pi*2.7*t),np.arange(len(z)),z)
def make(name,c):
    if c.get('bed'):      # jen podklad (školicí a policejní kazety)
        S.B=60/c['bpm']; y,v=S.new(c['bed']); ch=(Cd if c['style']=='box' else Am)*8
        [ST[c['style']][0](y,i*4*S.B,i,ch[i]) for i in range(c['bed']//4)]; S.save(name,wob(S.mix(y,v)*.62)); return
    play,(vm,vc,cm,cc),off,form=ST[c['style']]; w=WHISPER.get(c['style'],(0,0))
    def sing(v,t,l,m,k):
        if c.get('voice'): setvoice(c['voice'].encode())
        voice(v,t,l,m,off,form,1.,w[0]*.5,w[1]*.25); setvoice(b'en-us')
        if c.get('second') and k: setvoice(b'en-us+f3'); voice(v,t+16*S.B,l[2:],m[2:],12,1.30,.40,0,.06); setvoice(b'en-us')
    K.run(name,c['bpm'],c['v'],vm,c['c'],cm,vc,cc,play,sing,wob)
if __name__=='__main__':
    D=json.load(open(os.path.join(sys.argv[1],'..','data','tapes.json')))
    for n in sys.argv[2:]: make('tape_'+n,D[n]['song'])
