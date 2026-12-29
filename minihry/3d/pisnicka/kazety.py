"""Písničky postav pro VHS kazety (vlastní texty i melodie). Použití: python kazety.py <výstup> [jméno]
Stavba: 16 dob předehra · 32 sloka · 16 mezihra (karta postavy) · 32 refrén · 8 dohra."""
import sys, numpy as np, song as S
from scipy.signal import butter, lfilter
SR=S.SR; add=S.add; R=S.R
C=S.CH; C.update({'Dm':(38,45,[62,65,69]),'Bb':(46,41,[62,65,70])})
def lp(x,f): b,a=butter(2,f/(SR/2)); return lfilter(b,a,x)
def ks(m,d,br=.5):            # struna
    n=int(d*SR); p=int(SR/S.N(m)); e=np.zeros(n); e[:p]=lp(R.standard_normal(p*3),5000)[-p:]; a=np.zeros(p+2); a[0]=1; a[p]=-.996*(1-br); a[p+1]=-.996*br; return lfilter([1],a,e)*np.minimum(1,(n-np.arange(n))/900)
def chug(m,d,v=.2,g=9): x=sum(ks(m+q,d) for q in (0,7,12)); return v*lp(np.tanh(x*g),3600)
def lead(m,d,v=.13): n=int(d*SR); t=np.arange(n)/SR; f=S.N(m)*(1+.007*np.sin(2*np.pi*5.8*t)*np.minimum(1,t*4)); return v*lp(np.tanh(3.5*(2*((np.cumsum(f)/SR)%1)-1)),3300)*np.minimum(1,t/.006)*np.minimum(1,(d-t)/.03).clip(0)
def hat(v=.07): n=int(.05*SR); x=R.standard_normal(n)*np.exp(-np.arange(n)/SR*80); return v*(x-lp(x,6000))
def saw(m,d,v=.10): n=int(d*SR); t=np.arange(n)/SR; return v*lp(sum(2*((S.N(m)*q*t)%1)-1 for q in(1,1.006,.995)),900)*np.minimum(1,t/.35)*np.minimum(1,(d-t)/.4).clip(0)
def vib(m,d,v=.12): n=int(d*SR); t=np.arange(n)/SR; return v*np.exp(-t*2.2)*(np.sin(2*np.pi*S.N(m)*t)+.3*np.sin(8*np.pi*S.N(m)*t)*np.exp(-t*9))*(1+.3*np.sin(2*np.pi*5*t))
def words(s): return [(q[:-1].replace(',','').replace('?',''),int(q[-1])) for q in s.split()]
def voice(vo,t0,lines,mel,off,form,v=1.,whisper=0.,late=0.):
    for i,l in enumerate(lines):
        q=0
        for w,n in words(l):
            d=n*S.B*(1.55 if q+n==7 else .96); x=S.sing(w,[m+off for m in mel[i][q:q+n]],d,form); t=t0+(i*8+q)*S.B+late
            add(vo,x*v,t)
            if whisper: y=S.sing(w,[30]*n,d,form*1.15); y=np.sign(y)*abs(y)**.7*np.convolve(abs(y),np.ones(400)/400,'same'); z=R.standard_normal(len(y))*np.convolve(abs(y),np.ones(300)/300,'same'); add(vo,(z-lp(z,1200))*whisper*4,t+.05)
            q+=n
def setvoice(v): S.L.espeak_SetVoiceByName(v)
def run(name,bpm,V,VM,CL,CM,Vc,Cc,play,sing,post=None):
    S.B=60/bpm; y,v=S.new(106); ch=[Vc[0],Vc[1],Vc[-2],Vc[-1]]+Vc+[Cc[0],Cc[1],Cc[-2],Cc[-1]]+Cc+[Cc[-1]]*2
    for i,c in enumerate(ch): play(y,i*4*S.B,i,c)
    sing(v,16*S.B,V,VM,0); sing(v,64*S.B,CL,CM,1); z=S.mix(y,v); S.save(name,post(z) if post else z)
