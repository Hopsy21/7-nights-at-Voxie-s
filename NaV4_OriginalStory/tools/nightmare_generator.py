"""Nightmare Voxie a Nightmare Hollow Bunny pro 4. hru.
Vychází přímo z hotových modelů Old Voxieho 1979 a Hollow Bunnyho 1980 (NaV3_OriginalStory/tools), které přetvoří do zrůd:
delší končetiny, drápy, drsná rozedraná kůže, dvě řady tesáků a druhá tlama v břiše.
Použití: python3 nightmare_generator.py voxie|bunny out.glb   (klouby se jmenují jako u předlohy, póza je v natočení uzlů)"""
import os,sys
WHO,OUT=sys.argv[1],sys.argv[2]; VX=WHO=='voxie'
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../NaV3_OriginalStory/tools/',('voxie_stage' if VX else 'hollow_bunny')+'_generator.py')
src=open(SRC).read(); src=src[:src.index("\nTREE=[('hips'")]
if VX: PAL="Y,YD,YL,CM,CMD,CML='#2c1a10','#1a0f09','#3d2617','#46331f','#2e2114','#574229'; PAW,PAWL,PAWD=CM,CML,CMD; RED,RD2,RL='#5a1236','#33091f','#741c48'; PK,PKD='#4a2420','#331614'; SEAM='#0c0705'; DK2='#130b07'; WH='#a8946a'\n"
else:
    PAL="Y,YD,YL,CM,CMD,CML='#4c3f16','#2e260b','#5e5020','#5f543a','#413925','#736849'; PK,PKD='#5e2c30','#421c20'; RED='#5a0c12'; RD2,RL='#30060a','#74161c'; SEAM='#1a1506'; WH='#a89c78'\n"
    for a,b in (("'#fff6e4'","'#736849'"),("'#ae8c28'","'#2a220a'"),("'#f8b8ca'","'#6e383c'"),("'#d8343c'","'#74161c'"),("'#801018'","'#30060a'")): src=src.replace(a,b)
src=src.replace('def suit(',PAL+'def suit(',1)
_a=sys.argv; sys.argv=['x','old','/dev/null'] if VX else ['x','/dev/null']; exec(compile(src,SRC,'exec')); sys.argv=_a
g=np.random.default_rng(80 if VX else 79); LOCK=LK_ if VX else lock
MOLD='#120c08' if VX else '#2b2a10'; GORE='#3a0c0a'; CHAR='#0a0705'; GUM='#4a1014'; GUM2='#2c080b'; IVR=['#b8a272','#a08a5c','#c8b588','#8a744a']
for n in ('chest','head','jaw'): P[n]=PP()
def noz(p,test): P[p].o.p=[q for q in P[p].o.p if not test(q[0])]   # odebrat díly předlohy
def fang(p,a,d,L,w,bend=(0,0,0)): # zahnutý tesák s dásní a krví u kořene
    a=A3(*a); d=A3(*d); d/=np.linalg.norm(d); m=a+d*L*.55; e=a+d*L+A3(*bend); c=lin(IVR[int(g.integers(0,4))])*g.uniform(.75,1.05)
    seg(p,a-d*w*.2,a+d*w*.35,w*1.35,GUM,WT); seg(p,a,m,w,c,WT,.80); seg(p,m-d*.004,e,w*.80,c*.95,WT,.08); seg(p,a+d*w*.3,a+d*w*.75,w*1.08,'#5a0c0c',WT)
def claw(p,a,d,L,w,dn=(0,-1,0)):
    a=A3(*a); d=A3(*d); d/=np.linalg.norm(d); d2=d+A3(*dn)*.55; d2/=np.linalg.norm(d2); m=a+d*L*.5; seg(p,a-d*.02,a+d*.022,w*1.4,DKM,ME); seg(p,a,m,w,'#1c1714',WT,.82); seg(p,m-d*.005,m+d2*L*.55,w*.82,'#2c2620',WT,.05)
