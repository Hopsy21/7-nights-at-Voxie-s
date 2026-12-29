"""Trailer jedné hry (1–4) ze současné verze.  python build_trailer_game.py <hra> <složka záběrů> <výstup.mp4>
Záběry: <složka>/r/<hra><část>.avi + .txt (řádky MARK jméno snímek délka, 24 sn./s), kazety z E['tapes'], české titulky z <složka>/cs.json."""
import sys,os,json,re,glob,subprocess,textwrap,numpy as np,soundfile as sf
from concurrent.futures import ThreadPoolExecutor
from scipy.signal import butter,lfilter
G=int(sys.argv[1]); E=sys.argv[2]; OUT=sys.argv[3]; R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); P=os.environ.get('TAPES','/home/user/Project')+'/'
W=f'{E}/seg{G}'; os.makedirs(W,exist_ok=True); VO=R+'/trailer/hlas_1-4'; FONT=R+'/NaV1/fonts/mono.ttf'; SR=44100; TOP=50; BOT=100
CS=json.load(open(E+'/cs.json')); COL={1:'0xff4fd8',2:'0xff4a3a',3:'0x7dff6a',4:'0xb98aff'}[G]
def run(a): subprocess.run(['ffmpeg','-nostdin','-v','error','-y']+a,check=True)
def dur(f): return float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f]))
def esc(t): return t.replace('\\','\\\\').replace(':','\\:').replace("'",'\u2019').replace(',','\\,').replace('%','\\%')
SRC={}
for f in sorted(glob.glob(f'{E}/r/{G}[a-z].txt'),reverse=True):      # c přepíše u
    for m,fr,d in re.findall(r'MARK \d\.(\S+) (\d+) ([\d.]+)',open(f).read()): SRC[m]=[f[:-3]+'avi',int(fr)/24+.04,float(d)-.08]
