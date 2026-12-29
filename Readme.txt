
 ██████████████████████████████████████████████████████████████████████████
 █                7     N I G H T ' S                                     █
 █               7     N I G H T ' S                                      █
 █                                                                        █
 █                    A T     V O X I E ' S                               █
 █                                                                        █
 █        Hororová série z kostičkového světa herny                       █
 █                 ~ VOXIE'S FUN FACTORY ~                                █
 █                                                                        █
 █        vytvořilo  F U N   F A C T O R Y   I N T E R A C T I V E        █
 █                                                                        █
 ██████████████████████████████████████████████████████████████████████████

     "Vítej v herně, kde se medvědi usmívají...
      ...a v noci tě sledují kamerami."


==========================================================================
  OBSAH
==========================================================================

   [1]  Co je 7 Night's at Voxie's
   [2]  Hry v sérii
   [3]  Stažení a instalace
   [4]  Jak se hraje
   [5]  Postavy
   [6]  LORE - celý příběh
   [7]  Časová osa
   [8]  Obsah repozitáře
   [9]  Pro vývojáře - úprava a sestavení
   [10] Tým a poděkování


==========================================================================
  [1]  CO JE 7 NIGHT'S AT VOXIE'S
==========================================================================

   7 Night's at Voxie's je hororová survival série pro Android, inspirovaná
   hrami typu Five Nights at Freddy's. Celý svět je postavený z kostiček
   (voxelů) a odehrává se kolem rodinné herny Voxie's Fun Factory,
   jejích maskotů - a temného tajemství, které se v ní skrývá od roku 1997.

   Každý díl = 7 nocí. Přežij do 6:00 ráno, hlídej kamery, šetři proud
   a zjisti, co se doopravdy stalo s malou Emou.

   Engine ......... Godot Engine 4.3 (renderer Compatibility)
   Platforma ...... Android (APK)
   Jazyk .......... čeština
   Žánr ........... horor / survival / příběhová záhada


==========================================================================
  [2]  HRY V SÉRII
==========================================================================

  +------------------------------------------------------------------------+
  |  DÍL 0  ·  NIGHT AT VOXIE'S  (původní HTML verze)          verze MVP   |
  +------------------------------------------------------------------------+
  |  Úplně první prototyp, kde to všechno začalo. Jeden HTML soubor,       |
  |  stačí otevřít v prohlížeči. Složka: NaV0_Original_HTML/               |
  +------------------------------------------------------------------------+

  DÍL 1  ·  Voxie's Fun Factory   (Original Story 3.8.1)
   Červenec 2023. Nastupuješ jako noční hlídač do staré herny. Voxie,
   Cocoa a Squirm se v noci hýbou a správce D. ti neříká všechno. Po
   sedmé noci herna shoří.

  DÍL 2  ·  Broken Voxie   (Original Story 3.4.1)
   O týden později. Policie hledá žháře a D. ti volá, že ho v troskách
   drží Burnt Voxie. Vracíš se do vyhořelé herny, kde čekají i Shadow
   Cocoa a Broken Squirm.

  DÍL 3  ·  Frights & Hides   (Original Story 3.5.1)
   Říjen 2024. Tomáš Kroupa vystavuje zbytky herny ve strašidelném domě.
   Hlídáš ho a jeden exponát, Hollow Hare, stojí každou noc jinde.

  DÍL 4  ·  Nightmare   (Original Story 2.9.0)
   Jaro 1997. Jsi malá Ema ve svém pokojíku a venku je bouřka. Chodí za
   tebou Nightmare Voxie, Nightmare Hollow Bunny a Dark Nighttime.
   Minihry vysvětlí, jak to všechno začalo.

   Original Story jsou přestavěné verze všech čtyř dílů, podle kterých
   je psaný příběh níže. Zdrojové projekty: NaV1_OriginalStory až
   NaV4_OriginalStory. V každém díle jsou čtyři kousky Eminy kresby; kdo
   je najde všechny, odemkne ve čtyřce tajný konec HOME. Hry jsou
   anglicky, české titulky se zapínají v nastavení.

   APK ve složce APKs/ s koncovkou _OriginalStory jsou tyto nové verze.
   Soubory bez ní jsou starší verze s původním příběhem.

   Doporučené pořadí hraní: 1 -> 2 -> 3 -> 4
   (Díl 4 je prequel - nejvíc dává smysl, až znáš první tři.)