def fur(p,c,s,dens=1.,skip=()): # drsná slepená srst: odstávající špičaté cáry ve vrstvách
    c=A3(*c); s=A3(*s)
    for ax in (0,2):
        o=2-ax
        for sg in (1,-1):
            for i in range(int(dens*s[o]*s[1]*230)):
                q=c.copy(); q[ax]+=sg*(s[ax]/2-.006); q[o]+=g.uniform(-.49,.49)*s[o]; q[1]+=g.uniform(-.40,.49)*s[1]
                if any(np.all(np.abs(q-A3(*h))<A3(*r)) for h,r in skip): continue
                n_=np.zeros(3); n_[ax]=sg; sd=np.zeros(3); sd[o]=g.uniform(-.45,.45); d=A3(0,-1,0)+n_*g.uniform(.12,.55)+sd; d/=np.linalg.norm(d); L=g.uniform(.05,.125); w=g.uniform(.022,.055)
                x=np.cross(d,n_); x/=np.linalg.norm(x); B(p,q+d*L/2,(w,L,.010),lin([Y,YD,YL,Y,YD,MOLD][int(g.integers(0,6))])*g.uniform(.7,1.15),np.stack([x,d,np.cross(x,d)],1),CL,.12)
def hem(p,c,s,L=.06): # rozedraný spodní lem
    c=A3(*c); s=A3(*s)
    for ax in (0,2):
        o=2-ax; n=int(s[o]/.034)
        for sg in (1,-1):
            for i in range(n): q=c.copy(); q[ax]+=sg*(s[ax]/2-.004); q[o]+=((i+.5)/n-.5)*s[o]; q[1]-=s[1]/2; l=L*g.uniform(.4,1.5); z=np.full(3,.010); z[1]=l; z[o]=.034; B(p,q-[0,l*.45,0],z,[YD,Y,MOLD][i%3],rot((0,0,1),np.pi) if True else None,CL,.25)
def gash(p,c,ax,sg,L,w=.040,a=.5,n=3): # sečné rány: tmavá trhlina, maso, stehy
    c=A3(*c); o=2-ax if ax!=1 else 0; v=1 if ax!=1 else 2; d=np.zeros(3); d[o]=np.sin(a); d[v]=np.cos(a); t=np.zeros(3); t[o]=np.cos(a); t[v]=-np.sin(a); N_=np.zeros(3); N_[ax]=sg
    for k in range(n): m=c+t*(k-(n-1)/2)*w*2.1; l=L*(1-.18*abs(k-(n-1)/2)); seg(p,m-d*l/2,m+d*l/2,w,CHAR,CL,.35,.012); seg(p,m-d*l*.38+N_*.002,m+d*l*.36+N_*.002,w*.5,GORE,WT,.3,.012)
# ---------- HRUDNÍK s druhou tlamou ----------
BY=1.10; shell('chest',(0,1.23,0),(.78,.80,.50),[((0,BY-1.23,.25),(.31,.165,.16)),((-.27,.27,.25),(.09,.09,.10)),((.38,.10,-.05),(.06,.17,.11)),((.20,.40,.05),(.12,.06,.12)),((-.38,-.24,.08),(.06,.10,.08)),((-.12,.12,-.25),(.17,.20,.08)),((.24,-.22,-.25),(.09,.11,.08))],base=Y,cream=((0,-.08,.25),(.33,.30,.05)),cc=CM,mold=.60,sd=5 if VX else 8)
B('chest',(0,1.22,-.06),(.62,.66,.20),'#070404'); B('chest',(0,BY,.05),(.60,.30,.06),'#1c0406',m=WT)
for e in (1,-1): # dásně kolem břišní tlamy
    for k in range(9): x=-.28+.07*k; B('chest',(x,BY+e*(.165+.010*np.cos(k*2.)),.225),(.074,.040,.075),[GUM,GUM2,'#5a181a'][k%3],rot((0,0,1),g.uniform(-.15,.15)),WT)
    B('chest',(.305*e,BY,.225),(.040,.30,.070),GUM,m=WT)
