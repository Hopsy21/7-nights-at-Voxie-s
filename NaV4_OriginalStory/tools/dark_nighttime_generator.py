"""Dark Nighttime – čtyřruká noční loutka-DJ pro 4. hru. Bledá měsíční maska s úsměvem z klavírních kláves, desky místo uší,
gramofon v hrudi, přetržené provázky a pásky z kazet. Použití: python3 dark_nighttime_generator.py out.glb"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__)); s=open(HERE+'/room_generator.py').read(); exec(compile(s[:s.index('# ---------- PODLAHA')],'room','exec'))
g=np.random.default_rng(12); FL.clear()
NB,NB2,NBL,NBD='#1c1934','#12102a','#332c5c','#0a0818'; VI,VID='#6a35a8','#3c1c68'; BONE,BONE2,BONED='#b4ad9f','#968d80','#5e554a'; BLK='#050408'; STL,DKM='#75757f','#2c2c34'; RED='#5a0c18'
EY=mt('dn_eye',0,.4,[.80,.62,1.]); EQ=mt('dn_eq',0,.4,[.34,.05,.85]); ST=mt('dn_star',0,.5,[.42,.36,.16]); VN=mt('vinyl',.15,.28)
Z=lambda p,c,s,col,e=.010,R=None,m=CL:bx(p,c,s,col,e,R,m)
def fr(p,c,s,col,n,R=np.eye(3),L_=.07): # roztřepený spodní okraj rukávu
    for ax in (0,2):
        o=2-ax
        for q in (-1,1):
            for i in range(n): d=np.zeros(3); d[ax]=q*(s[ax]/2-.004); d[o]=((i+.5)/n-.5)*s[o]; l=L_*g.uniform(.4,1.4); z=np.full(3,.012); z[1]=l; z[o]=s[o]/n*.95; d[1]=-l*.45; B(p,A3(*c)+R@d,z,[col,NB2,NBD][i%3],R@RZ(pi),CL,.2)
def string(p,a,L_,sw): # přetržený provázek loutky
    pv=A3(*a)
    for k in range(6): n=A3(a[0]+sw*np.sin(k*.9)*.03,a[1]+L_*(k+1)/6,a[2]+.012*np.sin(k*1.7)); cyl(p,pv,n,.0035,.0035,'#c8c0b0',5); pv=n
def tape(p,a,n,sd): # zamotaný pásek z kazety
    r=np.random.default_rng(sd); q=A3(*a)
    for k in range(n): w=q+A3(r.uniform(-.06,.06),-r.uniform(.03,.09),r.uniform(-.05,.05)); d=w-q; l=np.linalg.norm(d); d/=l; u=np.cross(d,A3(0,0,1)); u/=np.linalg.norm(u); B(p,(q+w)/2,(.016,l*1.1,.003),'#3a2218',np.stack([u,d,np.cross(u,d)],1),PL); q=w
def vinyl(p,c,r,R,lab=VI): # gramofonová deska, osa z
    c=A3(*c); f=lambda z:c+R@A3(0,0,z)
    prism(p,disc(r,28),c,R,.014,'#0c0a10',VN)
    for k,q in enumerate((.92,.82,.72,.62,.52)): prism(p,disc(r*q,28),f(0),R,.0155+.0012*k,['#1a1722','#0a080e'][k%2],VN)
    prism(p,disc(r*.38,18),f(0),R,.024,lab); prism(p,disc(r*.30,18),f(0),R,.027,VID); [prism(p,star(r*.09),c+R@(RZ(a)@A3(0,r*.21,.014)),R,.004,'#e8d890',ST) for a in np.arange(3)*2*pi/3]; prism(p,disc(r*.045,8),f(0),R,.036,STL,ME)
    [prism(p,[(r*.45*np.cos(a),r*.45*np.sin(a)),(r*.93*np.cos(a-.05),r*.93*np.sin(a-.05)),(r*.93*np.cos(a+.05),r*.93*np.sin(a+.05))],f(.0),R,.0222,'#34303f',VN) for a in (.6,.6+pi)]
def jnt(p,c,r=.05): ball(p,c,r,STL,ME,7); [cyl(p,A3(*c)-A3(r*1.15,0,0),A3(*c)+A3(r*1.15,0,0),r*.42,r*.42,DKM,8,ME)]
# ---------- NOHY: hubené, pruhované, špičaté boty ----------
for e,n in ((-1,'L'),(1,'R')):
    x=.13*e; a,b='leg_'+n,'shin_'+n; jnt(a,(x,.98,0),.055); jnt(b,(x,.54,0),.045)
    for k in range(6): Z(a,(x,.92-.062*k,0),(.125-.004*k,.060,.125-.004*k),NBL if k%2 else NB2,.012)
    for k in range(6): Z(b,(x,.48-.062*k,0),(.108-.005*k,.060,.108-.005*k),NB2 if k%2 else NBL,.012)
    Z(b,(x,.095,0),(.13,.07,.13),VID,.014); Z(b,(x,.045,.05),(.13,.09,.25),NBD,.022); Z(b,(x,.060,.205),(.09,.07,.11),NBD,.020,RX(-.25)); Z(b,(x,.105,.265),(.05,.08,.05),NBD,.014,RX(.5)); ball(b,(x,.150,.285),.024,'#c9a24c',ME,6)
# ---------- BOKY, HRUDNÍK S GRAMOFONEM ----------
Z('hips',(0,1.03,0),(.36,.16,.24),NB2,.03); Z('hips',(0,1.11,0),(.38,.05,.26),VID,.014); Z('hips',(0,1.11,.13),(.09,.075,.02),'#c9a24c',.010,None,ME); moon('hips',(-.008,1.11,.143),np.eye(3),.026,.008,NBD)
for k in range(7): a=-.9+.30*k; prism('hips',[(-.055,0),(.055,0),(.01,-.17-.05*(k%2))],(.15*np.sin(a)*1.25,1.09,.12*np.cos(a)+.01),RY(a)@RX(-.10),.012,[NB,NBL][k%2])
for k in range(6): a=pi-.8+.32*k; prism('hips',[(-.06,0),(.06,0),(.0,-.26-.07*(k%2))],(.15*np.sin(a)*1.2,1.09,.12*np.cos(a)-.01),RY(a)@RX(-.12),.012,[NB,NBD][k%2])
for k in range(7): cyl('chest',(0,1.14+.032*k,-.02),(0,1.166+.032*k,-.02),.055,.055,STL if k%2 else DKM,10,ME)      # odhalená páteř
for e in(-1,1): cyl('chest',(.07*e,1.12,.0),(.13*e,1.40,.02),.013,.013,[RED,'#25408a'][e>0],6,PL); tape('chest',(.05*e,1.36,.05),4,5+e)
Z('chest',(0,1.48,0),(.44,.24,.27),NB,.035); Z('chest',(0,1.70,0),(.58,.27,.30),NB,.040); Z('chest',(0,1.855,0),(.50,.07,.27),NB2,.024)
Z('chest',(0,1.62,.140),(.40,.37,.035),NBD,.014); Z('chest',(0,1.62,.160),(.375,.345,.015),DKM,.006,None,ME)
cyl('chest',(.155,1.765,.165),(.155,1.765,.205),.022,.022,STL,12,ME); cyl('chest',(.155,1.765,.200),(.150,1.66,.203),.008,.008,'#b8b8c0',7,ME); cyl('chest',(.150,1.66,.203),(.095,1.60,.198),.008,.007,'#b8b8c0',7,ME); Z('chest',(.090,1.594,.197),(.026,.036,.014),RED,.004,RZ(-.8),PL)   # raménko
for k in range(3): cyl('chest',(-.155+.045*k,1.468,.166),(-.155+.045*k,1.468,.186),.014,.012,[VI,STL,VI][k],10,PL); Z('chest',(.05+.038*k,1.468,.168),(.022,.022,.018),['#c03048',STL,'#e8d890'][k],.004,None,PL)
vinyl('disc',(-.028,1.632,.182),.142,np.eye(3))
for _ in range(16): e=g.choice([-1,1]); y=g.uniform(1.40,1.83); prism('chest',star(g.uniform(.010,.022)),(e*g.uniform(.215,.28) if y>1.6 else e*.212,y,.152 if y>1.6 else .137),RZ(g.uniform(0,6)),.005,'#e8d890',ST)
for _ in range(22): prism('chest',star(g.uniform(.012,.028)),(g.uniform(-.24,.24),g.uniform(1.58,1.83),-.152),RY(pi)@RZ(g.uniform(0,6)),.005,'#e8d890',ST)
moon('chest',(.0,1.52,-.137),RY(pi),.07,.008,'#e8d890',ST)
for a,b,r_ in (((-.10,1.44,.137),(-.21,1.36,.12),0),((.14,1.37,-.137),(.20,1.55,-.139),0)): cyl('chest',a,b,.006,.006,RED,5)
for k in range(11): a=(k-5)*.50; q=.155 if k%2 else .185; prism('chest',[(-.075,0),(.075,0),(.0,-q)],(.135*np.sin(a),1.915,.105*np.cos(a)),RY(a)@RX(-.95),.012,[VID,BONE2,NBL][k%3]); 
for k in range(5): cyl('chest',(0,1.88+.030*k,0),(0,1.905+.030*k,0),.050 if k%2 else .062,.050 if k%2 else .062,DKM if k%2 else STL,10,ME)
# ---------- ČTYŘI RUCE ----------
SH={'arm1':(.335,1.80,0),'arm2':(.285,1.56,-.03)}
def hand(p,w,e,sz=1.):
    w=A3(*w); Z(p,w+[0,-.05*sz,0],(.115*sz,.10*sz,.060*sz),BONE,.020,None,PL); Z(p,w+[0,.012,0],(.085,.05,.075),VID,.012)
    prism(p,disc(.026*sz,10),w+[0,-.05*sz,.031*sz],np.eye(3),.006,NBD); moon(p,w+[0,-.05*sz,.035*sz],np.eye(3),.018*sz,.004,'#e8d890',ST)
    for i in range(4):
        o=(i-1.5)*.029*sz; a=w+[o,-.098*sz,0]; m=a+[o*.35,-.095*sz,.022*sz]; t=m+[o*.2,-.085*sz,.040*sz]; q=t+[0,-.055*sz,.040*sz]; ball(p,a,.0165*sz,DKM,ME,5); cyl(p,a,m,.0125*sz,.0110*sz,BONE,7,PL); ball(p,m,.0150*sz,DKM,ME,5); cyl(p,m,t,.0110*sz,.0095*sz,BONE,7,PL); cyl(p,t,q,.0100*sz,.0012,BLK,6,PL)
    a=w+[-.058*e*sz,-.035*sz,.01]; m=a+[-.055*e*sz,-.055*sz,.025*sz]; t=m+[-.012*e*sz,-.065*sz,.035*sz]; cyl(p,a,m,.0135*sz,.0115*sz,BONE,7,PL); ball(p,m,.0150*sz,DKM,ME,5); cyl(p,m,t,.0110*sz,.0015,BLK,6,PL)
HND={}
for an,(sx_,sy,sz_) in SH.items():
    U,Fo=(.40,.42) if an=='arm1' else (.36,.39)
    for e,n in ((-1,'L'),(1,'R')):
        x=sx_*e; a=an+'_'+n; f='fore'+an[-1]+'_'+n; h='hand'+an[-1]+'_'+n; jnt(a,(x,sy,sz_),.062 if an=='arm1' else .052)
        if an=='arm1': Z(a,(x+.012*e,sy+.030,sz_),(.17,.10,.19),VID,.034); [prism(a,[(-.045,0),(.045,0),(0,-.10)],(x+.012*e+.092*np.sin(q),sy-.0,sz_+.10*np.cos(q)),RY(q)@RX(-.15),.010,NBL) for q in (np.arange(7)-3)*.55+pi/2*e]
        for k in range(6): Z(a,(x,sy-.045-(U-.09)*(k+.5)/6,sz_),(.088-.003*k,(U-.09)/6-.003,.088-.003*k),NBL if k%2 else NB2,.012)
        jnt(f,(x,sy-U,sz_),.040); y0=sy-U
        for k in range(6): Z(f,(x,y0-.040-(Fo-.08)*(k+.5)/6,sz_),(.072+.006*k,(Fo-.08)/6-.003,.072+.006*k),NB2 if k%2 else NB,.012)
        fr(f,(x,y0-Fo+.045,sz_),(.108,.05,.108),NB,5); w=(x,y0-Fo-.005,sz_); HND[h]=w; hand(h,w,e,1.12 if an=='arm1' else .95); string(h,(x,w[1]+.03,sz_-.05),.30+.10*(e>0),e); 
        if e*(1 if an=='arm1' else -1)>0: tape(f,(x+.05,y0-.10,sz_+.05),7,int(40+sx_*100))
# ---------- HLAVA: měsíční maska ----------
hy=2.27; Z('head',(0,hy,-.03),(.56,.50,.42),NB2,.050); 
Z('head',(0,hy+.115,.185),(.54,.23,.10),BONE,.040,None,PL); [Z('head',(e*.225,hy-.075,.185),(.10,.24,.10),BONE,.034,None,PL) for e in(-1,1)]; Z('head',(0,hy+.045,.180),(.12,.20,.09),BONE,.016,None,PL)
Z('head',(0,hy-.035,.205),(.40,.045,.075),BONE2,.016,None,PL); Z('head',(0,hy+.03,.235),(.055,.07,.035),BONE2,.014,None,PL)
for e in(-1,1):
    x=.135*e; prism('head',disc(1,18)*[.092,.080],(x,hy+.082,.237),RZ(.22*e),.006,'#241a30'); prism('head',disc(1,18)*[.080,.069],(x,hy+.082,.238),RZ(.22*e),.010,BLK)
    n='eye_'+('R' if e>0 else 'L')
    for k in range(14): a=k*.75; r=.058-.0036*k; b=(k+1)*.75; r2=.058-.0036*(k+1); cyl(n,(x+np.cos(a)*r,hy+.082+np.sin(a)*r*.86,.246),(x+np.cos(b)*r2,hy+.082+np.sin(b)*r2*.86,.246),.0045,.0045,'#a890e0',5,EQ)      # hypnotická spirála
    ball(n,(x,hy+.082,.249),.0165,'#ffffff',EY,7)
    for k in range(5): h_=[.05,.10,.075,.115,.045][k if e>0 else 4-k]; Z('eq',(e*(.176+.019*k)-.0*e,hy-.045-h_/2+.0,.238),(.012,h_,.006),'#8a30e0',.002,None,EQ)                                      # slzy = ekvalizér
    prism('head',[(-.085,0),(.085,.045*e),(.085,.062*e+.004),(-.085,.020)] if e>0 else [(-.085,.045),(.085,0),(.085,.020),(-.085,.066)],(x,hy+.172,.238),np.eye(3),.010,BLK)
for a,b in (((.05,hy+.228,.232),(.02,hy+.165,.237)),((.02,hy+.165,.237),(.045,hy+.12,.237)),((-.20,hy+.21,.232),(-.165,hy+.175,.236))): cyl('head',a,b,.003,.003,BONED,4)
moon('head',(0,hy+.185,.238),RZ(.4),.030,.006,VI)
def smile(p,yc,sg,zf,n=13,top=True): # řada klavírních kláves po oblouku úsměvu
    for k in range(n):
        u=(k+.5)/n*2-1; x=u*.205; y=yc+.080*u*u; z=zf-.050*u*u; L_=.076-.018*u*u; Z(p,(x,y+sg*L_/2,z),(.0290,L_,.030),'#e6dcc0' if (k*7)%5 else '#cdbd92',.005,RZ(.34*u),PL)
        if k%7 not in (2,6) and k<n-1: v=(k+1.)/n*2-1; Z(p,(v*.205,yc+.080*v*v+sg*.022,zf-.050*v*v+.014),(.0125,.044,.016),BLK,.003,RZ(.34*v),PL)
Z('head',(0,hy-.115,.12),(.42,.20,.12),'#160508',.020); 
for k in range(17): u=k/8-1; Z('head',(u*.215,hy-.052+.085*u*u,.222-.050*u*u),(.032,.026,.040),'#3a0a18',.008,RZ(.34*u))
smile('head',hy-.064,-1,.222)
JP=(0,hy-.10,-.10); 
for k in range(17): u=k/8-1; Z('jaw',(u*.215,hy-.222+.110*u*u,.214-.050*u*u),(.034,.040,.044),'#3a0a18',.008,RZ(.45*u))
smile('jaw',hy-.212,1,.214)
Z('jaw',(0,hy-.262,.150),(.34,.075,.16),BONE,.030,None,PL); [Z('jaw',(e*.205,hy-.215,.140),(.11,.10,.15),BONE,.030,RZ(.45*e),PL) for e in(-1,1)]; Z('jaw',(0,hy-.305,.165),(.13,.040,.10),BONE2,.014,None,PL); Z('jaw',(0,hy-.245,.02),(.36,.06,.26),NB2,.020)
for e in(-1,1): cyl('jaw',(.24*e,hy-.10,-.10),(.225*e,hy-.215,.10),.016,.016,STL,8,ME); cyl('jaw',(.092*e,hy-.225,.232),(.092*e,hy-.300,.226),.003,.003,BLK,4)
tg=[(0,hy-.19,.05),(.01,hy-.185,.20),(.03,hy-.235,.27),(.045,hy-.34,.285),(.035,hy-.45,.275),(.05,hy-.52,.30)]
for k,(a,b) in enumerate(zip(tg[:-1],tg[1:])): d=A3(*b)-A3(*a); l=np.linalg.norm(d); d/=l; u=A3(1,0,0); u=u-d*(u@d); u/=np.linalg.norm(u); B('jaw',(A3(*a)+A3(*b))/2,(.060-.006*k,l*1.15,.006),'#3a2218',np.stack([u,d,np.cross(u,d)],1),PL)      # jazyk = magnetofonový pásek
# sluchátka s deskami místo uší
for k in range(13): a=-pi/2+pi*k/12; Z('head',(.315*np.sin(a),hy+.02+.300*np.cos(a),-.05),(.085,.046,.085),NBL if k%2 else DKM,.012,RZ(-a),PL)
for e,n in ((-1,'ear_L'),(1,'ear_R')): Z('head',(.312*e,hy+.01,-.05),(.075,.20,.20),VID,.034); vinyl(n,(.366*e,hy+.01,-.05),.190,RY(pi/2*e))
# noční čepice s měsícem na konci
Z('cap',(0,hy+.265,-.05),(.50,.075,.40),VID,.030); [prism('cap',star(.020),(-.18+.09*k,hy+.265,.152),np.eye(3),.008,'#e8d890',ST) for k in range(5)]
pts=[(0,hy+.29,-.05),(.03,hy+.41,-.07),(.10,hy+.50,-.09),(.20,hy+.54,-.10),(.30,hy+.51,-.09),(.375,hy+.43,-.07),(.41,hy+.33,-.05)]
for k,(a,b) in enumerate(zip(pts[:-1],pts[1:])): r1,r2=[.215,.170,.128,.094,.066,.045,.026][k:k+2]; cyl('cap',a,b,r1,r2*1.03,[NB,NBL][k%2],10,CL)
for _ in range(14): t=g.uniform(0,2.4); k=int(t); a,b=A3(*pts[k]),A3(*pts[k+1]); c=a+(b-a)*(t-k); r=[.215,.170,.128,.094][k]*1.0; q=g.uniform(-1.2,1.2); prism('cap',star(.020),c+A3(np.sin(q),0,np.cos(q))*r*.97,RY(q)@RX(-.35),.006,'#e8d890',ST)
cyl('cap',(.41,hy+.33,-.05),(.412,hy+.28,-.05),.004,.004,'#c9a24c',5,ME); moon('cap',(.405,hy+.215,-.05),RZ(-.3),.070,.030,'#f0e2a0',ST)
string('head',(-.12,hy+.29,-.02),.34,1)
NT=[('hips',None,(0,1.05,0)),('leg_L','hips',(-.13,.98,0)),('shin_L','leg_L',(-.13,.54,0)),('leg_R','hips',(.13,.98,0)),('shin_R','leg_R',(.13,.54,0)),('chest','hips',(0,1.14,0)),('disc','chest',(-.028,1.632,.182))]
for an,(sx_,sy,sz_) in SH.items():
    U=.40 if an=='arm1' else .36
    for e,n in((-1,'L'),(1,'R')): k=an[-1]; NT+=[(an+'_'+n,'chest',(sx_*e,sy,sz_)),('fore%s_%s'%(k,n),an+'_'+n,(sx_*e,sy-U,sz_)),('hand%s_%s'%(k,n),'fore%s_%s'%(k,n),HND['hand%s_%s'%(k,n)])]
NT+=[('head','chest',(0,2.02,0)),('jaw','head',JP),('eye_L','head',(-.135,hy+.082,.246)),('eye_R','head',(.135,hy+.082,.246)),('eq','head',(0,hy-.045,.238)),('ear_L','head',(-.366,hy+.01,-.05)),('ear_R','head',(.366,hy+.01,-.05)),('cap','head',(0,hy+.25,-.05))]
tog=lambda C:np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055)
P={n:part(n) for n,_,_ in NT}
for n in P: P[n].o.p=[(V,F,N,None,tog(np.clip(C*(1 if m['name'].startswith('dn') else 1-.22*np.clip(np.sin(V[:,:1]*37+V[:,1:2]*29)*np.sin(V[:,2:]*41+V[:,1:2]*17),0,1)),0,1)),m) for V,F,N,_,C,m in P[n].o.p]
write(OUT,P,NT,'DarkNighttime',1.0)
