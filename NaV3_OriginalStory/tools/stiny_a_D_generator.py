"""Generátor postav pro 3. hru: D. (hlídač), Shadow D. a Shadow Voxie. Spouští se v Blenderu (modul bpy):
   python stiny_a_D_generator.py <voxie_classic_glow.glb> <výstupní složka>
Uzly mají klouby jako Hollow Hare: hips, chest, head, arm_L/R, forearm_L/R, leg_L/R, shin_L/R."""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix, Euler
SRC, OUT = sys.argv[1], sys.argv[2]
def hx(h): h=h.lstrip('#'); return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))
M={}
def mat(n,c,r=.8,m=0,e=None,es=0):
    k=bpy.data.materials.new(n); k.use_nodes=True; b=k.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*hx(c),1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    if e: b.inputs['Emission Color'].default_value=(*hx(e),1); b.inputs['Emission Strength'].default_value=es
    M[n]=k; return n
class Part:
    def __init__(s,name,piv,par=None): s.name=name; s.piv=Vector(piv); s.par=par; s.bm=bmesh.new(); s.mats=[]
    def slot(s,m):
        if m not in s.mats: s.mats.append(m)
        return s.mats.index(m)
    def box(s,c,sz,m,rot=(0,0,0),bev=.006,taper=1.0):
        t=bmesh.new(); bmesh.ops.create_cube(t,size=1)
        for v in t.verts:
            k=taper if v.co.z>0 else 1; v.co=Vector((v.co.x*sz[0]*k,v.co.y*sz[1]*k,v.co.z*sz[2]))
        b=min(bev,min(sz)*.32)
        if b>.0012: bmesh.ops.bevel(t,geom=t.edges[:],offset=b,segments=1,affect='EDGES')
        t.transform(Matrix.Translation(Vector(c)-s.piv)@Euler(rot).to_matrix().to_4x4()); i=s.slot(m)
        for f in t.faces: f.material_index=i
        me=bpy.data.meshes.new('t'); t.to_mesh(me); t.free(); n=len(s.bm.faces); s.bm.from_mesh(me); s.bm.faces.ensure_lookup_table()
        for f in s.bm.faces[n:]: f.material_index=i
        bpy.data.meshes.remove(me)
    def tube(s,pts,r,m,n=6):
        for a,b in zip(pts,pts[1:]):
            a,b=Vector(a),Vector(b); d=b-a; q=d.to_track_quat('Z','Y').to_euler(); s.box((a+b)/2,(r*2,r*2,d.length+r),m,q,r*.5)
    def done(s,objs):
        me=bpy.data.meshes.new(s.name); s.bm.to_mesh(me); [me.materials.append(M[m]) for m in s.mats]; o=bpy.data.objects.new(s.name,me); bpy.context.scene.collection.objects.link(o); objs[s.name]=o
        if s.par: o.parent=objs[s.par.name]; o.location=s.piv-s.par.piv
        else: o.location=s.piv
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True); M.clear()
def export(n): bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,n+'.glb'),export_format='GLB',export_apply=True,export_yup=True,export_animations=False); print('GLB',n)
def rnd(a,b): return random.uniform(a,b)

