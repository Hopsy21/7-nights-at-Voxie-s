import bpy, sys, math, random, os, time
from mathutils import Vector, Matrix, Euler
S='/tmp/claude-0/s/828822512574/scratchpad/'
FONT='/home/user/7-nights-at-voxie-s/loga/pismo/Anton-Regular.ttf'
G={'V':"##...##|##...##|##...##|##...##|##...##|###.###|.##.##.|.#####.|..###..",'X':"##...##|##...##|###.###|.#####.|..###..|.#####.|###.###|##...##|##...##",'I':"###|###|###|###|###|###|###|###|###",
'E':"######|######|##....|#####.|#####.|##....|##....|######|######","'":"##|##|##|.#|..|..|..|..|..",'S':".#####|######|##....|#####.|.#####|....##|#...##|######|#####.",
'1':"..###|.####|#####|..###|..###|..###|..###|..###|#####|#####".replace('|','|') ,'2':".#####.|#######|##...##|....###|...###.|..###..|.###...|###....|#######|#######",'4':"....###|...####|..#####|.###.##|###..##|##...##|#######|#######|.....##|.....##"}
def reset(w,h,sm,alpha=True):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; c=sc.cycles; c.device='CPU'; c.samples=sm; c.use_adaptive_sampling=True; c.adaptive_threshold=.04; c.use_denoising=True; c.max_bounces=4
    sc.render.resolution_x,sc.render.resolution_y=w,h; sc.render.film_transparent=alpha; sc.view_settings.view_transform='Standard'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA' if alpha else 'RGB'
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; return sc
def world(c,s):
    n=bpy.context.scene.world.node_tree.nodes; b=n.get('Background') or n.new('ShaderNodeBackground'); b.inputs[0].default_value=(*c,1); b.inputs[1].default_value=s
def hexc(h): h=h.lstrip('#'); h=h if len(h)==6 else ''.join(c*2 for c in h); return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))
def mat(n,col,rough=.4,metal=0,em=None,es=0,bump=0,coat=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*hexc(col),1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat
    if em: b.inputs['Emission Color'].default_value=(*hexc(em),1); b.inputs['Emission Strength'].default_value=es
    if bump:
        t=m.node_tree.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=9; t.inputs['Detail'].default_value=9; bp=m.node_tree.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.05
        m.node_tree.links.new(t.outputs[0],bp.inputs['Height']); m.node_tree.links.new(bp.outputs[0],b.inputs['Normal'])
    return m
def cubemesh(name,m,bev=.16,seg=2):
    import bmesh; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=seg,affect='EDGES',profile=.6); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(m)
    for p in me.polygons: p.use_smooth=False
    return me
def add(me,loc,sc=(1,1,1),rot=(0,0,0),par=None):
    o=bpy.data.objects.new(me.name,me); o.location=loc; o.scale=sc; o.rotation_euler=rot; bpy.context.scene.collection.objects.link(o); o.parent=par; return o
def empty(loc=(0,0,0),rot=(0,0,0),sc=1): o=bpy.data.objects.new('e',None); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot; o.scale=(sc,)*3; return o
def glb(name,parts=None,loc=(0,0,0),rot=(0,0,0),sc=1.,pivot=(0,0,0),eyes=None,es=6):
    a=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=S+'glb/'+name+'.glb'); new=[o for o in bpy.data.objects if o not in a]; e=empty(loc,rot,sc)
    for o in new:
        if o.type!='MESH': continue
        mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
    bpy.context.view_layer.update()
    for o in new:
        if o.type!='MESH': bpy.data.objects.remove(o); continue
        if parts and not any(o.name.startswith(p) for p in parts): bpy.data.objects.remove(o); continue
        w=Matrix.Translation(-Vector(pivot))@o.matrix_world; o.parent=e; o.matrix_parent_inverse=Matrix.Identity(4); o.matrix_basis=w
    return e
def letters(text,cell,fn,x0=0,z0=0,gap=1.1):
    """fn(ch, i, col, row, x, z, rows) pro každou kostičku"""
    x=x0
    for i,ch in enumerate(text):
        if isinstance(ch,(int,float)): x+=ch*cell; continue
        g=G[ch].split('|'); 
        for r,l in enumerate(g):
            for c,v in enumerate(l):
                if v=='#': fn(ch,i,c,r,x+(c+.5)*cell,z0+(len(g)-r-.5)*cell,len(g))
        x+=(len(g[0])+gap)*cell
    return x

