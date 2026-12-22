"""Emin pokojíček (jaro 1997) pro 4. hru: jedny dveře, jedna skříň, jedno okno, psací stůl, židle a postel, pod kterou se dá schovat.
Použití: python3 room_generator.py out.glb   | souřadnice: x -2.3..2.3 (dveře vlevo, okno vpravo), z -2.6 (skříň)..2.75 (postel), výška 2.7"""
import os,sys
OUT=sys.argv[1]; SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../NaV3_OriginalStory/tools/hollow_bunny_generator.py')
s=open(SRC).read(); s=s[:s.index('\ndef vn(')] if '\ndef vn(' in s else s[:s.index('\nP={}')]
exec(compile(s,SRC,'exec'))
g=np.random.default_rng(97); pi=np.pi
WD=mt('wood',0,.55); PL=mt('plastic',0,.35); GL=lambda n,c:mt(n,0,.5,c)
X0,X1,Z0,Z1,HT=-2.3,2.3,-2.6,2.75,2.7
# paleta
PK,PK2,PKL,PKD='#e9a0bd','#dd87aa','#f6cfdd','#b85c86'; CR,CR2='#f3e8dc','#e2d2c2'; LV,LV2,LVD='#b9a2dd','#9d84c8','#6d55a0'; WHT,WH2='#f4eef0','#ddd2da'; MINT='#9fd4c4'; YEL='#f0cf78'; WOOD,WOOD2,WOODD='#a8744a','#8d5d38','#5e3a22'; GOLD='#c9a24c'; BLK='#1a161e'
def L(c): return lin(c) if isinstance(c,str) else A3(*c)
def tris(p,V,F,C,m):
    V=np.asarray(V,float); F=np.asarray(F); T=V[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); k=np.linalg.norm(n,axis=1)>1e-12; T,n=T[k],n[k]; n/=np.linalg.norm(n,axis=1)[:,None]; C=np.asarray(C,float); C=np.tile(C,(len(T)*3,1)) if C.ndim==1 else C[F[k]].reshape(-1,3)
    part(p).o.p.append((T.reshape(-1,3),np.arange(len(T)*3).reshape(-1,3),np.repeat(n,3,0),None,np.clip(C,0,1),m))
_S=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)],float)
def _bevf():
    F=[]; ix=lambda sv,a:int((sv[0]>0)*4+(sv[1]>0)*2+(sv[2]>0))*3+a
    for a in range(3): # stěny
        u,v=(a+1)%3,(a+2)%3
        for q in (1,-1):
            r=[]
            for i,j in ((-1,-1),(1,-1),(1,1),(-1,1)): w=np.zeros(3); w[a]=q; w[u]=i; w[v]=j; r.append(ix(w,a))
            F.append(r if q>0 else r[::-1])
    for a in range(3): # hrany podél osy a
        u,v=(a+1)%3,(a+2)%3
        for i in (1,-1):
            for j in (1,-1):
                w=np.zeros(3); w[u]=i; w[v]=j; lo=w.copy(); hi=w.copy(); lo[a]=-1; hi[a]=1; r=[ix(lo,u),ix(hi,u),ix(hi,v),ix(lo,v)]; F.append(r if i*j<0 else r[::-1])
    T=[[f[0],f[1],f[2]] for f in F]+[[f[0],f[2],f[3]] for f in F]
    for w in _S: r=[ix(w,0),ix(w,1),ix(w,2)]; T.append(r if w.prod()>0 else r[::-1])
    return np.array(T)
BF=_bevf()
def bx(p,c,s,col,e=.012,R=None,m=WD,top=None): # zkosený kvádr
    h=A3(*s)/2; e=min(e,h.min()*.95); V=np.zeros((24,3))
    for i,w in enumerate(_S):
        for a in range(3): q=h-e; q[a]=h[a]; V[i*3+a]=w*q
    # kontrola orientace: normála ven
    T=V[BF]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); f=(n*T.mean(1)).sum(1)<0; F=BF.copy(); F[f]=F[f][:,::-1]
    C=np.tile(L(col),(24,1)); 
    if top is not None: C[V[:,1]>h[1]-e*1.5]=L(top)
    V=V if R is None else V@R.T; tris(p,V+A3(*c),F,C,m)
def prism(p,pts,c,R,t,col,m=CL): # vytlačený hvězdicový mnohoúhelník (v rovině xy, tloušťka z)
    pts=np.asarray(pts,float); n=len(pts); f=np.c_[pts,np.full(n,t/2)]; b=np.c_[pts,np.full(n,-t/2)]; V=np.vstack([f,b,[[*pts.mean(0),t/2],[*pts.mean(0),-t/2]]]); F=[]
    for i in range(n): j=(i+1)%n; F+=[[i,j,2*n],[n+j,n+i,2*n+1],[i,n+i,n+j],[i,n+j,j]]
    tris(p,V@R.T+A3(*c),F,L(col),m)
def star(r,k=.45): a=np.arange(10)*pi/5+pi/2; q=np.where(np.arange(10)%2,r*k,r); return np.c_[np.cos(a)*q,np.sin(a)*q]
def heart(r): t=np.linspace(0,2*pi,21)[:-1][::-1]; return np.c_[16*np.sin(t)**3,13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t)]*r/17
def disc(r,n=16): a=np.arange(n)*2*pi/n; return np.c_[np.cos(a)*r,np.sin(a)*r]
def moon(p,c,R,r,t,col,m=CL):
    a=np.linspace(.75,2*pi-.75,13); o=np.c_[np.cos(a),np.sin(a)]*r; i=np.c_[np.cos(a)*r*.80+r*.34,np.sin(a)*r*.80]
    for k in range(12): prism(p,[o[k],o[k+1],i[k+1],i[k]],c,R,t,col,m)
def cyl(p,a,b,r1,r2,col,n=12,m=WD): # válec mezi body
    a,b=A3(*a),A3(*b); d=b-a; Ln=np.linalg.norm(d); d/=Ln; u=np.cross(d,[0,0,1] if abs(d[2])<.9 else [1,0,0]); u/=np.linalg.norm(u); v=np.cross(d,u); t=np.arange(n)*2*pi/n; ri=np.cos(t)[:,None]*u+np.sin(t)[:,None]*v; V=np.vstack([a+ri*r1,b+ri*r2,[a],[b]]); F=[]
    for i in range(n): j=(i+1)%n; F+=[[i,j,n+j],[i,n+j,n+i],[2*n,j,i],[2*n+1,n+i,n+j]]
    tris(p,V,F,L(col),m)
