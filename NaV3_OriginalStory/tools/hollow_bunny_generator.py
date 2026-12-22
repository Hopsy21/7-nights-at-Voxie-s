import sys,re
import numpy as np, json, struct
def write(f,P,TREE,name,S=1/3.):
    bv=[];ac=[];buf=[];ln=0;mats=[];mk={};ms=[];nd=[];nt=0
    def put(a,t,tgt,mm=False):
        nonlocal ln
        pad=-ln%4; buf.append(b'\0'*pad); ln+=pad; b=a.tobytes(); bv.append(dict(buffer=0,byteOffset=ln,byteLength=len(b),target=tgt)); buf.append(b); ln+=len(b); d=dict(bufferView=len(bv)-1,componentType={'f':5126,'I':5125,'B':5121}[a.dtype.char],count=len(a),type=t)
        if a.dtype.char=='B': d['normalized']=True
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        ac.append(d); return len(ac)-1
    piv={n:A3(*v) for n,_,v in TREE}; names=[t[0] for t in TREE]
    for n,par,v in TREE:
        G={}; 
        for p in P[n].o.p: G.setdefault((json.dumps(p[5],sort_keys=True),p[4] is not None),[]).append(p)
        pr=[]
        for (k,hc),ps in G.items():
            o=0;Fs=[]
            for p in ps: Fs.append(p[1]+o); o+=len(p[0])
            V=((np.vstack([p[0] for p in ps])-piv[n])*S).astype('f'); at={'POSITION':put(V,'VEC3',34962,True),'NORMAL':put(np.vstack([p[2] for p in ps]).astype('f'),'VEC3',34962)}
            if hc: c=np.vstack([p[4] for p in ps]); at['COLOR_0']=put((np.clip(np.hstack([c,np.ones((len(c),1))]),0,1)*255).astype(np.uint8),'VEC4',34962)
            if k not in mk: mk[k]=len(mats); mats.append(json.loads(k))
            F=np.vstack(Fs).astype(np.uint32); nt+=len(F); pr.append(dict(attributes=at,indices=put(F.reshape(-1),'SCALAR',34963),material=mk[k]))
        ms.append(dict(name=n,primitives=pr)); d=dict(name=n,mesh=len(ms)-1,translation=((piv[n]-(piv[par] if par else 0))*S).tolist()); ch=[names.index(t[0]) for t in TREE if t[1]==n]
        if ch: d['children']=ch
        nd.append(d)
    nd.append(dict(name=name,children=[i for i,t in enumerate(TREE) if not t[1]])); buf.append(b'\0'*(-ln%4)); B=b''.join(buf)
    J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[len(nd)-1])],nodes=nd,meshes=ms,materials=mats,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(B))])).encode(); J+=b' '*(-len(J)%4)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x4E4942)+B); print(f,nt,'tris',(28+len(J)+len(B))//1000,'kB')

A3=lambda *a:np.array(a,float)
OUTF=sys.argv[1] if len(sys.argv)>1 else 'hollow_bunny.glb'
def lin(h): c=np.array([int(h[i:i+2],16) for i in (1,3,5)])/255.; return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def mt(n,met=0.,ro=.9,em=None):
    d=dict(name=n,pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=met,roughnessFactor=ro))
    if em: d['emissiveFactor']=em
    return d
CL=mt('cloth'); ME=mt('metal',.65,.38); WT=mt('wet',0,.62)
def rot(ax,a):
    x,y,z=np.array(ax,float)/np.linalg.norm(ax); c,s=np.cos(a),np.sin(a); K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]); return np.eye(3)+s*K+(1-c)*K@K
class PO: 
    def __init__(s): s.p=[]
class PP: 
    def __init__(s): s.o=PO()
P={}
part=lambda n:P.setdefault(n,PP())
rng=np.random.default_rng(7)
FC=[(0,1),(0,-1),(1,1),(1,-1),(2,1),(2,-1)]
def quads(p,Q,N,C,m):
    n=len(Q); V=Q.reshape(-1,3); F=(np.array([[0,1,2],[0,2,3]])[None]+4*np.arange(n)[:,None,None]).reshape(-1,3); part(p).o.p.append((V,F,np.repeat(N,4,0),None,np.repeat(np.clip(C,0,1),4,0),m))