==========================================================================
  [3]  STAŽENÍ A INSTALACE
==========================================================================

   1) Na GitHubu otevři složku  APKs/
   2) Klikni na hru, např. SevenNightsAtVoxies1.apk
   3) Vpravo nahoře klikni na  "Download"  (ikona šipky dolů)
   4) Na telefonu otevři stažený soubor
   5) Pokud se Android zeptá, povol "Instalaci z neznámých zdrojů"
   6) Nainstaluj a hraj!

   ✔ Každá hra má vlastní ID aplikace
       cz.voxies.sevennights.nav1 ... nav4
     -> instalují se VEDLE SEBE a nepřepisují staré verze
        (Night at Voxie's / Remastered).

   Verze Original Story mají vlastní ID (nav1os ... nav4os) a mohou být
   v telefonu spolu se staršími. Novou verzi instaluj přes starou,
   postup zůstane.

   Velikosti:
     SevenNightsAtVoxies1.apk ................ 63 MB
     SevenNightsAtVoxies1_OriginalStory.apk .. 96 MB
     SevenNightsAtVoxies2.apk ................ 82 MB
     SevenNightsAtVoxies2_OriginalStory.apk .. 95 MB
     SevenNightsAtVoxies3.apk ................ 78 MB
     SevenNightsAtVoxies3_OriginalStory.apk .. 78 MB
     SevenNightsAtVoxies4.apk ................ 50 MB
     SevenNightsAtVoxies4_OriginalStory.apk .. 77 MB


==========================================================================
  [4]  JAK SE HRAJE
==========================================================================

   ◆ Cíl: přežij noc od 0:00 do 6:00. Celkem 7 nocí.
   ◆ Levý joystick = chůze, tah prstem vpravo = rozhlížení.
   ◆ Tlačítka: běh (stamina), skok, baterka, kamery, dveře.
   ◆ Hlídej PROUD - každá kamera, světlo a zavřené dveře ho žerou.
   ◆ Poslouchej. Kroky, hlasy a zvuky zapínání prozradí, kdo jde.
   ◆ Hledej tajemství: kresby, e-maily, novinové články a easter eggy.
   ◆ Každá postava má svůj styl útoku - nauč se je.

   Při spuštění uvidíš:
     logo Fun Factory Interactive -> loading s Voxiem daného dílu -> menu


==========================================================================
  [5]  POSTAVY
==========================================================================

   (Popisy prozrazují příběh.)

   LIDÉ
   ----
   ● Pan Vojtěch ....... Majitel herny, Emin táta. Zemřel ve Voxiem a jeho
                         duše v něm zůstala.
   ● Ema ............... Jeho dcera, v květnu 1997 jí bylo devět. Její
                         duše je v Cocoe.
   ● D. ................ Pomocník z dílny, pak noční hlídač a v roce 2023
                         správce. Zabil Emu, nechal zemřít Vojtěcha a
                         zapálil hernu.
   ● Tomáš Kroupa ...... Syn D. V roce 1997 mu bylo osm, v roce 2024
                         vlastní Frights & Hides.
   ● Hlídač ............ Postava hráče v dílech 1, 2 a 3.
   ● Náčelník Král ..... Policista, který hlídače zatkne a pak očistí.
   ● Anička a Ela ...... Děti z oslavy. Aničku schovala Cocoa v trubkách.

   ANIMATRONICI
   ------------
   ● Voxie Bear ........ Springlock medvěd z roku 1979, hvězda pódia.
                         Uvnitř je pan Vojtěch. Verze: klasický, Burnt,
                         Shadow, Nightmare.
   ● Cocoa ............. Králičí maskotka z roku 1997. Uvnitř je Ema.
                         Verze: klasická, Shadow, plyšová, utržená hlava.
   ● Squirm ............ Kytarista z roku 1997. Verze: klasický, Broken.
   ● Hollow Bunny ...... Žlutý springlock králík z roku 1980, odstavený
                         kvůli zámkům. Potají ho nosil D. Verze: normální,
                         Nightmare.
   ● Hollow Hare ....... Hollow Bunny s mrtvým D. uvnitř. Verze: normální,
                         ohořelý.
   ● DJ Rewind / Dark Nighttime  Čtyřruký DJ, kterého nakreslila Ema. V
                         nočních můrách se mění v Dark Nighttime. Verze:
                         hodný, noční můra.

   Všechny 3D modely najdeš ve složce  postavy/  (.glb + textury).


==========================================================================
  [6]  LORE - CELÝ PŘÍBĚH
==========================================================================

   !!! POZOR - SPOILERY CELÉ SÉRIE !!!

   ~~~ Počátky (1979–1980) ~~~

   Dílna VoxieWorks postaví v roce 1979 medvěda Voxieho, springlock
   oblek, který se dá nosit jako kostým, nebo nechat hýbat samotný. O
   rok později přibude žlutý králík Hollow Bunny.

   Pružinové zámky ale povolují samy. Pan Vojtěch oba obleky ještě v
   roce 1980 odstaví. Jeho pomocník z dílny, D., si potají nechá klíč.

   ~~~ Herna a odmítnutý společník (1993–1997) ~~~

   V roce 1993 pan Vojtěch otevře hernu Voxie's Fun Factory a Voxie se
   vrátí na pódium. Začátkem roku 1997 za ním přijde D. a chce být
   spoluvlastníkem. Vojtěch odmítne a nabídne mu jen místo nočního
   hlídače.

   D. si začne potají oblékat Hollow Bunnyho a hraje si s Vojtěchovou
   devítiletou dcerou Emou na schovávanou. Zvuk zapínání dělá sám, aby
   věřila, že je to opravdový robot.

   ~~~ Noční můry (duben–květen 1997) – Díl 4 ~~~

   Emu sedm nocí trápí noční můry: Nightmare Voxie, Nightmare Hollow
   Bunny a Dark Nighttime, zkažená podoba DJ Rewinda, kterého si sama
   nakreslila. Sedmou noc už ví, kdo je v obleku.

   Druhý den zhasnou v herně světla. D. v obleku Hollow Bunnyho odvede
   Emu k míčkovému bazénku. Tam zemře. Její táta projde kolem a nic
   nenajde. Nic nenajde ani policie.

   ~~~ Cocoa (květen 1997) ~~~

   D. sestaví novou maskotku, králičí Cocou, a Emu do ní ukryje. Pan
   Vojtěch se dívá:

       „Ema by ji milovala. Kdyby tu byla.“

   Když odejde, uvnitř se někdo probudí:

       „Tati? Kde to jsem?“

   ~~~ Oslava (14. 6. 1997) ~~~

   Pan Vojtěch věří na duše a Emu pořád vídá. Uspořádá proto oslavu
   jejích desátých narozenin, kterých se nedožila, a sám vystoupí ve
   Voxiem. D. předem povolil dva zámky a uprostřed večera zhasne. Oblek
   se sevře a Vojtěch v něm zemře.

   D. v noci vyhodí tělo do popelnice. Do obleku přijde kovová kostra,
   ale Vojtěchova duše zůstane ve Voxiem. Cocoa ve tmě schová Eminu
   kamarádku Aničku do trubek a tu najdou živou.

   Venku u zadních dveří čeká na tátu osmiletý Tomáš, syn D. Slyší
   Vojtěcha křičet. Doma se ptá, D. ho okřikne a po pár týdnech zmizí.

   ~~~ Nový hlídač (červenec 2023) – Díl 1 ~~~

   Do herny nastoupí nový noční hlídač. Voxie, Cocoa a kytarista Squirm
   se v noci hýbou. Otec a dcera jsou pořád uvnitř.

   D. tu teď dělá správce. Hlídače vyhodí a v noci se s animatroniky
   vypořádá sám: Cocoe utrhne hlavu, Voxieho rozbije a Squirmovi vrazí
   do hlavy kytaru a vyrve mu oči. 15. července 2023 krátce po šesté
   ráno hernu zapálí a vinu nechá na hlídači.

   ~~~ Trosky (červenec 2023) – Díl 2 ~~~

   O týden později hlídači zavolá D., že ho v troskách drží Burnt Voxie.
   Hlídač se vrátí a sedm nocí čelí Burnt Voxiemu, Shadow Cocoe a Broken
   Squirmovi. D. tam nikdy nebyl.

   Cestou domů hlídače zatkne náčelník Král. Otisky na kanystru a záznam
   kamery 7 ale ukážou na D. a hlídač je volný.

   ~~~ Hollow Hare (srpen 2024) ~~~

   Dopadený D. uteče při převozu k soudu a ukryje se ve skladu, kam
   odvezli zbytky herny. Vleze si do Hollow Bunnyho. Zámky povolí jeden
   po druhém. Vznikne Hollow Hare: oblek, který chodí, a D. je pořád
   uvnitř.

   ~~~ Frights & Hides (říjen 2024) – Díl 3 ~~~

   Tomáš Kroupa koupí všechno, co přežilo požár, a otevře strašidelný
   dům Frights & Hides. Netuší, kdo je v králíkovi, kterého vystavuje.
   Hlídat nastoupí stejný hlídač jako dřív.

   Muzeum chce králíka koupit i s D. uvnitř. Sedmou noc proto hlídač ve
   čtyři ráno škrtne sirkou. Dům se zřítí a z ohořelého Hollow Hara
   zbydou kosti, odznak a klíč. Kroupa je pozná:

       „D. byl můj otec. Tohle ti neodpustím.“

   ~~~ HOME (listopad 2024) – tajný konec Dílu 4 ~~~

   Mezi otcovými věcmi Tomáš najde Eminu kresbu roztrženou na čtyři
   kusy. Po sedmadvaceti letech ji přinese zpátky do jejího pokoje a
   omluví se za tátu i za to, že nikdy nikomu nic neřekl.

       „Tati? Už oslava skončila?“

       „Ano, zlatíčko. Teď můžeme jít domů.“

   Přestane pršet. Ema, pan Vojtěch i Tomáš konečně najdou klid.


==========================================================================
  [7]  ČASOVÁ OSA
==========================================================================

   1979 ................. VoxieWorks postaví springlock Voxieho
   1980 ................. Přibude Hollow Bunny; oba obleky odstaveny, D.
                          si nechá klíč  [DÍL 4 (minihra)]
   1993 ................. Pan Vojtěch otevře Voxie's Fun Factory
   začátek 1997 ......... D. chce být spoluvlastníkem, dostane jen místo
                          nočního hlídače  [DÍL 4 (minihra)]
   březen–duben 1997 .... D. v Hollow Bunnym si hraje s Emou na
                          schovávanou  [DÍL 4]
   duben–květen 1997 .... Eminy noční můry  [DÍL 4]
   začátek května 1997 .. Ema zemře v míčkovém bazénku  [DÍL 1, 4]
   květen 1997 .......... D. sestaví Cocou, Ema se v ní probudí  [DÍL 4]
   14. 6. 1997 .......... Oslava; pan Vojtěch zemře ve Voxiem  [DÍL 1]
   noc po oslavě ........ Malý Tomáš se ptá táty, co se stalo  [DÍL 3]
   30. 6. 1997 .......... Policie ukončí pátrání, herna se zavře  [DÍL 2]
   červenec 2023 ........ Nový hlídač, 7 nocí  [DÍL 1]
   15. 7. 2023 .......... D. zapálí hernu  [DÍL 1, 2, 3]
   konec července 2023 .. Trosky; hlídač zatčen a očištěn  [DÍL 2]
   srpen 2024 ........... D. uteče a zemře v obleku: Hollow Hare  [DÍL 2,
                          3]
   říjen 2024 ........... Frights & Hides, požár, Kroupa pozná otce  [DÍL
                          3]
   listopad 2024 ........ HOME, tajný konec  [DÍL 4]

   Podrobný kánon: LORE.md


==========================================================================
  [8]  OBSAH REPOZITÁŘE
==========================================================================

   7-nights-at-Voxie-s/
   │
   ├── APKs/                  hotové hry k instalaci (Android)
   │   ├── SevenNightsAtVoxies1.apk
   │   ├── SevenNightsAtVoxies2.apk
   │   ├── SevenNightsAtVoxies3.apk
   │   ├── SevenNightsAtVoxies4.apk
   │   └── SevenNightsAtVoxies1 až 4_OriginalStory.apk
   │
   ├── NaV0_Original_HTML/    úplně první HTML verze hry
   ├── NaV1/                  zdrojový projekt dílu 1 (Godot 4.3)
   ├── NaV2/                  zdrojový projekt dílu 2
   ├── NaV3/                  zdrojový projekt dílu 3
   ├── NaV1_OriginalStory/ až NaV4_OriginalStory/   nový příběh
   ├── NaV4/                  zdrojový projekt dílu 4
   │     ├── scripts/         herní kód (GDScript)
   │     ├── models/          3D modely a textury
   │     ├── audio/           hudba a zvuky (menu.mp3 = 8-bit téma)
   │     ├── loading/         snímky loading obrazovky
   │     └── tools/           nástroje na generování modelů
   │
   ├── postavy/               3D modely všech postav (.glb) + textury
   ├── archived/              staré verze hudby z menu a zrušený 5. díl
   ├── LORE.md                kánon příběhu
   ├── README.md              přehled pro GitHub
   └── Readme.txt             tento soubor


==========================================================================
  [9]  PRO VÝVOJÁŘE - ÚPRAVA A SESTAVENÍ
==========================================================================

   Potřebuješ:  Godot Engine 4.3  +  Android export templates
                + Android SDK (build-tools 34) + keystore

   Otevření projektu:
     Godot -> Import -> vyber NaV1/project.godot (nebo NaV2..NaV4)

   Sestavení APK z příkazové řádky:
     godot --headless --path NaV1 --import
     godot --headless --path NaV1 --export-debug "Android" \
           export/SevenNightsAtVoxies1.apk

   Modely postav znovu vyexportuješ nástrojem:
     godot --path NaV3 -s tools/export_postavy.gd

   Textury Cocoy (NaV1): models/cocoa_open.png, cocoa_blink.png,
   cocoa_hurt.png (1024x1024). Oči svítí podle masky cocoa_open_glow.png.


==========================================================================
  [10] TÝM A PODĚKOVÁNÍ
==========================================================================

   ★  FUN FACTORY INTERACTIVE  ★

   Nápad, příběh, postavy, textury, hudba a loading screeny:
       Fun Factory Interactive
   Programování a 3D: s pomocí Claude Code

   Inspirace: Five Nights at Freddy's (Scott Cawthon)
   Model Cocoy vychází z Dandy's World.

   Díky, že hraješ. A nezapomeň...

        ...Voxie tě vidí.   ʕ•ᴥ•ʔ


==========================================================================
  © Fun Factory Interactive · 7 Night's at Voxie's
==========================================================================