from shapely.geometry import Polygon, box as sbox
from shapely.ops import unary_union
from shapely import affinity
_F=None
def poly(ch,h):
    """písmeno jako čistý polygon s výškou h"""
    global _F
    from fontTools.ttLib import TTFont
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    if _F is None: f=TTFont(FONT); _F=(f,f.getGlyphSet(),f.getBestCmap())
    f,gs,cm=_F; pen=DecomposingRecordingPen(gs); gs[cm[ord(ch)]].draw(pen); cs=[]; cur=[]
    for op,a in pen.value:
        if op=='moveTo': cur=[a[0]]
        elif op=='lineTo': cur.append(a[0])
        elif op=='qCurveTo':
            pts=list(a); p0=cur[-1]
            for q in range(len(pts)-1):
                c=pts[q]; e=pts[q+1] if q==len(pts)-2 else ((pts[q][0]+pts[q+1][0])/2,(pts[q][1]+pts[q+1][1])/2)
                for t in range(1,11): t/=10; cur.append(tuple((1-t)**2*p0[u]+2*t*(1-t)*c[u]+t*t*e[u] for u in (0,1)))
                p0=e
        elif op=='curveTo':
            p0=cur[-1]
            for t in range(1,13): t/=12; cur.append(tuple((1-t)**3*p0[u]+3*t*(1-t)**2*a[0][u]+3*t*t*(1-t)*a[1][u]+t**3*a[2][u] for u in (0,1)))
        elif op in('closePath','endPath') and len(cur)>2: cs.append(Polygon(cur).buffer(0))
    r=None
    for c in sorted(cs,key=lambda c:-c.area): r=c if r is None else r.symmetric_difference(c)
    cap=gs[cm[ord('I')]]; from fontTools.pens.boundsPen import BoundsPen; bp=BoundsPen(gs); cap.draw(bp); k=h/bp.bounds[3]; r=affinity.scale(r,k,k,origin=(0,0)); x0=r.bounds[0]; return affinity.translate(r,-x0,0)
def solidpoly(p,ext,bev,m,loc,rot):
    cu=bpy.data.curves.new('g','CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'; cu.extrude=ext; cu.bevel_depth=bev; cu.bevel_resolution=3; cu.materials.append(m)
    for g in (p.geoms if hasattr(p,'geoms') else [p]):
        if g.is_empty: continue
        for rg in [g.exterior,*g.interiors]:
            q=list(rg.simplify(.0015).coords)[:-1]; sp=cu.splines.new('POLY'); sp.points.add(len(q)-1); sp.use_cyclic_u=True
            for n,(a,b) in enumerate(q): sp.points[n].co=(a,b,0,1)
    o=bpy.data.objects.new('g',cu); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot; return o
def word3d(s,h,cx,y,z,m,tube,sp=.16):
    ps=[]; x=0
    for ch in s:
        if ch==' ': x+=h*.42; continue
        p=poly(ch,h); ps.append(affinity.translate(p,x,0)); x+=p.bounds[2]+h*sp
    p=affinity.translate(unary_union(ps),cx-(x-h*sp)/2,0); solidpoly(p,.02,.006,m,(0,y,z),(math.pi/2,0,0)); solidpoly(p.buffer(.035).difference(p.buffer(.012)),.03,0,tube,(0,y,z),(math.pi/2,0,0))
def light(kind,loc,to,col,e,size=1.,spot=.8):
    l=bpy.data.lights.new('l',kind); l.color=hexc(col); l.energy=e
    if kind=='AREA': l.size=size
    if kind=='SPOT': l.spot_size=spot; l.shadow_soft_size=size
    if kind=='POINT': l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); o.location=loc; o.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); return o
def camera(loc,to,lens=50,ortho=None,fstop=None,focus=None):
    c=bpy.data.cameras.new('c'); c.lens=lens
    if ortho: c.type='ORTHO'; c.ortho_scale=ortho
    if fstop: c.dof.use_dof=True; c.dof.aperture_fstop=fstop; c.dof.focus_distance=focus
    o=bpy.data.objects.new('c',c); o.location=loc; o.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o
def render(p):
    t=time.time(); bpy.context.scene.render.filepath=S+'bl/'+p+'.png'; bpy.ops.render.render(write_still=True); print('OK',p,round(time.time()-t))
