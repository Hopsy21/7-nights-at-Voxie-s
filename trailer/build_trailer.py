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
S=[]
# INTRO
S.append(section([
  frames(L(1)+"pre%02d.jpg",10,4.5),
  card([("V roce 1997 se v herně",250,40,"white",0.2),("VOXIE'S FUN FACTORY",320,64,"#ff4fd8",0.8),("něco stalo.",420,40,"white",1.6)],4),
  card([("Někdo zhasl světla.",280,44,"white",0.2),("A animatronici se začali hýbat...",360,40,"#bbbbbb",1.2)],3.5),
 ],M(1),"intro"))
def gamehead(k,title,sub,col):
    return card([("7 NIGHT'S AT VOXIE'S",270,44,"white",0.1),(str(k),330,90,col,0.4),(sub,450,34,col,0.8)],2.6)+"\nfile '"+frames(L(k)+"vox%02d.jpg",11,2.6)
S.append(section([card([("2023.",250,48,"#ffd84f",0.1),("Herna je dávno zavřená.",330,40,"white",0.6),("Nový hlídač nastupuje na 7 nocí.",390,36,"#bbbbbb",1.3)],4),
  clip(1,4,6.3,"Přežij 7 nocí jako noční hlídač."), clip(1,6.5,8.5), clip(1,8.6,10.6,"Hlídej kamery. Šetři proud."),
  clip(1,11.2,13.2), clip(1,14.3,16,"Něco tě sleduje..."), clip(1,16.2,17.8), clip(1,22,23.8)],M(1),"g1"))
S.append(section([card([("Hlídač přežil.",250,44,"white",0.1),("Herna vyhořela.",320,44,"#ff5a3c",0.8),("Ale v troskách něco zůstalo...",400,36,"#bbbbbb",1.5)],4.2),
  clip(2,3.8,5.6,"Co se tu probůh stalo..."), clip(2,11.3,13.1), clip(2,13.2,15,"Najdi stopy. Odhal pravdu."),
  clip(2,15.1,17), clip(2,30.2,32,"Všechno je ohořelé."), clip(2,37.7,39.4), clip(2,39.6,41.3), clip(2,41.5,43.2), clip(2,43.4,45.1,"Fotka: Emy narozeniny")],M(2),"g2"))
S.append(section([card([("D. byl zatčen.",230,44,"white",0.1),("Při převozu utekl a schoval se v Hollow Bunnym.",310,30,"#bbbbbb",0.7),("Springlocky povolily.",380,40,"#4cff6a",1.4),("Zrodil se HOLLOW HARE.",440,40,"#4cff6a",2.0)],4.8),
  clip("3b",0.3,2.3,"Frights & Hides. Noční směna."), clip("3b",2.4,5.6,"Sleduj ho na kamerách."), clip("3b",5.7,10.2),
  clip("3b",11.0,14.8,"Posviť do dveří..."), clip("3b",15.2,18.2,"...a nezapomeň na větrání."), clip("3b",19.3,22.3),
  clip(3,0.7,2.7,"6:00 AM. Frights & Hides hoří."), clip(3,3.2,4.7,"„D. byl můj otec.“")],M(3),"g3"))
S.append(section([card([("Ale všechno začalo dřív.",250,42,"white",0.1),("Jaro 1997.",320,56,"#b05cff",0.8),("Malou Emu trápí noční můry...",410,36,"#bbbbbb",1.5)],4.5),
  clip("4b",0.2,1.9,"Bouřka. Pokoj. Tma."), clip("4b",1.9,5.6,"Něco otevírá dveře."), clip("4b",6.0,10.0,"Skříň už není prázdná."),
  clip("4b",10.4,13.2,"Drž světlo..."), clip("4b",13.2,15.6),
  clip(4,0.9,2.6,"„Bude to nejlepší maskotka, pane Vojtěchu.“"),
  clip(4,5.4,7.6,"„Jmenuju se Kroupa. Můj otec byl D.“"),
  card([("D. zabil Emu.",230,44,"#ff4f4f",0.1),("Její duše skončila v Cocoe.",300,36,"white",0.9),("Pan Vojtěch zemřel ve Voxiem.",360,36,"white",1.7),("Otec a dcera. Navždy uvěznění.",440,36,"#ffd84f",2.6)],5.5)],M(4),"g4"))
S.append(section([
  card([("7 NIGHT'S AT",220,44,"white",0.1),("VOXIE'S",280,110,"#ff4fd8",0.5),("KOMPLETNÍ SÉRIE",420,44,"#ffd84f",1.2)],4.5),
  card([("Hraj teď na Androidu",230,40,"white",0.1),("github.com/Hopsy21/7-nights-at-Voxie-s",300,30,"#7fd7ff",0.6),("FUN FACTORY INTERACTIVE",420,44,"#ff4fd8",1.2)],4.5),

  card([("...Voxie tě vidí.",320,48,"white",0.3)],3),
 ],M(1),"outro"))
lst=O+"/all.txt"; open(lst,"w").write("\n".join(S)+"\n")
v=O+"/all_v.mp4"; run(["-f","concat","-safe","0","-i",lst,"-c","copy",v])
d=float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",v]))
run(["-i",v,"-i",M(1),"-filter_complex",f"[1:a]atrim=0:{d},asetpts=N/SR/TB,afade=in:d=1,afade=out:st={d-3}:d=3[a]","-map","0:v","-map","[a]","-c:v","libx264","-crf","20","-preset","medium","-c:a","aac","-b:a","192k","-movflags","+faststart","-t",str(d),T+"/Trailer_7NightsAtVoxies_1-4.mp4"])
print("ok")
