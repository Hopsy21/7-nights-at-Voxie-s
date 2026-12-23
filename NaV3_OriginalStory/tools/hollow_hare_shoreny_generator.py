"""Shořelý Hollow Hare: skoro jen kovový endoskelet a kostra D., cáry obleku a půlka hlavy pryč.
   Vychází z hollow_hare.glb (stejné uzly a klouby). Blender (modul bpy):
   python hollow_hare_shoreny_generator.py <hollow_hare.glb> <výstup.glb>"""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler, noise
SRC, DST = sys.argv[1], sys.argv[2]; random.seed(2023); rnd=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC); bpy.context.view_layer.update()
hx=lambda h: tuple((int(h[i:i+2],16)/255)**2.2 for i in (1,3,5))
def mat(n,c,r=.9,m=0,e=None,es=0,vc=False):
    k=bpy.data.materials.new(n); k.use_nodes=True; b=k.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*hx(c),1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    if e: b.inputs['Emission Color'].default_value=(*hx(e),1); b.inputs['Emission Strength'].default_value=es
    if vc: a=k.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; k.node_tree.links.new(a.outputs[0],b.inputs['Base Color'])
    return k
ME={'ember':mat('hb_ember','#ffffff',.5,0,'#ff3c06',3.5,vc=True),'ember2':mat('hb_ember2','#ffffff',.6,0,'#ff2000',.8,vc=True),'drip':mat('hb_drip','#ffffff',.35,vc=True),'wire':mat('hb_wire','#ffffff',.6,vc=True),'bone':mat('hb_bone','#ffffff',.75,vc=True),'iron':mat('hb_iron','#ffffff',.42,.85,vc=True),'tooth':mat('hb_tooth','#ffffff',.5,vc=True)}
MC={'ember': '#ff5a10', 'ember2': '#a02008', 'drip': '#0c0908', 'wire': '#2a1a14', 'bone': '#b8a27c', 'iron': '#4a4038', 'tooth': '#b8a678'}
CLOTH=mat('hb_cloth','#ffffff',.95,0,vc=True); METAL=mat('hb_metal','#ffffff',.6,.6,vc=True); WET=mat('hb_wet','#ffffff',.55,0,vc=True)
def mixc(a,b,t): return tuple(x+(y-x)*t for x,y in zip(a,b))
C0,C1,C2,C3=hx('#070605'),hx('#1a1210'),hx('#3a2417'),hx('#57602c')
def n(p,s,o=0): return noise.fractal(Vector(p)*s+Vector((o,o*2,0)),1.0,2.0,4)
objs=[o for o in bpy.data.objects if o.type=='MESH']
def box(bm,c,sz,rot,mi,taper=1):
    M_=Matrix.Translation(c)@Euler(rot).to_matrix().to_4x4()   # přímo do sítě (from_mesh by smazal materiály)
    v=[bm.verts.new(M_@Vector((x*sz[0]*(taper if z<0 else 1)/2,y*sz[1]*(taper if z<0 else 1)/2,z*sz[2]/2))) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    for q in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)): bm.faces.new([v[w] for w in q]).material_index=mi