def bloom(p,out,r=.035,a=.8,thr=.72):
    import numpy as np; from PIL import Image,ImageFilter; im=Image.open(S+'bl/'+p+'.png').convert('RGBA'); A=np.asarray(im).astype(float)/255; c=A[...,:3]*A[...,3:]; mx=c.max(2,keepdims=True); mn=c.min(2,keepdims=True); k=np.clip((mx-thr)/(1-thr),0,1)*np.clip((mx-mn)*1.6,0,1); h=Image.fromarray((c*k*255).astype('uint8')); g=np.zeros_like(c)
    for q,w in ((.25,.7),(1,.9),(2.6,.8)): g+=np.asarray(h.filter(ImageFilter.GaussianBlur(im.width*r*q))).astype(float)/255*w
    g*=a; pm=np.clip(c+g*(1-c),0,1); al=np.clip(A[...,3:]+g.max(2,keepdims=True)*(1-A[...,3:]),0,1); o=np.dstack([np.where(al>0,pm/np.maximum(al,1e-4),0),al]); Image.fromarray((np.clip(o,0,1)*255).astype('uint8')).save(out)
HEAD={1:('1_voxie',['head','jaw','ear','VoxEye'],(0.03,0,2.02)),2:('2_voxie',['head','jaw','ear','eye'],(-.04,0,1.62)),4:('4_voxie',['head','jaw','ear','eye','hat'],(-.03,0,1.86)),3:('3_hare',['head','jaw','ear'],(-.02,0,1.86))}

def nodes(m): return m.node_tree.nodes, m.node_tree.links, m.node_tree.nodes['Principled BSDF']
def ember(n,base,hot,es,scale=2.6,wid=.035):
    """zuhelnatělý povrch se žhavými prasklinami"""
    m=mat(n,base,.9,0,hot,1); N,L,b=nodes(m); tc=N.new('ShaderNodeTexCoord'); ns=N.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=3; ns.inputs['Detail'].default_value=6; mx=N.new('ShaderNodeMixRGB'); mx.inputs[0].default_value=.16
    L.new(tc.outputs['Object'],ns.inputs['Vector']); L.new(tc.outputs['Object'],mx.inputs[1]); L.new(ns.outputs['Color'],mx.inputs[2]); v=N.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=scale; L.new(mx.outputs[0],v.inputs['Vector'])
    r=N.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=0; e[0].color=(1,1,1,1); e[1].position=wid; e[1].color=(0,0,0,1); L.new(v.outputs[0],r.inputs[0])
    n2=N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=1.7; L.new(tc.outputs['Object'],n2.inputs['Vector']); mr=N.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.42; mr.inputs[2].default_value=.62; mr.inputs[3].default_value=.05; mr.inputs[4].default_value=es; L.new(n2.outputs[0],mr.inputs[0])
    mu=N.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L.new(r.outputs[0],mu.inputs[0]); L.new(mr.outputs[0],mu.inputs[1]); L.new(mu.outputs[0],b.inputs['Emission Strength'])
    bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=1; bp.inputs['Distance'].default_value=.06; r2=N.new('ShaderNodeValToRGB'); r2.color_ramp.elements[1].position=.16; L.new(v.outputs[0],r2.inputs[0]); ad=N.new('ShaderNodeMath'); ns3=N.new('ShaderNodeTexNoise'); ns3.inputs['Scale'].default_value=22; ns3.inputs['Detail'].default_value=8; L.new(tc.outputs['Object'],ns3.inputs['Vector']); mm=N.new('ShaderNodeMath'); mm.operation='MULTIPLY'; mm.inputs[1].default_value=.7; L.new(ns3.outputs[0],mm.inputs[0]); L.new(r2.outputs[0],ad.inputs[0]); L.new(mm.outputs[0],ad.inputs[1]); L.new(ad.outputs[0],bp.inputs['Height']); L.new(bp.outputs[0],b.inputs['Normal']); return m
def scuff(m,sc=5,amt=.22):
    # nerovnoměrný lesk
    N,L,b=nodes(m); t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=sc; t.inputs['Detail'].default_value=8; r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=.3; r.inputs[2].default_value=.7; r.inputs[3].default_value=.08; r.inputs[4].default_value=.08+amt*2; L.new(t.outputs[0],r.inputs[0]); L.new(r.outputs[0],b.inputs['Roughness']); return m
def grade(m,lo,hi,z0=0,z1=1.5):
    # barevný přechod odspodu nahoru
    N,L,b=nodes(m); g=N.new('ShaderNodeNewGeometry'); x=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Position'],x.inputs[0]); r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=z0; r.inputs[2].default_value=z1; L.new(x.outputs['Z'],r.inputs[0]); c=N.new('ShaderNodeValToRGB'); c.color_ramp.elements[0].color=(*hexc(lo),1); c.color_ramp.elements[1].color=(*hexc(hi),1); L.new(r.outputs[0],c.inputs[0]); L.new(c.outputs[0],b.inputs['Base Color']); return m
