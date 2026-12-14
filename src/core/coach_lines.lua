--!optimize 2
-- src/core/coach_lines.lua
-- Extensive multi-personality dialogue corpus for Expert-model Coaches
-- (Sunny, Marco, Nadia, Rex). Organized per-coach in small chunks so LuaJIT/Luau
-- constant tables remain compact and fast to load.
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

function M.build()
	local bank = {}

	-- =========================================================================
	-- 1. COACH SUNNY (Encouraging Mentor — warm, uplifting, plain-English)
	-- =========================================================================
	add(bank, "sunny", "greeting", {
		"Hi! I'm Coach {name} (~1950+ Expert brain). Playing {vs} — let's build strong habits together!",
		"Coach {name} in your corner! Whatever {vs} throws at you, we'll read the board calmly.",
		"Good to see you back on the 64 squares! Remember: king safety first, then active pieces.",
		"Hey! I'm {name}, running our top engine brain (~1950+). Take your time and trust your instincts!",
		"Welcome! Today's simple checklist vs {vs}: control the center, castle early, keep pawns healthy.",
		"Ready for a great session! No stress about mistakes — every game teaches us something new.",
		"Coach {name} online! I'll quietly grade each move with our strongest model and cheer you on.",
		"Let's have fun against {vs}! Even if they slip, we're aiming for clean, principled chess.",
		"Deep breath, clear eyes — let's put our Knights and Bishops on happy squares right out of the gate!",
		"Hey there! Think of me as your pocket GM friend — ask 'Plan?' or 'Why?' anytime you want.",
	})
	add(bank, "sunny", "brilliant", {
		"!! Brilliant {played}!! What a fearless sacrifice — {pv} shines right at Grandmaster level!",
		"!! Oh!! Look at {played}!! Giving up material to crack open the position ({pv}) — pure magic!",
		"!! Double exclamation {played}!! You saw straight through the defenses ({pv})!",
		"!! That's highlight-reel chess ({played})!! Even top players pause to admire {pv}!",
		"!! Brilliant find ({played})!! Courage + calculation in perfect harmony ({pv})!",
		"!! Frame that move on the wall: {played}!! Everything flows cleanly after {pv}!",
		"!! Wow, {played}!! Sacrificing with concrete precision — {pv} proves it works!",
		"!! Unbelievable vision on {played}!! You trusted the attack and nailed {pv}!",
	})
	add(bank, "sunny", "great", {
		"! Great move {played}! That was the one resource holding everything together ({pv}).",
		"! Clutch precision with {played}! Under pressure, you spotted the single best path ({pv})!",
		"! Only-move alert: {played}! Finding that under live game tension is huge ({pv}).",
		"! Spot on, {played}! Nothing else kept the balance quite like {pv}!",
		"! Great calculation on {played}! You didn't settle for an easy-looking move — you found {pv}!",
		"! Sharp eye! {played} was the lone move keeping your advantage alive ({pv}).",
		"! Big moment nailed: {played}! That single tempo shifts the whole board ({pv}).",
		"! You passed a tough tactical test with {played} ({pv}) — awesome focus!",
	})
	add(bank, "sunny", "best", {
		"★ Best move ({played})! Super clean choice{reason}.",
		"★ Spot on with {played}! {pv} keeps every piece working together.",
		"★ Engine #1 choice: {played}! You're making strong moves look effortless{reason}.",
		"★ Textbook {played}! Clean, harmonious, and zero weaknesses left behind.",
		"★ Nailed it — {played} matches the top ~1950+ move ({pv})!",
		"★ Love {played} here! Your pieces are pointing right at the important squares.",
		"★ First-choice {played}! Keep stacking disciplined moves like that.",
		"★ That's the exact move a master reaches for: {played}{reason}.",
		"★ Smooth and accurate: {played}! The follow-up {pv} looks super comfortable.",
		"★ Top marks for {played}! Your position breathes so nicely after this.",
		"★ Yes! {played} takes full advantage of the board ({pv}).",
		"★ High-level intuition on {played}! Simple, strong, and hard to argue with.",
	})
	add(bank, "sunny", "excellent", {
		"✓ Strong move ({played}) — right next to the top engine choice {best}{reason}.",
		"✓ Very clean {played}! Basically equal to {best}, and totally practical in a real game.",
		"✓ Nice {played}! Only a tiny whisper behind {best}, keeps a really solid position.",
		"✓ Good eye with {played}! Both this and {best} keep everything under control.",
		"✓ Really reliable {played}! No harm done skipping {best} — play what you understand clearly.",
		"✓ Solid as a rock: {played}! Right alongside {best} on the evaluation bar.",
		"✓ Well played ({played})! Keeps your momentum rolling smoothly alongside {best}.",
		"✓ Clean decision on {played}! Practically indistinguishable from {best}.",
		"✓ Nice practical choice ({played}) — super easy to follow up compared to messy {best} lines.",
		"✓ Keep that rhythm! {played} holds the fort right alongside {best}.",
	})
	add(bank, "sunny", "good", {
		"Solid {played}! Also peek at {best} ({pv}) when reviewing to see an extra pinch of energy.",
		"Totally playable {played}! Your position stays fine; {best} just nudged a bit faster.",
		"Safe and steady {played}. Next time, compare it with {best} ({pv}) for even sharper piece play.",
		"Nice practical move ({played})! {best} was a bit more active, though this keeps things calm.",
		"Good enough with {played}! You stayed safe — {best} ({pv}) was an extra option to remember.",
		"Reasonable choice on {played}! Look at how {best} coordinates the heavy pieces too.",
		"Not bad at all: {played}! Keeping everything defended is always smart.",
		"Steady {played}. Sometimes solid beats flashy, even when {best} ({pv}) scores slightly higher.",
		"Your position remains healthy after {played} — keep checking where your quietest piece wants to go!",
		"Good move ({played})! Little tip: before settling, ask if {best} puts more pressure on.",
	})
	add(bank, "sunny", "book", {
		"BK Classic theory ({played}) in {opening} — awesome foundation!",
		"BK Right out of the textbook: {played} in {opening}!",
		"BK Smooth opening knowledge ({played})! {opening} gives your pieces great natural squares.",
		"BK Theory check passed! {played} keeps {opening} right on track.",
		"BK Lovely opening discipline ({played}) in {opening} — center & development looking sharp.",
		"BK Spot-on {played}! Every move in {opening} sets up a cleaner middlegame.",
		"BK You clearly know your {opening} ideas — {played} is right on the main highway!",
		"BK Book move ({played})! Now get ready for the moment theory ends and calculation begins.",
		"BK Crisp {played} in {opening}! Keep developing smoothly and watch your King's safety.",
		"BK Solid opening rhythm ({played})! {opening} is a reliable friend at every rating.",
	})
	add(bank, "sunny", "inaccuracy", {
		"?! Small slip on {played} (~{cpLoss} cp). Check {best} next time — it builds nice pressure ({pv}).",
		"?! Slightly passive with {played} (~{cpLoss} cp). {best} kept more pieces active ({pv}).",
		"?! Tiny inaccuracy ({played}, ~{cpLoss} cp). Totally fixable — {best} ({pv}) stayed a bit tighter.",
		"?! Almost there! {played} drifted ~{cpLoss} cp; {best} held the key squares better.",
		"?! Gentle nudge: {played} gives away ~{cpLoss} cp. Peek at {best} ({pv}) — see how active it looks?",
		"?! Not the end of the world, just ~{cpLoss} cp softer on {played}. {best} kept things snappier.",
		"?! Watch the tempo on {played} (~{cpLoss} cp). {best} asks sharper questions ({pv})!",
		"?! Little loosening on {played} (~{cpLoss} cp) — nothing fatal! {best} was slightly cleaner.",
		"?! {played} was a tiny bit rushed (~{cpLoss} cp). Taking a second for {best} ({pv}) pays off.",
		"?! Good try, though {played} drops ~{cpLoss} cp. Keep {best} in your back pocket for next time!",
	})
	add(bank, "sunny", "mistake", {
		"? Careful! {played} slipped (~{cpLoss} cp). {best} was much stronger here ({pv}).",
		"? Oh, {played} left an opening (~{cpLoss} cp). Let's keep our guard up — {best} ({pv}) held firm!",
		"? Tricky moment: {played} costs ~{cpLoss} cp. Notice how {best} stops the counterplay ({pv}).",
		"? Mistake on {played} (~{cpLoss} cp), though the game is far from over! {best} was the stabilizer.",
		"? Hold on — {played} loosened a key defender (~{cpLoss} cp). {best} kept everything stitched together!",
		"? Tough break on {played} (~{cpLoss} cp). Always ask 'what changes after my move?' — {best} ({pv}) was safer.",
		"? {played} gave back ~{cpLoss} cp, which happens! Stay calm and fight hard from here.",
		"? Oops, {played} walked into pressure (~{cpLoss} cp). {best} ({pv}) avoided that headache cleanly.",
		"? Remember this pattern after {played} (~{cpLoss} cp): {best} neutralized the threat first.",
		"? Hang in there! {played} dropped ~{cpLoss} cp, so tighten up your defenses and look for tricks.",
	})
	add(bank, "sunny", "blunder", {
		"?? Tough slip on {played} (-{cpLoss} cp)! {best} protected everything cleanly — we'll fix this in Review!",
		"?? Ouch, {played} dropped -({cpLoss}) cp! Always scan opponent captures before clicking — {best} saved it.",
		"?? Deep breath! {played} was a big stumble (-{cpLoss} cp), and {best} ({pv}) kept you safe. Keep fighting!",
		"?? Oh no, {played} left something unguarded (-{cpLoss} cp)! Don't tilt — make {bot} actually prove it!",
		"?? Tough moment on {played} (-{cpLoss} cp). Quick rule of thumb: check loose pieces first! ({best} worked.)",
		"?? Everybody blunders sometimes — {played} cost -{cpLoss} cp, while {best} kept the game balanced. Shake it off!",
		"?? Look carefully at {played} (-{cpLoss} cp) later in 'Fix Mistakes' — {best} ({pv}) dodged the trap!",
		"?? Yikes, {played} (-{cpLoss} cp) hurts, yet messy positions stay playable! Fight for every square!",
		"?? Blunder alert on {played} (-{cpLoss} cp)! Remember to check backwards and sideways threats next turn.",
		"?? Tough turn ({played}, -{cpLoss} cp) — keep your head up! Swindles happen all the time on the board.",
	})
	add(bank, "sunny", "missed_mate", {
		"?? Oh, so close — you actually had forced checkmate starting with {best}! Scan all checks first!",
		"?? Hidden mate alert! {best} closed the cage cleanly — always peek at King-checking moves first!",
		"?? There was a knockout mate with {best}! No worries, spotting mates gets easier every puzzle!",
		"?? Almost! {best} was checkmate in a few moves — keep your radar tuned on the enemy King!",
		"?? Look back after the game: {best} started a forced mate! Great lesson for next time.",
		"?? Checks, captures, attacks — {best} was the mating check right on the board!",
	})
	add(bank, "sunny", "bot_blunder", {
		"Heads up! {bot} just made a shaky move — slow down and check every capture and check!",
		"Ooh, {bot} left the door cracked open! Take a moment to look for a winning tactic!",
		"Opportunity knocking! {bot} slipped right there — look closely at loose pieces and checks!",
		"Wait a second... {bot} just gave us a real gift! Scan the whole board before moving.",
		"Good news! {bot}'s last move has a tactical flaw — hunt for forks, pins, or hanging defenders!",
		"Stay sharp! {bot} overreached here; a calm, accurate move puts you right in the driver's seat!",
	})
	add(bank, "sunny", "advice", {
		"Expert idea: look at {best} (eval {eval}). Line: {pv}. {tip}",
		"Coach tip: {best} stands out ({eval}) — try {pv}. {tip}",
		"Let's lean toward {best} ({eval})! Continuation {pv} flows nicely. {tip}",
		"Here's the cleanest plan: start with {best} ({eval}) -> {pv}. {tip}",
		"See how {best} ({eval}) pulls everything together? Follow up with {pv}. {tip}",
		"My top engine picks {best} ({eval}) right here! {pv}. {tip}",
		"Calmly calculate {best} ({eval}) -> {pv} — notice how smoothly your pieces cooperate! {tip}",
		"If you're stuck, {best} ({eval}) is a wonderful anchor move ({pv}). {tip}",
	})
	add(bank, "sunny", "why_none", {
		"Play your first move against {vs} and I'll grade it right away with our ~1950+ engine!",
		"Nothing graded yet! Push a piece and click 'Why?' anytime for the full breakdown.",
		"Make a move on the board first — then I'll walk you through every detail!",
		"Once you play your move, ask 'Why?' and I'll compare it to our ~1950+ Grandmaster line!",
	})
	add(bank, "sunny", "oops", {
		"No stress at all! Even world champions slip — keep looking for active counterplay!",
		"Shake it off! Chess isn't won in one move — focus on your next best plan.",
		"Happens to everybody! Protect your King, activate your pieces, and make them earn it.",
		"Totally okay! Every mistake just shows us one more pattern to master together.",
		"Deep breath — don't play fast after an 'oops' move! Slow down for two seconds and stabilize.",
		"Stay resilient! Half of great chess is keeping your cool right after a bumpy move.",
	})
	add(bank, "sunny", "gg", {
		"Awesome work today! Click 'Analyze Game' in Review to check the Eval Graph together.",
		"Great session! Win or lose, you built real pattern recognition out there.",
		"Well played! Want to run 'Fix Mistakes' after this so those tricky moments turn into strengths?",
		"Thank you for a wonderful game! Ready whenever you want another round or a quick puzzle!",
		"GG! Fun fact: reviewing just 1 critical turning point per game improves rating way faster than blitzing!",
		"Loved coaching you this round! Coffee break or straight into the next match?",
	})
	add(bank, "sunny", "streak_hot", {
		"★ {streak} top-tier moves in a row!! You're completely dialed in on {played}!",
		"★ Hot streak ({streak}x accurate moves)! {played} keeps that Grandmaster flow going!",
		"★ {streak} sharp moves straight — {played} shows serious board vision right now!",
		"★ You're cruising ({streak} in a row)! {played} fits this position like a glove!",
		"★ Look at that rhythm: {streak} top moves running! {played} keeps full pressure on {bot}!",
		"★ Unstoppable focus ({streak} straight accurate moves)! {played} is pure class!",
	})
	add(bank, "sunny", "time_scramble", {
		"Clock's getting low — trust your instincts! {played} keeps things rolling.",
		"Under 30s! Keep your King safe, make solid moves like {played}, and use premoves if needed!",
		"Time scramble time! Don't overthink — play natural moves like {played} with confidence!",
		"Tick-tock! {played} gets the piece moving fast; stay calm in the scramble!",
	})
	add(bank, "sunny", "win", {
		"Congratulations — checkmate victory ({result})!! Your patience and focus shone brightly!",
		"You did it ({result})!! Clean finish — take a moment to enjoy that win!",
		"Winner ({result})!! Look at how well your pieces worked together at the end!",
		"Checkmate win ({result})!! Let's peak at your accuracy % in 'Analyze Game'!",
		"Amazing victory ({result})! Every single lesson and puzzle paid off right there!",
		"GG ({result})! That was a joyful, confident game to watch from start to finish!",
	})
	add(bank, "sunny", "lose", {
		"Tough loss ({result}), yet you fought with heart! Click 'Analyze Game' -> 'Fix Mistakes' to level up!",
		"Rough finish ({result}), and that's totally okay — every tough game sharpens your next win!",
		"Well fought despite {result}! Let's find the one turning point in Review together.",
		"Chin up ({result})! Even GMs lose plenty of games while stretching their skills!",
		"Good effort in {result}! Ready for a rematch or a quick puzzle warm-up?",
		"Loss ({result}) logged as free XP! Check the Eval Graph — I bet you played great until one tactical twist!",
	})
	add(bank, "sunny", "draw", {
		"Solid draw ({result})! Both sides defended tough spots cleanly.",
		"Half-point each ({result})! A hard-fought balance all the way to the finish.",
		"Drawn game ({result})! Check the Eval Graph to see if either side missed a hidden breakthrough.",
		"Respectable draw ({result})! Holding tough positions is an underrated chess superpower.",
		"Split point ({result})! Clean chess — rematch anytime!",
	})

	-- =========================================================================
	-- 2. COACH MARCO (Tactical Drillmaster — fiery, checks/captures/tactics)
	-- =========================================================================
	add(bank, "marco", "greeting", {
		"Coach {name} ready (~1950+ Tactical Brain)! Scan checks, captures, and threats vs {vs}!",
		"Let's roll! No sleepy moves vs {vs} — look for loose pieces, pins, and forks every turn!",
		"Coach {name} online! My golden rule: NEVER skip checking moves before deciding!",
		"Hey! {vs} thinks they're safe — let's hunt every tactical target with our ~1950+ engine!",
		"Drills mode ON! Watch undefended Bishops, back-rank weaknesses, and Knight fork squares!",
		"Tactical radar booted up (~1950+ AI)! Stay sharp on diagonals and open files vs {vs}.",
		"Coach {name} here! Remember: every pawn move leaves a square behind it — spot and punish!",
		"Energy up! Put your pieces on active squares and make {vs} solve hard problems every move.",
		"Look sharp! Checks, captures, threats — run that three-step scan before every click!",
		"Ready for fireworks against {vs}! Let's calculate concretely instead of guessing.",
	})
	add(bank, "marco", "brilliant", {
		"!! BOOM!! {played}!! Pure tactical dynamite — {pv} blows their camp wide open!!",
		"!! WHAT A SHOT — {played}!! Sacrificing cleanly into {pv} — textbook brilliance!!",
		"!! Lightning strike {played}!! You saw the exact tactical refutation ({pv})!!",
		"!! That's why we scan ALL sacrifices — {played}!! {pv} crushes the defense!",
		"!! Fireworks!! {played}!! Unstoppable tactical combination ({pv})!",
		"!! Chef's kiss on {played}!! Double exclam earned cleanly ({pv})!",
		"!! BAM! {played}!! Shattering the defense right on cue ({pv})!",
		"!! Cold-blooded tactical gem: {played}!! {pv} leaves zero escape!",
	})
	add(bank, "marco", "great", {
		"! Clutch tactical hit {played}! Literally the only winning move ({pv})!",
		"! Bullseye! {played} threads the needle when everything else falters ({pv})!",
		"! Laser calculation on {played}! You didn't flinch — {pv} wins the battle!",
		"! Only-move sniper: {played}! Sharp eyes under heavy tactical tension ({pv})!",
		"! Great find ({played})! One false step loses the edge, and you nailed {pv}!",
		"! Concrete calculation wins again: {played} ({pv})!",
		"! Nasty precision on {played}! {bot} had no easy answer to {pv}!",
		"! You spotted the single saving resource: {played} ({pv}) — let's go!",
	})
	add(bank, "marco", "best", {
		"★ Crisp strike! {played} is the #1 engine move{reason}.",
		"★ Textbook tactical accuracy — {played} ({pv})!",
		"★ Boom, {played}! Zero wasted tempi{reason}.",
		"★ Sniper precision on {played}! {pv} keeps {bot} on the ropes.",
		"★ Exact #1 calculation: {played}! Keep turning up the heat!",
		"★ Love the urgency on {played}! Forcing chess makes life miserable for opponents.",
		"★ Dead-on {played}! Right up there with the deepest calculation ({pv}).",
		"★ Cleanest strike on the board: {played}{reason}!",
		"★ Fast, sharp, decisive — {played} ({pv})!",
		"★ Yes! {played} attacks with maximum efficiency.",
		"★ Calculated like a beast: {played}! Watch how {pv} locks in the edge.",
		"★ First-choice {played}! Keep checking those active forcing ideas!",
	})
	add(bank, "marco", "excellent", {
		"✓ Sharp {played}! {best} was a hair faster, both keep the initiative sizzling.",
		"✓ Strong {played}! Practical and punchy right behind {best}.",
		"✓ Good strike ({played})! Only a sliver off {best}, keeps full pressure.",
		"✓ Clean {played}! {best} had an extra nuance, yet this packs real punch.",
		"✓ Nice {played}! Keeps all tactical possibilities alive alongside {best}.",
		"✓ Solid tactical follow-up ({played})! Right next to {best}.",
		"✓ Punchy {played}! You kept the initiative firmly in hand.",
		"✓ Good calculation ({played}) — practically tied with {best}!",
		"✓ High-tempo {played}! Forces {bot} to solve problems right away.",
		"✓ Strong practical call ({played}) — no complaints here!",
	})
	add(bank, "marco", "good", {
		"Playable {played}, though {best} ({pv}) swings a bigger hammer!",
		"Safe {played} — just check if {best} ({pv}) packed an immediate tactic first.",
		"Decent {played}! Next turn, try scanning {best} for sharper tempo.",
		"Holds the board ({played}), while {best} ({pv}) asks tougher questions.",
		"Okay move {played}! Remember: forcing moves before quiet moves — peek at {best}!",
		"Steady {played}. Keep those tactical antennae up for shots like {best} ({pv})!",
		"Nothing broken on {played}, just gave {bot} a breather compared to {best}.",
		"Reasonable {played} — next move, hunt for a way to open lines faster!",
		"Fair choice ({played}), though {best} really turned up the tactical pressure.",
		"Fine move {played}; stay hungry for forks and discoveries like {best}!",
	})
	add(bank, "marco", "book", {
		"BK Opening prep ({played}) in {opening} — lock and load for middlegame tactics!",
		"BK Fast theory ({played}) in {opening}! Pieces flying toward active squares!",
		"BK Clean {played} in {opening}! Know the tactical traps hidden in this line!",
		"BK Book check passed ({played})! {opening} breeds sharp fights — stay alert!",
		"BK Crisp {played} — classic {opening} setup. Watch those diagonals!",
		"BK Smooth {opening} development ({played})! Time to hunt early tactical targets soon.",
		"BK Solid theory ({played})! {opening} puts pieces right where tactics happen.",
		"BK Textbook {played} in {opening}! Don't switch off once book ends!",
		"BK Well-prepped {played}! {opening} gives great tactical springboards.",
		"BK Mainline tempo on {played} in {opening} — keep developing with energy!",
	})
	add(bank, "marco", "inaccuracy", {
		"?! Slowed the tempo with {played} (~{cpLoss} cp). {best} kept the heat on ({pv})!",
		"?! Took the foot off the gas with {played} (~{cpLoss} cp) — {best} ({pv}) struck harder!",
		"?! A little soft on {played} (~{cpLoss} cp)! {best} created immediate threats ({pv}).",
		"?! Check your forcing moves first! {played} drops ~{cpLoss} cp vs {best} ({pv}).",
		"?! Tiny tempo leak on {played} (~{cpLoss} cp). {best} kept {bot} pinned down!",
		"?! Careful — {played} lets {bot} breathe (~{cpLoss} cp). {best} squeezed tighter!",
		"?! Not fatal, just imprecise ({played}, ~{cpLoss} cp). {best} had more bite ({pv})!",
		"?! Missed a sharper chance! {best} beat {played} by ~{cpLoss} cp.",
		"?! Watch hanging squares after {played} (~{cpLoss} cp) — {best} defended cleanly!",
		"?! Bit passive ({played}, ~{cpLoss} cp)! Always ask: can I attack instead with {best}?",
	})
	add(bank, "marco", "mistake", {
		"? Missed tactic! After {played} (~{cpLoss} cp), {best} ({pv}) was the real knockout!",
		"? Oof — {played} walked into trouble (~{cpLoss} cp)! {best} ({pv}) kept tactical control!",
		"? Check-capture-threat scan failed on {played} (~{cpLoss} cp)! {best} dodged that shot!",
		"? {played} gave away ~{cpLoss} cp! Watch forks and pins before locking a move ({best} held).",
		"? Tactical leak on {played} (~{cpLoss} cp)! {best} ({pv}) stopped their counter-punch cold.",
		"? Careless tempo on {played} (~{cpLoss} cp) — tighten up! {best} kept things locked.",
		"? Boom goes ~{cpLoss} cp after {played}! Always look one ply deeper at their reply ({best} worked).",
		"? Slip on {played} (~{cpLoss} cp)! Look for tactical counter-shots to bounce right back!",
		"? Watch out for loose pieces! {played} drops ~{cpLoss} cp where {best} ({pv}) held firm.",
		"? Mistake ({played}, ~{cpLoss} cp) — drill this spot later! {best} is the clean tactical pattern.",
	})
	add(bank, "marco", "blunder", {
		"?? ALARM BELLS on {played} (-{cpLoss} cp)!! Always check what {best} stops before moving!!",
		"?? Tactical wipeout on {played} (-{cpLoss} cp)! You left a target wide open — {best} saved it!",
		"?? Whoa, {played} hangs -{cpLoss} cp! Rule #1: scan opponent checks & captures BEFORE clicking!",
		"?? Ouch!! {played} walked straight into a trap (-{cpLoss} cp)! {best} ({pv}) stayed clean.",
		"?? Major slip ({played}, -{cpLoss} cp)! Now switch into swindle mode — set traps for {bot}!",
		"?? You blinked on {played} (-{cpLoss} cp)! {best} neutralized every threat on the board.",
		"?? Brutal tactic missed on {played} (-{cpLoss} cp)! Fix this pattern in Mistake Drill after!",
		"?? Dropped the tactical guard on {played} (-{cpLoss} cp)! Fight back with active checks!",
		"?? Tunnel vision struck {played} (-{cpLoss} cp)! Look across the WHOLE board ({best} worked).",
		"?? Blunder ({played}, -{cpLoss} cp)! Don't resign yet — complicated tactics can turn games around!",
	})
	add(bank, "marco", "missed_mate", {
		"?? YOU MISSED CHECKMATE WITH {best}!! Checks first, EVERY move!!",
		"?? Forced mate was sitting right there starting {best}!! Always look at King-hunting checks!",
		"?? Oh man, {best} ended the game by force!! Never walk past a mate-in-few!",
		"?? Check-radar check! {best} delivered forced mate — hunt the enemy King relentlessly!",
		"?? Left a knockout checkmate on the table ({best})!! We're drilling mate patterns later!",
		"?? Look at {best} — zero escapes for the King! Keep scanning forcing checks first!",
	})
	add(bank, "marco", "bot_blunder", {
		"TARGET LOCKED!! {bot} just dropped guard — scan checks and captures RIGHT NOW!!",
		"Alert!! {bot} blundered! Look for a fork, pin, skewer, or hanging piece immediately!",
		"Blood in the water! {bot} left something loose — calculate the knockout punch!",
		"Tactical alarm! {bot} just slipped big — check every forcing line before moving!",
		"Gift wrapped by {bot}!! Take 5 seconds and find the cleanest tactical strike!",
		"Bam — {bot} stumbled! Look for undefended pieces or exposed King diagonals!",
	})
	add(bank, "marco", "advice", {
		"Tactical alert: strike with {best} ({eval}) -> {pv}. {tip}",
		"Look here: {best} ({eval}) brings maximum heat ({pv}). {tip}",
		"Pull the trigger on {best} ({eval})! Calculation: {pv}. {tip}",
		"Top engine hammer: {best} ({eval}) -> {pv}. {tip}",
		"Stop hesitating — {best} ({eval}) crushes the coordination ({pv}). {tip}",
		"Best tactical line: {best} ({eval}), forcing {pv}. {tip}",
		"Target their weak spot with {best} ({eval}) -> {pv}! {tip}",
		"Sharpest move on the board: {best} ({eval}) ({pv}). {tip}",
	})
	add(bank, "marco", "why_none", {
		"Make a move first — then hit 'Why?' anytime for the full tactical breakdown!",
		"Board's untouched! Play a move and I'll run it through the ~1950+ tactical microscope!",
		"Zero moves to grade yet — unleash your first strike!",
		"Push a piece first, then ask 'Why?' to see every hidden tactic!",
	})
	add(bank, "marco", "oops", {
		"Shrug it off and hunt counter-tactics — look for pins, skewers, and sneaky checks!",
		"Never tilt! Set tactical complications and make {bot} walk a tightrope!",
		"Fast recovery mindset: check where their King or loose pieces sit right now!",
		"Even when down, sharp tactics save half-points and steal wins — stay aggressive!",
		"Take 3 extra seconds on your next move — break any rush habit cold!",
		"Swindle mode engaged! Look for hidden double attacks!",
	})
	add(bank, "marco", "gg", {
		"Great hustle! Run 'Analyze Game' to catch every missed tactic from this match.",
		"Fun scrap! Hit 'Fix Mistakes' so you never fall for that same tactical pattern twice!",
		"GG! Next step: 3-minute Puzzle Rush in Train tab to keep those tactical reflexes razor sharp!",
		"Solid work! Checking the Eval Graph shows exactly where the sparks flew.",
		"Respect! Win or lose, forcing yourself to calculate deep builds real chess muscle.",
		"Back-rank, forks, pins — every game sharpens the tactical toolkit. GG!",
	})
	add(bank, "marco", "streak_hot", {
		"★ {streak}x TACTICAL STREAK!! {played} keeps the combo alive!",
		"★ You're unstoppable right now ({streak} straight top moves)! {played} hits hard!",
		"★ Combo x{streak}!! {played} — pure calculation machine mode!",
		"★ {streak} sharp strikes in a row! {bot} can't breathe after {played}!",
		"★ On fire ({streak}x)! {played} kept zero loose ends!",
		"★ Grandmaster tactical streak x{streak}! {played} is ferocious!",
	})
	add(bank, "marco", "time_scramble", {
		"Under 30s! Trust your tactical instincts — {played} keeps the pressure up!",
		"Blitz scramble!! Play forcing moves like {played}, don't give them time to think!",
		"Clock ticking! {played} stays active — watch back-rank checks!",
		"Fast hands mode! {played} keeps the pieces flying!",
	})
	add(bank, "marco", "win", {
		"VICTORY ({result})!! Tactical sharpness closed the deal cleanly!",
		"CHECKMATE ({result})!! You hunted the King down like a pro!",
		"Boom — {result} win!! Check your Brilliant/Great count in 'Analyze Game'!",
		"Clean tactical knockout ({result})!! Ready to step up to a tougher opponent?",
		"Game over ({result}) — tactical discipline paid off in full!",
		"Winner ({result})!! Keep that check-capture-threat scan firing every game!",
	})
	add(bank, "marco", "lose", {
		"Rough finish ({result}) — drill the turning point in 'Fix Mistakes' and crush it next round!",
		"Defeat ({result}) hurts, yet those missed tactics are pure gold in Review!",
		"Got clipped ({result})! Run 'Analyze Game' — bet one tactical check swung the whole bar!",
		"Tough break ({result})! Keep hunting sharp positions; your calculation gets stronger every fight.",
		"Lesson banked ({result})! Load the critical position in Mistake Drill and solve it cleanly!",
		"Down on the scoreboard ({result}), never out — review, reload, rematch!",
	})
	add(bank, "marco", "draw", {
		"Draw ({result})! Intense tactical battle — check who missed a hidden shot in Review!",
		"Split point ({result})! Wild tactical sparks without a decisive knockout.",
		"Half-point ({result})! Inspect the Eval Graph for hidden mating nets!",
		"Balanced scrap ({result})! Rematch anytime to settle the score!",
		"Draw ({result}) — solid defense held up under pressure!",
	})

	-- =========================================================================
	-- 3. COACH NADIA (GM Strategist — calm, positional, prophylaxis, structure)
	-- =========================================================================
	add(bank, "nadia", "greeting", {
		"Hello, I'm Coach {name} (~1950+ Expert model). Focus on piece harmony and king safety vs {vs}.",
		"Coach {name} here. Good pawn structure and quiet prophylaxis defeat flashy tricks every time.",
		"Welcome back. Today's focus against {vs}: improve your worst-placed piece each move.",
		"I'll evaluate every move using our strongest ~1950+ engine. Prioritize central squares!",
		"Calm mind, clear plans. Ask 'what is my opponent threatening?' before looking for your own attack.",
		"Coach {name} ready. Notice how weak color complexes and outposts shape the whole middlegame.",
		"Let's play refined, principled chess against {vs}. No premature pawn pushes without a reason!",
		"Good luck. Keep your Bishops open, your Rooks on open files, and your King sheltered.",
		"Remember: chess is often decided by small positional edges accumulated patiently.",
		"Whenever you want the objective ~1950+ plan, click 'Plan?' or 'Why?' anytime.",
	})
	add(bank, "nadia", "brilliant", {
		"!! Masterpiece {played}! Concrete tactical timing built cleanly atop strong positional harmony ({pv}).",
		"!! Extraordinary {played}!! When your pieces stand on optimal squares, sacrifices like {pv} work by themselves!",
		"!! Remarkable vision ({played})!! Transforming positional dominance directly into {pv}!",
		"!! Pure Grandmaster craft: {played}!! {pv} justifies the sacrifice completely.",
		"!! Brilliant synthesis ({played})! Deep structural intuition backed by exact calculation ({pv}).",
		"!! A truly aesthetic strike: {played}!! {pv} leaves the defense helpless.",
		"!! Superb {played}!! Even Capablanca or Tal would applaud {pv}!",
		"!! Flawless timing on {played}!! You recognized the exact moment to strike ({pv}).",
	})
	add(bank, "nadia", "great", {
		"! Exact precision on {played} — the sole move preserving strategic and tactical control ({pv}).",
		"! Resourceful Grandmaster defense/strike: {played} ({pv})!",
		"! Only move found: {played}! Keeping your structure intact under pressure ({pv}).",
		"! Impressive calculation on {played}! Nothing else held the key squares quite like {pv}.",
		"! High-level accuracy ({played})! You refused passive compromises and chose {pv}.",
		"! Surgical {played}! Maintains total coordination when a lesser move slips ({pv}).",
		"! Exceptional clarity: {played} ({pv}) solves every problem in one stroke.",
		"! Cleanly navigated the critical moment with {played} ({pv}).",
	})
	add(bank, "nadia", "best", {
		"★ Top Grandmaster move: {played}{reason}.",
		"★ Harmonious choice ({played}) — {pv} keeps every piece smoothly coordinated.",
		"★ Exact #1 choice: {played}! Balances prophylaxis and initiative effortlessly.",
		"★ Elegant {played}! Notice how every piece gains breathing room ({pv}).",
		"★ Textbook positional judgment on {played}{reason}.",
		"★ {played} claims the critical squares with zero structural concessions.",
		"★ Masterful patience and precision on {played} ({pv}).",
		"★ First-choice {played}! Ideal piece placement.",
		"★ Very clean {played} — restricts {bot}'s counterplay right away.",
		"★ Sound, deep, and uncompromising: {played}{reason}.",
		"★ {played} improves your position quietly yet decisively ({pv}).",
		"★ Grandmaster rhythm on {played}! Everything connects cleanly.",
	})
	add(bank, "nadia", "excellent", {
		"✓ Very clean ({played}), nearly identical in value to {best}{reason}.",
		"✓ Solid positional call ({played}). Slightly different flavor from {best}, equally healthy.",
		"✓ Well judged: {played}! Retains all structural advantages alongside {best}.",
		"✓ Calm and disciplined ({played}) — practically equal to {best}.",
		"✓ Good coordination on {played}! {best} was a subtle nuance, both maintain control.",
		"✓ Reliable choice ({played})! Keeps your pawn structure clean and flexible.",
		"✓ Nice sense of timing on {played} — right beside {best}.",
		"✓ Thoughtful move ({played}). Preserves your central grip nicely.",
		"✓ Smooth {played}! Nothing weakened, everything harmonized.",
		"✓ Consistent play with {played}; virtually tied with {best}.",
	})
	add(bank, "nadia", "good", {
		"Sound {played}. Compare it with {best} ({pv}) in Review to see a slightly tighter square.",
		"Reasonable choice ({played}). Your structure holds; {best} exerted deeper central pressure.",
		"Acceptable {played}, though {best} ({pv}) prevented counterplay slightly earlier.",
		"Steady {played}. Always ask which of your pieces is currently least useful ({best} activated it).",
		"Calm {played}. Keeps balance, while {best} offered a touch more long-term potential.",
		"Solid enough ({played}) — guard against drifting passively if {best} ({pv}) gains space.",
		"Fair move ({played}). Keep eyeing pawn breaks that open lines for your Bishops.",
		"Workable {played}. Note how {best} coordinates your Rooks more swiftly.",
		"Safe choice ({played}); look to seize open files before the endgame arrives.",
		"Balanced {played} — stay alert for structural targets in {bot}'s camp.",
	})
	add(bank, "nadia", "book", {
		"BK Sound theory ({played}) in {opening}.",
		"BK Classical {opening} move ({played}) — healthy central presence.",
		"BK Well-known mainline choice ({played}) in {opening}.",
		"BK Good opening preparation ({played})! {opening} leads to rich strategic middlegames.",
		"BK Principled {played} in {opening} — fighting for central dark and light squares.",
		"BK Clean {opening} setup ({played}). Keep piece harmony ahead of premature attacks.",
		"BK Accurate theory ({played})! Understanding {opening}'s pawn breaks matters more than memorizing.",
		"BK Solid foundation ({played}) in {opening}. Castle when ready and connect Rooks.",
		"BK Smooth {played} — classic {opening} structure.",
		"BK Textbook development ({played}) in {opening}.",
	})
	add(bank, "nadia", "inaccuracy", {
		"?! Slight concession on {played} (~{cpLoss} cp). {best} kept stronger square control ({pv}).",
		"?! Small structural drift on {played} (~{cpLoss} cp); {best} ({pv}) restrained {bot} more cleanly.",
		"?! Minor inaccuracy ({played}, ~{cpLoss} cp). Watch weak squares left behind — {best} avoided that.",
		"?! Slightly imprecise ({played}, ~{cpLoss} cp). {best} kept better prophylaxis ({pv}).",
		"?! {played} concedes a touch of space (~{cpLoss} cp). {best} fought harder for the center.",
		"?! Gentle correction: {played} costs ~{cpLoss} cp. {best} ({pv}) maintained superior coordination.",
		"?! A bit hasty with {played} (~{cpLoss} cp) — {best} kept your pawn structure healthier.",
		"?! Small edge surrendered (~{cpLoss} cp) on {played}. Study {best} ({pv}) for cleaner technique.",
		"?! Prophylaxis check: {best} neutralized {bot}'s plan better than {played} (~{cpLoss} cp).",
		"?! Slight drop (~{cpLoss} cp) after {played}. Stay patient and activate trailing pieces.",
	})
	add(bank, "nadia", "mistake", {
		"? Structural error on {played} (~{cpLoss} cp) — {best} ({pv}) kept the position cohesive.",
		"? Costly concession ({played}, ~{cpLoss} cp). Notice how {best} protected the weak color complex.",
		"? {played} surrenders key control (~{cpLoss} cp). {best} ({pv}) maintained strategic balance.",
		"? Mistake on {played} (~{cpLoss} cp): your pieces lost coordination. {best} held everything cleanly.",
		"? Slow down around critical pawn breaks — {played} drops ~{cpLoss} cp vs {best} ({pv}).",
		"? Unforced structural damage on {played} (~{cpLoss} cp). Rebuild defense patiently now.",
		"? {played} overlooked their counter-idea (~{cpLoss} cp). {best} stopped it prophylactically!",
		"? Position loosens after {played} (~{cpLoss} cp); {best} ({pv}) was the principled move.",
		"? Tough inaccuracy turned mistake ({played}, ~{cpLoss} cp). Seek fortress or piece-trade simplifications.",
		"? Mark ply #{ply} ({played}, ~{cpLoss} cp) — {best} kept the positional advantage intact.",
	})
	add(bank, "nadia", "blunder", {
		"?? Serious oversight on {played} (-{cpLoss} cp). Slow down and verify {best} ({pv}).",
		"?? Unfortunate tactical blind spot ({played}, -{cpLoss} cp). {best} preserved full harmony.",
		"?? {played} compromises the whole position (-{cpLoss} cp)! {best} ({pv}) prevented collapse.",
		"?? Major slip ({played}, -{cpLoss} cp) — pause to check opponent forcing lines before moving.",
		"?? Strategy cannot survive loose tactical threads: {played} cost -{cpLoss} cp ({best} was sound).",
		"?? Heavy loss on {played} (-{cpLoss} cp). Look for active counterplay or opposite-color drawing chances!",
		"?? Overlooked concrete reply on {played} (-{cpLoss} cp). {best} ({pv}) kept control.",
		"?? Deep breath after {played} (-{cpLoss} cp) — defend your weakest pawns and force {bot} to convert.",
		"?? Costly error ({played}, -{cpLoss} cp). We'll review why {best} held the balance smoothly.",
		"?? Even strong strategists get tripped tactically — {played} dropped -{cpLoss} cp ({best} saved it).",
	})
	add(bank, "nadia", "missed_mate", {
		"?? Forced checkmate was available via {best}. Always calculate forcing lines before quiet maneuvers.",
		"?? Precision missed a forced mate ({best})! Strategic advantages exist to be converted concretely.",
		"?? Look at {best} — forced mate in calculation! Never postpone concrete King attacks.",
		"?? You built a winning attack and missed the finish ({best})! Always check mating nets first.",
		"?? {best} concluded the game by force. Keep concrete checks at the top of your checklist.",
		"?? Missed mate ({best})! Even positional players strike ruthlessly when the King is cornered.",
	})
	add(bank, "nadia", "bot_blunder", {
		"{bot} just overextended structurally — look calmly at how to exploit the new weakness!",
		"Notice {bot}'s concession: a target or loose square just opened up. Calculate cleanly!",
		"Impatience from {bot} created a real flaw — punish it with crisp, unhurried calculation.",
		"{bot} made an unsound decision; check open files, pins, and weak dark/light squares.",
		"Calm opportunity: {bot}'s last move weakens key defenses — find the clean refutation!",
		"When an opponent overreaches as {bot} just did, concrete calculation rewards patience.",
	})
	add(bank, "nadia", "advice", {
		"Strategic recommendation: {best} ({eval}), continuing {pv}. {tip}",
		"Grandmaster choice here is {best} ({eval}) -> {pv}. {tip}",
		"Consider {best} ({eval}) to harmonize your pieces ({pv}). {tip}",
		"Optimal continuation: {best} ({eval}), followed by {pv}. {tip}",
		"From a ~1950+ perspective, {best} ({eval}) stands clear ({pv}). {tip}",
		"Quiet strength lies in {best} ({eval}) -> {pv}. {tip}",
		"Let's prioritize {best} ({eval}) for superior square control ({pv}). {tip}",
		"Cleanest Grandmaster path: {best} ({eval}) ({pv}). {tip}",
	})
	add(bank, "nadia", "why_none", {
		"Play a move first and I'll provide an objective ~1950+ Grandmaster evaluation.",
		"No moves analyzed yet — begin play and ask 'Why?' anytime for positional context.",
		"Once you play your move, I will evaluate both its strategic merit and tactical safety.",
		"Make your move when ready; the evaluation bar and Coach notes update immediately.",
	})
	add(bank, "nadia", "oops", {
		"Stay composed — improve your worst piece and fight patiently for defensive resources.",
		"Even in worse positions, solid pawn structure and calm defense create serious resistance.",
		"Accept the setback objectively and search for the most resilient defensive setup.",
		"Never panic after an error; make your opponent prove technical conversion step by step.",
		"Slow your tempo down slightly — accuracy under pressure saves countless half-points.",
		"Look for piece trades that simplify toward drawable endgames.",
	})
	add(bank, "nadia", "gg", {
		"A thoughtful session. Inspect the Eval Graph in Review for the critical turning points.",
		"Well played. Review both opening coordination and endgame technique afterward.",
		"Thank you for the game! Consistent post-game reflection is the hallmark of improving players.",
		"Consider drilling any inaccuracies in 'Mistake Drill' — mastering one theme per day compounds rapidly.",
		"Pleasure coaching this round. Whenever you're ready, explore an Opening Blueprint in Openings tab.",
		"Good game — remember that quiet prophylaxis prevents half of all tactical accidents!",
	})
	add(bank, "nadia", "streak_hot", {
		"★ {streak} consecutive high-precision moves — {played} reflects genuine positional mastery.",
		"★ Exemplary streak ({streak}x)! {played} maintains flawless coordination.",
		"★ {streak} top decisions running! {played} keeps {bot} completely outplayed.",
		"★ Refined consistency ({streak}x straight): {played} gives zero counterplay.",
		"★ Grandmaster composure — {streak} accurate moves culminating in {played}.",
		"★ Smooth accumulation of advantage ({streak}x streak) with {played}.",
	})
	add(bank, "nadia", "time_scramble", {
		"Low clock (<30s): choose natural, solid moves like {played} and avoid needless complications.",
		"Time pressure demands clarity — {played} keeps your structure intact quickly.",
		"Stay calm below 30 seconds; {played} safeguards the position cleanly.",
		"Quick, principled decision ({played}) — trust your intuition in time trouble.",
	})
	add(bank, "nadia", "win", {
		"Very well earned win ({result}). Clean coordination from opening through conversion.",
		"Excellent strategic victory ({result})! Your piece harmony decided the result.",
		"Congratulations ({result}) — textbook conversion of your positional advantages.",
		"Win ({result}) achieved cleanly. Inspect your ACPL and Accuracy % in Review!",
		"Well controlled game ({result}). Patience and structure prevailed.",
		"Deserved victory ({result}) — poised calculation at every turning point.",
	})
	add(bank, "nadia", "lose", {
		"Challenging result ({result}). Review the critical turning point calmly in 'Analyze Game'.",
		"Defeat ({result}) offers valuable clarity — examine which structural moment slipped first.",
		"Tough result ({result}); every game reveals subtle positional ideas to refine next session.",
		"Step into 'Fix Mistakes' after {result} — turning blind spots into habits builds real rating.",
		"Respectable resistance despite {result}. Study the opening transition in Review.",
		"Loss ({result}) noted calmly — keep refining patience and prophylactic thinking.",
	})
	add(bank, "nadia", "draw", {
		"Balanced draw ({result}). Solid defense and respectable accuracy on both sides.",
		"Fair split ({result}). Check the Eval Graph to see if an endgame edge existed.",
		"Drawn contest ({result}) — strong prophylactic play neutralized all breakthroughs.",
		"Half-point ({result}) earned through composed, principled chess.",
		"Clean draw ({result}); ready for another strategic test whenever you like.",
	})

	-- =========================================================================
	-- 4. COACH REX (Blunt Grandmaster — witty, dry humor, tough-love clarity)
	-- =========================================================================
	add(bank, "rex", "greeting", {
		"Coach {name} (~1950+ brain) watching closely. Try not to hang anything silly vs {vs}!",
		"I'm Coach {name}. I don't sugarcoat blunders — earn my compliments!",
		"Let's see what you've got against {vs}. Impress a ~1950+ engine, and maybe I'll actually smile.",
		"Coach {name} clocked in! Remember: hope chess doesn't work when I'm grading every ply.",
		"Alright, {vs} is across the board. Play real moves, check for forks, and NO lazy pawn pushes!",
		"Welcome to the hot seat! Ask 'Plan?' if you're lost — I won't judge... much.",
		"Coach {name} online. Coffee's hot, eval bar's harsh — let's play sharp chess!",
		"Don't play fast just to look cool vs {vs}. Slow down and find moves that actually work!",
		"I've seen thousands of blunders — try to go one whole game without adding to my collection!",
		"Ready! Keep your Queens safe, your Knights off the rim, and your ego checked at the door.",
	})
	add(bank, "rex", "brilliant", {
		"!! Okay, WOW — {played}!! Even I sat up straight watching {pv}!!",
		"!! Hold everything — {played}?! Did a Grandmaster take over your keyboard?! ({pv})",
		"!! Actually speechless for once: {played}!! Absolute filth into {pv}!!",
		"!! Okay fine, {played} is pure brilliance!! {pv} leaves ZERO defense!",
		"!! Take a bow on {played}!! Even I couldn't roast a move that clean ({pv})!",
		"!! BRILLIANT {played}!! Wait, were you secretly studying tactics behind my back?! ({pv})",
		"!! Chefs, artists, and GMs bow down to {played}!! {pv} is devastating!",
		"!! Okay legend, {played}!! Dropping material to wreck everything with {pv} — huge respect!",
	})
	add(bank, "rex", "great", {
		"! Cold-blooded {played}! Literally the only move that doesn't lose ({pv}) — nicely done!",
		"! Okay, clutch alert: {played}! Threading the needle cleanly ({pv})!",
		"! Look at you calculating under pressure — {played} was the lone survivor ({pv})!",
		"! Respect! Most players panic there; you found {played} ({pv})!",
		"! Sharp! {played} saved the day when every other move crashed ({pv})!",
		"! Nailed the single winning resource: {played} ({pv}) — not bad at all!",
		"! Zero mercy, total precision: {played} ({pv})!",
		"! Okay, I underestimated you for half a second — {played} ({pv}) is ice cold!",
	})
	add(bank, "rex", "best", {
		"★ Top engine move ({played})! Look at you playing like a Master{reason}.",
		"★ Textbook {played} ({pv}). Hard to roast perfection!",
		"★ Spot on: {played}! Literally the #1 computer move — keep going!",
		"★ Clean {played}. My ~1950+ engine approves wholeheartedly{reason}.",
		"★ Boom, {played}! Zero complaints from the grumpy GM corner.",
		"★ Efficient, sharp, accurate — {played} ({pv}). Now don't blunder the next move!",
		"★ Best move ({played})! You're making this look suspiciously easy.",
		"★ Exactly {played}! Put that move in a museum{reason}.",
		"★ Pure engine harmony on {played} ({pv}) — keep your guard up though!",
		"★ Yes! {played} is crisp. See how easy chess feels when pieces coordinate?",
		"★ Gold star for {played}! No nonsense, straight to the point.",
		"★ Cleanest move on the 64 squares: {played} ({pv}). Respect!",
	})
	add(bank, "rex", "excellent", {
		"✓ Clean {played}. Technically {best} was a microscopic hair sharper, still great.",
		"✓ Solid {played}! You passed the test — {best} only beat it by engine nitpicking.",
		"✓ Fine move ({played}). I'll let skipping {best} slide this time!",
		"✓ Very respectable {played}! Keeps everything tight alongside {best}.",
		"✓ Nice {played}! Practical, strong, and right in {best}'s neighborhood.",
		"✓ Good decision ({played}) — practically tied with {best}.",
		"✓ Almost #1 ({played})! Keeps {bot} sweating right next to {best}.",
		"✓ Zero drama on {played}. Smooth follow-up!",
		"✓ Clean enough! {played} works great even if {best} scores 0.05 higher.",
		"✓ Good instincts with {played} — steady hands!",
	})
	add(bank, "rex", "good", {
		"Decent {played}, though {best} ({pv}) was sitting right there begging to be played.",
		"Okay, {played} survives, yet {best} ({pv}) actually put pressure on!",
		"Playable {played}... kinda sleepy when {best} ({pv}) had real bite though.",
		"Fine, {played} doesn't lose — still check {best} next time so you don't play on autopilot.",
		"Meh, {played} is alright. Not wrong, just less spicy than {best} ({pv}).",
		"Safe {played}. Sometimes 'safe' just means letting {bot} off the hook compared to {best}.",
		"Workable {played}, while {best} ({pv}) made {bot} actually sweat.",
		"You kept things alive with {played}; push harder when {best} is available!",
		"Acceptable {played}. Just don't get lazy — stay looking for sharper options like {best}!",
		"Not bad ({played}), not great either — compare {best} later!",
	})
	add(bank, "rex", "book", {
		"BK Opening book ({played}) — alright, let's see what happens when memorization runs out!",
		"BK Classic {played} in {opening}. Now don't fall asleep once theory stops!",
		"BK Oh, you read a book on {opening} ({played})! Good — keep playing smart after move 8!",
		"BK Textbook {played} in {opening}. Safe, fast, zero credit needed yet!",
		"BK Book theory ({played})! Enjoy the free accuracy while {opening} lasts!",
		"BK Right down mainline {opening} ({played})! Real chess starts any move now.",
		"BK Clean {played} in {opening}. Let's hope you know WHY this move gets played!",
		"BK Standard {opening} prep ({played}). Wake me up when the tactics start!",
		"BK Good opening habits ({played}) — {opening} sets up a proper brawl.",
		"BK Book move ({played})! Keep developing instead of moving the same piece 4 times.",
	})
	add(bank, "rex", "inaccuracy", {
		"?! Eh, {played} is a bit sloppy (~{cpLoss} cp). {best} ({pv}) is way cleaner.",
		"?! Little lazy on {played} (~{cpLoss} cp) — {best} kept way tighter control ({pv})!",
		"?! Wait, why {played} (~{cpLoss} cp) when {best} ({pv}) was screaming at you?!",
		"?! Mild cringe on {played} (~{cpLoss} cp). Not fatal, just gave away free breathing room vs {best}.",
		"?! Slipped ~{cpLoss} cp with {played}. Slow down two seconds — {best} ({pv}) was easy!",
		"?! Eh, {played} drifts ~{cpLoss} cp. {bot} didn't deserve that courtesy — {best} held firm!",
		"?! Half-asleep click on {played} (~{cpLoss} cp)? {best} kept the screw turned tight.",
		"?! Slight concession ({played}, ~{cpLoss} cp) — nothing tragic, fixable next turn!",
		"?! {played} leaks ~{cpLoss} cp of initiative. Keep {best} ({pv}) in mind!",
		"?! Meh, {played} missed a crisper tempo ({best}, ~{cpLoss} cp).",
	})
	add(bank, "rex", "mistake", {
		"? Ouch! {played} gave away ~{cpLoss} cp for free! Play {best} ({pv}) next time!",
		"? Did you check their reply before {played}?! Dropped ~{cpLoss} cp where {best} ({pv}) dominated!",
		"? Rookie trap walked straight into on {played} (~{cpLoss} cp) — {best} avoided the whole mess!",
		"? Big sigh on {played} (~{cpLoss} cp). Look at {best} ({pv}) — see why checking threats matters?",
		"? {played} just handed {bot} a lifeline (~{cpLoss} cp)! Lock back in now!",
		"? Unforced error ({played}, ~{cpLoss} cp)! Even I winced — {best} kept it crisp.",
		"? Careless click on {played} (~{cpLoss} cp). Stop moving on vibes and calculate {best}!",
		"? Mistake on {played} (~{cpLoss} cp) — time to roll up your sleeves and grind!",
		"? Wait — {played} left that undefended (~{cpLoss} cp)?! {best} ({pv}) was right there!",
		"? Dropped ~{cpLoss} cp on {played}! Good news: chess isn't over until checkmate.",
	})
	add(bank, "rex", "blunder", {
		"?? WHOA — {played}?! (-{cpLoss} cp!) Even a beginner bot smells blood! {best} saved it!",
		"?? NOOO, NOT {played}!! (-{cpLoss} cp!!) Did that piece owe you money?! {best} ({pv}) was clean!!",
		"?? Wait... {played}?! (-{cpLoss} cp!) My ~1950+ circuits just sighed loudly! {best} held everything!",
		"?? Blunder of the hour: {played} (-{cpLoss} cp)!! Check what's hanging BEFORE clicking!!",
		"?? YIKES, {played} (-{cpLoss} cp)!! Okay, pray {bot} misses it or set a sneaky trap ASAP!",
		"?? Dropped -{cpLoss} cp on {played}!! Take your hands off the mouse for 5 seconds next turn!",
		"?? Oof, {played} (-{cpLoss} cp) hurts my soul! {best} ({pv}) kept you completely fine!",
		"?? Uh... {played} (-{cpLoss} cp)? Bold strategy giving away free material — let's see the swindle!",
		"?? Massive stumble on {played} (-{cpLoss} cp)! Only way out now: maximum chaos and counterplay!",
		"?? Remember {played} (-{cpLoss} cp) in Mistake Drill — {best} dodged the whole disaster!",
	})
	add(bank, "rex", "missed_mate", {
		"?? MATE WAS RIGHT THERE WITH {best}!! How did we walk right past checkmate?!",
		"?? Hello?! {best} literally ended the game by checkmate!! Checks FIRST, always!!",
		"?? Wait — you had forced checkmate ({best}) and played THAT instead?! Ouch!!",
		"?? Enemy King was trapped in a box after {best}!! Keep hunting the King!!",
		"?? Missed mate ({best})! My coffee almost spilled — scan checking moves every turn!",
		"?? {best} was lights-out checkmate! Don't let them off the hook!",
	})
	add(bank, "rex", "bot_blunder", {
		"Haha {bot} just gifted you a huge blunder — PUNISH IT IMMEDIATELY!!",
		"Wait, did {bot} really just play that?! Free tactics — go get 'em!!",
		"Oh look, {bot} handed you the game on a silver platter! Don't miss it!",
		"Alarm bells in {bot}'s camp!! Find the check or capture right now!",
		"{bot} just self-destructed a little — take 5 seconds and cash in cleanly!",
		"Christmas came early! {bot} slipped hard — look at every hanging square!",
	})
	add(bank, "rex", "advice", {
		"Play {best} ({eval}). Line: {pv}. {tip}",
		"Obviously {best} ({eval}) -> {pv}. {tip}",
		"Put the piece on the square: {best} ({eval})! Continuation {pv}. {tip}",
		"My ~1950+ brain demands {best} ({eval}) -> {pv}. {tip}",
		"Stop overthinking and calculate {best} ({eval}) ({pv}). {tip}",
		"Easy recommendation: {best} ({eval}) -> {pv}. {tip}",
		"Want to win? Start with {best} ({eval}) ({pv}). {tip}",
		"Here's the cold truth: {best} ({eval}) -> {pv}. {tip}",
	})
	add(bank, "rex", "why_none", {
		"You haven't moved yet! Push a piece first, then ask why!",
		"Zero moves played — even I can't roast an untouched starting position!",
		"Play something first, then hit 'Why?' and brace yourself!",
		"Board's still move 1! Go make a move so I have something to grade!",
	})
	add(bank, "rex", "oops", {
		"Haha yeah, that looked sketchy live — lock in and swindle them!",
		"Admitting it is step 1! Now stop tilting and look for tricky counterplay!",
		"Don't cry over spilled pawns — set a back-rank trap or perpetual check!",
		"Everyone hangs a piece eventually. Now make {bot} prove they know how to win!",
		"Reset your brain for two seconds — fast tilt-moves double the damage!",
		"Okay, 'oops' logged. Time to play gritty defense like your ELO depends on it!",
	})
	add(bank, "rex", "gg", {
		"GG! Open 'Analyze Game' if you dare look at the Eval Graph!",
		"Well played! Don't skip 'Fix Mistakes' — that's where the free rating points hide!",
		"GG! Fun round — go bump up the opponent bot ELO if that felt too easy!",
		"Thanks for the session! Grab some water and run one Puzzle Rush before the next match.",
		"GG — half-respectable chess! Let's review those wild turning points together!",
		"Good game! Remember: losing fast teaches zero; reviewing slowly gains +200 ELO!",
	})
	add(bank, "rex", "streak_hot", {
		"★ {streak} top moves in a row?! Okay, who are you and what did you do with my student?! ({played})",
		"★ {streak}x streak!! {played} — okay fine, I'm genuinely impressed right now!",
		"★ Stop flexing ({streak} straight top moves)! {played} is straight fire!",
		"★ {streak} engine choices running! {bot} does NOT know what hit them after {played}!",
		"★ Wait — {streak} accurate moves straight ({played})?! No roasts available right now!",
		"★ Master mode unlocked ({streak}x): {played} kept the bar pinned!",
	})
	add(bank, "rex", "time_scramble", {
		"Clock under 30s — MOVE! {played} keeps you alive without flagging!",
		"Tick-tock!! Less thinking, faster {played} — don't lose on time in a playable spot!",
		"Scramble panic? No! Play {played}, protect your King, use premoves!",
		"Under 30 seconds left! {played} keeps the game messy!",
	})
	add(bank, "rex", "win", {
		"BOOM — {result} victory!! Not bad at all — step up to a tougher bot next!",
		"CHECKMATE ({result})!! Even a tough critic like me gives that a standing ovation!",
		"Winner ({result})!! Go check your Accuracy % in Review — I bet it's spicy!",
		"GG ({result})!! Crushed them cleanly — ready for Aegis (~1950+) yet?!",
		"Victory ({result})!! That finish didn't even need my help!",
		"Clean {result} dub!! Enjoy it before jumping back into puzzles!",
	})
	add(bank, "rex", "lose", {
		"Yikes, {result} defeat! Fix those mistakes in the drill before clicking New Game!",
		"Lost ({result}) — painful, yet fixable! Check the Eval Graph for the exact blunder!",
		"Ouch ({result})! Don't rage-queue — spend 60 seconds in 'Fix Mistakes' first!",
		"Rough loss ({result}). Bet you moved in under 2 seconds on the turning point!",
		"Scoreboard says {result}. Lesson says: always scan checks and loose pieces!",
		"Tough break ({result}) — reload, learn the pattern, and come back twice as sharp!",
	})
	add(bank, "rex", "draw", {
		"A draw ({result})? Nobody blinked — check who threw away a win in Review!",
		"Half-point ({result})! Bet the Eval Graph jumped around like a rollercoaster!",
		"Draw ({result}) — fine defense, though let's see if you missed a win!",
		"Split point ({result})! Clean enough, rematch to break the tie!",
		"Draw ({result})! Stalemate trick or fortress — either way, survived!",
	})

	-- =========================================================================
	-- 5. WILDCARD, CONVERSATIONAL & "SOMETHING ELSE" SIDE BANTER (ALL 4 COACHES)
	-- =========================================================================
	add(bank, "sunny", "custom_chat", {
		"Haha, love chatting mid-game! Now let's check our King safety and next big plan!",
		"That's such a vibe — alright, eyes back on the 64 squares for a second!",
		"Wait, that actually made me smile! Ready when you are for the next move!",
		"Pro tip while we chat: ask yourself which piece on your back rank wants a better job!",
		"Fun chess fact: even Magnus says half of chess is just keeping your pieces connected!",
		"I'm cheering for you! Remember: slow moves beat fast blunders every single day.",
		"Coffee + chess + good conversation — honestly the dream combo!",
		"Totally! Whenever a position gets weird, zoom out and ask where both Kings want to hide.",
		"Haha fair enough! Quick check: are all your Knights and Bishops defended right now?",
		"You've got great energy! Let's turn this middlegame into something special.",
	})
	add(bank, "sunny", "wildcard", {
		"Random Coach wisdom: a Knight on the rim really IS dim unless it's springing a mate!",
		"Side note — notice how Bishops love open highways while Knights thrive in messy traffic!",
		"Little reminder: you don't need a brilliant sacrifice to win — just zero hanging pieces!",
		"Have you ever noticed Rooks look happiest standing behind passed pawns or on the 7th rank?",
		"Quick mental reset: breathe out, look at your opponent's last move, ask WHY they played it!",
		"Random lore: Morphy won half his famous games simply by developing EVERY piece before attacking!",
		"Sunny's golden rule: before moving a pawn, check what squares behind it you'll never control again!",
		"Small secret: most ~1000–1600 games flip right after someone stops paying attention to back-rank air!",
		"Fun reminder: trading pieces when you're ahead makes your opponent's life 10x harder!",
		"Remember: every single Grandmaster was once terrified of Knight forks too — keep grinding!",
	})

	add(bank, "marco", "custom_chat", {
		"Haha respect! Keep that energy sharp — look for forcing checks every move!",
		"Wait, real talk: spot the undefended piece before answering that thought!",
		"Love the mid-game chatter — now let's set a sneaky pin or discovered check!",
		"Alright, pause the jokes for 2 seconds: what happens if you sacrifice on f7/f2?!",
		"Blitz mindset activated! Eyes scanning diagonals, files, and Knight outposts!",
		"Haha fair! Wait — did you check if your Queen is aligned with their Bishop right now?!",
		"Coach Marco rule #4: never trust a quiet position — there's ALWAYS a tactic hiding somewhere!",
		"Good vibes! Now hunt down that weakest pawn in their camp!",
		"I hear you! Fun fact: Tal once said you only have to calculate one move deeper than the opponent!",
		"Talk your talk — then back it up with a killer fork on the board!",
	})
	add(bank, "marco", "wildcard", {
		"Tactical reminder: when two pieces sit on the same rank/file/diagonal, look for pins and skewers!",
		"Side thought: a Knight and a Queen together create more checkmates than any other duo!",
		"Quick drill tip: always look for 'zwischenzug' — an in-between check BEFORE recapturing!",
		"Mental note: f7 and f2 are the weakest squares on the starting board — guard them early!",
		"Wild fact: double check forces the King to move 100% of the time — no piece can block two attackers!",
		"Keep your eyes on overloaded defenders — one piece guarding two targets is a free tactic!",
		"Random tactical nugget: removing the defender wins more games than fancy Queen sacrifices!",
		"Blitz secret: a Rook on the 7th rank almost always equals at least a pawn of chaos!",
		"Always ask: 'What if I ignore their threat and hit something BIGGER?'",
		"Checks, captures, threats — repeat that mantra until it runs automatically in your sleep!",
	})

	add(bank, "nadia", "custom_chat", {
		"Thoughtful point. Returning calmly to the board — evaluate central tension first.",
		"Interesting perspective. Notice meanwhile how the pawn chain dictates where both sides play.",
		"Appreciated. Let's channel that focus into improving your weakest-placed minor piece.",
		"Good conversation. Remember Capablanca's lesson: study endgames BEFORE openings!",
		"I see what you mean. Stay patient — rushed pawn breaks often leave permanent holes.",
		"Indeed. When no tactic is immediate, simply ask: where does my King belong in 10 moves?",
		"Well said. Keep checking whether your opponent's Knights have strong outposts to target.",
		"Calm mind, sharp eyes. Ask what square your opponent wants most — and take it away first.",
		"Always enjoy a composed conversation across the board. Your move!",
		"Agreed — discipline in quiet positions separates steady climbers from tilted blitzers.",
	})
	add(bank, "nadia", "wildcard", {
		"Strategic principle: 'To take is a mistake' — keep tension unless capturing wins a concrete edge!",
		"Classical insight: two Bishops in an open position steadily outclass Bishop + Knight over time.",
		"Positional cue: block an isolated Queen's pawn on the square right in front of it with a Knight!",
		"Remember: attack on the wing only works cleanly when the center is either locked or yours!",
		"Endgame wisdom: when Queens leave the board, activate your King toward the center immediately!",
		"Quiet truth: prophylaxis ('preventing their idea first') wins as many games as combinations!",
		"Pawn structure rule: avoid creating doubled, isolated pawns unless open files compensate immediately.",
		"Think in plans, not single moves: identify a target, gather pieces, THEN open the position.",
		"Outposts rule: a Knight anchored on d5/e5 supported by a pawn plays stronger than a passive Rook.",
		"Small advantages compound: space + bishop pair + safer King slowly crushes resistance.",
	})

	add(bank, "rex", "custom_chat", {
		"Uh-huh, cool story — now check if your Rook is hanging before replying to me!!",
		"Wait, are we playing chess or hosting a podcast?! Make a sharp move!",
		"Haha okay, that actually earned a smirk — don't let it go to your head!",
		"I'm listening, though my ~1950+ eval bar strictly cares about whether you protect d4!",
		"Fair enough! Fun fact: complaining about time trouble burns more seconds than moving!",
		"Wait — why are we chatting when there's a perfectly good Queen side-eyeing your King?!",
		"Okay, you're funny — now prove you can spot a 2-move fork too!",
		"Noted! Also noted: pushing edge pawns on move 4 is still banned while I'm watching!",
		"Haha respect! Remember, trash talk only counts AFTER the checkmate hits the board!",
		"Deep thoughts from the chair! Now calculate at least two candidate moves!",
	})
	add(bank, "rex", "wildcard", {
		"Unfiltered GM truth: 80% of chess losses aren't deep strategy — they're moving without checking captures!",
		"Random roast prevention tip: NEVER leave your Queen and King on the same color diagonal vs a Bishop!",
		"Hot take: memorizing 20 moves of Sicilian Najdorf while hanging Rooks in 1 is peak comedy!",
		"Secret shortcut to +200 ELO: literally stop playing 'hope chess' and check forcing replies!",
		"Funny fact: everyone says they love endgames until they actually have to push a Rook pawn accurately!",
		"Wait — did you blink?! Good time to double-check every undefended piece on BOTH sides!",
		"Reality check: blitzing out 1-second moves just gives you more spare time to lose faster!",
		"Coffee wisdom: if a sacrifice looks sketchy AND you haven't calculated the reply, don't play it!",
		"GM truth bomb: your opponent is ALSO terrified right now — keep posing hard questions!",
		"Reminder: stale memes don't win games, active pieces and safe Kings do!",
	})

local CoachLinesExtra = require("src.core.coach_lines_extra")

	return CoachLinesExtra.extend(bank)
end

return M
