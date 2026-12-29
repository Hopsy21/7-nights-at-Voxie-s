import json,re,os,glob
E='/tmp/claude-0/s/828822512574/scratchpad/ev'; P='/home/user/Project/'; T='/home/user/7-nights-at-voxie-s/trailer/'
SRC={'H':[E+'/html.webm',0],'T':[E+'/three.webm',0],'J':[T+'All_Jumpscares_NaV0-NaV4.mp4',0],'F':[T+'Trailer_7NightsAtVoxies_FULL.mp4',0],'LC':[P+'Animace_The_Last_Cake.mp4',0],
 'cocoa':[P+'Kazeta_2_Cocoa.mp4',0],'voxie':[P+'Kazeta_1_Voxie.mp4',0],'hollow':[P+'Kazeta_4_Hollow_Bunny.mp4',0]}
for k,f in dict(rewind='Hra4_Kazeta_1_DJ_Rewind',nvoxie='Hra4_Kazeta_2_Nightmare_Voxie',nbunny='Hra4_Kazeta_3_Nightmare_Bunny',hare='Hra3_Kazeta_1_Hollow_Hare',svoxie='Hra3_Kazeta_2_Shadow_Voxie',advert='Hra3_Kazeta_3_Reklama_Kroupa',burnt='Hra2_Kazeta_1_Burnt_Voxie',shadow='Hra2_Kazeta_2_Shadow_Cocoa',broken='Hra2_Kazeta_3_Broken_Squirm').items(): SRC[k]=[P+f+'.mp4',0]
for n in '1234':
    f=f'{E}/g{n}.txt'
    if os.path.exists(f):
        for m,fr in re.findall(r'MARK (\w+) (\d+)',open(f).read()): SRC[f'g{n}.{m}']=[f'{E}/g{n}.avi',int(fr)/24]
