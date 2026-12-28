"""Pixelové postavy, věci a pozadí do miniher her 1, 2 a 3 (stejný styl a snímky jako hra 4).
Použití: python3 generator.py [cílová složka]"""
import sys,os,shutil
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(sys.argv[1]) if len(sys.argv)>1 else HERE
SRC=os.path.join(HERE,'../../NaV4_OriginalStory/tools/mini_art_generator.py'); OUT_=ROOT
sys.argv=[SRC,'/tmp/_m4']; os.makedirs('/tmp/_m4',exist_ok=True); _f=__file__; __file__=SRC
exec(compile(open(SRC).read(),SRC,'exec')); __file__=_f; HERE=os.path.dirname(SRC)
def to(d): global OUT; OUT=os.path.join(OUT_,d); os.makedirs(OUT,exist_ok=True)
def cp(*n): [shutil.copy(f'/tmp/_m4/{x}.png',OUT) for x in n]
def dirt(p,seed,cols,n,keep=(),yr=(0,H)):
    """ohoření / špína jen na postavě; klíčové barvy zůstanou"""
    a=np.array(p.i); r=np.random.default_rng(seed); k=[tuple(hx(q)) for q in keep]
    for _ in range(n):
        x,y=int(r.integers(0,p.w-3)),int(r.integers(*yr)); w,h=int(r.integers(1,4)),int(r.integers(1,4)); c=hx(cols[r.integers(len(cols))])
        for yy in range(y,min(y+h,p.h)):
            for xx in range(x,x+w):
                if a[yy,xx,3]>0 and tuple(a[yy,xx,:3]) not in k: a[yy,xx,:3]=c
    p.i=Image.fromarray(a); p.d=ImageDraw.Draw(p.i)
def bear(n,c='#a06428',belly='#dca862',eye='#20c060',bow='#e030c8',mode='',only=None):
    """Voxie 1997 (bez klobouku); mode: '', burnt, shadow, glitch"""
    def fn(p,d):
        x=CX; j='#3a3a48' if mode!='shadow' else c; up=legs(p,d,(x-4,x+4),FY-19,8,9,7,c,mul(c,.75),9,4,j); F=FY+up; t=d['tilt']; b=1 if d['blink'] else 0
        limb(p,x-11,F-37,8,9,*d['a'][0],5,mul(c,.72),mul(c,.6),4,j)
        p.b(x-10,F-39,20,22,c); mode!='shadow' and p.b(x-6,F-33,12,14,belly); X=x+t*2; Y=F-59+b
        for e in(-1,1):
            if mode=='burnt' and e<0:
                for q,cc in((-9,'#d03028'),(-7,'#2a60d0'),(-5,'#e0b020')): p.r(X+q,Y-4+abs(q+7),1,5,cc)
                continue
            q=X-10 if e<0 else X+5; p.b(q,Y-5,5,5,c); mode!='shadow' and p.r(q+1,Y-4,3,3,'#f088a0' if mode!='burnt' else '#4a2a2a')
        p.b(X-10,Y,20,19,c)
        if mode!='shadow': p.r(X-8,Y+3,6,1,mul(c,.6)); p.r(X+2,Y+3,6,1,mul(c,.6)); p.b(X-5,Y+9,11,6,belly); p.r(X-2,Y+8,5,3,'#1a1014'); p.r(X-5,Y+15,11,3+d['talk'],'#3a1418'); [p.r(q,Y+15,2,2,'#fff4e0') for q in range(X-5,X+5,3)]
        for i,q in enumerate((X-8,X+3)):
            if mode=='shadow': p.r(q+2,Y+6,2,2,'#ffffff'); continue
            if mode in('burnt',) and i==1: p.r(q,Y+5,5,5,'#080608'); p.r(q+3,Y+8,1,4,'#d03028'); p.r(q+4,Y+9,1,5,'#2a60d0'); continue
            if mode=='glitch' and i==0: p.r(q,Y+5,5,5,'#080608'); p.r(q+2,Y+7,1,1,'#ffffff'); continue
            if d['blink']: p.r(q,Y+7,5,1,mul(c,.5)); continue
            p.r(q,Y+5,5,5,'#ffffff' if mode!='burnt' else '#180808'); p.r(q+2,Y+6,3,3,eye if mode!='burnt' else '#ff3018'); p.r(q+3,Y+7,1,1,'#102010' if mode!='burnt' else '#ffd0a0')
        if mode!='shadow': p.b(x-6,F-39,5,5,bow); p.b(x+2,F-39,5,5,bow); p.b(x-1,F-38,3,3,mul(bow,.7)); p.r(x,F-31,2,2,'#33222a'); p.r(x,F-26,2,2,'#33222a')
        limb(p,x+11,F-37,8,9,*d['a'][1],5,c,mul(c,.8) if mode!='burnt' else '#8a8a96',4,j)
        if mode=='burnt':
            for q,cc in enumerate(('#d03028','#2a60d0','#e0b020','#30a050')): [p.r(x-5+q*3,F-30+i,1,1,cc) for i in range(0,10+q%2*3)]
            p.r(x-6,F-32,12,3,'#8a8a96'); dirt(p,4,['#120c0c','#1c1210','#2a1a14','#e86a20'],85,('#ff3018','#ffd0a0','#d03028','#2a60d0','#e0b020','#30a050','#ffffff'))
        if mode=='glitch': p.r(X-10,Y,7,6,'#777784'); p.r(X-9,Y+1,2,2,'#404048'); p.r(x+2,F-34,8,7,'#777784'); p.r(x+4,F-32,1,5,'#d03028'); dirt(p,7,[mul(c,.55) and '#5a3a1a','#6a6a74'],26,('#ffffff',))
    sheet(n,fn)