def ball(p,c,r,col,m=CL,n=8,sq=1.):
    V=[];F=[]
    for i in range(n+1):
        th=pi*i/n
        for j in range(2*n): V.append([np.sin(th)*np.cos(pi*j/n)*r,np.cos(th)*r*sq,np.sin(th)*np.sin(pi*j/n)*r])
    for i in range(n):
        for j in range(2*n): a=i*2*n+j; b=i*2*n+(j+1)%(2*n); F+=[[a,b,b+2*n],[a,b+2*n,a+2*n]]
    tris(p,A3(*[0,0,0])+np.array(V)+A3(*c),F,L(col),m)
RX=lambda a:rot((1,0,0),a); RY=lambda a:rot((0,1,0),a); RZ=lambda a:rot((0,0,1),a)
FL=[]  # půdorysy nábytku pro stín na podlaze
def foot(x,z,w,d,k=.55): FL.append((x,z,w/2,d/2,k))
# ---------- PODLAHA: prkna po 20 cm kvůli zapečenému stínu ----------
foot(1.0,1.8,1.12,1.82,.72); foot(1.90,0,.70,1.5,.6); foot(-1.72,-2.38,.95,.42); foot(1.60,-2.32,1.20,.50); foot(1.95,2.45,.46,.42); foot(-1.75,2.35,.9,.55); foot(0,-2.62,1.6,.2,.5); foot(1.12,.42,.42,.42,.3)
def shade_floor(V):
    k=np.ones(len(V))
    for x,z,a,b,q in FL: d=np.hypot(np.maximum(abs(V[:,0]-x)-a,0),np.maximum(abs(V[:,2]-z)-b,0)); k*=1-q*np.exp(-d/.14)
    return k
x=X0
i=0
while x<X1-1e-6:
    w=.153333; z=Z0-g.uniform(0,.9)
    while z<Z1:
        ln=g.uniform(.8,1.4); a,b=max(z,Z0),min(z+ln,Z1); z+=ln
        if b-a<.02: continue
        c=L(['#b98a62','#ad7d56','#c4966c','#b2835e'][int(g.integers(0,4))])*g.uniform(.86,1.08); n=max(1,int((b-a)/.14)); zz=np.linspace(a+.003,b-.003,n+1); V=[];F=[];q=.0025
        for t in zz: V+=[[x+q,0,t],[x+w-q,0,t]]
        for k in range(n): F+=[[2*k,2*k+2,2*k+1],[2*k+1,2*k+2,2*k+3]]
        V=np.array(V); tris('room',V,F,c[None]*shade_floor(V)[:,None],WD)
        for k in range(int(g.integers(1,4))): t=g.uniform(a,b); u=x+g.uniform(.03,.12); l=g.uniform(.05,.22); tris('room',[[u,.0006,t],[u,.0006,min(b,t+l)],[u+.004,.0006,min(b,t+l)],[u+.004,.0006,t]],[[0,1,2],[0,2,3]],c*.72,WD)
    x+=w; i+=1