def glyph(ch,x,h,z,m,rim,ext=.16,bev=.022,tilt=0,tube=.045,back=None,y=0,cut=None,behind=None):
    p=poly(ch,h); w=p.bounds[2]; r=lambda q,a: q.buffer(-a).buffer(a) if q.buffer(-a).area>0 else q
    p=r(p,.012); R=(math.pi/2,tilt,0); d=affinity.translate
    body=p; ring=p.buffer(-.012).difference(p.buffer(-.012-tube))
    if cut is not None: c=d(cut,-x,-z); body=body.difference(c); ring=ring.difference(c); solidpoly(p.intersection(c.buffer(.03)),ext*.3,0,behind,(x,y+ext*.2,z),R)
    solidpoly(r(body.buffer(-bev),.004),ext,bev,m,(x,y,z),R); solidpoly(ring,.022,0,rim,(x,y-ext-bev,z),R)
    if back: solidpoly(p.buffer(.075),ext*.45,.012,back,(x,y+ext*1.2,z),R)
    return w,None
def title(k,num=True,neon=True):
    random.seed(k*7); H=1.5; Z=[0]*8
    if k==1:
        m=scuff(grade(mat('gold','#ffb21e',.2,.65,coat=.5),'#ff8a00','#ffe23c')); rim=mat('rim','#ff2fb4',.4,0,'#ff2fb0',4.5); back=mat('bk','#2a0636',.25,.4,coat=.6); nm=scuff(mat('nm','#ff2fa8',.2,.6,coat=.8)); nr=mat('nr','#ffe14a',.4,0,'#ffd23c',4); tx=mat('tx','#ffffff',.4,0,'#ffffff',1.); tb=rim; gap=.09
    elif k==2:
        m=ember('em','#1d1715','#ff4a08',26); rim=mat('rim','#ff4a10',.5,0,'#ff3204',.0); rim=ember('rm','#2a1008','#ff4a08',30,5,.12); back=mat('bk','#3a0803',.6,0,'#ff2400',1.5); nm=ember('en','#4a0c06','#ffae30',30,2.2,.05); nr=mat('nr','#ff2a10',.4,0,'#ff1c06',5); tx=mat('tx','#ffe6d0',.5,0,'#ffc8a0',1.); tb=mat('tb','#ff2a10',.3,0,'#ff2406',5); gap=.10
    elif k==3:
        # muzeum hrůzy: rezavý plech, jedovatě zelený neon, jantarová trojka
        m=scuff(grade(mat('ru','#7a8a3a',.5,.55,bump=.5),'#4a2410','#a8b84a')); rim=mat('rim','#4cff2a',.4,0,'#30ff10',2.6); back=mat('bk','#0a0f04',.5,.3); nm=scuff(grade(mat('nm','#a03a10',.4,.6,bump=.6),'#5a1606','#d0641c')); nr=mat('nr','#ffb020',.4,0,'#ff9c10',5); tx=tb=None; gap=.09
    else:
        m=scuff(grade(mat('pu','#6a22d8',.2,.45,coat=.7),'#4412a8','#a860ff')); rim=mat('rim','#ffe14a',.4,0,'#ffc928',4); back=mat('bk','#0c0218',.4,.2,coat=.4); nm=scuff(mat('nm','#ffc21e',.2,.8,coat=.6)); nr=mat('nr','#a040ff',.4,0,'#8a24ff',6); tx=mat('tx','#ffffff',.4,0,'#fff3c0',1.); tb=mat('tb','#a040ff',.3,0,'#8a24ff',6); gap=.09
    x=0; obs=[]; cut=beh=None
    if k==4:
        beh=mat('cut','#a00010',.4,0,'#ff0018',1.6); C=[]
        for q in range(4):
            X=2.75+q*.27; L=(1.25,1.5,1.5,1.2)[q]; dx,dz=.40*L/2,.92*L/2; C.append(Polygon([(X-dx,.75-dz),(X+.055,.72),(X+dx,.75+dz),(X-.055,.78)]))
        cut=unary_union(C)
    for i,ch in enumerate("VOXIE'S"):
        t=0; z=0
        if k==2: t=math.radians((3,0,-2,2,-3,-4,4)[i]); z=(0,0,.05,-.04,.03,.02,-.06)[i]
        if ch=='O': hx=x+.80; x+=1.60+gap; continue
        if k==2 and ch=='S': x-=.12
        w,o=glyph(ch,x,H,z,m,rim,back=back,tilt=t,cut=cut if ch in 'XIE' else None,behind=beh); obs.append((ch,x,w,o)); x+=w+gap
    n,p,pv=HEAD[k]; glb(n,p,(hx,-.12,H*.5+{1:-.02,2:-.05,3:-.04,4:-.02}[k]),(math.radians({1:-3,2:0,3:0,4:2}[k]),0,math.radians({1:-6,2:4,3:8,4:4}[k])),{1:2.0,2:2.12,3:1.62,4:1.36}[k],pv); W=x-gap
    if num:
        w,_=glyph(str(k),W+.30,H*1.22,-.12,nm,nr,ext=.2,bev=.03,tilt=math.radians(4),tube=.055,back=back,y=-.1); W+=.30+w+.1
    if neon and tx:
        x0=obs[1][1]; x1=obs[-1][1]+obs[-1][2]; word3d('7 NIGHTS AT',.30,(x0+x1)/2,-.12,H+.16,tx,tb)
    return W
