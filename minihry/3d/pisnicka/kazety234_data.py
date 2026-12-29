"""Texty a karty kazet her 2–4 → NaV<n>_OriginalStory/data/tapes.json (čte je hra i kazety234.py)."""
import json, os
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..')
def T(id,no,name,role,col,col2,model,h,set,sec,flash,facts,bars,unc,warn,last,osd,bpm,style,v,c,voice='',second=False):
    return id,dict(no=no,name=name,role=role,col=col,col2=col2,model=model,h=h,set=set,secret=sec,flash=flash,facts=facts,bars=bars,unc=unc,warn=warn,last=last,osd=osd,song=dict(bpm=bpm,style=style,voice=voice,second=second,v=v,c=c))
# oči [x,y,z,poloměr] a střed hlavy v metrech (postava ve výšce h, čelem k nám)
FACE=dict(burnt=[[-.136,1.756,.25,.055],[.132,1.756,.25,.055],[0,1.72,.2,.27]],shadow=[[-.158,1.378,.38,.13],[.16,1.378,.38,.13],[0,1.288,.3,.37]],broken=[[-.112,1.16,.4,.065],[.188,1.166,.4,.065],[.044,1.11,.35,.30]],
 hare=[[-.074,1.62,.3,.065],[.182,1.654,.3,.065],[.052,1.61,.25,.30]],svoxie=[[-.15,1.784,.27,.08],[.116,1.784,.27,.08],[-.014,1.734,.2,.30]],advert=[[-.084,1.66,.16,.045],[.076,1.66,.16,.045],[0,1.634,.1,.19]],
 rewind=[[-.134,1.908,.2,.075],[.088,1.908,.2,.075],[-.024,1.84,.15,.24]],nvoxie=[[-.206,1.774,.42,.075],[.096,1.814,.42,.075],[-.044,1.70,.35,.34]],nbunny=[[-.10,1.74,.42,.07],[.188,1.69,.42,.07],[.04,1.65,.35,.34]])