def human(shadow):
    """D.: hlídač a správce. Čistá kostičková postava: čepice, kravata, odznak, sirky."""
    reset(); random.seed(1997)
    if shadow:
        for n,c in dict(skin='#0b0a10',skin2='#070609',hair='#050508',shirt='#0d0c14',shirt2='#090810',pants='#08080c',pants2='#050508',boot='#040406',lace='#15141d',metal='#1c1b26',gold='#1e1c26',belt='#050507',tie='#060509',white='#121019',stain='#040405',black='#030304',red='#120609',lens='#121019',lip='#0a0508').items(): mat(n,c,.55 if n!='metal' else .35,.6 if n in('metal','gold') else 0)
        mat('eye','#ffffff',.4,0,'#ffffff',4); mat('iris','#ffffff',.4,0,'#ffffff',4); mat('wound','#ff1a22',.4,0,'#ff0a18',2.6); mat('smoke','#0a0912',.9); mat('spring','#5a5868',.3,.9)
    else:
        for n,c,r,m in (('skin','#d3a27e',.6,0),('skin2','#b9815f',.65,0),('hair','#4a4240',.9,0),('shirt','#5f6b7e',.85,0),('shirt2','#4b5567',.88,0),('pants','#2b2d36',.9,0),('pants2','#1f2027',.92,0),('boot','#17120f',.45,0),('lace','#5b5148',.8,0),('metal','#a9adb5',.3,.9),('gold','#d9a93a',.3,.9),('belt','#21160f',.5,0),('tie','#1c1e27',.7,0),('white','#efe9dd',.6,0),('stain','#39404c',.35,0),('black','#0d0d10',.5,0),('red','#a8231c',.6,0),('lens','#fff2c4',.2,0),('lip','#9a5a4a',.6,0),('eye','#f3efe6',.3,0),('iris','#4c3b26',.3,0)): mat(n,c,r,m)
    hips=Part('hips',(0,0,.90)); ch=Part('chest',(0,0,.92),hips); hd=Part('head',(0,0,1.50),ch); P=[hips,ch,hd]; B=.012
    # čisté velké kostky, jen pár poznávacích znaků (čepice, kravata, odznak, opasek)
    hips.box((0,0,.90),(.46,.27,.10),'pants',bev=B); hips.box((0,0,.965),(.475,.285,.05),'belt'); hips.box((0,-.147,.965),(.075,.014,.045),'gold')
    ch.box((0,0,1.225),(.50,.28,.48),'shirt',bev=.018); ch.box((0,-.146,1.30),(.075,.014,.30),'tie'); ch.box((0,-.150,1.445),(.09,.018,.05),'tie')
    for s in (-1,1): ch.box((s*.085,-.143,1.447),(.10,.022,.05),'shirt2',(0,s*.35,0)); ch.box((s*.20,0,1.475),(.12,.20,.018),'shirt2')
    ch.box((-.15,-.147,1.335),(.075,.014,.08),'gold'); ch.box((.15,-.145,1.305),(.13,.012,.11),'shirt2'); ch.box((0,0,1.485),(.17,.16,.07),'skin2')
    # hlava
    hd.box((0,0,1.685),(.34,.32,.34),'skin',bev=.016); hd.box((0,.035,1.76),(.356,.29,.19),'hair'); hd.box((0,.135,1.68),(.352,.07,.18),'hair')
    for s in (-1,1):
        hd.box((s*.078,-.162,1.715),(.075,.010,.052),'eye'); hd.box((s*.078-.006,-.168,1.713),(.032,.008,.040),'iris' if not shadow else 'eye'); hd.box((s*.078,-.166,1.762),(.092,.018,.018),'hair',(0,s*.16,0)); hd.box((s*.178,0,1.69),(.025,.07,.08),'skin2')
    hd.box((0,-.175,1.665),(.055,.045,.055),'skin2'); hd.box((0,-.163,1.590),(.13,.010,.018),'lip',(0,-.10,0))
    hd.box((0,0,1.880),(.385,.365,.085),'shirt2',bev=.016); hd.box((0,0,1.842),(.372,.352,.022),'black'); hd.box((0,-.215,1.832),(.30,.12,.018),'black',(.14,0,0)); hd.box((0,-.186,1.885),(.07,.012,.055),'gold')
    for s,n in ((-1,'L'),(1,'R')):
        a=Part('arm_'+n,(s*.33,0,1.43),ch); f=Part('forearm_'+n,(s*.33,0,1.17),a); l=Part('leg_'+n,(s*.12,0,.87),hips); k=Part('shin_'+n,(s*.12,0,.47),l); P+=[a,f,l,k]
        a.box((s*.33,0,1.32),(.15,.20,.29),'shirt',bev=.016); a.box((s*.33,0,1.185),(.158,.208,.03),'shirt2')
        f.box((s*.33,0,1.06),(.125,.165,.23),'skin',bev=.014); f.box((s*.33,-.005,.905),(.115,.150,.10),'skin2',bev=.016); f.box((s*.33-s*.055,-.075,.915),(.04,.05,.07),'skin2')
        if s<0: f.box((s*.33,0,.985),(.137,.177,.03),'black')
        else: f.box((s*.33-.045,-.03,.85),(.05,.10,.055),'red')   # krabička sirek
        l.box((s*.12,0,.67),(.205,.235,.41),'pants',bev=.014); k.box((s*.12,0,.29),(.190,.220,.37),'pants',bev=.014); k.box((s*.12,-.04,.055),(.205,.32,.11),'boot',bev=.018); k.box((s*.12,-.04,.008),(.215,.33,.02),'black')
    D={p.name:p for p in P}
    if shadow:   # smrt v obleku: díry po pružinových zámcích, zaseknuté pružiny, rozpad do kouře
        for x,z,a in ((-.17,1.22,.4),(-.09,1.10,-.3),(.12,1.18,.5),(.19,1.08,-.4),(-.20,1.40,-.2),(.07,1.03,.1)):   # jen pár ran od zámků
            ch.box((x,-.143,z),(.022,.012,.075),'wound',(0,a,0),.003)
        for s in (-1,1): hd.box((s*.078,-.163,1.635),(.016,.010,.10),'wound',(0,0,0),.002)
        for n,z0,z1,c,w in (('shin_L',.0,.40,-.12,.14),('shin_R',.0,.40,.12,.14),('forearm_L',.84,1.1,-.33,.10),('forearm_R',.84,1.1,.33,.10)):
            for i in range(18): t=random.random()**1.6; q=rnd(.012,.045)*(1-t*.5); D[n].box((c+rnd(-w,w)*(1+t),rnd(-w,w)*(1+t)+.02,z0+t*(z1-z0)),(q,q,q),'smoke',(rnd(0,3),rnd(0,3),0),.002)
    o={}; [p.done(o) for p in P]; export('shadow_D_nav3os' if shadow else 'D_nav3os')