def corner(a,sg): # rohy stěny v jednotkové krychli, proti směru hodin zvenku
    u,v=(a+1)%3,(a+2)%3; r=[]
    for s,t in ((-1,-1),(1,-1),(1,1),(-1,1)):
        c=np.zeros(3); c[a]=sg; c[u]=s; c[v]=t; r.append(c)
    return np.array(r if sg>0 else r[::-1])
def B(p,c,s,col,R=None,m=CL,tp=1.,ax=1,shade=.0): # kvádr; tp = zúžení na +ax konci
    R=np.eye(3) if R is None else R; c=np.array(c,float); h=np.array(s,float)/2; col=lin(col) if isinstance(col,str) else np.array(col,float); Q=[];N=[]
    for a,g in FC:
        q=corner(a,g); k=np.where(q[:,ax]>0,tp,1.)[:,None]; w=q*h; o=[i for i in range(3) if i!=ax]; w[:,o]*=k; n=np.cross(w[1]-w[0],w[2]-w[0]) if tp>.02 or not(a==ax and g>0) else np.eye(3)[ax]
        if np.linalg.norm(n)<1e-9: n=np.cross(w[2]-w[0],w[3]-w[0])
        Q.append(w@R.T+c); N.append(R@(n/max(np.linalg.norm(n),1e-9)))
    quads(p,np.array(Q),np.array(N),np.repeat((col*(1+rng.uniform(-shade,shade)))[None],6,0),m)
def seg(p,a,b,w,col,m=CL,tp=1.,d=None):
    a=A3(*a);b=A3(*b);y=b-a;L=np.linalg.norm(y);y/=L; x=np.cross(y,(0,0,1) if abs(y[2])<.9 else (1,0,0)); x/=np.linalg.norm(x); B(p,(a+b)/2,(w,L,d or w),col,np.stack([x,y,np.cross(x,y)],1),m,tp)
def cable(p,pts,w,col):
    for a,b in zip(pts[:-1],pts[1:]): seg(p,a,b,w,col)
    e=A3(*pts[-1]); d=e-A3(*pts[-2]); d/=np.linalg.norm(d)
    for k in range(3): seg(p,e,e+(d+rng.normal(size=3)*.35)*.035,.006,'#c07838',ME)
def vn(X,s):  # blokový šum
    I=np.floor(X).astype(int); f=X-I; f=f*f*(3-2*f); r=0
    for i in range(8):
        o=np.array([i&1,i>>1&1,i>>2&1]); J=(I+o)@np.array([73856093,19349663,83492791])+s*7919; h=np.sin(J.astype(float)%99991*12.9898)*43758.5453; r=r+(h-np.floor(h))*np.where(o,f,1-f).prod(-1)
    return r
OL='#6d702b'; OLD='#5f6124'; OLL='#80843a'; CR='#6f774c'; MOLD='#566028'; SN='#8a7a50'; IVO='#c2b99e'; CHAR='#1d1a10'; GORE='#4a1410'; IN='#1c1c0e'
def shell(p,c,s,hole,cell=.033,R=None,base=OL,cream=None,cc=CR,mold=.99,sd=1,side=True):
    """dutý kvádr z drobných kostek: rovné stěny jako Hollow Bunny, díry s hranatým okrajem"""
    R=np.eye(3) if R is None else R; s=np.array(s,float); n=np.maximum(2,np.round(s/cell).astype(int)); d=s/n; G=np.stack(np.meshgrid(*[np.arange(k) for k in n],indexing='ij'),-1); X=(G+.5)*d-s/2
    sh=((G==0)|(G==n-1)).any(-1); j=(vn(G/2.2+31*sd,3)-.5)*.10; H=np.zeros(sh.shape,bool); D=np.full(sh.shape,9.)
    for hc,hr in hole: q=np.abs((X-A3(*hc))/A3(*hr)); k=q.max(-1); H|=k<1; D=np.minimum(D,(k-1)*min(hr))
    occ=sh&~H; col=np.broadcast_to(lin(base),X.shape).copy()
    if side: col[G[...,0]==n[0]-1]=lin(OLD) if base==OL else lin(base)*.75; col[G[...,1]==n[1]-1]=lin(OLL) if base==OL else lin(base)*1.2
    if cream is not None:
        q=(np.abs((X-A3(*cream[0]))/A3(*cream[1])).max(-1)<1)&(G[...,2]==n[2]-1); col[q]=lin(cc)
    mo=vn(G/6.0+7*sd,11); w=mo>mold; col[w]=col[w]*.45+lin(MOLD)*.55; w=mo>mold+.20; col[w]=col[w]*.6+lin(CHAR)*.4
    w=D<.012; col[w]=col[w]*.3+lin(GORE)*.7
    pad=np.pad(occ,1); nin=np.pad(~sh,1,constant_values=False)
    for a,g in FC:
        o=np.zeros(3,int); o[a]=g; sl=tuple(slice(1+o[i],1+o[i]+n[i]) for i in range(3)); f=occ&~pad[sl]; 
        if not f.any(): continue
        inner=nin[sl][f]; cc_=col[f].copy(); cc_[inner]=lin(IN); out=((G[f][:,a]==(n[a]-1 if g>0 else 0))); e=~inner&~out; cc_[e]*=.45
        quads(p,((X[f][:,None]+corner(a,g)[None]*d/2)@R.T)+np.array(c,float),np.repeat((R[:,a]*g)[None],f.sum(),0),cc_,CL)
