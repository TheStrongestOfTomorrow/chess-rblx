# chess-rblx

A pure-Luau chess engine and interactive Roblox `ScreenGui` workbench built in the modular **ProjectUAI** repository style (`init.lua`, `src/`, `ui-lib/`, `mods/`, `tools/`, `test/`, `dist/`).

- **Pure-Luau Engine (`src/core/`):** `--!optimize 2`, native `bit32` operations (with pure-Lua fallback off-Roblox), `table.create` pre-allocations, full legal move generation (castling, en passant, underpromotions), FEN & PGN import/export, 64-bit Zobrist hashing (`bit32` `{lo, hi}` pairs), iterative-deepening negamax alpha-beta + quiescence search, PST evaluation, and cooperative `os.clock()` / `task.wait()` frame yielding every **2,500 nodes**.
- **Interactive Workbench (`ui-lib/`, `src/ui/`):** Draggable & resizable `ScreenGui` board, legal move dots/capture rings, promotion picker, board flip, move history, and a **Ctrl+K Command Palette** (`Find a command`) for switching ELO presets, flipping the board, importing FEN/PGN, swapping themes/PST mods, configuring a 2P HTTP relay, or cleanly unloading.
- **Mods, Vault & Relay (`mods/`, `src/storage/`, `src/net/`):** Custom board color themes and PST weight profiles, optional encrypted local persistence (`vault.dat`) for PGN history & settings, and an optional HTTP relay adapter (`sendMove` / `pollMove`) for 2-player matches.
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
│       └── build.yml            # CI: LuaJIT Perft tests -> bundle -> README update -> push
├── init.lua                     # Entrypoint & getgenv()/module embedding SDK
├── README.md
├── src/
│   ├── core/
│   │   ├── bit32.lua            # Native bit32 wrapper + pure-Lua fallback
│   │   ├── zobrist.lua          # Bit32 {lo, hi} Zobrist hash table keys
│   │   ├── board.lua            # Position model, FEN I/O, make/unmake, attack detection
│   │   ├── moves.lua            # Pseudo-legal & full legal move generation
│   │   ├── evaluate.lua         # Material + mirrored PST + pawn structure evaluation
│   │   ├── search.lua           # ID alpha-beta + quiescence + TT + 2500-node yielding
│   │   ├── fen.lua              # SAN/UCI notation & PGN import/export
│   │   └── engine.lua           # Public engine API, ELO presets, Perft/divide
│   ├── net/
│   │   └── relay.lua            # Optional HTTP relay adapter (sendMove / pollMove)
│   ├── storage/
│   │   └── storage.lua          # Optional encrypted local vault (PGN history & settings)
│   └── ui/
│       ├── app.lua              # ScreenGui workbench orchestrator
│       ├── assets.lua           # Auto-caching PNG loader (getcustomasset -> chess-rblx/assets/)
│       ├── board.lua            # Interactive 8x8 board view & promotion picker
│       └── palette.lua          # Ctrl+K Command Palette ("Find a command")
├── assets/
│   └── pieces/                  # 12 transparent 128x128 Staunton piece PNGs (wK..bP)
├── ui-lib/
│   └── window.lua               # Lightweight draggable & resizable ScreenGui window manager
├── mods/
│   ├── registry.lua             # Runtime registry for themes & PST weight profiles
│   ├── themes.lua               # Built-in color themes (Slate Dark, Wood, Emerald, Midnight)
│   └── weights.lua              # Built-in PST profiles (Balanced, Aggressive, Positional, Endgame)
├── tools/
│   └── bundle.lua               # Deterministic single-file bundler -> dist/chess.lua
├── test/
│   └── run.lua                  # Headless Perft, Zobrist, FEN/PGN, search & bundle test suite
├── examples/
│   └── embedding/
│       ├── host_script.lua      # Roblox LocalScript / getgenv() embedding example
│       └── headless_bot.lua     # Standalone headless Luau/Lua engine example
└── dist/
    ├── chess.lua                # Deterministic single-file Luau build
    └── chess.manifest.json      # Module hashes & source line mapping
```

## Running Tests & Building

```bash
# Run headless Perft (Startpos depth 1-4, Kiwipete, Pos 3-5), FEN/PGN, search & vault tests
luajit test/run.lua

# Build deterministic single-file Roblox bundle -> dist/chess.lua
luajit tools/bundle.lua

# Verify dist/chess.lua matches current sources
luajit tools/bundle.lua --check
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

Available SDK methods: `sdk.Search(fenOrPos, opts)`, `sdk.SetPreset(id)`, `sdk.SetTheme(id)`, `sdk.SetWeights(id)`, `sdk.ImportFEN(fen)`, `sdk.ImportPGN(pgn)`, `sdk.ExportPGN(game)`, `sdk.Toggle()`, `sdk.Unload()`.

## License

Licensed under the [MIT License](LICENSE).