bell=S.bell
# ------------------------------------------------------------------ VOXIE: pouťový swing
def voxie():
    V=["Big1 brown1 bear1 with1 bow1 tie1 on1","Dancing2 here1 from1 dusk1 till1 dawn1","Shake1 my1 hand1 and1 hold1 it1 tight1","Everybody's4 safe1 tonight2"]
    K=["Voxie2 Voxie2 that's1 my1 name1","Every2 show1 is1 just1 the1 same1","Underneath3 the1 fur1 and1 glue1","Someone's2 looking2 back1 at1 you1"]
    def play(y,t,i,c):
        a,b,tr=C[c]; B=S.B
        for q in range(4):
            if i<2 and q%2: continue
            add(y,S.tuba(a if q%2==0 else b,.3,.36),t+q*B); add(y,S.kick() if q%2==0 else S.snare(),t+q*B); add(y,hat(.1),t+(q+.66)*B)
            for n in tr: add(y,S.reed(n,B*.28,.06),t+(q+.66)*B)
            if i>11: add(y,S.clap(),t+q*B) if q%2 else None
        if i<4 or 12<=i<16:       # trubka
            for q,n in enumerate((tr[2],tr[1],tr[2],tr[2]+5)): add(y,lead(n,B*.62,.10),t+(q+(.0 if q%2==0 else -.34))*B)
    def sing(v,t,l,m,k): voice(v,t,l,m,-12,.84)
    run('tape_voxie',138,V,[[65,69,72,69,72,69,65],[67,67,71,74,72,67,64],[65,69,72,74,74,72,69],[71,71,69,67,72,67,72]],K,[[72,72,67,67,64,67,72],[69,69,72,69,67,67,64],[69,69,72,69,68,68,71],[65,69,74,69,69,64,69]],['F','F','G','C','F','Dm','G','C'],['C','C','F','C','Am','E','Dm','Am'],play,sing)
# ------------------------------------------------------------------ COCOA: ukolébavka z hrací skříňky, dva hlasy
def cocoa():
    V=["Cocoa2 bakes1 a1 pizza2 pie1","Cheese1 and1 stars1 up1 in1 the1 sky1","If1 you're1 hungry2 if1 you're1 sad1","Take1 a1 slice1 and1 you'll1 be1 glad1"]
    K=["Hee1 hee1 Cocoa2 sing1 with1 me1","One1 and1 two1 and1 now1 we're1 three1","Someone2 small1 is1 in1 my1 head1","She1 would1 like1 to1 go1 to1 bed1"]
    def play(y,t,i,c):
        a,b,tr=C[c]; B=S.B
        for q,n in enumerate((tr[0],tr[1],tr[2],tr[1]+12,tr[2],tr[1],tr[2],tr[1])): add(y,bell(n+12,1.1,.07),t+q*B/2)
        if i>1: add(y,S.tuba(a,.5,.26),t); add(y,S.tuba(b,.4,.18),t+2*B); [add(y,ks(n,B*1.4,.5)*.12,t+q*B) for q in(1,3) for n in tr]
        if 3<i<22: add(y,S.kick()*.5,t); add(y,S.kick()*.5,t+2*B); add(y,hat(.08),t+B); add(y,hat(.08),t+3*B); add(y,S.clap()*.4,t+3*B)
        if i<4 or 12<=i<16: [add(y,vib(n+12,B*1.4,.11),t+q*B) for q,n in((0,tr[2]),(1.5,tr[1]),(2,tr[2]),(3,tr[0]))]
    def sing(v,t,l,m,k):
        setvoice(b"en-us+f3"); voice(v,t,l,m,0,1.06)
        if k: voice(v,t+16*S.B,l[2:],m[2:],12,1.30,.42,0,.06)        # Ema
        setvoice(b"en-us")
    run('tape_cocoa',108,V,[[67,64,67,72,71,67,64],[65,69,72,69,71,69,67],[64,67,72,67,69,72,69],[71,69,67,65,64,62,60]],K,[[69,72,69,65,67,72,67],[67,71,74,71,72,67,64],[69,72,69,64,68,71,68],[65,65,69,65,64,60,57]],['C','C','F','G','C','Am','G','C'],['F','C','G','C','Am','E','Dm','Am'],play,sing)
