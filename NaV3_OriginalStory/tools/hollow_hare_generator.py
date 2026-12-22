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
OUTF=sys.argv[1] if len(sys.argv)>1 else 'hollow_hare.glb'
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
BONE='#b8aa80'; FL='#74201c'; FL2='#2c0a0a'; STL='#7d8088'; DKM='#2c2d32'; RUS='#6b3c1e'; BLD='#6a0606'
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


F0=.262
# ===== TRUP: hladký kvádr, záplaty jako originál, břicho rozpárané =====
shell('chest',(0,1.23,0),(.76,.80,.50),[((.02,-.14,.25),(.17,.17,.1)),((-.07,.02,.25),(.13,.09,.1)),((.10,-.33,.25),(.13,.10,.1)),((.38,.03,0),(.06,.12,.12)),((-.38,-.24,.05),(.06,.11,.10)),((.14,.02,-.25),(.10,.16,.06))],cream=((0,-.06,.25),(.23,.26,1)))
B('chest',(0,1.18,-.06),(.60,.64,.24),FL2,m=WT)
for i in range(6):
    y=1.40-.072*i; w=.215-.010*abs(i-1)
    for e in (1,-1):
        for k in range(4): u=(k+.5)/4; B('chest',(e*(.03+w*u),y-.03*(1-u)**2-.004,.155+.035*np.sin(np.pi*min(1,.25+u*.75))),(w/4*1.12,.034,.03),lin(BONE)*(.8+.2*u),rot((0,0,1),e*(.16-.1*u)),WT)
        B('chest',(e*(w+.035),y,.07),(.03,.036,.19),BONE)
for k in range(6): B('chest',(0,1.42-.066*k,.175),(.05,.052,.034),BONE,rot((0,0,1),.06*(-1)**k),WT)
for i in range(8): B('chest',(0,.88+.09*i,-.10),(.12,.055,.10),STL if i%2 else DKM,m=ME)
for a,b in [((-.22,1.36,.14),(-.02,1.05,.19)),((.22,1.34,.14),(.05,1.03,.19)),((-.22,1.14,.13),(-.10,.92,.18)),((.24,1.14,.13),(.18,.88,.18))]: meat('chest',a,b,.032,5)
chunk('chest',(-.09,1.26,.12),(.14,.18,.06),10,1); chunk('chest',(.10,1.22,.12),(.14,.18,.06),10,2); chunk('chest',(.04,.98,.14),(.34,.14,.12),18,3)
B('chest',(.06,1.27,.165),(.08,.095,.06),'#a01418',rot((0,0,1),.5),WT); B('chest',(.075,1.33,.17),(.028,.05,.028),'#6a0a14',rot((0,0,1),-.3),WT); B('chest',(.04,1.325,.17),(.022,.05,.022),'#7a2830',rot((0,0,1),.3),WT)
g=[(-.10,1.00,.21),(.06,.99,.26),(.15,.95,.27),(.12,.89,.29),(-.02,.90,.30),(-.05,.84,.30),(.08,.81,.30),(.15,.77,.30),(.13,.66,.29),(.10,.60,.27)]
for i,(a,b) in enumerate(zip(g[:-1],g[1:])):
    a=A3(*a);b=A3(*b)
    for k in range(3): seg('chest',a+(b-a)*k/3,a+(b-a)*(k+1.12)/3,.050-.008*(k%2),('#96463c','#7a2c28')[k%2],WT)
