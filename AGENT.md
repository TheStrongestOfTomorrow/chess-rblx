# AGENT.md — Chess.rblx Handoff & Engineering Guide

This document preserves all architectural context, invariants, build/test procedures, and integration contracts for **`chess-rblx`** so any incoming engineer or AI agent—or another host project embedding this codebase—can take over immediately with zero guesswork.

> **CI Note:** `AGENT.md` is excluded from `.github/workflows/build.yml` (`paths-ignore`), so documentation/handoff edits never trigger bundle rebuild loops.

---

## Current handoff: UI, training and online polish

The user requested all phases of a UI/mobile, training and **client-only** online improvement roadmap and explicitly does not want Cloudflare dashboard work. Keep improvements compatible with the existing deployed Worker; do not require Worker or database changes. Work on the active feature branch and do not merge without explicit approval. The ScriptBlox submission uses the `main` bundle, so merging changes what reviewers and users load. No Cloudflare deployment is needed for the changes below.

### Current implementation and remaining work
- Bot names and IDs are unchanged. The bot and preset rating labels use rounded PR #20 six-game preset estimates (800/1320/1880/1920/2190); these are very noisy, not individual bot measurements, and beginner's anchor is assumed. Bot `elo` also feeds player profile rating updates; do not imply a validated human Elo. Recalibrate with substantially more games before making stronger claims.
- Play tab **Local 2P** starts a fresh same-device game, reusing offline two-player move/clock logic while explicitly excluding the configured relay from polling and writes. It blocks mode changes during the online queue/live Fair Play lock, and local results are recorded separately without bot Elo changes. `app.startLocalGame()` is an internal workbench method. Mock tests cover local turns, undo, resignation, rematch, Fischer 960 and online lock transitions; physical-device testing remains pending.
- Mobile bugfix: on small touch screens `src/ui/responsive.lua` starts a centered floating window (88% width, 76% height), not fullscreen. `context.autoFitTouch = false` disables fitting; `context.autoFullscreenTouch = true` opts into fullscreen. Portrait stacks the board and scrollable sidebar; landscape also scrolls the sidebar. `ui-lib/window.lua` minimizes to a separate **C** launcher while retaining game state and clocks; restore preserves fullscreen/window bounds. Touch drag/resize is viewport-constrained and tracks the initiating finger.
- `src/ui/board.lua` ignores unrelated touches during drags and resets stale post-drag click suppression on the next pointer input. `src/ui/palette.lua` and the welcome guide fit smaller windows, scroll where needed, and have touch-friendly dismissal. Keyboard shortcuts are blocked while minimized. Mock tests cover these behaviors, online Fair Play, and rotation; physical Roblox device/executor testing is still required.
- `src/ui/app.lua`: training has a collapsible advanced-tools section, solved/status/rating filters, a vault-persisted retry list cleared on a clean solve, **Retry Misses**, **Weakest Theme**, and **Continue Training** (restarts the last unfinished puzzle from its initial position), progress metrics, a touch-accessible hint button, and themed transient rows. The mock suite covers filtering, persistence, retries, and online Fair Play. Filtering does not affect the daily or adaptive puzzle selector.
- Queue card distinguishes connecting, searching and retrying; queue polling uses bounded exponential backoff. Live relay polls now report reachability/retry state with backoff; move and resignation writes report unconfirmed delivery without retrying. Persistent warnings are not cleared by later successful polls, and a reachable relay does not prove the opponent is online. Move payloads are snapshotted before async work, and room/session guards discard late responses. No Cloudflare Worker files were changed.
- Automatic retries only cover polling, not move or resignation writes or the initial join. Matchmaking poll responses may be consumed server-side; a lost response cannot necessarily be recovered client-side. The existing protocol does not guarantee delivery or persistent reconnection. Never blindly retry non-idempotent move or join requests.
- The requested roadmap is **not fully complete**: wider visual redesign, complete touch sizing/layout across tabs, training explanations and daily routines, further live-match reconciliation, accessibility polish, and real-device/two-client manual testing remain. Preserve Fair Play guards and do not imply tests ran on physical devices.
- `AGENT.md` already existed; this section is the current handoff. Older sections below may describe earlier versions; verify against code rather than assuming their feature lists or line numbers are current.