if G==2: SRC={k:v for k,v in SRC.items() if not k.startswith('burn')}; SRC['fire']=[E+'/../ohen.avi',57/24,24.2]
TP=dict(LC='Animace_The_Last_Cake',voxie='Kazeta_1_Voxie',cocoa='Kazeta_2_Cocoa',squirm='Kazeta_3_Squirm',hollow='Kazeta_4_Hollow_Bunny',burnt='Hra2_Kazeta_1_Burnt_Voxie',shadow='Hra2_Kazeta_2_Shadow_Cocoa',broken='Hra2_Kazeta_3_Broken_Squirm',hare='Hra3_Kazeta_1_Hollow_Hare',svoxie='Hra3_Kazeta_2_Shadow_Voxie',advert='Hra3_Kazeta_3_Reklama_Kroupa',rewind='Hra4_Kazeta_1_DJ_Rewind',nvoxie='Hra4_Kazeta_2_Nightmare_Voxie',nbunny='Hra4_Kazeta_3_Nightmare_Bunny')
for k,f in TP.items(): SRC[k]=[P+f+'.mp4',0,9999]
U=dict(voxie=49.3,cocoa=61.2,squirm=48.,hollow=68.2,rewind=53.97,broken=47.2,hare=77.2,nvoxie=73.97,burnt=53.2,svoxie=84.8,nbunny=80.85,shadow=70.97)
FIT=re.compile(r'^(p\d|cam|office|dark|light|ux_|settings|custom|menuh|mini|m_|open|lit|roam|door|walk|home_\d)')      # celé herní UI musí být vidět
S={'snd':.8}; s3={'snd':.35}
def L(n,clips,tag='',**k): return dict(vo=f'g{G}_{n:02d}',clips=clips,tag=tag,**k)
def I(clips,mn,**k): return dict(clips=clips,min=mn,pad=0,**k)
def card(n): return ['card:'+n,0,1,{'zoom':.05}]
PL={
1:[I([['LC',2.0,1]],1.3,bed=['happy',.6],sfx=[['clank',.1,.7]]),
 L(1,[['menu',.2,1.2],['LC',6.0,1]]), L(2,[['cocoa',17.0,1],['squirm',9.0,1],['voxie',30,1.3]]), L(3,[['LC',46,1],['LC',96,1.2]]),
 L(4,[['LC',21.5,1.4],['LC',37.0,1.2]]), L(5,[['LC',111,1.2],['LC',130,1,s3],['LC',136.5,.9]],bed=['stop',0],vhs=.5,pad=.7,sfx=[['powerdown',.1,.7]]),
 L(6,[['office',0,1],['menuh',0,1.1]],bed=['dark',.8],pad=.5),
 L(15,[['p1call',.4,1.3],['p1look',0,.7],['p1light',0,.8]],'NOC 1',sfx=[['ring',0,.35]]), L(7,[['cam1A',.2,.7],['p2c1B',.3,.7],['p2c2',.3,.7],['p1door',0,1.2]],'NOC 2',sfx=[['cam',0,.5]]),
 L(8,[['p3up',0,.8],['walk',.3,1.3],['p6vent',0,1.2]],'NOC 3'), L(16,[['darkvox',0,.6],['lightvox',0,1.1],['darkcoc',0,.5],['lightcoc',0,1.1]],'NOC 4',sfx=[['sting',.75,.5]]),
 L(9,[['voxie','U1.7',1.2],['LC',146,1],['LC',190,1]],vhs=.6,pad=.6), L(17,[['mini2',0,1],['mini3',0,1.2]],'MINIHRY',bed=['pulse',.7]),
 L(18,[['ux_tapes',0,1],['hollow','U19.5',1],['cocoa','U19.5',1]],'KAZETY',vhs=.3), L(13,[['ux_chars',0,1],['ux_mini',0,1],['settings',0,.7],['p6doors',0,1],['p7win',2.0,1.1]],'NOC 6 / EXTRAS / NASTAVENÍ'),
 L(19,[['custom',0,1]],'CUSTOM NIGHT  0-40',min=4.6), L(10,[['p7win',0,1.3],['LC',100,.9],['cam1A',0,.8],['cam3',0,.7],['LC',140,1]],'NOC 7',pad=.5),
 L(20,[['cam7',0,1],['LC',195,1.1]],bed=['stop',0],vhs=.5,pad=.1,sfx=[['heart2',.1,1]]), I([['scarevox',.05,1,S],['scarecoc',.05,1,S],['scaresq',.05,1,S]],2.9,sfx=[['scare',0,.8]]),
 L(11,[card('logo')],lead=.3,min=3.6,sfx=[['spark',.05,.6]],bed=['unc',.7]), L(14,[card('rel')],pad=1.7,sfx=[['spark',.33,.45],['spark',1.88,.4],['spark',3.48,.4]]), L(12,[['LC',192.6,1]],vhs=.6,pad=.5), I([['voxie','U26',1]],1.1,vhs=.8,sfx=[['scare',.2,.8]]), I([card('cred')],2.4)],
2:[I([['drive_4',.2,1]],1.6,bed=['menu',.8],sfx=[['thunder',0,.6]]),
 L(1,[['drive_4',1.8,1],['fire',5.0,1.5]]), L(2,[['stage_4',4,1.3],['homew_8',.5,.8]],pad=.6), L(3,[['home_2',0,1.4],['homew_2',0,.6]],sfx=[['ring',0,.5]]), L(4,[['home_17',0,1,s3]],pad=.8),
 L(15,[['p1boot',.6,1.2],['p2mon',0,.7],['p2c4',0,.7]],'NOC 1',bed=['dark',.8]), L(5,[['burnt',8,1],['burnt',16,1],['burnt','U19.5',1.3]],vhs=.3,pad=.5), L(6,[['broken',17,1.2],['broken',34,.9],['broken','U13.6',1.2]],vhs=.3,pad=.5), L(7,[['shadow',15,1.2],['shadow',84.3,1.2]],vhs=.3,pad=.7),
 L(8,[['p2desk',0,1],['p2look',0,1],['p2c1A',0,.7],['p2lure',0,1.1],['p2c4',0,.7]],'NOC 2'), L(16,[['p3walk',0,1.5],['roam',0,1.2]],'NOC 3 / 4',sfx=[['step',.3,.6],['step',.9,.6],['step',1.5,.6]]),
 L(17,[['mini6',0,1],['mini3',0,1],['mini4',0,1]],'MINIHRY',bed=['pulse',.7]), L(9,[['mini6',1.4,.8],['prison_28',.5,1.2]],vhs=.3,pad=.5), L(18,[['stage_17',0,1],['stage_4',1.0,1.3]],pad=.6),
 L(10,[['cop_11',.6,.6],['cop_18',3.3,1.2],['prison_18',2.0,.9]],sfx=[['siren',0,.35]]), L(13,[['p5win',.3,1.1],['ux_mini',0,1],['ux_chars',0,1],['ux_tapes',0,1],['settings',0,.8]],'NOC 5 / EXTRAS / NASTAVENÍ'),
 L(19,[['custom',0,1]],'CUSTOM NIGHT  0-40',min=4.8), I([['fire',5.6,1],['prison_36',2,1],['fire',19.0,1.4],['prison_51',0,.8]],5.2,sfx=[['whoosh',0,.7]]),
 L(20,[['cam9',0,1],['shadow',91,1]],bed=['stop',0],vhs=.5,pad=.1,sfx=[['heart',.1,1]]), I([['scareV',.05,.65,S],['scareS',.05,1.1,S],['prison_36',5,1,S]],2.75,sfx=[['scare_v',0,.8]]),
 L(11,[card('logo')],lead=.3,min=3.8,sfx=[['spark',.05,.6]],bed=['unc',.7]), L(14,[card('rel')],pad=1.7,sfx=[['spark',.33,.45],['spark',1.88,.4],['spark',3.48,.4]]), L(12,[['burnt',39,1.2],['fire',15.4,1.2]],vhs=.4,pad=.5), I([['shadow',93.4,1]],1.1,vhs=.8,sfx=[['scare_c',.2,.8]]), I([card('cred')],2.4)],
3:[I([['arrive_2',0,1]],1.5,bed=['menu',.8]),
 L(1,[['arrive_2',3.5,1.2],['tour_3',0,1]]), L(2,[['tour_11',0,1],['tour_24',0,1]]), L(3,[['menu',.3,1.3],['hare',8,1]],pad=.4), L(15,[['p2c02',0,.9],['cam05',0,1],['tour_24',1.6,1.1]],'NOC 1'), L(4,[['tour_36',0,1]],pad=.4),
 L(16,[['p2desk',0,1],['p2mon',0,.7],['p5win',.3,1.4]],'NOC 2',sfx=[['click',.3,.6]]), L(5,[['cam04',0,1.1],['cam08',0,1.1]],'KAMERY',bed=['dark',.8],pad=.5,sfx=[['cam',0,.5]]), L(17,[['cam08',.3,1],['p2c03',0,1.1],['p2c06',0,.9]],'KAMERY',pad=.4,sfx=[['cam',0,.5]]),
 L(6,[['p2door',0,1.1],['p2vent',0,1],['door',0,1.1],['p2turnv',0,.6]],'NOC 3',sfx=[['clunk',.3,.7]]), L(7,[['s3_5',0,1.1],['s1_4',0,1.1],['s1_14',.5,1]],vhs=.3), L(18,[['s3_13',0,1.1],['s3_45',0,1.1],['s3_75',0,1]],'VZPOMÍNKA',vhs=.3),
 L(8,[['hare',57,1],['hare','U19.6',1]],vhs=.4,pad=.5), L(9,[['s4_16',6,1],['s4_32',.5,1],['hare','U26.2',1]],vhs=.3,pad=.5), L(13,[['walk',.5,1.3],['ux_chars',0,1],['ux_tapes',0,1],['ux_scenes',0,.8],['settings',0,.8]],'NOC 5 / EXTRAS / NASTAVENÍ',bed=['pulse',.7]),
 L(19,[['custom',0,1]],'CUSTOM NIGHT  0-40',min=4.6), L(10,[['end_13',.5,1],['end_4',1,1],['end_43',1.5,1]],'NOC 7',pad=.4,sfx=[['burnlong',0,.6]]), I([['s1_20',2,1],['end_25',.5,1],['s4_41',3,.8],['end_67',3,1]],4.6,sfx=[['whoosh',0,.6]]),
 L(20,[['doord',0,1],['door',.8,1]],bed=['stop',0],pad=.1,sfx=[['heart',.1,1]]), I([['scare',.05,1.6,S],['svoxie','U19.6',1]],2.9,sfx=[['scare',0,.8]]),
 L(11,[card('logo')],lead=.3,min=3.9,sfx=[['spark',.05,.6]],bed=['unc',.7]), L(14,[card('rel')],pad=1.7,sfx=[['spark',.33,.45],['spark',1.88,.4],['spark',3.48,.4]]), L(12,[['end_81',.5,1.2],['end_88',0,1]],pad=.6), I([['hare','U26.2',1]],1.1,vhs=.8,sfx=[['scare',.2,.8]]), I([card('cred')],2.4)],
4:[I([['openwindow',0,1]],1.5,bed=['lull',.9],sfx=[['thunder',.1,.7]]),
 L(1,[['p1window',0,1],['menu',.3,1.2]],pad=.5), L(15,[['p1a',0,1.4],['p1closet',0,.9],['p1ldoor',0,.8]],'NOC 1'), L(2,[['p1door',0,1],['p1lwindow',0,1],['p1lcloset',0,1],['p1window',0,.6]],'NOC 1'), L(3,[['litwindow',0,1]],'NOC 2',sfx=[['scratch',.4,.5]]),
 L(4,[['opendoor',1,1],['litdoor',0,1],['nvoxie',30,1.3]],'NOC 3',bed=['dark',.75]), L(5,[['opencloset',1.5,1],['litcloset',0,1],['nbunny',35,1.2]],'NOC 4'), L(6,[['m_rewind',0,1.2],['rewind',8,1],['rewind',30,1.1]]), L(7,[['rewind',22,1],['rewind','U13.5',1.3]],vhs=.4,pad=.6),
 L(8,[['p1hide',0,1],['dn_walk',2.5,1.6]],'NOC 5',pad=.5,sfx=[['breath',0,.8]]), L(16,[['m_tenth',0,1],['m_car',0,1],['m_pit',0,1.1]],'MINIHRY',bed=['pulse',.65]), L(17,[['build_1',0,1],['build_4',0,1.6]],'JAK VZNIKLA COCOA'), L(18,[['m_hide',0,1.2],['nbunny','U19.6',1]],vhs=.3,pad=.5),
 L(10,[['m_pit',1.8,1],['d7_24',4,1.4]],'NOC 7',pad=.6), L(13,[['ux_chars',0,1],['ux_mini',0,1],['p3win',.3,1],['ux_secrets',0,1],['ux_tapes',0,1],['settings',0,.8]],'KRESBY / VZPOMÍNKY / EXTRAS'), L(19,[['custom',0,1]],'CUSTOM NIGHT  0-40',min=4.6), L(9,[['rewind',40,1]],vhs=.3,pad=.4),
 L(20,[['p3behind',0,1]],bed=['stop',0],pad=.1,sfx=[['heart',.1,1]]), I([['scarebun',.05,1,S],['scarevox',.05,1,S],['scaredn',.05,1,S]],3.0,sfx=[['scare_d',0,.8]]),
 L(11,[card('logo')],lead=.3,min=3.8,sfx=[['spark',.05,.6]],bed=['unc',.7]), L(14,[card('rel')],pad=1.7,sfx=[['spark',.33,.45],['spark',1.88,.4],['spark',3.48,.4]]), L(12,[['rewind','U26.1',1]],vhs=.6,pad=.4), I([['nvoxie','U26.2',1]],1.1,vhs=.8,sfx=[['scare_v',.2,.8]]), I([card('cred')],2.4)]}[G]