# D.: šedá košile, odznak, ruka tlačící se ven mezi žebry
rag('chest',(-.15,1.345,.215),(.12,.17),1,rot((0,0,1),.10)); rag('chest',(.16,1.27,.215),(.10,.26),2,rot((0,0,1),-.08)); rag('chest',(-.10,1.04,.225),(.12,.10),4)
B('chest',(-.15,1.28,.236),(.06,.07,.014),'#c9a43c',rot((0,0,1),.2),ME); B('chest',(-.15,1.285,.246),(.026,.026,.008),'#7a5e1c',rot((0,0,1),1.0),ME)
SK='#9a7a62'
for i in range(4): a=A3(.150-.012*i,1.135-.028*i,.225); seg('chest',a,a+[-.035,.008,.055],.02,SK,WT); seg('chest',a+[-.035,.008,.055],a+[-.075,-.005,.045],.018,SK,WT); B('chest',a+[-.079,-.006,.044],(.012,.012,.014),'#3a2a1c')
B('chest',(.175,1.09,.205),(.06,.12,.06),SK,rot((0,0,1),.15),WT)
# originální detaily: knoflíky, motýlek, záplaty, zámky, zip, ocásek
B('chest',(.02,1.445,F0+.008),(.062,.062,.03),'#1d2110'); B('chest',(-.13,1.02,F0+.014),(.062,.062,.03),'#1d2110',rot((0,0,1),.5)); seg('chest',(-.12,1.05,F0),(-.10,1.12,F0-.02),.006,'#cfc6ac')
B('chest',(-.085,1.545,.285),(.13,.105,.05),'#7a4426',rot((0,0,1),.08)); B('chest',(.085,1.53,.285),(.13,.105,.05),'#6b3a20',rot((0,0,1),-.3)); B('chest',(0,1.54,.30),(.052,.064,.055),'#4d2a16')
def patch(p,c,w,h,R=None):
    R=np.eye(3) if R is None else R; c=A3(*c); B(p,c,(w+.05,h+.05,.02),'#2a2214',R); B(p,c+R@A3(0,0,.012),(w,h,.02),'#8a8a90',R,ME)
    for x in (-1,1):
        for y in (-1,1): B(p,c+R@A3(x*(w/2-.018),y*(h/2-.018),.024),(.018,.018,.01),'#3a3b42',R,ME)
patch('chest',(-.235,1.41,F0-.004),.14,.15,rot((0,0,1),.04)); patch('chest',(.265,.98,F0-.004),.12,.13,rot((0,0,1),-.05)); patch('chest',(-.12,1.42,-.258),.15,.13,rot((0,1,0),np.pi))
for y in (1.50,1.31,1.12):
    for e in (1,-1): lock('chest',(.338*e,y,.268),1,.12,.024)
for e in (1,-1): lock('chest',(.36*e,.90,.20),2,.13,.026); joint('chest',(.40*e,1.52,0),.10)
B('chest',(0,1.22,-.262),(.05,.66,.03),'#535d3c'); [B('chest',(0,.93+.04*k,-.278),(.034,.014,.012),'#8a8a90',m=ME) for k in range(15)]; B('chest',(0,.92,-.30),(.16,.16,.12),CR)
[B('chest',(0,1.62+.03*k,.003*k),(.13,.02,.13) if k%2 else (.085,.028,.085),STL if k%2 else DKM,m=ME) for k in range(5)]
for e in (1,-1): meat('chest',(.11*e,1.58,.05),(.13*e,1.74,.06),.035,4)
def stain(p,x,y,w,h,z=F0,c='#4a0606'): B(p,(x,y,z),(w,h,.008),c); B(p,(x+w*.25,y-h*.65,z),(w*.35,h*.5,.008),c)
stain('chest',.25,1.33,.06,.12); stain('chest',-.27,1.16,.07,.14,c='#2a0303'); stain('chest',.05,.875-.04,.05,.0801); stain('chest',-.18,.93,.05,.10,c='#2a0303')
for i,q in enumerate([[(-.20,1.22,.26),(-.26,1.13,.33),(-.24,.97,.34),(-.29,.84,.31)],[(-.05,1.03,.22),(-.12,.95,.35),(-.06,.76,.33)],[(-.14,1.05,.22),(-.19,.97,.33),(-.17,.76,.32)],[(.10,1.0,.24),(.20,.93,.36),(.23,.74,.33)],[(.02,1.0,.24),(.03,.90,.37),(-.02,.74,.34)],[(-.22,1.1,.25),(-.33,1.0,.33),(-.31,.80,.30)]]): cable('chest',q,.02,['#a01010','#1a3a90','#c0a020','#1a3a90','#111111','#a01010'][i])
for a,d in [((.24,1.46,.25),(.4,.3,1)),((-.31,1.23,.25),(-.5,-.1,1)),((.38,1.36,.1),(1,.2,.3)),((-.38,1.44,.1),(-1,.25,.3)),((.12,1.40,.25),(-.1,.3,1))]: pin('chest',a,d,.22)

