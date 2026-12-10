# chess-rblx

A pure-Luau chess engine and interactive Roblox `ScreenGui` workbench built in the modular **ProjectUAI** repository style (`init.lua`, `src/`, `ui-lib/`, `mods/`, `tools/`, `test/`, `dist/`).

- **Pure-Luau Engine (`src/core/`):** `--!optimize 2`, native `bit32` operations (with pure-Lua fallback off-Roblox), `table.create` pre-allocations, full legal move generation (castling, en passant, underpromotions), full FIDE draw rules (50-move, threefold repetition, insufficient material), FEN & PGN I/O, 64-bit Zobrist hashing, transposition-aware **303-line ECO Opening & Gambit detector** (`openings.lua`), expanded opening book (`book.lua`), **Opening Explorer, Hanging-Piece Threat Scanner & W/D/L Positional Breakdown** (`explorer.lua`), **10 Annotated Master Studies & Custom Board Editor / FEN Validator** (`studies.lua`), **Adaptive Puzzle Picker, Tactical Weak-Spot Radar, Endgame Coach & Annotated `[%eval]` PGN Exporter** (`trainer.lua`), **7-Stage Bot Ladder Gauntlet & Anti-Blunder Guard** (`gauntlet.lua`), **Chess960 (0–959), King of the Hill, Three-Check & Handicap Odds variants** (`variants.lua`), **Player Elo Ladder, Titles (`NOV`–`GM`), Daily Puzzle Streak & 20 Achievements** (`profile.lua`), named opponent ELO bots (`bots.lua` + `bot_lines.lua`) & Expert-model Coach personalities (`coaches.lua` + `coach_lines.lua`, **1,270+ distinct responses**), tapered MG/EG + mobility + king-shield + rook/outpost evaluation + **leaf K+B+N/endgame cornering mop-up**, PVS + aspiration windows + lazy legality + SEE pruning + NMP + **IIR + history/improving LMR + 7th-rank pawn & check extensions + quiescence TT + `seldepth` telemetry**, and cooperative `os.clock()` / `task.wait()` frame yielding every **2,500 nodes**.
- **Interactive Workbench (`ui-lib/`, `src/ui/`):** Clean tabbed Roblox `ScreenGui` workbench (**`Play` | `Learn` | `Openings` | `Train` | `Review`** + **`? Guide`**) with a **top-bar Fullscreen toggle (`[]` / `><` or `F11`)** that expands and scales the board, sidebar, and typography cleanly to fit any screen size, a Vault-persisted **"Welcome & Learn Chess"** first-load onboarding guide, **Player Elo Badge + 20 Vault Achievements**, **Expert-Model Chess Coaches (`~1950+`), Opponent Bots (`~850`–`~1950+`) & Live 2P Room Chat** (**4 Coach Personalities** — *Sunny*, *Marco*, *Nadia*, *Rex* — always powered by the highest-rated `expert` engine regardless of opponent Bot ELO, **1,270+ non-repeating situational, streak, time-scramble & offbeat wildcard responses**, custom Coach & Bot naming in Vault, real-time move grading + Quick Chat **`Plan?` / `Why?` / `Oops!` / `GG!` / `Say...`**, switching cleanly to **Fair-Play-locked 2P Live Chat** **`GL!` / `Nice!` / `Oops!` / `GG!` / `Say...`** over HTTP or `file://`), transparent piece PNG auto-caching (`getcustomasset` + circular badge fallback), pointer drag-and-drop & click-to-move, **move premove queue**, right-click highlights & multi-arrows, keyboard shortcuts (`Left`/`Right`/`Home`/`End`/`F`/`F11`/`Z`/`H`/`N`/`B`/`Esc`), **20-Stage Interactive Learn Chess Course** (`Pieces`, `Rules`, `Mates`, `Tactics` with golden star targets, trap coaching, safe checks, castling, en passant, between-moves, square rule & deflection), **12-Course Anti-Rote Opening Repertoire & SRS Trainer** (Italian, Ruy Lopez, London, Sicilian Najdorf & Sveshnikov, French, Caro-Kann, Queen's Gambit, Catalan, King's Indian, Alien Gambit, Vienna — with 5-question strategic **Blueprints**, Guided **Tours**, Multi-Branch **Concept Drills** with 3-tier hints, off-book Stockfish/engine warnings & Vault-backed spaced repetition), **Daily Puzzle + Streak, Adaptive Puzzle Picker, Tactical Theme Weak-Spot Radar, 50-Puzzle Tactical Trainer + 3-Minute Puzzle Rush**, **14 Endgame Drills + Endgame Coach Advisor**, **7-Stage Bot Ladder Gauntlet (Bronze to Grandmaster Crown)**, **10 Annotated Master Studies (Opera Game, Immortal Game 1851, Evergreen Game 1852, Legal's Mate, Fried Liver, Byrne-Fischer 1956, Scholar's Refutation, Lucena Bridge, Reti's 1921 Study, Philidor's Legacy) + Saved Vault Chapters**, **Interactive Board Editor (place/clear pieces, turn toggle & FEN validation)**, **Anti-Blunder Guard (warns on 250+ cp drops/missed mates)**, **Coordinate Vision, Blindfold Mode & Hanging-Piece Threat Scanner**, **Opening Explorer & Live WDL Odds**, **Chess960 / KOTH / Three-Check / Odds Variants**, **Live Multi-PV Analysis** (top 3 engine lines + `seldepth`), **Post-Game "Analyze Game"** (move classifier `!!`/`!`/`★`/`BK`/`??`, accuracy % + ACPL + Perf Elo, **clickable Eval Graph sparkline**, **Annotated `[%eval]` PGN Export**, & **Mistake Drills**), **2P Relay Fair-Play Lock**, vertical eval bar, captured balance, Blitz/Rapid clocks, `SoundService` SFX, **10 Built-in Themes** (*Slate Dark*, *Classic Wood*, *Tournament Emerald*, *Midnight Blue*, *Chess.com Dark*, *Lichess Dark*, *Nord Frost*, *Dracula Purple*, *Sakura Blossom*, *Tournament Marble*), **6 Engine Playstyles** (*Balanced*, *Aggressive*, *Positional*, *Endgame*, *Tal Chaos*, *Petrosian Fortress*), and **Ctrl+K Command Palette**.
- **Mods, `writefile`/`readfile` Vault & Relay (`mods/`, `src/storage/`, `src/net/`):** Custom themes and PST weight profiles, encrypted persistence (`ChessRBLX/vault.dat` via executor `writefile`/`readfile`, with Studio `plugin:SetSetting` / shared RAM fallback) tracking **player Elo rating, 20 achievements, tactical per-theme accuracy stats, solved puzzle history, 7-Stage Gauntlet progress, Saved Study Chapters, Daily Puzzle streak, Blunder Guard setting, per-Bot matchups (`W-L-D`, win streaks), Beat-Coach Boss records (`vsWins`), Coach move grades (`!!`/`!`/`★`/`??`), custom Bot/Coach names, Learn/SRS/Puzzle progress, and annotated PGN game history**, `.pgn`/`.fen` disk export/import under `chess-rblx/saves/`, saved-game browser, and an auto-polling 2-player relay supporting live **moves + two-way player chat** over HTTP (`cloudflared` / Termux / VPS) or local `file://` (`writefile`/`readfile`).
- **SDK & Bundler (`init.lua`, `tools/bundle.lua`, `dist/chess.lua`):** Clean `getgenv()` / module embedding SDK and deterministic single-file Luau bundler verified by Perft unit tests (`test/run.lua`).