BONE='#b8aa80'; FL='#74201c'; FL2='#2c0a0a'; STL='#7d8088'; DKM='#2c2d32'; RUS='#8f9098'; BLD='#6a0606'
CAB=['#b01c1c','#1f3fa8','#c9a21e','#1c1c20','#2b7a3a']
def tooth(p,c,w,h,down,R=None,col='#c9b878'):
    c=A3(*c); R=np.eye(3) if R is None else R; D=rot((1,0,0),np.pi) if down else np.eye(3); q=lin(col)*rng.uniform(.6,1.05); Q=R@D
    B(p,c+Q@A3(0,h*.5,0),(w,h,w*.8),q,Q,WT,.38); B(p,c+Q@A3(0,.012,0),(w*1.08,.03,w*.9),'#3a0c08',Q,WT)
def lock(p,c,ax=1,L=.13,r=.034):
    """springlock: dvě čelisti, čep, šroubovitá pružina, západka"""
    c=A3(*c); v=(ax+1)%3; w=(ax+2)%3; e=lambda i:np.eye(3)[i]
    seg(p,c-e(ax)*L*.5,c+e(ax)*L*.5,.018,'#55565c',ME)
    t=np.linspace(0,1,41); H=[c+e(ax)*(k-.5)*L*.74+r*(np.cos(k*12.566*2.5)*e(v)+np.sin(k*12.566*2.5)*e(w)) for k in t]
    for i,(a,b) in enumerate(zip(H[:-1],H[1:])): seg(p,a,b+(b-a)*.12,.0105,'#c9cad0' if i%8<6 else RUS,ME)
    for g in (1,-1):
        z=np.full(3,.075); z[ax]=.018; B(p,c+e(ax)*g*L*.45,z,'#8a8b92',m=ME); z=np.full(3,.034); z[ax]=.028; B(p,c+e(ax)*g*L*.53,z,'#b08a3c',m=ME)
    z=np.full(3,.012); z[ax]=L*.62; B(p,c+e(v)*(r+.014),z,RUS,m=ME); z=np.full(3,.026); B(p,c+e(v)*(r+.012)+e(ax)*L*.26,z,'#55565c',m=ME)
def joint(p,c,w=.13,ax=0):
    """kloub: osmihranný čep, dvě vidlice, šrouby"""
    c=A3(*c); X=np.eye(3)[ax]; 
    for k in range(4): z=np.full(3,.034); z[ax]=w*.62; z[(ax+1)%3]=.088; B(p,c,z,'#3a3b42',rot(X,k*np.pi/4),ME)
    for g in (1,-1):
        for k in range(2): z=np.full(3,.085); z[ax]=.018; B(p,c+X*g*w*.42,z,STL,rot(X,k*np.pi/4),ME)
        for k in range(2): z=np.full(3,.036); z[ax]=.02; B(p,c+X*g*w*.52,z,'#c09a48',rot(X,k*np.pi/4),ME)
        z=np.full(3,.007); z[ax]=.006; z[(ax+1)%3]=.03; B(p,c+X*g*w*.60,z,'#1a1a1c',rot(X,.6),ME)