# ===== HLAVA: dvě čtvercové oči, široký úsměv =====
fz=.31; hy=1.97
shell('head',(0,hy,0),(.68,.58,.62),[((-.155,.055,.31),(.092,.092,.09)),((.155,.055,.31),(.092,.092,.09)),((.0,-.20,.31),(.27,.13,.2)),((.0,-.29,.05),(.25,.06,.2)),((.30,-.09,.31),(.055,.075,.09)),((.34,-.10,.22),(.06,.065,.08)),((.18,.29,-.04),(.055,.05,.055)),((-.34,.12,-.12),(.05,.07,.08)),((-.12,.05,-.31),(.09,.08,.06))])
B('head',(0,2.02,-.04),(.56,.38,.40),'#060504'); B('head',(0,1.80,-.02),(.50,.16,.34),'#0a0303')
for e in (1,-1):
    x=.155*e; y=2.025
    for g,(a,b) in enumerate([((-.088,0),(.012,.18)),((.088,0),(.012,.18)),((0,.088),(.18,.012)),((0,-.088),(.18,.012))]): B('head',(x+a[0],y+a[1],.285),(b[0],b[1],.06),'#23260f')
    # uvnitř důlku lidské oko D.: zakalené bělmo, žilky, svítící čtverec
    B('head',(x,y,.215),(.155,.155,.03),'#050303'); B('head',(x,y-.004,.225),(.118,.10,.04),'#6e5f4c',m=WT); B('head',(x,y+.052,.245),(.15,.040,.05),'#5a2a20',rot((0,0,1),-.16*e if e>0 else .16),WT); B('head',(x,y-.062,.245),(.15,.026,.045),'#5a2a20',m=WT)
    for q in range(6): a=q*1.05+.3; seg('head',(x+.05*np.cos(a),y+.042*np.sin(a),.2465),(x+.026*np.cos(a+.3),y+.024*np.sin(a+.3),.2475),.005,'#8a0c0c',WT)
    B('head',(x,y,.246),(.054,.054,.012),'#1c4a22',m=mt('hare_ring',0,.6,[.05,.42,.10])); B('head',(x,y,.254),(.030,.030,.012),'#ffffff',m=mt('hare_eye',0,.3,[1,1,.95]))
    seg('head',(x+.05*e,1.935,fz+.006),(x+.052*e,1.83,fz+.008),.020,'#4a0606',WT); seg('head',(x+.01*e,1.935,fz+.006),(x+.012*e,1.885,fz+.008),.014,'#2a0303',WT)
B('head',(-.155,2.135,fz+.012),(.21,.045,.05),OLD,rot((0,0,1),-.15)); B('head',(.155,2.135,fz+.012),(.21,.045,.05),OLD,rot((0,0,1),.15))
# čumák jako originál, nos
B('head',(0,1.875,fz+.05),(.42,.10,.16),SN); B('head',(0,1.918,fz+.04),(.42,.02,.14),'#9c8c60'); B('head',(0,1.915,fz+.135),(.11,.065,.045),'#6a4a40'); B('head',(-.13,1.87,fz+.132),(.06,.05,.008),'#5d5234'); B('head',(.15,1.858,fz+.130),(.05,.03,.012),'#2a0303')
for e in (1,-1): [B('head',(e*(.10+.035*k),1.885-.012*(k%2),fz+.132),(.012,.012,.006),'#3a3220') for k in range(3)]
def sq(p,c,w,h,down,R=None,col=IVO): # hranatý zub: korunka, tmavý krček, dáseň, prasklina
    c=A3(*c); R=np.eye(3) if R is None else R; g=-1 if down else 1; q=lin(col)*rng.uniform(.72,1.05)
    B(p,c+R@A3(0,g*h*.58,0),(w,h*.84,w*.75),q,R,WT); B(p,c+R@A3(0,g*h*.12,0),(w*.9,h*.26,w*.68),q*A3(.55,.42,.25),R,WT); B(p,c+R@A3(0,-g*.006,0),(w*1.12,.028,w*.95),'#5a1a18',R,WT)
    if rng.random()<.45: B(p,c+R@A3(rng.uniform(-.2,.2)*w,g*h*.75,w*.38),(.005,h*.4,.004),'#4a3a20',R)
