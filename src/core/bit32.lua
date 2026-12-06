--!optimize 2
-- src/core/bit32.lua
-- 32-bit unsigned bitwise helpers.
-- Uses native `bit32` when present (Roblox Luau), otherwise a pure-Lua fallback
-- so the engine also runs in LuaJIT / standalone Luau / Lua 5.1+ environments.
local native = bit32
if not native then
	-- Pure-Lua 32-bit unsigned implementation (only used off-Roblox).
	local MOD = 4294967296
	local function u(x) return x % MOD end
	local function band(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) and (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bor(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) or (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bxor(a, b)
		a, b = u(a), u(b)
		local r, m = 0, 1
		for _ = 0, 31 do
			if (a % 2 == 1) ~= (b % 2 == 1) then r = r + m end
			a, b, m = (a - a % 2) / 2, (b - b % 2) / 2, m * 2
		end
		return r
	end
	local function bnot(a) return u(-1 - u(a)) end
	local function lshift(a, n)
		if n >= 32 then return 0 end
		return u(u(a) * (2 ^ n))
	end
	local function rshift(a, n)
		a = u(a)
		if n >= 32 then return 0 end
		return math.floor(a / (2 ^ n))
	end
	native = { band = band, bor = bor, bxor = bxor, bnot = bnot, lshift = lshift, rshift = rshift }
end

local M = {}
M.band = native.band
M.bor = native.bor
M.bxor = native.bxor
M.bnot = native.bnot
M.lshift = native.lshift
M.rshift = native.rshift
return M
