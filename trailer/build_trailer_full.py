import subprocess, os
R="/home/user/7-nights-at-voxie-s"; T="/tmp/claude-0/s/828822512574/scratchpad/tr"; O=T+"/seg"; os.makedirs(O,exist_ok=True)
F=R+"/NaV1/fonts/mono.ttf"
V="scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,fps=30,format=yuv420p,setsar=1"
def run(a): subprocess.run(["ffmpeg","-v","error","-y"]+a,check=True)
n=[0]
def out(): n[0]+=1; return f"{O}/s{n[0]:03d}.mp4"
def esc(t): return t.replace("\\","\\\\").replace(":","\\:").replace("'","\u2019").replace(",","\\,")
def dt(t,y,size,col="white",a0=0.3):
    return f"drawtext=fontfile={F}:text='{esc(t)}':fontsize={size}:fontcolor={col}:x=(w-tw)/2:y={y}:alpha='min(1,max(0,(t-{a0})/0.5))'"
def card(lines,d):
    f=",".join(dt(t,y,s,c,a) for t,y,s,c,a in lines)
    o=out(); run(["-f","lavfi","-i",f"color=black:s=1280x720:r=30:d={d}","-vf",f+f",fade=in:0:10,fade=out:st={d-0.4}:d=0.4,format=yuv420p","-t",str(d),o]); return o
def clip(g,a,b,cap=None):
    d=b-a; vf=V+f",fade=in:0:6,fade=out:st={d-0.2}:d=0.2"
    if cap: vf+=",drawbox=y=ih-90:w=iw:h=70:color=black@0.6:t=fill,"+f"drawtext=fontfile={F}:text='{esc(cap)}':fontsize=30:fontcolor=white:x=(w-tw)/2:y=h-72"
    o=out(); run(["-ss",str(a),"-t",str(d),"-i",f"{T}/g{g}.avi","-an","-vf",vf,o]); return o
def frames(pattern,rate,d,txt=None,col="white"):
    vf=V+f",fade=in:0:8,fade=out:st={d-0.3}:d=0.3"
    if txt: vf+=","+",".join(dt(t,y,s,c,0.4) for t,y,s,c in txt)
    o=out(); run(["-framerate",str(rate),"-stream_loop","3","-i",pattern,"-vf",vf,"-t",str(d),o]); return o
def section(segs,music=None,name="x",vol=0):
    return "\n".join("file '"+x+"'" if not x.startswith("file") else x for x in segs).replace("file 'file '","file '")
L=lambda k:R+f"/NaV{k}/loading/"
M=lambda k:R+f"/NaV{k}/audio/menu.mp3"

SONG="/root/.claude/uploads/e9b4a467-4bab-5d6d-932d-a75f090c8d19/ccd3b53f-Sedm_noc__u_Voxieho_2.mp3"
S=[]
import os
def C(*lines,d=4.0):
    return card([(t,y,sz,col,a) for (t,y,sz,col,a) in lines],d)