### Verification
Run `luajit tools/bundle.lua`, `luajit tools/bundle.lua --check`, then `luajit test/run.lua`. LuaJIT 2.1 via Python `lupa` is a fallback where the executable is unavailable. The mock Roblox suite does not replace testing actual Roblox executors, touch layouts, or network failure timing.

---

## 1. Project Overview

**`chess-rblx`** is a pure-Luau chess engine and interactive Roblox `ScreenGui` workbench structured in the modular **ProjectUAI** repository pattern:

- **Engine (`src/core/`):** Zero Roblox dependencies. Full legal move generation, FEN/PGN/SAN/UCI I/O, 64-bit Zobrist hashing via `bit32` `{lo, hi}` pairs, iterative-deepening negamax alpha-beta + quiescence search, mirrored Piece-Square Table (PST) evaluation, and cooperative `os.clock()` / `task.wait()` frame yielding every 2,500 nodes.
- **Workbench UI (`ui-lib/`, `src/ui/`):** Draggable and resizable `ScreenGui` window manager, interactive 8×8 board with legal-move indicators and promotion picker, and a `Ctrl+K` Command Palette (`Find a command`).
- **Extensibility & State (`mods/`, `src/storage/`, `src/net/`):** Runtime registry for board themes and custom PST evaluation weights, optional XOR-stream encrypted persistence vault (`vault.dat`), and an optional REST HTTP relay (`sendMove` / `pollMove`) for 2-player matches.
- **SDK & Single-File Distribution (`init.lua`, `tools/bundle.lua`, `dist/chess.lua`):** Host embedding API (`getgenv().CHESS_RBLX_CONTEXT` or loader args) plus a deterministic bundler that compiles all modules into a single paste/loadstring-ready Luau script (`dist/chess.lua`) with a source-line manifest (`dist/chess.manifest.json`).

---

## 2. Repository Map