for i,x in enumerate(np.linspace(-.18,.18,7)): sq('head',(x,1.822,fz+.095),.044,(.062,.07,.085,.10,.078,.05,.075)[i],True,rot((0,0,1),(.05,-.06,0,.04,-.05,.12,-.04)[i]))
for i,x in enumerate(np.linspace(-.225,.225,9)): sq('head',(x,1.795,.245),.044,.055+.02*(i%3),True,rot((0,0,1),.08*(-1)**i),'#a89a74')
# tvář D. za zuby: čelist, nos, rty stažené dozadu
B('head',(0,1.735,.20),(.24,.17,.08),SK,m=WT); B('head',(0,1.79,.235),(.09,.045,.03),'#1a0808'); B('head',(0,1.725,.243),(.17,.060,.012),'#4a1010',m=WT)
for i in range(7): B('head',(-.069+.023*i,1.738,.251),(.019,.028,.012),'#d2c498',m=WT); B('head',(-.069+.023*i,1.708,.250),(.018,.026,.012),'#bfae80',m=WT)
# roztržená tvář vpravo: lícní kost a svaly
B('head',(.285,1.885,.255),(.10,.05,.07),BONE,rot((0,0,1),.25)); meat('head',(.30,1.91,.255),(.275,1.77,.25),.035,5); meat('head',(.325,1.92,.20),(.32,1.78,.19),.032,4)
for e in (1,-1): B('head',(-.265 if e<0 else .235,1.835,fz+.006),(.085,.048,.014),'#695e42'); lock('head',(.355*e,1.80,.0),2,.24,.030); joint('head',(.345*e,1.70,.14),.05)
pin('head',(-.34,2.16,.1),(-1,.4,.3),.2); pin('head',(.27,2.26,.10),(.4,1,.2),.17); pin('head',(.05,2.20,.31),(.2,.2,1),.13)
patch('head',(-.342,1.98,.12),.10,.12,rot((0,1,0),-np.pi/2))
B('head',(.18,2.265,-.04),(.12,.04,.12),DKM,m=ME); joint('head',(.18,2.29,-.04),.09)

# ===== ČELIST =====
JB=rot((1,0,0),.0)
shell('jaw',(0,1.615,.27),(.44,.10,.28),[((0,.06,0),(.17,.05,.10))],base='#7a6a40',cell=.028)
B('jaw',(0,1.60,.27),(.38,.04,.22),'#2a0808',m=WT); [B('jaw',(.0,1.645+.012*np.sin(k),.21+.045*k),(.13-.012*k,.034,.05),'#8a3434',m=WT) for k in range(4)]
for i,x in enumerate(np.linspace(-.17,.17,7)): sq('jaw',(x,1.662,.385),.044,(.075,.055,.08,.06,.09,.045,.07)[i],False,rot((0,0,1),(-.06,.08,0,-.04,.05,-.1,.05)[i]))
for e in (1,-1):
    for k in range(3): sq('jaw',(.195*e,1.662,.33-.055*k),.04,.05+.012*(k%2),False,rot((0,1,0),np.pi/2),'#a89a74')
    seg('jaw',(.21*e,1.61,.20),(.335*e,1.70,.14),.035,STL,ME); meat('jaw',(.22*e,1.64,.27),(.25*e,1.78,.25),.028,4); lock('jaw',(.245*e,1.625,.27),2,.13,.022)
for x,l in ((-.13,.09),(.04,.15),(.15,.07)): seg('jaw',(x,1.60,.413),(x,1.60-l,.415),.022,'#4a0606',WT)

