"""Pixelová grafika miniher hry 4 (mřížka 320x180, uloženo 4x). Použití: python3 mini_art_generator.py ui/mini"""
import sys,os
import numpy as np
from PIL import Image,ImageDraw,ImageFont
OUT=sys.argv[1]; HERE=os.path.dirname(os.path.abspath(__file__)); K=4
hx=lambda c:tuple(int(c[i:i+2],16) for i in(1,3,5))
def mul(c,f): return tuple(int(max(0,min(255,v*f))) for v in (hx(c) if isinstance(c,str) else c[:3]))
class Pic:
    def __init__(s,w,h,bg=None): s.i=Image.new('RGBA',(w,h),(0,0,0,0) if bg is None else mul(bg,1)+(255,)); s.d=ImageDraw.Draw(s.i); s.w,s.h=w,h
    def r(s,x,y,w,h,c,a=255):
        if w>0 and h>0:
            if a<255:
                o=Image.new('RGBA',s.i.size,(0,0,0,0)); ImageDraw.Draw(o).rectangle((x,y,x+w-1,y+h-1),fill=mul(c,1)+(a,)); s.i.alpha_composite(o)
            else: s.d.rectangle((x,y,x+w-1,y+h-1),fill=mul(c,1)+(255,))
    def b(s,x,y,w,h,c,sh=.78,hl=1.16): # stínovaný díl
        s.r(x,y,w,h,c)
        if w>2: s.r(x+w-1,y,1,h,mul(c,sh)); s.r(x,y,1,h,mul(c,hl))
        if h>2: s.r(x,y+h-1,w,1,mul(c,sh)); s.r(x,y,w,1,mul(c,hl))
    def outline(s,c=(16,8,20)):
        a=np.array(s.i); m=a[...,3]>128; n=np.zeros_like(m); n[1:]|=m[:-1]; n[:-1]|=m[1:]; n[:,1:]|=m[:,:-1]; n[:,:-1]|=m[:,1:]; a[n&~m]=c+(255,); s.i=Image.fromarray(a); s.d=ImageDraw.Draw(s.i); return s
    def noise(s,amt=5,seed=1):
        a=np.array(s.i).astype(int); a[...,:3]+=np.random.default_rng(seed).integers(-amt,amt+1,a.shape[:2])[...,None]; s.i=Image.fromarray(np.clip(a,0,255).astype('uint8')); s.d=ImageDraw.Draw(s.i)
    def t(s,x,y,tx,c,sz=8): f=ImageFont.truetype(HERE+'/../fonts/mono.ttf',sz); s.d.fontmode='1'; s.d.text((x,y),tx,font=f,fill=mul(c,1)+(255,),anchor='mm')
    def save(s,n): s.i.resize((s.w*K,s.h*K),Image.NEAREST).save(f'{OUT}/{n}.png',optimize=True)
W,H=56,72; CX,FY=28,70
# ---------- postavy: list snímků vedle sebe, klouby v rameni, lokti, kyčli a koleni
# 0-1 klid (dech, mrknutí) · 2-9 chůze · 10-11 mávání · 12-13 mluví · 14-17 tanec · 18 sahá/drží
N=19; from math import sin,cos,pi
def limb(p,x,y,l1,l2,a1,a2,w,c,end=None,eh=3,band=None):
    """dvoudílná končetina; úhly od svislice (+ dopředu), vrátí konec"""
    pts=[(x+sin(a1)*i,y+cos(a1)*i) for i in range(l1)]; ex,ey=x+sin(a1)*l1,y+cos(a1)*l1; pts+=[(ex+sin(a2)*i,ey+cos(a2)*i) for i in range(l2)]
    for q in pts: p.r(round(q[0]-w/2),round(q[1]),w,2,c)
    for q in pts: p.r(round(q[0]-w/2),round(q[1]),1,2,mul(c,1.14)); w>2 and p.r(round(q[0]-w/2)+w-1,round(q[1]),1,2,mul(c,.8))
    if band: p.r(round(ex-w/2),round(ey),w,2,band)
    X,Y=ex+sin(a2)*l2,ey+cos(a2)*l2
    if end: p.b(round(X-w/2),round(Y)-1,w+(1 if w<4 else 0),eh,end)
    return X,Y
def pose(k):
    """nohy (kyčel, koleno)x2, ruce (rameno, loket)x2, pohup, mrknutí, ústa"""
    d=dict(l=[(0,0),(0,0)],a=[(-.06,.04),(.06,.1)],bob=0,blink=False,talk=False,tilt=0)
    if k==1: d.update(bob=1,blink=True)
    elif 2<=k<=9:
        f=(k-2)/8*2*pi; L=[]; A=[]
        for o in(0,pi): h=.62*sin(f+o); kn=max(0,cos(f+o))*.95; L.append((h,h-kn)); A.append((-.55*sin(f+o),-.55*sin(f+o)+.35))
        d.update(l=L,a=A,bob=round(abs(sin(f))*1.6))
    elif k in(10,11): d.update(a=[(-.06,.04),(2.5,2.9 if k==10 else 2.1)],bob=k-10)
    elif k in(12,13): d.update(a=[(-.1,.5),(.35,1.7 if k==12 else 1.2)],talk=k==12)
    elif k>=14 and k<18: q=k-14; up=(2.3,2.8); dn=(-.6,.5); d.update(a=[(-2.3,-2.8),dn] if q<2 else [dn,up],l=[(.35,-.3),(0,0)] if q%2 and q<2 else ([(0,0),(.35,-.3)] if q%2 else [(-.12,-.12),(.12,.12)]),bob=2 if q%2 else 0,tilt=-1 if q<2 else 1,talk=q%2==0)
    elif k==18: d.update(a=[(.95,1.3),(1.0,1.35)])
    return d