| Path | Role |
| :--- | :--- |
| `init.lua` | Entrypoint & embedding SDK (`boot`, singleton slot `__ChessRBLXClient`, headless vs Roblox auto-detection). Must declare `local VERSION = "..."`. |
| `src/core/bit32.lua` | 32-bit unsigned bitwise helpers (`band`, `bor`, `bxor`, `bnot`, `lshift`, `rshift`). Uses native Luau `bit32` on Roblox, pure-Lua fallback elsewhere. |
| `src/core/zobrist.lua` | Deterministic PRNG Zobrist keys as `{lo, hi}` 32-bit pairs (`compute`, `xor*`, `index`, `equal`). |
| `src/core/board.lua` | Position model, 0..63 square helpers, FEN import/export, incremental `make`/`unmake`/`applyMove`, `isSquareAttacked`, `findKing`. |
| `src/core/book.lua` | Compact opening book keyed by 4-field FEN prefix (`Book.pick`). |
| `src/core/moves.lua` | `pseudo` and `legal` move generation (double pawn push, en-passant, castling under/through check checks, all 4 promotions). |
| `src/core/openings.lua` | Transposition-aware ECO Opening & Gambit detector (`Openings.detect`, `Openings.lookupPosition`) keyed by 3-field FEN prefix. |
| `src/core/evaluate.lua` | Tapered MG/EG Material + PST + piece mobility + MG king pawn-shield + rook open/7th + knight outposts + defended passed pawns + bishop pair + pawn structure. |
| `src/core/search.lua` | Iterative-deepening PVS negamax, aspiration windows, lazy legality, SEE ordering/pruning, delta-pruned quiescence, TT mate normalization, check extensions, NMP, LMR, countermoves, PV extraction, 2,500-node yielding. |
| `src/core/fen.lua` | `toSAN`, `matchSAN`, `toUCI`, `matchUCI`, `exportPGN`, `importPGN` (handles PGN headers, `{comments}`, nested `(variations)`, NAGs). |
| `src/core/engine.lua` | Public engine facade (`PRESETS`, `search`, `analyze`, `see`, `detectOpening`, `gameStatus` with threefold & insufficient material, `perft`, `divide`, board/FEN/PGN/book exports). |
| `ui-lib/window.lua` | Draggable & resizable `ScreenGui` window manager (`createWindow`, `applyTheme`, `track`, `destroy`). |
| `src/ui/assets.lua` | Auto-caching PNG piece loader (`getcustomasset`/`getsynasset` + `writefile`/`isfile`/`makefolder` -> `chess-rblx/assets/`), safe Studio fallback. |
| `src/ui/board.lua` | Interactive 8×8 board grid, `ImageLabel` piece PNGs / `theme.pieceImages` overrides / circular badge fallback, drag-and-drop, hint arrows, promotion picker modal. |
| `src/ui/palette.lua` | `Ctrl+K` full-list scrollable fuzzy Command Palette with keyboard navigation, dynamic submenus (`openSubmenu`), and inline text-prompt mode. |
| `src/ui/app.lua` | Workbench orchestrator wiring board, eval bar, live ECO opening/gambit banner, live Analysis Mode & full-game review, `Flip Side` (player swap + rotation), `Level` picker, clocks, captured strip, review stepping (`\|< < > >\|`), SFX, async bot search, `writefile`/`readfile` saves, relay auto-polling, and palette. |
| `mods/themes.lua` | Built-in color themes (`slate_dark`, `classic_wood`, `emerald`, `midnight`). |
| `mods/weights.lua` | Built-in PST evaluation profiles (`balanced`, `aggressive`, `positional`, `endgame`). |
| `mods/registry.lua` | Runtime mod registry (`registerTheme`, `registerWeights`, `applyMods`, `getTheme`, `getWeights`). |
| `src/storage/storage.lua` | Encrypted vault (`executor_fs` / `lua_io` / `memory`), `createFS` (`writefile`/`readfile` helpers), deterministic JSON codec, V1 XOR-stream cipher. |
| `src/net/relay.lua` | Optional 2-player relay client (`HTTP` via `request()`/`HttpService` + `file://` local `writefile`/`readfile` mode). |
| `examples/relay_server/server.py` | Zero-dependency Python 3 2P HTTP relay server for PC & Android Termux (`cloudflared` Quick Tunnel ready). |
| `docs/RELAY_TUTORIAL.md` | Full 2-player relay tutorial (`cloudflared`, Termux, `file://`, API spec). |
| `tools/bundle.lua` | Deterministic bundler (`mods/` + `src/` + `ui-lib/` + `init.lua` → `dist/chess.lua` + `dist/chess.manifest.json`). Supports `--check`. |
| `tools/uci_engine.lua` | Standard UCI chess engine interface for `luajit` / Stockfish match runners & GUIs. |
| `tools/eval_features.lua` | Extracts 475-dim sparse features matching `src/core/evaluate.lua` 1:1 & patches trained weights back into Lua. |
| `tools/arena.lua` | Headless tactical/NPS benchmark & paired self-play SPRT Elo gauntlet. |
| `tools/train_stockfish.py` | Stockfish-distilled Texel evaluation trainer, quiet-position generator, and Stockfish UCI Elo calibration runner. |
| `test/run.lua` | Headless Perft + Zobrist + FEN/PGN + tactics + 2,500-node yield + mods/vault/relay + SDK + `dist/chess.lua` test suite. |
| `examples/embedding/` | `host_script.lua` (Roblox `getgenv()` embedding) and `headless_bot.lua` (CLI/ServerScript usage). |
| `.github/workflows/build.yml` | CI workflow: runs `luajit test/run.lua`, builds `dist/chess.lua`, updates `README.md` loadstring block, pushes to `main`. |
| `.github/workflows/elo-benchmark.yml` | PR & manual workflow running tactical benchmarks + Stockfish UCI calibration & self-play Elo comparison. |
| `.github/workflows/train-stockfish.yml` | Manual GitHub Action that labels quiet positions with Stockfish, runs Texel Adam training, validates Elo gain, and opens a PR. |

---

## 3. Critical Engineering Invariants (Do Not Break)

1. **Strict Luau Syntax Compatibility:**
   - All modules begin with `--!optimize 2`.
   - **Never use Lua 5.3+ bitwise operators (`&`, `|`, `~`, `<<`, `>>`)** — Luau treats them as syntax errors. Always go through `require("src.core.bit32")`.
   - **Never use deprecated Lua 5.1 globals** (`getfenv`, `setfenv`, `unpack`, `table.getn`, `math.mod`, `string.gfind`, `newproxy`).
   - Use local `tableCreate = table.create or ...` for hot array allocations so code gets Luau pre-allocation while remaining runnable under LuaJIT/Lua 5.1.