## Quick Load (Roblox)

<!-- LOADSTRING_START -->
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))()
```
<!-- LOADSTRING_END -->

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
│   │   ├── bot_lines.lua        # 550+ distinct opponent bot lines & wildcard banter
│   │   ├── bots.lua             # Opponent bot ELO personas (Pip..Aegis) & 2P quick-chats
│   │   ├── coach_lines.lua      # 720+ distinct Coach responses (streaks, scrambles, wildcards)
│   │   ├── coaches.lua          # Expert-model (~1950+) Coach personalities (Sunny..Rex)
│   │   ├── evaluate.lua         # Tapered MG/EG + mobility + king-shield + outposts
│   │   ├── explorer.lua         # Opening Explorer, threat scanner & W/D/L positional report
│   │   ├── gauntlet.lua         # 7-stage Bot Ladder Gauntlet & Anti-Blunder Guard helper
│   │   ├── moves.lua            # Pseudo-legal & full legal move generation
│   │   ├── openings.lua         # Transposition-aware 303-line ECO opening & gambit detector
│   │   ├── lessons.lua          # Interactive 20-stage Learn Chess course (stars & traps)
│   │   ├── profile.lua          # Player Elo ladder, titles (NOV-GM), Daily Puzzle & 20 badges
│   │   ├── repertoire.lua       # Anti-rote 12-course opening blueprints, branches & SRS
│   │   ├── puzzles.lua          # Curated 50-puzzle tactical bank & 14 endgame drills
│   │   ├── studies.lua          # 10 Annotated Master Studies, user chapters & Board Editor FEN builder
│   │   ├── trainer.lua          # Adaptive puzzle picker, theme stats, endgame coach & [%eval] PGN
│   │   ├── variants.lua         # Chess960 (0-959), King of the Hill, Three-Check & Handicap Odds
│   │   ├── search.lua           # PVS + aspiration + IIR + qsearch TT + NMP/LMR + 2500-node yield
│   │   ├── fen.lua              # SAN/UCI notation & PGN import/export
│   │   └── engine.lua           # Public engine API, analysis, draw rules, presets, Perft
│   ├── net/
│   │   └── relay.lua            # 2P relay adapter (HTTP + local file:// writefile/readfile)
│   ├── storage/
│   │   └── storage.lua          # Encrypted vault + writefile/readfile helpers
│   └── ui/
│       ├── app.lua              # ScreenGui workbench (eval bar, clocks, review, SFX)
│       ├── assets.lua           # Auto-caching PNG loader (getcustomasset -> chess-rblx/assets/)
│       ├── board.lua            # Interactive 8x8 board view, drag-drop, arrows & picker
│       └── palette.lua          # Ctrl+K Command Palette ("Find a command")
├── assets/
│   └── pieces/                  # 12 transparent 128x128 Staunton piece PNGs (wK..bP)
├── ui-lib/
│   └── window.lua               # Lightweight draggable & resizable ScreenGui window manager
├── mods/
│   ├── registry.lua             # Runtime registry for themes & PST weight profiles
│   ├── themes.lua               # 10 themes (Slate, Wood, Emerald, Midnight, Chess.com, Lichess, Nord, Dracula, Sakura, Marble)
│   └── weights.lua              # 6 PST profiles (Balanced, Aggressive, Positional, Endgame, Tal Chaos, Petrosian Fortress)
├── tools/
│   ├── bundle.lua               # Deterministic single-file bundler -> dist/chess.lua
│   ├── uci_engine.lua           # Standard UCI protocol wrapper for Stockfish & GUIs
│   ├── eval_features.lua        # Exact 475-dim sparse feature extractor & weight patcher
│   ├── arena.lua                # Headless tactical suite & self-play SPRT Elo gauntlet
│   └── train_stockfish.py       # Stockfish-labeled Texel Adam trainer & UCI match runner
├── test/
│   └── run.lua                  # Headless Perft, Zobrist, FEN/PGN, search, UI & bundle suite
├── examples/
│   ├── relay_server/
│   │   └── server.py            # Zero-dependency Python 3 2P relay server (PC & Termux)
│   └── embedding/
│       ├── host_script.lua      # Roblox LocalScript / getgenv() embedding example
│       └── headless_bot.lua     # Standalone headless Luau/Lua engine example
└── dist/
    ├── chess.lua                # Deterministic single-file Luau build
    └── chess.manifest.json      # Module hashes & source line mapping
```

