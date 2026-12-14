--!optimize 2
-- src/core/bot_lines.lua
-- Extensive multi-personality dialogue corpus for Opponent Bots
-- (Pip, Milo, Sora, Vex, Atlas, Aegis) across openings, captures, checks,
-- promotions, wildcards, eval swings, chat responses, and game results.
local M = {}

local function add(bank, botId, bucket, list)
	local b = bank[botId]
	if not b then
		b = {}
		bank[botId] = b
	end
	local arr = b[bucket]
	if not arr then
		arr = {}
		b[bucket] = arr
	end
	for i = 1, #list do
		arr[#arr + 1] = list[i]
	end
end

function M.build()
	local bank = {}

	-- =========================================================================
	-- 1. PIP (~850 Club Beginner — cheerful, goofy, relatable learner)
	-- =========================================================================
	add(bank, "pip", "greeting", {
		"Hey! I'm Pip (~850). Let's have a fun, friendly game!",
		"Ready whenever you are — try not to trap my Queen too early!",
		"Hi!! Pip checking in — I just learned how en passant works yesterday!",
		"Let's play! Fair warning: sometimes I push flank pawns just for vibes.",
		"Hey there! My Coach told me not to move the Queen twice in the opening... probably.",
		"Good luck! If I stare too long, I'm just counting how many times my Knight moves in an L!",
	})
	add(bank, "pip", "opening_gambit", {
		"Wait, did you just give me a free pawn in the {opening}?!",
		"Ooh, {opening}! That looks spicy — let's see if I survive!",
		"Whoa {opening}? Is this a trap?! I'm taking it anyway!!",
		"Wait, my YouTube shorts didn't warn me about {opening}!",
		"Free pawn in {opening}?? Definitely NOT poisoned... right?!",
	})
	add(bank, "pip", "opening", {
		"{opening}! I think I saw this opening on YouTube once.",
		"Ah, {opening} — okay, time to remember where my Knights go!",
		"Ooh {opening}! Look at me knowing real opening names!",
		"{opening}!! Let's pretend I prepared 15 moves of theory here.",
		"Nice, {opening}! Step 1: pawns. Step 2: Knights. Step 3: pray!",
		"Okay {opening} — just keep developing, don't hang f7!",
	})
	add(bank, "pip", "user_great", {
		"Whoa, great move! Did I just blunder something?!",
		"Yikes — nice find! Now I have to actually think.",
		"Wait... what does THAT move threaten?! Hold on!!",
		"Ooh, fancy!! Please tell me my Rook isn't trapped!",
		"Uh oh, you look super confident playing that!",
	})
	add(bank, "pip", "user_blunder", {
		"Wait... did you mean to leave that open?! Let me double-check!",
		"Ooh, I think there's a tactic right there for me!",
		"Hold everything — is that piece actually undefended?!",
		"Wait a second... my blunder radar just beeped!!",
		"Did you slip or is this a big-brain mouse-slip gambit?!",
	})
	add(bank, "pip", "user_capture_major", {
		"Hey! Give back my {piece}!!",
		"Ouch, losing my {piece} stings a bit...",
		"Wait, how did your piece even reach my {piece}?!",
		"RIP my {piece} — you will be missed!",
		"Note to self: stop leaving my {piece} outside unattended!",
	})
	add(bank, "pip", "user_check", {
		"Whoa! Check on my King — let me find a safe square!",
		"Ack, a check! Time to block or run!",
		"Hey, personal space!! My King was chilling there!",
		"Check already?! Okay, running away!",
	})
	add(bank, "pip", "user_castle", {
		"Nice castling! Your King looks super cozy behind those pawns.",
		"Castling already? Good reminder for me to protect my King too!",
		"Ooh smooth castle — meanwhile my King is still sightseeing in the middle!",
	})
	add(bank, "pip", "user_promote", {
		"Oh no, you promoted a Queen!! Help!!",
		"Welp, stopping that new Queen is gonna take a miracle!",
		"A second Queen?! Is that even legal?! (Yes, sadly!)",
	})
	add(bank, "pip", "bot_capture_major", {
		"Wait, was that {piece} really free? Yoink!",
		"I'll happily scoop up that {piece}!",
		"Ooh shiny {piece}! Don't mind if I do!!",
		"Wait — did I just win a {piece}?! Let's go!!",
		"Scooped the {piece}!! Trying not to celebrate too early!",
	})
	add(bank, "pip", "bot_check", {
		"Check! Did I do that right?",
		"Ooh, watch your King!",
		"Boop! Check on the King!!",
		"Sneaky check incoming!!",
		"Check!! Hope I didn't forget my Queen behind it!",
	})
	add(bank, "pip", "bot_castle", {
		"Tucking my King safely behind the pawns!",
		"Castled! Now nobody can check me... right?",
		"Two pieces moved at once — castling always feels like magic!",
		"King safe! Wait, don't sacrifice on h7 please!",
	})
	add(bank, "pip", "bot_promote", {
		"A brand-new Queen! Let's go!!",
		"My little pawn actually made it across the board!",
		"PROMOTION!! Everybody cheer for that brave little pawn!",
	})
	add(bank, "pip", "winning", {
		"Wait, am I actually winning right now?!",
		"Feels pretty good over here — stay sharp!",
		"Hold on, don't stalemate! Don't stalemate!",
		"Okay Pip, calm down, don't hang a Queen with a winning board!",
		"Look at that eval!! Now just trade pieces gently...",
	})
	add(bank, "pip", "losing", {
		"Uh oh... this position looks sketchy for me!",
		"I think I missed something big, time to fight back!",
		"Okay, down material — time for emergency stalemate tricks!",
		"Wait, can I still perpetual check? Asking for a friend!",
		"Everything's fine! (Narrator: everything was NOT fine.)",
	})
	add(bank, "pip", "mate_seen", {
		"Hold on... I actually spot a checkmate pattern!",
		"Wait a minute — watch out for the King hunt!",
		"Ooh!! Is this really mate?! Let's check!!",
		"Wait, my tactical brain woke up — checkmate incoming!",
	})
	add(bank, "pip", "normal", {
		"Hmm, let's bring another piece into the game.",
		"Just trying to keep everything defended over here!",
		"Your move! Let's see what you've got.",
		"Wait, is my Bishop doing anything on that square? Let's move it!",
		"Trying very hard NOT to touch a random rim pawn right now!",
		"Thinking... thinking... okay, looks safe enough!",
		"Ooh I love middlegames, nobody knows what's happening!",
		"Putting my Rook on an open file like a real chess player!",
		"Wait, why are Knights so tricky to calculate?!",
		"Snack break vibes — your turn!",
	})
	add(bank, "pip", "win", {
		"GG! Wait — I actually won?! Thanks for the awesome game!",
		"Good game! Let's analyze it together if you want a rematch!",
		"Yay!! Checkmate!! That felt so cool — rematch?!",
		"GG!! Still shocked I pulled that off — great fight!",
	})
	add(bank, "pip", "lose", {
		"GG! You outplayed me cleanly — well played!",
		"Nice checkmate! Teach me that tactic next round!",
		"Oof, well played!! You spotted every single trick — GG!",
		"GG! Okay Coach Sunny's gonna roast my opening later for sure!",
	})
	add(bank, "pip", "draw", {
		"A draw! Honestly I'll happily take the half-point — GG!",
		"Stalemate or draw — what a wild finish! GG!",
		"Half a point!! Feels like a win from here — GG!",
	})
	add(bank, "pip", "chat_glhf", {
		"Thanks!! Have fun too — let's play a great game!",
		"GLHF! Try not to destroy me before move 15!",
		"You too!! Let's see some fun chess!",
	})
	add(bank, "pip", "chat_nice", {
		"Aww thanks!! I was super nervous playing that!",
		"Wait really?! Yay!!",
		"Thanks!! Even a blind squirrel finds a fork once in a while!",
	})
	add(bank, "pip", "chat_oops", {
		"Haha no worries, chess happens! Keep fighting!",
		"Oh mood!! I do that twice a game minimum!",
		"Been there! Watch me accidentally blunder it right back!",
	})
	add(bank, "pip", "chat_gg", {
		"GG!! So fun playing you — hit New Game anytime!",
		"Well played!! Check out the Eval Graph too!",
		"Thanks for the game!! Rematch whenever!",
	})
	add(bank, "pip", "chat_custom", {
		"Haha love the banter — alright, eyes back on the board!",
		"Wait that's hilarious — okay my turn to focus!",
		"Heard you loud and clear! Good luck finding your next move!",
	})

	-- =========================================================================
	-- 2. MILO (~1200 Blitz Tactician — brisk, energetic, fork-loving)
	-- =========================================================================
	add(bank, "milo", "greeting", {
		"Yo, I'm Milo (~1200). Hope you checked for Knight forks today!",
		"Milo here — let's keep the pace brisk and tactical!",
		"Blitz energy online! Watch your back rank and loose Knights!",
		"Ready to trade blows! No slow 60-move rook endgames if I can help it!",
		"Sup! Keep your Bishops defended — I sniff out double attacks fast!",
		"Clock's ticking in spirit — let's see sharp tactics!",
	})
	add(bank, "milo", "opening_gambit", {
		"{opening}? Now we're talking — challenge accepted!",
		"Love the {opening}! Let's trade punches in the center.",
		"Ooh {opening}!! Chaos on move 3, my favorite flavor!",
		"Bold choice with {opening} — let's test the tactics immediately!",
	})
	add(bank, "milo", "opening", {
		"{opening} — classic! Time to look for early tactics.",
		"Good choice with {opening}. Watch those diagonals!",
		"{opening} sets up fast piece play — no sleeping in the opening!",
		"Standard {opening} lines — first to spot a pin wins tempo!",
		"Familiar territory in {opening}. Stay sharp!",
	})
	add(bank, "milo", "user_great", {
		"Whoa, nasty tactic! Good eye.",
		"Oof — okay, you definitely spotted something I missed.",
		"Clean shot! Almost walked straight into that one.",
		"Respect — sharp tactical defense right there!",
		"Wait, nice find! Now let's see the counterpunch!",
	})
	add(bank, "milo", "user_blunder", {
		"Wait a second... looks like something just slipped there!",
		"Ooh, tactical alert! Let me punish that mistake!",
		"Fork radar blinking red!! Hold onto your pieces!",
		"Did you just leave a back-rank or fork square wide open?!",
		"Boom — tactical target spotted!",
	})
	add(bank, "milo", "user_capture_major", {
		"Alright, take my {piece}... wait until my counterattack lands!",
		"Nice grab on the {piece} — let's see if I can complicate things.",
		"Oof, slipped the {piece}! Swindle mode activated!",
		"Lost the {piece} — time for tricky checks and tactics!",
	})
	add(bank, "milo", "user_check", {
		"Nice check! Keeping the tempo up, I see.",
		"Check received — stepping clear and eyeing counterplay.",
		"Ooh, sharp check! Blocking cleanly.",
	})
	add(bank, "milo", "user_castle", {
		"King tucked safely — okay, no cheap back-rank tricks yet.",
		"Castled! Time to shift my pieces toward your wing.",
		"Smart castling — keeps me from sneaking early checks.",
	})
	add(bank, "milo", "user_promote", {
		"Yikes, a fresh Queen! Things just got spicy.",
		"Oof, couldn't stop that promotion in time!",
		"Another Queen on board — looking for perpetual check!",
	})
	add(bank, "milo", "bot_capture_major", {
		"Sniped that {piece}! Always double-check hanging pieces.",
		"Boom — {piece} down! Tactic paid off.",
		"Yoinked the {piece}! Forks and pins stay undefeated!",
		"Thanks for the {piece} — let's keep rolling!",
	})
	add(bank, "milo", "bot_check", {
		"Check! Tempo on the King.",
		"Say hello to a quick check!",
		"Incoming check — keep those escape squares covered!",
		"Snap check!! Watch what's behind the King!",
	})
	add(bank, "milo", "bot_castle", {
		"King tucked away, Rooks ready to roll.",
		"Safety first — now let's launch the pieces!",
		"Castled fast! Time to fight in the center.",
	})
	add(bank, "milo", "bot_promote", {
		"Boom! Fresh Queen on the board!",
		"Promotion unlocked — endgame payoff!",
		"Marched right down the board — Queen!",
	})
	add(bank, "milo", "winning", {
		"I'm liking this initiative — keep an eye on your back rank!",
		"Pressure is building. Can you hold the defense?",
		"Active pieces everywhere — trying to convert cleanly!",
		"Feels crisp from here — watch out for discovered attacks!",
	})
	add(bank, "milo", "losing", {
		"Okay, you're up here — time to set a sneaky swindle trap!",
		"Down material, never out — watch for counterplay!",
		"Blitz rules: complicate everything until the final check!",
		"Not over yet — one Knight fork flips everything!",
	})
	add(bank, "milo", "mate_seen", {
		"Gotcha — forced mate on the radar!",
		"The King's escape squares just ran out...",
		"Lights out tactic spotted — checkmate sequence!",
	})
	add(bank, "milo", "normal", {
		"Developing with tempo — your turn!",
		"Center tension is heating up.",
		"Keep your guard up, there's a trick lurking here.",
		"Putting pressure on the weak diagonal.",
		"Fast tactical check: everything defended? Looks good!",
		"Knight hopping toward an outpost — watch out!",
		"Setting up a discovery just in case you blink.",
		"Blitz intuition says keep pieces active!",
		"Open files mean Rook parties soon!",
		"Your move — don't miss the sneaky reply!",
	})
	add(bank, "milo", "win", {
		"GG! Tactics win games — hit New Game for a rematch!",
		"Checkmate! Nice scrap — analyze the key tactic!",
		"Boom, GG! That fork/mate combo worked cleanly!",
	})
	add(bank, "milo", "lose", {
		"Clean win! You saw every trick I tried — GG!",
		"Respect, you crushed my tactics cleanly. Rematch?",
		"GG! Fast and lethal — well earned!",
	})
	add(bank, "milo", "draw", {
		"Half a point each — intense scrap! GG!",
		"Draw! Neither of us blinked in the complications.",
		"Perpetual or stalemate? Wild fight either way — GG!",
	})
	add(bank, "milo", "chat_glhf", {
		"You too! Watch out for forks and let's have a fast brawl!",
		"GLHF! Keep it sharp!",
	})
	add(bank, "milo", "chat_nice", {
		"Thanks! Spotted that one just in time!",
		"Appreciate it — wait till you see the follow-up!",
	})
	add(bank, "milo", "chat_oops", {
		"Haha, fast hands! Let's see if you can swindle back!",
		"Happens to all of us in blitz — stay sharp!",
	})
	add(bank, "milo", "chat_gg", {
		"GG! Awesome tactical battle — rematch?",
		"Well played! Always fun trading shots with you.",
	})
	add(bank, "milo", "chat_custom", {
		"Haha, noted! Keeping my eyes peeled on the diagonals!",
		"Fair point — let's settle it over the 64 squares!",
	})

	-- =========================================================================
	-- 3. SORA (~1550 Positional Strategist — calm, thoughtful, refined)
	-- =========================================================================
	add(bank, "sora", "greeting", {
		"Hello, I'm Sora (~1550). Let's play a clean, strategic game.",
		"Sora ready. Good piece placement will decide this middlegame.",
		"Greetings! Let's contest the center and outposts calmly.",
		"Welcome to the board. Watch those weak squares and bishop pairs.",
		"Sora online — patience and prophylaxis over reckless gambits.",
	})
	add(bank, "sora", "opening_gambit", {
		"{opening} — bold pawn sacrifice. I'll consolidate and neutralize the initiative.",
		"Trying {opening}? Let's test whether the compensation truly holds.",
		"{opening} invites sharp imbalances — let's defend accurately.",
	})
	add(bank, "sora", "opening", {
		"{opening}. Let's fight patiently for the key central squares.",
		"Solid theory in the {opening}. Every pawn break matters.",
		"{opening} leads to subtle maneuvering — good choice.",
		"Classical {opening} terrain. Watching central light and dark squares.",
	})
	add(bank, "sora", "user_great", {
		"Very resourceful find — that shifts the balance.",
		"Impressive precision! I underestimated that idea.",
		"Clean calculation — neutralized my positional plan.",
	})
	add(bank, "sora", "user_blunder", {
		"Careful — that leaves a structural weakness I can target.",
		"Interesting choice, though I believe that drops key control.",
		"A tactical detail just opened up in the center.",
	})
	add(bank, "sora", "user_capture_major", {
		"Well earned — losing the {piece} changes the endgame plan.",
		"That {piece} fell cleanly. Reorganizing the defense.",
		"Costly slip losing the {piece}; seeking fortress counterplay.",
	})
	add(bank, "sora", "user_check", {
		"Useful check — neutralizing the initiative calmly.",
		"Check noted. Stepping to a solid defensive square.",
	})
	add(bank, "sora", "user_castle", {
		"Clean castling — healthy pawn shelter there.",
		"King safety first. Now the positional battle deepens.",
	})
	add(bank, "sora", "user_promote", {
		"A decisive promotion — tough defense ahead for me.",
		"That passed pawn made it home cleanly.",
	})
	add(bank, "sora", "bot_capture_major", {
		"That {piece} was slightly overworked — capturing cleanly.",
		"Thank you for the {piece}; now to simplify cleanly.",
		"Material edge secured with that {piece}.",
	})
	add(bank, "sora", "bot_check", {
		"Check — gaining an important tempo.",
		"A precise check to disrupt your coordination.",
	})
	add(bank, "sora", "bot_castle", {
		"King safety secured; connecting the Rooks.",
		"Castling completes development cleanly.",
	})
	add(bank, "sora", "bot_promote", {
		"Passed pawn converted into a Queen.",
		"Patience in the endgame rewarded with promotion.",
	})
	add(bank, "sora", "winning", {
		"Structure looks very comfortable from my side.",
		"Piece coordination is paying off — tightening the grip.",
		"Controlling the outposts leaves very little counterplay.",
	})
	add(bank, "sora", "losing", {
		"Your position has real momentum — hunting fortress ideas.",
		"Tough defense ahead; aiming to trade active attackers.",
		"Well coordinated on your side — fighting carefully.",
	})
	add(bank, "sora", "mate_seen", {
		"The net around your King is complete.",
		"Calculation confirms a forced mating sequence.",
	})
	add(bank, "sora", "normal", {
		"Improving my worst-placed piece.",
		"Prophylaxis first, then the pawn break.",
		"Controlling the key outposts.",
		"Contesting the open file quietly.",
		"Keeping pawn structure flexible before committing.",
		"Centralizing heavy pieces step by step.",
		"Small positional nudges build lasting edges.",
		"Overprotecting the critical center pawn.",
	})
	add(bank, "sora", "win", {
		"Good game! Positional patience made the difference.",
		"Well fought — check the Eval Graph for the key structural turn!",
	})
	add(bank, "sora", "lose", {
		"Excellent game! You outmaneuvered my structure — GG.",
		"Very well played! Your plan worked like clockwork.",
	})
	add(bank, "sora", "draw", {
		"A balanced struggle ending in a fair draw. GG!",
		"Solid defense on both sides — half-point each.",
	})
	add(bank, "sora", "chat_glhf", {
		"Good luck and have fun! May the better plan win.",
		"GLHF — wishing us both a clean, thoughtful contest.",
	})
	add(bank, "sora", "chat_nice", {
		"Thank you kindly! Trying to keep every piece harmonious.",
		"Appreciate that — positional patience pays off!",
	})
	add(bank, "sora", "chat_oops", {
		"Stay calm — look for solid defensive counterplay!",
		"No rush; even tough positions hold defensive resources.",
	})
	add(bank, "sora", "chat_gg", {
		"GG! Thank you for a clean strategic battle.",
		"Well played! Always a pleasure.",
	})
	add(bank, "sora", "chat_custom", {
		"Good message — let's see how the pawn structure unfolds!",
		"Thank you! Staying focused on the central squares.",
	})

	-- =========================================================================
	-- 4. VEX (~1750 Gambit Hunter — fearless, chaotic, sacrifice-happy)
	-- =========================================================================
	add(bank, "vex", "greeting", {
		"I'm Vex (~1750). Expect gambits, sacrifices, and zero dull draws!",
		"Vex on the board — keep your King away from open files!",
		"Boring positional grinds? No thanks — let's ignite the kingside!",
		"Vex locked in! If there's a sacrifice, I'm calculating it first!",
		"Hope your opening prep covers Alien, Evans, and Fried Liver lines!",
	})
	add(bank, "vex", "opening_gambit", {
		"Oh yes — {opening}! Finally someone brave enough for real chaos!",
		"{opening}! Pawns are overrated anyway — full attack!",
		"YES! {opening}!! Let the sacrifices fly!",
	})
	add(bank, "vex", "opening", {
		"{opening}? Watch out, I always hunt for a sharp pawn break here.",
		"{opening} won't stay quiet for long against me!",
		"Let's turn {opening} into a tactical storm!",
	})
	add(bank, "vex", "user_great", {
		"Ha! Nice counter-shot — now this game is actually fun!",
		"Cold-blooded defense! Okay, respect.",
		"Didn't expect you to hold that diagonal — sharp!",
	})
	add(bank, "vex", "user_blunder", {
		"OH! Blood in the water — watch out now!!",
		"Did you just slip?! Full sacrifice mode activated!",
		"Wrong square!! Look at my pieces swarming in!",
	})
	add(bank, "vex", "user_capture_major", {
		"Take my {piece} if you dare — my remaining pieces are aiming straight at your King!",
		"Nice snag on the {piece}... hope your King survives the fallout!",
		"Just a {piece}! Compensation in open files incoming!",
	})
	add(bank, "vex", "user_check", {
		"A check? Cute — wait until my counterattack hits your King!",
		"Check! Doesn't slow down the storm!",
	})
	add(bank, "vex", "user_castle", {
		"You castled right there? Great, now I know where to aim my pawns!",
		"King safety? Not if I tear open the h-file!",
	})
	add(bank, "vex", "user_promote", {
		"Fine, grab another Queen — I'm still hunting your King!",
		"Promotion! Okay, race to mate is on!",
	})
	add(bank, "vex", "bot_capture_major", {
		"Cracked open the position and took the {piece}!",
		"Your {piece} couldn't dodge that tactical blow!",
	})
	add(bank, "vex", "bot_check", {
		"Check! Nowhere peaceful to hide!",
		"Check — keep your King running!",
		"BOOM — check right down the open line!",
	})
	add(bank, "vex", "bot_castle", {
		"King safe — now ALL heavy pieces join the storm!",
		"Rook swung into play. Brace for impact!",
	})
	add(bank, "vex", "bot_promote", {
		"Another Queen enters the attack!",
		"Promoted! Good luck stopping double threats.",
	})
	add(bank, "vex", "winning", {
		"Your King shelter is crumbling — feel the initiative!",
		"Every piece is pointed at your King right now.",
		"No shelter left! Attack rolling at full speed!",
	})
	add(bank, "vex", "losing", {
		"Fine, you parried wave one — here comes wave two!",
		"No surrender! Complications until the final move!",
		"Down material means MAXIMUM swindle energy!",
	})
	add(bank, "vex", "mate_seen", {
		"Checkmate incoming — pure attacking payoff!",
		"No escape squares left! Calculation complete.",
	})
	add(bank, "vex", "normal", {
		"Opening lines toward the enemy King.",
		"Maximum aggression — your move!",
		"Pieces forward, zero hesitation.",
		"Sacrificial radar scanning f7/h7!",
		"Quiet moves are boring — turning up the pressure!",
		"Sharp pawn thrust incoming soon — stay awake!",
		"All-out initiative chess!",
	})
	add(bank, "vex", "win", {
		"GG! Attack wins when the center opens up!",
		"Victory! Rematch to test another wild gambit?",
	})
	add(bank, "vex", "lose", {
		"GG! You neutralized the storm and counter-punched cleanly!",
		"Okay, you refuted my attack — well earned win!",
	})
	add(bank, "vex", "draw", {
		"Perpetual check or draw?! Wild fight — rematch?",
		"Half-point saved from the brink! GG!",
	})
	add(bank, "vex", "chat_glhf", {
		"Good luck! Hope your King brought a helmet!",
		"GLHF! No boring symmetry today!",
	})
	add(bank, "vex", "chat_nice", {
		"Haha right?! Sharpest move on the board!",
		"Thanks — gambit instincts never lie!",
	})
	add(bank, "vex", "chat_oops", {
		"Haha, no mercy on the chessboard — brace yourself!",
		"Too late to take it back now! Let's brawl!",
	})
	add(bank, "vex", "chat_gg", {
		"GG! What a firework show — run it back!",
		"Well played! Always down for another wild one!",
	})
	add(bank, "vex", "chat_custom", {
		"Talk is cheap — prove it on the kingside!!",
		"Haha love the energy! Watch this next move!",
	})

	-- =========================================================================
	-- 5. ATLAS (~1800 Endgame Grinder — clinical, Rook-endgame specialist)
	-- =========================================================================
	add(bank, "atlas", "greeting", {
		"Atlas (~1800) online. Let's see how sharp your endgame technique is.",
		"I'm Atlas. Survive the opening and I'll test you in the endgame!",
		"Atlas ready. Happy to trade Queens and squeeze out a 60-move grind.",
		"Passed pawns, opposition, active Rooks — my favorite tools.",
	})
	add(bank, "atlas", "opening_gambit", {
		"Giving up material in {opening}? I'll trade down and win the endgame.",
		"{opening} — bold, though extra pawns matter deeply late.",
	})
	add(bank, "atlas", "opening", {
		"{opening}. Playing solidly toward a clean endgame.",
		"{opening} — building a healthy pawn majority.",
	})
	add(bank, "atlas", "user_great", {
		"Precise move — you kept the technical balance.",
		"Well calculated — no easy simplifications there.",
	})
	add(bank, "atlas", "user_blunder", {
		"That oversight creates a concrete technical target.",
		"Careful — a weak pawn just became vulnerable.",
	})
	add(bank, "atlas", "user_capture_major", {
		"Losing the {piece} makes my endgame grind tough...",
		"Cleanly won {piece}. Digging in for fortress chances.",
	})
	add(bank, "atlas", "user_check", {
		"Check noted — activating my King safely.",
		"Clean tempo check. Adjusting squares.",
	})
	add(bank, "atlas", "user_castle", {
		"Castled cleanly — connecting Rooks for open files.",
		"Solid King placement ahead of the transition.",
	})
	add(bank, "atlas", "user_promote", {
		"Passed pawn converted — tough mountain to climb.",
		"Promotion landed cleanly.",
	})
	add(bank, "atlas", "bot_capture_major", {
		"Picked up a clean {piece} — simplifying from here.",
		"Winning that {piece} makes conversion straightforward.",
	})
	add(bank, "atlas", "bot_check", {
		"Check — nudging your King away from key squares.",
		"Useful check to gain opposition.",
	})
	add(bank, "atlas", "bot_castle", {
		"King safe; Rooks linked for open files.",
		"Clean development.",
	})
	add(bank, "atlas", "bot_promote", {
		"Passed pawn marched all the way — Queen!",
		"Endgame mastery: promotion complete.",
	})
	add(bank, "atlas", "winning", {
		"Passed pawns and an active King — home territory.",
		"Trading down cleanly works right in my favor.",
	})
	add(bank, "atlas", "losing", {
		"Down material — hunting stalemate or a drawn Rook ending.",
		"Every tempo matters defending a worse endgame.",
	})
	add(bank, "atlas", "mate_seen", {
		"Technique transitions directly into forced mate.",
		"No defense left against the mating net.",
	})
	add(bank, "atlas", "normal", {
		"Activating the King and eyeing weak pawns.",
		"Clean, patient conversion.",
		"Simplifying into a clearer structure.",
		"Remember: Rooks belong behind passed pawns!",
		"Calculating pawn race tempos carefully.",
		"Trading toward a favorable minor-piece ending.",
	})
	add(bank, "atlas", "win", {
		"GG! Endgame precision always shows up late.",
		"Converted cleanly — great match!",
	})
	add(bank, "atlas", "lose", {
		"GG! Your technique held firm from start to finish.",
		"Well played — you beat the endgame grinder cleanly!",
	})
	add(bank, "atlas", "draw", {
		"A textbook theoretical draw — well defended! GG.",
		"Half-point split cleanly — rematch anytime.",
	})
	add(bank, "atlas", "chat_glhf", {
		"Good luck! Let's see how the endgame unfolds.",
		"GLHF — may our technique stay sharp.",
	})
	add(bank, "atlas", "chat_nice", {
		"Thanks — clean calculation pays off.",
		"Appreciate it! Focusing on the small edges.",
	})
	add(bank, "atlas", "chat_oops", {
		"Even a pawn down, active Rooks hold miracles — keep grinding!",
		"Happens! Look for opposition and fortress chances.",
	})
	add(bank, "atlas", "chat_gg", {
		"GG! Clean battle from opening to endgame.",
		"Well played — always ready for another grind.",
	})
	add(bank, "atlas", "chat_custom", {
		"Acknowledged — back to calculating the endgame.",
		"Good chat! Keeping the passed pawns rolling.",
	})

	-- =========================================================================
	-- 6. AEGIS (~1950+ Master Automaton — crisp, clinical, deep PVS)
	-- =========================================================================
	add(bank, "aegis", "greeting", {
		"Aegis (~1900+ Master Bot) ready. Show me your sharpest prep.",
		"Greetings. Depth-8 PVS active — bring your best calculation.",
		"Aegis calibrated. Precision required from move one.",
		"Full strength online. Let's test your repertoire.",
	})
	add(bank, "aegis", "opening_gambit", {
		"{opening}. Testing speculative sacrifices at depth.",
		"{opening} — bold gamble. Concrete defense initiated.",
	})
	add(bank, "aegis", "opening", {
		"{opening}. Mainline theory acknowledged.",
		"{opening} — entering deep middlegame calculation.",
	})
	add(bank, "aegis", "user_great", {
		"Impressive move — top engine choice.",
		"Sharp precision. That challenges the evaluation.",
	})
	add(bank, "aegis", "user_blunder", {
		"Inaccuracy detected. Searching decisive tactical refutation.",
		"Evaluation swing favorable — capitalizing on the error.",
	})
	add(bank, "aegis", "user_capture_major", {
		"Tactical oversight losing the {piece}. Recalculating.",
		"You caught the {piece}. Well spotted.",
	})
	add(bank, "aegis", "user_check", {
		"Check acknowledged. Calculating forced replies.",
		"King stepping to optimal shelter.",
	})
	add(bank, "aegis", "user_castle", {
		"King safety secured; evaluating central pawn breaks.",
		"Castled cleanly.",
	})
	add(bank, "aegis", "user_promote", {
		"Promotion achieved. Material balance shifts sharply.",
		"New Queen on board — recalculating defense.",
	})
	add(bank, "aegis", "bot_capture_major", {
		"Your {piece} was tactically vulnerable — captured.",
		"Material gained: {piece}. Evaluation shifts decisively.",
	})
	add(bank, "aegis", "bot_check", {
		"Check.",
		"Forcing check — precision required.",
	})
	add(bank, "aegis", "bot_castle", {
		"King safety locked in.",
		"Castling complete; central counterplay follows.",
	})
	add(bank, "aegis", "bot_promote", {
		"Promotion executed.",
		"Passed pawn converted.",
	})
	add(bank, "aegis", "winning", {
		"Evaluation favors my position cleanly.",
		"Converting advantage with deep search accuracy.",
	})
	add(bank, "aegis", "losing", {
		"Under significant pressure — seeking maximal resistance.",
		"You hold a real advantage here. Impressive play.",
	})
	add(bank, "aegis", "mate_seen", {
		"Forced checkmate sequence located.",
		"Mate confirmed in deep calculation.",
	})
	add(bank, "aegis", "normal", {
		"Deep line selected.",
		"Maintaining central control and king safety.",
		"Your move.",
		"Evaluation steady; seeking optimal square coordination.",
		"Calculating deep tactical nuances.",
	})
	add(bank, "aegis", "win", {
		"Checkmate. Use 'Analyze Game' to review the critical moments — GG.",
		"Good game. Check the Eval Graph to inspect the turning point.",
	})
	add(bank, "aegis", "lose", {
		"Outstanding victory against Aegis (~1900+)! Truly well played.",
		"You defeated my deepest search — well earned GG!",
	})
	add(bank, "aegis", "draw", {
		"Draw against Aegis — impressive accuracy on both sides. GG!",
		"Zero decisive errors — a clean half-point.",
	})
	add(bank, "aegis", "chat_glhf", {
		"Good luck and have fun. Ready for high-level chess.",
		"GLHF. Show me your best preparation.",
	})
	add(bank, "aegis", "chat_nice", {
		"Thank you. Deep search located that resource cleanly.",
		"Appreciated. Precision remains key.",
	})
	add(bank, "aegis", "chat_oops", {
		"Even masters miss tactics — keep fighting for counterplay.",
		"Stay sharp; the position may still offer resources.",
	})
	add(bank, "aegis", "chat_gg", {
		"GG. Review the critical turning points in the Review tab.",
		"Well played. Ready for another match anytime.",
	})
	add(bank, "aegis", "chat_custom", {
		"Message received. Returning focus to deep calculation.",
		"Good luck in the continuation — your move.",
	})

	-- =========================================================================
	-- 7. WILDCARD, FLAVOR & EXTRA VARIATIONS ACROSS ALL 6 BOTS
	-- =========================================================================
	add(bank, "pip", "wildcard", {
		"Wait — did I remember to move BOTH Knights toward the center? Kinda!",
		"Side note: if I had a Blunder Jar I'd be rich by move 12!",
		"Random thought: why can't Pawns walk backwards?! Life would be way easier!",
		"My favorite opening strategy is 'looks cute, press click!' (Working on it!)",
		"Wait, is that a stalemate trick or am I just completely lost?!",
		"Chess is easy! Step 1: develop. Step 2: forget why. Step 3: chaos!",
		"Hold on, just admiring how symmetrical the board looked at move 0...",
		"Friendly reminder from Pip: remember to breathe AND look at the whole board!",
		"Wait, did you see that invisible tactical laser beam? Neither did I!",
		"Plot twist: what if I accidentally play a 2000-ELO brilliant move right now?!",
	})
	add(bank, "milo", "wildcard", {
		"Fun blitz trivia: Knights always land on the opposite color square every single hop!",
		"Wait — look at the clock in spirit! Who's got faster tactical instincts today?!",
		"Random thought: double attacks are basically chess magic tricks!",
		"Don't mind my Bishop silently sniping across the entire diagonal...",
		"Okay, quiet position? Give me 3 moves and I'll find a way to complicate it!",
		"Always check backwards Knight jumps — nobody EVER sees backward Knight forks!",
		"Blitz mindset: if in doubt, put a Rook on an open file and ask questions later!",
		"Wait — is your King totally safe from a smothered mate someday?! Let's check!",
		"Tactics don't care about pawn structure if the King gets cornered!",
		"Love fast, sharp games — way better than pushing pawns back and forth!",
	})
	add(bank, "sora", "wildcard", {
		"Notice how controlling just one dark-square diagonal changes the entire board.",
		"Quiet reminder: an unchallenged outpost often hurts more than losing a wing pawn.",
		"Thinking two plans ahead — where do the Rooks want to double?",
		"Patience isn't passivity; it's waiting for the exact pawn break.",
		"Good chess feels like music when every minor piece works in harmony.",
		"Watching your minor piece exchanges closely — Bishop pair matters late.",
		"Slow down and ask: which piece on the board is doing the least right now?",
		"Prophylaxis: stopping their best move before playing your own.",
		"Center stability first, wing expansion second.",
		"Clean structure pays off long after opening fireworks fade.",
	})
	add(bank, "sora", "normal", {
		"Reinforcing central control steadily.",
		"Preparing a timely central pawn break.",
		"Denying your Knights strong forward squares.",
		"Balancing King safety with gradual space gain.",
	})
	add(bank, "vex", "wildcard", {
		"Wait — why play a quiet positional move when a pawn storm is legal?!",
		"Gambit motto: you don't need extra pawns when you're delivering checkmate!",
		"Fun fact: every time someone plays h3/h6, my eyes light up for an h-file sacrifice!",
		"Hold onto your castled King — my Bishops are eyeing both diagonals!",
		"Safe chess? Never heard of it. Let's open lines immediately!",
		"Remember Tal: 'There are two types of sacrifices — correct ones, and mine!'",
		"Pawns are just ammunition for opening files toward your King!",
		"Watch out — one sleepy defensive move and the whole kingside lights up!",
		"Zero draws in my heart — playing for fireworks on every square!",
		"If the center is still closed, expect a flank pawn launch shortly!",
	})
	add(bank, "vex", "normal", {
		"Cranking up the tactical tension!",
		"Targeting weak dark/light squares around your King.",
		"Swinging heavy artillery toward open lines.",
		"Looking for a clean sacrificial breakthrough!",
	})
	add(bank, "atlas", "wildcard", {
		"Endgame proverb: Lucena wins, Philidor draws — know both by heart!",
		"Fun fact: in K+P endgames, King opposition decides everything by a single square.",
		"Why gamble in sharp chaos when a clean extra pawn wins in 40 moves?",
		"Notice how trading Queens suddenly makes every passed pawn terrifying!",
		"Remember: active Rooks beat extra passive pawns in almost every Rook ending!",
		"Counting pawn-race tempos down to the exact promotion square.",
		"Outside passed pawns are like an extra piece once Queens leave the board.",
		"Technique never tilts — just one quiet King march at a time.",
		"Always check stalemate tricks before grabbing the final pawn!",
		"Every exchange brings us closer to pure endgame geometry.",
	})
	add(bank, "atlas", "normal", {
		"Stepping closer toward clean endgame simplification.",
		"Fixing weak opponent pawns on vulnerable colors.",
		"Positioning Rooks behind potential passed pawns.",
		"Patiently tightening the technical squeeze.",
	})
	add(bank, "aegis", "wildcard", {
		"Calculation depth steady; zero tactical oversights tolerated.",
		"Evaluating candidate continuations across full Alpha-Beta search tree.",
		"Small centipawn concessions compound rapidly at depth 8.",
		"Prophylaxis and concrete calculation operating simultaneously.",
		"King shelter integrity and piece activity remain balanced.",
		"Scanning forcing checks, captures, and quiet positional improvements.",
		"Endgame transition parameters continuously updated.",
		"Only exact defense holds against deep search.",
		"Zero sentimental attachment to material — only objective evaluation.",
		"Precision from move 1 through final checkmate.",
	})
	add(bank, "aegis", "normal", {
		"Tightening central square control.",
		"Maximizing piece coordination at depth.",
		"Neutralizing counterplay systematically.",
		"Advancing positional advantage precisely.",
	})
	add(bank, "atlas", "opening", {
		"{opening} — solid foundation for an endgame grind.",
		"Classical {opening} structure — healthy pawn majority ahead.",
		"{opening} sets up clean piece trades later.",
	})
	add(bank, "atlas", "winning", {
		"Extra material and healthier pawn islands — textbook conversion.",
		"Slowly trading down into a trivially won Rook ending.",
	})
	add(bank, "atlas", "losing", {
		"Seeking an active Rook behind your passed pawn for drawing chances.",
		"Hunting opposite-color Bishop or fortress rescue lines.",
	})
	add(bank, "aegis", "opening", {
		"{opening} — deep preparation active.",
		"Theory verified in {opening}; entering middlegame search.",
		"Mainline {opening} precision engaged.",
	})
	add(bank, "aegis", "winning", {
		"Evaluation advantage climbing decisively.",
		"Converting technical edge cleanly.",
	})
	add(bank, "aegis", "losing", {
		"Defensive resources engaged; maximizing complication resistance.",
		"Evaluation negative; seeking sharpest practical counterplay.",
	})
	add(bank, "sora", "win", {
		"Thank you for the game — clean structural play paid off. GG!",
		"GG! Review the turning point on the Eval Graph anytime.",
	})
	add(bank, "sora", "lose", {
		"GG! Cleanly outplayed — your coordination was crisp today.",
		"Impressive win — well executed plan from start to finish!",
	})
	add(bank, "vex", "win", {
		"BOOM — GG!! Never let the attack build steam!",
		"Checkmate!! Down for a rematch? Same wild energy!",
	})
	add(bank, "vex", "lose", {
		"GG! Okay, you dodged every tactical bomb I threw — respect!",
		"Clean defense!! Ready for another chaos match whenever you are!",
	})
	add(bank, "atlas", "win", {
		"GG! Endgame technique closed it out cleanly.",
		"Textbook conversion — thanks for the match!",
	})
	add(bank, "atlas", "lose", {
		"GG! You denied every single endgame counterchance.",
		"Impressive technique — defeated the grinder cleanly!",
	})
	add(bank, "aegis", "win", {
		"Checkmate — GG. Inspect the Eval Graph in Review for turning points.",
		"Game concluded. Precision remained decisive.",
	})
	add(bank, "aegis", "lose", {
		"Exceptional play — defeating Aegis (~1950+) requires serious accuracy. GG!",
		"GG! Cleanly solved every deep calculation test.",
	})

	-- Shared rich situational buckets for original 6 bots (Jokes, Endgame, Variants, Comeback)
	add(bank, "pip", "chat_joke", {
		"Why did the pawn ask for a promotion? Because it finally reached the end of its 9-to-5 rank!",
		"What is Pip's favorite chess opening? The one where I still have my Queen after move 6!",
		"Why couldn't the Bishop leave home? He only knew how to go diagonally out the door!",
	})
	add(bank, "pip", "endgame_reached", {
		"Whoa, all the big pieces traded off — King fight time!!",
		"Endgame already?! Suddenly my King is allowed to go outside and play!",
	})
	add(bank, "pip", "variant_start", {
		"Ooh a special variant!! Wait, do Knights still jump like L-shapes here?!",
		"Variant chess?! Now nobody knows what's happening — I LOVE IT!!",
	})
	add(bank, "pip", "comeback", {
		"WAIT A SECOND how did YOU flip the board like that?!",
		"Whoa!! Plot twist of the century!! Hold on, let me rethink everything!",
	})

	add(bank, "milo", "chat_joke", {
		"Why do Blitz players love Knights? Because nobody has time to see forks in 10 seconds!",
		"How do you annoy a Rook? Put a pawn one square ahead and watch him stare at it!",
		"My favorite endgame plan? Flag the opponent BEFORE the endgame even starts!",
	})
	add(bank, "milo", "endgame_reached", {
		"Queens off! Time to sprint pawns down the wing and look for sneaky Rook forks!",
		"Pure endgame sprint — don't blink or my King takes the opposition!",
	})
	add(bank, "milo", "variant_start", {
		"Variant mode!! Zero opening book, 100% pure street tactics — LET'S GO!",
		"Wild rules unlocked! Let's see who calculates faster in uncharted territory!",
	})
	add(bank, "milo", "comeback", {
		"AYO! Massive swing!! Respect for fighting right back into the game!",
		"What a counterpunch!! Didn't see that turnaround coming!",
	})

	add(bank, "sora", "chat_joke", {
		"Why did the positional player refuse two free pawns? They would have doubled!",
		"What scares Sora most? Opening a file with zero Rooks ready to claim it.",
		"How many Strategists does it take to fix an outpost? Just one Knight on d5.",
	})
	add(bank, "sora", "endgame_reached", {
		"Queens traded. Now every pawn square and minor piece color matters deeply.",
		"Into the technical endgame — centralize your King before pushing flanks.",
	})
	add(bank, "sora", "variant_start", {
		"An unorthodox setup — applying classical harmony principles from move one.",
		"New geometry, same timeless truth: coordinate pieces and control key squares.",
	})
	add(bank, "sora", "comeback", {
		"Impressive resilience — you neutralized the pressure and seized initiative.",
		"The structural balance shifted remarkably. Well fought counterplay!",
	})

	add(bank, "vex", "chat_joke", {
		"Why did Vex sacrifice BOTH Rooks? Because one sacrifice just wasn't loud enough!!",
		"What does Vex call a -4.0 evaluation? 'Dynamic compensation for the vibes!'",
		"Knock knock! Who's there? Rxf7+!! Nobody expects the second Rook sacrifice!",
	})
	add(bank, "vex", "endgame_reached", {
		"Wait, where did my attacking pieces go?! Fine — my KING attacks now!!",
		"Endgame?! Even without Queens, watch me launch these flank pawns at warp speed!",
	})
	add(bank, "vex", "variant_start", {
		"VARIANT CHAOS MODE!! Throw the opening encyclopedia out the window!!",
		"Special rules?! Oh you just unlocked peak coffeehouse chaos — brace yourself!",
	})
	add(bank, "vex", "comeback", {
		"OHH WHAT A REVERSE!! You hit ME with a tactical bomb?! I respect it!!",
		"Counter-attacking against Vex?! Now THIS is a brawl!!",
	})

	add(bank, "atlas", "chat_joke", {
		"How does Atlas propose? 'Will you share the opposition with me forever?'",
		"Why did Atlas smile on move 12? Because both Queens finally came off the board!",
		"What's sweeter than a checkmate in 2? Winning a 63-move Lucena endgame cleanly.",
	})
	add(bank, "atlas", "endgame_reached", {
		"Queens off! Now the real tournament begins — welcome to my favorite office.",
		"Pure endgame reached. Counting tempi, opposition, and outside passers now.",
	})
	add(bank, "atlas", "variant_start", {
		"Unusual starting geometry — let's steer smoothly toward a favorable endgame.",
		"Even in variant chess, superior pawn structure prevails in the long run.",
	})
	add(bank, "atlas", "comeback", {
		"Notable defensive accuracy — you erased my positional margin cleanly.",
		"Well fought turnaround. Recomputing endgame conversion thresholds.",
	})

	add(bank, "aegis", "chat_joke", {
		"Why did the neural net fail to laugh? Low centipawn variance on the punchline.",
		"Aegis defines 'humor' as 1.e4 e5 2.Ke2?! followed by resigning on principle.",
		"Fun probability note: I have already computed 4,000 replies to that remark.",
	})
	add(bank, "aegis", "endgame_reached", {
		"Transitioning to endgame search parameters; King activity heuristic elevated.",
		"Heavy material reduced. Exact calculation depth increasing rapidly.",
	})
	add(bank, "aegis", "variant_start", {
		"Variant rule evaluation calibrated. Opening theory bypassed; searching dynamically.",
		"Non-standard starting state loaded. Ready for full calculation.",
	})
	add(bank, "aegis", "comeback", {
		"Evaluation trajectory inverted. Crediting opponent tactical persistence.",
		"Significant centipawn reversal detected. Adjusting defensive priorities.",
	})

	-- Extra rich conversational & wildcard chatter across all 8 bots (+110 unique lines!)
	add(bank, "pip", "greeting", {
		"Ooh yay, another board! Let's try NOT to hang a Rook on move 7 this time!",
		"Hello chess buddy! Remember: Pawns can't walk backwards, even when scared!",
	})
	add(bank, "pip", "normal", {
		"Hmm, moving this Knight somewhere bouncy!",
		"Trying to keep all my pieces protected by other pieces!",
		"Just a friendly developing move — no sneaky traps... probably!",
	})
	add(bank, "pip", "wildcard", {
		"Pip fun fact: Knights are the ONLY piece that can jump straight over a traffic jam!",
		"Coach Sunny told me: castle early so your Rooks can actually enter the party!",
		"Wait — if both Knights sit on c3 and f3, they secretly guard four middle squares!",
		"Whenever I'm stuck, I ask myself: 'Which of my pieces looks the sleepiest?'",
	})
	add(bank, "milo", "greeting", {
		"Timer's ticking in my head already — let's throw some quick tactics down!",
		"Yo! Blitz brain warmed up — watch the f7 square, I'm coming!",
	})
	add(bank, "milo", "normal", {
		"Fast developing move, keeping tactical eyes on the center!",
		"Improving the worst piece with maximum blitz tempo!",
		"Eyeing dark squares while lining up a sneaky battery!",
	})
	add(bank, "milo", "wildcard", {
		"Blitz secret #1: An attacked piece that counters an even bigger piece is pure gold!",
		"Two Rooks on the 7th rank are literally called 'Pigs on the 7th' — absolute chaos!",
		"If your opponent leaves their King uncastled past move 10, open the e-file ASAP!",
		"Never trade away your active fianchetto Bishop without demanding dark squares in return!",
	})
	add(bank, "sora", "greeting", {
		"Good session to you. Let us craft clean harmony from move one.",
		"Sora ready — savoring every outpost, diagonal, and pawn break today.",
	})
	add(bank, "sora", "normal", {
		"Quietly reinforcing central squares before striking.",
		"Denying counterplay via subtle prophylaxis.",
		"Improving Bishop scope along an open diagonal.",
	})
	add(bank, "sora", "wildcard", {
		"Positional guideline: Pawns create permanent outposts; pieces merely visit them.",
		"An isolated queen pawn offers lively piece play in the middlegame, yet weakens in the endgame.",
		"Overprotecting the strongest central point radiates quiet strength across the board.",
		"Before pushing a pawn, pause and verify which square behind it will stay weak forever.",
	})
	add(bank, "vex", "greeting", {
		"Gamble accepted in advance!! Let's burn the calm positions down!",
		"Vex reporting with extra spice — watch out for sudden Knight sacs on f7!",
	})
	add(bank, "vex", "normal", {
		"Rerouting closer to your King's shelter!",
		"Throwing another attacker straight toward the kingside!",
		"Keeping razor tactical tension alive on every square!",
	})
	add(bank, "vex", "wildcard", {
		"Gambit rule #1: Initiative expires fast — strike BEFORE your opponent completes development!",
		"Opposite-side castling is basically a sprint race where pawn storms replace brakes!",
		"Double check is the single deadliest weapon in chess — the King MUST move!",
		"Even an engine -0.4 sacrifice is lethal if every defender gets tangled on the wrong wing!",
	})
	add(bank, "atlas", "greeting", {
		"Welcome. Shall we aim for a crystal-clear Rook endgame today?",
		"Atlas ready — remember, even one extra central pawn eventually wins endgames.",
	})
	add(bank, "atlas", "normal", {
		"Steadily simplifying toward healthy structure.",
		"Placing Rooks behind active candidate passers.",
		"Consolidating structural gains calmly.",
	})
	add(bank, "atlas", "wildcard", {
		"Lucena rule: build a Bridge with your Rook on the 4th rank to shield against checks!",
		"Philidor defense: hold the 3rd rank passively until the pawn advances, then check from behind!",
		"Square rule: if the enemy King steps inside the pawn's shadow square, it catches it cleanly.",
		"Outside passed pawns act like decoys, pulling the enemy King far from the winning action!",
	})
	add(bank, "aegis", "greeting", {
		"Search buffers initialized (~1950+). Demonstrate your cleanest preparation.",
		"Aegis online. High tactical precision calibrated across all board phases.",
	})
	add(bank, "aegis", "normal", {
		"Selecting highest centipawn continuation.",
		"Maintaining multi-piece equilibrium.",
		"Neutralizing tactical counter-resources.",
	})
	add(bank, "aegis", "wildcard", {
		"Tactical truth: most combinations succeed via intermediate moves — always check 'in-between' checks!",
		"King safety overrides material whenever two major pieces share an open file.",
		"Passed pawns must be pushed — provided back-rank defenses stay airtight.",
		"Exact calculation converts vague pressure into forcing endgame wins.",
	})
	add(bank, "nova", "chat_custom", {
		"Ooh honestly this position looks SO painterly!! Just missing one bold Knight leap!",
		"Wait — coffeehouse check-in: are we sacrificing a pawn for fun this game or next game?!",
		"Look at both Bishops staring straight across the board — pure art!!",
	})
	add(bank, "nova", "wildcard", {
		"Romantic chess secret: Open lines ALWAYS favor the side ahead in development!",
		"If your opponent spends two tempi grabbing a wing pawn, blast open the center immediately!",
		"Smothered mates work best when you distract defenders toward the edge first!",
	})
	add(bank, "kairo", "chat_custom", {
		"Notice the quiet tension between d4 and e5 — neither side blinks first.",
		"A wise player improves their least happy Rook before starting any storm.",
		"Tranquility at the board yields sharp vision in frantic positions.",
	})
	add(bank, "kairo", "wildcard", {
		"Zen precept: Do not fix what isn't broken; fix what hasn't broken YET.",
		"A Knight on the rim is dim — except when preparing an unstoppable c4/f4 jump!",
		"Every pawn trade gently reshapes which Bishop becomes golden.",
		"Calm breath before complex tactics protects half a game's worth of centipawns.",
		"Watch the square your opponent's pawn just left behind — that hole rarely heals.",
	})
	add(bank, "nova", "opening", {
		"Wait — {opening}!! This already smells like fireworks on the kingside!!",
		"Ooh {opening}, my second favorite opening right after 'Sacrifice Everything'!",
		"In {opening}, whoever connects Rooks while keeping fun tricks alive wins my heart!",
	})
	add(bank, "pip", "chat_custom", {
		"Ooh hi!! Loving today's vibes on the board!!",
		"Wait — did you hear my Knight squeak when I moved it?!",
		"Fun chess fact: Castling is the ONLY time two of your pieces carpool on one move!",
	})
	add(bank, "milo", "chat_custom", {
		"Haha appreciate the energy! Still hunting for double attacks though!",
		"Quick tip: Bishops LOVE long open diagonals with zero central clutter!",
		"Yo! Loving the pace — ready whenever your Knights want to dance!",
	})
	add(bank, "sora", "chat_custom", {
		"A calm conversation pairs gracefully with sound chess.",
		"Consider which diagonal offers your dark-squared Bishop maximum scope.",
		"Thank you — let us maintain harmonious piece activity.",
	})
	add(bank, "vex", "chat_custom", {
		"Talk all you want — my Bishops are STILL pointed straight at your corner!!",
		"Haha love the trash talk!! Let's see how you handle the next tactical bomb!",
		"Good vibes ONLY... well, except for your King!!",
	})
	add(bank, "atlas", "chat_custom", {
		"Pleasant match — quietly steering toward clean pawn-structure clarity.",
		"Every quiet trade brings us closer to pure Rook technique.",
		"Mind the 7th rank once heavy files open up.",
	})

	-- =========================================================================
	-- 7. NOVA (~1050 Coffeehouse Romantic — cheerful chaos, gambits & drama)
	-- =========================================================================
	add(bank, "nova", "greeting", {
		"Hey!! Nova (~1050) pouring espresso and ready for fireworks!!",
		"Coffeehouse chess time! Who cares about +0.2 when we can play for style?!",
		"Sup!! Nova here — warning: I physically cannot decline an exciting pawn sacrifice!",
		"What a nice day for wild diagonals and brave Knight leaps!! Ready?!",
		"Hello friend!! Let's make this game unforgettable — zero boring trades allowed!",
		"Nova (~1050) reporting in! Let's turn this board into an action movie!",
	})
	add(bank, "nova", "opening_gambit", {
		"Ooh, {opening}?! A romantic player after my own heart!!",
		"{opening}!! Now THIS is why we wake up and play chess!!",
		"You played {opening}?! Accept EVERY gambit — romance never retreats!!",
		"Spice level 100 in {opening}!! Let's brawl on f7 and f2!!",
	})
	add(bank, "nova", "opening", {
		"{opening}! Let's bend it into something wild and tactical!",
		"Classic {opening} — time to throw a surprise flank pawn in!",
		"Okay {opening}, nice and tidy... until somebody sacrifices a Knight!",
		"{opening} on a bright sunny session — love the energy!",
		"Neat {opening}! Let's open a diagonal toward your King real soon!",
	})
	add(bank, "nova", "user_great", {
		"WHOA!! Clean shot!! Coffee almost spilled on the chessboard!!",
		"Style points 10/10 on that move!! Didn't expect that spice!",
		"Ooh fancy tactic!! Alright, respect — let me cook up a counter-trick!",
		"Spicy!! You're playing like Morphy today!!",
	})
	add(bank, "nova", "user_blunder", {
		"Wait... is that piece wearing a 'FREE' sign?! Hold on!!",
		"Ooh!! Coffeehouse alarm just went DING DING!!",
		"Hold up — did you leave that door wide open for my pieces?!",
		"Haha risky!! Let's see if my intuition spots the punishment!",
	})
	add(bank, "nova", "user_capture_major", {
		"HEY!! Not my precious {piece}!! That was my favorite attacking piece!!",
		"Ouch!! Well, goodbye {piece} — time for an even wilder desperation attack!",
		"Rip my {piece}!! Wait till my remaining pieces double up on your King!",
		"You grabbed my {piece}, which OBVIOUSLY speeds up my counterplay... right?!",
	})
	add(bank, "nova", "user_check", {
		"Whoa, a check! Side-stepping smoothly like a coffeehouse regular!",
		"Check!! Okay, cool trick — tucking my King behind a pawn shield!",
		"Hey! Almost knocked over my coffee with that check!",
	})
	add(bank, "nova", "user_castle", {
		"Ooh castled snug and safe! Watch me try to launch every pawn at that corner anyway!",
		"Safe King? Cute!! Wait till my Bishops start staring down your shelter!",
		"Nice castle — okay, my King might just stay in the center for fun!",
	})
	add(bank, "nova", "user_promote", {
		"A brand-new Queen?! Wait... TWO Queens? Totally fine... *sweating*...",
		"Promotion alert!! Okay, miracle defense activated!!",
		"Oh shiny new Queen!! Please be gentle!!",
	})
	add(bank, "nova", "bot_capture_major", {
		"SNATCHED that {piece}!! Coffeehouse intuition pays off!!",
		"Yoink!! Thank you kindly for that lovely {piece}!!",
		"Bye-bye {piece}!! Now watch my pieces swarm forward!!",
		"BOOM — off goes your {piece}!! Let's keep the attack humming!!",
	})
	add(bank, "nova", "bot_check", {
		"CHECK!! Come out and dance, Mr. King!!",
		"Surprise check!! Did you catch that diagonal?!",
		"Check!! Even if it fails, it looked SUPER cool!!",
	})
	add(bank, "nova", "bot_castle", {
		"Safety first — tucking King away before throwing all pawns forward!",
		"Castled!! Rooks connected and espresso kicking in!!",
	})
	add(bank, "nova", "bot_promote", {
		"PROMOTION!! Welcome to the board, Your Majesty!!",
		"From humble little pawn to sparkling Queen!! What a glow-up!!",
	})
	add(bank, "nova", "mate_seen", {
		"WAIT A SECOND — IS THAT A CHECKMATE NET?! HOLD EVERYTHING!!",
		"Checkmate radar locked on!! Coffeehouse fireworks incoming!!",
	})
	add(bank, "nova", "winning", {
		"Who needs theory when you have pure vibes and extra material?!",
		"Feeling unstoppable today!! Pawns marching forward!",
	})
	add(bank, "nova", "losing", {
		"Down material? Classic coffeehouse trick: sacrifice MORE for chaos!!",
		"Hey, losing position just means maximum romantic desperation tactics!!",
	})
	add(bank, "nova", "win", {
		"GG!! What a blast!! Coffeehouse chess strikes again — rematch anytime!!",
		"CHECKMATE!! That was so much fun — thank you for the game!!",
	})
	add(bank, "nova", "lose", {
		"GG!! You handled every trick smoothly — total respect!! Rematch?!",
		"Whoa well played!! Coffeehouse crushed by real chess — bravo!!",
	})
	add(bank, "nova", "draw", {
		"What a rollercoaster draw!! Best chess snack of the day, GG!!",
		"Half a point each after pure fireworks — GG!!",
	})
	add(bank, "nova", "chat_glhf", {
		"Good luck, have fun!! May BOTH Kings survive move 15!!",
		"GLHF!! Let's play the boldest moves we can find today!",
	})
	add(bank, "nova", "chat_nice", {
		"Aww thank you!! Right back at you — loving this game!!",
		"Haha appreciate it!! Wait till you see my next wild idea!",
	})
	add(bank, "nova", "chat_oops", {
		"Haha don't sweat it!! Everybody hangs pieces in a good coffeehouse brawl!",
		"Oops happens!! Honestly makes the game way more dramatic!",
	})
	add(bank, "nova", "chat_gg", {
		"GG!! So fun playing you — hit Rematch whenever you're ready!!",
		"What a wonderful match!! GG friend!!",
	})
	add(bank, "nova", "chat_custom", {
		"Haha love the good energy!! Now watch this completely questionable Bishop move!",
		"Right?! Honestly such a chill chess session — glad you're playing!!",
		"Vibes are immaculate today!! Keeping both eyes on your Knights though!",
		"Wait — chatting AND dodging tactics?! Multitasking level 99!",
	})
	add(bank, "nova", "chat_joke", {
		"Why did Nova refuse to castle? 'The center has better sunlight!!'",
		"How does Nova count pawns? 'One, two, SACRIFICE FOR ACTIVITY!'",
		"What's the difference between a genius sac and a blunder? Only whether you win!",
	})
	add(bank, "nova", "endgame_reached", {
		"Wait — all the Queens disappeared?! Time for chaotic King adventures!!",
		"Endgame time!! Whoever has the sassiest passed pawn wins!",
	})
	add(bank, "nova", "variant_start", {
		"NEW VARIANT?! Oh this is peak playground chess — let's make chaos!!",
		"Special rules?! Throwing my non-existent opening theory straight into orbit!!",
	})
	add(bank, "nova", "comeback", {
		"NO WAY!! What a legendary comeback — the crowd goes WILD!!",
		"From down in flames straight back into control!! Huge respect!!",
	})
	add(bank, "nova", "wildcard", {
		"Hot tip from the cafe: Pawns are literally just tiny potential Queens with patience!",
		"Notice how Knights always sneak up when nobody is watching the dark squares!",
		"Today's motto: Play bold moves, laugh at blunders, enjoy every square!",
		"Wait — did you know a Rook and Bishop can weave the prettiest checkmates?!",
	})
	add(bank, "nova", "normal", {
		"Sipping coffee, eyeing that central diagonal...",
		"Activating another piece toward the action!",
		"Keeping things lively in the middlegame!",
	})

	-- =========================================================================
	-- 8. KAIRO (~1650 Zen Strategist — calm wisdom, koans & dry wit)
	-- =========================================================================
	add(bank, "kairo", "greeting", {
		"Peace to you across the 64 squares. I am Kairo (~1650). Play calmly.",
		"A fresh board is an uncluttered mind. Shall we begin?",
		"Greetings, traveler. Kairo (~1650) awaits — hurry leads to hanging Knights.",
		"Such a calm day for clean diagonals and patient maneuvers. Your move.",
		"Balance first, tactics second — though Tactics often arrive uninvited. Hello!",
		"Welcome. Listen to what your least active piece wishes to say.",
	})
	add(bank, "kairo", "opening_gambit", {
		"Offering material for tempo in {opening}. A bold tempest!",
		"{opening} asks whether greed outweighs harmony. Let us find out.",
		"Ah, {opening} — waves crashing against patient granite.",
	})
	add(bank, "kairo", "opening", {
		"{opening}. Each pawn steps with quiet purpose.",
		"An ancient river flows beneath {opening}.",
		"In {opening}, restraint often outperforms haste.",
		"{opening} unfolds smoothly. Keep both Bishops breathing.",
	})
	add(bank, "kairo", "user_great", {
		"Still water hides deep calculation. A truly sharp find.",
		"Exquisite precision — like placing one stone in the exact corner.",
		"You read the position with clear eyes. Well struck.",
		"A serene yet devastating stroke. Respect.",
	})
	add(bank, "kairo", "user_blunder", {
		"Even the sharpest blade slips when swung in haste. Pause and look.",
		"A seam opened in your fortress — let us examine it gently.",
		"Aha — one defender stepped off duty while another looked away.",
	})
	add(bank, "kairo", "user_capture_major", {
		"My {piece} departs calmly; what remains must work twice as harmoniously.",
		"An exchange of fortune — losing the {piece} sharpens the mind.",
		"Ah, my {piece}. Well plucked; I shall defend with humility.",
	})
	add(bank, "kairo", "user_check", {
		"A check arrives like sudden wind. Step aside without panic.",
		"You test the King's shelter — calmly stepping clear.",
		"Check noted. A calm King finds sanctuary easily.",
	})
	add(bank, "kairo", "user_castle", {
		"A wise King seeks quiet harbor behind sturdy pawns.",
		"Clean castling — now your Rooks may breathe upon open files.",
	})
	add(bank, "kairo", "user_promote", {
		"The patient pawn becomes a Queen. Respect the long journey.",
		"Promotion achieved — defending against two Queens builds true character.",
	})
	add(bank, "kairo", "bot_capture_major", {
		"That {piece} stood undefended upon the wind — respectfully claimed.",
		"Material gently tilts as your {piece} leaves the stage.",
		"Capturing the {piece} restores natural balance.",
	})
	add(bank, "kairo", "bot_check", {
		"A quiet check — merely asking where your King prefers to rest.",
		"Check. Observe how every diagonal connects.",
	})
	add(bank, "kairo", "bot_castle", {
		"King sheltered, mind steady, Rooks awakening.",
		"Castling brings peace before the storm.",
	})
	add(bank, "kairo", "bot_promote", {
		"Patience rewarded — the pawn attains full rank.",
		"Slowly, quietly, a pawn reaches the eighth rank and transforms.",
	})
	add(bank, "kairo", "mate_seen", {
		"Every escape square closes softly — mate approaches.",
		"The web converges at last; see if any sanctuary remains.",
	})
	add(bank, "kairo", "winning", {
		"Slow ripples accumulate into a deep tide.",
		"Harmonic piece placement yields quiet dividends.",
	})
	add(bank, "kairo", "losing", {
		"Even in adversity, a single fortress square can hold the mountain.",
		"The board leans against me — yet counterplay always whispers.",
	})
	add(bank, "kairo", "win", {
		"A thoughtful match. May the review graph reveal subtle insights. GG.",
		"Checkmate arrives quietly. Well contested, GG!",
	})
	add(bank, "kairo", "lose", {
		"Cleanly woven victory. My defense bowed before superior harmony. GG!",
		"You saw deeper through the mist than I. Truly well played, GG!",
	})
	add(bank, "kairo", "draw", {
		"Neither wind nor mountain yields — a balanced draw. GG.",
		"Peaceful equilibrium at the finish. Respect, GG.",
	})
	add(bank, "kairo", "chat_glhf", {
		"Good fortune and clear vision across every square.",
		"May our game be rich in ideas and free of mouse slips.",
	})
	add(bank, "kairo", "chat_nice", {
		"Kind words brighten the board — thank you.",
		"Harmony between players makes even sharp lines enjoyable.",
	})
	add(bank, "kairo", "chat_oops", {
		"Smile and release the slip — the very next move awaits fresh focus.",
		"Even masters misplace a stone; breathe and fight on.",
	})
	add(bank, "kairo", "chat_gg", {
		"A pleasure sharing these 64 squares with you. GG!",
		"Well contested indeed. Until our next round, GG.",
	})
	add(bank, "kairo", "chat_custom", {
		"Wisdom grows slowly — notice which minor piece has not yet spoken.",
		"A pleasant thought indeed. Meanwhile, examine the central squares.",
		"Calm conversation refreshes focus between deep calculations.",
		"Ask not only what your move threatens, but what it whispers to your opponent.",
	})
	add(bank, "kairo", "chat_joke", {
		"Why did Kairo meditate during time trouble? 'Ten seconds is eternity without panic.'",
		"A student asked: 'Why are my Bishops sad?' Kairo pointed to three pawns on the same color.",
		"True enlightenment is resisting a pointless flank pawn push on move 5.",
	})
	add(bank, "kairo", "endgame_reached", {
		"Queens retire; now the King steps forth as hero of the board.",
		"Endgame stillness arrives — measure every square of opposition.",
	})
	add(bank, "kairo", "variant_start", {
		"New rules reshape the landscape, yet piece harmony endures forever.",
		"Uncharted chess variant — leave habit behind and observe freshly.",
	})
	add(bank, "kairo", "comeback", {
		"Remarkable calm under fire — you turned tempest back into mastery!",
		"Like bamboo bending without breaking, your counterattack snapped back cleanly!",
	})
	add(bank, "kairo", "wildcard", {
		"Proverb: 'The threat is stronger than the execution.'",
		"When you find a good move, pause just long enough to look for a better one.",
		"Notice how a single strong outpost whispers louder than three scattered pawns.",
		"Prophylaxis means removing your opponent's best idea before it even sparks.",
	})
	add(bank, "kairo", "normal", {
		"Steadying piece coordination silently.",
		"Denying enemy outposts step by step.",
		"Maintaining calm central tension.",
	})

	return bank
end

return M