G={2:[
 T('burnt',1,'BURNT VOXIE','STILL THE STAR OF THE SHOW','#ff5a1e','#ffc04a','burnt_voxie',2.15,'ruin','old_voxie_endo',[82.5,86.5,90.5],
  ['BUILT   1996','BURNED  JULY 15, 2023','LIKES   CAKE. NOT CANDLES.','ARMS    1'],[['FUN',5],['DANCING',2],['WARMTH',5]],
  ['This tape was recorded|after the fire.','There was no power|in the building.','Nobody was holding the camera.'],'IF YOU SMELL SMOKE,\nHE ALREADY FOUND YOU.','Somebody lit it. This was planned.','JUL 16 2023',126,'swing',
  ['Lights1 went1 out1 and1 smoke1 came1 in1','Candles2 melted2 on1 my1 skin1','Still1 I1 dance1 from1 wall1 to1 wall1','Can1 you1 hear1 me1 down1 the1 hall1'],
  ['Voxie2 Voxie2 that\'s1 my1 name1','Half1 of1 me1 is1 still1 in1 flame1','Little2 candle2 in1 my1 hand1','Someone2 lit1 it1 this1 was1 planned1']),
 T('shadow',2,'SHADOW COCOA','SHE IS NOT IN THE KITCHEN','#8a5cff','#c8a8ff','cocoa',1.75,'kitchen','cocoa_endo',[82.5,86.5,90.5],
  ['BUILT   NEVER','SEEN    ONLY IN SMOKE','LIKES   YOUR CHAIR','VOICES  1'],[['FUN',1],['HIDING',5],['LIGHT',0]],
  ['Cocoa burned in the kitchen.','This is not Cocoa.','She is what the smoke|remembers.'],'DO NOT COUNT TO TEN.\nSHE IS ALREADY HIDING.','She was nine. She won\'t be ten.','JUL 17 2023',92,'smoke',
  ['Smoke1 is1 soft1 and1 smoke1 is1 grey1','Come1 and1 find1 me1 far1 away2','I1 am1 standing2 by1 your1 chair1','Turn1 the1 light1 on1 no1 one\'s1 there1'],
  ['Hee1 hee1 Cocoa2 lost1 her1 face1','Only2 shadow2 fills1 the1 space1','Count1 to1 ten1 and1 count1 again2','She1 was1 nine1 she1 won\'t1 be1 ten1'],'en-us+f3',True),
 T('broken',3,'BROKEN SQUIRM','LEAD GUITAR. NO HANDS.','#ff2a2a','#4aff80','broken_squirm',1.95,'ruin','squirm_endo',[82.5,86.5,90.5],
  ['BUILT   1997','ARMS    0','EYES    0','GUITAR  INSIDE HIS HEAD'],[['FUN',5],['LOUD',5],['PAIN',5]],
  ['We switched off the stage.','We switched off the power.','He asked if we liked the show.'],'CLAP.\nPLEASE CLAP.','Number one fan... don\'t you go.','JUL 18 2023',144,'rock',
  ['Lost1 my1 arms1 but1 not1 my1 song1','Been1 on1 stage1 the1 whole1 night1 long1','Strings1 are1 stuck1 inside2 my1 head1','They1 all1 think1 that1 I1 am1 dead1'],
  ['Number2 one1 fan1 don\'t1 you1 go1','I1 can1 finish2 one1 more1 show1','I\'ve1 no1 eyes1 but1 I1 can1 hear1','Every2 footstep2 you1 are1 near1'])],
3:[
 T('hare',1,'HOLLOW HARE','OUR OLDEST EXHIBIT','#9ab83a','#ffe08a','hollow_hare_nav3os',2.35,'museum','kostra_D_nav3os',[66.0,82.5,90.5],
  ['BUILT   1980','FOUND   IN A WALL','LIKES   OPEN DOORS','INSIDE  ONE MAN'],[['FUN',0],['PATIENCE',5],['SPRINGS',5]],
  ['Exhibit 1 is a costume.','Exhibit 1 weighs more|than a costume should.','Exhibit 1 is not|behind the glass.'],'DO NOT TOUCH THE EXHIBIT.\nTHE EXHIBIT MAY TOUCH YOU.','There is still a man within.','OCT 12 2024',84,'march',
  ['Hop1 hop1 hop1 on1 rusty2 springs1','Something2 in1 the1 old1 suit1 sings1','Forty2 years1 and1 still1 I1 grin1','There1 is1 still1 a1 man1 within2'],
  ['Hollow2 Hollow2 Hollow2 Hare1','Touch1 the1 glass1 if1 you1 would1 dare1','He1 went1 in1 and1 he1 stayed1 in1','Thirty2 springs1 beneath2 his1 skin1']),
 T('svoxie',2,'SHADOW VOXIE','YOU ARE JUST TIRED','#5a6aff','#b0c0ff','shadow_voxie_nav3os',2.2,'museum','duch_vojtecha',[82.5,86.5,90.5],
  ['BUILT   IN YOUR HEAD','SEEN    BY YOU','LIKES   WHEN YOU BLINK','WITNESSES  0'],[['FUN',2],['REAL',0],['CLOSE',5]],
  ['The camera was pointed|at an empty room.','Play the tape again.|The room is empty.','So who are you looking at?'],'YOU HAVE NOT BLINKED\nFOR ELEVEN SECONDS.','Blink again and you\'re not here.','OCT 14 2024',76,'dream',
  ['I1 am1 only2 in1 your1 eyes1','Every2 breath1 will1 make1 me1 rise1','Blink1 one1 time1 and1 I1 am1 near1','Blink1 again2 and1 you\'re1 not1 here1'],
  ['Voxie2 Voxie2 black1 as1 night1','Do1 not1 look1 for1 me1 in1 light1','What1 you1 see1 is1 just1 the1 air1','What1 you1 hear1 is1 in1 your1 chair1']),
 T('advert',3,'FRIGHTS & HIDES','OPENING SOON. BRING THE FAMILY.','#4be05a','#ffd23c','pan_kroupa_nav3os',1.86,'museum','D_nav3os',[82.5,90.5],
  ['HOST     MR. KROUPA','EXHIBITS 5','EXITS    1','VISITORS LEFT  ???'],[['FUN',5],['SCARES',5],['EXITS',1]],
  ['Mr. Kroupa bought|the suit by phone.','He did not ask|who was wearing it.','He never asked|where his father was.'],'THE MUSEUM IS CLOSED.\nWHY ARE YOU INSIDE?','Nothing here has let him go.','OCT 01 2024',126,'jingle',
  ['Come1 to1 Frights1 and1 Hides1 today2','See1 the1 things1 they1 locked1 away2','Real1 old1 suits1 and1 real1 old1 fears1','Sleeping2 here1 for1 thirty2 years1'],
  ['Frights1 and1 Hides1 bring1 mum1 and1 dad1','Best1 scare1 that1 you\'ve1 ever2 had1','Nothing2 here1 can1 hurt1 you1 though1','Nothing2 here1 has1 let1 him1 go1'])],
4:[
 T('rewind',1,'DJ REWIND','FOUR HANDS, ONE NIGHT','#d05cff','#ffe14a','dj_rewind',2.35,'disco','dark_nighttime',[82.5,86.5,90.5],
  ['BUILT   DRAWN BY EMA','HANDS   4','LIKES   YOUR LULLABY','MASK    1'],[['FUN',5],['MUSIC',5],['MASK',1]],
  ['Ema drew him with crayons.','She drew the mask first.','She did not want to draw|what was under it.'],'KEEP THE LULLABY PLAYING.\nHE HAS STOPPED DANCING.','Take his mask off. Say goodbye.','OCT 31 1997',124,'disco',
  ['Rewind2 rewind2 play1 that1 track1','Every2 dream1 is1 coming2 back1','Four1 quick1 hands1 upon2 the1 wheel1','Tell1 me1 how1 the1 bad1 dreams1 feel1'],
  ['D1 J1 Rewind2 spins1 all1 night1','Hide1 your1 toes1 and1 hold1 on1 tight1','When1 the1 lullaby3 runs1 dry1','Take1 his1 mask1 off1 say1 goodbye2']),
 T('nvoxie',2,'NIGHTMARE VOXIE','DADDY IS LATE AGAIN','#ff3a5a','#ffb03a','nightmare_voxie',2.35,'bedroom','pan_vojtech_nav4os',[82.5,86.5,90.5],
  ['BUILT   OUT OF WAITING','TEETH   TOO MANY','LIKES   WINDOWS','INSIDE  NOBODY. DADDY?'],[['FUN',0],['HUNGRY',5],['DADDY',0]],
  ['Daddy works at Voxie\'s.','Daddy did not come home.','Voxie came home.'],'IT IS WEARING\nHIS NAME TAG.','Every night I wear his name.','JUN 14 1997',88,'growl',
  ['Big1 black1 bear1 without2 a1 show1','Standing2 where1 the1 curtains2 blow1','Daddy\'s2 late1 and1 mummy2 cries1','Hungry2 teeth1 and1 empty2 eyes1'],
  ['Voxie2 Voxie2 that\'s1 not1 me1','I1 am1 what1 you1 would1 not1 see1','All1 the1 years1 he1 never2 came1','Every2 night1 I1 wear1 his1 name1']),
 T('nbunny',3,'NIGHTMARE BUNNY','HE KNOWS THE GAME','#ffe14a','#9a5cff','nightmare_hollow_bunny',2.6,'bedroom','D_nav3os',[66.0,82.5,90.5],
  ['BUILT   OUT OF ONE MEMORY','HIDES   BEHIND YOU','LIKES   HIDE AND SEEK','SECRETS 1'],[['FUN',1],['HIDING',5],['TRUST',0]],
  ['Close your eyes|and count to ten.','He counted too.','He never said|"ready or not".'],'LOOK UNDER THE BED.\nDO NOT LOOK BEHIND YOU.','Now you know. And now I know.','MAY 30 1997',80,'hop',
  ['Hop1 hop1 right1 behind2 your1 head1','Quickly2 quickly2 under2 bed1','I1 know1 all1 the1 games1 you1 play1','I1 was1 there1 that1 summer2 day1'],
  ['Hollow2 Bunny2 counts1 to1 ten1','No1 one1 saw1 her1 after2 then1','Now1 you1 know1 and1 now1 I1 know1','Where1 the1 quiet2 children2 go1'])]}
for g,L in G.items():
    for i,d in L:
        for l in d['song']['v']+d['song']['c']: assert sum(int(w[-1]) for w in l.split())==7,(i,l)
    f=os.path.join(P,f'NaV{g}_OriginalStory','data','tapes.json')
    for i,d in L: d['eyes'],d['face']=FACE[i][:2],FACE[i][2]
    json.dump(dict(L),open(f,'w'),ensure_ascii=False,indent=1)