def studio(k):
    """prostředí do odlesků: tmavé s barevnými pruhy světla"""
    w=bpy.context.scene.world.node_tree; N,L=w.nodes,w.links; b=N.get('Background') or N.new('ShaderNodeBackground'); g=N.new('ShaderNodeTexCoord'); s=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Generated'],s.inputs[0]); r=N.new('ShaderNodeValToRGB'); e=r.color_ramp; hi,mid,lo={1:('#ffe9c8','#a02a90','#1a0628'),2:('#ff9a50','#4a1206','#080202'),3:('#dcff9a','#3a5a12','#050802'),4:('#e0c8ff','#4a1cb0','#080214')}[k]
    e.elements[0].position=.0; e.elements[0].color=(*hexc(lo),1); e.elements[1].position=1; e.elements[1].color=(*hexc(lo),1)
    for p,c in ((.42,lo),(.47,mid),(.55,lo),(.66,hi),(.74,hi),(.80,mid)): q=e.elements.new(p); q.color=(*hexc(c),1)
    m=N.new('ShaderNodeMapRange'); m.inputs[1].default_value=-1; m.inputs[2].default_value=1; L.new(s.outputs['Z'],m.inputs[0]); L.new(m.outputs[0],r.inputs[0]); L.new(r.outputs[0],b.inputs[0]); b.inputs[1].default_value=.55
    o=N.get('World Output') or N.new('ShaderNodeOutputWorld'); L.new(b.outputs[0],o.inputs[0])
def lights(k,cx,cz,z=1.):
    a,b,c={1:('#fff0dc','#ff3fc8','#7a6cff'),2:('#ffb888','#ff3010','#ff8a20'),3:('#fff2d0','#6cff20','#ff9c30'),4:('#e8dcff','#9a3cff','#ffc83a')}[k]; ke={1:330,2:420,3:420,4:420}[k]
    light('AREA',(cx-3.2,-3.6,cz+3.4),(cx,0,cz),a,ke*z,1.4); light('AREA',(cx-4.2,1.6,cz+1.6),(cx,-.2,cz),b,620*z,1.); light('AREA',(cx+4.2,1.6,cz+1.8),(cx,-.2,cz),c,620*z,1.); light('AREA',(cx,-3.2,cz-2.8),(cx,0,cz),b,90*z,2.)


def shadow_mat():
    # stínová Cocoa: černá lesklá, svítí jen oči (maska je v modelu hry)
    m=mat('shc','#050308',.35,0,coat=.5); return m
# jméno, díly, měřítko, (x středu tváře, 0, z brady), natočení, posun x
CAST={1:(('1_cocoa',None,1.80,(0,0,.86),10,0),('1_squirm',['Object','Cream','PartyHat'],2.25,(-.02,0,.86),-10,0)),
2:(('2_cocoa',None,1.80,(0,0,.93),10,0),('2_squirm',['head','body'],1.9,(-.03,0,1.06),-10,0)),
3:(('3_svoxie',['head','jaw','ear','chest','VoxEye','eye'],1.42,(0,0,1.62),12,-.92),('3_sd',['head','chest','arm'],2.45,(0,0,1.53),-12,.72)),
4:(('4_bunny',['head','jaw','ear','eye','chest'],1.30,(.05,0,1.52),12,-.86),('4_dark',['cap','chest','ear','eq','eye','head','jaw'],1.75,(-.02,0,1.72),-12,.80))}
def cast(k,W):
    """dvě postavy zrcadlově kolem středu, tváře ve stejné výšce, těla schovaná za písmeny"""
    cx=W/2
    for q,(n,parts,s,pv,r,dx) in enumerate(CAST[k]):
        e=glb(n,parts,(cx+(q*2-1)*1.98+dx,{1:.95+q*.75,2:1.25,3:1.0,4:1.0}[k],{1:1.72,2:1.72,3:2.12,4:1.80}[k]),(math.radians(4),0,math.radians(r)),s,pv)
        if n=='2_cocoa':
            for o in e.children:
                m=mat('shc','#07040a',.55,0,coat=.1); f=S+'eye_mask.png'
                if os.path.exists(f):
                    N,L,b=nodes(m); t=N.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); mm=N.new('ShaderNodeMath'); mm.operation='MULTIPLY'; mm.inputs[1].default_value=2.2; sp=N.new('ShaderNodeSeparateColor'); L.new(t.outputs[0],sp.inputs[0]); L.new(sp.outputs[0],mm.inputs[0]); L.new(mm.outputs[0],b.inputs['Emission Strength']); b.inputs['Emission Color'].default_value=(1,.95,.88,1)
                o.data.materials.clear(); o.data.materials.append(m)
    tx=mat('tx','#ffffff',.4,0,{1:'#ffffff',2:'#ffd8b8',3:'#f4ffd8',4:'#fff3c0'}[k],1.); tb=mat('tb',*{1:('#ff2fb4',.3,0,'#ff1fa8',5),2:('#ff2a10',.3,0,'#ff2406',5),3:('#4cff2a',.3,0,'#30ff10',2.6),4:('#a040ff',.3,0,'#8a24ff',6)}[k])
    b=k>2; word3d('7 NIGHTS',.50 if b else .40,cx+(.12 if b else 0),-.12,2.13 if b else 2.10,tx,tb,.13); word3d('AT',.30 if b else .26,cx+(.12 if b else 0),-.12,1.68,tx,tb,.16)
