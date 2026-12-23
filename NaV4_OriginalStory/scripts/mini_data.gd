extends RefCounted
## Scénáře miniher. Krok = [druh, parametry…]; vysvětlivky v mini.gd (_begin/_run).
## Kdo mluví: E Ema, F táta, B Hollow Bunny, V Voxie, G D., A Anicka, C Cocoa, K děti, N nikdo (vypravěč)
const TITLE := {"show": "1997 · THE SHOW", "hide": "1997 · HIDE AND SEEK", "tubes": "1997 · THE PIPES", "rewind": "1997 · DRAWING", "shutdown": "1980 · OUT OF ORDER", "car": "1997 · THE CAR", "pit": "MAY 1997 · THE BALL PIT", "tenth": "JUNE 14, 1997 · TEN CANDLES", "birthday": "1996 · NINE CANDLES", "dollhouse": "??? · THE DOLLHOUSE", "plush": "1996 · PLUSH COCOA", "partner": "1997 · THE PARTNER", "key": "1997 · THE KEY", "tape": "??? · SIDE B", "goodnight": "GOOD NIGHT, EMA"}

static func get_script_for(k: String) -> Array:
	match k:
		"show": return [
			["bg", "party"], ["me", "ema", 40], ["npc", "father", "father", 18], ["npc", "voxie", "voxie", 536, 118], ["npc", "hollow", "hollow", 592, 118], ["item", "sign", "i_sign", 592, 140],
			["say", "F", "Come on, Ema, the show is starting!", "Emo, pojď, představení začíná!"],
			["goal", "Collect the balloons"], ["take", "i_balloon", [118, 226, 392], 96],
			["goal", "Go to the stage"], ["go", 452], ["set", "voxie", "dance", true],
			["say", "V", "Welcome to Voxie's!", "Vítejte v herně u Voxieho!"], ["wait", 1.4],
			["say", "B", "Hi, kids! I'm Hollow Bunny!", "Ahoj, děti! Já jsem Hollow Bunny!"],
			["say", "E", "Dad? The sign says he is out of order."], ["say", "F", "He is, sweetheart. Since 1980. Nobody can wear him."],
			["say", "E", "Then who is singing?"], ["sfx", "powerdown", 0.6], ["set", "voxie", "dance", false], ["music", false], ["say", "N", "The music stops. Voxie stops."],
			["set", "hollow", "dance", true], ["set", "hollow", "face", -1], ["wait", 1.6], ["say", "N", "Hollow Bunny does not."],
			["say", "F", "Ema, we're going home.", "Emo, jdeme domů."], ["set", "hollow", "dance", false],
			["goal", "Go back to Dad"], ["stalk", "hollow", 118], ["go", 42], ["set", "hollow", "stalk", 0], ["set", "hollow", "spr", "hollowe"], ["sfx", "servo", 0.7], ["wait", 1.2],
			["end", "HE NEVER TOOK HIS EYES OFF HER"]]
		"hide": return [
			["bg", "arcade"], ["me", "ema", 300], ["npc", "hollow", "hollow", 596], ["set", "hollow", "face", -1],
			["say", "E", "Let's play hide and seek!"], ["say", "B", "I'll count. You hide. Don't move, don't make a sound."],
			["hide", 160, "Hide behind the arcade", 1], ["say", "E", "Hee hee. He walked right past me!"],
			["hide", 476, "Hide in the ball pit", 2], ["say", "B", "Very good, Ema. One more round."],
			["hide", 276, "Hide between the machines", 3],
			["say", "B", "So, how was the game?", "Tak jaká byla hra?"], ["say", "E", "You cheated. You never counted to three."],
			["end", "HE ALWAYS KNEW WHERE SHE WAS"]]
		"tubes": return [
			["bg", "tubes"], ["me", "ema", 30], ["npc", "anicka", "anicka", 66], ["item", "glove", "i_glove", 578, 142],
			["say", "A", "Come on, Ema! The pipes are right above the ball pit!"], ["set", "anicka", "follow", 26],
			["goal", "Find the lost balls"], ["take", "i_ball", [118, 214, 306], 143],
			["say", "A", "This is the best hiding place. Nobody is as small as we are."], ["take", "i_ball", [372, 500], 143],
			["go", 566], ["say", "E", "Anicka? There is a yellow glove here."], ["say", "A", "That one is too big for a kid."],
			["goal", "Go back"], ["go", 410], ["set", "anicka", "follow", 0], ["say", "E", "Did you write this? EMA. And lines. Somebody was counting."], ["say", "A", "I can't even reach that high."],
			["del", "glove"], ["set", "anicka", "follow", 26], ["go", 250], ["dark", 0.5, 0.8],
			["knock", 3], ["press", 250, "Knock back"], ["knock", 3], ["wait", 0.5], ["knock", 4], ["say", "A", "Ema... I didn't knock."],
			["npc", "eyes", "eyes", 330], ["set", "eyes", "face", -1], ["sfx", "servo", 0.8], ["wait", 1.0], ["stalk", "eyes", 40], ["goal", "GET OUT"], ["go", 30],
			["end", "THE GLOVE WAS GONE"]]
		"rewind": return [
			["bg", "bed", 320], ["me", "ema", 206], ["item", "draw", "paper_big", 86, 84], ["say", "E", "He needs colours. He can't dance without colours."],
			["goal", "Find the crayons"], ["take", "i_pen", [288, 30, 150, 220], 146],
			["goal", "Finish the drawing"], ["press", 86, "Draw"], ["var", "colour", 1.0], ["sfx", "draw", 0.6], ["wait", 0.7], ["say", "E", "There. Hello, DJ Rewind!"], ["music", true],
			["wait", 1.6], ["say", "E", "Why is the music so slow?"], ["slow"], ["dark", 0.45, 2.0], ["wait", 2.4], ["var", "blink", 1.0], ["sfx", "scratch", 0.7], ["wait", 1.0],
			["say", "E", "I didn't draw him that many teeth."], ["music", false], ["hands"], ["sfx", "dn_reverse", 0.8], ["wait", 1.6], ["dark", 1.0, 0.1], ["wait", 1.0],
			["end", "HE COMES WHEN IT STOPS"]]
		"shutdown": return [
			["bg", "work", 320], ["me", "father", 30], ["npc", "d", "d", 112], ["npc", "hollow", "hollow", 199, 144],
			["say", "F", "I've made up my mind. Hollow Bunny will be shut down.", "Rozhodl jsem se. Hollow Bunny bude odstaven."], ["goal", "Go to Hollow Bunny"], ["go", 172],
			["say", "G", "Mr. Vojtech, you can't do that!", "Pane Vojtěchu, to nemůžete!"],
			["goal", "Check the springlocks"], ["press", 190, "Lock 1 / 3"], ["sfx", "clunk", 0.6], ["press", 190, "Lock 2 / 3"], ["sfx", "clunk", 0.7], ["press", 190, "Lock 3 / 3"], ["sfx", "spark", 0.8], ["shake", 0.4],
			["say", "F", "The locks are giving way. Nobody will ever wear him again.", "Zámky povolují. Nikdo už si ho neoblékne."],
			["press", 199, "Hang the sign"], ["item", "sign", "i_sign", 199, 104], ["sfx", "clunk", 0.5],
			["goal", "Turn off the power"], ["press", 286, "Power OFF"], ["sfx", "powerdown", 0.9], ["set", "hollow", "spr", "hollows"], ["dark", 0.5, 0.3],
			["say", "F", "Lock the wardrobe and go home, D."], ["goal", "Go home"], ["go", 12], ["hideme"], ["sfx", "doorcreak", 0.5], ["wait", 0.8],
			["move", "d", 131, 26], ["sfx", "pick", 0.6], ["item", "key", "i_key", 131, 98], ["say", "G", "Of course, sir. I'll take care of him."],
			["set", "key", "follow", "d"], ["move", "d", 30, 26], ["del", "key"], ["del", "d"], ["wait", 1.2],
			["set", "hollow", "face", -1], ["set", "hollow", "spr", "hollowe"], ["sfx", "servo", 0.9], ["wait", 1.8],
			["end", "THE POWER WAS OFF"]]
		"car": return [
			["bg", "park"], ["fx", "windows"], ["fx", "rain"], ["me", "ema", 24], ["npc", "father", "father", 10], ["set", "father", "follow", 24],
			["say", "E", "Dad? Let's go to the car. Now."], ["say", "F", "Slow down, Ema. It's just rain."], ["goal", "Go to the car"], ["go", 190], ["say", "E", "He is in the window."],
			["go", 330], ["say", "F", "Who, sweetheart? Everybody went home."], ["go", 450], ["say", "E", "He is not in the window anymore."],
			["go", 548], ["hideme"], ["del", "father"], ["sfx", "clunk", 0.7], ["wait", 1.0], ["npc", "hollow", "hollow", 492], ["set", "hollow", "arm", true], ["sfx", "servo", 0.6], ["wait", 1.8],
			["end", "SHE SAW HIM WATCHING. NOBODY ASKED."]]
		"pit": return [
			["bg", "arcade"], ["dark", 0.35, 0.0], ["me", "ema", 200], ["npc", "hollow", "hollow", 300], ["set", "hollow", "lead", 62], ["oneway", true],
			["say", "B", "Come, Ema. I'll show you something in the ball pit.", "Pojď, Emo. Ukážu ti něco v míčkovém bazénku."], ["goal", "Follow Hollow Bunny"], ["dimwalk", 200, 420], ["go", 420], ["oneway", false],
			["stay"], ["set", "hollow", "lead", 0], ["move", "hollow", 536, 30], ["say", "E", "Dad said I should wait for him."], ["say", "B", "He knows. He said it's all right."],
			["moveme", 472, 16], ["behind"], ["sfx", "whoosh", 0.3], ["wait", 1.0], ["sink"], ["del", "hollow"], ["dark", 1.0, 3.0], ["heart", 5], ["wait", 1.8],
			["whisper", "Ema?", 34], ["wait", 1.0], ["whisper", "Ema?", 24], ["wait", 1.2], ["whisper", "Ema?", 15], ["wait", 1.4],
			["me", "father", 616], ["item", "bow", "i_bow", 474, 118], ["dark", 0.5, 1.5], ["wait", 1.0], ["goal", "Find Ema"], ["go", 60], ["say", "F", "Ema? This isn't funny anymore."], ["go", 600], ["roll"], ["wait", 1.4],
			["end", "HE WALKED RIGHT PAST HER"]]
		"tenth": return [
			["bg", "party"], ["me", "father", 30], ["npc", "kida", "kida", 128], ["npc", "kidb", "kidb", 330], ["npc", "anicka", "anicka", 300], ["npc", "cocoa", "cocoa", 446], ["npc", "suit", "voxie", 500], ["set", "suit", "ghost", 0.75],
			["say", "F", "Ten candles. She would be ten today."], ["goal", "Light the candles"], ["press", 92, "Light"], ["var", "candles", 10], ["sfx", "chime", 0.4],
			["goal", "Put a plate on the empty chair"], ["press", 196, "Plate"], ["item", "slice", "i_slice", 182, 121], ["npc", "ghost", "ema", 214], ["set", "ghost", "ghost", 0.6], ["set", "ghost", "face", -1], ["sfx", "whisper", 0.5],
			["say", "E", "You remembered, Dad."], ["say", "K", "Who is he talking to?"], ["goal", "Follow Ema"], ["tp", "ghost", 350], ["go", 270], ["say", "E", "Over here."],
			["tp", "ghost", 420], ["set", "cocoa", "shake", true], ["go", 380], ["say", "E", "Sing for me. Like Voxie. Please."], ["say", "C", "No. No. No."], ["say", "F", "Look, Ema. Even Cocoa is dancing."],
			["tp", "ghost", 540], ["goal", "Put on the suit"], ["press", 494, "Put on the suit"], ["del", "suit"], ["skin", "voxie"], ["sfx", "clunk", 0.7], ["wait", 0.6], ["goal", "Go on stage"], ["go", 566], ["stagey"],
			["say", "V", "Welcome to Voxie's!", "Vítejte v herně u Voxieho!"], ["dark", 1.0, 0.1], ["sfx", "powerdown", 1.0], ["wait", 1.4], ["sfx", "clunk", 0.9], ["wait", 0.8], ["sfx", "clunk", 1.0], ["wait", 0.5], ["sfx", "clunk", 1.1], ["wait", 2.0],
			["clear"], ["bg", "alley", 320], ["me", "d", 60], ["item", "lid", "i_lid", 176, 78], ["dark", 0.25, 1.5], ["goal", "Close the lid"], ["press", 176, "Close"], ["var", "lid", 1.0], ["sfx", "clunk", 1.2], ["wait", 1.4],
			["end", "SHE WAS IN THE ROOM. JUST NOT WHERE HE WAS LOOKING."]]
		"birthday": return [
			["bg", "party"], ["me", "ema", 40], ["npc", "kida", "kida", 128], ["npc", "anicka", "anicka", 206], ["npc", "kidb", "kidb", 316], ["npc", "father", "father", 452],
			["say", "E", "I'm nine! Everybody gets cake!"], ["goal", "Give out the cake"], ["press", 128, "Cake"], ["say", "K", "Thank you, Ema!"], ["press", 206, "Cake"], ["say", "A", "Pink! My favourite."], ["press", 316, "Cake"], ["press", 452, "Cake"], ["say", "F", "Happy birthday, sweetheart. Now, a photo!"],
			["goal", "Smile"], ["flash"], ["photo", ["kida", "anicka", "ema", "kidb", "father"], true], ["wait", 2.0], ["say", "N", "Five people stood in front of the camera."], ["say", "N", "Count them again."], ["wait", 1.0], ["piece", 0], ["end", "HE CAME TO EVERY PARTY"]]
		"dollhouse": return [
			["bg", "doll", 320], ["fx", "doll"], ["me", "ema", 160], ["say", "E", "Bedtime, little house. Lights out."], ["goal", "Turn off the lamps"],
			["press", 60, "Light"], ["var", "room0", 1.0], ["sfx", "click", 0.7], ["wait", 0.6], ["item", "a", "i_plush", 222, 139], ["sfx", "scratch", 0.3], ["say", "E", "Cocoa wasn't sitting there before."],
			["press", 258, "Light"], ["var", "room2", 1.0], ["sfx", "click", 0.7], ["wait", 0.6], ["tp", "a", 130], ["sfx", "scratch", 0.4], ["say", "E", "Cocoa? Who are you hiding from?"],
			["press", 160, "Light"], ["var", "room1", 1.0], ["sfx", "click", 0.7], ["wait", 1.4], ["sfx", "servo", 0.9], ["var", "eye", 1.0], ["shake", 0.6], ["wait", 2.2], ["piece", 1], ["end", "SOMEBODY ELSE WAS PLAYING"]]
		"plush": return [
			["bg", "morning", 320], ["me", "ema", 160], ["npc", "father", "father", 88], ["fx", "sew"], ["say", "F", "Bring me the cloth, the thread and two buttons."],
			["goal", "Bring the cloth"], ["take", "i_cloth", [288], 144], ["go", 104], ["var", "sew", 1.0], ["sfx", "pick", 0.5],
			["goal", "Bring the thread"], ["take", "i_thread", [30], 143], ["go", 104], ["var", "sew", 2.0], ["sfx", "pick", 0.5],
			["goal", "Bring the buttons"], ["take", "i_button", [196, 252], 145], ["go", 104], ["var", "sew", 3.0], ["sfx", "fixed", 0.5],
			["say", "F", "There. What will you call her?"], ["say", "E", "Cocoa. She will sleep next to me."], ["npc", "d", "d", 306], ["set", "d", "face", -1], ["item", "note", "i_paper", 294, 116], ["sfx", "doorcreak", 0.5],
			["say", "G", "What a lovely rabbit, Mr. Vojtech. May I draw her?"], ["sfx", "draw", 0.8], ["wait", 1.6], ["piece", 2], ["end", "HE COPIED EVERYTHING. EVEN THE STITCHES."]]
		"partner": return [
			["bg", "office", 320], ["me", "d", 50], ["npc", "father", "father", 252], ["set", "father", "face", -1], ["item", "paper", "i_paper", 60, 116], ["set", "paper", "follow", "me"], ["goal", "Take the contract to Mr. Vojtech"], ["go", 200],
			["say", "G", "I built half of this place. Make me your partner."], ["say", "F", "No. I can give you a job as a night guard."], ["say", "F", "And the key from 1980. Do you still have it?"], ["say", "G", "What key?"],
			["goal", "Leave"], ["go", 92], ["press", 92, "Tear it up"], ["del", "paper"], ["sfx", "scratch", 0.9], ["dark", 0.55, 0.8], ["npc", "suit", "hollows", 48, 148], ["wait", 1.4], ["say", "G", "Fine. Then I'll take what I can wear."],
			["set", "suit", "spr", "hollowe"], ["sfx", "servo", 0.8], ["wait", 1.4], ["piece", 3], ["end", "HE STILL HAD THE KEY"]]
		"key": return [
			["bg", "work", 320], ["dark", 0.45, 0.0], ["me", "d", 14], ["npc", "father", "father", 250], ["set", "father", "face", -1], ["fx", "torch"], ["say", "N", "1997. The old workshop. Mr. Vojtech is still here."],
			["sneak", 110, "Stop when the light is on you"], ["del", "father"], ["fx", "torch_off"], ["sfx", "doorcreak", 0.4], ["press", 131, "Use the key"], ["sfx", "pick", 0.7], ["npc", "suit", "hollows", 160], ["say", "G", "Seventeen years. You still fit."],
			["locks", 5], ["del", "suit"], ["skin", "hollow"], ["sfx", "servo", 0.8], ["var", "invert", 1.0], ["goal", "Go to the show"], ["go", 306], ["skin", "hollowe"], ["wait", 1.0], ["piece", 4], ["end", "HE NEVER TURNED ON BY HIMSELF"]]
		"tape": return [
			["bg", "bed", 320], ["dark", 0.3, 0.0], ["me", "ema", 200], ["goal", "Listen to side B"], ["press", 88, "Rewind"], ["sfx", "dn_reverse", 0.6], ["wait", 1.4], ["say", "N", "...eerht"], ["press", 88, "Rewind"], ["sfx", "dn_reverse", 0.7], ["wait", 1.4], ["say", "N", "...owt"],
			["press", 88, "Rewind"], ["sfx", "dn_reverse", 0.8], ["wait", 1.4], ["say", "N", "...eno"], ["say", "E", "Somebody is counting. Backwards."], ["dark", 0.7, 0.6], ["press", 88, "Stop"], ["sfx", "click", 0.8], ["wait", 1.2], ["sfx", "clunk", 0.8], ["say", "N", "The recorder presses PLAY by itself."], ["whisper", "Found you.", 40], ["sfx", "whisper", 1.0], ["wait", 1.0], ["tapeprize"], ["end", "YOU FOUND THE STICKY TAPE"]]
		"goodnight": return [
			["bg", "bed", 320], ["me", "ema", 206], ["music", true], ["goal", "Tape the photo together"], ["press", 88, "Tape"], ["sfx", "fixed", 0.6], ["photo", ["ema", "father", "hollow", "d"], false], ["wait", 2.2], ["say", "E", "It was never a robot. It was always him."], ["photo_off"],
			["item", "draw", "i_dj", 206, 88], ["goal", "Take down the drawing"], ["press", 206, "Take down"], ["del", "draw"], ["sfx", "draw", 0.6], ["say", "E", "Good night, DJ Rewind."], ["goal", "Turn off the lullaby"], ["press", 88, "Stop"], ["music", false], ["sfx", "click", 0.7],
			["wait", 2.6], ["say", "E", "Nobody came."], ["goal", "Go to bed"], ["go", 262], ["hideme"], ["dark", 1.0, 2.5], ["wait", 2.8], ["goodend"], ["end", "SHE KNEW. NOBODY ASKED HER."]]
	return [["end", ""]]
