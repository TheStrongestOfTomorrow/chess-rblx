--!optimize 2
-- examples/embedding/host_script.lua
-- Example Roblox host LocalScript / executor loader demonstrating how to embed
-- Chess.rblx via getgenv() or loader arguments, register custom themes/PST mods,
-- configure an optional 2-player HTTP relay, and listen to game hooks.

local CHESS_URL = "https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/dist/chess.lua"

-- Option 1: Configure via getgenv() before loading (clean ProjectUAI style)
local env = (type(getgenv) == "function" and getgenv()) or _G
env.CHESS_RBLX_CONTEXT = {
	preset = "strong",
	theme = "obsidian_gold",
	weights = "balanced",
	vaultFolder = "ChessRBLX_Vault",
	vaultSecret = "optional-local-passphrase",
	mods = {
		themes = {
			{
				id = "obsidian_gold",
				name = "Obsidian Gold",
				lightSq = { 235, 224, 198 },
				darkSq = { 92, 82, 74 },
				selectSq = { 246, 212, 92 },
				legalDot = { 218, 172, 62 },
				captureRing = { 225, 75, 65 },
				lastMove = { 172, 152, 88 },
				checkSq = { 228, 68, 68 },
				windowBg = { 18, 18, 22 },
				panelBg = { 26, 26, 32 },
				surfaceBg = { 36, 36, 44 },
				border = { 76, 68, 52 },
				accent = { 224, 178, 72 },
				text = { 244, 240, 232 },
				mutedText = { 168, 162, 152 },
				whitePiece = { 255, 252, 244 },
				blackPiece = { 24, 22, 20 },
			},
		},
	},
	hooks = {
		onMove = function(ev)
			print(string.format("[Host] Move played: %s (%s)", ev.san, ev.uci))
		end,
		onGameOver = function(result)
			print("[Host] Game finished:", result)
		end,
	},
}

-- Load single-file bundle from GitHub (or pass context table directly to loadstring()(...))
local sdk = loadstring(game:HttpGet(CHESS_URL))()

-- Programmatic SDK control after mount:
-- sdk.SetPreset("expert")
-- sdk.ImportFEN("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
-- sdk.Toggle()
-- sdk.Unload()
return sdk
