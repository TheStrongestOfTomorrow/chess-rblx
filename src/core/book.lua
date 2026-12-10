--!optimize 2
-- src/core/book.lua
-- Built-in opening book with two layers keyed by 3-field FEN prefix:
--   1. Sound Mainline & Anti-Trap theory (default for Balanced / Strong / Expert)
--   2. Sharp Gambit lines (Alien, Martian, Evans, King's, Smith-Morra, Nakhmanson,
--      Stafford, Halloween, Englund, etc.) enabled via opts.gambitBook or Aggressive style.
local B = require("src.core.board")
local FEN = require("src.core.fen")

local M = {}

local MAINLINE_SEQUENCES = {
	-- Start & classical 1. e4 / 1. d4 / 1. c4 / 1. Nf3 mainlines
	"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7",
	"e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6 d7c6",
	"e2e4 e7e5 g1f3 b8c6 f1b5 g8f6 e1g1",
	"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d3",
	"e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6",
	"e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3", -- anti-Petrov / sound line
	"e2e4 e7e5 g1f3 g8f6 d2d4 e5d4 e4e5",
	-- Sicilian mainlines & anti-Morra
	"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6",
	"e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6",
	"e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 e7e6",
	"e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4 b8c6",
	"e2e4 c7c5 c2c3 d7d5",
	-- French & Caro-Kann sound + Stockfish refutation vs Alien Gambit!
	"e2e4 e7e6 d2d4 d7d5 b1c3 g8f6",
	"e2e4 e7e6 d2d4 d7d5 b1d2 c7c5",
	"e2e4 e7e6 d2d4 d7d5 e4e5 c7c5 c2c3",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g3 f5g6",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7 e8f7 g1f3 c6c5", -- Stockfish refutation of Alien Gambit!
	"e2e4 c7c6 d2d4 d7d5 e4e5 c8f5",
	"e2e4 d7d5 e4d5 d8d5 b1c3 d5a5",
	-- 1. d4 mainlines + refutation vs Englund Gambit
	"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6",
	"d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6",
	"d2d4 d7d5 c2c4 d5c4 g1f3 g8f6",
	"d2d4 d7d5 g1f3 g8f6 c1f4",
	"d2d4 g8f6 c2c4 e7e6 b1c3 f8b4",
	"d2d4 g8f6 c2c4 g7g6 b1c3 f8g7",
	"d2d4 g8f6 c2c4 g7g6 b1c3 d7d5",
	"d2d4 e7e5 d4e5 b8c6 g1f3 d8e7 c1f4 e7b4 f4d2 b4b2 b1c3", -- Stockfish anti-Englund!
	-- 1. c4 & 1. Nf3
	"c2c4 e7e5 b1c3 g8f6 g2g3",
	"c2c4 c7c5 b1c3 b8c6",
	"g1f3 d7d5 d2d4 g8f6",
}

local GAMBIT_SEQUENCES = {
	-- Caro-Kann Alien & Martian Gambits
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 g8f6 e4g5 h7h6 g5f7",
	"e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5 e4g5 f5g6 g1f3 h7h6 g5e6",
	-- Evans, Nakhmanson, Fried Liver, Rousseau, Traxler
	"e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 b2b4 c5b4 c2c3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d4 e5d4 e1g1 f6e4 b1c3",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 d7d5 e4d5 f6d5 g5f7",
	"e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 f3g5 f8c5",
	"e2e4 e7e5 g1f3 b8c6 f1c4 f7f5",
	-- King's Gambit, Danish, Halloween, Stafford, Vienna Gambit
	"e2e4 e7e5 f2f4 e5f4 g1f3",
	"e2e4 e7e5 d2d4 e5d4 c2c3 d4c3 f1c4",
	"e2e4 e7e5 g1f3 b8c6 b1c3 g8f6 f3e5",
	"e2e4 e7e5 g1f3 g8f6 f3e5 b8c6",
	"e2e4 e7e5 b1c3 g8f6 f2f4 d7d5",
	-- Sicilian Smith-Morra & Wing Gambit
	"e2e4 c7c5 d2d4 c5d4 c2c3 d4c3 b1c3",
	"e2e4 c7c5 b2b4",
	-- Queen's Pawn Gambits: Blackmar-Diemer, Englund, Albin, Budapest, Benko, Marshall
	"d2d4 d7d5 e2e4 d5e4 b1c3 g8f6 f2f3",
	"d2d4 e7e5 d4e5 b8c6 g1f3 d8e7",
	"d2d4 d7d5 c2c4 e7e5",
	"d2d4 g8f6 c2c4 e7e5",
	"d2d4 g8f6 c2c4 c7c5 d4d5 b7b5",
	"d2d4 d7d5 c2c4 c7c6 b1c3 e7e6 e2e4",
}