def bone(p,a,b,w=.06): 
    """kovová kost: dvě trubky, píst, objímky, kabel"""
    a=A3(*a);b=A3(*b);d=b-a;L=np.linalg.norm(d);d/=L; x=np.cross(d,(0,0,1)); x/=np.linalg.norm(x); z=np.cross(x,d)
    seg(p,a,b,w*.55,'#6d7078',ME)
    for g in (1,-1): seg(p,a+x*g*w*.75,b+x*g*w*.75,w*.24,'#a4a6ad',ME)
    seg(p,a+d*L*.15+z*w*.7,a+d*L*.55+z*w*.7,w*.42,'#4a4c54',ME); seg(p,a+d*L*.55+z*w*.7,a+d*L*.88+z*w*.7,w*.2,'#d4d5da',ME)
    for k in (.12,.5,.86): q=np.stack([x,d,z],1); B(p,a+d*L*k,(w*2.05,w*.26,w*.95),'#3a3b42',q,ME); B(p,a+d*L*k+z*w*.5+x*w*.75,(w*.22,)*3,'#c09a48',q,ME)
    P0=[a+d*L*k+x*w*(1.05+.35*np.sin(k*9))+z*w*.35 for k in np.linspace(.08,.92,7)]
    for i,(u,v) in enumerate(zip(P0[:-1],P0[1:])): seg(p,u,v,.011,CAB[0]); seg(p,u-x*w*2.1,v-x*w*2.1,.011,CAB[1])
def meat(p,a,b,w,n=4,sag=.0,cols=('#7a1e1a','#8e3026','#5a1412','#48100f','#9a4a3c')):
    """svalové snopce z hranatých článků + šlacha"""
    a=A3(*a);b=A3(*b); g=np.random.default_rng(int(abs(a.sum()*9e4+b.sum()*7e3))%99991)
    for i in range(n):
        o=g.normal(size=3)*w*.55; K=5; pts=[a+(b-a)*k/K+o*(1-.5*abs(k/K-.5))+g.normal(size=3)*w*.12+[0,-sag*np.sin(np.pi*k/K),0] for k in range(K+1)]; q=cols[i%len(cols)] if i<n-1 else '#b89a7c'
        for k in range(K): seg(p,pts[k],pts[k+1]+(pts[k+1]-pts[k])*.08,w*(.62 if i<n-1 else .2)*(.65+.5*np.sin(np.pi*(k+.5)/K)),lin(q)*g.uniform(.75,1.15),WT)
def chunk(p,c,s,n=7,sd=0):
    g=np.random.default_rng(sd+77); s=np.array(s)
    for i in range(n): B(p,A3(*c)+g.uniform(-.5,.5,3)*s*.8,s*g.uniform(.3,.6,3),('#7a1e1a','#5a1412','#8e3026','#a87a50','#3c0a0c')[i%5],rot(g.normal(size=3),g.uniform(0,1)),WT)
UNI='#77777d'
def rag(p,c,s,sd=0,R=None,col=None):
    """cár uniformy D.: pruhy různé délky"""
    g=np.random.default_rng(sd+5); n=max(2,int(s[0]/.03)); R=np.eye(3) if R is None else R
    for i in range(n): h=s[1]*g.uniform(.45,1); B(p,A3(*c)+R@A3((i+.5)/n*s[0]-s[0]/2,-h/2,g.uniform(0,.008)),(s[0]/n*.97,h,.012),lin(col or UNI)*g.uniform(.7,1.1),R@rot((1,0,0),g.uniform(-.12,.12)))
def pin(p,a,d,L=.2):
    a=A3(*a); d=A3(*d); d/=np.linalg.norm(d); seg(p,a-d*L*.4,a+d*L*.6,.02,'#9a9ba0',ME); seg(p,a+d*L*.6,a+d*(L*.6+.02),.05,RUS,ME); seg(p,a+d*.012-[0,.0,0],a+d*.014-[0,.12,0],.022,BLD,WT)



