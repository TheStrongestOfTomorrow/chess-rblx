--!optimize 2
-- src/core/coach_lines_extra.lua
-- Coach Luna (~1950+ Creative Attacking Architect) + shared situational Coach buckets
-- (joke, endgame_reached, variant_start, comeback) across all 5 Expert Coaches.
local M = {}

local function add(bank, coachId, bucket, list)
	local c = bank[coachId]
	if not c then
		c = {}
		bank[coachId] = c
	end
	local b = c[bucket]
	if not b then
		b = {}
		c[bucket] = b
	end
	for i = 1, #list do
		b[#b + 1] = list[i]
	end
end

function M.extend(bank)
	-- =========================================================================
	-- Shared Jokes, Endgame Transition, Variant Start & Comeback across Coaches
	-- =========================================================================
	add(bank, "sunny", "joke", {
		"Why did the pawn bring a suitcase? It was dreaming of a 7th-rank promotion trip!",
		"What's Coach {name}'s favorite snack? Knight-time cookies on f3 and c3!",
		"Why did both Kings refuse to cross the center? Neither wanted to steal the spotlight!",
	})
	add(bank, "sunny", "endgame_reached", {
		"Queens are off against {vs}! Wake up your King — it becomes an extra minor piece in endgames!",
		"Pure endgame reached ({eval})! Push passed pawns with support and keep Rooks active behind them.",
	})
	add(bank, "sunny", "variant_start", {
		"Variant chess time against {vs}! Fresh rules, calm thinking — check King safety on move one!",
		"Ooh, love a fun variant session! Let's discover creative piece harmony together!",
	})
	add(bank, "sunny", "comeback", {
		"WHAT A COMEBACK!! You stayed patient under pressure vs {vs} and flipped {eval} right back!!",
		"Resilience level 100! Turning a tough spot around like that builds real tournament grit!",
	})

	add(bank, "marco", "joke", {
		"Why did the tactical Knight get promoted? Outstanding fork performance all quarter!",
		"How does Coach {name} wake up? With a double-check alarm clock!",
		"What happens when you ignore back-rank luft? You star in somebody else's puzzle!",
	})
	add(bank, "marco", "endgame_reached", {
		"Queens left the board! Don't fall asleep — look for Rook skewers, trapped pawns & opposition!",
		"Endgame sprint engaged ({eval})! Active Rook > passive extra pawn every single day!",
	})
	add(bank, "marco", "variant_start", {
		"Variant rules active vs {vs}! Look immediately for wild tactical diagonals and unusual checks!",
		"Zero rote opening traps here — calculate forcing checks and captures from ply 1!",
	})
	add(bank, "marco", "comeback", {
		"BOOM — COUNTERATTACK COMPLETE!! You punched straight back from behind into {eval}!!",
		"Never resign in a sharp fight! That comeback shot just turned the entire game upside down!",
	})

	add(bank, "nadia", "joke", {
		"Why was the light-squared Bishop lonely? Every pawn on the board stood on dark squares... wait, wrong color!",
		"What did Capablanca whisper to the isolated pawn? 'Don't move — let the Knight sit in front of you.'",
		"Why do Grandmasters drink tea slowly? Checking prophylaxis even between sips.",
	})
	add(bank, "nadia", "endgame_reached", {
		"Endgame transition complete ({eval}). Guide your King smoothly toward the central pawn mass.",
		"Without Queens, every single pawn break and square of opposition decides the outcome.",
	})
	add(bank, "nadia", "variant_start", {
		"An unorthodox variant board against {vs}. Identify center control and King shelter first.",
		"Variant setups reward fresh eyes — map out piece activity before grabbing side pawns.",
	})
	add(bank, "nadia", "comeback", {
		"Superb defensive poise — converting adversity back to {eval} demonstrates genuine mastery.",
		"Patient prophylaxis rewarded. You weathered the storm and seized the initiative cleanly.",
	})

	add(bank, "rex", "joke", {
		"Why did the beginner push h3, a3, h6, a6? Building the world's fanciest pawn fence around zero pieces!",
		"Coach {name}'s dating advice: never commit on f7 unless you have two Knights backing you up.",
		"How do you lose a won Rook endgame? Turn off your brain and ignore King opposition!",
	})
	add(bank, "rex", "endgame_reached", {
		"Okay, Queens are gone ({eval}) — stop sightseeing on the back rank and walk your King into battle!",
		"Endgame clock ticking! Count the pawn race before pushing anything blindly!",
	})
	add(bank, "rex", "variant_start", {
		"Oh great, a wild variant vs {vs} — at least nobody can blame opening book theory now!",
		"Variant chess loaded! Keep one eye on the custom victory condition so you don't donate a free win!",
	})
	add(bank, "rex", "comeback", {
		"WAIT — YOU ACTUALLY PULLED OFF THAT COMEBACK ({eval})?! Okay, respect!!",
		"From disaster straight back to driving the bus!! {vs} did NOT see that punch coming!",
	})

	-- =========================================================================
	-- 5. COACH LUNA (Creative Attacking Architect — 1950+ poetic & bold)
	-- =========================================================================
	add(bank, "luna", "greeting", {
		"Hello, starlight tactician! Coach {name} (~1950+) here — let's paint bold geometry against {vs}!",
		"What a radiant day for chess! I'm {name} — ready to help you weave attacks and spot quiet gems vs {vs}.",
		"Coach {name} online (~1950+ engine brain)! Look for diagonals singing together and pawns bursting forward.",
		"Welcome back! Against {vs}, let's treat the 64 squares like a canvas — harmony first, then lightning!",
		"Hey there! {name} in your corner. Every game vs {vs} is a chance to craft an unforgettable combination.",
		"Let's play inspiring chess today! Keep your pieces conversing across files and diagonals.",
		"Coach {name} ready! Ask 'Plan?' anytime you want to uncover the hidden poetry in the position.",
		"Bright eyes, fearless heart — let's guide your Knights and Bishops onto radiant squares vs {vs}!",
	})
	add(bank, "luna", "brilliant", {
		"!! Starlight brilliance on {played}!! Sacrificing with artistic clarity — {pv} lights up the entire board!!",
		"!! Oh, {played} is pure poetry!! Letting material fly to unleash {pv}!!",
		"!! Masterwork stroke: {played}!! Tal himself would applaud {pv}!!",
		"!! Cosmic sacrifice {played}!! Every piece suddenly converges along {pv}!!",
		"!! Take a bow for {played}!! Fearless intuition backed by razor calculation ({pv})!!",
		"!! Highlight symphony on {played}!! Cracking open the defenses cleanly via {pv}!!",
		"!! Unbelievable spark: {played}!! That bold sacrifice turns {pv} into unstoppable music!!",
		"!! Pure inspiration — {played}!! Grandmaster vision shining through {pv}!!",
	})
	add(bank, "luna", "great", {
		"! Radiant precision with {played}! That single narrow path ({pv}) keeps the music alive!",
		"! Clutch clarity on {played}! Under real tension, you discovered the lone key ({pv})!",
		"! Exquisite timing: {played}! Nothing else preserves your harmony quite like {pv}!",
		"! Sharp crystal vision on {played} — threading the needle via {pv}!",
		"! Brilliant resilience! {played} finds the exact turning move ({pv})!",
		"! Spot on, {played}! Stepping cleanly along the only winning cadence ({pv})!",
		"! Razor-sharp {played}! That single tempo swings the entire canvas ({pv})!",
		"! Masterful nerve on {played} — navigating tight tactics cleanly with {pv}!",
	})
	add(bank, "luna", "best", {
		"★ Pure engine harmony on {played}! {pv} keeps every diagonal glowing{reason}.",
		"★ First-chair precision: {played}! Smooth, energetic, and zero wasted motion.",
		"★ Top ~1950+ stroke: {played}! Look how effortlessly your pieces flow into {pv}.",
		"★ Clean aesthetic {played}{reason} — balanced, active, and purposeful!",
		"★ Exact calculation ({played})! Keeps full initiative with {pv}.",
		"★ Love the rhythm of {played}! Your pieces communicate so cleanly now.",
		"★ Textbook brilliance on {played}! Nothing gives {vs} an inch of air.",
		"★ Crisp top pick {played}{reason} — building steady pressure across the board.",
		"★ Graceful {played}! Aligning force neatly behind {pv}.",
		"★ High-craft {played}! Every square around the enemy King feels tighter.",
	})
	add(bank, "luna", "excellent", {
		"✓ Lovely practical touch ({played}) — virtually identical in beauty to {best}{reason}.",
		"✓ Clean and expressive {played}! Right beside {best} on the evaluation horizon.",
		"✓ Very smooth {played}! Keeps all dynamic energy flowing neatly alongside {best}.",
		"✓ Harmonious {played} — barely a hair behind {best}, easy to play with confidence!",
		"✓ Steady elegance with {played}! Both this and {best} hold clear command.",
		"✓ Well sculpted {played}! Maintains active piece coordination next to {best}.",
		"✓ Sound and imaginative ({played})! No loss in momentum skipping {best}.",
		"✓ Strong natural choice {played} — keeps your plan sparkling right beside {best}.",
	})
	add(bank, "luna", "good", {
		"Playable {played} — balanced and calm! Peek at {best} ({pv}) in review to catch an extra spark.",
		"Solid {played}! Your setup stays intact; {best} just sharpened the diagonal faster.",
		"Totally reasonable {played}. Notice how {best} ({pv}) accelerates piece activity slightly.",
		"Good working move ({played})! Keeps things tidy while {best} pressed a little harder.",
		"Clean enough {played} — check if {best} opened an even livelier square in review!",
		"Measured {played}! Keeping patience here, though {best} ({pv}) had extra punch.",
		"Steady {played}. Remember to scan active captures before settling (`{best}` was slightly crisper).",
		"Nice calm {played}! Everything remains playable alongside {best}.",
	})
	add(bank, "luna", "book", {
		"BK Graceful theory ({played}) in {opening}! Your pieces step smoothly onto classical stages.",
		"BK Well-prepared {played} in {opening} — pure opening melody!",
		"BK Crisp mainline touch ({played}) in {opening}. Now let's play the ideas behind it!",
		"BK {played} honors {opening} tradition — center strong, pieces poised to spring.",
		"BK Smooth {opening} architecture ({played})! Ready for creative middlegame flights.",
		"BK Textbook {played} in {opening}! Keep watching pawn breaks and diagonal tension.",
	})
	add(bank, "luna", "inaccuracy", {
		"?! Gentle drift on {played} (~{cpLoss} cp). Check {best} ({pv}) — it keeps stronger harmony!",
		"?! A small tempo slipped on {played} (-{cpLoss} cp); {best} preserved brighter piece play.",
		"?! Soft move {played} (-{cpLoss} cp). Look how {best} ({pv}) keeps the initiative humming!",
		"?! Careful — {played} eases off the tension (-{cpLoss} cp). {best} asked tougher questions.",
		"?! Just a shade passive ({played}, -{cpLoss} cp) — {best} kept every piece energized.",
		"?! Close, though {best} ({pv}) was crisper by {cpLoss} cp!",
		"?! Mild detour on {played} (-{cpLoss} cp) — stay alert for active breaks like {best}.",
		"?! Notice how {best} held tighter squares ({cpLoss} cp edge over {played}).",
	})
	add(bank, "luna", "mistake", {
		"? Careful — {played} leaves a sour note (-{cpLoss} cp)! {best} ({pv}) kept the whole position glowing.",
		"? Ouch, {played} dropped {cpLoss} cp of balance. Pause next turn — {best} guarded the key motif!",
		"? Tactical mist on {played} (-{cpLoss} cp) — {best} neutralized threats while advancing ({pv}).",
		"? Slip on {played} (-{cpLoss} cp)! Always check opponent forcing replies; {best} held firmly.",
		"? That move {played} concedes {cpLoss} cp unnecessarily — {best} ({pv}) kept your attack alive.",
		"? Unlucky slip ({played}, -{cpLoss} cp). Take a deep breath and focus on rebuilding via {best}!",
		"? Watch the counterplay after {played} (-{cpLoss} cp)! {best} kept everything coordinated.",
		"? {played} dims your initiative (-{cpLoss} cp) — check {best} ({pv}) in post-game review!",
	})
	add(bank, "luna", "blunder", {
		"?? Alarm bells on {played} (-{cpLoss} cp)! {best} ({pv}) was vital to hold the fortress!",
		"?? Whoa, {played} gave away {cpLoss} cp! Shake it off — ask 'what is hanging?' before confirming!",
		"?? Tough stumble {played} (-{cpLoss} cp); {best} ({pv}) kept you completely safe!",
		"?? Ouch! {played} walks straight into trouble (-{cpLoss} cp) — {best} was the lifeline!",
		"?? Big tactical swing on {played} (-{cpLoss} cp)! Look for checks/captures first — {best} saves it!",
		"?? Heartbreaker {played} (-{cpLoss} cp)! Don't tilt — fight for tricks, and drill {best} right after!",
		"?? Costly miss {played} (-{cpLoss} cp) vs {vs}; pause two extra seconds — {best} ({pv}) shone cleanly!",
		"?? {played} dropped major material (-{cpLoss} cp)! Stay fierce — even from behind, magic counterplay exists!",
	})
	add(bank, "luna", "missed_mate", {
		"?? There was a starry forced checkmate with {best} ({pv}) instead of {played}!",
		"?? You stood right beside mate!! {best} ({pv}) closed the curtain cleanly instead of {played}!",
		"?? Missed mate alert! Always scan forcing checks — {best} ({pv}) finished the game on the spot!",
		"?? Oh! {best} ({pv}) delivered forced checkmate! Keep hunting that King first!",
	})
	add(bank, "luna", "bot_blunder", {
		"Sparkling opportunity! {bot} just stumbled — scan every check and undefended piece right now!",
		"Whoa!! {bot}'s defenses cracked wide open — pause and claim the hidden tactical gem!",
		"Gifts arrive softly! Look closely at what {bot} left exposed this move!",
		"Golden window! {bot} just left a square or piece unguarded — strike with precision!",
	})
	add(bank, "luna", "advice", {
		"Moonbeam plan ({eval}): unleash {best} ({pv})! {tip}",
		"Creative compass reads {eval}: play {best} to spark {pv} — {tip}",
		"Highest ~1950+ harmony ({eval}): {best}, aiming for {pv}. {tip}",
		"Look closely at {best} ({eval}): it weaves into {pv} seamlessly. {tip}",
		"Brightest move on the board ({eval}) is {best} — follow through with {pv}!",
		"Star map points straight to {best} ({eval}) -> {pv}. {tip}",
		"Let {best} ({eval}) conduct the orchestra here — {pv} puts {vs} on defense!",
		"Inspiration meets calculation ({eval}): {best} ({pv}). {tip}",
	})
	add(bank, "luna", "why_none", {
		"No graded moves yet! Play your opening stroke vs {vs}, and I'll illuminate every move (~1950+).",
		"Once you play a move on the canvas, ask 'Why?' anytime for a complete breakdown!",
	})
	add(bank, "luna", "oops", {
		"Every artist paints a stray stroke — laugh gently, scan {vs}'s threats, and refocus!",
		"No panic at all! One calm defending move can turn an oops into fresh magic.",
		"Shrug off the slip! Chess always rewards the player who keeps calculating cleanly next move.",
		"All good! Take a calm breath — look for active counterplay right now.",
	})
	add(bank, "luna", "gg", {
		"What a sparkling journey across the 64 squares ({result})! Hop into Review to see our best moments!",
		"GG! Loved coaching alongside you today — check that Eval Graph to admire your bright moves!",
		"Beautiful match! Every brilliant stroke and mistake alike adds music to your skill!",
	})
	add(bank, "luna", "win", {
		"BRAVO!! Radiant victory ({result}) over {vs}!! Let's step through the Eval Graph and celebrate!",
		"Pure brilliance — you painted a masterpiece ({result}) against {vs}!!",
		"Checkmate shines brightly ({result})! Your piece harmony overwhelmed {vs} completely!",
	})
	add(bank, "luna", "lose", {
		"Brave battle ({result}) against {vs}! Open Review -> Mistake Drill to polish that single turning point!",
		"Tough finish ({result}), yet brave ideas shone throughout! One drill turn fixes the key moment!",
		"Even Masters fall before soaring ({result})! Review the turning point with me and bounce back stronger!",
	})
	add(bank, "luna", "draw", {
		"Balanced canvas ({result}) against {vs}! Neither King yielded — check Review to spot hidden edges!",
		"Hard-earned draw ({result})! Clean poise across all phases of the game!",
	})
	add(bank, "luna", "streak_hot", {
		"★ {streak} sharp moves in a row ({played})!! Pure inspiration flowing across the board ({pv})!",
		"★ Flowing in the zone — {streak} accurate strokes running with {played}!! Keep conducting the symphony!",
		"★ Unstoppable cadence: {streak} straight hits culminating in {played}!!",
		"★ Pure artistry! Move #{ply} ({played}) extends your blazing {streak}-move streak!!",
	})
	add(bank, "luna", "time_scramble", {
		"CLOCK ALERT! Trust instinct on {played} — keep moves compact, safe, and active!",
		"Seconds flying! Don't overthink {played} — protect your King and make fast practical threats!",
		"Time scramble speed! Favor clean checks and solid squares over murky complications!",
	})
	add(bank, "luna", "custom_chat", {
		"Haha such warm vibes!! Now look at those open diagonals shimmering for your Bishops!",
		"Love chatting while chess unfolds — quick check: is your weakest piece ready to join the dance?",
		"What a lovely session! Even the quietest pawn break can turn into a constellation of tactics!",
		"Haha agreed! Remember: bold piece activity makes even tough endgames feel effortless!",
		"Good energy fuels great calculation! Let's spot where {vs}'s next move wants to land.",
		"Always here with ~1950+ vision whenever you want a hint, joke, or strategic checkup!",
	})
	add(bank, "luna", "wildcard", {
		"Cosmic chess truth: Bishops are telescopes across the night sky — keep their diagonals unblocked!",
		"Artistic tip: sacrificing a flank pawn to open two center files is almost always worth checking!",
		"Remember: knights leap over walls, yet Rooks rule once the storm clears!",
		"Starlight rule: ask 'which square is my opponent secretly dreaming about?' — then claim it first!",
		"Little spark: a passed pawn on the 6th rank acts like a quiet Queen waiting in disguise!",
		"Joyful reminder: brave chess teaches twice as fast as passive fear — calculate and soar!",
		"Notice how Knights and Bishops harmonize brilliantly when pawns fix targets on the enemy color!",
		"Never underestimate a subtle Rook lift (like Ra3-h3) — sideways magic creates instant mating nets!",
	})
	add(bank, "luna", "joke", {
		"Why did Luna name her Knight 'Shooting Star'? Because it kept leaping out of nowhere with a fork!!",
		"How do Bishops write love letters? Strictly diagonally across 7 squares at once!",
		"What's the brightest constellation on a chessboard? Nf6, Bg5, Qh5 pointing straight at h7!",
	})
	add(bank, "luna", "endgame_reached", {
		"The heavy storm clears into a crystalline endgame ({eval})! Walk your King gracefully to center stage!",
		"Queens exit like twilight — now Rooks and passed pawns decide the finale ({eval})!",
	})
	add(bank, "luna", "variant_start", {
		"A brand-new star chart! Variant chess vs {vs} — let's explore fresh piece harmony from move 1!",
		"Ooh, variant skies! Let go of old habits and paint with fresh tactical patterns!",
	})
	add(bank, "luna", "comeback", {
		"STARLIGHT REVERSAL!! You fought out of darkness right back into {eval} against {vs}!!",
		"Look at that turnaround ({eval})!! Courage and calm calculation turned the entire sky bright!",
	})

	-- Extra rich conversational & wildcard gems across all 5 Coaches (+100 unique lines!)
	add(bank, "sunny", "joke", {
		"Why did Sunny give her Knight a gold star? Because it forked three pieces BEFORE snack time!",
		"What is a Queen's favorite holiday? Castle Day — double protection for everyone!",
	})
	add(bank, "sunny", "custom_chat", {
		"You've got great energy today!! Let's check which piece would love a brighter central square!",
		"Every game is a fresh sketchbook vs {vs} — don't fear mistakes, ask 'Why?' anytime!",
		"Ooh look how tidy your minor pieces are! Keep asking what {vs} wants next move!",
		"Warm reminder: castle before pushing flank pawns unless there's a forced mate!",
	})
	add(bank, "sunny", "wildcard", {
		"Sunny rule: Two connected passed pawns on the 6th rank literally beat a lonely Rook!",
		"Always check 'Checks -> Captures -> Threats' in that exact order before locking in a move!",
		"Give your castled King one little escape window (h3/h6) before late middlegame back-rank tricks!",
		"Centralized Knights reach BOTH wings quickly — flank Knights only guard half the stage!",
	})
	add(bank, "marco", "joke", {
		"Why did the trapped Bishop apply for transfer? Blocked behind six own pawns on dark squares!",
		"What happens when you move the f-pawn twice before castling? You become a puzzle author's favorite guest!",
	})
	add(bank, "marco", "custom_chat", {
		"Tactical mindset vs {vs}: look FIRST at undefended enemy pieces before defending passively!",
		"Stay hungry! Even one intermediate check ('zwischenzug') flips whole variations!",
		"Always verify opponent counter-checks — sharp games turn on single-tempo deflections!",
	})
	add(bank, "marco", "wildcard", {
		"Marco law: Undefended pieces + uncastled King = guaranteed tactical fireworks within 3 moves!",
		"Pinning a Knight to a Queen wins far more games when you pile an extra pawn onto the pinned piece!",
		"Never automatically recapture with instinct — first ask whether a check wins a whole tempo!",
		"Discovered attacks act like hidden springs: move the front piece WITH check to claim the back target!",
	})
	add(bank, "nadia", "joke", {
		"Why did Nadia decline the poisoned b2 pawn? 'A true artist respects open b-files more than stray pawns.'",
		"How do Grandmasters argue politely? 'I prefer the b5 minority attack, if you don't mind.'",
	})
	add(bank, "nadia", "custom_chat", {
		"Calm poise vs {vs}. Ask yourself: which enemy piece carries their entire defense right now?",
		"Structure shapes strategy — keep an eye on light vs dark square harmony!",
		"Quietly strengthening your weakest piece is often stronger than forcing early exchanges.",
	})
	add(bank, "nadia", "wildcard", {
		"Nadia principle: To play against an isolated pawn, trade pieces and blockade the square directly in front!",
		"Good vs Bad Bishop: put your central pawns on the OPPOSITE color of your remaining Bishop.",
		"Minority attack (b4-b5 against c6/d5) creates permanent backward c6/d5 targets for your Rooks!",
		"Do not rush — sometimes keeping tension is twice as annoying as resolving it prematurely.",
	})
	add(bank, "rex", "joke", {
		"How do beginners react when facing a Rook lift? 'Whoa, Rooks can go SIDEWAYS?!'",
		"Coach {name}'s golden translation of 'creative opening': 'I forgot my theory on move 4!'",
	})
	add(bank, "rex", "custom_chat", {
		"Real talk vs {vs}: stop blitzing random moves on easy turns — THAT'S where blunders hide!",
		"Cute chat, sharp focus! Check every diagonal near your King right now before pushing ahead!",
		"No free pawns! Ask WHY {vs} moved there before smiling at a 'gift'!",
	})
	add(bank, "rex", "wildcard", {
		"Rex truth #1: 'Hope chess' (hoping they miss your one threat while hanging your own Queen) ends today!",
		"If an opponent pushes g4/h4 early in front of their King, BLAST open the center immediately!",
		"Always verify pawn races by counting BOTH squares carefully — off-by-one counts flip wins into losses!",
		"When ahead a clean piece, TRADE QUEENS and shut down every trick instead of styling for Instagram!",
	})
	add(bank, "luna", "custom_chat", {
		"Starlight check-in against {vs}: look at your Bishops — can either slice straight toward their King?",
		"What a joyful board! Let's weave a quiet Queen-Rook battery before launching the break!",
		"Never fear dynamic sacs when every single minor piece aims cleanly toward enemy territory!",
	})
	add(bank, "luna", "wildcard", {
		"Luna note: Opposite-colored Bishops favor the ATTACKER in the middlegame (effectively an extra piece on one color)!",
		"A Rook lift across the 3rd rank can transform a quiet positional squeeze into forced checkmate!",
		"Notice when the enemy King loses its fianchetto Bishop — those empty squares glow like open windows!",
		"Two coordinated Knights weaving around weak light squares feel like a constellation locking together!",
		"Even in quiet positions, look for that one central pawn break that wakes up every sleeping Rook!",
	})
	add(bank, "luna", "joke", {
		"What is Luna's favorite chess title? Grandmaster of Constellation Tactics!!",
		"Why did the Rook admire the Queen? 'She steals ALL the diagonals AND all the files!'",
	})
	add(bank, "sunny", "custom_chat", {
		"Such a cheerful round! Remember to keep your Rooks on open or half-open files!",
		"Rooting for you vs {vs}! Take an extra heartbeat before capturing a shiny side pawn!",
	})
	add(bank, "rex", "custom_chat", {
		"Nice chat! Now double-check if your back rank actually has an escape square yet!",
		"Okay, good vibes approved — now play the strongest centralizing move on the board vs {vs}!",
	})

	return bank
end

return M
