--!optimize 2
-- src/core/zobrist.lua
-- Zobrist hashing using bit32 pairs: every key is two 32-bit unsigned ints
-- {lo, hi}. Keys are combined by XORing the lo and hi halves independently
-- so keys never lose bits to Luau's 53-bit double mantissa.
local bit = require("src.core.bit32")
local tableCreate = table.create or function(n, v)
	local t = {}
	if v ~= nil then
		for i = 1, n do t[i] = v end
	end
	return t
end

-- Deterministic xorshift32 PRNG so keys are identical across runs and bundles.
local state = 0x9E3779B9
local function rnd32()
	state = bit.bxor(state, bit.lshift(state, 13))
	state = bit.bxor(state, bit.rshift(state, 17))
	state = bit.bxor(state, bit.lshift(state, 5))
	return state
end

local function pair()
	return { lo = rnd32(), hi = rnd32() }
end

local Z = {}
Z.piece = {}
for p = -6, -1 do
	local row = tableCreate(64)
	for s = 0, 63 do row[s] = pair() end
	Z.piece[p] = row
end
for p = 1, 6 do
	local row = tableCreate(64)
	for s = 0, 63 do row[s] = pair() end
	Z.piece[p] = row
end

Z.castling = { pair(), pair(), pair(), pair() } -- WK, WQ, BK, BQ (bits 1,2,4,8)
Z.ep = tableCreate(8)
for i = 0, 7 do Z.ep[i] = pair() end
Z.side = pair()

local M = {}

function M.empty()
	return { lo = 0, hi = 0 }
end

local function xor(key, p)
	key.lo = bit.bxor(key.lo, p.lo)
	key.hi = bit.bxor(key.hi, p.hi)
end
M.xor = xor

function M.xorPiece(key, piece, sq) xor(key, Z.piece[piece][sq]) end
function M.xorCastling(key, bitIndex) xor(key, Z.castling[bitIndex]) end
function M.xorEp(key, file) xor(key, Z.ep[file]) end
function M.xorSide(key) xor(key, Z.side) end

-- Build a key from scratch for a position descriptor.
function M.compute(board, side, castling, ep)
	local key = M.empty()
	for s = 0, 63 do
		local p = board[s]
		if p ~= 0 then xor(key, Z.piece[p][s]) end
	end
	if castling and castling ~= 0 then
		for i = 0, 3 do
			if bit.band(castling, bit.lshift(1, i)) ~= 0 then
				xor(key, Z.castling[i + 1])
			end
		end
	end
	if ep and ep ~= -1 then xor(key, Z.ep[ep % 8]) end
	if side == -1 then xor(key, Z.side) end
	return key
end

-- 32-bit masked table index into a transposition table (power-of-two mask).
function M.index(key, mask)
	return bit.band(bit.bxor(key.lo, key.hi), mask)
end

function M.equal(a, b)
	return a.lo == b.lo and a.hi == b.hi
end

function M.id(key)
	return string.format("%08x%08x", key.lo, key.hi)
end

return M