def cater(n,g='#8ae83c',b_='#2a78e0',t_='#20d0a0',mode=''):
    """Squirm: housenka s čepičkou a kytarou; mode '' nebo broken"""
    br=mode=='broken'
    def fn(p,d):
        x=CX; F=FY; f=d['l'][0][0]; w=round(f*4); wob=[round(f*2),0,-round(f*2)]; t=d['tilt']*2; b=1 if d['blink'] else 0
        # ocas a nožičky (střídají se)
        p.b(x-20+w,F-13+abs(w)//2,13,13-abs(w)//2,t_); p.b(x-12,F-16,14,16,b_); p.b(x-8,F-19+b,18,17,g if not br else '#3a8a30'); p.r(x-6,F-13,14,9,t_)
        for i,q in enumerate((-17,-9,0,8)): o=max(0,round((f if i%2 else -f)*4)); p.b(x+q+(o if i%2 else -o),F-6-o,6,6,g)
        X=x+2+t; Y=F-45+b+d['bob']
        p.b(x-7,F-28,17,12,t_); p.r(x-7,F-20,17,2,b_)
        A=d['a']
        if not br: limb(p,x-7,F-26,6,6,*A[0],3,mul(g,.75),mul(g,.75),3)
        else: [p.r(x-9-i,F-26+i,1,2,['#d03028','#e0b020','#2a60d0'][i%3]) for i in range(7)]
        for q in(X-9,X+5): p.b(q,Y-5,5,8,t_)
        p.b(X-10,Y,21,17,b_); p.b(X-7,Y+4,17,13,g); p.b(X-10,Y-3,21,5,'#ffffff' if not br else '#a07850'); [p.r(X-8+i*4,Y-2+i%2,1,1,['#ff4a90','#ffd040','#40a0ff'][i%3]) for i in range(5)]
        for i in range(4): p.r(X-3+i,Y-6-i*2,8-i*2,3,['#ff60a0','#ffe050'][i%2] if not br else ['#8a3020','#a08030'][i%2])
        p.r(X,Y-14,2,2,'#ffffff')
        for q in(X-5,X+3):
            if br: p.r(q,Y+6,5,5,'#101010'); p.r(q+1,Y+7,3,3,'#ff3018'); p.r(q+2,Y+8,1,1,'#ffd0a0'); p.r(q+3,Y+11,1,4,'#d03028')
            elif d['blink']: p.r(q,Y+9,5,1,'#205020')
            else: p.r(q,Y+6,5,6,'#ffffff'); p.r(q+2,Y+7,3,4,'#101418'); p.r(q+2,Y+7,1,1,'#ffffff'); p.r(q,Y+5,5,2,mul(g,.75))
        p.r(X-1,Y+14,6,2 if d['talk'] or br else 1,'#1a4a20')
        if not br:
            for i in range(16): p.r(x+2+i,F-18-i*3//4,3,2,'#5a3018'); 
            p.b(x-6,F-20,12,10,'#1a58d8'); p.b(x-3,F-17,6,5,g); p.b(x+17,F-32,5,4,t_); limb(p,x+9,F-26,5,6,*((-.5,-1.3) if A[1][0]<1 else A[1]),3,g,g,3)
        else:
            [p.r(x+10+i,F-26+i,1,2,['#d03028','#2a60d0','#e0b020'][i%3]) for i in range(7)]; [p.r(X-6-i,Y-3-i,2,2,'#5a3018') for i in range(7)]; p.b(X-20,Y-18,10,9,'#122a70'); p.b(X-17,Y-15,5,4,'#4a8a20')
            dirt(p,9,['#141814','#1a2a4a','#2a4a20','#0c0e14'],80,('#ff3018','#ffd0a0','#d03028','#e0b020','#2a60d0'))
    sheet(n,fn)
def hare(n,c='#8a8a38',mode=''):
    """Hollow Hare: otevřený roztrhaný oblek, žebra, maso, dráty, jedno ucho utržené"""
    sh=mode=='shoreny'
    def fn(p,d):
        x=CX; fl='#a83228' if not sh else '#241414'; bn='#e8d8b0' if not sh else '#5a5048'; up=legs(p,d,(x-4,x+4),FY-19,8,9,5,c,mul(c,.8),8,4,fl); F=FY+up; t=d['tilt']; b=1 if d['blink'] else 0
        limb(p,x-10,F-36,8,9,*d['a'][0],3,mul(fl,.8),bn,4,bn)
        p.b(x-9,F-39,18,22,c); p.r(x-5,F-36,11,17,'#1a0c0c'); [p.r(x-5,F-35+i*3,11,1,bn) for i in range(4)]; p.r(x,F-36,1,15,bn); p.r(x-4,F-23,9,4,fl)
        for i,cc in enumerate(('#d03028','#2a60d0','#e0b020')): [p.r(x-3+i*3+(k%2),F-22+k,1,1,cc if not sh else '#2a2422') for k in range(7)]
        X=x+t*2+1; Y=F-57+b; s=round(d['l'][1][0]*2)
        p.b(X-8-s,Y-13,4,7,c); p.b(X-7,Y-7,4,8,c); p.r(X-6-s,Y-11,1,4,'#6a4a30'); p.b(X+3,Y-3,4,4,c)
        for i,cc in enumerate(('#d03028','#e0b020','#2a60d0')): p.r(X+3+i*2,Y-8+i,1,6,cc if not sh else '#4a4440')
        p.b(X-9,Y,18,18,c); p.r(X+2,Y+1,6,3,mul(c,.5)); p.r(X-7,Y+10,14,7,fl); 
        for q in range(X-6,X+7,2): p.r(q,Y+10,1,3,bn); p.r(q,Y+14-(-1 if d['talk'] else 0),1,2,bn)
        for q in(X-7,X+2): p.r(q,Y+4,5,5,'#0a0808'); 
        if not d['blink']: [p.r(q+2,Y+6,2,2,'#d8ffe0' if not sh else '#ff5020') for q in(X-7,X+2)]
        limb(p,x+10,F-37,8,9,*d['a'][1],4,c,'#8a8a92' if not sh else bn,4,fl)
        dirt(p,12,['#4a5020','#5a5a28','#3a2818'] if not sh else ['#0a0808','#141010','#e86a20'],60,(fl,bn,'#d8ffe0','#ff5020','#0a0808','#1a0c0c'))
    sheet(n,fn)
# ================= HRA 1
to('NaV1'); bear('voxie'); bunny97('cocoa'); cater('squirm'); bear('glitch',mode='glitch'); man('hlidac','#2a4a7a','#20242e','#5a3a20','#22305e'); cp('ema','anicka','kida','kidb','father','d','hollow','hollowe','hollows','voxie'.replace('voxie','i_balloon0'),'i_balloon1','i_balloon2','i_ball0','i_ball1','i_ball2','i_ball3','i_bow','i_key','i_paper','i_slice','i_candle','bg_party','bg_arcade','bg_tubes','f_pit','bg_work','bg_office')
shutil.copy('/tmp/_m4/voxie.png',OUT+'/old_voxie_1979.png')
def cap(p,d):
    # Kapitán Ticket: automat na lístky s kapitánskou čepicí
    x=CX; b=d['bob']; Y=FY-44+b
    for i,q in enumerate((x-6,x+3)): o=max(0,round(d['l'][i][0]*4)); p.b(q,FY-4-o,6,4,'#20242e')
    limb(p,x-11,Y+20,6,6,*d['a'][0],3,'#a02030','#ffffff',3); p.b(x-11,Y+4,22,36-b,'#c8283c'); p.b(x-8,Y+8,16,12,'#0c1418')
    for q in(x-5,x+2): p.r(q,Y+(13 if d['blink'] else 11),3,1 if d['blink'] else 4,'#40ffa0')
    p.r(x-3,Y+17,7,1+d['talk'],'#40ffa0'); p.b(x-8,Y+23,16,8,'#ffe46b'); p.r(x-6,Y+26,12,2,'#c8283c'); p.r(x-4,Y+34,9,2,'#20101a'); p.b(x+1,Y+35,5,6,'#ffe46b')
    p.b(x-10,Y-4,20,7,'#ffffff'); p.b(x-12,Y+2,26,3,'#1a2a5a'); p.r(x-1,Y-2,3,3,'#e8c84a'); limb(p,x+11,Y+20,6,6,*d['a'][1],3,'#c8283c','#ffffff',3)
sheet('kapitan_ticket',cap)
it('listek',18,10,lambda q:(q.b(1,1,16,8,'#ffe46b'),q.r(4,3,10,1,'#c8283c'),q.r(4,6,7,1,'#c8283c')))
it('pizza',20,12,lambda q:(q.b(1,3,18,8,'#e8b050'),q.r(3,4,14,5,'#ffe070'),[q.r(4+i*4,5+i%2*2,2,2,'#d03828') for i in range(4)]))
it('kytara',16,34,lambda q:(q.b(6,1,4,16,'#5a3018'),q.b(5,0,6,4,'#20d0a0'),q.b(2,17,12,15,'#1a58d8'),q.b(5,21,6,6,'#8ae83c')))
it('nota',10,14,lambda q:(q.r(6,1,2,10,'#ffe46b'),q.r(6,1,3,3,'#ffe46b'),q.b(2,9,5,4,'#ffe46b')))
it('cip',16,14,lambda q:(q.b(3,2,10,10,'#1c4a34'),[q.r(1,3+i*3,2,1,'#e0c050') for i in range(3)],[q.r(13,3+i*3,2,1,'#e0c050') for i in range(3)],q.r(6,5,4,4,'#40ff90')))
it('baterka',18,8,lambda q:(q.b(1,2,11,4,'#30303c'),q.b(12,1,4,6,'#9a9aa6'),q.r(16,2,1,4,'#fff0a0')))
it('sekera',14,30,lambda q:(q.b(6,2,3,26,'#8a5a30'),q.b(1,3,8,9,'#c02828'),q.r(1,3,2,9,'#e0e0ea')))
it('kamera',22,16,lambda q:(q.b(1,4,14,9,'#3a3a48'),q.b(15,6,4,5,'#101018'),q.r(3,6,2,2,'#ff3030')))
def backstage(n,burnt=False):
    p=Pic(320,180); grad(p,'#2a2a3a','#44445a',0,150); [p.r(0,j,320,1,'#22222e') for j in range(24,150,18)]; [p.r(i+(j//18%2)*16,j,1,18,'#22222e') for j in range(24,150,18) for i in range(0,320,32)]; floor(p,'#4a4a58','#3a3a46')
    p.b(16,54,96,4,'#6a4a2a'); p.b(16,84,96,4,'#6a4a2a'); [p.b(20+i*18,42,11,12,['#8a5a2c','#b85c34','#8ae83c','#e6c448','#8a8a96'][i]) for i in range(5)]; [p.b(22+i*18,72,12,12,'#4a5a6a') for i in range(5)]
    p.b(130,112,90,6,'#8a8a96'); p.b(136,118,5,32,'#5a5a66'); p.b(209,118,5,32,'#5a5a66'); p.b(150,100,16,12,'#c03030'); p.b(176,104,24,8,'#33333e'); p.b(246,60,54,90,'#5a6070'); p.r(272,62,2,86,'#30343e'); p.t(172,24,'PARTS AND SERVICE','#ffe46b',10); p.noise(4); p.save(n)
backstage('bg_parts')
# ================= HRA 2
to('NaV2'); bear('burnt_voxie','#3a2620','#5a4030',bow='#6a2050',mode='burnt'); bunny97('shadow_cocoa','#17151c',shadow=True); cater('broken_squirm','#4a7a28','#1c3c70','#1c6a50',mode='broken'); bear('shadow_voxie','#17151c',mode='shadow'); man('d_2023','#8e8e94','#34343a','#2a2424'); man('hlidac','#2a4a7a','#20242e','#5a3a20','#22305e'); man('nacelnik_kral','#26365e','#1a2238','#8a8a90','#141c30','#e8c84a',True); man('policista','#3a5490','#1a2238','#4a3020','#1a2850'); man('vezen_hrac','#e87828','#e87828','#5a3a20'); cp('hollow','hollowe','hollows','ema','father','cocoa','i_key','i_paper','bg_work','bg_alley','bg_park'); cater('squirm'); bear('voxie'); man('hasic','#d8a020','#2a2a30','#4a3020','#c02818')
man('duch_vojtecha','#a8c0e8','#7a90b8','#c8d8f0',None,'#8098c8')
def dead(p,d):
    x=CX; g='#6a6a76'; p.b(x-16,FY-9,12,12-3,g); p.b(x-15,FY-15,10,7,'#8a5a2c'); p.r(x-13,FY-12,2,2,'#080608'); p.r(x-9,FY-12,2,2,'#080608'); p.b(x-4,FY-8,14,7,g); [p.r(x-3+i*3,FY-8,1,7,'#3a3a44') for i in range(5)]; p.b(x+10,FY-5,12,3,g); p.b(x+9,FY-9,10,3,g); [p.r(x-2+i*4,FY-10,1,3,['#d03028','#2a60d0','#e0b020'][i%3]) for i in range(4)]
sheet('old_voxie_mrtvy',dead)
it('kanystr',16,20,lambda q:(q.b(2,5,12,14,'#c82828'),q.b(4,1,7,4,'#c82828'),q.r(11,2,3,3,'#3a3a44'),q.r(4,10,8,2,'#ffe46b')))
it('zapalovac',8,14,lambda q:(q.b(2,6,5,7,'#9a9aa6'),q.r(3,1,3,5,'#ff9030'),q.r(4,2,1,3,'#ffe070')))
it('telefon',18,12,lambda q:(q.b(1,1,16,5,'#201820'),q.b(3,5,12,6,'#3a3040'),q.r(6,7,6,3,'#c8c0b0')))
it('pouta',20,10,lambda q:(q.b(1,1,8,8,'#b0b0bc'),q.r(3,3,4,4,'#30303a'),q.b(11,1,8,8,'#b0b0bc'),q.r(13,3,4,4,'#30303a')))
it('kazeta',18,12,lambda q:(q.b(1,1,16,10,'#30303c'),q.r(3,2,12,4,'#f0e0c0'),q.r(5,7,2,2,'#ffffff'),q.r(11,7,2,2,'#ffffff')))
it('ohen0',14,20,lambda q:(q.r(2,9,10,10,'#e84818'),q.r(4,4,6,12,'#ff9030'),q.r(6,9,3,9,'#ffe070'))); it('ohen1',14,20,lambda q:(q.r(2,8,10,11,'#e84818'),q.r(6,2,5,14,'#ff9030'),q.r(5,10,3,8,'#ffe070')))
it('hlava_cocoy',26,24,lambda q:(q.b(1,3,6,18,'#2a1a18'),q.b(5,4,19,18,'#4a2a20'),q.r(9,10,5,7,'#080608'),q.r(17,10,5,7,'#080608'),q.r(5,4,9,5,'#1a1010'),q.r(20,16,1,6,'#d03028'),q.r(7,2,13,3,'#8a7a70')))
it('policejni_auto',88,34,lambda q:(q.b(2,14,84,14,'#e8e8f0'),q.b(20,4,44,11,'#e8e8f0'),q.r(24,6,17,8,'#203048'),q.r(44,6,16,8,'#203048'),q.r(2,20,84,4,'#22408a'),q.b(36,0,6,4,'#ff2828'),q.b(42,0,6,4,'#2850ff'),[(q.b(k,24,12,9,'#101014'),q.r(k+4,27,4,3,'#a0a0b0')) for k in(12,62)],q.r(1,17,3,4,'#fff0b0')))
# ohořelá herna
p=party('x',640,'#1a1214','#2c1e1c'); floor(p,'#4a423e','#1c1616'); table(p,90); cab(p,220,'#2a2228','#0a0a0a'); cab(p,254,'#2a2228','#301010'); r_=np.random.default_rng(8)
for _ in range(500): x,y=int(r_.integers(0,630)),int(r_.integers(12,176)); p.r(x,y,int(r_.integers(2,12)),int(r_.integers(1,5)),['#0c0808','#181010','#241814'][r_.integers(3)])
p.d.polygon([(330,0),(420,0),(396,46),(352,38)],fill=(10,14,30,255)); [p.r(350+i*9,4+i*5%22,1,1,'#ffffff') for i in range(6)]; [p.d.line((q,150,q+34,108),fill=(18,10,8,255),width=5) for q in(150,320,440)]; [p.r(480+i*21,18+(i*13)%16,2,16,'#1a1a22') for i in range(6)]; p.b(500,96,120,54,'#2a1a14'); p.t(560,40,"V  XIE'",'#6a5a30',14); [p.r(int(r_.integers(0,640)),int(r_.integers(120,150)),1,1,'#ff7020') for _ in range(60)]; p.noise(5); p.save('bg_spalena_herna')
p=Pic(320,180); grad(p,'#3a404a','#565e68',0,150); [p.r(0,j,320,1,'#30363e') for j in range(14,150,14)]; [p.r(i+(j//14%2)*14,j,1,14,'#30363e') for j in range(14,150,14) for i in range(0,320,28)]; floor(p,'#5a5e66','#4c5058'); p.b(20,110,90,6,'#8a8a96'); p.b(20,104,90,6,'#c8c8b8'); p.r(24,116,3,34,'#5a5a66'); p.r(104,116,3,34,'#5a5a66'); p.b(140,30,40,26,'#101828'); [p.r(144+i*8,30,2,26,'#8a8a96') for i in range(5)]; p.b(196,112,14,20,'#d8d8e0'); [p.b(226+i*12,8,4,142,'#8a8a96') for i in range(8)]; p.b(226,70,90,5,'#8a8a96'); p.b(292,78,12,14,'#5a5a66'); p.noise(4); p.save('bg_vezeni')
# ================= HRA 3
to('NaV3'); hare('hollow_hare'); hare('hollow_hare_shoreny','#1c1614','shoreny'); man('kroupa','#6a2458','#2c2c32','#3a3634',None,'#d02828',True); man('kroupa_mlady','#48a0f0','#34487a','#4a3020'); man('hlidac','#2a4a7a','#20242e','#5a3a20','#22305e'); man('hasic','#c89020','#2a2a30','#3a2a20','#d02020'); man('d','#8e8e94','#34343a','#2a2424'); bear('voxie_glow',eye='#30ffa0'); bear('shadow_voxie','#17151c',mode='shadow'); man('shadow_d','#17151c','#121016','#17151c'); cp('hollow','hollowe','ema','father','i_key','i_paper'); shutil.copy('/tmp/_m4/voxie.png',OUT+'/old_voxie_1979.png')
it('hasici_pristroj',12,24,lambda q:(q.b(2,6,8,17,'#d02020'),q.b(4,2,4,4,'#30303a'),q.r(8,3,3,2,'#30303a'),q.r(3,12,6,3,'#ffffff')))
it('ventilace',34,22,lambda q:(q.b(1,1,32,20,'#8a8a96'),[q.r(4,4+i*4,26,2,'#1a1a22') for i in range(4)])); it('kamera',22,16,lambda q:(q.b(1,4,14,9,'#3a3a48'),q.b(15,6,4,5,'#101018'),q.r(3,6,2,2,'#ff3030')))
it('vstupenka',20,11,lambda q:(q.b(1,1,18,9,'#a8d050'),q.r(4,3,12,1,'#203010'),q.r(4,6,8,1,'#203010'))); it('bedna',40,56,lambda q:(q.b(1,1,38,54,'#8a5a30'),[q.r(2,10+i*11,36,1,'#4a3018') for i in range(4)],q.b(5,18,30,12,'#e8d8b0'),q.r(8,23,24,2,'#a02020')))
it('ohen0',14,20,lambda q:(q.r(2,9,10,10,'#e84818'),q.r(4,4,6,12,'#ff9030'),q.r(6,9,3,9,'#ffe070'))); it('ohen1',14,20,lambda q:(q.r(2,8,10,11,'#e84818'),q.r(6,2,5,14,'#ff9030'),q.r(5,10,3,8,'#ffe070')))
p=Pic(640,180); grad(p,'#101c14','#24382a',0,150); [p.r(i,12,1,138,'#1a2a20') for i in range(0,640,32)]; p.b(0,116,640,4,'#6a8a3a'); p.r(0,120,640,30,'#142018'); floor(p,'#2a3a30','#18221c'); p.b(200,8,240,26,'#0c140e'); p.t(320,21,'FRIGHTS & HIDES','#a8ff50',18)
for x0 in(40,140,470,560): p.b(x0-4,140,56,10,'#3a3a34'); p.r(x0,56,48,84,'#3a5a50'); p.r(x0+3,58,2,80,'#8ac0a8'); p.b(x0-2,52,52,4,'#c8a848'); p.b(x0+10,143,28,5,'#e8d8a0')
for x0,k,f in((40,'/tmp/_m4/voxie.png',0),(140,'/tmp/_m4/hollows.png',0),(470,OUT+'/voxie_glow.png',10),(560,'/tmp/_m4/cocoa.png',0)):
    im=Image.open(k).crop((f*W*K,0,(f+1)*W*K,H*K)).resize((W,H),0); a=np.array(im); a[...,:3]=(a[...,:3]*.62).astype('uint8'); im=Image.fromarray(a); p.i.alpha_composite(im,(x0+24-28,69))
p.d=ImageDraw.Draw(p.i); cab(p,256,'#2a3a8a','#40ff90'); cab(p,290,'#8a2a4a','#ffd040'); p.b(350,86,60,64,'#0a0c0a'); p.t(380,78,'EXIT','#50ff70',9); [(p.r(i,12,18,2,'#b0ffb0')) for i in range(24,640,90)]; p.noise(4); p.save('bg_muzeum')
# ---------- další mapy
to('NaV3')
p=Pic(640,180); grad(p,'#2a1626','#b0603a',0,150); [p.r(0,150+j,640,1,mul('#2a2620',1-.012*j)) for j in range(30)]; r_=np.random.default_rng(21)
for x0,w,h_ in((30,150,70),(200,70,40),(290,190,92),(500,110,52)):   # zbytky zdí s okny a trámy
    for i in range(0,w,5): t_=h_-int(r_.integers(0,20))-abs(i-w//2)//6; p.r(x0+i,150-t_,5,t_,'#241a1a'); [p.r(x0+i,150-k,5,1,'#160f10') for k in range(4,t_,7)]
    for i in range(18,w-20,40): p.r(x0+i,150-h_+34,18,20,'#7a4430')
for q in((60,60,120,150),(330,40,400,150),(450,150,560,84),(250,150,290,96)): p.d.line(q,fill=(14,9,9,255),width=5)
for _ in range(120): x,w=int(r_.integers(0,630)),int(r_.integers(4,20)); p.b(x,150-int(r_.integers(0,7)),w,6,['#2a1e1c','#1a1212','#3a2a24'][r_.integers(3)])
[p.r(int(r_.integers(0,640)),int(r_.integers(10,176)),1,1,'#ffb060') for _ in range(90)]; p.b(372,112,60,14,'#3a5a20'); p.t(402,119,'FRI  TS','#8ac040',9); p.noise(5); p.save('bg_ruiny')
def office(n,w1,w2,neon,title,screens):
    p=Pic(320,180); grad(p,w1,w2,0,150); p.b(0,112,320,4,neon); floor(p,mul(w2,.9),mul(w2,.6)); p.b(8,50,50,100,'#4a4a56'); p.b(12,54,42,96,'#0c0c12'); p.b(262,50,50,100,'#4a4a56'); p.b(266,54,42,96,'#0c0c12'); p.b(88,114,144,6,'#8a5a30'); p.b(94,120,132,30,'#5a3a22')
    for i in range(screens): x=98+i*42; p.b(x,84,36,28,'#2a2a34'); p.r(x+3,87,30,21,'#1c4a3a'); [p.r(x+3,87+k,30,1,'#2a6a50') for k in range(0,21,3)]; p.r(x+14,112,8,2,'#2a2a34')
    p.b(140,34,40,30,'#f4e8c8'); p.r(143,37,34,24,neon); p.t(160,24,title,neon,9); p.b(236,98,14,16,'#c0c0cc'); [p.r(238,100+k*3,10,1,'#5a5a66') for k in range(5)]; p.noise(4); p.save(n)
office('bg_kancelar','#16201a','#2a3a2e','#a8ff50','SECURITY',3)
p=Pic(320,180); grad(p,'#1c1c22','#33333c',0,150); floor(p,'#3a3a40','#2c2c32'); [p.r(0,j,320,1,'#17171c') for j in range(20,150,16)]
for x0,h_ in((14,46),(62,34),(228,52),(278,38)): p.b(x0,150-h_,40,h_,'#8a5a30'); [p.r(x0+1,150-h_+k,38,1,'#4a3018') for k in range(10,h_,11)]
p.b(120,58,76,92,'#5a5a66'); p.b(125,63,66,87,'#101014'); p.t(158,48,'STORAGE','#a8ff50',10); p.b(110,10,100,12,'#8a8a96'); [p.r(114+i*8,12,4,8,'#1a1a22') for i in range(12)]; p.noise(4); p.save('bg_sklad')
to('NaV1'); office('bg_kancelar','#2a1a38','#3c2850','#ffe46b','NIGHT SHIFT',3)
p=party('x',640,'#2a1640','#40225c'); floor(p,'#6a5a8a','#33264a')
for i,x in enumerate((60,250,440)): p.b(x,56,56,94,'#2a1a14'); p.b(x+4,60,48,90,['#7a4a2a','#4a4a56','#7a4a2a'][i]); p.b(x+4,44,48,11,'#201030'); p.t(x+28,49,['KITCHEN','PARTS','OFFICE'][i],'#ffe46b',8); p.r(x+44,106,3,3,'#e8c848')
for x,c in((150,'#8a5a2c'),(340,'#b85c34'),(540,'#8ae83c')): p.b(x,50,34,42,'#f0c040'); p.b(x+3,53,28,36,'#7a1f5c'); p.b(x+9,64,16,14,c); p.r(x+12,69,3,3,'#ffffff'); p.r(x+19,69,3,3,'#ffffff')
p.noise(3); p.save('bg_chodba')
p=Pic(320,180); grad(p,'#d8d0c0','#b8b0a4',0,150); [p.r(i,0,1,150,'#a09888') for i in range(0,320,14)]; [p.r(0,j,320,1,'#a09888') for j in range(0,150,14)]; floor(p,'#c03848','#e8e0d4'); p.b(14,96,70,54,'#a8a8b4'); p.b(20,112,58,32,'#1a1a20'); p.r(24,126,50,14,'#ff8030'); [p.b(20+i*20,90,14,5,'#2a2a32') for i in range(3)]; p.b(100,106,130,8,'#e8e8f0'); p.b(104,114,122,36,'#8a8a96'); p.b(118,98,30,8,'#e8b050'); p.r(121,97,24,3,'#ffe070'); p.b(170,90,14,16,'#d03828'); p.b(194,96,24,10,'#f0f0f0'); p.b(250,54,54,96,'#e0e0ea'); p.r(251,92,52,2,'#8a8a96'); p.r(294,66,3,20,'#6a6a76'); p.b(104,36,120,5,'#8a5a30'); [p.b(110+i*18,24,11,12,['#c03030','#e8c848','#48a068','#8a5a30'][i%4]) for i in range(6)]; p.noise(3); p.save('bg_kuchyne')
to('NaV2')
p=Pic(640,180); grad(p,'#0c1024','#2a2c4c',0,150); [p.r((i*71)%640,(i*29)%80,1,1,'#ffffff') for i in range(60)]; p.b(560,14,18,18,'#f0f0d8')
for i,x in enumerate((10,150,290,430)): c=['#6a4a5a','#4a5a78','#7a6a4a','#4a6a5a'][i]; p.b(x,84,112,66,c); [p.r(x,88+k*6,112,1,mul(c,.8)) for k in range(10)]; p.d.polygon([(x-6,84),(x+56,46),(x+118,84)],fill=mul('#33222c',1)+(255,)); p.b(x+14,98,24,22,'#f4ecdc'); p.r(x+16,100,20,18,'#ffd870' if i!=1 else '#141828'); p.r(x+25,100,2,18,'#f4ecdc'); p.b(x+48,108,18,42,'#5a3018'); p.b(x+78,98,24,22,'#f4ecdc'); p.r(x+80,100,20,18,'#ffd870' if i%2 else '#141828'); p.r(x+89,100,2,18,'#f4ecdc')
for x in(136,416): p.b(x,40,3,110,'#30303c'); p.b(x-14,38,18,4,'#30303c'); p.r(x-13,42,10,2,'#fff0b0')
[p.r(0,150+j,640,1,mul('#30323c',1-.012*j)) for j in range(30)]; p.r(0,150,640,3,'#6a6a76'); [p.r(i,166,34,2,'#c8c8b0') for i in range(20,640,76)]; p.noise(4); p.save('bg_ulice')
p=Pic(320,180); grad(p,'#5a4636','#74593f',0,150); [p.r(i,0,8,104,'#6a5240') for i in range(0,320,20)]; p.b(0,104,320,4,'#3a2618'); p.r(0,108,320,42,'#4a3424'); floor(p,'#6a4a30','#5a3c26'); p.b(20,50,46,100,'#3a2214'); p.b(24,54,38,96,'#8a5a34'); p.r(54,104,3,3,'#e8c848'); p.b(100,40,60,40,'#f4ecdc'); p.r(103,43,54,34,'#101830'); p.r(129,43,2,34,'#f4ecdc'); p.b(94,34,12,56,'#a03a3a'); p.b(154,34,12,56,'#a03a3a'); p.b(186,112,60,5,'#8a5a30'); p.b(190,117,4,33,'#5a3818'); p.b(238,117,4,33,'#5a3818'); p.b(204,102,18,10,'#201820'); p.b(262,104,50,46,'#7a2f3a'); p.b(256,124,60,22,'#8a3a46'); p.b(196,50,40,28,'#30303a'); p.r(199,53,34,22,'#4a8aa8'); p.noise(4); p.save('bg_baracek_hrace')
print({d:len(os.listdir(os.path.join(OUT_,d))) for d in('NaV1','NaV2','NaV3')})