json.dump(SRC,open(E+'/src.json','w'),indent=1)
old={'crop':[.90,.86,.05,.02]}; jc={'crop':[.90,.90,.05,.02]}; snd={'snd':.8}
U=dict(voxie=4.8+101*60/138+.3,cocoa=4.8+101*60/108+.3,hollow=4.8+101*60/96+.3,rewind=53.97,broken=47.2,hare=77.2,nvoxie=73.97,burnt=53.2,svoxie=84.8,advert=53.2,nbunny=80.85,shadow=70.97)
H=json.load(open(E+'/web.json'))
A=lambda *t:{'txt':list(t)}
PL=[
 dict(clips=[['LC',2.0,1.6]],min=1.6,pad=0,sfx=[['clunk',.1,.8]]),
 dict(vo='t01',cs='Ahoj! Pamatuješ si, jak to celé začalo?',tag='PRVNÍ VERZE  -  HTML',clips=[['H',H['h_menu'],1]]),
 dict(vo='t02',cs='Jedna malá webová stránka. Jedna kancelář.|Dvoje dveře. A jeden hnědý medvěd.',tag='PRVNÍ VERZE  -  HTML',clips=[['H',H['h_office'],1.5],['H',H['h_doors'],1.1],['H',H['h_cams'],1.4]]),
 dict(vo='t03',cs='Nikdo se nebál. Vlastně ne.',tag='PRVNÍ VERZE  -  HTML',clips=[['H',H['h_office2'],1.6],['J',4.95,1.1,{**jc,**snd}]],pad=.5),
 dict(vo='t04',cs='Pak dostaly zdi hloubku.',tag='DRUHÁ VERZE  -  THREE.JS',clips=[['T',H['t_menu'],1],['T',H['t_office'],1.3]]),
 dict(vo='t05',cs='Teď ses mohl rozhlížet. A on taky.',tag='DRUHÁ VERZE  -  THREE.JS',clips=[['T',H['t_look'],1.6],['T',H['t_cams'],1.4]],pad=.6),
 dict(vo='t06',cs='Pak dostal nový domov. Nové kamery. Nové kamarády.',tag='PRVNÍ GODOT',clips=[['F',38.2,1.4,old],['F',43.6,1.2,old],['F',52.2,1.2,old]]),
 dict(vo='t07',cs='Cocoa. Squirm. A žlutý králík,|kterého si nikdo nepamatuje zvát.',tag='PRVNÍ GODOT',clips=[['F',46.4,.9,old],['F',61.0-1.2,.8,old],['F',174.6,1.2,old],['F',215.5,1.8,old]]),
 dict(vo='t08',cs='Pořád to byla jen hra.',tag='PRVNÍ GODOT',clips=[['F',200.0,1,old],['F',221.0,1.2,old]],pad=.9),
 dict(id='break',vo='t09',cs='Ale někdo nechal kazetu běžet.',vhs=.6,clips=[['LC',192-3.2,1.2],['LC',192-.4,2.2]],pad=.6,sfx=[['cam',0,.6]]),
 dict(vo='t10',cs='A začali jsme slyšet, co je pod tou hudbou.',vhs=.8,clips=[['voxie',30,1.5],['voxie',U['voxie']+1.7,1.6],['voxie',U['voxie']+26.1,1.6]],pad=.8,sfx=[['spark',1.6,.5]]),
 dict(id='now',clips=[['black',0,1,A(('7 NIGHTS AT VOXIE\'S',300,64,'white'),('ORIGINAL STORY',380,40,'0xff4fd8'))]],min=2.2,pad=0,vhs=1,sfx=[['heart',.2,1.2]]),
 dict(vo='t11',cs='Malá holčička, která chtěla jen vyhrát na schovávanou.',vhs=.4,tag='ORIGINAL STORY  -  HRA 1',clips=[['LC',21.5,1.6],['LC',37.0,1.4],['LC',44.6,1.3]],pad=.5),
 dict(vo='t12',cs='Otec, který z toho obleku nikdy nevylezl.',vhs=.4,tag='ORIGINAL STORY  -  HRA 1',clips=[['LC',129.5,1],['LC',132.2,1.3,{'snd':.35}],['LC',136.5,1.2]],pad=.5),
 dict(vo='t13',cs='Squirm pořád hraje. Nemá ruce. Pořád hraje.',vhs=.4,tag='ORIGINAL STORY  -  HRA 2',clips=[['broken',11.5,1.5],['broken',19.8,1.4],['broken',U['broken']+13.6,1.6]],pad=.5),
 dict(vo='t14',cs='Muzeem chodí něco starého.|Má na sobě člověka.',vhs=.4,tag='ORIGINAL STORY  -  HRA 3',clips=[['g3.office',.4,1.2],['hare',17.0,1.4],['advert',35.0,1.1],['hare',U['hare']+19.6,1.8]],pad=.6),
 dict(vo='t15',cs='A když ukolébavka přestane hrát,|DJ Rewind si sundá masku.',vhs=.5,tag='ORIGINAL STORY  -  HRA 4',clips=[['g4.office',.5,1.3],['rewind',12.6,1.9],['rewind',U['rewind']+13.5,1.2],['rewind',U['rewind']+19.6,2.0]],pad=.6),
 dict(id='many',vo='t16',cs='Čtyři hry. Dvacet osm nocí.',vhs=.3,clips=[['g1.menu',1.0,1],['g2.menu',1.0,1],['g3.menu',1.0,1],['g4.menu',1.0,1]],pad=.2,sfx=[['clunk',0,.7]]),
 dict(clips=[['g1.office',.5,1],['g1.scare',.15,.8,snd],['g2.mon',.5,1],['shadow',14,1],['g2.scareV',.1,.8,snd],['g3.four',1.5,1],['g3.fire',1.0,1],['nvoxie',30,1],['svoxie',21,1],['g4.pit',1.0,1],['nbunny',35,1],['g4.scarebun',.1,.9,snd]],min=9.6,pad=0,vhs=.4),
 dict(vo='t17',cs='Dřív jsi ho na kamerách sledoval ty.',vhs=.6,clips=[['H',H['h_cams']+1.0,1.0],['T',H['t_cams']+1.0,1.0],['g2.mon',1.4,1.3]],pad=.5),
 dict(id='last',vo='t18',cs='Teď se dívá na kazetu on. S tebou.',vhs=.7,clips=[['burnt',U['burnt']+19.5,.8],['cocoa',U['cocoa']+19.5,.8],['hare',U['hare']+26.2,.8],['svoxie',U['svoxie']+26.2,.8],['nbunny',U['nbunny']+26.2,.8],['nvoxie',U['nvoxie']+26.2,1.2]],pad=.6),
 dict(id='end',vo='t19',cs='Sedm nocí u Voxieho.',vhs=.6,clips=[['black',0,1,A(('7 NIGHTS AT',270,44,'white'),('VOXIE\'S',345,120,'0xff4fd8'),('1  ·  2  ·  3  ·  4',500,34,'0xffd84f'))]],lead=.4,min=4.0,sfx=[['spark',.05,.7]]),
 dict(vo='t20',cs='Buď hodný. Prosím... nepřetáčej.',vhs=.7,clips=[['LC',200.5,1.6],['rewind',U['rewind']+26.1,2.2]],lead=.3,pad=.35),
 dict(clips=[['rewind',U['rewind']+28.6,.5],['g4.scaredn',.1,1.0,snd],['voxie',U['voxie']+30.1,1.4]],min=2.9,pad=0,vhs=.6,sfx=[['scare_d',.45,.9]]),
 dict(clips=[['black',0,1,A(('FUN FACTORY INTERACTIVE',340,34,'0xff4fd8'),('Cocoa & Squirm (c) BlushCrunch Studio  -  fan game',395,20,'0x909098'))]],min=2.4,pad=0,vhs=.5)]
json.dump(PL,open(E+'/plan.json','w'),ensure_ascii=False,indent=1)