## 2-Player Relay Quickstart (Cloudflare Quick Tunnel & Termux)

The fastest way to play 2-player online without port forwarding is the bundled Python relay + **Cloudflare Quick Tunnels (`cloudflared`)** — see [docs/RELAY_TUTORIAL.md](docs/RELAY_TUTORIAL.md) for the full guide.

**PC / Mac / Linux:**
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

Copy the printed `https://*.trycloudflare.com` URL (valid as long as the terminal stays open), then on both Roblox clients open **`Ctrl+K`**:
1. **`Relay: Configure Relay Server URL...`** → paste the tunnel URL (auto-saved to `vault.dat`).
2. **`Relay: Set Relay Room ID...`** → enter the same room name (e.g., `match-1`).
3. **`Relay: Set Relay Player ID...`** → `white` on White, `black` on Black (plus `Swap Player Side` on Black).
4. **`Relay: Switch to 2-Player Relay Mode`** → moves automatically send and auto-poll!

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

Available SDK methods: `sdk.Search(fenOrPos, opts)`, `sdk.Analyze(fenOrPos, opts)`, `sdk.DetectOpening(moves, startFEN, uptoPly)`, `sdk.GetProfile()`, `sdk.StartDailyPuzzle()`, `sdk.PickAdaptivePuzzle(themeFilter)`, `sdk.GetThemeStats()`, `sdk.EndgameCoach(fenOrPos)`, `sdk.ExportAnnotatedPGN(moves, startFEN, reviewData, result)`, `sdk.StartVariant(id, seed)`, `sdk.ToggleThreatScanner(flag)`, `sdk.ExploreOpenings(fenOrPos, limit)`, `sdk.GetPositionalReport(fenOrPos)`, `sdk.EnterBoardEditor(fromCurrent)`, `sdk.ExitBoardEditor(applyToGame)`, `sdk.EditorPlacePiece(sqOrName, pieceCode)`, `sdk.StartStudy(idOrIdx)`, `sdk.StepStudy(delta)`, `sdk.SaveStudyChapter(title)`, `sdk.StartGauntletMatch(stageIdx)`, `sdk.GetGauntletStatus()`, `sdk.ToggleBlunderGuard(flag)`, `sdk.SetPreset(id)`, `sdk.SetBot(idOrIdx)`, `sdk.SetBotName(customName)`, `sdk.GetBotChat()`, `sdk.SetCoach(idOrIdx)`, `sdk.SetCoachName(customName)`, `sdk.GetCoachChat()`, `sdk.AskCoach(question)`, `sdk.ChallengeCoach(coachIdOrIdx)`, `sdk.GetCareerStats()`, `sdk.ToggleBotChat(flag)`, `sdk.SendChat(text, quickId)`, `sdk.PollChat()`, `sdk.GetChatHistory()`, `sdk.SetTheme(id)`, `sdk.SetWeights(id)`, `sdk.FlipSide()`, `sdk.ToggleAnalysis()`, `sdk.ImportFEN(fen)`, `sdk.ImportPGN(pgn)`, `sdk.ExportPGN(game)`, `sdk.ToggleFullscreen(flag)`, `sdk.Toggle()`, `sdk.Unload()`.

## License

Licensed under the [MIT License](LICENSE).