# ---------------------------------------------------------------- karty
bg=f'{W}/bg.png'; m=SRC['menu']; run(['-ss',str(m[1]+1.5),'-i',m[0],'-frames:v','1',bg])
logo=f"{R}/NaV{G}_OriginalStory/loading/{'logo3' if G==3 else 'logo'}.png"; hx='#'+COL[2:]
def im(*a): subprocess.run(['convert',*a],check=True)
base=['(',bg,'-resize','1280x720!','-blur','0x7','-modulate','42',')']
im(*base,'(',logo,'-resize','820x430',')','-gravity','center','-geometry','+0-20','-composite','-font',FONT,'-fill','white','-pointsize','30','-gravity','south','-annotate','+0+105',{1:'THE PARTY NEVER ENDED',2:'WHAT THE FIRE LEFT BEHIND',3:'FRIGHTS & HIDES',4:'SHE DREW HIM'}[G],f'{W}/logo.png')
LG=R+'/trailer/loga/'      # loga platforem a studií dodal autor
def pic(f,size,x,y,mode='Over'): return ['(',LG+f,'-resize',size,')','-gravity','north','-geometry',f'{x:+d}{y:+d}','-compose',mode,'-composite']
T0=['-font',FONT,'-gravity','north']; L0=[*base,'(',logo,'-resize','560x185',')','-gravity','north','-geometry','+0+18','-compose','Over','-composite','-fill','#00000088','-draw','roundrectangle 215,212 1065,540 26,26']
L1=[*pic('android.png','x150',-150,226),*T0,'-fill','#3ddc84','-pointsize','112','-annotate','+130+240','2027']
L2=['-fill','#c8c8d4','-pointsize','24','-annotate','+0+392','LATER ON',*pic('ios.png','x78',-280,440),*pic('macos.png','x104',-60,426),*pic('windows.png','x54',215,454)]
L3=[*pic('ffi.png','x176',-330,540,'Screen'),*pic('blushcrunch.png','x112',20,574),'-fill','white','-font',FONT,'-pointsize','20','-gravity','northwest','-annotate','+732+592','Cocoa & Squirm','-annotate','+732+620','(c) BlushCrunch Studio','-fill','#b0b0c0','-annotate','+732+648','fan game']
im(*L0,f'{W}/rel0.png'); im(*L0,*L1,f'{W}/rel1.png'); im(*L0,*L1,*T0,*L2,f'{W}/rel2.png'); im(*L0,*L1,*T0,*L2,*L3,f'{W}/rel.png')
X1={1:'THE PARTY IS NOT OVER',2:'WE NEVER LEFT',3:'HE IS WAITING FOR YOU',4:'DO NOT CLOSE YOUR EYES'}[G]
im(f'{W}/rel.png','-colorspace','Gray','-fill','#c01010','-tint','100','-modulate','75','-fill','#000000dd','-draw','rectangle 0,300 1280,400',*T0,'-fill','#ff3030','-pointsize','58','-annotate','+0+314',X1,f'{W}/relx.png')
im('-size','1280x720','xc:#050506',*pic('ffi.png','x430',0,30,'Screen'),*pic('blushcrunch.png','x130',-215,500),'-fill','white','-font',FONT,'-pointsize','24','-gravity','northwest','-annotate','+510+520','Cocoa & Squirm','-annotate','+510+554','(c) BlushCrunch Studio','-fill','#b0b0c0','-annotate','+510+588','fan game',f'{W}/cred.png')
if os.environ.get('CARDS'): sys.exit()
# ---------------------------------------------------------------- časová osa
t=0.; segs=[]
for q in PL:
    d=(dur(f"{VO}/{q['vo']}.mp3") if q.get('vo') else 0)+q.get('pad',.25)+q.get('lead',0); d=round(max(d,q.get('min',0))*30)/30
    if q.get('vo') and not q['clips'][0][0].startswith('card:'): q['cs']=textwrap.wrap(CS[q['vo']],46)
    tot=sum(c[2] for c in q['clips']); e=t+d; a=t
    for i,c in enumerate(q['clips']):
        k=round(d*c[2]/tot*30)/30 if i<len(q['clips'])-1 else e-a
        segs.append(dict(q=q,c=c,t=a,d=k)); a+=k
    q['t']=t; q['d']=d; t=e