# ===== HOLLOW BUNNY před tragédií: čistý kostým, zavřené springlocky =====
Y='#e8c64a'; YD='#c8a432'; YL='#f6dc72'; CM='#f2e6d0'; CMD='#d8c8ac'; PK='#f0a0b8'; PKD='#d07c98'; RED='#c0202a'; BK='#0a0608'; SEAM='#a8862a'; WH='#fffaf0'; DM='#2e2c30'
def suit(p,c,s,R=None,base=Y,lt=YL,dk=YD,e=.018):
    """látkový kvádr: zkosené hrany, světlý vršek, tmavší bok"""
    R=np.eye(3) if R is None else R; c=A3(*c); x,y,z=s; b=lambda o,q,col:B(p,c+R@A3(*o),q,col,R)
    b((0,0,0),(x,y-2*e,z-2*e),base); b((0,0,0),(x-2*e,y,z-2*e),base); b((0,0,0),(x-2*e,y-2*e,z),base)
    b((0,y/2-.02,0),(x+.004,.04-e,z-2*e+.002),lt); b((0,y/2-.004,0),(x-2*e,.012,z-2*e+.002),lt); b((0,y/2-.02,0),(x-2*e,.04-e,z+.004),lt)
    b((x/2-.018,-.014,0),(.040,y-.06,z-2*e+.004),dk); b((x/2-.026,-.014,0),(.022,y-.06,z+.004),dk)
def stitch(p,a,b,n,w=.022,d=(0,0,1),col=SEAM):
    a=A3(*a);b=A3(*b);d=A3(*d);t=(b-a)/np.linalg.norm(b-a); R=np.stack([np.cross(t,d),t,d],1); B(p,(a+b)/2,(.005,np.linalg.norm(b-a),.006),col,R)
    for k in range(n): B(p,a+(b-a)*(k+.5)/n,(w,.007,.010),col,R)
def scr(p,c,d=2,r=.022): z=np.full(3,r); z[d]=.012; c=A3(*c); B(p,c,z,'#c09a48',m=ME); z=np.full(3,.004); z[d]=.016; z[(d+1)%3]=r*.8; B(p,c,z,'#2a2214')
F0=.262
suit('chest',(0,1.23,0),(.76,.80,.50))
suit('chest',(0,1.17,.248),(.46,.52,.045),base=CM,lt='#fff6e4',dk=CMD,e=.010)
for x in (-.238,.238): stitch('chest',(x,.92,F0-.006),(x,1.42,F0-.006),13)
stitch('chest',(-.225,.900,F0-.006),(.225,.900,F0-.006),12); stitch('chest',(-.225,1.437,F0-.006),(.225,1.437,F0-.006),12)
for y in (1.32,1.14): 
    B('chest',(0,y,.280),(.066,.066,.022),BK); B('chest',(0,y,.293),(.046,.046,.010),'#26222a')
    for a in (-1,1): B('chest',(.010*a,y+.010*a,.299),(.008,.008,.006),CMD)
# motýlek
for e in (1,-1):
    B('chest',(.092*e,1.545,.288),(.125,.115,.050),RED,rot((0,0,1),.07*e),tp=1); B('chest',(.148*e,1.55,.290),(.016,.125,.056),'#d8343c',rot((0,0,1),.07*e)); B('chest',(.075*e,1.545,.314),(.055,.010,.006),'#801018',rot((0,0,1),.25*e)); B('chest',(.075*e,1.565,.314),(.045,.008,.006),'#801018',rot((0,0,1),.45*e))
B('chest',(0,1.545,.300),(.054,.070,.062),'#801018')
# springlocky zavřené na švech, výstražné štítky
for y in (1.46,1.23,1.00):
    for e in (1,-1): B('chest',(.305*e,y,F0-.010),(.085,.155,.012),'#6e6e76',m=ME); lock('chest',(.305*e,y,.278),1,.125,.022); [scr('chest',(.305*e+.032*u,y+.068*v,F0-.002),r=.014) for u in (-1,1) for v in (-1,1)]
