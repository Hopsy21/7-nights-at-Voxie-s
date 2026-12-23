"""Seznam všech replik hry 3 -> data/voices_en.json (soubor podle věty) a HLASKY_NAV3.txt pro nahrávání."""
import json,re,glob
SRC=''.join(open(f).read() for f in glob.glob('scripts/*.gd') if '/_' not in f)
WHO=[("kroupa","TOMAS KROUPA (dospělý majitel)","O","podnikatel, veselý, trochu slizký; čím dál nervóznější, na konci zlomený"),
("hrac","HRÁČ (hlídač)","P","klidný, unavený; vzpomínky jako vypravěč"),
("hare","HOLLOW HARE (D. uvnitř obleku)","H","chraplavý, bolestivý šepot, kovový nádech"),
("d","D. (živý, noční hlídač)","G","nízký hlas, studený, vyhýbavý; v noci 4 krutý"),
("tomas","MALÝ TOMÁŠ (8 let)","T","zvědavý kluk, pak vyděšený"),
("vojtech","PAN VOJTĚCH (duše ve Voxiem)","V","vzdálený, smutný, s ozvěnou"),
("ema","EMA (duch)","E","malá holčička, s ozvěnou"),
("shadow","SHADOW VOXIE","S","hluboký, zkreslený")]
D={}
def a(w,sec,*l):
    for x in l: D.setdefault(w,[]).append((sec,x))
