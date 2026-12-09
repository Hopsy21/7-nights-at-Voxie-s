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
def section(segs,music,name,vol=0.9):
    lst=f"{O}/{name}.txt"; open(lst,"w").write("".join(f"file '{s}'\n" for s in segs))
    v=f"{O}/{name}_v.mp4"; run(["-f","concat","-safe","0","-i",lst,"-c","copy",v])
    d=float(subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",v]))
    o=f"{O}/{name}.mp4"
    run(["-i",v,"-i",music,"-filter_complex",f"[1:a]atrim=0:{d},asetpts=N/SR/TB,volume={vol},afade=in:d=0.5,afade=out:st={d-1}:d=1,aformat=sample_rates=44100:channel_layouts=stereo[a]","-map","0:v","-map","[a]","-c:v","copy","-c:a","aac","-b:a","192k","-t",str(d),o]); return o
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
S.append(section([gamehead(1,"","Voxie's Fun Factory · 2023","#ff4fd8"),
  clip(1,0.3,2.3), clip(1,4,6.3,"Přežij 7 nocí jako noční hlídač."), clip(1,6.5,8.5), clip(1,8.6,10.6,"Hlídej kamery. Šetři proud."),
  clip(1,11.2,13.2), clip(1,14.3,16,"Něco tě sleduje..."), clip(1,16.2,17.8), clip(1,22,23.8)],M(1),"g1"))
S.append(section([gamehead(2,"","Broken Voxie · vyhořelá herna","#ff5a3c"),
  clip(2,0,1.8), clip(2,3.8,5.6,"Co se tu probůh stalo..."), clip(2,11.3,13.1), clip(2,13.2,15,"Najdi stopy. Odhal pravdu."),
  clip(2,15.1,17), clip(2,30.2,32,"Všechno je ohořelé."), clip(2,37.7,39.4), clip(2,39.6,41.3), clip(2,41.5,43.2), clip(2,43.4,45.1,"Fotka: Emy narozeniny")],M(2),"g2"))
S.append(section([gamehead(3,"","Frights & Hides","#4cff6a"),
  clip(3,0,0.6), clip(3,0.7,2.7,"6:00 AM. Frights & Hides hoří."), clip(3,3.2,4.7,"„D. byl můj otec.“")],M(3),"g3"))
S.append(section([gamehead(4,"","Nightmare · jaro 1997","#b05cff"),
  clip(4,0,0.9), clip(4,0.9,2.6,"„Bude to nejlepší maskotka, pane Vojtěchu.“"), clip(4,2.6,3.1), clip(4,3.1,3.55),
  clip(4,5.4,7.6,"„Jmenuju se Kroupa. Můj otec byl D.“"),
  card([("Ema. Vojtěch. D.",280,44,"white",0.2),("Každá noc odhalí kus pravdy.",360,36,"#bbbbbb",1.0)],3.2)],M(4),"g4"))
S.append(section([
  card([("7 NIGHT'S AT",220,44,"white",0.1),("VOXIE'S",280,110,"#ff4fd8",0.5),("1 · 2 · 3 · 4",420,48,"#ffd84f",1.2)],4.5),
  card([("Hraj teď na Androidu",230,40,"white",0.1),("github.com/Hopsy21/7-nights-at-Voxie-s",300,30,"#7fd7ff",0.6),("FUN FACTORY INTERACTIVE",420,44,"#ff4fd8",1.2)],4.5),
  clip(4,8.6,10.4),
  card([("...Voxie tě vidí.",320,48,"white",0.3)],3),
 ],M(1),"outro"))
lst=O+"/all.txt"; open(lst,"w").write("".join(f"file '{s}'\n" for s in S))
run(["-f","concat","-safe","0","-i",lst,"-c:v","libx264","-crf","20","-preset","medium","-c:a","aac","-b:a","192k","-movflags","+faststart",T+"/Trailer_7NightsAtVoxies_1-4.mp4"])
print("ok")