for o in objs:
    me=o.data; names=[m.name.split('.')[0] for m in me.materials]; mw=o.matrix_world.copy(); mi=mw.inverted()
    bm=bmesh.new(); bm.from_mesh(me)
    kinds=[('eye' if n_.startswith('hare_') else n_) for n_ in names]
    # velké plochy látky zjemnit, ať jdou pomačkat a propálit
    for it in range(3):
        es=[e for e in bm.edges if e.calc_length()>.075 and any(kinds[f.material_index]=='cloth' for f in e.link_faces)]
        if es: bmesh.ops.subdivide_edges(bm,edges=es,cuts=1,use_grid_fill=True)
    cl=[f for f in bm.faces if kinds[f.material_index]=='cloth']; big={f for f in cl if f.calc_area()>.00035}
    for v in {v for f in big for v in f.verts}:
        w=mw@v.co; d=.020*n(w,5.5,3)+.007*n(w,19,8); v.co=mi@(w+(mw.to_3x3()@v.normal).normalized()*d*(1 if o.name!='head' or w.y>-.2 else .45))
    kill=[]; csrc=me.color_attributes.active_color.name; cv=bm.verts.layers.color.get(csrc) or bm.verts.layers.float_color.get(csrc); cc=bm.loops.layers.color.get(csrc) or bm.loops.layers.float_color.get(csrc)
    half=lambda w: .05+.05*n((0,w.y*.6,round(w.z*22)/22),7,2)      # zubatá hranice, kde hlava končí
    for f in bm.faces:
        w=mw@f.calc_center_median(); k=kinds[f.material_index]; q=n((round(w.x*26)/26,round(w.y*26)/26,round(w.z*26)/26),3.0,17); c=f.verts[0][cv] if cv else f.loops[0][cc]; light=c[0]>.45 and c[0]<2.2*c[1]
        if o.name=='head': dead=w.x>half(w) or (k!='eye' and w.z>2.22 and w.x>-.12+.1*q)
        elif o.name=='jaw': dead=w.x>.10+.05*q
        elif o.name=='ear_R': dead=True
        elif o.name=='ear_L': dead=k=='cloth' and q>-.10
        elif o.name.startswith('shin') and w.z<.14: dead=k=='cloth' and q>.12
        elif k=='metal': dead=False
        elif k=='wet': dead=(not light) and q>-.30
        else: dead=q>(-.20 if o.name=='chest' else -.12)
        if dead: kill.append(f)
    edge=set(e for f in kill for e in f.edges); bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.faces.ensure_lookup_table()
    lay=bm.loops.layers.color.get('Col') or bm.loops.layers.color.new('Col')
    old=me.color_attributes.active_color.name if me.color_attributes else None
    src=(bm.loops.layers.color.get(old) or bm.loops.layers.float_color.get(old) or bm.verts.layers.color.get(old) or bm.verts.layers.float_color.get(old)) if old else None
    onv=bool(old) and me.color_attributes.active_color.domain=='POINT'
    slots=[]; mp={}
    def slot(m):
        if m not in slots: slots.append(m)
        return slots.index(m)
    for f in bm.faces:
        k=kinds[f.material_index]; q=mp.get(f.material_index)
        for l in f.loops:
            c=(l.vert[src] if onv else l[src]) if src else (.3,.3,.3,1); c=tuple(c)[:3]; w=mw@l.vert.co; a=n(w,3.6,1); b=n(w,14,5)
            if k=='cloth':
                t=a+.35*b; z=C0 if t<-.10 else C1 if t<.08 else C2 if t<.20 else mixc(C2,c,.55); z=mixc(z,C0,max(0,min(1,-.2+b)))
            elif k=='metal': z=mixc(mixc(c,hx('#4a2412'),.45+.3*b),C0,.62)
            else: z=mixc(mixc(c,hx('#2a0c08'),.6),C0,.35)
            l[lay]=(*[max(0,min(1,x)) for x in z],1)
    sl=[ (me.materials[i] if kinds[i]=='eye' else CLOTH if kinds[i]=='cloth' else METAL if kinds[i]=='metal' else WET) for i in range(len(kinds))]
    for f in bm.faces: f.material_index=slot(sl[f.material_index])
    E=slot(ME['ember']); E2=slot(ME['ember2']); D=slot(ME['drip']); W=slot(ME['wire'])
    clothi=slot(CLOTH); bm.faces.ensure_lookup_table(); fs=[f for f in bm.faces if f.material_index==clothi and f.calc_area()>.0002]
    fs=fs or list(bm.faces)[:40]; print(o.name,len(bm.faces),len(fs))
    # žhavé okraje děr
    done=0
    for e in list(bm.edges):
        if done<60 and len(e.link_faces)==1 and e.link_faces[0].material_index==clothi and e.calc_length()>.02 and random.random()<.16:
            a,b=e.verts[0].co.copy(),e.verts[1].co.copy(); d=b-a; box(bm,(a+b)/2,(.009,.009,d.length*1.05),d.to_track_quat('Z','Y').to_euler(),E if random.random()<.55 else E2); done+=1
    bm.faces.ensure_lookup_table()
    big_=o.name in('chest','head'); 
    for i in range(0 if not fs else 9 if big_ else 3):      # praskliny se žhavým vnitřkem
        f=random.choice(fs); p=f.calc_center_median(); nr=f.normal.copy(); 
        if o.name=='head' and (mw@p).y<-.28: continue
        t=nr.orthogonal().normalized(); t.rotate(Matrix.Rotation(rnd(0,6.3),3,nr)); v=p+nr*.004
        for q in range(4): t.rotate(Matrix.Rotation(rnd(-.8,.8),3,nr)); w=v+t*rnd(.018,.038); box(bm,(v+w)/2,(.008*(1-q*.18),.007,(w-v).length*1.1),(w-v).to_track_quat('Z','Y').to_euler(),E if q<3 else E2); v=w
    for i in range(0 if not fs else 14 if big_ else 5):      # utavené kapky a odchlíplé cáry
        f=random.choice(fs); p=mw@f.calc_center_median(); L=rnd(.03,.11); box(bm,mi@(p+Vector((0,0,-L*.35))),(rnd(.012,.026),rnd(.012,.026),L),(rnd(-.15,.15),rnd(-.15,.15),0),D,.25)
    B_=slot(ME['bone']); K=slot(ME['iron']); TE=slot(ME['tooth'])
    def bx(c,sz,m,rot=(0,0,0),tp=1): box(bm,mi@Vector(c),sz,rot,m,tp)
    def rod(a,b,r,m,tp=1): a,b=Vector(a),Vector(b); d=b-a; box(bm,mi@((a+b)/2),(r,r,d.length),d.to_track_quat('Z','Y').to_euler(),m,tp)
    def bone(a,b,r):       # dlouhá kost s hlavicemi a prasklinou
        a,b=Vector(a),Vector(b); u=(b-a).normalized(); rod(a,b,r,B_)
        for p,sg in ((a,1),(b,-1)): bx(p+u*r*.4*sg+Vector((r*.35,0,0)),(r*1.15,r*1.35,r*1.3),B_); bx(p+u*r*.4*sg-Vector((r*.35,0,0)),(r*1.15,r*1.35,r*1.3),B_)
        bx((a+b)/2+Vector((0,-r*.5,0)),(r*.35,r*.25,(b-a).length*.35),C_)
    def spring(a,b,r):     # zaseknutá pružina zámku
        a,b=Vector(a),Vector(b); d=(b-a); t=d.normalized(); u=t.orthogonal().normalized(); w=t.cross(u); N_=30; pr=None
        for q in range(N_+1): an=q*TAU*5/N_; p=a+d*q/N_+u*math.cos(an)*r+w*math.sin(an)*r; pr and rod(pr,p,.009,K); pr=p.copy()
    C_=D; TAU=math.tau; nm=o.name; org=mw.translation.copy()
    if nm=='chest':
        for q in range(9): z=.93+q*.085; bx((.01,.07-.02*math.sin(q/8*3.1),z),(.085,.085,.052),B_); bx((.01,.125-.02*math.sin(q/8*3.1),z-.01),(.022,.06,.035),B_)
        rod((.01,.02,.86),(.01,.02,1.66),.045,K); rod((-.05,.05,.88),(-.05,.03,1.6),.018,K); rod((.07,.05,.88),(.07,.03,1.6),.018,K)
        for q in range(6):   # hrudní koš
            z=1.50-q*.075; R=.20+.035*math.sin((q+1)/6*3.0)
            for sg in (-1,1):
                if (q,sg) in ((3,1),(5,-1)): stop=5
                else: stop=9
                pr=None
                for g in range(stop+1):
                    an=g/9*2.75; p=Vector((.01+sg*math.sin(an)*R,.10-(1-math.cos(an))*.165,z-.055*g/9)); pr and rod(pr,p,.030,B_); pr=p.copy()
        rod((.01,-.225,1.47),(.01,-.215,1.14),.055,B_,.6)
        for sg in (-1,1): bone((.01+sg*.03,-.17,1.56),(.01+sg*.36,-.06,1.57),.034); bx((.01+sg*.22,.13,1.44),(.17,.03,.20),B_,(0,sg*.2,0),.45); rod((.01+sg*.05,.02,1.60),(sg*.47,-.05,1.55),.042,K); spring((sg*.36,-.02,1.50),(sg*.31,-.05,1.22),.032); bx((sg*.36,-.04,1.30),(.03,.05,.42),K); 
        bx((.01,.01,1.62),(.26,.13,.05),K); bx((.01,.0,.90),(.30,.17,.05),K)
        for sg in (-1,1): bx((sg*.12,.03,.88),(.17,.10,.14),B_,(0,sg*.45,0),.7)
        for q in range(9): x=rnd(-.22,.22); rod((x,rnd(-.12,.1),1.60),(x+rnd(-.1,.1),rnd(-.16,.1),rnd(1.0,1.3)),.013,W)
    if nm in('arm_L','arm_R'): e=[q for q in objs if q.name==nm.replace('arm','forearm')][0].matrix_world.translation; bone(org,e,.055); rod(org+Vector((.05,.05,0)),e+Vector((.05,.05,0)),.030,K); spring(org+Vector((-.05,.04,-.05)),e+Vector((-.05,.04,.06)),.024); bx(org,(.12,.12,.10),K)
    if nm in('forearm_L','forearm_R'):
        ed=org+(Vector((-.17,-.12,-.36)) if nm[-1]=='L' else Vector((.0,-.05,-.40))); s_=Vector((.028,0,0)); bone(org+s_,ed+s_,.034); bone(org-s_,ed-s_,.028); rod(org+Vector((0,.05,0)),ed+Vector((0,.05,0)),.026,K); bx(org,(.11,.10,.09),K); 
        if nm[-1]=='R':
            for q in range(5): a=ed+Vector(((q-2)*.030,-.01,-.03)); m_=a+Vector(((q-2)*.012,-.02,-.075)); rod(ed+Vector(((q-2)*.018,0,0)),a,.020,B_); rod(a,m_,.017,B_); rod(m_,m_+Vector((0,-.03,-.065)),.013,B_,.5)
    if nm in('leg_L','leg_R'): e=[q for q in objs if q.name==nm.replace('leg','shin')][0].matrix_world.translation; bone(org+Vector((0,-.02,-.02)),e+Vector((0,-.02,.02)),.068); rod(org+Vector((.05,.06,0)),e+Vector((.05,.06,0)),.034,K); spring(org+Vector((-.06,.05,-.06)),e+Vector((-.06,.05,.08)),.027); bx(org,(.15,.14,.10),K)
    if nm in('shin_L','shin_R'):
        e=Vector((org.x,org.y+.0,.09)); s_=Vector((.032,0,0)); bone(org+s_,e+s_,.044); bone(org-s_,e-s_,.030); rod(org+Vector((0,.06,0)),e+Vector((0,.06,0)),.030,K); bx(org+Vector((0,-.03,0)),(.10,.07,.09),B_); bx(org,(.15,.12,.07),K)
        for q in range(5): a=Vector((org.x+(q-2)*.032,-.10,.07)); rod(Vector((org.x+(q-2)*.02,.0,.09)),a,.022,B_); rod(a,a+Vector((0,-.12,-.035)),.018,B_,.6)
        bx((org.x,.02,.03),(.19,.30,.035),K)
    if nm=='head':          # chybějící půlka: lebka D. a kovová konstrukce masky
        cx,cy,cz=.17,-.07,1.98
        bx((cx,cy+.03,cz+.08),(.24,.30,.20),B_); bx((cx,cy+.05,cz+.185),(.19,.23,.05),B_); bx((cx+.0,cy+.10,cz-.04),(.20,.17,.14),B_)
        bx((cx,-.232,cz+.115),(.235,.05,.075),B_); bx((cx+.055,-.236,cz+.062),(.112,.035,.030),B_,(0,.12,0)); bx((cx+.10,-.21,cz+.01),(.035,.06,.10),B_); bx((cx+.065,-.225,cz-.045),(.12,.05,.045),B_,(0,-.25,0)); bx((cx,-.235,cz-.095),(.17,.07,.07),B_)
        bx((cx-.012,-.235,cz-.005),(.035,.03,.09),B_); bx((cx+.045,-.19,cz+.018),(.085,.03,.075),C_); bx((cx+.045,-.215,cz+.018),(.030,.014,.030),E); bx((cx+.02,-.262,cz-.04),(.03,.012,.045),C_)
        for q in range(6): bx((cx-.06+q*.028,-.268,cz-.145),(.022,.022,.040),TE)
        a=Vector((cx-.05,-.215,cz+.19))
        for w in ((.03,.0,-.03),(.035,.0,-.035),(-.01,0,-.05),(.04,0,-.02)): b=a+Vector(w); rod(a,b,.007,C_); a=b
        for x,y in ((.36,-.30),(.36,.12),(.10,.16)): rod((x,y,1.70),(x,y,2.24),.022,K)      # holý rám masky
        rod((.36,-.30,2.24),(.36,.14,2.24),.020,K); rod((.02,-.30,2.24),(.36,-.30,2.24),.020,K); rod((.05,.14,2.24),(.36,.14,2.24),.020,K); rod((.36,-.30,1.72),(.36,.14,1.72),.020,K); rod((.36,-.30,1.95),(.36,.14,2.05),.014,K)
        rod((.02,.02,1.60),(.05,.02,1.86),.055,K); rod((.14,.02,1.60),(.16,.02,1.86),.05,B_); spring((.34,.05,1.78),(.34,.05,2.12),.028)
        for x in (-.1,.08,.2,.31):
            v=Vector((x,rnd(-.05,.12),2.22)); d=Vector((rnd(-.3,.3),rnd(-.2,.3),1)).normalized()
            for q in range(6): w=v+d*.045; rod(v,w,.012,W if q<5 else E); v=w; d=(d+Vector((rnd(-.4,.4),rnd(-.3,.3),-.15))).normalized()
    if nm=='jaw':
        bx((.17,-.20,1.64),(.18,.10,.055),B_); bx((.255,-.10,1.68),(.03,.17,.10),B_,(.25,0,0)); rod((.06,-.12,1.60),(.33,-.12,1.62),.030,K)
        for q in range(6): bx((.10+q*.028,-.245,1.685),(.022,.022,.038),TE)
    if nm=='ear_L': u=Vector((-.40,-.0,.90)).normalized(); rod(org,org+u*.52,.030,K); [rod(org+u*(.1+.12*q)+Vector((-.06,0,-.02)),org+u*(.1+.12*q)+Vector((.06,0,.02)),.016,K) for q in range(4)]
    if nm=='hips': bx((0,.02,.84),(.34,.16,.07),K); [bx((sg*.12,-.01,.86),(.15,.12,.12),B_,(0,sg*.5,0),.7) for sg in (-1,1)]
    inv={slots.index(ME[k]):hx(c) for k,c in MC.items() if ME[k] in slots}
    for f in bm.faces:
        if f.material_index in inv:
            c=inv[f.material_index]; big=n(mw@f.calc_center_median(),9,31); g=1+.45*big
            for l in f.loops:
                g2=g*(.78+.5*n(mw@l.vert.co,24,12)); l[lay]=(*[max(0,min(1,x*g2)) for x in c],1)
    me.materials.clear(); [me.materials.append(m) for m in slots]; bm.to_mesh(me); bm.free()
    for a in list(me.color_attributes):
        if a.name!='Col': me.color_attributes.remove(a)
    me.color_attributes.active_color_index=0; me.color_attributes.render_color_index=0
bpy.ops.export_scene.gltf(filepath=DST,export_format='GLB',export_yup=True,export_animations=False,export_vertex_color='ACTIVE'); print('GLB',DST,sum(len(o.data.polygons) for o in objs))