# ===== UŠI: levé dlouhé šikmé, pravé jen kabely =====
sL=A3(-.19,2.26,-.04); sR=A3(.18,2.30,-.04)
shell('ear_L',(-.19,2.44,-.04),(.165,.37,.105),[((.08,-.02,0),(.035,.05,.07))],cream=((0,0,.05),(.045,.15,1)),cc='#695e42',cell=.03)
shell('ear_L',(-.19,2.775,-.04),(.165,.27,.105),[((.07,.14,0),(.05,.055,.07)),((-.08,-.03,0),(.03,.04,.07))],cream=((0,-.01,.05),(.045,.10,1)),cc='#695e42',cell=.03)
bone('ear_L',(-.19,2.28,-.04),(-.19,2.86,-.04),.034); joint('ear_L',(-.19,2.632,-.04),.12); joint('ear_L',(-.19,2.265,-.04),.14)
bone('ear_R',(.18,2.31,-.04),(.20,2.47,-.03),.030); B('ear_R',(.205,2.48,-.03),(.06,.03,.05),DKM,rot((0,0,1),-.2),ME)
for i,q in enumerate([[(.20,2.40,-.04),(.24,2.60,.0),(.29,2.72,.05)],[(.16,2.40,-.04),(.11,2.58,.02),(.02,2.64,.08)],[(.19,2.42,-.05),(.16,2.62,-.08),(.18,2.76,-.12)],[(.18,2.42,-.02),(.22,2.57,.07),(.30,2.56,.14)],[(.17,2.42,-.06),(.12,2.60,-.10),(.05,2.72,-.10)]]): cable('ear_R',q,.019,['#a01010','#1a3a90','#c0a020','#111111','#a01010'][i])

# ===== RUCE =====
sh=lambda e:A3(.49*e,1.52,0); el=lambda e:A3(.49*e,1.13,0); wr=lambda e:A3(.49*e,.80,.0)
def hand(p,w0,e,met):
    for i in range(4):
        a=A3(w0[0]+(i-1.5)*.046,w0[1],w0[2]+.02); b=a+[(i-1.5)*.008,-.075,.02]; c=b+[0,-.07,-.005]; d=c+[0,-.085*(1.15 if i in(1,2) else .95),-.03]
        k=(STL,ME) if met else (SK,WT); seg(p,a,b,.032,*k); B(p,b,(.040,.036,.040),DKM if met else '#6b4a3a',m=k[1]); seg(p,b,c,.028,*k); B(p,c,(.034,.03,.034),DKM if met else '#6b4a3a',m=k[1]); seg(p,c,d,.030,'#b9bbc2' if met else BONE,ME if met else WT,.08)
    a=A3(w0[0]-.09*e,w0[1]+.04,w0[2]+.04); b=a+[-.025*e,-.07,.03]; seg(p,a,b,.032,*k); B(p,b,(.036,)*3,DKM if met else '#6b4a3a',m=k[1]); seg(p,b,b+[.01*e,-.09,-.01],.029,'#b9bbc2' if met else BONE,ME if met else WT,.08)
for e,n in ((-1,'L'),(1,'R')):
    a,f='arm_'+n,'forearm_'+n; joint(a,sh(e),.16); bone(a,sh(e)-[0,.05,0],el(e)+[0,.04,0],.046); joint(f,el(e),.17); m=(sh(e)+el(e))/2
    shell(a,m+[0,.02,0],(.21,.39,.23),[((.02,-.10,.115),(.055,.075,.05)),((.10*e,.12,0),(.04,.05,.06))] if e<0 else [((-.02,.04,.115),(.06,.09,.05))],cell=.03)
    meat(a,m+[0,.15,.06],m+[0,-.17,.05],.050,6); lock(a,sh(e)+[.02*e,-.02,.135],0,.14,.028); pin(a,m+[.105*e,-.02,.03],(e,.15,.4),.2); lock(a,el(e)+[.0,.055,-.125],0,.12,.024)