for e in (1,-1): B('chest',(.383*e,1.30,0),(.010,.30,.26),YD if e>0 else SEAM); lock('chest',(.392*e,1.30,.0),1,.18,.026); [scr('chest',(.389*e,1.30+.12*v,.10*u),0,.02) for u in (-1,1) for v in (-1,1)]
B('chest',(.383,1.05,.0),(.008,.075,.13),'#f0c020'); B('chest',(.388,1.05,.0),(.006,.050,.018),BK); B('chest',(.388,1.05,.035),(.006,.012,.03),BK); B('chest',(.388,1.05,-.035),(.006,.012,.03),BK)
# záda: zip, klika na natahování zámků, ocásek
B('chest',(0,1.24,-.252),(.062,.68,.014),'#6e6e76',m=ME); [B('chest',(.010*(-1)**k,.93+.026*k,-.262),(.026,.012,.012),'#c9cad0',m=ME) for k in range(25)]; B('chest',(0,1.565,-.268),(.050,.055,.022),'#9a9aa2',m=ME); B('chest',(0,1.505,-.276),(.022,.075,.010),'#c9cad0',m=ME)
for x in (-.045,.045): stitch('chest',(x,.93,-.252),(x,1.57,-.252),16,.018,(0,0,-1))
B('chest',(.20,1.42,-.254),(.13,.13,.014),'#6e6e76',m=ME); joint('chest',(.20,1.42,-.275),.05,2); seg('chest',(.20,1.42,-.300),(.255,1.35,-.300),.018,'#c9cad0',ME); B('chest',(.255,1.35,-.318),(.026,.026,.05),RED)
[scr('chest',(.20+.05*u,1.42+.05*v,-.262),r=.016) for u in (-1,1) for v in (-1,1)]
suit('chest',(0,.93,-.310),(.17,.17,.13),base=CM,lt='#fff6e4',dk=CMD,e=.02)
[B('chest',(0,1.62+.028*k,0),(.15,.018,.15) if k%2 else (.10,.026,.10),STL if k%2 else DKM,m=ME) for k in range(5)]
for e in (1,-1): cable('chest',[(.10*e,1.60,.02),(.13*e,1.66,.04),(.10*e,1.72,.02)],.016,CAB[0] if e>0 else CAB[1])

# ===== HLAVA =====
fz=.31; hc=(0,1.975,0)
suit('head',hc,(.68,.57,.62),e=.022)
stitch('head',(0,2.12,fz+.002),(0,2.255,fz+.002),4); stitch('head',(0,1.71,-fz-.002),(0,2.25,-fz-.002),13,d=(0,0,-1))
for e in (1,-1):
    x=.155*e; y=2.02
    for a,b in [((-.086,0),(.016,.188)),((.086,0),(.016,.188)),((0,.086),(.188,.016)),((0,-.086),(.188,.016))]: B('head',(x+a[0],y+a[1],fz-.002),(b[0],b[1],.022),SEAM)
    B('head',(x,y,fz-.004),(.158,.158,.016),BK); B('head',(x,y,fz+.006),(.110,.110,.006),'#16121a'); B('head',(x+.022,y+.026,fz+.010),(.040,.040,.008),'#ffffff',m=mt('bunny_eye',0,.3,[.9,.9,.9])); B('head',(x-.026,y-.030,fz+.010),(.016,.016,.006),'#8a8a94')
    B('head',(x,y+.092,fz+.012),(.19,.030,.034),YL); [B('head',(x+e*(.060+.022*k),y+.070-.006*k,fz+.018),(.008,.034,.008),BK,rot((0,0,1),-e*(.35+.25*k))) for k in range(3)]
    B('head',(x,y+.150,fz+.004),(.13,.022,.012),YD,rot((0,0,1),-.12*e))
    B('head',(.262*e,1.865,fz+.002),(.095,.055,.012),PK); B('head',(.262*e,1.865,fz+.009),(.06,.028,.006),'#f8b8ca')