for e in (1,-1):
    for k in range(8): x=-.255+.073*k; fang('chest',(x,BY+e*.155,.245),(g.uniform(-.10,.10),-e,.12),(.13 if k in(1,6) else .085)*g.uniform(.9,1.2),.036,(0,0,-.012))
    for k in range(9): x=-.260+.065*k; fang('chest',(x,BY+e*.150,.175),(g.uniform(-.15,.15),-e,.10),.075*g.uniform(.8,1.2),.026)
    for k in range(3): fang('chest',(.292*e,BY-.07+.07*k,.225),(-e,g.uniform(-.2,.2),.15),.065,.030)
tg=[(0,BY-.05,.10),(.02,BY-.08,.22),(.05,BY-.14,.31),(.06,BY-.23,.335),(.03,BY-.32,.325),(.05,BY-.39,.345)]
for k,(a,b) in enumerate(zip(tg[:-1],tg[1:])): seg('chest',a,b,.125-.017*k,['#6a1a20','#7a242a'][k%2],WT,.88,.034); seg('chest',A3(*a)+[0,.004,.012],A3(*b)+[0,.004,.012],.012,'#3c0a10',WT)
for x,L in ((-.20,.10),(.17,.07),(-.05,.05),(.25,.13)): seg('chest',(x,BY-.17,.268),(x,BY-.17-L,.264),.012,'#6a0808',WT); B('chest',(x,BY-.17-L,.266),(.018,.022,.016),'#6a0808',m=WT) # sliny a krev
for k in range(4): # žebra v dírách
    y=1.32+.075*k
    for e in (1,-1): seg('chest',(e*.05,y,.10),(e*.33,y+.02,.12),.026,'#55565c',ME); seg('chest',(e*.33,y+.02,.12),(e*.345,y,-.12),.026,'#45464c',ME)