T=t; print('hra',G,'délka',round(T,1))
def ss(c): return U[c[0]]+float(c[1][1:]) if isinstance(c[1],str) else c[1]
for s in segs:
    n=s['c'][0]
    if not n.startswith('card:') and n not in SRC: print('CHYBÍ',n); s['c']=['menu',0,1]
def vhs_card(name,n,dst):
    """karta jako stará páska: loga naskakují po výbojích, stopa ujíždí, obraz se na okamžik zlomí do rudé"""
    from PIL import Image; rg=np.random.default_rng(G*10+len(name)); ld=lambda f: np.asarray(Image.open(f'{W}/{f}.png').convert('RGB')).astype(np.float32)
    st=[(0,'rel0'),(.35,'rel1'),(1.9,'rel2'),(3.5,'rel')] if name=='rel' else [(0,name)]; im_={k:ld(k) for _,k in st}; rx=ld('relx') if name=='rel' else None
    p=subprocess.Popen(['ffmpeg','-nostdin','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-vf','format=yuv420p','-c:v','libx264','-preset','veryfast','-threads','2','-crf','18',dst],stdin=subprocess.PIPE)
    yy=np.arange(720); scan=(1-.20*(yy%3==0))[:,None,None]; vg=1-.45*((np.linspace(-1,1,1280)[None,:]**2+np.linspace(-1,1,720)[:,None]**2)/2)[...,None]; D=n/30
    hits=[a for a,_ in st]+[D-1.35] if name=='rel' else [0,D*.55]
    for f in range(n):
        t=f/30; k=[k for a,k in st if a<=t][-1]; g=max([max(0,1-(t-a)/.28) if t>=a else 0 for a in hits]); src=im_[k]
        if rx is not None and D-1.35<=t<D-.85: src=rx; g=max(g,.35)
        sh=(1.6*np.sin(yy*.018+t*3)+1.0*np.sin(yy*.11+t*17)).astype(int)                # vlnění řádků
        if g>0:
            for _ in range(int(3+9*g)): a=rg.integers(0,700); sh[a:a+rg.integers(4,46)]+=int(rg.integers(-120,120)*g)
        tb=int((t*.23%1)*860)-70; m=(yy>tb)&(yy<tb+34); sh=sh+m*rg.integers(-26,26,720)      # pruh špatné stopy
        c=3+int(9*g); ix=(np.arange(1280)[None,:]-sh[:,None]); o=np.stack([src[yy[:,None],(ix+q)%1280,i] for i,q in enumerate((-c,0,c))],-1)
        o=o*.82+18*(o.mean(-1,keepdims=True)>60)+o[:, np.r_[8:1280,0:8]]*.16                # duch obrazu
        o+=rg.normal(0,9+45*g,(720,1280,1)).astype(np.float32); o[m]+=rg.random((int(m.sum()),1280,1))*70; o*=scan*vg*(.93+.07*np.sin(t*41)+.25*g)
        p.stdin.write(np.clip(o,0,255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()
def make(i):
    s=segs[i]; q=s['q']; c=s['c']; d=s['d']; o=c[3] if len(c)>3 else {}; v=q.get('vhs',0); nf=round(d*30); bars=q.get('cs') and not c[0].startswith('card')
    if c[0].startswith('card:') and not q.get('cs'): return vhs_card(c[0][5:],nf,f'{W}/{i:03d}.mp4')
    if c[0].startswith('card:'): src=['-loop','1','-framerate','30','-t',str(d+.2),'-i',f'{W}/{c[0][5:]}.png']; vf='null'
    else:
        f,o0,av=SRC[c[0]]; av-=ss(c); src=['-ss',f'{o0+ss(c):.3f}','-i',f]; vf='null'
        if d>av: vf=f'setpts=PTS*{(d+.1)/max(av,.2):.3f}'       # krátký záběr se jemně zpomalí
    if bars and FIT.match(c[0]): h=720-TOP-BOT; vf+=f",split[a][b];[a]scale=1280:720,boxblur=18:2,eq=brightness=-.16[a2];[b]scale=-2:{h}[b2];[a2][b2]overlay=(W-w)/2:{TOP}"
    else: vf+=',scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720'
    if o.get('zoom'): vf+=f",scale=w='1280*(1+{o['zoom']}*t/{d})':h=-2:eval=frame,crop=1280:720"
    vf+=',fps=30,setsar=1'
    if c[0]=='fire': vf=vf.replace('null','crop=iw*.82:ih*.82:iw*.09:ih*.10',1)      # bez tlačítka SKIP
    if v: vf+=f",rgbashift=rh={int(2+3*v)}:bh=-{int(2+3*v)},noise=alls={int(8+14*v)}:allf=t,drawgrid=w=iw:h=3:t=1:c=black@{.10+.12*v:.2f}"
    if bars: vf+=f',drawbox=x=0:y=0:w=iw:h={TOP}:c=black:t=fill,drawbox=x=0:y=ih-{BOT}:w=iw:h={BOT}:c=black:t=fill'
    if q.get('tag'): vf+=f",drawtext=fontfile={FONT}:text='{esc(q['tag'])}':fontsize=27:fontcolor={COL}:x=40:y=12"
    for j,l in enumerate(q.get('cs',[])): vf+=f",drawtext=fontfile={FONT}:text='{esc(l)}':fontsize=27:fontcolor=white:borderw=3:bordercolor=black:x=(w-tw)/2:y=h-{(64 if len(q['cs'])==1 else 46)+(len(q['cs'])-1-j)*36}"
    run(src+['-an','-filter_complex','[0:v]'+vf+',format=yuv420p,tpad=stop_mode=clone:stop_duration=2','-frames:v',str(nf),'-c:v','libx264','-preset','veryfast','-threads','1','-crf','18',f'{W}/{i:03d}.mp4'])
with ThreadPoolExecutor(int(os.environ.get('J','4'))) as ex: list(ex.map(make,range(len(segs))))
open(W+'/l.txt','w').write(''.join(f"file '{W}/{i:03d}.mp4'\n" for i in range(len(segs))))
# ---------------------------------------------------------------- zvuk
N=int((T+.3)*SR); M=np.zeros(N); V=np.zeros(N); X=np.zeros(N); rng=np.random.default_rng(3)
def load(f,s=0,d=None):
    a=['ffmpeg','-nostdin','-v','error']+(['-ss',str(s)] if s else [])+(['-t',str(d)] if d else [])+['-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-']
    return np.frombuffer(subprocess.check_output(a),np.float32).astype(float)
def put(b,x,at,g=1.): i=int(at*SR); x=x[:max(0,N-i)]; b[i:i+len(x)]+=x*g
def flt(x,f,k): B,A=butter(2,np.array(f)/(SR/2),k); return lfilter(B,A,x)
def fade(x,a,b):
    x=x.copy(); i=min(int(a*SR),len(x)); j=min(int(b*SR),len(x)); x[:i]*=np.linspace(0,1,i); x[len(x)-j:]*=np.linspace(1,0,j); return x
A=f'{R}/NaV{G}_OriginalStory/'; B=E+'/../ev/bed/tape_'
BED=dict(happy=B+'happy.ogg',dark=B+'dark.ogg',pulse=B+'pulse.ogg',menu=A+'audio/menu.mp3',lull=A+'sfx/lullaby.wav',unc=A+'audio/unc_'+{1:'voxie',2:'shadow',3:'hare',4:'rewind'}[G]+'.ogg')
bd=[(q['t'],*q['bed']) for q in PL if 'bed' in q]
for i,(a,n,g) in enumerate(bd):
    e=bd[i+1][0] if i+1<len(bd) else T
    if n=='stop': continue
    x=load(BED[n]); x=x/(np.sqrt(np.mean(x**2))+1e-9)*.10; k=int((e-a+(.6 if i+1<len(bd) and bd[i+1][1]!='stop' else .0))*SR); x=np.tile(x,k//len(x)+1)[:k]
    if i+1<len(bd) and bd[i+1][1]=='stop' and G in(1,2):      # pásek se zastaví
        z=int(.9*SR); y=np.cumsum(np.linspace(1,0,z)); x=np.concatenate([x[:-z],np.interp(y,np.arange(z),x[-z:])])
    put(M,fade(x,.5 if i else .05,.6 if n!='happy' else .05),a,g)
duck=np.ones(N)
WHO={1:lambda k:'tv',2:lambda k:'shadow',3:lambda k:'hare' if k in(12,20) else 'kroupa',4:lambda k:'dj' if k in(9,12,19) else 'ema'}[G]
for q in PL:
    if not q.get('vo'): continue
    k=int(q['vo'][3:]); w=WHO(k); x=load(f"{VO}/{q['vo']}.mp3"); s=q['t']+q.get('lead',0); dark=G==1 and k in(5,8,9,12,16,18,20)
    if w=='tv': x=flt(x,[150,6000],'band')
    if w=='dj': x=flt(x,[180,5200],'band')
    x=x/(np.sqrt(np.mean(x[abs(x)>abs(x).max()*.08]**2))+1e-9)*.20; x=np.tanh(x*1.6)/1.6*1.35; tt=np.arange(len(x))/SR
    if w in('tv','dj','hare') : ww=.0010+(.0014 if dark or w!='tv' else 0); x=np.interp(tt+ww*np.sin(2*np.pi*.8*tt),tt,x)
    put(V,x,s)
    e={'tv':1. if dark else 0,'shadow':1.5,'hare':1.5,'kroupa':.35,'ema':.7,'dj':1.}[w]
    if e:
        for dl,g in((.09,.22),(.19,.14),(.31,.09)): put(V,flt(x,2400,'low'),s+dl,g*e)
    if w in('shadow','hare'): lo=np.interp(np.arange(int(len(x)/.8))*.8,np.arange(len(x)),x); put(V,flt(lo,900,'low'),s+.03,.32)
    i=int(s*SR); duck[max(0,i-int(.12*SR)):i+len(x)]=.40
duck=np.convolve(duck,np.ones(6000)/6000,'same')
def sfx(n):
    for g in [G,2,3,4,1]:
        f=f"{R}/NaV{g}_OriginalStory/sfx/{n.rstrip('2')}.wav"
        if os.path.exists(f): return load(f)
    raise SystemExit('sfx '+n)
for q in PL:
    for n,o,g in q.get('sfx',[]):
        x=sfx(n)[:int((q['d']-o+.3)*SR)]; put(X,fade(x,.0,.2),q['t']+o,g)
for s in segs:
    o=s['c'][3] if len(s['c'])>3 else {}
    if o.get('snd'): f,o0,av=SRC[s['c'][0]]; put(X,fade(load(f,o0+ss(s['c']),s['d']),.01,.05),s['t'],o['snd'])
hiss=flt(rng.standard_normal(N),[900,7000],'band')*.003; mx=np.tanh((M*duck+V+X*.75+hiss)*1.05)*.92; sf.write(W+'/a.wav',mx,SR)
db=lambda z:round(20*np.log10(np.sqrt(np.mean(z**2))+1e-9),1); print('hlas/hudba dB pod hlasem',db(V[duck<.5]),db((M*duck)[duck<.5]),'celek',db(mx))
run(['-f','concat','-safe','0','-i',W+'/l.txt','-i',W+'/a.wav','-c:v','libx264','-preset','fast','-crf','24','-maxrate','3300k','-bufsize','8000k','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',OUT]); print(OUT,dur(OUT))