suit('head',(0,1.862,fz+.055),(.36,.145,.14),base=CM,lt='#fff6e4',dk=CMD,e=.014)
B('head',(0,1.925,fz+.135),(.115,.070,.050),PK); B('head',(-.02,1.942,fz+.163),(.04,.018,.006),'#fcd0dc'); B('head',(0,1.848,fz+.127),(.010,.095,.006),PKD)
for e in (1,-1):
    for k in range(3): B('head',(e*(.075+.040*(k%2)),1.880-.022*k,fz+.127),(.013,.013,.006),'#a08c70')
    for k in range(2): seg('head',(.14*e,1.875-.03*k,fz+.11),(.36*e,1.895-.055*k,fz+.15),.007,'#fffdf6')
    B('head',(e*.037,1.765,fz+.095),(.068,.105,.030),WH,m=WT); B('head',(e*.037,1.722,fz+.112),(.056,.018,.006),'#e6dcc4',m=WT)
    B('head',(.346*e,1.79,0),(.016,.10,.34),'#6e6e76',m=ME); lock('head',(.362*e,1.80,0),2,.25,.028); [scr('head',(.352*e,1.79+.034*v,.145*u),0,.018) for u in (-1,1) for v in (-1,1)]; joint('head',(.342*e,1.715,.12),.05)
for i,x in enumerate((-.135,-.095,.095,.135)): B('head',(x,1.782,fz+.07),(.034,.040,.026),'#f4ecd8',m=WT)
B('head',(0,1.755,.16),(.34,.09,.22),'#2a0c10')
stitch('head',(-.33,2.258,.20),(.33,2.258,.20),14,d=(0,1,0)); stitch('head',(-.33,2.258,-.24),(.33,2.258,-.24),14,d=(0,1,0))
# ===== ČELIST =====
suit('jaw',(0,1.660,.27),(.40,.080,.28),e=.012,lt=Y); B('jaw',(0,1.702,.26),(.33,.012,.22),'#7a2430'); B('jaw',(0,1.712,.28),(.15,.018,.19),PKD,m=WT); suit('jaw',(0,1.650,.405),(.24,.062,.022),base=CM,lt='#fff6e4',dk=CMD,e=.006)
for x in np.linspace(-.13,.13,6): B('jaw',(x,1.715,.385),(.036,.040,.026),'#f4ecd8',m=WT)
for e in (1,-1): seg('jaw',(.19*e,1.66,.20),(.33*e,1.715,.12),.030,STL,ME)

# ===== UŠI: levé rovné, pravé zlomené dopředu =====
sL=A3(-.19,2.26,-.04); sR=A3(.19,2.26,-.04)
def ear(p,x,bend):
    joint(p,(x,2.268,-.04),.13); suit(p,(x,2.455,-.04),(.17,.34,.11),e=.012); suit(p,(x,2.455,.014),(.090,.28,.016),base=PK,lt='#f8b8ca',dk=PKD,e=.004)
    J=A3(x,2.640,-.04); joint(p,J,.13); R=rot((1,0,0),bend); suit(p,J+R@A3(0,.155,0),(.17,.27,.11),R,e=.012); suit(p,J+R@A3(0,.145,.054),(.090,.20,.016),R,base=PK,lt='#f8b8ca',dk=PKD,e=.004)
ear('ear_L',-.19,0.); ear('ear_R',.19,1.05)

# ===== RUCE =====
sh=lambda e:A3(.49*e,1.52,0); el=lambda e:A3(.49*e,1.13,0); wr=lambda e:A3(.49*e,.80,.0)
for e,n in ((-1,'L'),(1,'R')):
    a,f='arm_'+n,'forearm_'+n; joint(a,sh(e),.18); bone(a,sh(e)-[0,.05,0],el(e)+[0,.04,0],.046); joint(f,el(e),.19); bone(f,el(e)-[0,.04,0],wr(e),.044); joint(f,wr(e)+[0,.030,0],.15)
    m=(sh(e)+el(e))/2; suit(a,m+[0,.015,0],(.215,.325,.235)); stitch(a,m+[.109*e,-.12,0],m+[.109*e,.14,0],7,d=(e,0,0)); B(a,m+[0,-.135,0],(.224,.024,.244),SEAM); lock(a,m+[0,.06,.128],1,.11,.020)
    m=(el(e)+wr(e))/2; suit(f,m+[0,.0,0],(.195,.235,.215),base=YD,lt=Y,dk='#ae8c28'); stitch(f,m+[.099*e,-.09,0],m+[.099*e,.09,0],5,d=(e,0,0)); lock(f,m+[0,.0,.118],1,.10,.018)
    w=wr(e); suit(f,w+[0,-.055,.01],(.215,.115,.235),base=CM,lt='#fff6e4',dk=CMD); B(f,w+[0,.006,.01],(.224,.026,.244),'#fff6e4')
    for i in range(4):
        x=w[0]+(i-1.5)*.050
        for k,(yy,z) in enumerate(((-.135,.02),(-.185,.035))): B(f,(x,w[1]+yy,z),(.044,.046,.056),CM if k==0 else '#fff6e4'); B(f,(x,w[1]+yy+.026,z-.004),(.030,.012,.040),DKM,m=ME)
    B(f,w+[-.120*e,-.075,.05],(.046,.080,.060),CM,rot((0,0,1),-.25*e))
    for i in (-1,0,1): B(f,w+[.045*i,-.05,.130],(.008,.06,.006),CMD)