[B('chest',(.012*np.sin(k),.92+.052*k,-.16),(.13,.036,.09),STL if k%2 else DKM,m=ME) for k in range(13)]
for k in range(6): a=A3(-.14+.05*k,1.42-.03*(k%3),-.18); cable('chest',[a,a+[.02,-.08,-.11],a+[-.03,-.22,-.13]],.015,CAB[k%5])
SK=[((0,BY,.25),(.36,.26,.1)),((0,1.50,.27),(.24,.10,.1))]
fur('chest',(0,1.23,0),(.78,.80,.50),.85,SK); hem('chest',(0,1.23,0),(.78,.80,.50),.07)
for e in (1,-1): B('chest',(.315*e,1.475,.252),(.085,.150,.012),'#4c4a4e',m=ME); LOCK('chest',(.315*e,1.475,.278),1,.125,.022)
gash('chest',(.23,1.38,.256),2,1,.20,.022,.35); gash('chest',(-.392,1.38,.05),0,-1,.24,.026,.3); gash('chest',(.12,1.30,-.254),2,-1,.30,.026,-.4)
for a,d in (((.22,1.60,-.10),(.25,1,-.35)),((-.25,1.58,-.12),(-.35,1,-.3)),((.02,1.50,-.22),(.1,.6,-1)),((-.16,1.18,-.22),(-.3,.3,-1)),((.27,1.16,-.20),(.4,.35,-1))): seg('chest',a,A3(*a)+A3(*d)/np.linalg.norm(d)*.20,.030,'#4a4a50',ME,.35); seg('chest',a,A3(*a)+A3(*d)/np.linalg.norm(d)*.04,.060,GUM2,WT)   # endo tyče prorazily záda
[B('chest',(0,1.62+.028*k,.02*k*.4),(.17,.018,.17) if k%2 else (.11,.026,.11),STL if k%2 else DKM,m=ME) for k in range(7)]
for e in (1,-1): cable('chest',[(.11*e,1.60,.04),(.17*e,1.68,.08),(.12*e,1.76,.05)],.018,CAB[0 if e>0 else 1]); meat('chest',(.07*e,1.60,.05),(.08*e,1.80,.06),.030,3)
Rb=rot((0,0,1),-.16)                                                                                                             # potrhaný motýlek
for e in (1,-1): suit('chest',(.115*e,1.520-.018*e,.305),(.165,.140,.055),Rb@rot((0,0,1),.10*e),RED,RL,RD2,.012); [B('chest',(.205*e+.0*k,1.470-.018*e+.034*k,.305),(.045+.03*(k%2),.028,.034),RED if k%2 else RD2,Rb) for k in range(4)]
suit('chest',(0,1.520,.318),(.060,.086,.060),Rb,RD2,RED,RD2,.010)
if not VX: suit('chest',(0,.93,-.310),(.17,.17,.13),base=CM,lt=CML,dk=CMD,e=.02); fur('chest',(0,.93,-.31),(.17,.17,.13),2.)
# ---------- HLAVA ----------
fz=.31; ex,ey=.165,2.055; shell('head',(0,1.975+.03,0),(.70,.53,.62),[((-ex,.05,.31),(.098,.088,.09)),((ex,.05,.31),(.098,.088,.09)),((-.35,-.06,.10),(.05,.13,.13)),((.35,.13,-.10),(.05,.10,.10)),((.24,.26,.02),(.10,.06,.12)),((-.10,.05,-.31),(.16,.14,.06)),((.30,-.14,.31),(.07,.10,.10))],base=Y,mold=.60,sd=11 if VX else 14)
B('head',(0,2.00,-.04),(.56,.40,.40),'#060404')
EG=mt('nm_eye',0,.4,[1.,.05,.02] if VX else [1.,.86,.52]); EC=mt('nm_core',0,.4,[1.,.55,.35] if VX else [1.,1.,.92]); EH=mt('nm_halo',0,.6,[.30,.008,.0] if VX else [.22,.15,.05])
for e in (1,-1):
    x=ex*e; joint('head',(x,ey,.205),.06,2)
    for k in range(8): a=k*np.pi/4; B('head',(x+.068*np.cos(a),ey+.060*np.sin(a),.235),(.026,.052,.05),STL if k%2 else DKM,rot((0,0,1),a),ME)
    R_=rot((0,0,1),.30*e); B('eye_'+('R' if e>0 else 'L'),(x,ey,.256),(.100,.066,.010),'#180302',R_,EH); B('eye_'+('R' if e>0 else 'L'),(x,ey,.262),(.070,.042,.014),'#200302',R_,EG); B('eye_'+('R' if e>0 else 'L'),(x-.004*e,ey,.270),(.018,.038,.008),'#301008',R_,EC)
    suit('head',(x+.004*e,ey+.105,fz+.018),(.235,.052,.075),rot((0,0,1),.36*e),YD,Y,CHAR,.010); [seg('head',(x+e*(-.08+.04*k),ey+.10-e*0+.012*k,fz+.05),(x+e*(-.08+.04*k)+.01*e,ey+.055+.014*k,fz+.072),.026,YD,CL,.1) for k in range(5)]   # zamračené obočí
    for k in range(3): seg('head',(x+e*.05,ey-.10-.022*k,fz+.004),(x-e*(.05-.01*k),ey-.085-.026*k,fz+.004),.010,CHAR,CL,1.,.012)     # váčky pod očima
    seg('head',(x-.02*e,ey-.075,fz+.006),(x-.035*e,ey-.21,fz+.008),.014,'#4a0606',WT); seg('head',(x+.03*e,ey-.075,fz+.006),(x+.030*e,ey-.16,fz+.008),.009,'#4a0606',WT)