local function fenKey(pos)
	local full = B.toFEN(pos)
	local b, s, c = full:match("^(%S+)%s+(%S+)%s+(%S+)")
	if not b then return full end
	return b .. " " .. s .. " " .. c
end
M.fenKey = fenKey

local MAIN_BOOK = nil
local GAMBIT_BOOK = nil

local function compileBook(sequences)
	local map = {}
	local bad = {}
	for i = 1, #sequences do
		local p = B.initialPosition()
		for uci in sequences[i]:gmatch("%S+") do
			local m = FEN.matchUCI(p, uci)
			if not m then
				bad[#bad + 1] = string.format("seq #%d illegal %s", i, uci)
				break
			end
			local k = fenKey(p)
			local list = map[k]
			if not list then
				list = {}
				map[k] = list
			end
			local dup = false
			for j = 1, #list do
				if list[j] == uci then dup = true break end
			end
			if not dup then
				list[#list + 1] = uci
			end
			B.applyMove(p, m)
		end
	end
	return map, bad
end

local BOOK_ERRORS = {}
local RNG_SEEDED = false

local function seedRngOnce()
	if RNG_SEEDED then return end
	RNG_SEEDED = true
	if math and type(math.randomseed) == "function" then
		pcall(function()
			local t = (os and type(os.time) == "function") and os.time() or 0
			local c = (os and type(os.clock) == "function") and math.floor(os.clock() * 1000000) or 0
			math.randomseed(t + c)
		end)
	end
end

local function ensureBooks()
	if not MAIN_BOOK then
		local b1, e1 = compileBook(MAINLINE_SEQUENCES)
		local b2, e2 = compileBook(GAMBIT_SEQUENCES)
		MAIN_BOOK = b1
		GAMBIT_BOOK = b2
		BOOK_ERRORS = {}
		for _, e in ipairs(e1) do BOOK_ERRORS[#BOOK_ERRORS + 1] = e end
		for _, e in ipairs(e2) do BOOK_ERRORS[#BOOK_ERRORS + 1] = e end
	end
	return MAIN_BOOK, GAMBIT_BOOK
end

function M.pick(pos, opts)
	opts = opts or {}
	local mainBook, gambitBook = ensureBooks()
	local k = fenKey(pos)
	local list = nil
	if opts.gambitBook then
		list = gambitBook[k] or mainBook[k]
	else
		list = mainBook[k]
	end
	if not list or #list == 0 then return nil end

	local legalCandidates = {}
	for i = 1, #list do
		local m = FEN.matchUCI(pos, list[i])
		if m then
			legalCandidates[#legalCandidates + 1] = m
		end
	end
	if #legalCandidates == 0 then return nil end

	if opts.deterministic then
		return legalCandidates[1]
	end
	seedRngOnce()
	return legalCandidates[math.random(1, #legalCandidates)]
end

function M.candidates(pos, opts)
	opts = opts or {}
	local mainBook, gambitBook = ensureBooks()
	local k = fenKey(pos)
	local src = opts.gambitBook and gambitBook[k] or mainBook[k]
	local out = {}
	if src then
		for i = 1, #src do
			local m = FEN.matchUCI(pos, src[i])
			if m then out[#out + 1] = m end
		end
	end
	return out
end

function M.validateAll()
	local mainBook, gambitBook = ensureBooks()
	local countMain, countGambit = 0, 0
	for _ in pairs(mainBook) do countMain = countMain + 1 end
	for _ in pairs(gambitBook) do countGambit = countGambit + 1 end
	return #BOOK_ERRORS == 0, BOOK_ERRORS, countMain, countGambit
end

M.MAINLINE_SEQUENCES = MAINLINE_SEQUENCES
M.GAMBIT_SEQUENCES = GAMBIT_SEQUENCES
return M