# ===== NOHY =====
hp=lambda e:A3(.175*e,.82,0); kn=lambda e:A3(.175*e,.40,0)
B('hips',(0,.84,0),(.50,.07,.22),DKM,m=ME); suit('hips',(0,.835,0),(.62,.075,.42),base=YD,lt=Y,dk='#ae8c28',e=.012)
for e,n in ((-1,'L'),(1,'R')):
    l,q='leg_'+n,'shin_'+n; x=.175*e; joint(l,hp(e)-[0,.02,0],.21); bone(l,hp(e)-[0,.05,0],kn(e)+[0,.04,0],.054); joint(q,kn(e),.20); bone(q,kn(e)-[0,.04,0],(x,.10,0),.052); joint(q,(x,.155,0),.18)
    suit(l,(x,.605,0),(.25,.335,.29)); stitch(l,(x+.126*e,.46,0),(x+.126*e,.75,0),8,d=(e,0,0)); B(l,(x,.452,0),(.26,.026,.30),SEAM); B(l,(x,.62,.150),(.062,.062,.018),BK); B(l,(x,.62,.161),(.042,.042,.008),'#26222a'); lock(l,(x+.080*e,.60,.158),1,.12,.020)
    suit(q,(x,.265,0),(.23,.175,.27),base=YD,lt=Y,dk='#ae8c28'); lock(q,(x,.265,.146),0,.11,.018)
    suit(q,(.18*e,.072,.08),(.315,.130,.48),base=CM,lt='#fff6e4',dk=CMD); B(q,(.18*e,.012,.08),(.30,.022,.46),'#a08c70')
    for k in (-.5,.5): B(q,(.18*e+.10*k,.085,.322),(.010,.075,.008),CMD)
    for k in (-1,0,1): B(q,(.18*e+.10*k,.040,.324),(.045,.030,.010),PK)

TREE=[('hips',None,(0,.84,0)),('leg_L',None,hp(-1)),('shin_L','leg_L',kn(-1)),('leg_R',None,hp(1)),('shin_R','leg_R',kn(1)),('chest',None,(0,.86,0)),('arm_L','chest',sh(-1)),('forearm_L','arm_L',el(-1)),('arm_R','chest',sh(1)),('forearm_R','arm_R',el(1)),('head','chest',(0,1.66,0)),('jaw','head',(0,1.72,.12)),('ear_L','head',sL),('ear_R','head',sR)]
POSE={'head':rot((0,0,1),-.05),'jaw':rot((1,0,0),.05),'arm_L':rot((0,0,1),-.10),'arm_R':rot((0,0,1),.10),'forearm_L':rot((1,0,0),-.12),'forearm_R':rot((1,0,0),-.12),'ear_L':rot((0,0,1),.12),'ear_R':rot((0,0,1),-.12)}
T={}; NT=[]
for n,par,v in TREE:
    v=np.array(v,float); Rp,tp=T[par] if par else (np.eye(3),np.zeros(3)); R=POSE.get(n,np.eye(3)); w=Rp@v+tp; RR=Rp@R; T[n]=(RR,w-RR@v); NT.append((n,par,tuple(w)))
    P[n].o.p=[(V@RR.T+T[n][1],F,N@RR.T,None,C,m) for V,F,N,_,C,m in P[n].o.p]
for n in P: P[n].o.p=[(V,F,N,U,np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055),m) for V,F,N,U,C,m in P[n].o.p]  # Godot bere barvy vrcholů jako sRGB
write(OUTF,P,NT,'HollowBunny',1.0)