# čenich s nakrčeným nosem
MW,MH=(.40,.150) if VX else (.36,.135); suit('head',(0,1.885,fz+.085),(MW,MH,.21),base=CM,lt=CML,dk=CMD,e=.014)
for k in range(4): B('head',(0,1.965+.022*k,fz+.115-.026*k),(.150-.012*k,.018,.045),CMD if k%2 else YD,rot((1,0,0),-.5))
B('head',(0,1.955,fz+.190),(.140,.078,.060) if VX else (.115,.066,.050),'#0a0606' if VX else '#4a1c22',m=WT); [B('head',(.034*e,1.945,fz+.221 if VX else fz+.216),(.030,.026,.006),'#020101') for e in (1,-1)]
B('head',(0,1.868,fz+.191),(.012,.10,.008),CHAR); gash('head',(.10,1.90,fz+.191),2,1,.11,.012,.5); fur('head',(0,1.885,fz+.075),(MW,MH,.17),1.4,[((0,1.9,fz+.2),(.12,.1,.05))])
if not VX:
    for e in (1,-1): [seg('head',(.15*e,1.90-.025*k,fz+.15),(.37*e,1.93-.075*k,fz+.17),.008,'#2a2620') for k in range(3)]
# horní dáseň a tesáky: přední oblouk + boky, druhá řada uvnitř
B('head',(0,1.765,.09),(.60,.05,.42),GUM2,m=WT); B('head',(0,1.795,fz+.09),(MW-.02,.05,.19),GUM,m=WT)
up=[(x,1.785,fz+.165) for x in np.linspace(-.165,.165,8)]
for i,c in enumerate(up): fang('head',c,(g.uniform(-.08,.08),-1,.10),(.165 if i in ((1,6) if VX else (3,4)) else .095)*g.uniform(.9,1.15),.042 if VX or i not in(3,4) else .058,(0,0,-.018))
for x in np.linspace(-.15,.15,7): fang('head',(x,1.780,fz+.085),(g.uniform(-.15,.15),-1,0),.07*g.uniform(.8,1.2),.030)
for e in (1,-1):
    for k in range(5): fang('head',(.285*e,1.755,.245-.085*k),(-.10*e,-1,g.uniform(-.1,.1)),.095*g.uniform(.8,1.2),.036,(-.012*e,0,0))
    B('head',(.352*e,1.82,-.03),(.016,.11,.36),'#4a484c',m=ME); LOCK('head',(.368*e,1.83,-.03),2,.25,.028); joint('head',(.350*e,1.745,-.12),.07)
HK=[((ex*e,ey-.02,.31),(.13,.17,.08)) for e in (1,-1)]+[((0,1.88,.35),(.22,.12,.2))]
fur('head',(0,2.005,0),(.70,.53,.62),.95,HK); hem('head',(0,2.005,-.02),(.70,.53,.56),.05); gash('head',(-.02,2.20,.313),2,1,.12,.020,-.3,2); gash('head',(.354,2.02,.12),0,1,.22,.024,.4); gash('head',(.18,2.04,-.313),2,-1,.24,.024,.3)
for k in range(16): a=A3(g.uniform(-.30,.30),2.265,g.uniform(-.28,.26)); d=A3(g.uniform(-.5,.5),1,g.uniform(-.9,-.1)); d/=np.linalg.norm(d); seg('head',a,a+d*g.uniform(.05,.11),.040,[Y,YD,YL][k%3],CL,.08,.012)
for k in range(4): cable('head',[(.18+.03*k,2.24,.04),(.20+.05*k,2.33+.02*(k%2),.06),(.26+.05*k,2.27,.12)],.014,CAB[k])
# ---------- ČELIST ----------
JH=A3(0,1.745,-.12); suit('jaw',(0,1.625,.12),(.58,.105,.52),base=Y,lt=YL,dk=YD,e=.014); suit('jaw',(0,1.625,.415),(.40,.095,.13),base=CM,lt=CML,dk=CMD,e=.012); B('jaw',(0,1.680,.13),(.52,.022,.50),GUM2,m=WT); B('jaw',(0,1.682,.42),(.37,.026,.11),GUM,m=WT)
for i,x in enumerate(np.linspace(-.165,.165,8)): fang('jaw',(x,1.680,.455),(g.uniform(-.08,.08),1,.12),(.140 if i in (0,7) else .085)*g.uniform(.9,1.15),.038,(0,0,-.012))
for x in np.linspace(-.14,.14,6): fang('jaw',(x,1.680,.375),(g.uniform(-.15,.15),1,0),.065*g.uniform(.8,1.2),.028)
for e in (1,-1):
    for k in range(5): fang('jaw',(.262*e,1.675,.32-.085*k),(-.08*e,1,0),.085*g.uniform(.8,1.2),.034)
    seg('jaw',(.27*e,1.63,-.02),(.345*e,1.745,-.12),.040,STL,ME); seg('jaw',(.30*e,1.66,.10),(.335*e,1.80,.05),.016,'#a4a6ad',ME); meat('jaw',(.24*e,1.68,-.06),(.25*e,1.82,-.05),.026,3)