m=(el(1)+wr(1))/2; bone('forearm_R',el(1)-[0,.04,0],wr(1),.044); shell('forearm_R',m+[0,-.01,0],(.19,.28,.21),[((.02,-.02,.105),(.05,.07,.05)),((.09,.08,0),(.03,.04,.05))],base=OLD,cell=.03); meat('forearm_R',m+[0,.11,.05],m+[.01,-.13,.05],.045,5)
shell('forearm_R',wr(1)+[0,-.05,.01],(.21,.15,.23),[((-.05,-.07,.11),(.05,.035,.05))],base=CR,cell=.03); B('forearm_R',wr(1)+[0,-.055,.01],(.17,.10,.17),DKM,m=ME); hand('forearm_R',wr(1)+[0,-.115,0],1,True); lock('forearm_R',wr(1)+[.0,.045,.12],0,.12,.024)
# levé předloktí: látka pryč, šedý rukáv D., maso, holá ruka
m=(el(-1)+wr(-1))/2; bone('forearm_L',el(-1)-[0,.04,0],wr(-1),.040); meat('forearm_L',el(-1)-[0,.05,-.02],wr(-1),.060,8); seg('forearm_L',el(-1)+[.03,-.05,.045],wr(-1)+[.022,0,.045],.020,BONE,WT); seg('forearm_L',el(-1)+[-.015,-.05,.05],wr(-1)+[-.015,0,.05],.016,BONE,WT)
shell('forearm_L',el(-1)+[0,-.115,0],(.15,.15,.16),[((.02,-.04,.08),(.04,.05,.04)),((-.075,-.06,0),(.03,.03,.05))],base=UNI,cell=.027); 
for z,R in ((.082,None),(-.082,None)): rag('forearm_L',el(-1)+[0,-.18,z],(.15,.09),9,R)
for y in (.23,.31):
    for k in (-1,1): B('forearm_L',el(-1)+[.066*k,-y,.0],(.014,.028,.146),RUS,m=ME); B('forearm_L',el(-1)+[0,-y,.073*k],(.146,.028,.014),RUS,m=ME)
    B('forearm_L',el(-1)+[.045,-y,.082],(.02,.02,.014),'#c09a48',m=ME)
B('forearm_L',wr(-1)+[0,-.035,.01],(.175,.10,.07),SK,m=WT); chunk('forearm_L',wr(-1)+[0,.0,.045],(.12,.05,.03),6,4); hand('forearm_L',wr(-1)+[0,-.08,0],-1,False); cable('forearm_L',[el(-1)+[-.07,-.02,.08],el(-1)+[-.13,-.14,.12],el(-1)+[-.10,-.28,.10]],.018,'#a01010'); lock('forearm_L',el(-1)+[-.085,-.16,0],1,.14,.024)

# ===== NOHY: levá holeň a pravé stehno holé, jako originál =====
hp=lambda e:A3(.175*e,.82,0); kn=lambda e:A3(.175*e,.40,0)
B('hips',(0,.84,0),(.50,.07,.22),DKM,m=ME); shell('hips',(0,.835,0),(.60,.09,.42),[((.13,0,.2),(.12,.05,.1))],cell=.03)
for e,n in ((-1,'L'),(1,'R')):
    l,q='leg_'+n,'shin_'+n; joint(l,hp(e),.19); bone(l,hp(e)-[0,.05,0],kn(e)+[0,.04,0],.054); m=(hp(e)+kn(e))/2; joint(q,kn(e),.18); bone(q,kn(e)-[0,.04,0],(.175*e,.10,0),.052); joint(q,(.175*e,.125,0),.16)
    if e<0:
        shell(l,m,(.25,.40,.29),[((-.04,-.15,.145),(.07,.07,.06)),((-.125,.05,0),(.04,.07,.07))]); meat(l,m+[-.03,.0,.08],m+[-.03,-.2,.07],.06,6); B(l,m+[.03,.03,.15],(.06,.06,.03),'#1d2110')
        meat(q,kn(e)-[0,.03,-.03],(.175*e,.12,.04),.066,9); seg(q,kn(e)+[.035,-.05,.075],(.175*e+.03,.13,.07),.026,BONE,WT); rag(q,kn(e)+[-.01,-.02,.10],(.18,.16),12,col='#3a3a42'); rag(q,kn(e)+[-.01,-.02,-.10],(.18,.18),13,col='#3a3a42')
        shell(q,kn(e)+[0,-.055,0],(.23,.07,.25),[((.05,-.03,.12),(.06,.03,.05))],base=OLD,cell=.03)
    else:
        shell(l,hp(e)+[0,-.055,0],(.25,.12,.29),[((-.04,-.05,.14),(.06,.04,.06))],cell=.03); meat(l,hp(e)-[0,.06,-.04],kn(e)+[0,.05,.05],.072,10); meat(l,hp(e)-[-.06,.06,0],kn(e)+[.05,.05,0],.05,5); meat(l,hp(e)-[.06,.06,.02],kn(e)+[-.05,.05,0],.05,5)
        seg(l,hp(e)+[-.03,-.08,.085],kn(e)+[-.02,.06,.08],.032,BONE,WT); B(l,kn(e)+[-.02,.075,.082],(.055,.04,.045),BONE,m=WT); rag(l,hp(e)+[.05,-.10,.125],(.13,.22),14,col='#3a3a42'); rag(l,hp(e)+[0,-.10,-.12],(.20,.20),15,col='#3a3a42')
        for y in (.17,.27): 
            for k in (-1,1): B(l,hp(e)+[.095*k,-y,0],(.014,.026,.19),RUS,m=ME)
            B(l,hp(e)+[0,-y,-.095],(.20,.026,.014),RUS,m=ME)
        lock(l,hp(e)+[-.115,-.22,.02],1,.20,.030)
        shell(q,(.175,.25,0),(.23,.26,.27),[((.05,.09,.135),(.05,.05,.05))],base=OLD); meat(q,(.20,.37,.08),(.20,.26,.08),.05,4); patch(q,(.292,.25,0),.12,.12,rot((0,1,0),np.pi/2))
    shell(q,(.18*e,.075,.08),(.31,.135,.48),[((.09*e,.03,.24),(.055,.04,.06))],base=CR,cell=.032)
    for k in (-1,0,1): seg(q,(.18*e+.09*k,.04,.30),(.18*e+.09*k,.025,.385),.042,'#a7a9ae',ME,.12); B(q,(.18*e+.05*k-.02,.08,.322),(.008,.06,.006),'#3c4228')
    lock(q,kn(e)+[.125*e,0,.02],1,.14,.028); pin(q,(.175*e+.10*e,.33,.05),(e,.1,.35),.18)
