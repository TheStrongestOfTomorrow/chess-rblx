# chess-rblx

A pure-Luau chess engine and interactive Roblox `ScreenGui` workbench built in the modular **ProjectUAI** repository style (`init.lua`, `src/`, `ui-lib/`, `mods/`, `tools/`, `test/`, `dist/`).

- **Pure-Luau Engine (`src/core/`):** `--!optimize 2`, native `bit32` operations (with pure-Lua fallback off-Roblox), `table.create` pre-allocations, full legal move generation (standard + **true FIDE Chess960 / Bobby Fischer castling** with X-FEN, overlap swaps, stationary-King `g1->h1` castles, and attack-path checks), full FIDE draw rules (50-move, threefold repetition, insufficient material), FEN/X-FEN & PGN I/O, 64-bit Zobrist hashing, transposition-aware **303-line ECO Opening & Gambit detector** (`openings.lua`), expanded opening book (`book.lua`), **Opening Explorer, Hanging-Piece Threat Scanner & W/D/L Positional Breakdown** (`explorer.lua`), **11 Annotated Master Studies (incl. Bobby Fischer's 82-ply *Game of the Century*, 1956) & Custom Board Editor / FEN Validator** (`studies.lua`), **Adaptive Puzzle Picker, Tactical Weak-Spot Radar, Endgame Coach & Annotated `[%eval]` PGN Exporter** (`trainer.lua`), **7-Stage Bot Ladder Gauntlet & Anti-Blunder Guard** (`gauntlet.lua`), **11 Variants (`Bobby Fischer / Chess960 0–959`, `King of the Hill`, `Three-Check`, `Racing Kings`, `Knightmare Horde`, `Grand Pawn Storm`, & Handicap Odds)** (`variants.lua`), **Player Elo Ladder, Titles (`NOV`–`GM`), Daily Puzzle Streak & 20 Achievements** (`profile.lua`), **8 named opponent ELO bots** (*Pip*, *Nova*, *Milo*, *Sora*, *Kairo*, *Vex*, *Atlas*, *Aegis*) (`bots.lua` + `bot_lines.lua`) & **5 Expert-model Coach personalities** (*Sunny*, *Marco*, *Nadia*, *Rex*, *Luna*) (`coaches.lua` + `coach_lines.lua` + `coach_lines_extra.lua`, **1,810+ distinct responses** incl. jokes, comeback cheers, endgame transition tips & variant intros), tapered MG/EG + mobility + king-shield + rook/outpost evaluation + **leaf K+B+N/endgame cornering mop-up**, PVS + aspiration windows + lazy legality + SEE pruning + NMP + **IIR + history/improving LMR + 7th-rank pawn & check extensions + quiescence TT + `seldepth` telemetry**, and cooperative `os.clock()` / `task.wait()` frame yielding every **2,500 nodes**.
- **Interactive Workbench (`ui-lib/`, `src/ui/`):** Clean tabbed Roblox `ScreenGui` workbench (**`Play` | `Learn` | `Openings` | `Train` | `Review`** + **`? Guide`**) with a **top-bar Fullscreen toggle (`[]` / `><` or `F11`)**, quick Play-mode & Fischer-clock pills (**`White` · `Black` · `Fischer 960` · `Online`** and **`3+2` · `5+0` · `5+3` · `10+0` · `10+5` · `15+10`**), one-click **Bobby Fischer Mode** (randomized back rank Chess960 + `Fischer Classical` weights), one-click **Online Auto-Matchmaking Queue** backed by a pre-wired Cloudflare Worker + D1 global relay, **Strict Fair-Play Anti-Cheat Lock** (Eval Bar, Hints, Analyze, Undo, Coach & Review tabs immediately **hidden & locked** from the moment you join Online Queue or a live 2P Relay match until Game Over, then automatically unlocked for **Analyze Game**), Vault-persisted **"Welcome & Learn Chess"** guide, **Player Elo Badge + 20 Vault Achievements**, **5 Expert-Model Chess Coaches (`~2100+`), 8 Opponent Bots (rough preset estimates `~800`–`~2190`) & Live 2P Room Chat**, Quick Chat **`Plan?` / `Why?` / `Oops!` / `GG!` / `Joke!` / `Say...`**, 4x2 Play actions (**`New Game`**, **`Rematch`** color-swap, **`Undo`**, **`Flip Side`**, **`Analyze`**, **`Hint`**, **`Bot` cycle**, **`Resign`**), automatic **Endgame Transition**, **Comeback Flip**, & **Variant Start** commentary, legal-target hover rings & drag-and-drop polish, **move premove queue**, right-click highlights & multi-arrows, keyboard shortcuts, **20-Stage Learn Chess Course**, **12-Course Opening Repertoire & SRS Trainer**, **50-Puzzle Trainer + 3-Minute Puzzle Rush + 14 Endgame Drills**, **7-Stage Bot Ladder Gauntlet**, **11 Annotated Master Studies**, **Interactive Board Editor**, **Anti-Blunder Guard**, **Coordinate Vision & Blindfold Mode**, **Live Multi-PV Analysis**, **Post-Game Review & Mistake Drills**, **12 Built-in Themes** (*Slate Dark* through *Cyberpunk Neon* & *Sunrise Terracotta*), **9 Engine Playstyles** (*Balanced* through *Fischer Classical*, *Morphy Romantic* & *Iron Endgame*), and **Ctrl+K Command Palette**.
- **Mods, `writefile`/`readfile` Vault & Global Relay (`mods/`, `src/storage/`, `src/net/`):** Custom themes and PST weight profiles, encrypted persistence (`ChessRBLX/vault.dat` via executor `writefile`/`readfile`, with Studio `plugin:SetSetting` / shared RAM fallback) tracking **player Elo rating, 20 achievements, tactical per-theme accuracy stats, solved puzzle history, 7-Stage Gauntlet progress, Saved Study Chapters, Daily Puzzle streak, Blunder Guard setting, per-Bot matchups (`W-L-D`, win streaks), Beat-Coach Boss records (`vsWins`), Coach move grades (`!!`/`!`/`★`/`??`), custom Bot/Coach names, Learn/SRS/Puzzle progress, and annotated PGN game history**, `.pgn`/`.fen` disk export/import under `chess-rblx/saves/`, saved-game browser, and a zero-setup **HTTP Online Auto-Matchmaking + 2-player relay** (`https://chess-rblx.tazgamerz7867.workers.dev` out of the box, self-hostable Cloudflare Worker + D1, Python `cloudflared` tunnel, or local `file://` `writefile`/`readfile`).
- **SDK & Bundler (`init.lua`, `tools/bundle.lua`, `dist/chess.lua`):** Clean `getgenv()` / module embedding SDK and deterministic single-file Luau bundler verified by Perft, Chess960, Online Queue & Fair-Play unit tests (`test/run.lua`).

## Quick Load (Roblox / ScriptBlox Universal)

Run in any Roblox script executor across **any Roblox game** (**Universal**):

<!-- LOADSTRING_START -->
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))()
```
<!-- LOADSTRING_END -->

### Using via ScriptBlox (`Universal`)
1. Open ScriptBlox and search/use this script under **Game: Universal** (it runs inside the floating `ScreenGui` overlay in any Roblox experience — press **`F11`** or the **`[]`** top-bar button for full-screen chess!).
2. Paste the `loadstring` above as the script body, click **Play → `Fischer 960`** for **Bobby Fischer Mode** (randomized back-rank pieces with true Chess960 castling), or click **Play → `Online`** to enter **Global Auto-Matchmaking** with automatic **Fair-Play Lock**!
3. Want **Bobby Fischer Chess960** over **Online Auto-Matchmaking**? Toggle **`Fischer 960`** first, pick a Fischer increment clock (`5+3`, `10+5`, or `15+10`), then click **`Online`** — you will only be matched with players queueing the same mode & clock!

### Training and touch layout

- In **Train**, frequently used actions are shown first; tap **More tools** to reveal the rest. Use **Status** and **Rating** filters to browse puzzles and **Hint** for two-stage help without a keyboard. A missed puzzle stays in **Retry** until a clean solve. **Continue Training** restarts the last unfinished puzzle, otherwise picks a missed or adaptive puzzle; **Weakest Theme** selects practice from recorded results. Progress is saved through the configured vault backend.
- For two people sharing one device, choose **Local 2P** in the Play tab. White and Black take turns on the same board; no online relay is used. **New Game**, **Undo**, **Resign**, clocks and optional Fischer 960 work in this mode. Switching to a bot starts a new game. Finish or resign an online match (or cancel its queue) before switching modes.
- Bot ratings are rough **preset-level estimates**, not individually measured ratings. They use the [PR #20 calibration](https://github.com/TheStrongestOfTomorrow/chess-rblx/pull/20) (six games per preset, fixed test settings); results have high uncertainty, particularly beginner, which uses an assumed baseline for Stockfish skill 0. Different devices, time limits and playstyles may perform differently. These bot ratings also affect in-app player rating changes.
- On small touch devices, Chess.rblx opens as a centered floating window rather than covering the full screen. Tap **−** to minimize to a small **C** launcher, then tap **C** to restore your game. Drag **C** to move it around the screen. Clocks and online matchmaking continue while minimized. The **[]** button still offers optional fullscreen; both portrait and landscape use a scrollable sidebar. Touch layout remains experimental until tested on real devices and executors.
- Queue and live relay polling show **retrying** on temporary failures and back off. A reachable relay does not prove the opponent is connected. If a move or resignation write fails, a persistent warning says delivery is unconfirmed; do not assume the opponent received it. These writes are not blindly retried. The existing protocol cannot guarantee recovery of a lost match response, an unconfirmed write, or a session after closing the client.

## Repository Structure

```text
chess-rblx/
├── .github/
│   └── workflows/
│       ├── build.yml            # CI: LuaJIT Perft tests -> bundle -> README update -> push
│       ├── elo-benchmark.yml    # PR/manual tactical, self-play & Stockfish Elo calibration
│       └── train-stockfish.yml  # Manual Stockfish Texel evaluation distillation & auto-PR
├── init.lua                     # Entrypoint & getgenv()/module embedding SDK
├── README.md
├── docs/
│   └── RELAY_TUTORIAL.md        # 2P HTTP Relay guide (cloudflared, Termux & file://)
├── src/
│   ├── core/
│   │   ├── bit32.lua            # Native bit32 wrapper + pure-Lua fallback
│   │   ├── zobrist.lua          # Bit32 {lo, hi} Zobrist hash table keys
│   │   ├── board.lua            # Position model, FEN I/O, make/unmake, attack detection
│   │   ├── book.lua             # Built-in FEN-keyed opening book
│   │   ├── bot_lines.lua        # 800+ distinct opponent bot lines, jokes & situational banter
│   │   ├── bots.lua             # 8 Opponent bot ELO personas (Pip..Aegis) & 2P quick-chats
│   │   ├── coach_lines.lua      # Base Coach dialogue bank (streaks, scrambles, wildcards)
│   │   ├── coach_lines_extra.lua # Coach Luna & situational Coach dialogue (jokes/endgame/comeback)
│   │   ├── coaches.lua          # 5 Expert-model (~2100+) Coach personalities (Sunny..Luna)
│   │   ├── evaluate.lua         # Tapered MG/EG + mobility + king-shield + outposts
│   │   ├── explorer.lua         # Opening Explorer, threat scanner & W/D/L positional report
│   │   ├── gauntlet.lua         # 7-stage Bot Ladder Gauntlet & Anti-Blunder Guard helper
│   │   ├── moves.lua            # Pseudo-legal & full legal move generation
│   │   ├── openings.lua         # Transposition-aware 303-line ECO opening & gambit detector
│   │   ├── lessons.lua          # Interactive 20-stage Learn Chess course (stars & traps)
│   │   ├── profile.lua          # Player Elo ladder, titles (NOV-GM), Daily Puzzle & 20 badges
│   │   ├── repertoire.lua       # Anti-rote 12-course opening blueprints, branches & SRS
│   │   ├── puzzles.lua          # Curated 50-puzzle tactical bank & 14 endgame drills
│   │   ├── studies.lua          # 11 Annotated Master Studies (incl. Fischer 1956), chapters & Board Editor
│   │   ├── trainer.lua          # Adaptive puzzle picker, theme stats, endgame coach & [%eval] PGN
│   │   ├── variants.lua         # 11 Variants (Bobby Fischer Chess960, KOTH, Three-Check, Racing Kings, Knightmare, Odds)
│   │   ├── search.lua           # PVS + aspiration + IIR + qsearch TT + NMP/LMR + 2500-node yield
│   │   ├── fen.lua              # SAN/UCI960 notation & PGN import/export
│   │   └── engine.lua           # Public engine API, analysis, draw rules, presets, Perft
│   ├── net/
│   │   └── relay.lua            # Global matchmaking queue & 2P relay adapter (HTTP + file:// writefile/readfile)
│   ├── storage/
│   │   └── storage.lua          # Encrypted vault + writefile/readfile helpers
│   └── ui/
│       ├── app.lua              # ScreenGui workbench (eval bar, clocks, online queue, Fair-Play Lock, review, SFX)
│       ├── assets.lua           # Auto-caching PNG loader (getcustomasset -> chess-rblx/assets/)
│       ├── board.lua            # Interactive 8x8 board view (incl. Chess960 Rook castling clicks), drag-drop & arrows
│       └── palette.lua          # Ctrl+K Command Palette ("Find a command")
├── assets/
│   └── pieces/                  # 12 transparent 128x128 Staunton piece PNGs (wK..bP)
├── ui-lib/
│   └── window.lua               # Lightweight draggable & resizable ScreenGui window manager
├── mods/
│   ├── registry.lua             # Runtime registry for themes & PST weight profiles
│   ├── themes.lua               # 12 themes (Slate, Wood, Emerald, Midnight, Chess.com, Lichess, Nord, Dracula, Sakura, Marble, Neon, Terracotta)
│   └── weights.lua              # 9 PST profiles (Balanced, Aggressive, Positional, Endgame, Tal Chaos, Petrosian, Fischer Classical, Morphy Romantic, Iron Endgame)
├── tools/
│   ├── bundle.lua               # Deterministic single-file bundler -> dist/chess.lua
│   ├── uci_engine.lua           # Standard UCI protocol wrapper for Stockfish & GUIs
│   ├── eval_features.lua        # Exact 475-dim sparse feature extractor & weight patcher
│   ├── arena.lua                # Headless tactical suite & self-play SPRT Elo gauntlet
│   └── train_stockfish.py       # Stockfish-labeled Texel Adam trainer & UCI match runner
├── test/
│   └── run.lua                  # Headless Perft, Zobrist, Chess960, FEN/PGN, search, Online Queue, Fair-Play & UI suite
├── examples/
│   ├── cloudflare_worker/
│   │   ├── worker.js            # Zero-cost Cloudflare Worker + D1 global matchmaking & 2P relay
│   │   └── README.md            # Free Cloudflare Dashboard setup & D1 binding guide
│   ├── relay_server/
│   │   └── server.py            # Zero-dependency Python 3 matchmaking & 2P relay server (PC & Termux)
│   └── embedding/
│       ├── host_script.lua      # Roblox LocalScript / getgenv() embedding example
│       └── headless_bot.lua     # Standalone headless Luau/Lua engine example
└── dist/
    ├── chess.lua                # Deterministic single-file Luau build
    └── chess.manifest.json      # Module hashes & source line mapping