def ring(R,r,z,m,y,cx=0,cz=0):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=96,location=(cx,y,cz),rotation=(math.pi/2,0,0)); o=bpy.context.object; o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o
def icon(k,w):
    """ikona: hlava zblízka, neonový kruh a číslo"""
    reset(w,w,36); n,p,pv=HEAD[k]; c={1:('#ff2fb0',5),2:('#ff3a08',7),3:('#38ff18',2.8),4:('#8a24ff',7)}[k]; nr={1:('#ffd23c',5),2:('#ffb030',6),3:('#ff9c10',6),4:('#ffc928',5)}[k]
    glb(n,p,(0,0,.10 if k<3 else -.02 if k==4 else -.12),(math.radians({1:-4,2:-2,3:0,4:2}[k]),0,math.radians({1:-12,2:14,3:10,4:-8}[k])),{1:2.35,2:2.4,3:1.75,4:1.34}[k],pv); ring(1.36,.045,0,mat('r',c[0],.4,0,c[0],c[1]),.95); ring(1.36,.10,0,mat('r2','#0c0414',.3,.4),1.06)
    nm=scuff(mat('nm',{1:'#ff2fa8',2:'#7a1008',3:'#5a2408',4:'#5a1fc0'}[k],.2,.5,coat=.8)); q=glyph(str(k),.62,.92,-1.30,nm,mat('nr',nr[0],.4,0,*nr),ext=.14,bev=.02,tube=.055,back=mat('bk','#0c0218',.4,.2),y=-1.55)
    lights(k,0,0,1.0 if k!=2 else 1.7); studio(k); camera((.1,-9,-.5),(0,0,.0),50); bpy.context.scene.camera.data.angle=2*math.atan(1.62/9); render('icon%d'%k); bloom('icon%d'%k,S+'bl/icon%db.png'%k,.02,.6)
def curtain(col,y=3.2,w=16):
    m=mat('cur',col,.75); N,L,b=nodes(m); b.inputs['Sheen Weight'].default_value=.6; import bmesh; bm=bmesh.new(); n=260; V=[]
    for i in range(n+1):
        x=-w/2+w*i/n; d=.22*math.sin(x*5)+.08*math.sin(x*11.3+1); V.append((bm.verts.new((x,y+d,-.2)),bm.verts.new((x,y+d*.8,7))))
    for i in range(n): bm.faces.new((V[i][0],V[i+1][0],V[i+1][1],V[i][1]))
    me=bpy.data.meshes.new('cur'); bm.to_mesh(me); me.materials.append(m); [setattr(p,'use_smooth',True) for p in me.polygons]; add(me,(0,0,0))
def floor(a,b,rough=.12,s=1.25):
    m=mat('fl',a,rough); N,L,bb=nodes(m); t=N.new('ShaderNodeTexChecker'); t.inputs['Scale'].default_value=s; t.inputs['Color1'].default_value=(*hexc(a),1); t.inputs['Color2'].default_value=(*hexc(b),1); g=N.new('ShaderNodeNewGeometry'); L.new(g.outputs['Position'],t.inputs['Vector']); L.new(t.outputs[0],bb.inputs['Base Color']); bpy.ops.mesh.primitive_plane_add(size=40,location=(0,0,0)); bpy.context.object.data.materials.append(m)