def smoke(p,starts,m):
    """cáry kouře: řetízky zmenšujících se kostiček vlající dozadu do stran"""
    for st in starts:
        v=Vector(st); d=Vector((st[0]*2.2+rnd(-.2,.2),.8,.25)).normalized(); r=rnd(.045,.06)
        for i in range(15):
            p.box(v,(r*2,)*3,m,(rnd(0,3),rnd(0,3),rnd(0,3)),r*.3); d=(d+Vector((rnd(-.35,.35),rnd(-.05,.25),rnd(-.05,.16)))).normalized(); v=v+d*r*1.5; r*=.90
            if i%4==2: p.box(v+Vector((rnd(-.08,.08),rnd(0,.08),rnd(-.05,.1))),(r,)*3,m,(rnd(0,3),rnd(0,3),0),.002)

def shadow_voxie():
    """Voxie Classic jako stín: uhlově černý, praskliny s fialovým žárem, prázdné bílé oči, rozpadá se na kostičky a kouř."""
    reset(); random.seed(84); bpy.ops.import_scene.gltf(filepath=SRC)
    mat('sv','#050408',.62); mat('sv2','#17131f',.5); mat('sve','#241d33',.45,.3); mat('sveye','#ffffff',.4,0,'#ffffff',5); mat('svhalo','#8a5cff',.4,0,'#7a3cff',2.5); mat('svcrack','#a070ff',.4,0,'#7a30ff',3.2); mat('svtooth','#c9c2dc',.4,0,'#8f86b0',.25); mat('smoke','#0b0912',.95)
    O={}
    for ob in [o for o in bpy.data.objects if o.type=='MESH']:
        O[ob.name]=ob; me=ob.data; ca=me.color_attributes.active_color if me.color_attributes else None; old=[m.name for m in me.materials]
        glow=['eye' in m.lower() or 'core' in m.lower() or 'glow' in m.lower() for m in old]
        lum=[0]*len(me.polygons)
        if ca:
            dom=ca.domain; dat=ca.data
            for p in me.polygons:
                c=[dat[i].color for i in (p.loop_indices if dom=='CORNER' else p.vertices)]; lum[p.index]=sum(q[0]*.3+q[1]*.6+q[2]*.1 for q in c)/len(c)
        idx=[p.material_index for p in me.polygons]; me.materials.clear(); [me.materials.append(M[m]) for m in ('sv','sv2','sve','sveye','svtooth')]
        while me.color_attributes: me.color_attributes.remove(me.color_attributes[0])
        for p in me.polygons:
            i=idx[p.index]; n=old[i] if i<len(old) else ''; L=lum[p.index]
            p.material_index=3 if (i<len(glow) and glow[i]) else (4 if ('head' in ob.name or 'jaw' in ob.name) and L>.62 else (2 if 'metal' in n else (1 if L>.30 else 0)))
    bpy.context.view_layer.update()
    def bb(o): v=[o.matrix_world@Vector(c) for c in o.bound_box]; return [min(a[i] for a in v) for i in range(3)],[max(a[i] for a in v) for i in range(3)]
    def extra(name,fn):
        o=O[name]; p=Part(name+'_x',(0,0,0)); fn(p,*bb(o)); d={}; p.done(d); e=d[name+'_x']; bpy.context.view_layer.update(); w=e.matrix_world.copy(); e.parent=o; e.matrix_parent_inverse=Matrix.Identity(4); e.matrix_basis=o.matrix_world.inverted()@w
    def crack(p,x,y,z,ln,seg=5):
        v=Vector((x,y,z)); a=rnd(-2.4,-.7)
        for i in range(seg):
            a+=rnd(-.8,.8); q=v+Vector((math.cos(a),0,math.sin(a)))*ln; c=(v+q)/2; p.box(c,(ln*1.12,.012,.014*(1-i/seg*.6)),'svcrack',(0,-a,0),.002)
            if i==2: b=a+1.1; w=v+Vector((math.cos(b),0,math.sin(b)))*ln*.8; p.box((v+w)/2,(ln*.9,.012,.008),'svcrack',(0,-b,0),.001)
            v=q
    def debris(p,lo,hi,n,out,s0=.02,s1=.06):
        for i in range(n):
            ax=random.choice((0,0,1,2)); c=[rnd(lo[j],hi[j]) for j in range(3)]; c[ax]=(hi if random.random()<.5 else lo)[ax]; t=random.random()**2; k=c[:]; k[0]+= (1 if c[0]>(lo[0]+hi[0])/2 else -1)*t*out; k[1]+=t*out*.6; k[2]+=t*out*.9; q=rnd(s0,s1)*(1-t*.6); p.box(k,(q,q,q),'smoke' if random.random()<.6 else 'sv2',(rnd(0,3)*t,rnd(0,3)*t,0),.003)
    names=[n for n in O]
    f=lambda k:[n for n in names if n.lower().startswith(k)]
    for n in f('chest')[:1]: extra(n,lambda p,lo,hi:(crack(p,-.17,lo[1]+.012,1.62,.07,6),crack(p,.20,lo[1]+.03,1.45,.06,5),crack(p,-.02,lo[1]+.012,1.22,.05,5),debris(p,lo,hi,34,.30),smoke(p,[(-.2,hi[1]-.02,hi[2]-.1),(.2,hi[1]-.02,hi[2]-.1),(0,hi[1]-.02,hi[2]-.3),(-.28,hi[1]-.05,1.25),(.28,hi[1]-.05,1.25)],'smoke')))
    for n in f('head')[:1]: extra(n,lambda p,lo,hi:(crack(p,.20,-.335,2.20,.055,6),crack(p,-.24,-.335,1.98,.045,5),debris(p,(lo[0]+.08,0,lo[2]+.2),(hi[0]-.08,hi[1],hi[2]-.12),22,.26)))
    for k,n_ in (('arm',14),('forearm',22),('leg',14),('shin',30)):
        for n in f(k): extra(n,lambda p,lo,hi:debris(p,lo,hi,n_,.26,.018,.05))
    export('shadow_voxie_nav3os')
human(False); human(True); shadow_voxie()