tg=[(0,1.695,.05),(.01,1.715,.22),(.03,1.715,.36),(.06,1.690,.50),(.075,1.60,.555),(.06,1.50,.545),(.085,1.42,.565)]
for k,(a,b) in enumerate(zip(tg[:-1],tg[1:])): seg('jaw',a,b,.130-.013*k,['#6a1a20','#7a242a'][k%2],WT,.9,.032)
for x,L in ((-.15,.09),(-.02,.05),(.16,.13)): seg('jaw',(x,1.60,.482),(x,1.60-L,.482),.012,'#6a0808',WT); B('jaw',(x,1.60-L,.482),(.018,.022,.016),'#6a0808',m=WT)
fur('jaw',(0,1.625,.12),(.58,.105,.52),1.6,[((0,1.63,.42),(.22,.1,.12))]); hem('jaw',(0,1.625,.12),(.58,.105,.52),.07)
# ---------- KONČETINY: srst, rány, drápy ----------
for e,n in ((-1,'L'),(1,'R')):
    x=.49*e; w=wr(e); noz('forearm_'+n,lambda V:V[:,1].max()<w[1]-.09)
    fur('arm_'+n,(x,1.34,0),(.215,.325,.235),1.7); hem('arm_'+n,(x,1.34,0),(.215,.325,.235),.07); fur('forearm_'+n,(x,.965,0),(.195,.235,.215),1.8); hem('forearm_'+n,(x,.965,0),(.195,.235,.215),.06); gash('arm_'+n,(x+.110*e,1.36,.02),0,e,.19,.020,.3); gash('arm_'+n,(x,1.36,.120),2,1,.16,.018,-.35,2)
    for i in range(4): a=w+[(i-1.5)*.054,-.11,.02]; b=a+[(i-1.5)*.012,-.10,.030]; c=b+[(i-1.5)*.008,-.085,.035]; f='forearm_'+n; seg(f,a,b,.042,STL,ME); B(f,b,(.052,.034,.050),DKM,m=ME); seg(f,b,c,.038,'#5c5d64',ME); suit(f,(a+b)/2+[0,.012,.004],(.050,.062,.056),base=PAW if VX else CM,lt=CML,dk=CMD,e=.006); claw(f,c,(0,-1,.45),.17,.036,(0,-.3,-.8))
    f='forearm_'+n; a=w+[-.115*e,-.06,.05]; seg(f,a,a+[-.05*e,-.07,.03],.040,STL,ME); claw(f,a+[-.05*e,-.07,.03],(-.3*e,-1,.4),.13,.034,(0,-.3,-.8))
    lx=.175*e; fur('leg_'+n,(lx,.605,0),(.25,.335,.29),1.5); hem('leg_'+n,(lx,.605,0),(.25,.335,.29),.07); fur('shin_'+n,(lx,.265,0),(.23,.175,.27),1.8); hem('shin_'+n,(lx,.265,0),(.23,.175,.27),.05); gash('leg_'+n,(lx+.127*e,.62,.0),0,e,.22,.022,.25); gash('leg_'+n,(lx,.64,-.147),2,-1,.20,.022,.3)
    B('leg_'+n,(lx-.03*e,.66,.147),(.12,.16,.012),'#070404'); bone('leg_'+n,(lx-.03*e,.75,.150),(lx-.03*e,.57,.150),.030); [B('leg_'+n,(lx-.03*e+.065*q,.66,.150),(.018,.17,.016),GORE,m=WT) for q in (1,-1)]
    for k in (-1,0,1): claw('shin_'+n,(.18*e+.10*k,.055,.325),(.1*k,.12,1),.15,.050,(0,-.9,0))