```

## Online Auto-Matchmaking & 2-Player Relay Quickstart

**Instant Global Matchmaking (Zero Setup):**
Click **`Online`** directly in the `Play` sidebar (or press **`Ctrl+K` → `Find Online Match`**). **Chess.rblx** comes pre-configured with a free global Cloudflare Worker + D1 matchmaking relay (`https://chess-rblx.tazgamerz7867.workers.dev`):
- **Random pairing & side assignment:** Automatically assigns White vs Black, flips Black's board, and shares the exact Chess960 seed & clock (`5+3`, `10+5`, `15+10`, etc.).
- **Strict Fair-Play Anti-Cheat:** From the instant you join the queue through match completion, the **Eval Bar**, **Hint**, **Analyze**, **Undo**, Coach tools, and **Learn / Openings / Train / Review** tabs are automatically **hidden (`Visible = false`) and locked** — unlocking cleanly on Checkmate, Draw, Flag, or Resign so both players can immediately run **`Analyze Game`**.

Want to host your own private Cloudflare Worker or local Python relay? See **[examples/cloudflare_worker/README.md](examples/cloudflare_worker/README.md)** and **[docs/RELAY_TUTORIAL.md](docs/RELAY_TUTORIAL.md)**:

**PC / Mac / Linux (Self-Hosted Tunnel):**
```bash
python3 examples/relay_server/server.py --port 8080
cloudflared tunnel --url http://localhost:8080
```