# ------------------------------------------------------------------ SQUIRM: rock
def squirm():
    V=["Plug1 me1 in1 and1 turn1 me1 loud1","Front1 row1 front1 row1 what1 a1 crowd1","Got1 no1 springs1 and1 got1 no1 strings1","Just1 a1 chip1 that1 wants1 to1 sing1"]
    K=["Number2 one1 fan1 number2 one1","Stay1 until2 the1 show1 is1 done1","If1 you1 leave1 I'll1 play1 alone1","Till1 the1 day1 that1 you1 come1 home1"]
    LK=[(0,81),(.5,84),(1,81),(1.5,79),(2,81),(3,76),(3.5,79)]
    def play(y,t,i,c):
        a,b,tr=C[c]; B=S.B; quiet=20<=i<22
        if quiet: [add(y,ks(n+12,B*2,.5)*.2,t+q*B) for q,n in enumerate((tr[0],tr[1],tr[2],tr[1]))]; return    # sám v prázdném sále
        for q in range(8): add(y,chug(a-(0 if a<43 else 12)+12,B*(.46 if q in(0,3,6) else .22),.17),t+q*B/2)
        for q in range(4): add(y,S.tuba(a,.3,.3),t+q*B); add(y,S.kick()*1.3,t+q*B) if q%2==0 else add(y,S.snare()*1.9,t+q*B); add(y,hat(.12),t+q*B); add(y,hat(.08),t+(q+.5)*B)
        add(y,S.kick(),t+2.5*B)
        if i<4 or 12<=i<16 or i>=24: [add(y,lead(n-(0 if c in('Am','F','C') else 2)+(3 if i%2 else 0),B*.48,.12),t+q*B) for q,n in LK]
    def sing(v,t,l,m,k): voice(v,t,l,m,-7,.97); v[:]=np.tanh(v*1.8)*.75 if k else v
    run('tape_squirm',152,V,[[69,69,69,72,69,67,69],[67,67,67,71,67,64,67],[65,65,69,69,67,67,71],[72,72,71,69,71,68,64]],K,[[72,72,69,72,71,69,67],[72,72,76,72,72,71,69],[69,69,69,72,71,67,67],[71,71,72,74,72,71,69]],['Am','Am','G','G','F','G','Am','E'],['F','G','C','Am','F','G','E','Am'],play,sing)
# ------------------------------------------------------------------ HOLLOW BUNNY: pomalý strašidelný valčík na čtyři
def hollow():
    V=["Hop1 hop1 children2 follow2 me1","Down1 where1 nobody3 can1 see1","Yellow2 ears1 and1 button2 eyes1","Every2 game1 has1 got1 a1 prize1"]
    K=["Who's1 the1 man1 inside2 the1 suit1","Hollow2 Bunny2 ain't1 he1 cute1","Count1 to1 ten1 and1 close1 the1 door1","No1 one's1 looking2 anymore3"]
    def play(y,t,i,c):
        a,b,tr=C[c]; B=S.B
        add(y,S.tuba(a-12 if a>43 else a,1.2,.4),t); add(y,S.kick()*.8,t); add(y,S.kick()*.5,t+B*.34)
        [add(y,ks(n-12,B*.5,.6)*.22,t+q*B) for q in(1,2,3) for n in tr[:2]]
        [add(y,saw(n-12,4*B,.05),t) for n in tr]
        for q,n in enumerate((tr[2]+12,tr[2]+11,tr[1]+12,tr[0]+12)): add(y,bell(n,1.6,.055),t+(q+.5)*B)
        if i%4==3: add(y,S.snare()*.5,t+3.5*B)
        if i>=16: add(y,hat(.12),t+B); add(y,hat(.12),t+3*B)
    def sing(v,t,l,m,k): voice(v,t,l,m,-17,.74,.95,.35)
    run('tape_hollow',96,V,[[69,64,69,72,71,68,64],[65,69,65,62,64,60,57],[69,64,69,72,71,68,64],[65,69,72,69,68,71,68]],K,[[69,72,76,72,71,69,64],[74,69,74,77,76,71,68],[65,69,65,69,69,64,60],[64,68,71,68,69,64,57]],['Am','E','Dm','Am','Am','E','F','E'],['Am','Am','Dm','E','F','Am','E','Am'],play,sing)
# ------------------------------------------------------------------ školicí kazeta: hudba z výtahu, na konci se zadrhne
def staff():
    S.B=60/104; y,v=S.new(84); B=S.B; ch=['C','Am','Dm','G']*5; M=[(0,76),(1.5,74),(2,72),(3,79)],[(0,76),(1,72),(2.5,69)],[(0,77),(1.5,76),(2,74),(3,72)],[(0,71),(1,74),(2,79)]
    for i,c in enumerate(ch):
        a,b,tr=C[c]; t=i*4*B; [add(y,vib(n,B*1.2,.07),t+q*B) for q in(.0,1.5,2.5) for n in tr]; add(y,S.tuba(a,.5,.3),t); add(y,S.tuba(b,.4,.25),t+2*B); [add(y,hat(.09),t+q*B/2) for q in range(8)]; add(y,S.kick()*.5,t); add(y,S.clap()*.25,t+3*B)
        [add(y,S.reed(n,B*.9,.07),t+q*B) for q,n in M[i%4]]
    S.save('tape_staff',S.mix(y,v,.0025)*.8)
if __name__=='__main__': [globals()[n]() for n in sys.argv[2:]]