def tip(n,e): # horní článek králičího ucha: srst podle ohybu předlohy + roztřepená špička
    Rb_=rot((1,0,0),0. if e<0 else 1.05); J=A3(.19*e,2.640,-.04); k=len(P['ear_'+n].o.p); fur('ear_'+n,(0,.155,0),(.17,.27,.11),2.); [seg('ear_'+n,(g.uniform(-.07,.07),.28,g.uniform(-.04,.04)),(g.uniform(-.09,.09),g.uniform(.31,.37),g.uniform(-.05,.05)),.035,[Y,YD][i%2],CL,.1,.012) for i in range(9)]
    P['ear_'+n].o.p[k:]=[(V@Rb_.T+J,F,N@Rb_.T,U,C,m) for V,F,N,U,C,m in P['ear_'+n].o.p[k:]]
def grime(p,c,s,k): # špína a zaschlá krev na světlých plochách
    c=A3(*c); s=A3(*s)
    for i in range(k):
        ax=int(g.integers(0,3)); sg=1 if ax else g.choice([-1,1]); u,v=[q for q in range(3) if q!=ax]; z=np.full(3,.006); z[u]=g.uniform(.03,.10); z[v]=g.uniform(.02,.07); q=c.copy(); q[ax]+=sg*(s[ax]/2+.001+.0004*i)
        for w in (u,v): q[w]+=g.uniform(-1,1)*max(0,s[w]/2-z[w]/2-.012)
        B(p,q,z,[CMD,YD,'#2a0b09',CMD,MOLD][i%5])
grime('head',(0,1.885,fz+.085),(MW,MH,.21),22); [grime('shin_'+n,(.18*e,.072,.08),(.315,.130,.48),18) for e,n in ((-1,'L'),(1,'R'))]
for e,n in ((-1,'L'),(1,'R')): # uši: potrhané okraje a díry
    c=A3(.262*e,2.375,-.02) if VX else A3(.19*e,2.455,-.04); s_=(.185,.18,.115) if VX else (.17,.34,.11); fur('ear_'+n,c,s_,1.6,[(c+[0,0,.06],(.045,.13,.03))]); (None if VX else tip(n,e)); gash('ear_'+n,c+[.02*e,0,s_[2]/2+.008],2,1,.10,.016,.3,2)
if VX: hem('hat',(0,2.30,.02),(.42,.04,.41),.035); gash('hat',(.02,2.47,.166),2,1,.16,.020,.4)
# zašpinění + nerovnoměrná barva kůže
for n in list(P):
    P[n].o.p=[(V,F,N,U,C*(np.clip(.50+.95*vn(V*6.+1.7,31),.45,1.15)[:,None] if m['name']=='cloth' else A3(.62,.56,.52) if m['name']=='metal' else 1),m) for V,F,N,U,C,m in P[n].o.p]