def load1(i,w=1600):
    reset(w,int(w*.5625),26,False); world(hexc('#2a0a40'),.25); curtain('#8a1070'); floor('#f4e6ff','#180822')
    ch=[('1_voxie',1.15,(1.15,0,0),-10),('1_cocoa',1.5,(1.2,0,0),-8),('1_squirm',1.6,(1.2,0,0),-12)]
    if i<3: n,s,l,r=ch[i]; glb(n,None,l,(0,0,math.radians(r)),s); T=(1.2,0,1.35); cp=(.1,-6.6,1.2); to=(.1,0,1.55)
    else:
        for (n,s,l,r),x,y in zip(ch,(1.3,-.55,3.15),(.4,-.2,-.2)): glb(n,None,(x,y,0),(0,0,math.radians(r+(12 if x<0 else -8 if x>2 else 0))),s)
        T=(1.3,0,1.4); cp=(-1.15,-10.2,1.4); to=(-1.15,0,1.75)
    light('SPOT',(T[0]-1.6,-4.5,6.2),T,'#fff0d8',2300 if i<3 else 3200,.35,.62 if i<3 else .95); light('AREA',(T[0]-3.4,1.6,3),T,'#ff2fb0',330,1.2); light('AREA',(T[0]+3.2,1.6,3),T,'#5a6cff',330,1.2); light('AREA',(-6,1,6),(-4,3,2),'#ff3fc8',240,2)
    for q in range(13): bpy.ops.mesh.primitive_uv_sphere_add(radius=.07,location=(-6+q,2.5,.12)); bpy.context.object.data.materials.append(bpy.data.materials.get('bu') or mat('bu','#ffffff',.4,0,'#ffd060',14))
    camera(cp,to,38); render('l1_%d'%i); bloom_rgb('l1_%d'%i)
def bloom_rgb(p):
    bloom(p,S+'bl/'+p+'b.png',.015,.7)