tris('room',[[X0-.05,-.004,Z0-.9],[X0-.05,-.004,Z1],[X1,-.004,Z1],[X1,-.004,Z0-.9]],[[0,1,2],[0,2,3]],lin('#3a2416'),WD)
# ---------- STĚNY: proužková tapeta se srdíčky, dřevěné obložení ----------
WY=.92 # výška obložení
def wall(o,u,nrm,W,holes,wn): # o = levý dolní roh při pohledu na stěnu zevnitř, u = vodorovný směr
    o,u,nr=A3(*o),A3(*u),A3(*nrm); R=np.stack([u,A3(0,1,0),nr],1); pt=lambda a,y,d=0.:o+u*a+A3(0,y,0)+nr*d
    free=lambda a,b,y0,y1:not any(a<h[1]-1e-6 and b>h[0]+1e-6 and y0<h[3]-1e-6 and y1>h[2]+1e-6 for h in holes)
    cuts=sorted({0,W,*[q for h in holes for q in h[:2]]}); yc=sorted({WY,HT,1.3,1.7,2.1,2.4,2.55,*[q for h in holes for q in h[2:] if q>WY]})
    for ca,cb in zip(cuts[:-1],cuts[1:]):
        n=max(1,round((cb-ca)/.115)); es=np.linspace(ca,cb,n+1)
        for k in range(n):
            a,b=es[k],es[k+1]
            for y0,y1 in zip(yc[:-1],yc[1:]):
                if free(a,b,y0,y1):
                    V=np.array([pt(a,y0),pt(b,y0),pt(b,y1),pt(a,y1)]); ed=np.array([min(t,W-t) for t in(a,b,b,a)]); hh=np.array([HT-y0,HT-y0,HT-y1,HT-y1]); ao=(1-.38*np.exp(-ed/.22))*(1-.42*np.exp(-hh/.26)); tris('room',V,[[0,1,2],[0,2,3]],L([PKL,'#f1bfd0'][k%2])[None]*ao[:,None],CL)
            if k%2==0:
                for q,y in enumerate(np.arange(1.12+.13*((k//2)%2),2.55,.26)):
                    if free(a,b,y-.05,y+.05): (prism('room',heart(.020),pt((a+b)/2,y,.0015),R,.002,PK2) if (q+k//2)%3 else prism('room',star(.021),pt((a+b)/2,y,.0015),R,.002,YEL))
        # obložení
        if free(ca,cb,.05,.5):
            a0=ca
            tris('room',[pt(ca,0),pt(cb,0),pt(cb,WY),pt(ca,WY)],[[0,1,2],[0,2,3]],np.array([L(CR2)*q for q in(.62,.62,1,1)]),WD)
            n=max(1,round((cb-ca)/.46)); ws=(cb-ca)/n
            for k in range(n): bx('room',pt(ca+ws*(k+.5),.50,.010),(ws-.085,.60,.022),CR2,.010,R); bx('room',pt(ca+ws*(k+.5),.50,.022),(ws-.17,.50,.014),CR,.006,R)
            bx('room',pt((ca+cb)/2,WY,.020),(cb-ca,.05,.045),WHT,.012,R); bx('room',pt((ca+cb)/2,WY-.034,.012),(cb-ca,.022,.024),WH2,.006,R); bx('room',pt((ca+cb)/2,.065,.014),(cb-ca,.13,.030),WHT,.010,R)
        elif free(ca,cb,.05,.5) is False and any(h[2]>.5 for h in holes): pass
    bx('room',pt(W/2,HT-.035,.030),(W,.07,.06),WHT,.022,R); bx('room',pt(W/2,HT-.10,.012),(W,.035,.024),PKD,.008,R)
wall((X0,0,Z0),(1,0,0),(0,0,1),4.6,[(1.55,3.05,0,2.25)],'N')          # skříň
wall((X1,0,Z1),(-1,0,0),(0,0,-1),4.6,[],'S')
wall((X0,0,Z1),(0,0,-1),(1,0,0),5.35,[(2.25,3.25,0,2.10)],'W')        # dveře z -.5...5
wall((X1,0,Z0),(0,0,1),(-1,0,0),5.35,[(1.90,3.30,.98,2.22)],'E')      # okno z -.7...7
# strop s hvězdičkami, co svítí ve tmě
n=10; gx=np.linspace(X0,X1,n+1); gz=np.linspace(Z0,Z1,n+1); V=np.array([[a,HT,b] for a in gx for b in gz]); ed=np.minimum(np.minimum(V[:,0]-X0,X1-V[:,0]),np.minimum(V[:,2]-Z0,Z1-V[:,2])); F=[]
for a in range(n):
    for b in range(n): q=a*(n+1)+b; F+=[[q,q+n+1,q+n+2],[q,q+n+2,q+1]]
tris('room',V,F,L('#d8cbe6')[None]*(1-.45*np.exp(-ed/.35))[:,None],CL)
GS=GL('glow_star',[.30,.42,.22])
for k in range(46): r=g.uniform(.022,.055); prism('room',star(r),(g.uniform(-2.1,2.1),HT-.004,g.uniform(-2.4,2.5)),RX(pi/2)@RZ(g.uniform(0,6)),.004,'#c8e8a8',GS)
moon('room',(-.9,HT-.005,1.1),RX(pi/2)@RZ(.6),.17,.006,'#d8f0b0',GS)
# lustr – papírový lampion (nesvítí)
cyl('room',(0,HT,-.75),(0,2.42,-.75),.006,.006,'#c8b8c0',6)
for k in range(9): y=2.42-.032*k; r=.17*np.sin(pi*(k+1)/10.5)+.03; cyl('room',(0,y,-.75),(0,y-.032,-.75),r,.17*np.sin(pi*(k+2)/10.5)+.03,PKL if k%2 else WHT,16,CL)
# ---------- KOBEREC: kulatý, s králičí hlavičkou ----------
for r,c,y in ((.98,PKD,.006),(.93,PKL,.010),(.80,PK,.014),(.74,CR,.018)):
    prism('room',disc(r,40),(0,y,.05),RX(-pi/2),.012,c)
for k in range(80): a=k*2*pi/80; bx('room',(np.cos(a)*1.0,.006,.05+np.sin(a)*1.0),(.055,.006,.012),PKL,.002,RY(-a),CL)
prism('room',disc(.30,24),(0,.026,-.12),RX(-pi/2),.008,PK2)
for e in (-1,1): prism('room',disc(1,18)*[.085,.25],(e*.15,.026,-.52),RX(-pi/2)@RZ(-.12*e),.008,PK2); prism('room',disc(1,16)*[.045,.18],(e*.15,.031,-.52),RX(-pi/2)@RZ(-.12*e),.006,PKL); prism('room',disc(.032,10),(e*.11,.031,-.18),RX(-pi/2),.006,BLK); prism('room',disc(.045,10),(e*.19,.030,-.03),RX(-pi/2),.006,PKL)
prism('room',heart(.045),(0,.031,-.08),RX(-pi/2),.006,PKD)
# ---------- DVEŘE (vlevo) + chodba ----------
for z in (-.545,.545): bx('room',(X0+.012,1.07,z),(.075,2.14,.09),WHT,.014)
bx('room',(X0+.012,2.155,0),(.085,.10,1.22),WHT,.016); bx('room',(X0+.02,2.215,0),(.10,.025,1.28),WH2,.008); bx('room',(X0-.03,.008,0),(.14,.018,1.0),WOOD2,.006)
D='door'; dc=(X0-.02,1.04,0)
bx(D,dc,(.045,2.06,.985),WHT,.008)
for y,h in ((1.52,.80),(.62,.66)):
    for z in (-.23,.23):
        for q in (1,-1): bx(D,(dc[0]+q*.021,y,z),(.014,h,.36),WH2,.005); bx(D,(dc[0]+q*.027,y,z),(.014,h-.09,.27),WHT,.006)
for q in (1,-1): cyl(D,(dc[0]+q*.02,1.03,.42),(dc[0]+q*.06,1.03,.42),.014,.014,GOLD,10,ME); ball(D,(dc[0]+q*.078,1.03,.42),.030,GOLD,ME); bx(D,(dc[0]+q*.025,1.0,.42),(.006,.17,.05),GOLD,.003,None,ME)
for y in (.3,1.05,1.8): cyl(D,(dc[0]+.026,y-.05,-.488),(dc[0]+.026,y+.05,-.488),.010,.010,GOLD,8,ME)
bx(D,(dc[0]+.034,1.52,0),(.012,.17,.50),LV,.006,RX(.05)); [prism(D,star(.028),(dc[0]+.043,1.52+.05*np.sin(k*2.),-.19+.38*k/3),RY(pi/2),.006,YEL) for k in range(4)]; prism(D,heart(.040),(dc[0]+.044,1.52,0),RY(pi/2),.008,PK2)     # cedulka
[prism(D,[(0,0),(.03,.05),(0,.10),(-.03,.05)],(dc[0]+.030,g.uniform(.5,1.9),g.uniform(-.4,.35)),RY(pi/2),.004,c) for c in (PK,MINT,YEL)]
# chodba
bx('room',(-3.05,-.03,0),(1.4,.05,5.2),'#4a2f22',.004); bx('room',(-3.0,.004,0),(.85,.012,5.0),'#6e2433',.004)
bx('room',(-3.72,1.35,0),(.06,2.7,5.2),'#5a5468',.004); bx('room',(-3.68,.45,0),(.03,.90,5.2),'#4a3a34',.004); bx('room',(-3.66,.92,0),(.04,.05,5.2),'#5e4a40',.010); bx('room',(-3.05,2.72,0),(1.4,.05,5.2),'#2c2834',.004)
for z in (-2.6,2.6): bx('room',(-3.05,1.35,z),(1.4,2.7,.05),'#2a2632',.004)
for z,h in ((-.62,.52),(.12,.62),(.80,.46)): bx('room',(-3.665,1.62,z),(.03,h,h*.78),GOLD,.010,None,ME); bx('room',(-3.655,1.62,z),(.022,h-.09,h*.78-.09),['#2a3a4a','#3a2a30','#2a4034'][int(abs(z*3))%3],.004)
# ---------- SKŘÍŇ (výklenek, 2 křídla) ----------
CW,CZ=.75,-3.32
bx('room',(0,1.2,CZ-.02),(1.6,2.5,.04),'#4d3a52',.004)
for e in (-1,1): bx('room',(e*(CW+.03),1.2,-2.97),(.06,2.5,.74),'#5a4560',.004)
bx('room',(0,2.40,-2.97),(1.6,.06,.74),'#3c2e42',.004); bx('room',(0,-.012,-2.97),(1.56,.02,.74),'#4a3040',.004)
for e in (-1,1): bx('room',(e*(CW+.055),1.14,Z0+.035),(.11,2.28,.12),WHT,.016); [bx('room',(e*(CW+.055),.35+.42*k,Z0+.10),(.045,.34,.014),PKL,.005) for k in range(5)]
bx('room',(0,2.315,Z0+.045),(1.74,.13,.15),WHT,.018); bx('room',(0,2.40,Z0+.06),(1.84,.045,.19),WH2,.014); prism('room',heart(.075),(0,2.48,Z0+.08),np.eye(3),.045,PK2); [prism('room',star(.04),(e*.30,2.46,Z0+.08),RZ(.2*e),.03,YEL) for e in (-1,1)]
cyl('room',(-.75,2.02,-2.95),(.75,2.02,-2.95),.014,.014,'#b0a8b4',8,ME)
for k,c in enumerate((PK2,LV,YEL,MINT)): # šaty odsunuté ke stranám
    xx=-.66+.09*k if k<2 else .50+.09*(k-2); cyl('room',(xx,2.03,-2.95),(xx,1.94,-2.95),.004,.004,'#c8c0c8',5,ME); bx('room',(xx,1.90,-2.95),(.018,.022,.34),WOOD,.004); prism('room',[(-.15,.0),(-.13,-.30),(-.27,-.78),(.27,-.78),(.13,-.30),(.15,0)],(xx,1.89,-2.95),RY(pi/2),.045,c); prism('room',[(-.24,-.70),(-.27,-.78),(.27,-.78),(.24,-.70)],(xx,1.888,-2.95),RY(pi/2),.055,WHT)
for x_,w_,h_,c in ((-.56,.30,.20,LV2),(.57,.26,.24,PKD),(-.58,.22,.14,YEL)): bx('room',(x_,h_/2+(.20 if h_==.14 else 0),-3.08),(w_,h_,.30),c,.010); bx('room',(x_,h_-.01+(.20 if h_==.14 else 0),-3.08),(w_+.015,.05,.315),WH2,.010)
for e,nm in ((-1,'closet_L'),(1,'closet_R')):
    xc=e*.374; z=Z0+.045; bx(nm,(xc,1.115,z),(.735,2.20,.036),WHT,.008)
    for y,h in ((1.62,1.02),(.56,.86)): bx(nm,(xc,y,z+.018),(.60,h,.014),WH2,.006); bx(nm,(xc,y,z+.024),(.50,h-.10,.014),PKL,.006)
    for k in range(15): bx(nm,(xc,1.22+.056*k,z+.036),(.46,.040,.016),WHT,.004,RX(.45))      # lamely
    prism(nm,heart(.10),(xc,.56,z+.036),np.eye(3),.014,PK2); ball(nm,(e*.050,1.08,z+.052),.022,GOLD,ME); cyl(nm,(e*.050,1.08,z+.015),(e*.050,1.08,z+.04),.010,.010,GOLD,8,ME)
    [prism(nm,star(.026),(xc+q*.19,.22,z+.034),RZ(q),.010,YEL) for q in(-1,1)]
# ---------- OKNO, závěsy ----------
Y0,Y1,ZW=.98,2.22,.70
for z in (-ZW-.045,ZW+.045): bx('room',(X1-.01,1.60,z),(.09,1.42,.09),WHT,.014)
bx('room',(X1-.01,Y1+.045,0),(.09,.09,1.58),WHT,.014); bx('room',(X1-.05,Y0-.03,0),(.20,.05,1.66),WHT,.016); [bx('room',(X1+.10,1.6,z),(.16,1.36,.03),WH2,.004) for z in (-ZW-.015,ZW+.015)]; bx('room',(X1+.10,Y0-.015,0),(.20,.03,1.44),WH2,.004); bx('room',(X1+.10,Y1+.015,0),(.20,.03,1.44),WH2,.004)
for e,nm in ((-1,'window_L'),(1,'window_R')):
    zc=e*ZW/2; x_=X1+.045
    for z,y,sz,sy in ((e*.025,1.60,.05,1.24),(e*(ZW-.025),1.60,.05,1.24),(zc,Y0+.03,.70,.06),(zc,Y1-.03,.70,.06),(zc,1.60,.70,.028),(zc,1.60,.028,1.24)): bx(nm,(x_,y,z),(.045,sy,sz),WHT,.008)
    if e>0: bx(nm,(x_-.035,1.55,.03),(.03,.12,.022),GOLD,.006,None,ME)
cyl('room',(X1-.13,2.40,-1.15),(X1-.13,2.40,1.15),.016,.016,WHT,10); [ball('room',(X1-.13,2.40,1.17*e),.036,PK2) for e in(-1,1)]
def drape(p,z0,z1,y0,y1,x_,col,am=.035,n=22,gather=.5,m=CL): # řasená látka, stažená úvazem
    V=[];C=[];F=[]; ys=np.linspace(y1,y0,15); zc=z0 if abs(z0)>abs(z1) else z1
    for y in ys:
        t=(y1-y)/(y1-y0); k=1-gather*np.exp(-((t-.55)/.22)**2)
        for i in range(n+1): u=i/n; z=zc+(z0+(z1-z0)*u-zc)*k; f=np.sin(u*n*1.05); V.append([x_+f*am*(.6+.6*t),y,z]); C.append(L(col)*(.80+.24*f))
    for a in range(14):
        for i in range(n): q=a*(n+1)+i; F+=[[q,q+n+1,q+n+2],[q,q+n+2,q+1],[q,q+n+2,q+n+1],[q,q+1,q+n+2]]
    tris(p,V,F,np.array(C),m)
for e,nm in ((-1,'curtain_L'),(1,'curtain_R')):
    drape(nm,e*1.12,e*.50,.80,2.38,X1-.13,PK2); bx(nm,(X1-.13,1.51,e*1.0),(.12,.055,.27),YEL,.012,None,CL); [cyl(nm,(X1-.13-.018,2.40,e*(.56+.13*k)),(X1-.13+.018,2.40,e*(.56+.13*k)),.030,.030,GOLD,10,ME) for k in range(5)]
drape('room',-1.16,1.16,2.24,2.52,X1-.165,PK,.030,52,0)
for k in range(24): prism('room',[(-.05,0),(0,-.055),(.05,0)],(X1-.165,2.245,-1.12+.0974*k),RY(-pi/2),.02,WHT)
# ---------- PSACÍ STŮL ----------
dx,dw=1.93,1.44; bx('room',(dx,.745,0),(.64,.045,dw),WHT,.014,top=CR); bx('room',(dx+.02,.665,0),(.52,.12,dw-.10),WH2,.008)
for z in (-.66,.66): [bx('room',(dx+q,.33,z),(.055,.66,.055),WHT,.012) for q in(-.26,.26)]
bx('room',(dx,.36,-.45),(.56,.62,.40),WHT,.010)
for k in range(3): y=.565-.195*k; bx('room',(dx-.285,y,-.45),(.022,.170,.35),PKL,.010); bx('room',(dx-.297,y,-.45),(.012,.12,.29),PK,.006); prism('room',heart(.022),(dx-.312,y,-.45),RY(-pi/2),.018,GOLD,ME)
bx('room',(dx-.255,.665,.22),(.022,.10,.72),PKL,.008); prism('room',heart(.018),(dx-.272,.665,.22),RY(-pi/2),.018,GOLD,ME)
DT=.768
# kreslení, pastelky
bx('room',(1.76,DT+.004,.27),(.23,.006,.31),'#fbf7f0',.002,RY(.18)); bx('room',(1.90,DT+.007,.36),(.22,.006,.30),'#f4ecdc',.002,RY(-.35))
for k,(a,b) in enumerate((((1.70,.20),(1.80,.24)),((1.80,.24),(1.79,.34)),((1.79,.34),(1.69,.31)),((1.69,.31),(1.70,.20)),((1.84,.22),(1.84,.34)))): cyl('room',(a[0],DT+.009,a[1]),(b[0],DT+.009,b[1]),.003,.003,[PKD,LVD,'#5a8ac0','#5a8ac0',GOLD][k],5)
for k in range(8): c=['#d84a5a','#e89a3a',YEL,'#58a868','#4a86c8',LVD,PK2,'#7a4a2a'][k]; a=g.uniform(-1.2,1.2); p0=A3(1.66+.022*k+g.uniform(-.02,.02),DT+.008,.50+.012*(k%3)); d=A3(np.cos(a),0,np.sin(a))*.045; cyl('room',p0-d,p0+d,.0055,.0055,c,6,PL); cyl('room',p0+d,p0+d*1.3,.0055,.001,CR,6,PL)
cyl('room',(2.12,DT,.36),(2.12,DT+.11,.36),.042,.046,LV,14,PL); [cyl('room',(2.12+.02*np.cos(k),DT+.03,.36+.02*np.sin(k)),(2.12+.045*np.cos(k),DT+.19+.01*(k%3),.36+.045*np.sin(k)),.005,.005,['#d84a5a',YEL,'#58a868','#4a86c8',PK2,WHT][k],6,PL) for k in range(6)]
# lampička
cyl('room',(2.08,DT,.60),(2.08,DT+.022,.60),.075,.065,PKD,16,PL); cyl('room',(2.08,DT+.02,.60),(2.14,DT+.22,.61),.010,.010,GOLD,8,ME); cyl('room',(2.14,DT+.22,.61),(2.02,DT+.37,.57),.010,.010,GOLD,8,ME); ball('room',(2.14,DT+.22,.61),.016,GOLD,ME); cyl('room',(2.03,DT+.41,.575),(1.95,DT+.31,.55),.028,.080,PK2,16,PL); ball('room',(1.965,DT+.325,.553),.030,'#fff0c8',GL('bulb',[.35,.24,.10]))
# kazeťák s ukolébavkou
T='room'; tx,tz=1.86,-.36; F_=tx-.075
bx(T,(tx,DT+.115,tz),(.15,.21,.46),PK2,.020,None,PL); bx(T,(tx,DT+.022,tz),(.155,.025,.47),PKD,.008,None,PL); bx(T,(tx-.005,DT+.232,tz),(.09,.022,.40),PKD,.008,None,PL)
for z in (-.20,.20): bx(T,(tx,DT+.275,tz+z),(.030,.09,.026),PKD,.008,None,PL)
bx(T,(tx,DT+.325,tz),(.032,.026,.43),PKD,.010,None,PL)
for e in (-1,1):
    cyl(T,(F_+.012,DT+.105,tz+e*.158),(F_-.008,DT+.105,tz+e*.158),.064,.062,WHT,20,PL); cyl(T,(F_,DT+.105,tz+e*.158),(F_-.010,DT+.105,tz+e*.158),.054,.054,'#3a3040',20,PL); cyl(T,(F_-.004,DT+.105,tz+e*.158),(F_-.016,DT+.105,tz+e*.158),.022,.016,LVD,14,PL)
    [cyl(T,(F_-.010,DT+.105+.040*np.cos(q),tz+e*.158+.040*np.sin(q)),(F_-.013,DT+.105+.040*np.cos(q),tz+e*.158+.040*np.sin(q)),.0045,.0045,'#8a7a98',5,PL) for q in np.arange(12)*pi/6]
bx(T,(F_-.002,DT+.112,tz),(.012,.104,.168),WHT,.004,None,PL); bx(T,(F_-.007,DT+.112,tz),(.008,.086,.150),'#241c2c',.003,None,PL); bx(T,(F_-.011,DT+.112,tz),(.006,.066,.118),LV,.003,None,PL); bx(T,(F_-.014,DT+.132,tz),(.003,.018,.104),CR,.001,None,PL)
for e,nm in ((-1,'reel_L'),(1,'reel_R')):
    c=(F_-.017,DT+.104,tz+e*.028); cyl(nm,(c[0]+.003,c[1],c[2]),(c[0]-.002,c[1],c[2]),.0165,.0165,BLK,16,PL); [bx(nm,(c[0]-.003,c[1]+.009*np.cos(q),c[2]+.009*np.sin(q)),(.004,.009,.004),WHT,.001,RX(q),PL) for q in np.arange(6)*pi/3]
[bx(T,(tx-.035,DT+.250,tz-.12+.048*k),(.034,.020,.038),[WHT,WHT,YEL,'#d84a5a',WHT,WHT][k],.005,None,PL) for k in range(6)]; bx(T,(F_-.004,DT+.198,tz),(.006,.012,.16),'#2a2230',.002,None,PL); ball('led',(F_-.008,DT+.198,tz+.07),.006,'#ff5060',GL('led',[1.,.15,.2]),5)
cyl(T,(tx+.04,DT+.22,tz+.21),(tx+.09,DT+.62,tz+.30),.0035,.002,'#c8c8d0',6,ME); prism(T,star(.020),(F_-.002,DT+.045,tz-.205),RY(-pi/2),.006,YEL)
for k in range(4): bx('room',(1.95-.012*k,DT+.010+.018*k,-.64),(.105,.016,.066),[LV,YEL,MINT,PK][k],.003,RY(.1*k*(-1)**k),PL)
# hrneček, budík stojí na nočním stolku
cyl('room',(1.74,DT,.02),(1.74,DT+.085,.02),.034,.038,MINT,14,PL); prism('room',heart(.018),(1.704,DT+.045,.02),RY(-pi/2),.008,PKD)
# ---------- ŽIDLE (odsunutá, natočená) ----------
RC=RY(-pi/2+.38); cc=A3(1.13,0,.44); q=lambda x,y,z:cc+RC@A3(x,y,z)
for a in (-.16,.16):
    for b in (-.16,.16): cyl('chair',q(a*1.12,0,b*1.12),q(a,.43,b),.015,.021,WHT,8)
    cyl('chair',q(a*1.08,.16,-.17),q(a*1.08,.16,.17),.010,.010,WH2,6); cyl('chair',q(a,.45,-.165),q(a*1.05,.90,-.215),.019,.016,WHT,8)
cyl('chair',q(-.17,.22,.17),q(.17,.22,.17),.010,.010,WH2,6); bx('chair',q(0,.445,0),(.40,.035,.39),WHT,.012,RC); bx('chair',q(0,.485,.01),(.36,.055,.35),PK2,.024,RC,CL); [ball('chair',q(a,.508,b),.013,PKD) for a in(-.09,.09) for b in(-.08,.10)]
for y in (.62,.72): bx('chair',q(0,y,-.185-.03*(y-.6)/.1),(.33,.030,.018),WHT,.007,RC)
bx('chair',q(0,.86,-.212),(.38,.13,.028),WHT,.014,RC); prism('chair',heart(.045),q(0,.865,-.192),RC,.014,PK2)
# ---------- POSTEL (pod ní volno 0,36 m) ----------
bxx,bz0,bz1=1.0,.90,2.70; bw=1.10
for a in (-1,1): bx('bed',(bxx+a*(bw/2-.02),.41,1.80),(.045,.13,1.76),WHT,.012); [bx('bed',(bxx+a*(bw/2-.03),.18,z),(.075,.36,.075),WHT,.014) for z in (bz0+.04,bz1-.04)]
for k in range(11): bx('bed',(bxx,.375,bz0+.12+.155*k),(bw-.08,.020,.085),WOOD,.004)      # rošt – je vidět zespodu
bx('bed',(bxx,.46,1.80),(bw-.07,.15,1.74),WHT,.030,None,CL)
# pelest u nohou a čelo se srdcem
bx('bed',(bxx,.50,bz0),(bw,.36,.050),WHT,.014); bx('bed',(bxx,.70,bz0),(bw+.05,.05,.075),PKL,.016); [bx('bed',(bxx-.36+.36*k,.51,bz0-.027),(.28,.22,.014),PKL,.006) for k in range(3)]; prism('bed',heart(.055),(bxx,.51,bz0-.040),RY(pi),.016,PK2)
bx('bed',(bxx,.68,bz1),(bw,.72,.055),WHT,.014); bx('bed',(bxx,1.06,bz1),(bw+.05,.06,.085),PKL,.018); a=np.linspace(0,pi,15); prism('bed',np.r_[np.c_[np.cos(a)*.45,np.sin(a)*.24],[[-.45,0]]][:15],(bxx,1.06,bz1),np.eye(3),.05,WHT); prism('bed',heart(.090),(bxx,1.17,bz1-.035),RY(pi),.03,PK2)
for a in (-1,1): [cyl('bed',(bxx+a*(bw/2-.01),.36,z),(bxx+a*(bw/2-.01),h,z),.032,.028,WHT,12) for z,h in ((bz0,.74),(bz1,1.12))]; ball('bed',(bxx+a*(bw/2-.01),.775,bz0),.045,PK2); ball('bed',(bxx+a*(bw/2-.01),1.155,bz1),.045,PK2)
# deka: patchwork, ohrnutá k nohám; visí přes boky
cols=[PK,LV,CR,PK2,MINT,PKL,LV2,YEL]
for i in range(6):
    for j in range(7):
        xx=bxx-.475+.19*i; zz=.99+.165*j; r=RX(g.uniform(-.05,.05))@RZ(g.uniform(-.05,.05)); c=cols[(i*3+j*5)%8]; bx('bed',(xx,.560+.014*np.sin(i*1.3+j)+.01*g.random(),zz),(.192,.075,.168),c,.026,r,CL)
        if (i+j)%4==0: prism('bed',heart(.035),(xx,.603+.014*np.sin(i*1.3+j),zz),RX(-pi/2)@RZ(pi),.012,WHT)
for a in (-1,1): [bx('bed',(bxx+a*(bw/2+.022),.50-.02*(j%2),.99+.165*j),(.035,.20+.03*(j%3),.168),cols[(j*5+(0 if a<0 else 15))%8],.014,RZ(a*.06),CL) for j in range(7)]
bx('bed',(bxx+.04,.62,2.10),(1.02,.09,.20),PKL,.036,RY(.10)@RX(.12),CL); bx('bed',(bxx+.02,.655,2.05),(.98,.05,.12),WHT,.022,RY(.13),CL)
for dx_,c,rr_ in ((-.23,WHT,.10),(.24,PKL,-.14)): bx('bed',(bxx+dx_,.62,2.44),(.46,.13,.32),c,.055,RY(rr_)@RX(.30),CL); [prism('bed',star(.022),(bxx+dx_+q_*.12,.655,2.24),RX(-pi/2-.25),.01,PK2) for q_ in(-1,0,1)]
prism('bed',heart(.15),(bxx-.02,.70,2.34),RX(-.45)@RY(pi),.11,PKD)
# nebesa nad postelí + světýlka
cyl('room',(bxx,2.45,2.42),(bxx,2.42,2.42),.23,.25,GOLD,24,ME); cyl('room',(bxx,HT,2.42),(bxx,2.44,2.42),.006,.006,GOLD,6,ME)
for a in (-1,1):
    n=16; V=[];C=[];F=[]
    for i,t in enumerate(np.linspace(0,1,15)):
        for j in range(n+1):
            u=j/n; f=np.sin(u*n*1.2); wx=a*(.06+u*.17*(1-t)+(.42*t**.7)+u*.14*t); V.append([bxx+wx,2.44-1.95*t,2.42+.24*(1-t)*(1-u)*.6+.22*t-u*.34*t+f*.022]); C.append(L(PKL)*(.80+.22*f)*(1-.12*t))
    for i in range(14):
        for j in range(n): k=i*(n+1)+j; F+=[[k,k+n+1,k+n+2],[k,k+n+2,k+1],[k,k+n+2,k+n+1],[k,k+1,k+n+2]]
    tris('room',V,F,np.array(C),CL)
[prism('room',star(.045),(bxx-.24+.08*k,2.36-.05*(k%2),2.20),RY(pi),.012,YEL) for k in range(7)]
FM=[GL('fairy%d'%k,c) for k,c in enumerate(([1.,.62,.30],[1.,.42,.62],[.62,.50,1.]))]
def fairy(a,b,sag,n):
    a,b=A3(*a),A3(*b); pv=None
    for k in range(n+1):
        t=k/n; p=a+(b-a)*t-A3(0,sag*4*t*(1-t),0)
        if pv is not None: cyl('room',pv,p,.0035,.0035,'#4a5a48',5)
        if 0<k<n: cyl('room',p,p-A3(0,.022,0),.006,.006,'#4a5a48',5); ball('fairy_%d'%(k%3),p-A3(0,.038,0),.017,['#ffd8a0','#ffb0c8','#c8b8ff'][k%3],FM[k%3],5,1.25)
        pv=p
for q in range(3): fairy((-2.24+1.09*q,2.42,Z1-.045),(-1.15+1.09*q,2.42,Z1-.045),.17,9)
for q in range(2): fairy((X0+.045,2.44,2.6-.95*q),(X0+.045,2.44,1.65-.95*q),.15,8)
fairy((-2.2,2.44,Z0+.05),(-.98,2.44,Z0+.05),.15,9); fairy((.98,2.44,Z0+.05),(2.2,2.44,Z0+.05),.15,9)
# pod postelí: krabice, míček, ponožka, prach
bx('room',(1.36,.10,2.35),(.28,.18,.36),LV2,.010); bx('room',(1.36,.19,2.35),(.30,.04,.38),LVD,.008); ball('room',(1.40,.075,1.25),.075,'#d84a5a',PL); bx('room',(.72,.018,2.42),(.08,.03,.17),WHT,.012,RY(.7),CL); [ball('room',(g.uniform(.6,1.4),.012,g.uniform(1.1,2.5)),g.uniform(.010,.022),'#8a8088',CL,4,.6) for _ in range(10)]
# ---------- NOČNÍ STOLEK s budíkem a lampičkou-měsícem ----------
nx,nz=1.93,2.46; bx('room',(nx,.30,nz),(.40,.48,.38),WHT,.012); bx('room',(nx,.555,nz),(.45,.035,.43),PKL,.012); [bx('room',(nx,y,nz-.195),(.34,.18,.018),PKL,.008) or prism('room',heart(.020),(nx,y,nz-.212),RY(pi),.018,GOLD,ME) for y in(.42,.21)]; [cyl('room',(nx+a,0,nz+b),(nx+a,.07,nz+b),.016,.024,WHT,8) for a in(-.16,.16) for b in(-.15,.15)]
bx('room',(nx-.10,.625,nz-.10),(.17,.095,.085),PKD,.018,RY(.15),PL); bx('room',(nx-.106,.627,nz-.143),(.135,.062,.010),BLK,.003,RY(.15),PL)
NL=GL('nightlight',[1.,.72,.38]); cyl('room',(nx+.09,.572,nz+.03),(nx+.09,.60,nz+.03),.065,.055,WHT,14,PL); moon('nightlight',(nx+.09,.70,nz+.03),RY(pi-.45),.095,.045,'#ffe6b0',NL)
# ---------- KNIHOVNA (vlevo od skříně) ----------
sx,sz=-1.72,-2.40; bx('room',(sx,.72,sz-.16),(.92,1.44,.03),WH2,.004); [bx('room',(sx+a*.455,.74,sz),(.035,1.48,.36),WHT,.010) for a in(-1,1)]; [bx('room',(sx,y,sz),(.90,.030,.35),WHT,.008) for y in(.08,.50,.88,1.20,1.48)]; bx('room',(sx,.04,sz+.15),(.90,.08,.03),WHT,.006)
for y,h0 in ((.515,.27),(.895,.22),(1.215,.19)):
    x_=sx-.42
    while x_<sx+(.16 if y<.8 else .38):
        w=g.uniform(.022,.052); h=h0*g.uniform(.72,1.05); c=[PK,LV2,MINT,YEL,'#c85a6a','#5a86b8',CR,LVD,'#e08a5a'][int(g.integers(0,9))]; r=RZ(-.14) if g.random()<.10 else np.eye(3); bx('room',(x_+w/2,y+h/2,sz+.02),(w-.002,h,.21),c,.005,r); bx('room',(x_+w/2,y+h*.78,sz+.127),(w*.98,.012,.003),GOLD,.001,r); x_+=w
ball('room',(sx+.29,.60,sz+.03),.085,'#5a9ac8',PL,10); cyl('room',(sx+.29,.515,sz+.03),(sx+.29,.53,sz+.03),.06,.05,GOLD,12,ME)
for k,(c,w) in enumerate(((LV,.40),(PK,.38))): bx('room',(sx-.215+.43*k,.265,sz+.01),(w,.31,.31),c,.022,None,CL); prism('room',star(.055) if k else heart(.055),(sx-.215+.43*k,.27,sz+.172),np.eye(3),.012,WHT); bx('room',(sx-.215+.43*k,.385,sz+.168),(.12,.022,.012),WHT,.005)
def bunny(c,s,col,R=np.eye(3),ear=PKL,n='room',bear=False): # plyšáček
    f=lambda x,y,z:A3(*c)+R@(A3(x,y,z)*s); b_=lambda o,sz,cl,e=.03,RR=np.eye(3):bx(n,f(*o),A3(*sz)*s,cl,e*s,R@RR,CL)
    b_((0,.17,0),(.26,.30,.22),col,.07); b_((0,.16,.105),(.16,.19,.03),ear,.014); b_((0,.44,.01),(.31,.27,.27),col,.08); b_((0,.40,.15),(.15,.10,.05),ear,.024); b_((0,.43,.178),(.04,.028,.02),PKD,.008)
    for a in(-1,1):
        b_((a*.085,.485,.148),(.035,.045,.014),BLK,.008); b_((a*.17,.21,.05),(.09,.21,.10),col,.036,RZ(a*.35)@RX(-.5)); b_((a*.09,.045,.14),(.10,.10,.21),col,.038); b_((a*.09,.045,.25),(.07,.07,.014),ear,.010)
        if bear: b_((a*.13,.60,0),(.11,.11,.06),col,.028); b_((a*.13,.60,.032),(.06,.06,.012),ear,.006)
        else: b_((a*.085,.72,0),(.095,.33,.06),col,.030,RZ(-a*.13)); b_((a*.085,.72,.032),(.05,.25,.012),ear,.008,RZ(-a*.13))
    b_((0,.315,.12),(.17,.045,.04),PK2,.016)
bunny((sx-.22,1.495,sz),.50,'#e8c64a',RY(.25),CR); bunny((sx+.20,1.495,sz),.52,'#8a5a34',RY(-.2),CR2,bear=True)
# ---------- KOMODA s domečkem pro panenky (vpravo od skříně) ----------
kx,kz=1.60,-2.34; bx('room',(kx,.36,kz),(1.16,.60,.46),WHT,.012); bx('room',(kx,.675,kz),(1.22,.040,.50),PKL,.014); bx('room',(kx,.045,kz),(1.10,.09,.42),WH2,.008)
for r in range(2):
    for k in range(2): p_=(kx-.28+.56*k,.505-.265*r,kz+.235); bx('room',p_,(.52,.235,.022),PKL,.010); bx('room',(p_[0],p_[1],p_[2]+.012),(.45,.170,.012),WHT,.006); [ball('room',(p_[0]+a,p_[1],p_[2]+.030),.017,GOLD,ME,6) for a in(-.12,.12)]
hx,hy,hz=1.62,.695,-2.38; bx('room',(hx,hy+.27,hz-.13),(.66,.54,.02),PK,.004); [bx('room',(hx+a*.33,hy+.27,hz),(.025,.54,.28),PK2,.006) for a in(-1,1)]; [bx('room',(hx,hy+y,hz),(.66,.022,.28),WHT,.005) for y in(.012,.27,.54)]; bx('room',(hx+.02,hy+.40,hz),(.016,.25,.26),WHT,.004); bx('room',(hx-.06,hy+.14,hz),(.016,.25,.26),WHT,.004)
for a in(-1,1): bx('room',(hx+a*.185,hy+.665,hz),(.45,.030,.33),LV2,.008,RZ(-a*.60)); [bx('room',(hx+a*(.05+.085*k),hy+.775-.058*k,hz+.158),(.085,.045,.016),LV,.006,RZ(-a*.60)) for k in range(4)]
prism('room',[(-.33,0),(.33,0),(0,.225)],(hx,hy+.55,hz-.12),np.eye(3),.02,PKL); prism('room',heart(.045),(hx,hy+.63,hz-.105),np.eye(3),.01,PK2); bx('room',(hx+.22,hy+.79,hz-.05),(.06,.14,.06),'#c86a5a',.006)
for p_,s_,c in (((-.22,.07,0),(.16,.07,.13),LV),((-.22,.12,-.04),(.16,.05,.04),LVD),((.10,.05,-.02),(.12,.07,.10),WOOD),((.24,.08,-.05),(.06,.14,.06),MINT),((-.17,.33,-.02),(.20,.06,.12),PKL),((.18,.33,0),(.10,.07,.08),YEL),((.25,.35,-.06),(.06,.12,.05),WOOD2)): bx('room',(hx+p_[0],hy+p_[1],hz+p_[2]),s_,c,.008)
DL=GL('dollhouse',[1.,.62,.28]); [ball('fairy_0',(hx+a,hy+b,hz),.012,'#ffe0a0',DL,5) for a,b in((-.18,.235),(.15,.505))]
bunny((1.16,.695,-2.30),.42,LV,RY(.5)); 
for k in range(4): bx('room',(2.08,.72+.085*(k%2 if k>1 else 0)+.0,-2.42+.0*k) if k!=2 else (2.09,.80,-2.41),(.075,.075,.075),[PK2,MINT,YEL,LV2][k],.010,RY(.3*k),PL)
# ---------- HRACÍ KOUTEK (vzadu vlevo): truhla, plyšáci, stan, kostky ----------
tx_,tz_=-1.78,2.42; bx('room',(tx_,.22,tz_),(.82,.40,.48),LV,.016); bx('room',(tx_,.445,tz_),(.86,.065,.52),LV2,.020); [bx('room',(tx_+a*.30,.24,tz_-.25),(.07,.44,.022),GOLD,.006,None,ME) for a in(-1,1)]; bx('room',(tx_,.38,tz_-.255),(.09,.10,.03),GOLD,.008,None,ME); [prism('room',star(.045),(tx_-.14+.14*k,.19,tz_-.245),RY(pi),.014,[YEL,WHT,YEL][k]) for k in range(3)]
bunny((-2.0,.475,2.42),.62,PKL,RY(pi-.35),WHT); bunny((-1.62,.475,2.45),.50,'#7a5aa8',RY(pi+.2),LV,bear=True); bunny((-2.05,0,1.72),.80,'#e8dcc8',RY(pi/2+.45),PKL)
for k,(a,b,c) in enumerate(((-1.35,2.02,PK2),(-1.24,2.04,MINT),(-1.30,2.03,YEL),(-1.5,1.62,LV2),(-1.02,2.36,PK))): y=.05+(.10 if k==2 else 0); bx('room',(a,y,b),(.10,.10,.10),c,.012,RY(k*.7),PL); prism('room',star(.030) if k%2 else heart(.030),A3(a,y,b)+RY(k*.7)@A3(0,0,-.051),RY(k*.7)@RY(pi),.004,WHT)
cyl('room',(-1.62,.02,1.30),(-1.62,.05,1.30),.055,.05,GOLD,12,ME)  # káča
cyl('room',(-1.62,.05,1.30),(-1.62,.11,1.30),.075,.018,PK2,14,PL); cyl('room',(-1.62,.11,1.30),(-1.62,.17,1.30),.007,.007,WHT,6,PL)
# metr na růst u dveří, vypínač, věšák, rámečky pro plakáty (texturu dává hra)
bx('room',(X0+.012,1.35,-.92),(.012,1.0,.17),CR,.004); [bx('room',(X0+.020,.88+.1*k,-.965+(.0 if k%2 else .0)),(.004,.008,.07 if k%2 else .11),PKD,.001) for k in range(10)]; prism('room',heart(.04),(X0+.020,1.88,-.92),RY(pi/2),.012,PK2)
bx('room',(X0+.010,1.18,.72),(.016,.12,.08),WHT,.005,None,PL); bx('room',(X0+.022,1.18,.72),(.014,.045,.03),WH2,.004,RZ(.2),PL)
bx('room',(X0+.018,1.62,1.02),(.03,.07,.42),WHT,.008)
for k in range(3): cyl('room',(X0+.02,1.61,.88+.14*k),(X0+.075,1.63,.88+.14*k),.009,.012,GOLD,8,ME)
prism('room',[(-.15,.0),(-.20,-.42),(-.12,-.62),(.12,-.62),(.20,-.42),(.15,0),(0,.05)],(X0+.075,1.60,1.02),RY(pi/2),.055,'#e8c64a',CL); [bx('room',(X0+.108,1.50-.12*k,1.02),(.010,.020,.020),WHT,.004,None,PL) for k in range(4)]   # žlutá pláštěnka
# ---------- zápis ----------
nm_=['room','door','closet_L','closet_R','window_L','window_R','curtain_L','curtain_R','bed','chair','reel_L','reel_R','led','fairy_0','fairy_1','fairy_2','nightlight']
PV=dict(door=(X0-.02,0,-.4925),closet_L=(-.742,0,Z0+.03),closet_R=(.742,0,Z0+.03),window_L=(X1+.045,0,-ZW),window_R=(X1+.045,0,ZW),curtain_L=(X1-.13,2.40,-.85),curtain_R=(X1-.13,2.40,.85),reel_L=(F_-.017,DT+.104,tz-.028),reel_R=(F_-.017,DT+.104,tz+.028),nightlight=(nx+.09,.70,nz+.03))
NT=[(n,None,PV.get(n,(0,0,0))) for n in nm_]
tog=lambda C:np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055)
for n in nm_: part(n).o.p=[(V,F,N,None,tog(np.clip(C,0,1)),m) for V,F,N,_,C,m in part(n).o.p]
write(OUT,P,NT,'EmaRoom',1.0)