**Mobile (Android Termux):**
```bash
pkg update && pkg install -y python cloudflared git
git clone https://github.com/TheStrongestOfTomorrow/chess-rblx.git && cd chess-rblx
python examples/relay_server/server.py --port 8080 &
cloudflared tunnel --url http://localhost:8080
```

*(Testing two clients on the same device? Use **`Relay: Use Local File Relay (writefile/readfile)`** — no server required.)*

## Running Tests, Training with Stockfish & Building

```bash
# Run headless Perft (Startpos depth 1-4, Kiwipete, Pos 3-5), FEN/PGN, openings & vault tests
luajit test/run.lua

# Build deterministic single-file Roblox bundle -> dist/chess.lua
luajit tools/bundle.lua

# Verify dist/chess.lua matches current sources
luajit tools/bundle.lua --check

# Run tactical NPS benchmark, self-play SPRT gauntlet, or full 5-preset ladder (randomized ECO openings)
luajit tools/arena.lua --tactical --depth 4 --time 0.6
luajit tools/arena.lua --match --games 20 --weightsA aggressive --weightsB balanced --openings tools/openings.epd
luajit tools/arena.lua --presets --games 12

# Verify UCI compliance & calibrate all 5 bot levels (beginner..expert) with Fastchess + randomized EPD book
fastchess --compliance luajit tools/uci_engine.lua
python3 tools/train_stockfish.py --calibrate-presets --require-fastchess --openings tools/openings.epd --games 8

# Train evaluation weights with Stockfish locally (or let GitHub Actions auto-train Mon & Sat 00:00 UTC / 05:30 AM IST, or trigger manually)
python3 tools/train_stockfish.py --require-fastchess --openings tools/openings.epd --positions 10000 --grow-positions 3000 --sf-depth 9 --epochs 250 --apply
```