W="white"; G_="#bbbbbb"
# ---------- INTRO ----------
S.append(section([frames(L(1)+"pre%02d.jpg",10,4.5),
  C(("Kde to všechno začalo...",300,44,W,0.2),("první prototyp · jeden HTML soubor",380,32,"#7fd7ff",1.0),d=3.8),
  clip(0,1.0,3.5,"Night at Voxie's – původní HTML verze"), clip(0,3.5,6.8,"Kancelář. Dveře. Světla."), clip(0,7.0,9.8),
  clip(0,10.2,14.0,"Kamery."), clip(0,16.5,21.5),
  C(("V roce 1997 se v herně",250,40,W,0.2),("VOXIE'S FUN FACTORY",320,64,"#ff4fd8",0.8),("něco stalo.",420,40,W,1.6),d=4.2),
  C(("Hlídač D. nosil Hollow Bunnyho.",250,38,W,0.2),("Hrál si s malou Emou na schovávanou.",320,34,G_,1.0),("Pak zhasla světla.",410,44,"#ff4f4f",2.0),d=5.0),
]))
# ---------- DÍL 1 ----------
S.append(section([C(("2023.",250,48,"#ffd84f",0.1),("Herna je dávno zavřená.",330,40,W,0.6),("Nový hlídač nastupuje na 7 nocí.",390,36,G_,1.3),d=4.0),
  clip("day",0.8,2.9,"Ve dne: denní směna s D."), clip("day",4.3,5.8), clip("day",6.5,8.6,"„Ahoj, já jsem D.“"),
  clip(1,4,6.3,"V noci: kamery, dveře, světla."), clip(1,6.5,8.5), clip(1,8.6,10.6,"Hlídej proud."),
  clip(1,11.2,13.2), clip(1,14.3,16,"Něco tě sleduje..."),
  clip("1t",17.4,19.6), clip("1t",20.6,23.3),
  clip("day",10.8,14.5,"Noc 7: D. má klíč."),
  C(("ARCHIV 1997",290,52,"#ff4fd8",0.1),("minihry odhalují minulost",370,34,W,0.7),d=3.0),
  clip("1t",1.0,4.4,"Oslava. 14. června 1997."), clip("1t",4.9,7.9,"Schovka."), clip("1t",8.9,12.0,"Obchůzka."), clip("1t",12.9,16.4,"Zámky obleku."),
  C(("EASTER EGG",290,52,"#ffd84f",0.1),("Po zavíračce",370,36,W,0.7),d=3.0),
  clip("egg",2.1,4.2), clip("egg",4.3,8.4,"Pan Vojtěch – pořád v tom obleku."), clip("egg",8.6,11.5),
  clip("egg",12.8,18.5,"Teď jsi Ema – uvnitř Cocoy."), clip("egg",19.2,22.0),
  clip("egg",28.0,33.0,"Herna Voxie's lehla popelem."), clip("egg",38.0,41.0),
  clip(1,22,23.8),
]))
# ---------- DÍL 2 ----------
S.append(section([C(("Hlídač přežil.",250,44,W,0.1),("Herna vyhořela.",320,44,"#ff5a3c",0.8),("Ale v troskách něco zůstalo...",400,36,G_,1.5),d=4.2),
  clip(2,3.8,5.6,"Co se tu proboha stalo..."), clip(2,11.3,13.1), clip(2,13.2,15,"Najdi stopy. Odhal pravdu."),
  clip(2,15.1,17), clip(2,30.2,32,"Všechno je ohořelé."), clip(2,39.6,41.3,"Zničený Voxie"), clip(2,41.5,43.2,"Hollow Bunny"),
  clip("2t",19.0,21.6), clip("2t",22.2,25.0,"Stínová Cocoa"),
  C(("7 MINIHER",300,52,"#ff5a3c",0.1),("noc, kdy herna shořela",380,34,W,0.7),d=2.8),
  clip("2t",1.2,3.4,"Zavírací směna"), clip("2t",3.6,5.8,"Jiskra"), clip("2t",6.0,8.2,"Plameny"), clip("2t",8.4,10.6,"Hasiči"),
  clip("2t",10.8,13.0,"Deník"), clip("2t",13.2,15.4,"Kanystr"), clip("2t",15.6,17.8,"Srdce"),
  clip(2,43.4,45.1,"Fotka: Emy narozeniny"),
]))
# ---------- DÍL 3 ----------
S.append(section([C(("D. byl zatčen.",230,44,W,0.1),("Při převozu utekl a schoval se v Hollow Bunnym.",310,30,G_,0.7),("Springlocky povolily.",380,40,"#4cff6a",1.4),("Zrodil se HOLLOW HARE.",440,40,"#4cff6a",2.0),d=4.8),
  clip("3l",4.5,9.5,"Říjen 2004. Frights & Hides."), clip("3l",15.0,19.5,"„Vítejte! Já jsem Kroupa, majitel.“"), clip("3l",22.5,27.5,"„A tohle je naše hvězda.“"),
  clip("3b",0.3,2.3,"Noční směna."), clip("3b",2.4,5.6,"Sleduj ho na kamerách."), clip("3b",5.7,10.2),
  clip("3b",11.0,14.8,"Posviť do dveří..."), clip("3b",15.2,18.2,"...a nezapomeň na větrání."), clip("3b",19.3,22.3),
  clip(3,0.7,2.7,"6:00 AM. Frights & Hides hoří."), clip(3,3.2,4.7,"„D. byl můj otec.“"),
]))
# ---------- DÍL 4 ----------
S.append(section([C(("Ale všechno začalo dřív.",250,42,W,0.1),("Jaro 1997.",320,56,"#b05cff",0.8),("Malou Emu trápí noční můry...",410,36,G_,1.5),d=4.5),
  clip("4b",0.2,1.9,"Bouřka. Pokoj. Tma."), clip("4b",1.9,5.6,"Něco otevírá dveře."), clip("4b",6.0,10.0,"Skříň už není prázdná."),
  clip("4b",10.4,13.2,"Drž světlo..."), clip("4b",13.2,15.6),
  C(("VZPOMÍNKY",300,52,"#b05cff",0.1),("co se doopravdy stalo",380,34,W,0.7),d=2.8),
  clip("4l",0.5,6.0,"„Ahoj, děti! Já jsem Hollow Bunny!“"), clip("4l",19.5,22.8,"Představení"), clip("4l",23.0,26.3,"Schovávaná"),
  clip("4l",26.5,29.8), clip("4l",30.0,33.3), clip("4l",33.5,38.5,"„Bude to nejlepší maskotka, pane Vojtěchu.“"),
  clip(4,5.4,7.6,"„Jmenuju se Kroupa. Můj otec byl D.“"),
]))
# ---------- KONEC ----------
S.append(section([
  C(("D. zabil Emu.",230,44,"#ff4f4f",0.1),("Její duše skončila v Cocoe.",300,36,W,0.9),("Pan Vojtěch zemřel ve Voxiem.",360,36,W,1.7),("Otec a dcera. Navždy uvěznění.",440,36,"#ffd84f",2.6),d=6.0),
  C(("7 NIGHT'S AT",220,44,W,0.1),("VOXIE'S",280,110,"#ff4fd8",0.5),("KOMPLETNÍ SÉRIE",420,44,"#ffd84f",1.2),d=5.0),
  C(("Hraj teď na Androidu",230,40,W,0.1),("github.com/Hopsy21/7-nights-at-Voxie-s",300,30,"#7fd7ff",0.6),("FUN FACTORY INTERACTIVE",420,44,"#ff4fd8",1.2),d=5.0),
  "__END__",
]))

# dorovnat na délku songu poslední kartou
songd=float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",SONG]))
def segdur(p): return float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",p]))
lines=[l for x in S for l in x.split("\n")]
paths=[l[6:-1] for l in lines if l.startswith("file '") and l.endswith("'") and "__END__" not in l]
tot=sum(segdur(p) for p in paths)
rest=max(4.0,songd-tot)
print("total before end", tot, "end card", rest)
endc=C(("...Voxie tě vidí.",320,52,W,0.6),d=rest)
lst=O+"/all.txt"; open(lst,"w").write("\n".join(S).replace("file '__END__'","file '"+endc+"'")+"\n")
v=O+"/all_v.mp4"; run(["-f","concat","-safe","0","-i",lst,"-c","copy",v])
d=segdur(v)
OUT=T+"/Trailer_7NightsAtVoxies_FULL.mp4"
run(["-i",v,"-i",SONG,"-filter_complex",f"[1:a]atrim=0:{d},asetpts=N/SR/TB,afade=out:st={d-2}:d=2[a]","-map","0:v","-map","[a]","-c:v","libx264","-crf","20","-preset","medium","-c:a","aac","-b:a","192k","-movflags","+faststart","-t",str(d),OUT])
print("ok", d)