for x,y,w,h in ((-.12,.72,.05,.12),(-.22,.58,.05,.09)): B('leg_L',(x,y,.149),(w,h,.008),'#4a0606')

TREE=[('hips',None,(0,.84,0)),('leg_L',None,hp(-1)),('shin_L','leg_L',kn(-1)),('leg_R',None,hp(1)),('shin_R','leg_R',kn(1)),('chest',None,(0,.86,0)),('arm_L','chest',sh(-1)),('forearm_L','arm_L',el(-1)),('arm_R','chest',sh(1)),('forearm_R','arm_R',el(1)),('head','chest',(0,1.66,0)),('jaw','head',(0,1.72,.12)),('ear_L','head',sL),('ear_R','head',sR)]
POSE={'chest':rot((1,0,0),.13)@rot((0,0,1),-.05),'head':rot((0,0,1),.17)@rot((0,1,0),.10)@rot((1,0,0),.06),'jaw':rot((1,0,0),.22)@rot((0,0,1),-.04),'arm_L':rot((0,0,1),-.30)@rot((1,0,0),-.10),'arm_R':rot((0,0,1),.07)@rot((1,0,0),-.02),'forearm_L':rot((1,0,0),-.45),'forearm_R':rot((1,0,0),-.22),'ear_L':rot((0,0,1),.42)@rot((1,0,0),-.15),'leg_L':rot((1,0,0),-.08),'shin_L':rot((1,0,0),.08)}
T={}; NT=[]
for n,par,v in TREE:
    v=np.array(v,float); Rp,tp=T[par] if par else (np.eye(3),np.zeros(3)); R=POSE.get(n,np.eye(3)); w=Rp@v+tp; RR=Rp@R; T[n]=(RR,w-RR@v); NT.append((n,par,tuple(w)))
    P[n].o.p=[(V@RR.T+T[n][1],F,N@RR.T,None,C,m) for V,F,N,_,C,m in P[n].o.p]
for n in P: P[n].o.p=[(V,F,N,U,np.where(C<=.0031308,C*12.92,1.055*np.maximum(C,1e-9)**(1/2.4)-.055),m) for V,F,N,U,C,m in P[n].o.p]  # Godot bere barvy vrcholů jako sRGB
write(OUTF,P,NT,'HollowHare',1.0)