K="kroupa";P="hrac";H="hare"
a(K,"Noc 1 – prohlídka","Welcome to Frights and Hides! I'm Kroupa, the owner.","Everything you see here was dug out of the ruins of old Voxie's.","This is the arcade. The machines are burnt, but people love them.","And this is our star. Voxie Bear. Well, what's left of him. Don't touch!","Cocoa's head. It's in a case because people kept trying to take it home.","The pizzeria. The tables are original. Even the party hats.","The archive. This drawing was found in the ball pit. Somebody wrote DAD on it.","And back here is the backstage. They brought in that rabbit yesterday.","We call him Hollow Hare. The smell is a special effect, they say. Stay away from him.","This is your office. The computer is new. Windows XP.","You'll write me a report every night. No report, no pay.","You can close the door and the vent, but then you can't breathe in here. Good luck.")
a(K,"Noc 2","So, you made it through the first night? Excellent.","Visitors say the rabbit was standing somewhere else than we left him. Special effects.","Well, look at that! Then you're the right person for this job.","I brought you a coffee. You look like you will need it.")
a(K,"Noc 3","The museum called. They want to buy that rabbit! For a fortune.","And stack the boxes backstage tonight. The rabbit needs his space.","Haha! Ghosts. We'll sell that to the visitors.","Sorry, the museum again. Yes. Yes! I will call you back.")
a(K,"Noc 4","One of the temps fainted by the backstage today. Said he heard the rabbit talk.","And mop the floor, there's mud everywhere. Pills are in the drawer.","Think what you like. It's just a suit with locks.","Here, take mine too. I have not been sleeping well.")
a(K,"Noc 5","The rabbit's head has moved again. The visitors must have turned it.","Don't stare at him for too long. They say it makes people sick.","Haha, and I'm the pope. Write your reports and don't be scared.","I had a dream about my father. He stood right here, in this door.","I don't know. He would not turn around.")
a(K,"Noc 6","The museum comes tomorrow. Check every exhibit tonight. Everything has to be in place.","Haha. Think what you like. Tomorrow is the last night.","Me? I just came in. Are you all right?")
a(K,"Noc 7","The last night. In the morning they take the rabbit away and you can rest.","Just make sure nothing gets broken, all right? Good night.","Look. This is the only photo I have of him.","My father. He was a night guard too. At Voxie's.","Everybody just called him D. Why? You look pale.")
a(K,"Konec – po požáru","My house... my exhibits. Everything is gone.","You. You survived this?","Those are not props. Those are bones.","That badge. That key... I know that key.","He left for the night shift when I was a little boy. He never came home.","D. was my father.","I will never forgive you for this. I will find you.")
a(P,"Vzpomínka před nocí 1 (požár)","July fifteenth, 2023. Six in the morning. My last shift at Voxie's was over.","I was already on my way home. But somebody was still inside.","It was D. He burned down everything that could talk about him.","Voxie. Cocoa. Squirm. All of it, in a few minutes.","And then the police came for me.")
a(P,"Příjezd autem a prohlídka","Finally, a normal job. No animatronics.","Frights and Hides. A horror house made of what was left of Voxie's.","The place I used to guard is nothing but ash now. And here are its remains.","Voxie. I remember him when he still stood on the stage.","Cocoa. I saw her burn that night.","That rabbit. There's something inside him. I can feel it.")
a(P,"Vyprávění před nocí 2","Not long ago I was still guarding Voxie's.","I left at six in the morning. Minutes later the whole place was in flames.","The police thought it was me.")
a(P,"Vyprávění před nocí 3","In ninety-seven, little Ema disappeared at her birthday party.","Her soul ended up in the Cocoa suit. I saw her. She talked to me.","And her dad, Mr. Vojtech, stayed inside the Voxie suit.")
a(P,"Vzpomínka před nocí 4 (D. ničí animatroniky)","That night he locked the door behind me. And he stayed inside. Alone with them.","In the morning he said they broke down by themselves. A few days later he burned what was left.")
a(P,"Vyprávění před nocí 4","The guard, D., knew everything back then. He had the key to the office.","They arrested him after the fire. He escaped on the way to court.","He hid in Mr. Vojtech's storage. Inside the old Hollow Bunny suit.")
a(P,"Vyprávění před nocí 5","Hollow Bunny had been shut down since 1980. Because of the locks.","The locks gave way as he ran. One after another.","Nobody found him. Only a rabbit, sitting a little differently than before.")
a(P,"Vyprávění před nocí 6","Kroupa bought everything that survived the fire. The rabbit too.","And now he wants to sell it to a museum. With D. inside.","I can't let that happen. It has to end here.")
a(P,"Vyprávění před nocí 7","It ends tonight.","Voxie's burned down once. This place will burn too.","For Ema. For Mr. Vojtech. Even for D.")
a(P,"Rozhovory s Kroupou (noci 2–7)","Mr. Kroupa, I know that place. I was the guard there when it burned down.","I saw Cocoa's ghost in that place. A little girl. Ema.","That rabbit. There's a person inside. I think it's D., the guard who escaped.","D. is dead. The locks crushed him when he put the suit on. He's still inside.","What did he want?","I fear for my life, Mr. Kroupa. He gets closer every night.","How long have you been standing there?","It ends tonight. One way or another.","At Voxie's... What was his name?","Go home, Mr. Kroupa. Please. Go home now.")
a(P,"Během noci","I have to open the door first.","The rabbit. He's looking the other way again.","It has to be here somewhere. The gas can.","Got it.","Burn. Burn with him inside.")
a(H,"Během nocí","I see you, guard.","Let me out. It hurts.","The locks keep clicking.","Why are you watching? Come closer.","Nobody will hear you in here.","Open the door.","I'm inside. I'm still inside.","I am not a rabbit.","My name is D. Do you remember me?","The locks crushed me.","I'm dead. And I'm still here.")
a(H,"Když na něj blikneš světlem","Turn it off!","My eyes… my eyes are burning…")
a(H,"Jumpscare","Got you.")
a(H,"Požár (noc 7)","It's burning! No! No!")
a("d","Vzpomínka před nocí 1 (požár)","No evidence. No witnesses.")
a("d","Vzpomínka před nocí 3 (rok 1997, hádka s Tomášem)","At work. Go to bed, Tomas.","Something broke. The lights went out. I had to fix it.","...What?","There was... an accident. The lights went out and I...","And nothing. Forget it. It's grown-up stuff.","You were dreaming. It was raining, thunder, the arcade machines...","Tomas. That's enough.","Mr. Vojtech went home. Do you understand? He went home.","You will tell no one. Not Mom. Not the police.","TO YOUR ROOM! NOW!","...Go to sleep, Tomas.")
a("d","Vzpomínka před nocí 4","You're fired. You see too much, you ask too much.","Leave the keys. Get out.","Look at me, Ema. Still smiling after all these years.","Quiet now.","You should have stayed dead, Vojtech.","And you. You always played too loud.","You won't be watching me anymore.")
a("d","Konec – shořelý, než se rozpadne (slabý hlas)","Tomas... my boy...")
a("tomas","Vzpomínka před nocí 3 (rok 1997)","Dad? Where have you been? It's almost one.","At work? But Voxie's closes at ten.","I know they went out. I was there.","I waited for you outside, by the back door. I wanted to ride home with you.","What happened at that party, Dad? Where is the birthday girl? Where is Ema?","And you what?","And then I heard Mr. Vojtech. He was screaming, Dad. So loud.","The machines were off! Everything was dark!","And then it stopped. Just like that. And you came out an hour later.","Why were you at work so long, Dad? What were you doing there?","Then why was the yellow rabbit moving in the window, when nobody was there?","Dad... did you do something to him?","Mr. Vojtech isn't coming back, is he?")
a("vojtech","Noc 7 (Voxie volá)","Ema. Ema, where are you?","I am Vojtech. Help me.","Don't hurt him. It's not his fault.")
a("vojtech","Vzpomínka před nocí 4 (rozzlobený)","Let go of my daughter!")
a("vojtech","Konec","Thank you for not leaving my soul in this suit.","I am free.")
a("ema","Vzpomínka před nocí 4 (křičí)","Daddy! Daddy, help me!")
a("ema","Konec","It is over. We can go home now.")
a("shadow","Když se na něj díváš moc dlouho","I am not Vojtech.")
J={};o=[];md=[];n=0
for k,name,code,how in WHO:
    o+=["","="*70,f"{name}   [{len(D[k])} vět]",f"Jak mluví: {how}","="*70]; md+=["",f"### {name}",f"*{how}*"]
    last=None
    for i,(sec,x) in enumerate(D[k],1):
        assert x in SRC,(k,x)
        f=f"{k}_{i:02d}"; assert k+"|"+x not in J,x
        J[("ema" if k=="ema" else k)+"|"+x]=f; n+=1
        if sec!=last: o+=["","-- "+sec]; md+=["","**"+sec+"**"]; last=sec
        o.append(f"{f}.mp3   {x}"); md.append(f"- `{f}` {x}")
json.dump(J,open('data/voices_en.json','w'),ensure_ascii=False,indent=0)
head=["7 NIGHTS AT VOXIE'S 3 - VŠECHNY HLÁŠKY",f"Celkem {n} vět. Každou ulož jako soubor s uvedeným názvem (mp3, wav nebo ogg)","a pošli mi je v jednom zipu. Hra si je podle názvu najde sama.","Co nenahraješ, zůstane jako titulek (nebo původní česká nahrávka)."]
open('HLASKY_NAV3.txt','w').write('\n'.join(head+o)+'\n'); print(n,{k:len(v) for k,v in D.items()}); open('/tmp/claude-0/s/828822512574/scratchpad/md.txt','w').write('\n'.join(md))