2. **Bundler Module Contract (`tools/bundle.lua`):**
   - `tools/bundle.lua` collects **all** `.lua` files under `mods/`, `src/`, and `ui-lib/`. Do not drop scratch `.lua` files inside those three directories—they will be bundled into `dist/chess.lua`.
   - Every module must use dot-separated `require("src.core.board")` IDs and end with `return <export>`. Inside `dist/chess.lua`, each module is wrapped in `function(require) ... end` and receives `__CHESS_REQUIRE`, allowing string `require` to work inside Roblox LocalScripts.
   - The bundle build must remain **100% deterministic** (lexicographically sorted module IDs, zero timestamps, dual-32 FNV-1a content hashes).

3. **Chess Engine Representation (`src/core/`):**
   - **Squares:** `0..63` (`sq = rank * 8 + file`, `a1 = 0`, `h8 = 63`).
   - **Pieces:** Signed integers (`0` empty; White `+1..+6`; Black `-1..-6` for `P, N, B, R, Q, K`). Always check piece types via `B.typeOf(p)`, **never** raw `p == P_KING` or `p == P_PAWN` (which silently breaks for Black pieces).
   - **PST Orientation (`src/core/evaluate.lua`):** PST arrays are written in visual FEN layout (rank 8 at indices `1..8`, rank 1 at `57..64`). White looks up `bit.bxor(s, 56) + 1`; Black looks up `s + 1`. Do not replace this with `63 - s`.
   - **Zobrist Keys (`src/core/zobrist.lua`):** Stored as `{lo, hi}` pairs (two 32-bit unsigned integers) so 64-bit keys never truncate in Luau's 53-bit float mantissa. Any change to `board.make`/`board.unmake` must keep `pos.key` identical to `Zob.compute(pos.board, pos.side, pos.castling, pos.ep)`.
   - **Search Cancellation & Yielding (`src/core/search.lua` & `src/ui/app.lua`):** `search()` checks `os.clock()` every `yieldEvery` (default `2500`) nodes and calls `task.wait()` when `frameBudget` (`0.008s`) elapses. `src/ui/app.lua` guards async bot replies with an incrementing `searchToken` so `newGame`, `undo`, `importFEN`, `importPGN`, or `unload` immediately invalidates any in-flight search.

4. **Clean Unload & Dynamic Host Detection:**
   - Core modules (`src/core/*`, `mods/*`) must never reference Roblox globals unconditionally.
   - `ui-lib/window.lua` and `src/ui/*` must track all `RBXScriptConnection` handles via `win.track(conn)` so `sdk.Unload()` cleanly tears down the `ScreenGui`, listeners, and `getgenv().__ChessRBLXClient` / `getgenv().ChessRBLX` globals.

---

## 4. Build & Test Verification

Always run the test suite and re-bundle whenever `init.lua`, `src/`, `ui-lib/`, or `mods/` changes:

```bash
# 1. Run full Perft, Zobrist, FEN/PGN, search, vault, relay, and SDK tests
luajit test/run.lua

# 2. Rebuild deterministic single-file Roblox bundle + manifest
luajit tools/bundle.lua

# 3. Verify dist/chess.lua is in sync and passes bundle execution tests
luajit tools/bundle.lua --check
luajit test/run.lua
```

### Perft Ground Truth Checked by `test/run.lua`
- **Startpos:** d1=`20`, d2=`400`, d3=`8,902`, d4=`197,281`
- **Kiwipete:** d1=`48`, d2=`2,039`, d3=`97,862`
- **Position 3 (en-passant pin & promos):** d1=`14`, d2=`191`, d3=`2,812`, d4=`43,238`
- **Position 4 (castles & check promos):** d1=`6`, d2=`264`, d3=`9,467`
- **Position 5:** d1=`44`, d2=`1,486`, d3=`62,379`