# ---------- PROPORCE: dlouhé ruce a nohy, velká hlava vpředu ----------
UPY=.075; HS=A3(1.13,1.13,1.13); HP=A3(0,1.66,0); SH=lambda e:sh(e)
def warp(n,V):
    V=np.array(V,float)
    if n.startswith(('leg_','shin_')): return V*[1.03,1+UPY/.82,1.03] if n[0]=='l' or True else V
    if n.startswith(('arm_','forearm_')): q=SH(1 if n.endswith('R') else -1); return q+(V-q)*[1.10,1.24,1.10]+[0,UPY,0]
    if n in ('head','jaw','hat','ear_L','ear_R','eye_L','eye_R'): return HP+(V-HP)*HS+[0,UPY+.045,.10]
    return V+[0,UPY,0]
part_=[n for n in P if n not in ('mic',)]
TR=[('hips',None,(0,.84,0)),('leg_L','hips',hp(-1)),('shin_L','leg_L',kn(-1)),('leg_R','hips',hp(1)),('shin_R','leg_R',kn(1)),('chest','hips',(0,.86,0)),('arm_L','chest',sh(-1)),('forearm_L','arm_L',el(-1)),('arm_R','chest',sh(1)),('forearm_R','arm_R',el(1)),('head','chest',(0,1.66,0)),('jaw','head',JH),('ear_L','head',sL),('ear_R','head',sR),('eye_L','head',(-ex,ey,.26)),('eye_R','head',(ex,ey,.26))]+([('hat','head',(0,2.262,.02))] if VX else [])
NT=[(n,p,tuple(warp(n,A3(*v)))) for n,p,v in TR]
tog=lambda C:np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055)
def nrm(n,N): k=1/A3(1.03,1+UPY/.82,1.03) if n.startswith(('leg_','shin_')) else 1/A3(1.10,1.24,1.10) if n.startswith(('arm_','forearm_')) else A3(1,1,1); N=N*k; return N/np.linalg.norm(N,axis=1,keepdims=True)
P={n:P[n] for n,_,_ in NT}
for n in P: P[n].o.p=[(warp(n,V),F,nrm(n,N),None,tog(np.clip(C,0,1)),m) for V,F,N,_,C,m in P[n].o.p]
write(OUT,P,NT,'NightmareVoxie' if VX else 'NightmareHollowBunny',1.0)
# póza: shrbený, hlava nakloněná, čelist dokořán, ruce s drápy vpřed (jen natočení uzlů, klouby zůstávají čisté)
r_=lambda x=0,y=0,z=0:rot((0,1,0),y)@rot((1,0,0),x)@rot((0,0,1),z)
POSE={'chest':r_(.20),'head':r_(-.10,0,.13 if VX else -.15),'jaw':r_(.52),'arm_L':r_(-.12,0,-.20),'arm_R':r_(-.38,0,.24),'forearm_L':r_(-.42),'forearm_R':r_(-.75),'leg_L':r_(-.10,0,-.03),'shin_L':r_(.10),'leg_R':r_(.07,0,.03),'shin_R':r_(.0)}
if VX: POSE['hat']=r_(-.12,0,-.16)
else: POSE['ear_L']=r_(-.10,0,.24); POSE['ear_R']=r_(.12,0,-.30)
b=open(OUT,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n])
for q in J['nodes']:
    if q.get('name') in POSE: R=POSE[q['name']]; w=np.sqrt(1+np.trace(R))/2; q['rotation']=[float(v) for v in ((R[2,1]-R[1,2])/4/w,(R[0,2]-R[2,0])/4/w,(R[1,0]-R[0,1])/4/w,w)]
j=json.dumps(J).encode(); j+=b' '*(-len(j)%4); rest=b[20+n:]
open(OUT,'wb').write(struct.pack('<III',0x46546C67,2,20+len(j)+len(rest))+struct.pack('<II',len(j),0x4E4F534A)+j+rest)