def sheet(n,fn):
    im=Image.new('RGBA',(W*N,H),(0,0,0,0))
    for k in range(N): p=Pic(W,H); fn(p,pose(k)); p.outline(); im.paste(p.i,(k*W,0))
    im.resize((W*N*K,H*K),Image.NEAREST).save(f'{OUT}/{n}.png',optimize=True)
def legs(p,d,xs,top,l1,l2,w,c,shoe,sw,sh=3,band=None):
    # stojná noha drží zem: trup klesne/stoupne podle nejnižšího chodidla
    low=max(cos(a)*l1+cos(b)*l2 for a,b in d['l']); up=round(l1+l2-low)
    for i,(x,(a,b)) in enumerate(zip(xs,d['l'])):
        cc=mul(c,.74) if i==0 else c; X,Y=limb(p,x,top+up,l1,l2,a,b,w,cc,band=band); p.b(round(X-w/2),round(Y)-1,sw,sh,mul(shoe,.74) if i==0 else shoe)
    return up
def girl(n,dress,hair,bow,style=0):
    def fn(p,d):
        x=CX; sk='#f2c9a4'; up=legs(p,d,(x-2,x+2),FY-10,4,5,2,sk,'#7a2a4a' if style==0 else '#2a3a6a',4); y=up-(d['bob'] if d['blink'] else 0)*0; F=FY+up; t=d['tilt']
        limb(p,x-4,F-20,4,4,*d['a'][0],2,mul(sk,.8),mul(sk,.8),2)
        p.b(x-5,F-14,10,6,dress); p.b(x-4,F-20,8,8,dress); p.r(x-5,F-9,10,1,'#ffffff'); p.r(x-1,F-19,3,1,'#ffffff'); p.r(x-4,F-14,8,1,mul(dress,.7))
        b=1 if d['blink'] else 0; X=x+t; Y=F-31+b
        sw=-d['l'][1][0]*2.4
        if style: p.r(X-7,Y+1,3,13,hair); p.r(X-8+round(sw*.5),Y+9,3,5,hair); p.r(X+5,Y+1,2,11,mul(hair,.85))
        p.b(X-5,Y,10,11,sk); p.r(X-6,Y-2,12,4,hair); p.r(X-6,Y,2,7,hair); p.r(X+4,Y,2,4,hair); p.r(X-5,Y-3,10,1,mul(hair,1.3)); p.r(X-3,Y+1,3,1,hair)
        if style==0:
            for e in(-1,1): q=X-9 if e<0 else X+6; o=round(sw); p.r(q,Y-2,3,2,bow); p.b(q+(o if e<0 else o//2),Y,3,3,hair); p.b(q+o,Y+3,3,4,hair)
        else: p.r(X-2,Y-4,5,2,bow)
        for q in(X-1,X+3):
            if d['blink']: p.r(q-1,Y+4,2,1,mul(sk,.6))
            else: p.r(q-1,Y+3,2,3,'#ffffff'); p.r(q,Y+4,1,2,'#20141c')
        p.r(X+1,Y+8,2,2 if d['talk'] else 1,'#a03048'); p.r(X-3,Y+7,2,1,'#f0a0a0')
        limb(p,x+4,F-19,4,4,*d['a'][1],2,sk,sk,2)
    sheet(n,fn)
def man(n,shirt,pants,hair,cap=None,tie=None,beard=False):
    def fn(p,d):
        x=CX; sk='#eec09a'; up=legs(p,d,(x-2,x+3),FY-22,10,11,4,pants,'#201818',6); F=FY+up; t=d['tilt']; b=1 if d['blink'] else 0
        limb(p,x-5,F-41,8,8,*d['a'][0],3,mul(shirt,.74),mul(sk,.8),3)
        p.b(x-6,F-42,13,21,shirt); p.r(x+1,F-41,1,18,mul(shirt,.82)); p.r(x-6,F-22,13,1,'#2a1a10'); p.r(x+1,F-22,2,1,'#d8b040')
        if tie: s=round(d['l'][1][0]*1.5); p.r(x+1,F-41,2,5,tie); p.r(x+1-s,F-36,2,4,tie)
        else: p.r(x+3,F-38,3,2,'#e8c84a')
        X=x+t; Y=F-55+b; p.b(X-4,Y,10,13,sk); p.r(X-5,Y-3,11,4,hair); p.r(X-5,Y,2,6,hair); p.r(X-4,Y-4,8,1,mul(hair,1.3))
        for q in(X+1,X+4): p.r(q,Y+5 if d['blink'] else Y+4,1,1 if d['blink'] else 2,'#181018'); p.r(q-1,Y+2,2,1,hair)
        p.r(X+6,Y+6,1,2,mul(sk,.85)); p.r(X+1,Y+10,4,1,'#8a4a3a')
        if beard: p.r(X-3,Y+9,9,4,mul(hair,1.2))
        p.r(X+1,Y+10,4,2 if d['talk'] else 1,'#5a2a20')
        if cap: p.b(X-5,Y-5,11,5,cap); p.r(X+3,Y-1,7,1,mul(cap,.7)); p.r(X+1,Y-4,2,2,'#e8c84a')
        limb(p,x+5,F-41,8,8,*d['a'][1],3,shirt,sk,3)
    sheet(n,fn)
def beast(n,c,belly,kind,eyes=0,empty=False):
    def fn(p,d):
        x=CX; ft=belly if kind=='hollow' else mul(c,.88); up=legs(p,d,(x-4,x+4),FY-19,8,9,6,c,ft,8,4,'#3a3a44'); F=FY+up; t=d['tilt']; b=1 if d['blink'] else 0; hand=belly
        limb(p,x-10,F-37,8,9,*d['a'][0],4,mul(c,.72),mul(hand,.78),4,'#3a3a44')
        p.b(x-9,F-39,18,22,c); p.b(x-5,F-35,10,15,belly)
        if kind=='hollow':
            for q in(-34,-28,-22): p.r(x-8,F+q,2,2,'#77777f'); p.r(x+6,F+q,2,2,'#77777f')
        p.r(x-1,F-31,2,2,'#33222a'); p.r(x-1,F-26,2,2,'#33222a')
        X=x+t*2; hy=F-58+b; p.b(X-9,hy,18,18,c); p.r(X-9,hy+17,18,1,mul(c,.72)); s=round(d['l'][1][0]*2.6)+t
        if kind=='voxie':
            for e in(-1,1): q=X-11 if e<0 else X+7; p.b(q,hy-3,5,5,c); p.r(q+1,hy-1,2,2,belly)
            p.b(X-7,hy-3,14,2,'#141018'); p.b(X-5,hy-10,10,8,'#141018'); p.r(X-5,hy-4,10,1,'#c02a4a'); p.b(X-5,hy+9,10,7,belly); p.r(X-1,hy+9,3,2,'#20141c')
        else:
            def ear(q,h1,s): p.b(q-s,hy-h1,4,h1//2+1,c); p.b(q,hy-h1+h1//2,4,h1-h1//2+1,c); p.r(q+1-s,hy-h1+2,1,h1//2-2,'#f0a8b8'); p.r(q+1,hy-h1+h1//2,1,h1//2-1,'#f0a8b8')
            ear(X-7,15,s)
            if kind=='cocoa': ear(X+3,15,s)
            else: p.b(X+3,hy-9,4,10,c); p.b(X+3,hy-12,9,4,c); p.b(X+9,hy-12+max(0,s),4,5,c)
            p.b(X-4,hy+10,8,6,belly); p.r(X-1,hy+10,2,1,'#e888a0')
        for q in(X-7,X+2):
            if d['blink'] and not empty and eyes==0: p.r(q,hy+7,5,1,mul(c,.5)); continue
            p.r(q,hy+4,5,6 if kind=='cocoa' else 5,'#080608')
            if empty: continue
            if eyes==1: p.r(q,hy+4,5,5,'#ffffff')
            elif kind=='cocoa': p.r(q+1,hy+5,2,2,'#ffffff'); p.r(q+3,hy+8,1,1,'#ffffff')
            elif kind=='voxie': p.r(q,hy+4,5,5,'#ffffff'); p.r(q+3,hy+6,2,2,'#2a3a9a')
            else: p.r(q+3,hy+6,2,2,'#ffffff')
        j=1 if d['talk'] else 0; p.r(X-3,hy+14,6,1+j*2,'#3a1a20')
        for q in range(X-3,X+3,2): p.r(q,hy+15+j,1,1,'#ffffff')
        if kind!='cocoa': p.r(x-4,hy+19-b,3,3,'#c0203a'); p.r(x+1,hy+19-b,3,3,'#c0203a'); p.r(x-1,hy+20-b,2,1,'#8a1028')
        else: p.r(x-6,hy+18-b,12,2,'#ffffff')
        limb(p,x+10,F-37,8,9,*d['a'][1],4,c,hand,4,'#4a4a55')
    sheet(n,fn)
def bunny97(n,c='#b85c34',bow='#ff3a6e',shadow=False,nav4=True):
    """Cocoa 1997: velká kulatá hlava, obří oči, jedno dlouhé svěšené ucho, růžový motýlek"""
    def fn(p,d):
        x=CX; dk=mul(c,.72); up=legs(p,d,(x-4,x+3),FY-15,6,7,4,c,mul(c,.9),7,3); F=FY+up; t=d['tilt']; b=1 if d['blink'] else 0; s=round(d['l'][1][0]*3)+t
        Y=F-52+b; X=x+t
        p.b(X-15,Y-4,14,9,dk); p.b(X-18-s//2,Y+2,9,22,dk); p.b(X-17-s,Y+20,10,18,dk); p.r(X-15-s,Y+34,6,4,c)
        limb(p,x-6,F-29,6,7,*d['a'][0],3,dk,dk,3)
        p.b(x-6,F-29,13,15,c); p.b(x-4,F-24,9,9,mul(c,1.18))
        p.b(X-11,Y+2,22,17,c); p.b(X-9,Y,18,21,c); p.r(X-8,Y+1,16,19,c); p.r(X-10,Y+3,20,15,c)
        if not shadow: p.b(X-7,Y-4,13,4,'#ffffff'); p.r(X-9,Y-2,17,2,'#ffffff')
        for q in(X-8,X+2):
            if d['blink']: p.r(q,Y+10,7,1,'#2a120a'); continue
            if shadow: p.r(q+2,Y+8,2,2,'#ffffff'); continue
            p.r(q,Y+6,7,8,'#2a120a'); p.r(q+1,Y+5,5,10,'#2a120a'); p.r(q+1,Y+6,5,8,'#ffffff'); p.r(q+2,Y+7,4,7,'#0c0a0c'); p.r(q+2,Y+7,2,2,'#ffffff')
        if not shadow: p.r(X-1,Y+13,3,2,'#3a160c'); p.r(X-2,Y+16,5,3 if d['talk'] else 1,'#3a160c')
        elif d['talk']: p.r(X-3,Y+15,7,2,'#ffffff')
        if not shadow: p.b(x-7,F-31,6,6,bow); p.b(x+2,F-31,6,6,bow); p.b(x-1,F-30,3,4,mul(bow,.75))
        limb(p,x+7,F-28,6,7,*d['a'][1],3,c,c,3)
    sheet(n,fn)
girl('ema','#ea78b4','#6a3a1c','#ff4a9a'); girl('anicka','#5a90e0','#e8c860','#ffffff',1); girl('kida','#6ac070','#2a1a14','#f0e040',1); girl('kidb','#e8a040','#a04a20','#40c0e0')
man('father','#3f66b8','#2a3050','#4a3020',None,'#c02a4a'); man('d','#77777f','#2c2c36','#2a2424','#22305e')
beast('voxie','#8a5a2c','#c99f6c','voxie'); beast('hollow','#e6c448','#f4ead4','hollow'); beast('hollowe','#e6c448','#f4ead4','hollow',1); beast('hollows','#c8aa40','#d8ceb8','hollow',0,True); bunny97('cocoa')
# loutka DJ Rewind
p=Pic(64,H); x=32
for q in(x-6,x+2):
    for k in range(6): p.r(q,FY-22+3*k,4,3,['#6a3ab4','#221f56'][k%2])
    p.b(q-1,FY-4,7,3,'#8a46d8'); p.r(q-1,FY-1,7,1,'#e8bc28')
p.b(x-9,FY-42,18,20,'#3a2a78'); p.b(x-6,FY-38,12,12,'#141018'); p.r(x-2,FY-34,4,4,'#8a46d8'); p.r(x-4,FY-33,1,2,'#554a70')
for e in(-1,1):
    for k in range(7): p.r(x+e*(11+3*k)-1,FY-41-(k*k)//4,3,3,['#6a3ab4','#221f56'][k%2]); p.r(x+e*(11+2*k)-1,FY-30+k*2,3,3,['#221f56','#6a3ab4'][k%2])
    p.b(x+e*31-2,FY-54,4,5,'#ece6d8'); p.b(x+e*25-2,FY-16,4,5,'#ece6d8')
p.b(x-10,FY-62,20,19,'#ece6d8'); [p.r(q,FY-57,6,6,'#0c0810') for q in(x-8,x+2)]; [p.r(q+2,FY-55,2,2,'#ffffff') for q in(x-8,x+2)]; p.r(x-7,FY-49,14,4,'#ffffff'); [p.r(q,FY-49,1,3,'#0c0810') for q in range(x-6,x+7,2)]; p.r(x-9,FY-50,2,4,'#f070c8'); p.r(x+7,FY-50,2,4,'#f070c8')
p.b(x-13,FY-59,3,12,'#141018'); p.b(x+10,FY-59,3,12,'#141018'); p.b(x-10,FY-65,20,4,'#8a46d8'); p.b(x-6,FY-69,14,4,'#3a2a78'); p.r(x+9,FY-68,3,3,'#f0e2a0'); p.outline(); p.save('dj')
# drobnosti
def it(n,w,h,f): q=Pic(w,h); f(q); q.outline(); q.save('i_'+n)
for n,c in(('balloon0','#e84848'),('balloon1','#48a0e8'),('balloon2','#e8c848')): it(n,14,30,lambda q:(q.b(3,2,8,10,c),q.r(4,3,2,3,'#ffffff'),q.r(6,12,2,2,c),q.r(6,14,1,14,'#d8d8d8')))
for n,c in(('ball0','#e84848'),('ball1','#48a0e8'),('ball2','#e8c848'),('ball3','#48c068')): it(n,9,9,lambda q:(q.b(2,1,5,7,c),q.b(1,2,7,5,c),q.r(3,2,1,1,'#ffffff')))
for n,c in(('pen0','#8a46d8'),('pen1','#f0c838'),('pen2','#3a7ae0'),('pen3','#f060a8')): it(n,16,8,lambda q:(q.b(1,2,10,4,c),q.r(11,3,2,2,'#f0d8a8'),q.r(13,3,1,1,c)))
it('glove',12,14,lambda q:(q.b(2,5,8,7,'#e6c448'),[q.b(2+2*k,1,2,5,'#e6c448') for k in range(4)]))
it('bow',14,9,lambda q:(q.b(1,1,5,7,'#ff4a9a'),q.b(8,1,5,7,'#ff4a9a'),q.b(5,3,4,3,'#ffa0c8')))
it('key',14,8,lambda q:(q.b(1,1,5,6,'#e8c84a'),q.r(2,3,2,2,'#201810'),q.r(6,3,7,2,'#e8c84a'),q.r(10,5,1,2,'#e8c84a'),q.r(12,5,1,2,'#e8c84a')))
it('paper',14,18,lambda q:(q.b(1,1,12,16,'#f4eee0'),[q.r(3,4+3*k,8,1,'#8a8a96') for k in range(4)]))
it('sign',54,14,lambda q:(q.b(1,1,52,12,'#c02828'),q.r(3,3,48,8,'#f4eee0'),q.t(27,7,'OUT OF ORDER','#c02828',6)))
it('slice',14,12,lambda q:(q.b(1,4,12,7,'#f4d8a0'),q.r(1,3,12,2,'#ff90c0'),q.r(6,0,2,3,'#e83848')))
it('button',9,9,lambda q:(q.b(1,1,7,7,'#201820'),q.r(3,3,1,1,'#ffffff'),q.r(5,5,1,1,'#ffffff')))
it('thread',10,12,lambda q:(q.b(1,1,8,2,'#a87840'),q.b(2,3,6,6,'#e8d8c0'),q.b(1,9,8,2,'#a87840')))
it('cloth',16,10,lambda q:(q.b(1,2,14,7,'#5a3a2a'),q.r(3,4,10,1,'#7a5440')))
it('plush',18,22,lambda q:(q.b(1,4,4,14,'#8a4426'),q.b(5,12,8,8,'#b85c34'),q.b(4,3,10,10,'#b85c34'),q.r(6,2,6,2,'#ffffff'),q.r(6,8,2,3,'#080608'),q.r(10,8,2,3,'#080608'),q.r(6,8,1,1,'#ffffff'),q.r(10,8,1,1,'#ffffff'),q.r(6,13,6,2,'#ff3a6e')))
it('hands',60,40,lambda q:[(q.r(x,0,2,h,'#6a3ab4'),q.b(x-2,h,6,5,'#ece6d8'),[q.r(x-2+2*j,h+5,1,4,'#ece6d8') for j in range(4)]) for x,h in((6,18),(20,26),(36,22),(52,28))])
it('lid',44,10,lambda q:(q.b(1,3,42,6,'#3f5a48'),q.b(18,1,8,3,'#2a3c30')))
it('candle',5,14,lambda q:(q.b(1,6,3,7,'#ffffff'),q.r(2,1,1,4,'#ffd040'),q.r(1,3,3,2,'#ff9030')))
# ---------- pozadí
def floor(p,a,b,y=150,c=10):
    for j in range(3):
        for i in range(p.w//c+1): p.r(i*c,y+j*c,c,c,mul(a if (i+j)%2 else b,1-.10*j))
    p.r(0,y,p.w,1,'#120a16')
def grad(p,c1,c2,y0,y1):
    for y in range(y0,y1): f=(y-y0)/(y1-y0); p.r(0,y,p.w,1,tuple(int(a+(b-a)*f) for a,b in zip(hx(c1),hx(c2))))
def table(p,x,cake=False,w=40):
    p.b(x,126,w,4,'#f0e8dc'); p.r(x,130,w,5,'#ea78b4'); [p.r(x+i,135,4,2,'#ea78b4') for i in range(0,w,8)]; p.b(x+5,137,2,13,'#8a8a96'); p.b(x+w-7,137,2,13,'#8a8a96')
    for i in(6,w-10): p.b(x+i,119,5,7,'#e84898'); p.r(x+i+1,116,3,3,'#f0c848')
    if cake: p.b(x+12,114,16,12,'#f4d8a0'); p.r(x+12,114,16,3,'#ff90c0'); p.r(x+12,120,16,1,'#ff90c0')
def cab(p,x,c,sc):
    p.b(x,92,26,58,c); p.b(x+3,99,20,17,'#0a0810'); p.r(x+5,101,16,13,sc); [p.r(x+6+(i*5)%13,102+(i*3)%10,2,2,'#ffffff') for i in range(5)]; p.b(x+1,118,24,5,mul(c,1.3)); p.r(x+5,119,2,2,'#ff4040'); p.r(x+9,119,2,2,'#40ff60'); p.r(x+17,117,2,4,'#dddddd'); p.b(x+2,92,22,5,'#ffe46b'); p.b(x+7,130,12,10,mul(c,.6))
def party(n,W_,wall1,wall2,lit=1.):
    p=Pic(W_,180); grad(p,wall1,wall2,0,150)
    for i in range(0,W_,20): p.r(i,14,10,96,mul(wall2,1.13)); p.r(i,14,1,96,mul(wall2,1.3))
    p.r(0,0,W_,12,mul(wall1,.6)); [ (p.r(i,12,18,2,'#d0b8e8'),p.r(i+6,10,6,2,'#8a7a9a')) for i in range(24,W_,70)]
    p.b(0,108,W_,5,'#ffd040'); [p.r(i,109,6,3,'#e04060') for i in range(0,W_,12)]; p.r(0,113,W_,37,mul(wall1,.75)); [p.r(i,113,1,37,mul(wall1,.6)) for i in range(0,W_,16)]
    for i in range(0,W_,4): y=20+int(6*np.sin((i%80)/80*np.pi)); p.r(i,y,2,1,'#40304a'); (i%12==0) and p.r(i,y+1,3,3,['#ffe070','#ff80b0','#80d0ff','#90f0a0'][(i//12)%4])
    return p
def pit(p,x,w=84):
    p.b(x-4,96,4,54,'#e84848'); p.b(x+w,96,4,54,'#48a0e8'); p.r(x,97,w,2,'#e8c848'); [p.r(x+i,99,1,24,'#6a5a7a') for i in range(0,w,6)]; [p.r(x,99+j,w,1,'#6a5a7a') for j in range(0,24,6)]
    r=np.random.default_rng(5)
    for y in range(120,146,4):
        for i in range(0,w,5): p.b(x+i+(y//4%2)*2,y+int(r.integers(-1,2)),5,5,['#e84848','#48a0e8','#e8c848','#48c068','#c060d8'][r.integers(5)])
def pitfront(n,w=92):
    p=Pic(w,60)
    r=np.random.default_rng(6)
    for y in range(32,60,4):
        for i in range(4,w-5,5): p.b(i+(y//4%2)*2,y+int(r.integers(-1,2)),5,5,['#e84848','#48a0e8','#e8c848','#48c068','#c060d8'][r.integers(5)])
    p.b(0,40,w,20,'#4a68c8'); [p.r(i,44,6,12,'#6a88e8') for i in range(6,w,14)]; p.save('f_'+n)
p=party('party',640,'#3c1a50','#5a2a70'); floor(p,'#e8e0d4','#2a2030')
table(p,70); table(p,150); cab(p,236,'#2a3a8a','#40ff90'); cab(p,268,'#8a2a4a','#40a0ff'); table(p,330); table(p,404)
p.b(480,118,160,32,'#7a4a24'); p.r(480,118,160,3,'#a87840'); [p.r(i,122,1,28,'#5a3418') for i in range(480,640,14)]; p.r(480,30,160,88,'#2a0c30'); grad2=[p.r(480+i,38,6,80,mul('#8a1a30',.8+.3*(i//8%2))) for i in range(0,160,8)]
[p.b(q,24,16,94,'#c02238') for q in(478,626)]; p.b(474,20,166,12,'#d83048'); [p.b(480+i*18,30,12,7,'#d83048') for i in range(9)]; p.b(500,3,84,17,'#201030'); p.t(542,12,"VOXIE'S",'#ffe46b',14); [p.r(484+i*13,146,3,2,'#ffe070') for i in range(12)]
p.b(200,54,24,32,'#f0c040'); p.b(203,58,18,20,'#7a1f5c'); p.b(205,64,6,12,'#8a5a2c'); p.b(213,62,6,14,'#e6c448'); p.t(212,82,'SHOW','#7a1f5c',7); p.noise(3); p.save('bg_party')
p=party('arcade',640,'#1c2050','#2a3a78'); floor(p,'#5a4a8a','#2a2450')
for i,x in enumerate((60,94,128,196,230,300,334)): cab(p,x,['#2a3a8a','#8a2a4a','#2a7a5a','#8a5a20','#5a2a8a'][i%5],['#40ff90','#40a0ff','#ffd040','#ff60a0'][i%4])
pit(p,430); p.b(560,60,50,90,'#4a3020'); p.b(564,64,42,86,'#6a4830'); p.r(600,106,3,3,'#e8c848'); p.b(566,44,38,12,'#201030'); p.t(585,50,'CLOSED','#ff5060',9); [p.b(430+i*3,60+(i%3),20,16,'#e8803a') for i in range(0,1)]
p.b(424,56,100,18,'#e8803a'); p.r(424,60,100,3,'#ffb070'); [p.r(424+i,56,1,18,'#b85a20') for i in range(0,100,10)]; p.b(404,56,20,52,'#e8803a'); p.b(520,56,18,52,'#e8803a'); p.noise(3); p.save('bg_arcade')
pitfront('pit')
# trubky
p=Pic(640,180); grad(p,'#14102a','#241c44',0,180)
for x0,c in((0,'#e8803a'),(160,'#3aa0e8'),(320,'#48b868'),(480,'#d8486a')):
    p.r(x0,70,160,80,mul(c,.55)); p.r(x0,64,160,8,c); p.r(x0,66,160,2,mul(c,1.3)); p.r(x0,150,160,10,c); p.r(x0,152,160,2,mul(c,1.3)); p.r(x0,160,160,20,mul(c,.35)); p.b(x0-3,60,8,104,mul(c,1.1)); [p.r(x0+30+i*50,92,20,20,'#0c0a18') for i in range(3)]; [p.r(x0+32+i*50,94,16,16,mul(c,.4)) for i in range(3)]
for i in range(9): p.r(388+i*5+(2 if i%5==4 else 0),122,1,9,'#e8e0d0')
p.d.line((386,130,410,122),fill=(232,224,208,255)); p.t(452,128,'EMA','#e8e0d0',12); p.noise(4); p.save('bg_tubes')
# pokojík
def bedroom(n,night):
    p=Pic(320,180); grad(p,'#c878a8' if not night else '#5a2f62','#e89ac0' if not night else '#8a4a86',0,150); w=mul('#8a4a86' if night else '#e89ac0',1.1)
    [p.r(i,0,9,112,w) for i in range(0,320,18)]; [p.r(i+4,20+(i//18%3)*26,2,2,'#e8609a') for i in range(0,320,18)]; p.b(0,110,320,4,'#f0e4ec' if not night else '#a890b8'); p.r(0,114,320,36,'#e8d4e0' if not night else '#7a628e'); [p.b(i,118,22,28,'#f0e0ea' if not night else '#8a72a0') for i in range(6,320,28)]
    [p.r(0,150+4*j,320,4,mul('#7a4a30' if night else '#a86a44',1-.05*j)) for j in range(8)]; [p.r((i*37)%320,150+(i%8)*4,1,4,'#4a2a1c') for i in range(40)]
    p.b(120,40,64,56,'#f4ecf4'); p.r(124,44,56,48,'#0a1024' if night else '#a8d8f8'); p.r(151,44,2,48,'#f4ecf4'); p.r(124,67,56,2,'#f4ecf4'); [p.b(q,34,12,66,'#8a5ac0') for q in(112,180)]; p.b(108,32,88,6,'#a878e0')
    if not night: p.b(130,50,12,12,'#ffe46b')
    p.b(222,112,84,8,'#f4e8f0'); p.b(226,120,78,18,'#b070d0'); [p.b(226+i*13,120+(j*9),13,9,['#e88ab8','#b88ae0','#f0d070','#90c8f0'][(i+j)%4]) for i in range(6) for j in range(2)]; p.b(300,84,8,66,'#f4ecf4'); p.b(222,104,6,46,'#f4ecf4'); p.b(280,106,18,8,'#ffffff'); p.r(226,138,74,12,'#1a0c20')
    p.b(66,112,42,4,'#f4ecf4'); p.b(68,116,4,34,'#e0d0e0'); p.b(102,116,4,34,'#e0d0e0'); p.b(74,98,26,14,'#ee6aa8'); p.b(77,103,6,6,'#201828'); p.b(91,103,6,6,'#201828'); p.r(85,104,4,3,'#d8d0e0')
    p.b(12,52,40,98,'#f0e4f0'); p.b(15,56,16,90,'#e0c8e0'); p.b(33,56,16,90,'#e0c8e0'); p.r(29,100,2,3,'#c9a24c'); p.r(33,100,2,3,'#c9a24c'); p.noise(3); p.save(n)
bedroom('bg_bed',True); bedroom('bg_morning',False)
# dílna 1980
p=Pic(320,180); grad(p,'#23232c','#3a3a46',0,150); [p.r(i,0,1,150,'#1c1c24') for i in range(0,320,32)]; [p.r(0,j,320,1,'#1c1c24') for j in range(30,150,30)]; floor(p,'#33333c','#26262e'); p.t(62,28,'VOXIEWORKS 1980','#d8d0c0',11)
p.b(10,112,84,5,'#8a5a30'); p.b(14,117,4,33,'#5a3818'); p.b(86,117,4,33,'#5a3818'); p.b(20,100,14,12,'#c03030'); p.b(40,106,20,6,'#8a8a96'); p.b(66,96,14,16,'#e6c448'); [p.b(16+i*16,60,3,24,'#9a9aa6') for i in range(5)]; p.b(12,56,82,3,'#5a3818')
p.b(176,144,46,6,'#5a5a68'); p.b(170,40,3,106,'#5a5a68'); p.b(170,40,30,3,'#5a5a68'); p.b(272,84,28,40,'#7a7a86'); p.b(275,87,22,34,'#40404a'); p.r(284,92,4,18,'#1a1a20'); p.t(286,78,'POWER','#ffd040',8); p.b(112,66,40,76,'#4a4a58'); p.r(131,70,2,68,'#2a2a34'); p.r(127,100,2,5,'#e8c84a')
p.b(150,0,2,20,'#101014'); p.b(138,20,26,6,'#d0d0c0'); p.r(142,26,18,2,'#fff4c0'); p.noise(4); p.save('bg_work')
# parkoviště
p=Pic(640,180); grad(p,'#0a0c1c','#1c2238',0,150); p.b(0,46,470,104,'#4a3040'); [p.r(0,j,470,1,'#38222e') for j in range(52,150,6)]; [p.r((i*13+(j%2)*6)%470,52+j*6,1,6,'#38222e') for j in range(16) for i in range(0,37)]; p.b(120,24,150,20,'#201030'); p.t(195,34,"VOXIE'S FUN FACTORY",'#ffe46b',12)
for k in range(5): p.b(40+k*86,74,48,50,'#201820'); p.r(43+k*86,77,42,44,'#e8b850'); p.r(43+k*86,77,42,8,'#f8d880')
p.b(520,20,3,130,'#30303c'); p.b(500,18,24,4,'#30303c'); p.r(500,22,14,2,'#fff0b0'); [p.r(0,150+j,640,1,mul('#262a38',1-.012*j)) for j in range(30)]; [p.r(i,160,40,2,'#c8c8b0') for i in range(20,640,80)]
p.b(556,122,78,18,'#8a2030'); p.b(572,108,44,15,'#8a2030'); p.r(576,111,16,10,'#203048'); p.r(596,111,16,10,'#203048'); [p.b(q,134,16,16,'#101014') for q in(564,610)]; [p.b(q+5,139,6,6,'#a0a0b0') for q in(564,610)]; p.r(554,126,4,5,'#fff0b0'); p.noise(4); p.save('bg_park')
# domeček pro panenky
p=Pic(320,180,'#1a0c22'); p.d.polygon([(10,52),(160,2),(310,52)],fill=mul('#8a5ac0',1)+(255,)); p.b(10,52,300,98,'#f4ecf4')
for i,(c,c2) in enumerate((('#e88ab8','#f0a8cc'),('#88b8e8','#a8d0f0'),('#e8c870','#f0d890'))): X=14+i*99; p.r(X,56,94,94,c); [p.r(X+j,56,6,94,c2) for j in range(0,94,14)]; p.b(X+38,66,18,20,'#f4ecf4'); p.r(X+40,68,14,16,'#0a1024'); p.b(X+44,96,3,4,'#fff0a0'); p.b(X+40,100,11,8,'#fff0a0'); p.b(X+45,108,2,42,'#8a6a50')
p.b(20,130,26,20,'#b070d0'); p.b(76,122,20,28,'#f4ecf4'); p.b(120,136,22,14,'#a87040'); p.b(176,126,24,24,'#d85a80'); p.b(220,128,20,22,'#90c070'); p.b(276,118,24,32,'#a87040'); p.r(0,150,320,30,'#3a2030'); p.noise(3); p.save('bg_doll')
# kancelář
p=Pic(320,180); grad(p,'#3a2a22','#54402f',0,150); [p.r(i,0,1,108,'#463426') for i in range(0,320,16)]; p.b(0,106,320,5,'#2c1c12'); floor(p,'#5a3a26','#4a2e1e'); p.b(196,116,84,6,'#8a5a30'); p.b(200,122,76,28,'#6a4424'); [p.b(204+i*36,126,30,20,'#7a5230') for i in range(2)]; p.b(214,102,18,14,'#c8c0a8'); p.r(216,104,14,10,'#204030'); p.b(250,108,12,8,'#f4eee0'); p.b(120,48,34,26,'#c9a24c'); p.r(123,51,28,20,'#a8c8e8'); p.b(128,58,7,13,'#3f66b8'); p.b(140,62,6,9,'#ea78b4')
p.b(26,36,44,114,'#5a3a22'); p.r(30,40,36,108,'#1a100c'); p.b(24,150,48,2,'#2c1c12'); p.b(290,60,26,90,'#6a6a76'); [p.b(292,64+i*21,22,18,'#7c7c8a') for i in range(4)]; p.noise(4); p.save('bg_office')
# ulička
p=Pic(320,180); grad(p,'#06060e','#14141f',0,150); p.r(0,20,320,130,'#2a2028'); [p.r(0,j,320,1,'#1e161c') for j in range(20,150,7)]; p.b(130,96,92,54,'#2f4a3a'); [p.r(136+i*14,102,2,44,'#243a2e') for i in range(6)]; p.b(126,92,100,5,'#1c2c24'); p.r(130,86,92,7,'#08080a'); p.b(40,70,34,80,'#4a4a56'); p.r(66,110,3,4,'#c8c8d0'); p.b(48,56,16,4,'#fff0b0'); [p.r(0,150+j,320,1,mul('#22222c',1-.012*j)) for j in range(30)]; p.noise(5); p.save('bg_alley')
print(len(os.listdir(OUT)),'souborů')