## Embedding SDK

Configure via `getgenv().CHESS_RBLX_CONTEXT` or pass a context table directly when loading `dist/chess.lua` (see `examples/embedding/host_script.lua`):

```lua
local sdk = loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))({
    preset = "strong",
    theme = "classic_wood",
    weights = "aggressive",
    hooks = {
        onMove = function(ev) print("Move:", ev.san) end,
    },
})
```

Available SDK methods: `sdk.Search(fenOrPos, opts)`, `sdk.Analyze(fenOrPos, opts)`, `sdk.DetectOpening(moves, startFEN, uptoPly)`, `sdk.GetProfile()`, `sdk.StartDailyPuzzle()`, `sdk.PickAdaptivePuzzle(themeFilter)`, `sdk.GetThemeStats()`, `sdk.EndgameCoach(fenOrPos)`, `sdk.ExportAnnotatedPGN(moves, startFEN, reviewData, result)`, `sdk.StartVariant(id, seed)`, `sdk.StartBobbyFischerMode(seed)`, `sdk.JoinOnlineQueue(opts)`, `sdk.CancelOnlineQueue(silent)`, `sdk.PollOnlineQueueOnce()`, `sdk.Rematch(swapColors)`, `sdk.ToggleThreatScanner(flag)`, `sdk.ExploreOpenings(fenOrPos, limit)`, `sdk.GetPositionalReport(fenOrPos)`, `sdk.EnterBoardEditor(fromCurrent)`, `sdk.ExitBoardEditor(applyToGame)`, `sdk.EditorPlacePiece(sqOrName, pieceCode)`, `sdk.StartStudy(idOrIdx)`, `sdk.StepStudy(delta)`, `sdk.SaveStudyChapter(title)`, `sdk.StartGauntletMatch(stageIdx)`, `sdk.GetGauntletStatus()`, `sdk.ToggleBlunderGuard(flag)`, `sdk.SetPreset(id)`, `sdk.SetBot(idOrIdx)`, `sdk.CycleBot(delta)`, `sdk.SetBotName(customName)`, `sdk.GetBotChat()`, `sdk.SetCoach(idOrIdx)`, `sdk.CycleCoach(delta)`, `sdk.SetCoachName(customName)`, `sdk.GetCoachChat()`, `sdk.AskCoach(question)`, `sdk.TellJoke()`, `sdk.ChallengeCoach(coachIdOrIdx)`, `sdk.GetCareerStats()`, `sdk.ToggleBotChat(flag)`, `sdk.SendChat(text, quickId)`, `sdk.PollChat()`, `sdk.GetChatHistory()`, `sdk.SetTheme(id)`, `sdk.SetWeights(id)`, `sdk.FlipSide()`, `sdk.ToggleAnalysis()`, `sdk.ImportFEN(fen)`, `sdk.ImportPGN(pgn)`, `sdk.ExportPGN(game)`, `sdk.ToggleFullscreen(flag)`, `sdk.Toggle()`, `sdk.Unload()`.

## License

Licensed under the [MIT License](LICENSE).