def load4(i,w=1600):
    reset(w,int(w*.5625),26,False); world(hexc('#0c0620'),.12); floor('#2a160e','#22110a',.35,.01)
    wl=mat('wall','#1c0c30',.95); bpy.ops.mesh.primitive_plane_add(size=30,location=(0,2.6,5),rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(wl)
    n,s,z,r,tz=[('4_voxie',1.2,0,-10,2.0),('4_bunny',1.02,0,-6,1.9),('4_rewind',1.2,.05,-4,2.1),('4_dark',1.25,.05,-4,2.1)][i]; glb(n,None,(1.25 if i<2 else 1.0,0,z),(0,0,math.radians(r)),s); T=(1.25,0,tz)
    light('SPOT',(.2,-6.2,1.0),T,'#fff2d0',1100 if i<2 else 650,.10,.50); light('AREA',(3.6,2.3,4.4),T,'#8a3cff',300,.7); light('AREA',(-1.4,2.3,3.6),T,'#3a5cff' if i!=2 else '#ffc83a',200,.7)
    # okno s bouřkou a žaluzie světla na zdi
    gw=mat('gw','#1a2a66',.3,0,'#3a5cff',.8); fr=mat('fr','#120818',.6)
    for a in (0,1):
        for b in (0,1): bpy.ops.mesh.primitive_plane_add(size=1,location=(-3.1+a*.95,2.55,2.2+b*1.15),rotation=(math.pi/2,0,0)); bpy.context.object.scale=(.85,1.05,1); bpy.context.object.data.materials.append(gw)
    bx=cubemesh('fr',fr,.05,1)
    for loc,sc in (((-2.62,2.5,2.78),(.12,.14,2.5)),((-2.62,2.5,2.78),(2.1,.14,.12)),((-2.62,2.5,3.98),(2.2,.18,.16)),((-2.62,2.5,1.56),(2.4,.4,.14)),((-3.66,2.5,2.78),(.16,.18,2.5)),((-1.58,2.5,2.78),(.16,.18,2.5))): add(bx,loc,sc)
    camera((.0,-6.4,1.1),(.05,0,1.72),32); render('l4_%d'%i); bloom_rgb('l4_%d'%i)
def gear(R,teeth,m,r0=.62,ext=.13,cx=0,cz=0,y=0,rim=None,back=None,hole=True):
    import shapely; P=[]; 
    for i in range(teeth):
        a=2*math.pi*i/teeth; d=math.pi/teeth
        for u,k in ((-.62,1),(-.40,1.17),(.40,1.17),(.62,1)): P.append((math.cos(a+d*u)*R*k,math.sin(a+d*u)*R*k))
    p=Polygon(P).buffer(-.012).buffer(.024).buffer(-.012); q=shapely.Point(0,0).buffer(R*r0,64); body=p.difference(q) if hole else p; Ro=(math.pi/2,0,0)
    if hole:
        for i in range(teeth//2): a=2*math.pi*(i+.5)/(teeth//2); body=body.difference(shapely.Point(math.cos(a)*R*(r0+.99)/2,math.sin(a)*R*(r0+.99)/2).buffer(R*.055,24))
    solidpoly(body.buffer(-.018),ext,.018,m,(cx,y,cz),Ro); solidpoly(p.buffer(-.02).difference(p.buffer(-.055)),.02,0,rim,(cx,y-ext-.02,cz),Ro)
    if hole: solidpoly(q.buffer(.05).difference(q.buffer(.015)),.02,0,rim,(cx,y-ext-.02,cz),Ro)
    if back: solidpoly((p if 1 else p).buffer(.05).difference(q.buffer(-.05)) if hole else p.buffer(.05),ext*.4,.01,back,(cx,y+ext*1.2,cz),Ro)
def ffi(part):
    pk=lambda: mat('pk','#ff2fb4',.4,0,'#ff2fb0',5); cy=lambda: mat('cy','#30f0ff',.4,0,'#18d8ff',4); bk=mat if 0 else None
    if part in('gear1','gear2','head'):
        reset(800,800,32); studio(1)
        if part=='gear1': gear(1.2,12,scuff(mat('go','#c87808',.2,.7,coat=.5)),rim=pk(),back=mat('bk','#2a0636',.3,.4))
        if part=='gear2': gear(1.2,9,scuff(mat('gc','#1a8aa8',.2,.7,coat=.5)),r0=.40,rim=cy(),back=mat('bk','#04202c',.3,.4),ext=.2)
        if part=='head': n,p,pv=HEAD[1]; glb(n,p,(0,0,0),(math.radians(-3),0,math.radians(-8)),2.35,pv)
        if part=='head': lights(1,0,0)
        else: light('AREA',(0,-5,0),(0,0,0),'#fff0dc',14,5); light('AREA',(0,-1.2,3),(0,0,0),'#ffffff',12,3)
        camera((0,-9,0),(0,0,0),50,ortho=3.1)
    else:
        reset(1500,581,32); studio(1); go=scuff(grade(mat('go','#ffb21e',.2,.65,coat=.5),'#ff8a00','#ffe23c',0,1)); x=0; W=0
        for ch in 'FUN FACTORY':
            if ch==' ': x+=.34; continue
            w,_=glyph(ch,x,1.,0,go,pk.m if hasattr(pk,'m') else setattr(pk,'m',pk()) or pk.m,ext=.12,tube=.034,back=pk.b if hasattr(pk,'b') else setattr(pk,'b',mat('bk','#2a0636',.3,.4)) or pk.b); x+=w+.08
        word3d('INTERACTIVE',.26,x/2,-.05,-.52,mat('tx','#fff',.4,0,'#ffffff',1),cy(),.55); lights(1,x/2,.3); camera((x/2,-9,.1),(x/2,0,.24),50); bpy.context.scene.camera.data.angle=2*math.atan((x+.6)/2/9)
    render('ffi_'+part); bloom('ffi_'+part,S+'bl/ffi_%sb.png'%part,.014,.55,.72 if part=='text' else .93)
if __name__=='__main__':
    for j in sys.argv[3:]:
        a,_,b=j.partition(':'); w=int(sys.argv[1])
        if a=='title':
            k=int(b); reset(w,int(w*.42),int(sys.argv[2])); W=title(k); cx=W/2; lights(k,cx,.8); studio(k); camera((cx-.2,-9,.25),(cx,0,.95),50); bpy.context.scene.camera.data.angle=2*math.atan((W+.8)/2/9); render('title%d'%k); bloom('title%d'%k,S+'bl/title%db.png'%k,.016,.5)
        if a=='full':
            k=int(b); reset(w,int(w*.66),int(sys.argv[2])); W=title(k,neon=False); cx=W/2; cast(k,W); lights(k,cx,1.2,1.25); studio(k); hh=1.86 if k!=3 else 1.98; camera((cx,-11,hh+.1),(cx,0,hh),50); bpy.context.scene.camera.data.angle=2*math.atan((W+.9)/2/11); render('full'+b); bloom('full'+b,S+'bl/full%sb.png'%b,.013,.45)
        if a=='icon': icon(int(b),w)
        if a=='l1': load1(int(b),w)
        if a=='l4': load4(int(b),w)
        if a=='ffi': ffi(b)
