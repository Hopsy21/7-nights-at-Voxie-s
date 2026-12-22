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
        d={}
        if pr: ms.append(dict(name=n,primitives=pr)); d['mesh']=len(ms)-1
        d.update(name=n,translation=((piv[n]-(piv[par] if par else 0))*S).tolist()); ch=[names.index(t[0]) for t in TREE if t[1]==n]
        if ch: d['children']=ch
        nd.append(d)
    nd.append(dict(name=name,children=[i for i,t in enumerate(TREE) if not t[1]])); buf.append(b'\0'*(-ln%4)); B=b''.join(buf)
    J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[len(nd)-1])],nodes=nd,meshes=ms,materials=mats,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(B))])).encode(); J+=b' '*(-len(J)%4)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x4E4942)+B); print(f,nt,'tris',(28+len(J)+len(B))//1000,'kB')

A3=lambda *a:np.array(a,float)
KIND=sys.argv[1] if len(sys.argv)>1 else 'old'; OLD79=KIND in ('old','broken','endo'); BRK=KIND=='broken'; OUTF=sys.argv[2] if len(sys.argv)>2 else KIND+'_voxie.glb'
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



# druhy: old = na pódiu, classic = Voxie Classic, game = Classic s kostrou 1. hry, broken = Old Voxie jako hromada šrotu (kostra ov.gd), burnt = Burnt Voxie z Voxieho 1997 (hra 2), endo = mrtvý ohořelý endoskelet ležící na zádech (hra 2)
# ===== OLD VOXIE 1979 v provozu / VOXIE CLASSIC: stejná stavba jako Hollow Bunny =====
DIG={'1':'010110010010111','9':'111101111001111','7':'111001010010010','8':'111101111101111','0':'111101101101111'}
def tag(p,c,txt,R):
    c=A3(*c); B(p,c,(.20,.095,.012),'#8c7434',R,ME); B(p,c+R@A3(0,0,.004),(.185,.080,.014),'#a88e48',R,ME)
    for i,ch in enumerate(txt):
        for k,b in enumerate(DIG[ch]):
            if b=='1': B(p,c+R@A3(-.066+.044*i+.011*(k%3-1),.022-.011*(k//3),.012),(.0112,.0112,.006),'#1c1408',R)
    for x in (-.088,.088): B(p,c+R@A3(x,.036,.010),(.012,.012,.01),'#2a2a2e',R,ME); None
if OLD79: Y,YD,YL,CM,CMD,CML='#6b4425','#54341b','#80552f','#b58a58','#94703f','#c79c68'
else: Y,YD,YL,CM,CMD,CML='#7d4e1f','#643c15','#936029','#b8894f','#96693a','#c99a5e'
PAW,PAWL,PAWD=(CM,CML,CMD) if OLD79 else ('#4e2e10','#5e3a18','#3c220a')
PK,PKD=('#a8705c','#8a5646') if OLD79 else ('#d07088','#b05870'); RED,RD2,RL=('#b04878','#702a4c','#c45c8c') if OLD79 else ('#c81ea8','#7c1068','#dc3cbe'); BK='#0a0608'; SEAM='#3a2412'; WH='#ece4d0'; DM='#2e2c30'; DK2='#432813' if OLD79 else '#53310f'
if BRK: Y,YD,YL,CM,CMD,CML,PAW,PAWL,PAWD,RED,RD2,RL,PK,PKD='#4e3420','#38241a','#5c4029','#806a4a','#5e4c34','#8e7856','#6a563c','#7a6648','#46382a','#7a4458','#4a2636','#8a5468','#6a463c','#4a302a'; RUS='#7a4524'; DK2='#2e1d14'; SEAM='#20130b'; WH='#a89a74'
BRN=KIND=='burnt'
if BRN: CAB=['#7a1916','#1b3070','#8a6a1c','#141416','#1d4f2a']; Y,YD,YL,CM,CMD,CML,PAW,PAWL,PAWD,RED,RD2,RL,PK,PKD='#2d1b11','#1c120c','#3a2416','#4c3a28','#36291b','#594530','#1c130e','#281b15','#120c09','#4e1642','#2a0c25','#641f54','#43262a','#2e1a19'; RUS='#7a4524'; DK2='#1c110b'; SEAM='#0f0906'; WH='#94835f'; MOLD='#17100c'; GORE='#140a06'; CHAR='#0c0907'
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
LK_=lock; SC_=scr; B_=B
def lock(*a,**k):
    if OLD79: LK_(*a,**k)
def scr(*a,**k):
    if OLD79: SC_(*a,**k)
def B(p,c,size,col,*a,**k):
    if not OLD79 and isinstance(col,str) and col in ('#6e6e76','#f0c020'): return
    B_(p,c,size,col,*a,**k)
F0=.262
if BRK:
    MO=.70
    shell('chest',(0,1.23,0),(.76,.80,.50),[((0,-.11,.25),(.235,.215,.10)),((.17,-.30,.25),(.10,.09,.09)),((-.38,.22,.10),(.06,.10,.09)),((.16,.18,-.25),(.11,.10,.06)),((.30,.38,.16),(.09,.06,.10))],base=Y,cream=((0,-.06,.25),(.27,.29,.05)),cc=CM,mold=2.,sd=3)
    B('chest',(0,1.13,-.10),(.62,.50,.05),'#0c0806'); [B('chest',(0,.90+.052*k,-.02),(.12,.036,.10),STL if k%2 else DKM,m=ME) for k in range(13)]
    for y in (.98,1.11,1.24):
        for e in (1,-1): LK0=lock; lock('chest',(.135*e,y,.11),0,.19,.036); seg('chest',(.05*e,y+.04,.02),(.22*e,y+.06,.10),.016,RUS,ME)
    B('chest',(.02,1.30,.06),(.16,.09,.02),'#234a28'); [B('chest',(-.04+.03*k,1.30,.075),(.015,.045,.012),'#0c0c0e') for k in range(5)]
    for i in range(13): a=rng.uniform(-.2,.2); cable('chest',[(a,.95+.028*i,.03),(a*.6+rng.uniform(-.1,.1),1.0+rng.uniform(-.05,.2),.17),(a+rng.uniform(-.14,.14),.95+rng.uniform(-.05,.1),.22)],.015,CAB[i%5])
    for i in range(7): x=-.20+.066*i; cable('chest',[(x,.95,.16),(x*1.05,.90,.30),(x*1.1+.01,.76-.05*(i%3),.29)],.016,CAB[(i*2)%5])
else: suit('chest',(0,1.23,0),(.76,.80,.50))
if not BRK: suit('chest',(0,1.15,.248),(.46,.48,.045),base=CM,lt=CML,dk=CMD,e=.010)
for x in (() if BRK else (-.238,.238)): stitch('chest',(x,.92,F0-.006),(x,1.385,F0-.006),12)
if not BRK: stitch('chest',(-.225,.900,F0-.006),(.225,.900,F0-.006),12); stitch('chest',(-.225,1.397,F0-.006),(.225,1.397,F0-.006),12)
for y in (() if BRK else (1.30,1.15)): 
    B('chest',(0,y,.280),(.066,.066,.022),BK); B('chest',(0,y,.293),(.046,.046,.010),'#26222a')
    for a in (-1,1): B('chest',(.010*a,y+.010*a,.299),(.008,.008,.006),CMD)
BT='BowTie' if BRK else 'chest'
# motýlek
for e in (1,-1):
    Rb=rot((0,0,1),.08*e); suit(BT,(.112*e,1.500,.330),(.165,.150,.070),Rb,RED,RL,RD2,.012)
    for u in (1,-1): B(BT,(.085*e,1.500+.026*u,.368),(.085,.010,.006),RD2,rot((0,0,1),(.08+.22*u)*e))
suit(BT,(0,1.500,.340),(.066,.090,.080),None,RD2,RED,RD2,.010); B(BT,(0,1.545,.285),(.30,.05,.05),RD2)
# springlocky zavřené na švech, výstražné štítky
for y in (1.46,1.23,1.00):
    for e in ((1,) if BRK and y>1.4 else (-1,) if BRK and y<1.1 else (1,-1)): B('chest',(.305*e,y,F0-.010),(.085,.155,.012),'#6e6e76',m=ME); lock('chest',(.305*e,y,.278),1,.125,.022); [scr('chest',(.305*e+.032*u,y+.068*v,F0-.002),r=.014) for u in (-1,1) for v in (-1,1)]
for e in (1,-1): B('chest',(.383*e,1.30,0),(.010,.30,.26),YD if e>0 else SEAM); lock('chest',(.392*e,1.30,.0),1,.18,.026); [scr('chest',(.389*e,1.30+.12*v,.10*u),0,.02) for u in (-1,1) for v in (-1,1)]
B('chest',(.383,1.05,.0),(.008,.075,.13),'#f0c020'); 
if OLD79: B('chest',(.388,1.05,.0),(.006,.050,.018),BK); B('chest',(.388,1.05,.035),(.006,.012,.03),BK); B('chest',(.388,1.05,-.035),(.006,.012,.03),BK)
if OLD79: tag('Tag' if BRK else 'chest',(.0,1.02,.285),'1979',np.eye(3))
# záda: zip, klika na natahování zámků, ocásek
B('chest',(0,1.24,-.252),(.062,.68,.014),'#6e6e76',m=ME); [B('chest',(.010*(-1)**k,.93+.026*k,-.262),(.026,.012,.012),'#c9cad0',m=ME) for k in range(25)]; B('chest',(0,1.565,-.268),(.050,.055,.022),'#9a9aa2',m=ME); B('chest',(0,1.505,-.276),(.022,.075,.010),'#c9cad0',m=ME)
for x in (-.045,.045): stitch('chest',(x,.93,-.252),(x,1.57,-.252),16,.018,(0,0,-1))
B('chest',(.20,1.42,-.254),(.13,.13,.014),'#6e6e76',m=ME); 
if OLD79: joint('chest',(.20,1.42,-.275),.05,2); seg('chest',(.20,1.42,-.300),(.255,1.35,-.300),.018,'#c9cad0',ME); B('chest',(.255,1.35,-.318),(.026,.026,.05),RED)
[scr('chest',(.20+.05*u,1.42+.05*v,-.262),r=.016) for u in (-1,1) for v in (-1,1)]
suit('chest',(0,.93,-.300),(.13,.13,.10),e=.02)
[B('chest',(0,1.62+.028*k,0),(.15,.018,.15) if k%2 else (.10,.026,.10),STL if k%2 else DKM,m=ME) for k in range(5)]
for e in (1,-1): cable('chest',[(.10*e,1.60,.02),(.13*e,1.66,.04),(.10*e,1.72,.02)],.016,CAB[0] if e>0 else CAB[1])

# ===== HLAVA =====
fz=.31; hc=(0,1.975,0)
if BRK:
    shell('head',hc,(.68,.57,.62),[((-.155,.045,.31),(.080,.080,.06)),((-.235,-.09,.31),(.055,.10,.07)),((.30,.27,.05),(.10,.07,.11)),((.12,.28,-.15),(.07,.06,.08)),((-.34,.10,-.12),(.05,.08,.09))],base=Y,mold=2.,sd=5); B('head',(0,1.97,-.02),(.52,.42,.44),'#0c0806')
    B('head',(-.155,2.02,.22),(.10,.10,.10),'#2c2d32',m=ME); joint('head',(-.155,2.02,.262),.05,2); B('head',(-.155,2.02,.292),(.030,.030,.02),'#0a0a0c',m=ME); B('head',(-.150,2.025,.303),(.010,.010,.006),'#c0c4cc',m=ME)
    for k in range(3): cable('head',[(-.18+.025*k,1.96,.24),(-.19+.03*k,1.90,.33),(-.20+.035*k,1.80-.03*k,.335)],.014,CAB[k])
else: suit('head',hc,(.68,.57,.62),e=.022)
stitch('head',(0,2.12,fz+.002),(0,2.255,fz+.002),4); stitch('head',(0,1.71,-fz-.002),(0,2.25,-fz-.002),13,d=(0,0,-1))
for e in (1,-1):
    x=.155*e; y=2.02
    if BRK and e<0: B('head',(x+.02,y+.125,fz+.010),(.15,.030,.018),SEAM,rot((0,0,1),.35)); continue
    for a,b in [((-.086,0),(.016,.188)),((.086,0),(.016,.188)),((0,.086),(.188,.016)),((0,-.086),(.188,.016))]: B('head',(x+a[0],y+a[1],fz-.002),(b[0],b[1],.022),SEAM)
    B('head',(x,y,fz-.004),(.158,.158,.016),'#d8d2c2')
    if OLD79:
        B('head',(x-.008*e,y-.006,fz+.004),(.094,.094,.008),'#5a3416'); B('head',(x-.008*e,y-.006,fz+.008),(.070,.070,.008),BK); B('head',(x+.012,y+.016,fz+.013),(.022,.022,.006),'#ffffff',m=mt('bunny_eye',0,.3,[.9,.9,.9]))
    else:
        B('head',(x-.008*e,y-.006,fz+.004),(.098,.098,.008),'#06140a'); B(('VoxEye' if e<0 else 'VoxEye2') if KIND=='game' else 'head',(x-.008*e,y-.006,fz+.009),(.078,.078,.008),'#0c4a1a',m=mt('vc_glow',0,.4,[.09,1,.20])); B('head',(x-.008*e,y-.006,fz+.014),(.030,.030,.006),'#d8f0d8',m=mt('vc_core',0,.3,None if KIND=='game' else [.8,1,.8]))
    B('head',(x,y+.092,fz+.012),(.19,.030,.034),YL)
    B('head',(x,y+.140,fz+.006),(.165,.032,.018),SEAM,rot((0,0,1),-.10*e))
suit('head',(0,1.868,fz+.075),(.38,.175,.19),base=CM,lt=CML,dk=CMD,e=.014)
B('head',(0,1.945,fz+.170),(.135,.072,.060),'#17100c'); B('head',(-.026,1.964,fz+.201),(.04,.014,.006),'#5a4a42'); B('head',(0,1.850,fz+.171),(.010,.105,.006),SEAM)
for e in (1,-1):
    for k in range(3): B('head',(e*(.075+.040*(k%2)),1.880-.022*k,fz+.171),(.013,.013,.006),SEAM)
    B('head',(.346*e,1.79,0),(.016,.10,.34),'#6e6e76',m=ME); lock('head',(.362*e,1.80,0),2,.25,.028); [scr('head',(.352*e,1.79+.034*v,.145*u),0,.018) for u in (-1,1) for v in (-1,1)]; joint('head',(.342*e,1.715,.12),.05)
for x in np.delete(np.linspace(-.140,.140,7),[2,5] if BRK else []): B('head',(x,1.768,fz+.140),(.036,.052,.026),WH,m=WT)
B('head',(0,1.755,.16),(.34,.09,.22),'#2a0c10')
stitch('head',(-.33,2.258,.20),(.33,2.258,.20),14,d=(0,1,0)); stitch('head',(-.33,2.258,-.24),(.33,2.258,-.24),14,d=(0,1,0))
# ===== ČELIST =====
suit('jaw',(0,1.655,.29),(.42,.085,.34),e=.012,lt=Y); B('jaw',(0,1.702,.26),(.33,.012,.22),'#7a2430'); B('jaw',(0,1.712,.28),(.15,.018,.19),PKD,m=WT); suit('jaw',(0,1.650,.468),(.30,.070,.030),base=CM,lt=CML,dk=CMD,e=.006)
for x in np.delete(np.linspace(-.13,.13,6),[3] if BRK else []): B('jaw',(x,1.715,.440),(.036,.044,.026),WH,m=WT)
for e in (1,-1): seg('jaw',(.19*e,1.66,.20),(.33*e,1.715,.12),.030,STL,ME)

# ===== UŠI: levé rovné, pravé zlomené dopředu =====
sL=A3(-.255,2.26,-.02); sR=A3(.255,2.26,-.02)
for e,p in ((-1,'ear_L'),(1,'ear_R')):
    x=.262*e; joint(p,(x,2.268,-.02),.11); suit(p,(x,2.375,-.02),(.185,.180,.115),e=.016); suit(p,(x,2.370,.038),(.110,.110,.016),base=PK,lt=PK,dk=PKD,e=.005); stitch(p,(x-.075,2.468,-.02),(x+.075,2.468,-.02),4,.018,(0,1,0))
if OLD79: # hranatý cylindr s krempou, stuhou a sponou
    HB,HL,HD=('#2a2422','#383029','#1a1513') if BRK else ('#1b181b','#2c272c','#110e11'); HR=rot((0,0,1),.24)@rot((1,0,0),-.10) if BRK else rot((0,0,1),-.07); H_=lambda x,y,z:A3(.0,2.262,.02)+HR@A3(x,y,z)
    suit('hat',H_(0,.020,0),(.440,.036,.430),HR,HB,HL,HD,.010); suit('hat',H_(0,.185,0),(.290,.300,.280),HR,HB,HL,HD,.016); suit('hat',H_(0,.335,0),(.310,.030,.300),HR,HB,HL,HD,.008)
    B('hat',H_(0,.072,0),(.300,.062,.290),RED,HR); B('hat',H_(0,.045,0),(.303,.008,.293),RD2,HR); B('hat',H_(0,.099,0),(.303,.008,.293),RL,HR); B('hat',H_(.085,.072,.148),(.050,.050,.012),'#b08a3c',HR,ME); B('hat',H_(.085,.072,.153),(.028,.028,.012),RD2,HR); stitch('hat',H_(-.145,.17,.143),H_(-.145,.31,.143),4,.016)

# ===== RUCE =====
sh=lambda e:A3(.49*e,1.52,0); el=lambda e:A3(.49*e,1.13,0); wr=lambda e:A3(.49*e,.80,.0)
for e,n in ((-1,'L'),(1,'R')):
    a,f='arm_'+n,'forearm_'+n; joint(a,sh(e),.18); bone(a,sh(e)-[0,.05,0],el(e)+[0,.04,0],.046); joint(f,el(e),.19); bone(f,el(e)-[0,.04,0],wr(e),.044); joint(f,wr(e)+[0,.030,0],.15)
    m=(sh(e)+el(e))/2; suit(a,m+[0,.015,0],(.215,.325,.235)); stitch(a,m+[.109*e,-.12,0],m+[.109*e,.14,0],7,d=(e,0,0)); B(a,m+[0,-.135,0],(.224,.024,.244),SEAM); lock(a,m+[0,.06,.128],1,.11,.020)
    m=(el(e)+wr(e))/2; suit(f,m+[0,.0,0],(.195,.235,.215),base=YD,lt=Y,dk=DK2); stitch(f,m+[.099*e,-.09,0],m+[.099*e,.09,0],5,d=(e,0,0)); lock(f,m+[0,.0,.118],1,.10,.018)
    w=wr(e); suit(f,w+[0,-.055,.01],(.215,.115,.235),base=PAW,lt=PAWL,dk=PAWD); B(f,w+[0,.006,.01],(.224,.026,.244),PAWL)
    for i in range(4):
        x=w[0]+(i-1.5)*.050
        for k,(yy,z) in enumerate(((-.135,.02),(-.185,.035))): B(f,(x,w[1]+yy,z),(.044,.046,.056),PAW if k==0 else PAWL); B(f,(x,w[1]+yy+.026,z-.004),(.030,.012,.040),DKM,m=ME)
    B(f,w+[-.120*e,-.075,.05],(.046,.080,.060),PAW,rot((0,0,1),-.25*e))
    for i in (-1,0,1): B(f,w+[.045*i,-.05,.130],(.008,.06,.006),PAWD)

# ===== NOHY =====
hp=lambda e:A3(.175*e,.82,0); kn=lambda e:A3(.175*e,.40,0)
B('hips',(0,.84,0),(.50,.07,.22),DKM,m=ME); suit('hips',(0,.835,0),(.62,.075,.42),base=YD,lt=Y,dk=DK2,e=.012)
for e,n in ((-1,'L'),(1,'R')):
    l,q='leg_'+n,'shin_'+n; x=.175*e; joint(l,hp(e)-[0,.02,0],.21); bone(l,hp(e)-[0,.05,0],kn(e)+[0,.04,0],.054); joint(q,kn(e),.20); bone(q,kn(e)-[0,.04,0],(x,.10,0),.052); joint(q,(x,.155,0),.18)
    suit(l,(x,.605,0),(.25,.335,.29)); stitch(l,(x+.126*e,.46,0),(x+.126*e,.75,0),8,d=(e,0,0)); B(l,(x,.452,0),(.26,.026,.30),SEAM); B(l,(x,.62,.150),(.062,.062,.018),BK); B(l,(x,.62,.161),(.042,.042,.008),'#26222a'); lock(l,(x+.080*e,.60,.158),1,.12,.020)
    suit(q,(x,.265,0),(.23,.175,.27),base=YD,lt=Y,dk=DK2); lock(q,(x,.265,.146),0,.11,.018)
    suit(q,(.18*e,.072,.08),(.315,.130,.48),base=PAW,lt=PAWL,dk=PAWD); B(q,(.18*e,.012,.08),(.30,.022,.46),'#2c1c10')
    for k in (-.5,.5): B(q,(.18*e+.10*k,.085,.322),(.010,.075,.008),PAWD)
    for k in (-1,0,1): B(q,(.18*e+.10*k,.040,.324),(.045,.030,.010),PK)

if KIND=='old': # mikrofon sevřený v pravé tlapě
    w=wr(1); a_=w+A3(.15,-.160,.110); b_=w+A3(-.16,-.150,.122); d_=(b_-a_)/np.linalg.norm(b_-a_); u_=np.cross(d_,(0,1,0)); u_/=np.linalg.norm(u_); Rm=np.stack([u_,d_,np.cross(u_,d_)],1)
    for k in range(4): B('mic',(a_+b_)/2,(.044,np.linalg.norm(b_-a_),.020),'#232328',Rm@rot((0,1,0),k*np.pi/4)); B('mic',b_+d_*.008,(.070,.022,.030),'#b08a3c',Rm@rot((0,1,0),k*np.pi/4),ME); B('mic',b_+d_*.062,(.092,.060,.040),'#a9abb2',Rm@rot((0,1,0),k*np.pi/4),ME); B('mic',b_+d_*.062,(.066,.096,.030),'#8d8f97',Rm@rot((0,1,0),k*np.pi/4),ME); B('mic',b_+d_*.062,(.097,.010,.042),'#4a4b52',Rm@rot((0,1,0),k*np.pi/4),ME)
    for i in range(4): x=w[0]+(i-1.5)*.050; B('forearm_R',(x,w[1]-.212,.095),(.044,.040,.125),PAW); B('forearm_R',(x,w[1]-.165,.180),(.044,.120,.036),PAWL)
    B('mic',(a_+b_)/2+Rm@A3(0,.03,.024),(.014,.03,.01),'#b8202a',Rm); B('mic',a_-d_*.02,(.026,.04,.026),'#111113',Rm)

if BRK:
    g=np.random.default_rng(79)
    def decal(p,c,ax,sg,w,h,n): # skvrny, oděrky a chuchvalce vycpávky na plochách
        for _ in range(n):
            q=A3(*c); u,v=[i for i in range(3) if i!=ax]; q[u]+=g.uniform(-.5,.5)*w; q[v]+=g.uniform(-.5,.5)*h; z=np.full(3,.008); z[u]=g.uniform(.03,.10); z[v]=g.uniform(.02,.08); B(p,q,z,['#22160e','#2c1c12','#1a110b','#7a6240'][int(g.integers(0,4))])
    for p,c,s_,k in [('arm_R',(.49,1.34,0),(.215,.325,.235),2),('arm_L',(-.49,1.34,0),(.215,.325,.235),2),('forearm_R',(.49,.965,0),(.195,.235,.215),2),('forearm_L',(-.49,.965,0),(.195,.235,.215),2),('leg_L',(-.175,.605,0),(.25,.335,.29),3),('leg_R',(.175,.605,0),(.25,.335,.29),3),('shin_L',(-.175,.265,0),(.23,.175,.27),2),('shin_R',(.175,.265,0),(.23,.175,.27),2)]:
        for ax in (0,2):
            for sg in (1,-1): q=A3(*c); q[ax]+=sg*(s_[ax]/2+.002); o=[i for i in range(3) if i!=ax]; decal(p,q,ax,sg,s_[o[0]]-.1,s_[o[1]]-.08,k)
    decal('chest',(0,1.25,-.262),2,-1,.6,.6,9); decal('head',(0,1.98,-.316),2,-1,.5,.4,7); decal('head',(.343,1.98,0),0,1,.3,.4,5); decal('head',(-.343,1.98,0),0,-1,.3,.4,5); decal('shin_L',(-.18,.14,.08),1,1,.22,.36,4); decal('shin_R',(.18,.14,.08),1,1,.22,.36,4)
    B('leg_L',(-.185,.64,.146),(.13,.20,.014),'#0c0806'); bone('leg_L',(-.185,.74,.148),(-.185,.54,.148),.036); [B('leg_L',(-.185+.07*a,.64,.150),(.020,.20,.018),'#2a1a10') for a in (1,-1)]   # díra ve stehně
    el_=el(-1); [cable('arm_L',[el_+A3(-.05+.03*k,.02,.04),el_+A3(-.07+.045*k,-.10,.09),el_+A3(-.09+.055*k,-.20-.03*(k%2),.04)],.017,CAB[k]) for k in range(5)]; bone('arm_L',el_,el_-[0,.17,0],.036)
    P['arm_L'].o.p+=part('EL').o.p
    x=.262; joint('head',(x,2.268,-.02),.11); bone('head',(x,2.27,-.02),(x+.02,2.40,-.03),.026); cable('head',[(x,2.29,0),(x+.06,2.36,.03),(x+.10,2.31,.07)],.015,CAB[0]); cable('head',[(x-.03,2.29,0),(x-.06,2.38,.03),(x-.02,2.43,.07)],.015,CAB[2])
    suit('hips',(0,.80,0),(.60,.22,.42))
TREE=[('hips',None,(0,.84,0)),('leg_L',None,hp(-1)),('shin_L','leg_L',kn(-1)),('leg_R',None,hp(1)),('shin_R','leg_R',kn(1)),('chest',None,(0,.86,0)),('arm_L','chest',sh(-1)),('forearm_L','arm_L',el(-1)),('arm_R','chest',sh(1)),('forearm_R','arm_R',el(1)),('mic','forearm_R',tuple(wr(1)-A3(0,.15,-.12))),('head','chest',(0,1.66,0)),('jaw','head',(0,1.72,.12)),('ear_L','head',sL),('ear_R','head',sR),('hat','head',(0,2.262,.02))]
if not OLD79: TREE=[t for t in TREE if t[0] not in ('mic','hat')]
POSE={'arm_L':rot((0,0,1),-.10),'arm_R':rot((0,0,1),.10),'forearm_L':rot((1,0,0),-.12),'forearm_R':rot((1,0,0),-.12)}
if KIND=='game':
    POSE={}; h=lambda n:{'leg_L':'legR1','shin_L':'legR2','leg_R':'legL1','shin_R':'legL2','arm_L':'armR1','forearm_L':'armR2','arm_R':'armL1','forearm_R':'armL2','ear_L':'ear','ear_R':'ear2'}.get(n,n)
    P={h(n):v for n,v in P.items()}; TREE=[(h(n),h(p) if p else ('hips' if n!='hips' else None),{'hips':(0,.80,0),'chest':(0,.85,0)}.get(n,v)) for n,p,v in TREE]+[('armR3','armR2',wr(-1)),('armL3','armL2',wr(1)),('VoxEye','head',(-.147,2.014,.319)),('VoxEye2','head',(.147,2.014,.319))]
if BRK: # stejné uzly jako původní old_voxie.glb: kouká do −Z, sedí, nohy natažené dopředu
    from math import pi
    M0=np.diag([-1.,1.,-1.]); LG=rot((1,0,0),pi/2); I_=np.eye(3); e_=lambda x,y,z:rot((0,1,0),y)@rot((1,0,0),x)@rot((0,0,1),z)
    SP=[('hips',None,[('hips',I_)],(0,.80,0),(0,.20,0),I_),('legL','hips',[('leg_R',I_),('shin_R',I_)],hp(1),(-.175,-.04,-.04),e_(0,-.25,0)),('legR','hips',[('leg_L',I_),('shin_L',I_)],hp(-1),(.175,-.04,-.04),e_(0,.25,0)),
     ('chest','hips',[('chest',I_)],(0,.86,0),(0,.13,.04),e_(-.38,.05,.10)),('armL','chest',[('arm_R',I_),('forearm_R',I_)],sh(1),(-.49,.66,0),e_(.2,0,-.15)),('armR','chest',[('arm_L',I_)],sh(-1),(.49,.66,0),e_(-.1,0,.35)),
     ('BowTie','chest',[('BowTie',I_)],(0,1.50,.31),(.03,.63,-.31),e_(0,0,-.42)),('Tag','chest',[('Tag',I_)],(0,1.02,.27),(-.12,.52,-.262),e_(0,0,.22)),('head','chest',[('head',I_),('hat',I_)],(0,1.66,0),(0,.80,.01),e_(.45,.2,.42)),('jaw','head',[('jaw',I_)],(0,1.72,.12),(0,.06,-.12),e_(-.26,0,-.07)),
     ('earR','head',[('ear_L',I_)],sL,(.255,.60,.02),e_(0,0,-.22)),('LostEar',None,[('ear_R',I_)],(.262,2.37,-.02),(-.70,.06,-.60),e_(pi/2,0,.7)),('LostForearm',None,[('forearm_L',I_)],(-.49,.93,0),(.80,.12,-.45),e_(pi/2,.9,0))]
    Q={}; G={}; TREE=[]; RQ=[]
    for n,par,src,pv,tr,R in SP:
        G[n]=(G[par] if par else np.zeros(3))+A3(*tr); W=(LG if n.startswith('leg') else I_)@M0; o=PP(); [o.o.p.extend([((V-A3(*pv))@W.T+G[n],F,N@W.T,U,C*(A3(.80,.76,.72) if m['name']=='cloth' else 1),m) for V,F,N,U,C,m in part(s_).o.p]) for s_,_ in src]; Q[n]=o; TREE.append((n,par,tuple(G[n])))
        w=np.sqrt(max(0,1+np.trace(R)))/2; RQ.append([(R[2,1]-R[1,2])/4/w,(R[0,2]-R[2,0])/4/w,(R[1,0]-R[0,1])/4/w,w])
    P=Q; POSE={}
if KIND=='endo':
    P.clear(); POSE={}; TREE=[('endo',None,(0,0,0))]; E='endo'; v=lambda *a:A3(*a); IR='#6d7078'; g=np.random.default_rng(80)
    bone(E,v(0,.80,0),v(.02,1.60,-.02),.075); [B(E,(.012*np.sin(k),.90+.055*k,-.045),(.13,.036,.11),STL if k%2 else DKM,m=ME) for k in range(13)]   # páteř
    for k in range(5):                                                                                                                             # žebra (dvě urvaná)
        y=1.02+.105*k; w=.25+.025*k
        for e in (1,-1):
            if (k,e)==(3,1): continue
            q=[v(0,y,-.05),v(e*w,y+.01,-.03),v(e*(w+.02),y-.01,.13)]+([] if (k,e)==(1,-1) else [v(e*.09,y-.03,.23)])
            for a,b in zip(q[:-1],q[1:]): seg(E,a,b,.028,IR if k%2 else '#565860',ME,1.,.05)
    seg(E,(0,1.00,.23),(0,1.44,.23),.06,'#565860',ME,1.,.03); B(E,(.02,1.24,.07),(.24,.20,.13),RUS,rot((0,0,1),.12),m=ME); B(E,(.03,1.24,.14),(.15,.10,.02),'#1f3a24',rot((0,0,1),.12))
    for y in (1.02,1.20,1.38):
        for e in (1,-1): lock(E,(e*.13,y,.20),0,.13,.030)
    seg(E,(-.44,1.52,0),(.44,1.50,0),.07,IR,ME); B(E,(0,.82,0),(.46,.09,.20),DKM,m=ME); B(E,(0,.88,-.02),(.30,.05,.14),STL,m=ME)
    def limb(a,b,c,w): joint(E,a,.17); bone(E,a,b,w); joint(E,b,.18); (bone(E,b,c,w*.94),joint(E,c,.14)) if c is not None else None
    def hand(c,d,n=4):
        c=A3(*c); d=A3(*d)/np.linalg.norm(d); x=np.cross(d,(0,0,1)); x/=np.linalg.norm(x); B(E,c+d*.07,(.15,.12,.05),STL,np.stack([x,d,np.cross(x,d)],1),m=ME)
        for k in range(n): a=c+d*.13+x*(-.06+.04*k); b=a+d*.07+[0,0,.015]; seg(E,a,b,.024,IR,ME); seg(E,b,b+d*.04+[0,0,-.045],.020,DKM,ME)
    limb((-.46,1.51,0),(-.78,1.30,-.02),(-.92,1.62,-.03),.048); hand((-.92,1.65,-.03),(-.25,1,0))
    limb((.46,1.50,0),(.66,1.16,-.02),None,.048); [cable(E,[(.66,1.14,0),(.67+.02*k,1.05,.04),(.64+.045*k,.97-.02*(k%2),-.05)],.016,CAB[k]) for k in range(5)]
    bone(E,(.98,.92,-.05),(1.12,.62,-.05),.045); joint(E,(.98,.92,-.05),.15); hand((1.13,.60,-.05),(.3,-1,0),3)                                    # urvané předloktí
    limb((-.17,.80,0),(-.27,.40,.02),(-.24,.02,-.02),.056); limb((.17,.80,0),(.42,.46,.06),(.20,.12,-.02),.056)
    for c,d in (((-.24,-.02,.02),(-.3,-.25,1)),((.18,.08,.02),(.6,-.3,.6))):
        c=A3(*c); d=A3(*d)/np.linalg.norm(d); x=np.cross(d,(0,1,0)); x/=np.linalg.norm(x); B(E,c+d*.10,(.17,.30,.045),STL,np.stack([x,d,np.cross(x,d)],1),m=ME); [seg(E,c+d*.25+x*t,c+d*.35+x*t,.035,DKM,ME) for t in (-.055,0,.055)]
    H=rot((0,0,1),.42)@rot((0,1,0),.55); O=v(.02,1.66,-.01); W=lambda x,y,z:O+H@A3(x,y,z); b=lambda c,s_,col,m=ME,RR=np.eye(3):B(E,W(*c),s_,col,H@RR,m=m)                     # lebka převrácená na stranu
    for e in (1,-1):
        for z in (-.20,.20): b((e*.24,.34,z),(.045,.44,.045),IR)
        for y in (.13,.55): b((e*.24,y,0),(.045,.045,.40),IR)
        b((e*.25,.34,0),(.02,.30,.10),DKM); b((e*.23,.66,0),(.05,.18,.04),DKM); b((e*.23,.76,0),(.12,.05,.05),IR)
    for y,z in ((.55,.20),(.55,-.20),(.13,.20),(.13,-.20)): b((0,y,z),(.52,.045,.045),IR)
    b((0,.34,-.05),(.36,.34,.24),'#1c1c20'); b((0,.55,0),(.30,.03,.34),STL); b((0,.34,.10),(.10,.36,.10),STL); b((0,.46,.215),(.44,.05,.04),STL)
    for e in (1,-1):
        for k in range(8): a=k*np.pi/4; b((e*.135+.078*np.cos(a),.36+.078*np.sin(a),.205),(.030,.062,.05),STL if k%2 else DKM,ME,rot((0,0,1),a))
    b((.135,.36,.17),(.105,.105,.08),'#b9b09a',CL); b((.135,.352,.213),(.050,.050,.012),'#141012',CL)                                             # zhaslé oko
    cable(E,[W(-.135,.36,.18),W(-.15,.32,.30),W(-.20,.18,.31)],.016,CAB[0]); cable(E,[W(-.12,.36,.18),W(-.10,.30,.29),W(-.12,.20,.33)],.014,CAB[2])
    b((0,.20,.27),(.34,.05,.18),STL); J_=rot((1,0,0),.42)@rot((0,0,1),.10); b((0,.02,.20),(.36,.045,.24),DKM,ME,J_)
    for k in range(7):
        x=-.14+.0467*k
        if k!=2: b((x,.155,.345),(.036,.055,.03),'#a89a74',CL)
        if k!=5: b((x,.025,.305),(.034,.05,.03),'#a89a74',CL,J_)
    for i in range(12): a=g.uniform(-.2,.2); y=g.uniform(1.0,1.4); cable(E,[(a,y,.02),(a+g.uniform(-.12,.12),y-.06,.16),(a+g.uniform(-.2,.2),y-g.uniform(.05,.2),g.uniform(.12,.26))],.015,CAB[i%5])
    for i in range(6): x=-.18+.07*i; cable(E,[(x,.98,.06),(x*1.2,.86,.15),(x*1.7,.70-.05*(i%3),-.03)],.016,CAB[(i*2)%5])
    for i in range(26): # ohořelé zbytky látky na kovu a v popelu kolem
        c=v(g.uniform(-.55,.55),g.uniform(.3,1.6),-.085); B(E,c,(g.uniform(.05,.16),g.uniform(.05,.14),.018),['#1a110b','#22160e','#0e0a08'][i%3],rot((0,0,1),g.uniform(0,3)))
    for c,s_ in (((-.15,1.46,.20),(.20,.12,.03)),((.30,1.50,.045),(.18,.12,.02)),((-.22,.62,.05),(.10,.16,.02)),((.29,.62,.09),(.10,.14,.02)),((-.62,1.41,.04),(.14,.10,.02))): B(E,c,s_,'#2c1c12',rot((0,0,1),g.uniform(-.6,.6)))
    ash=[(0,1.1,.95),(-.2,.6,.6),(.2,1.6,.62),(.5,1.0,.5)]
    for x,y,r_ in ash:
        for k in range(4): B(E,(x,y,-.108+.0015*k),(r_*1.7,r_*.70,.003),'#0b0908',rot((0,0,1),k*np.pi/4+x))
    M=rot((1,0,0),-np.pi/2); lift=.112   # položit na záda
    part(E).o.p=[(V@M.T+[0,lift,1.0],F,N@M.T,U,C*(1 if m['name']=='cloth' else A3(.50,.46,.43)),m) for V,F,N,U,C,m in part(E).o.p]
if KIND=='game': TREE=[('Node',None,(0,0,0))]+[(n,p or 'Node',v) for n,p,v in TREE]
if BRN: # ===== BURNT VOXIE: Voxie 1997 po požáru =====
    g=np.random.default_rng(97); EMB=mt('ember',0,.6,[1.,.20,.015]); EMC='#1c0500'; BX={'chest':((0,1.23,0),(.76,.80,.50)),'head':((0,1.975,0),(.68,.57,.62)),'jaw':((0,1.65,.47),(.29,.07,.1)),'ear_R':((.262,2.36,0),(.18,.15,.2)),'arm_L':((-.49,1.34,0),(.215,.325,.235)),'arm_R':((.49,1.34,0),(.215,.325,.235)),'forearm_R':((.49,1.035,0),(.195,.13,.215)),'leg_L':((-.175,.605,0),(.25,.335,.29)),'leg_R':((.175,.605,0),(.25,.335,.29)),'shin_L':((-.175,.265,0),(.23,.175,.27))}; EM2=mt('ember_dim',0,.7,[.38,.035,.0])
    for n in ('chest','head','jaw','forearm_L','forearm_R','shin_R','ear_L','ear_R'): P[n]=PP()
    def crack(p,c,ax,sg,L,n=5,br=.35): # žhavá prasklina ve spečené látce
        q=A3(*c); u,v=[i for i in range(3) if i!=ax]; a=g.uniform(0,6.28)
        lo,hi=A3(*BX[p][0])-A3(*BX[p][1])/2+.018,A3(*BX[p][0])+A3(*BX[p][1])/2-.018; ins=lambda w:all(lo[i]<=w[i]<=hi[i] for i in (u,v))
        for k in range(n):
            for _ in range(12):
                d=np.zeros(3); d[u]=np.cos(a); d[v]=np.sin(a); e=q+d*L/n
                if ins(e): break
                a+=.6
            else: break
            z=np.zeros(3); z[ax]=sg*.0035
            seg(p,q-z*.4,e-z*.4,.026-.002*k,'#0b0705',CL,1.,.010); seg(p,q+z,e+z,.0085-.001*k,EMC,EMB if k<n*.6 else EM2,1.,.006)
            if g.uniform()<br: b=a+g.choice([-1,1])*g.uniform(.8,1.3); w=np.zeros(3); w[u]=np.cos(b); w[v]=np.sin(b); w=w*(1. if ins(q+w*L*.28) else .25); seg(p,q-z*.4,q+w*L*.28-z*.4,.018,'#0b0705',CL,1.,.010); seg(p,q+z,q+w*L*.24+z,.005,EMC,EM2,1.,.006)
            q=e; a+=g.uniform(-.75,.75)
    def scorch(p,c,s,k=5): # spálené desky a popel na všech stranách kvádru
        for ax in range(3):
            for sg in (1,-1):
                if ax==1 and sg<0: continue
                u,v=[i for i in range(3) if i!=ax]
                for i in range(k):
                    z=np.full(3,.007); z[u]=g.uniform(.12,.42)*s[u]; z[v]=g.uniform(.10,.34)*s[v]; q=A3(*c); q[ax]+=sg*(s[ax]/2+.0025+.0006*i)
                    for w in (u,v): q[w]+=g.uniform(-1,1)*max(0,s[w]/2-z[w]/2-.015)
                    B(p,q,z,['#120c08','#1b120c','#251910','#120c08','#4c4540'][i%5])
    def peel(p,c,n,s=.09,cols=('#33211a','#4a2f1c')): # loupající se cár: článkovaný plát ohnutý od těla
        n=A3(*n)/np.linalg.norm(n); q=A3(*c); up=A3(0,-1,0) if abs(n[1])<.8 else A3(1,0,0); w=s*g.uniform(.7,1.2); t=0
        for k in range(4):
            d=np.cos(t)*up+np.sin(t)*n; x=np.cross(d,n); x/=np.linalg.norm(x); m=np.cross(x,d); B(p,q+d*s*.17,(w*(1-.13*k),s*.38,.010),cols[k%2],np.stack([x,d,m],1)); B(p,q+d*s*.17-m*.006,(w*(1-.13*k)*.94,s*.37,.006),'#0c0806',np.stack([x,d,m],1)); q=q+d*s*.34; t+=.42
    def drip(p,c,L,w=.024,col=None): # roztavený plast
        c=A3(*c); B(p,c-[0,L/2,0],(w,L,w*.8),col or YD); B(p,c-[0,L+w*.3,0],(w*1.35,w*1.2,w*1.1),col or YD)
    # hrudník: propálená skořepina, uvnitř páteř, žebra, zámky a kabely
    shell('chest',(0,1.23,0),(.76,.80,.50),[((-.10,-.14,.25),(.25,.235,.10)),((.13,-.30,.25),(.14,.11,.10)),((-.30,.10,.25),(.10,.14,.10)),((-.38,.02,.06),(.06,.24,.13)),((-.30,.38,-.02),(.10,.06,.15)),((.38,-.22,-.05),(.06,.12,.10)),((.12,.10,-.25),(.17,.16,.06)),((-.20,-.28,-.25),(.12,.10,.06))],base=Y,cream=((.02,-.06,.25),(.27,.29,.05)),cc=CM,mold=.50,sd=9)
    B('chest',(0,1.20,-.13),(.60,.62,.04),'#070504'); [B('chest',(.006*np.sin(k),.90+.052*k,-.03),(.12,.036,.10),STL if k%2 else DKM,m=ME) for k in range(14)]
    for k in range(4):
        y=1.00+.115*k
        for e in (1,-1):
            q=[(0,y,-.03),(e*.27,y+.01,-.02),(e*.29,y-.01,.12)]+([(e*.12,y-.02,.20)] if k>1 else [])
            for a,b in zip(q[:-1],q[1:]): seg('chest',a,b,.024,'#6d7078' if k%2 else '#565860',ME,1.,.045)
    for y,e in ((1.00,-1),(1.15,-1),(1.28,-1),(1.02,1)): LK_('chest',(.13*e,y,.13),0,.18,.034)
    B('chest',(-.05,1.13,.03),(.20,.16,.12),RUS,rot((0,0,1),.1),m=ME); B('chest',(-.05,1.13,.095),(.13,.09,.02),'#1f3a24',rot((0,0,1),.1))
    for i in range(12): a=g.uniform(-.28,.12); cable('chest',[(a,1.02+.03*i,.02),(a+g.uniform(-.1,.1),1.0+.026*i,.17),(a+g.uniform(-.12,.12),.93+.02*i+g.uniform(-.05,.05),.235)],.015,CAB[i%5])
    for i in range(8): x=-.30+.062*i; cable('chest',[(x,.97,.17),(x*1.04,.90,.29),(x*1.08+.01,.70-.055*(i*2%3),.285)],.016,CAB[(i*2)%5])
    for c,ax,sg,L in (((.22,1.42,.252),2,1,.30),((.26,1.12,.252),2,1,.24),((-.20,1.56,.252),2,1,.22),((.382,1.42,.05),0,1,.34),((.382,1.18,.12),0,1,.22),((-.382,1.48,.02),0,-1,.26),((-.10,1.48,-.252),2,-1,.34),((.24,1.10,-.252),2,-1,.30),((-.28,1.22,-.252),2,-1,.26),((.10,1.632,.05),1,1,.32)): crack('chest',c,ax,sg,L)
    for c,n in (((.30,1.33,.255),(0,0,1)),((.18,1.24,.255),(-.3,0,1)),((-.33,1.52,.255),(-.2,0,1)),((.385,1.30,-.12),(1,0,0)),((-.385,1.36,.15),(-1,0,0)),((-.385,1.40,-.14),(-1,0,0)),((.30,1.40,-.255),(0,0,-1)),((-.05,1.10,-.255),(0,0,-1)),((-.30,1.45,-.255),(0,0,-1))): peel('chest',c,n,g.uniform(.08,.12))
    for x,L in ((-.33,.07),(.31,.10),(.24,.05),(.355,.06),(-.36,.11)): drip('chest',(x,.845,.215),L)
    B('chest',(.10,1.30,.262),(.060,.060,.020),BK); B('chest',(.10,1.30,.274),(.040,.040,.010),'#1a1614')
    [B('chest',(0,1.62+.028*k,0),(.15,.018,.15) if k%2 else (.10,.026,.10),STL if k%2 else DKM,m=ME) for k in range(5)]; cable('chest',[(.10,1.60,.02),(.14,1.67,.05),(.09,1.72,.03)],.016,CAB[0]); cable('chest',[(-.10,1.60,.02),(-.16,1.66,.06),(-.13,1.58,.13)],.016,CAB[2])
    Rb=rot((0,0,1),-.30); suit('chest',(.125,1.488,.322),(.165,.140,.065),Rb,RED,RL,RD2,.012); suit('chest',(0,1.510,.330),(.060,.082,.070),Rb,RD2,RED,RD2,.010); [B('chest',(-.06-.030*k,1.525-.012*k*k,.325),(.034,.09-.022*k,.04),RD2 if k else RED,Rb) for k in range(3)]; drip('chest',(.17,1.42,.330),.06,.022,RD2); drip('chest',(.10,1.43,.335),.035,.020,RED)   # ohořelý motýlek
    # hlava
    fz=.31; shell('head',(0,1.975,0),(.68,.57,.62),[((-.165,.045,.31),(.090,.090,.06)),((-.27,-.07,.31),(.070,.12,.07)),((-.34,.05,.12),(.05,.14,.11)),((-.20,.28,.05),(.12,.06,.12)),((.155,.045,.31),(.078,.078,.06)),((.34,-.12,-.10),(.05,.09,.10)),((.08,.05,-.31),(.13,.12,.05))],base=Y,mold=.50,sd=12); B('head',(0,1.97,-.03),(.54,.44,.40),'#070504')
    for e in (1,-1): B('head',(.155*e,2.02,.20),(.12,.12,.08),DKM,m=ME)
    for y in (1.82,1.90,1.98,2.06): seg('head',(-.315,y,.0),(-.315,y+.01,.20),.018,'#6d7078',ME)
    joint('head',(-.155,2.02,.235),.05,2); [B('head',(-.155+.062*np.cos(a),2.02+.062*np.sin(a),.262),(.026,.050,.05),STL if k%2 else DKM,rot((0,0,1),a),ME) for k,a in enumerate(np.arange(8)*np.pi/4)]
    B('eye_red',(-.155,2.02,.288),(.074,.074,.022),'#ff2010',m=mt('vc_red',0,.4,[1,.06,.02])); B('eye_red',(-.155,2.02,.302),(.028,.028,.008),'#ffd0b0',m=mt('vc_redc',0,.4,[1,.6,.4]))
    joint('head',(.155,2.02,.235),.05,2); hg=[(.155,2.02,.26),(.165,2.00,.36),(.185,1.92,.40),(.195,1.80,.415)]; [seg('head',a,b,.016,CAB[0]) for a,b in zip(hg[:-1],hg[1:])]; cable('head',[(.14,2.01,.26),(.135,1.98,.35),(.12,1.94,.36)],.013,CAB[2])
    Rq=rot((1,0,0),.35)@rot((0,1,0),-.25); W=lambda x,y,z:A3(.197,1.735,.425)+Rq@A3(x,y,z); B('head',W(0,0,0),(.120,.120,.060),'#b8ab90',Rq); B('head',W(0,0,.032),(.086,.086,.012),'#0c1a10',Rq); B('head',W(0,0,.038),(.066,.066,.010),'#245a2c',Rq); B('head',W(0,0,.044),(.026,.026,.008),'#7a9a7a',Rq); B('head',W(0,.062,-.01),(.05,.03,.04),DKM,Rq,ME)   # visící oko
    B('head',(.155,2.125,fz+.012),(.19,.032,.034),YL,rot((0,0,1),-.18)); B('head',(-.150,2.150,fz+.006),(.170,.032,.018),SEAM,rot((0,0,1),-.30))
    suit('head',(.035,1.868,fz+.075),(.31,.175,.19),base=CM,lt=CML,dk=CMD,e=.014); B('head',(-.150,1.868,fz+.050),(.070,.120,.120),DKM,m=ME); [seg('head',(-.180,1.82+.035*k,fz-.02),(-.170,1.82+.035*k,fz+.13),.014,'#6d7078',ME) for k in range(4)]; scorch('head',(.035,1.868,fz+.075),(.31,.175,.19),2)
    B('head',(0,1.945,fz+.170),(.125,.066,.060),'#0c0807'); drip('head',(.035,1.915,fz+.185),.035,.020,'#0c0807'); B('head',(0,1.850,fz+.171),(.010,.105,.006),SEAM); drip('head',(.165,1.785,fz+.150),.05,.022,CMD)
    for x in np.linspace(-.170,.170,8):
        if abs(x+.073)>.01 and abs(x-.121)>.01: h=g.uniform(.055,.080); B('head',(x,1.785-h/2,fz+.140),(.034,h,.030),lin(WH)*g.uniform(.55,1.05),rot((0,0,1),g.uniform(-.10,.10)),WT)
    B('head',(0,1.755,.16),(.34,.09,.22),'#120706')
    for e in (1,-1): B('head',(.346*e,1.79,0),(.016,.10,.34),'#4e4c50',m=ME); LK_('head',(.362*e,1.80,0),2,.25,.028); joint('head',(.342*e,1.715,.12),.05)
    for c,ax,sg,L in (((.22,2.20,.312),2,1,.20),((-.02,2.22,.312),2,1,.22),((.30,1.90,.312),2,1,.16),((.342,2.08,.10),0,1,.32),((-.342,2.10,-.14),0,-1,.26),((-.18,1.88,-.312),2,-1,.26),((.24,2.14,-.312),2,-1,.24),((.10,2.262,.10),1,1,.30)): crack('head',c,ax,sg,L)
    for c,n in (((.05,2.18,.315),(0,0,1)),((.29,1.98,.315),(.2,0,1)),((.345,2.20,-.10),(1,0,0)),((.345,1.98,.20),(1,0,0)),((-.345,2.22,.05),(-1,0,0)),((-.22,2.12,-.315),(0,0,-1)),((.26,1.96,-.315),(0,0,-1))): peel('head',c,n,g.uniform(.08,.11))
    # čelist visí na kabelu
    suit('jaw',(0,1.655,.29),(.42,.085,.34),e=.012,lt=Y); B('jaw',(0,1.702,.26),(.33,.012,.22),'#2a1210'); suit('jaw',(0,1.650,.468),(.30,.070,.030),base=CM,lt=CML,dk=CMD,e=.006); scorch('jaw',(0,1.655,.29),(.42,.085,.34),3); crack('jaw',(.10,1.655,.486),2,1,.12,3)
    for x in np.linspace(-.165,.165,7):
        if abs(x-.055)>.01: h=g.uniform(.045,.065); B('jaw',(x,1.695+h/2,.440),(.034,h,.028),lin(WH)*g.uniform(.55,1.05),rot((0,0,1),g.uniform(-.10,.10)),WT)
    for e in (1,-1): seg('jaw',(.19*e,1.66,.20),(.33*e,1.715,.12),.030,STL,ME)
    cable('jaw',[(-.17,1.70,.22),(-.24,1.76,.26),(-.22,1.83,.25)],.015,CAB[0]); [drip('jaw',(x,1.618,.40),L,.020) for x,L in ((-.12,.05),(.15,.08),(.04,.03))]
    # uši: levé (−x) urvané, pravé ohořelé a natavené
    x=.262; joint('ear_R',(x,2.268,-.02),.11); suit('ear_R',(x,2.360,-.02),(.180,.150,.115),e=.016); suit('ear_R',(x,2.350,.038),(.100,.085,.016),base=PK,lt=PK,dk=PKD,e=.005); [B('ear_R',(x-.07+.045*k,2.435+.012*(k%2),-.02),(.040,.03+.02*(k%2),.10),YD) for k in range(3)]; scorch('ear_R',(x,2.360,-.02),(.180,.150,.115),2); crack('ear_R',(x+.05,2.36,.040),2,1,.10,3)
    joint('head',(-x,2.268,-.02),.11); bone('head',(-x,2.27,-.02),(-x-.02,2.39,-.03),.026); cable('head',[(-x,2.29,0),(-x-.06,2.36,.03),(-x-.10,2.31,.07)],.015,CAB[0]); cable('head',[(-x+.03,2.29,0),(-x+.06,2.38,.03),(-x+.02,2.43,.07)],.015,CAB[1])
    # ruka se svíčkou (−x): holý endoskelet, pravá (+x): zbytek kostýmu na předloktí
    def ehand(f,w,e):
        joint(f,w+[0,.02,0],.13); B(f,w-[0,.06,0],(.15,.11,.10),DKM,m=ME); B(f,w-[0,.06,-.03],(.11,.08,.06),STL,m=ME)
        for i in range(4):
            q=w+[(i-1.5)*.042,-.115,.01]; b=q+[0,-.075,.022]; seg(f,q,b,.024,'#6d7078',ME); B(f,b,(.034,.026,.034),'#c09a48',m=ME); seg(f,b,b+[0,-.065,.040],.021,STL,ME); seg(f,b+[0,-.065,.040],b+[0,-.105,.055],.016,'#1a1a1c',ME,.4)
        q=w+[-.085*e,-.05,.03]; seg(f,q,q+[-.045*e,-.06,.03],.024,'#6d7078',ME); seg(f,q+[-.045*e,-.06,.03],q+[-.03*e,-.12,.05],.019,STL,ME)
    w=wr(-1); joint('forearm_L',el(-1),.19); bone('forearm_L',el(-1)-[0,.04,0],w,.050); ehand('wrist',w,-1); LK_('forearm_L',el(-1)-[0,.17,-.075],1,.13,.022); cable('forearm_L',[el(-1)+A3(.04,.02,.05),el(-1)+A3(.09,-.08,.08),el(-1)+A3(.06,-.20,.07)],.015,CAB[2])
    c=w+A3(-.06,.13,.11); seg('candle_bracket',w+[-.01,.13,.02],c,.022,'#6d7078',ME); B('candle_holder',c,(.085,.018,.085),RUS,m=ME); B('candle_holder',c+[0,.055,0],(.046,.10,.046),'#c8b890'); drip('candle_holder',c+[.024,.095,.008],.06,.012,'#c8b890'); seg('candle_holder',c+[0,.10,0],c+[0,.125,0],.006,'#0c0806')
    FLP=c+[0,.155,0]; B('flame',FLP,(.026,.036,.026),'#ffb030',rot((0,1,0),.78),mt('flame',0,1,[1,.55,.08])); B('flame',FLP+[0,.025,0],(.014,.022,.014),'#ffe8a0',rot((0,1,0),.78),mt('flame2',0,1,[1,.85,.4]))
    w=wr(1); joint('forearm_R',el(1),.19); bone('forearm_R',el(1)-[0,.04,0],w,.050); ehand('wrist_L',w,1); shell('forearm_R',(.49,1.035,0),(.195,.13,.215),[((0,-.05,.10),(.05,.05,.05)),((.10,-.06,0),(.04,.04,.06)),((-.08,-.06,-.10),(.04,.05,.04))],base=YD,mold=.55,sd=4); [drip('forearm_R',(.49+dx,.985,dz),L,.020) for dx,dz,L in ((-.07,.09,.05),(.08,.02,.07),(.03,-.09,.04))]; crack('forearm_R',(.49,1.06,.110),2,1,.12,3)
    x=.175; joint('shin_R',kn(1),.20); bone('shin_R',kn(1)-[0,.04,0],(x,.10,0),.058); joint('shin_R',(x,.155,0),.18); shell('shin_R',(x,.315,0),(.23,.085,.27),[((-.05,-.03,.13),(.05,.03,.05)),((.115,-.03,.03),(.04,.03,.06))],base=YD,mold=.55,sd=6); LK_('shin_R',(x,.225,.085),1,.12,.022); [drip('shin_R',(x+dx,.280,dz),L,.020) for dx,dz,L in ((.08,.11,.05),(-.09,-.08,.07))]
    B('shin_R',(x,.075,.05),(.20,.07,.30),DKM,m=ME); [B('shin_R',(x+t,.055,.235),(.045,.07,.09),STL,m=ME) for t in (-.062,0,.062)]
    for p_,c,s_,n in (('arm_L',(-.49,1.34,0),(.215,.325,.235),3),('arm_R',(.49,1.34,0),(.215,.325,.235),3),('leg_L',(-.175,.605,0),(.25,.335,.29),4),('leg_R',(.175,.605,0),(.25,.335,.29),4),('shin_L',(-.175,.265,0),(.23,.175,.27),3),('hips',(0,.835,0),(.62,.075,.42),3)): scorch(p_,c,s_,n)
    for p_,c,ax,sg,L in (('arm_L',(-.50,1.40,.121),2,1,.18),('arm_L',(-.601,1.36,0),0,-1,.20),('arm_R',(.47,1.36,.121),2,1,.20),('arm_R',(.601,1.40,.02),0,1,.18),('leg_L',(-.20,.68,.149),2,1,.22),('leg_L',(-.304,.62,0),0,-1,.22),('leg_R',(.12,.66,.149),2,1,.20),('leg_R',(.304,.60,.03),0,1,.24),('shin_L',(-.20,.27,.138),2,1,.13),('leg_R',(.18,.62,-.149),2,-1,.22),('leg_L',(-.17,.60,-.149),2,-1,.20)): crack(p_,c,ax,sg,L)
    for p_,c,n in (('arm_L',(-.602,1.44,.04),(-1,0,0)),('arm_R',(.42,1.42,.124),(0,0,1)),('arm_R',(.602,1.30,-.05),(1,0,0)),('leg_L',(-.12,.72,.152),(0,0,1)),('leg_R',(.24,.60,.152),(0,0,1)),('leg_R',(.307,.72,-.06),(1,0,0)),('shin_L',(-.292,.30,.02),(-1,0,0))): peel(p_,c,n,.085)
    [drip('hips',(dx,.80,.19),L) for dx,L in ((-.25,.06),(.02,.08),(.27,.05))]
    def gator(p,c,ax,sg,w,h,m=.045,hot=.35): # popraskané dřevěné uhlí: destičky různé výšky, ve spárách žár
        q0=A3(*c); u,v=[i for i in range(3) if i!=ax]; nu,nv=max(2,round(w/m)),max(2,round(h/m)); z=np.full(3,.004); z[u]=w*.93; z[v]=h*.93; B(p,q0,z,'#080504')
        for i in range(nu):
            for j in range(nv):
                x,y=(i+.5)/nu-.5,(j+.5)/nv-.5
                if (2*x)**4+(2*y)**4>g.uniform(.55,1.5): continue
                t=g.uniform(.008,.022); z=np.full(3,t); z[u]=w/nu*g.uniform(.74,.90); z[v]=h/nv*g.uniform(.74,.90); q=q0.copy(); q[u]+=x*w; q[v]+=y*h; q[ax]+=sg*t/2; X=np.eye(3)[ax]
                B(p,q,z,lin(['#0d0a09','#14100e','#0a0807','#1a1512','#2b2725'][int(g.integers(0,5))])*g.uniform(.8,1.2),rot(X,g.uniform(-.09,.09)),CL,.86 if ax==1 else 1.)
                if g.uniform()<hot and x*x+y*y<.13:
                    z=np.full(3,.005); z[u]=w/nu*.92; z[v]=h/nv*.10; q=q0.copy(); q[u]+=x*w; q[v]+=(y+.5/nv)*h if j<nv-1 else y*h; q[ax]+=sg*.004; B(p,q,z,EMC,m=EMB if g.uniform()<.5 else EM2)
                    z=np.full(3,.005); z[v]=h/nv*.92; z[u]=w/nu*.10; q=q0.copy(); q[v]+=y*h; q[u]+=(x+.5/nu)*w if i<nu-1 else x*w; q[ax]+=sg*.004; B(p,q,z,EMC,m=EMB if g.uniform()<.4 else EM2)
    gator('head',(.135,1.845,.482),2,1,.105,.115,.032,.5); gator('head',(.191,1.87,.38),0,1,.15,.15,.036); gator('jaw',(-.09,1.652,.484),2,1,.10,.06,.028,.5); gator('jaw',(.211,1.655,.30),0,1,.22,.07,.036)
    for p_,c,ax,sg,w,h_ in (('head',(-.02,2.17,.313),2,1,.26,.13),('head',(.345,2.02,-.02),0,1,.28,.30),('head',(-.18,2.263,-.12),1,1,.24,.26),('head',(.22,1.84,-.313),2,-1,.18,.16),('head',(-.24,2.10,-.313),2,-1,.14,.28),('head',(.17,2.263,.12),1,1,.22,.28),
        ('chest',(.10,1.40,.254),2,1,.30,.16),('chest',(.31,1.00,.254),2,1,.13,.26),('chest',(.383,1.36,-.06),0,1,.28,.30),('chest',(-.383,1.52,.02),0,-1,.30,.16),('chest',(-.22,1.24,-.253),2,-1,.26,.34),('chest',(.26,1.00,-.253),2,-1,.22,.22),('chest',(.18,1.633,-.05),1,1,.32,.30),('chest',(-.20,1.633,.08),1,1,.26,.26),
        ('arm_L',(-.49,1.42,.121),2,1,.17,.12),('arm_L',(-.601,1.30,0),0,-1,.17,.18),('arm_R',(.53,1.25,.121),2,1,.13,.15),('arm_R',(.601,1.42,0),0,1,.17,.12),('leg_L',(-.22,.52,.149),2,1,.14,.13),('leg_L',(-.304,.68,.02),0,-1,.20,.16),('leg_R',(.20,.70,.149),2,1,.17,.12),('leg_R',(.304,.52,-.03),0,1,.20,.13),('leg_L',(-.17,.70,-.149),2,-1,.18,.13),('leg_R',(.17,.50,-.149),2,-1,.18,.12),('shin_L',(-.16,.30,-.139),2,-1,.16,.10),('shin_L',(-.14,.29,.139),2,1,.11,.09)): gator(p_,c,ax,sg,w,h_)
    for i in range(46): # popel nasypaný na vodorovných plochách
        p_,x0,x1,y,z0,z1=[('head',-.30,.30,2.266,-.27,.27),('chest',-.34,.34,1.637,-.21,.21),('head',-.10,.17,1.958,.32,.46),('shin_L',-.27,-.08,.158,.12,.24)][[0,0,1,1,1,0,2,3][i%8]]; w=g.uniform(.015,.06); B(p_,(g.uniform(x0,x1),y+g.uniform(0,.004),g.uniform(z0,z1)),(w,.007,w*g.uniform(.6,1.3)),['#4a4643','#5c5753','#37332f'][i%3],rot((0,1,0),g.uniform(0,3)))
    for n in list(P): # saze: nepravidelné ztmavnutí látky, spodní okraje dočerna
        o=[]
        for V,F,N,U,C,m in P[n].o.p:
            if m['name']=='cloth': k=np.clip(.42+1.05*vn(V*5.5+3.7,21),.38,1.12)*np.clip(.62+.38*vn(V*17.,5)*1.6,.6,1.1); C=C*k[:,None]
            o.append((V,F,N,U,C,m))
        P[n].o.p=o
    def soot(n,k): part(n).o.p=[(V,F,N,U,C*(A3(k,k*.93,k*.88) if m['name']=='metal' else 1),m) for V,F,N,U,C,m in part(n).o.p]
    h={'leg_L':'leg_upper_R','shin_L':'leg_lower_R','leg_R':'leg_upper_L','shin_R':'leg_lower_L_exposed','arm_L':'arm_upper_R_stump','forearm_L':'elbow','arm_R':'arm_upper_L','forearm_R':'arm_lower_L_exposed','jaw':'jaw_hanging','ear_R':'ear_L'}
    P={h.get(n,n):v for n,v in P.items() if n!='ear_L'}; POSE={}; [soot(n,.62) for n in list(P)]
    TREE=[('Znicen_Voxie',None,(0,0,0)),('hips','Znicen_Voxie',(0,.80,0)),('leg_upper_R','hips',hp(-1)),('leg_lower_R','leg_upper_R',kn(-1)),('leg_upper_L','hips',hp(1)),('leg_lower_L_exposed','leg_upper_L',kn(1)),('chest','hips',(0,.85,0)),
     ('arm_upper_R_stump','chest',sh(-1)),('elbow','arm_upper_R_stump',el(-1)),('wrist','elbow',wr(-1)),('candle_bracket','elbow',wr(-1)+A3(0,.13,0)),('candle_holder','candle_bracket',FLP-[0,.155,0]),('flame','candle_holder',FLP-[0,.03,0]),
     ('arm_upper_L','chest',sh(1)),('arm_lower_L_exposed','arm_upper_L',el(1)),('wrist_L','arm_lower_L_exposed',wr(1)),('head','chest',(0,1.66,0)),('jaw_hanging','head',(0,1.72,.12)),('ear_L','head',sR),('eye_red','head',(-.155,2.02,.288))]
T={}; NT=[]
for n,par,v in TREE:
    v=np.array(v,float); Rp,tp=T[par] if par else (np.eye(3),np.zeros(3)); R=POSE.get(n,np.eye(3)); w=Rp@v+tp; RR=Rp@R; T[n]=(RR,w-RR@v); NT.append((n,par,tuple(w)))
    part(n).o.p=[(V@RR.T+T[n][1],F,N@RR.T,None,C,m) for V,F,N,_,C,m in part(n).o.p]
for n in P: P[n].o.p=[(V,F,N,U,np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055),m) for V,F,N,U,C,m in P[n].o.p]  # Godot bere barvy vrcholů jako sRGB
write(OUTF,P,NT,'BurntVoxie' if BRN else 'OldVoxieEndo' if KIND=='endo' else 'OldVoxie1979' if OLD79 else 'VoxieClassic',1.0)
if BRK: # doplnit natočení uzlů
    b=open(OUTF,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n]); [J['nodes'][i].__setitem__('rotation',[float(x) for x in q]) for i,q in enumerate(RQ)]; j=json.dumps(J).encode(); j+=b' '*(-len(j)%4); rest=b[20+n:]
    open(OUTF,'wb').write(struct.pack('<III',0x46546C67,2,20+len(j)+len(rest))+struct.pack('<II',len(j),0x4E4F534A)+j+rest)