*(If working in a sandbox without a system `luajit` binary, Python's `lupa` package with `lupa.luajit21` runs both `tools/bundle.lua` and `test/run.lua` directly against real LuaJIT 2.1.)*

---

## 5. Handoff / Embedding Guide (Integrating Into Another Project)

### Embedding in Roblox (e.g., ProjectUAI or a Host Script)
Configure `getgenv().CHESS_RBLX_CONTEXT` (or pass a table directly to the loaded `dist/chess.lua` chunk):

```lua
local sdk = loadstring(game:HttpGet("https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"))({
    preset = "strong",          -- beginner | casual | intermediate | strong | expert
    theme = "slate_dark",       -- built-in or custom mod id
    weights = "balanced",       -- built-in or custom PST id
    headless = false,           -- set true to run engine-only without ScreenGui
    vaultSecret = "passphrase", -- optional encryption key for vault.dat
    relayConfig = {             -- optional 2P HTTP relay
        baseUrl = "https://relay.example.com",
        roomId = "room-1",
        playerId = "white",
    },
    mods = {
        themes = { ... },
        weights = { ... },
    },
    hooks = {
        onMove = function(ev) end,       -- { san, uci, fen, status }
        onGameOver = function(result) end,
        onUnload = function() end,
    },
})
```

### Runtime SDK Methods
- `sdk.Search(fenOrPos, opts)` → `bestMove, score, nodes, depthReached, pv`
- `sdk.Analyze(fenOrPos, opts)` → `{ bestMove, bestUCI, bestSAN, score, whiteScore, nodes, depth, pv, pvSAN }`
- `sdk.DetectOpening(moves, startFEN, uptoPly)` → `{ eco, name, ply, matchedPly }`
- `sdk.ImportFEN(fen)` / `sdk.ImportPGN(pgn)` / `sdk.ExportPGN(game)`
- `sdk.SetPreset(id)` / `sdk.SetTheme(id)` / `sdk.SetWeights(id)` / `sdk.FlipSide()` / `sdk.ToggleAnalysis()`
- `sdk.Toggle()` — toggles `ScreenGui` visibility
- `sdk.Unload()` — cancels search, saves vault, destroys UI, clears globals
- `sdk.Engine`, `sdk.Mods`, `sdk.Storage`, `sdk.Relay`, `sdk.Vault`, `sdk.App`

### Common Extension Points
- **Add a Command Palette entry:** Append an item to `buildCommands()` in `src/ui/app.lua` (`{ category, label, keywords, run }` or `prompt = { title, placeholder, submit }`).
- **Add a board theme or PST profile:** Add to `mods/themes.lua` or `mods/weights.lua`, or call `Mods.registerTheme(...)` / `Mods.registerWeights(...)` at runtime.
- **Swap 2P Relay transport:** Pass `relayConfig.transport = function(req) ... return ok, status, body end` to `Relay.create` / `CHESS_RBLX_CONTEXT`.

---

## 6. CI / Automation Notes

- **`.github/workflows/build.yml`** runs on pushes/PRs to `main` (ignoring `dist/**`, `README.md`, `LICENSE`, `AGENT.md`): installs `luajit`, verifies `test/run.lua` and `tools/bundle.lua`, updates `dist/` + `README.md` on `main`, and pushes as `github-actions[bot]`.
- **`.github/workflows/elo-benchmark.yml`** runs on PRs touching `src/core/**`, `mods/**`, or `tools/**`: installs `luajit`, `stockfish`, and **`fastchess`**, verifies `fastchess --compliance` + 475-dim sparse features + tactical suite, calibrates all 5 bot presets (`beginner`..`expert`) against Stockfish + internal ladder (`--calibrate-presets --require-fastchess`) using **`tools/openings.epd` (`order=random -repeat`)**, plays a Fastchess SPRT self-play match (`PR` vs `origin/main`), and posts the summary table as a PR comment.
- **`.github/workflows/train-stockfish.yml`** runs automatically every **Monday & Saturday at `00:00 UTC` (`05:30 AM IST`)** and on manual `workflow_dispatch`: caches and incrementally grows `.cache/sf_dataset.jsonl` (`+3,000` fresh positions/run up to `60,000`), distills Stockfish evaluations via Adam Texel tuning (`tools/train_stockfish.py`), runs Fastchess self-play + Stockfish gates with randomized `tools/openings.epd`, verifies `test/run.lua` + `tools/bundle.lua`, and pushes updated `src/core/evaluate.lua` + `dist/chess.lua` directly to `main` (Option B, with PR fallback if protected).
