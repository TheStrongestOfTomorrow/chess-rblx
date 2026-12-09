--!optimize 2
-- src/storage/storage.lua
-- Optional encrypted/local persistence vault for PGN history & settings, plus
-- general executor writefile/readfile/isfile/makefolder helpers for .pgn/.fen
-- exports and local file relay transport.
local bit = require("src.core.bit32")

local M = {}

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_REV = {}
for i = 1, 64 do
	B64_REV[string.sub(B64, i, i)] = i - 1
end

local function lookupGlobal(name, envOverride)
	if type(envOverride) == "table" and envOverride[name] ~= nil then
		return envOverride[name]
	end
	local v = rawget(_G, name)
	if v ~= nil then return v end
	if type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" and g[name] ~= nil then
			return g[name]
		end
	end
	return nil
end

local function b64Encode(data)
	local out = {}
	local len = #data
	for i = 1, len, 3 do
		local b1 = string.byte(data, i)
		local b2 = string.byte(data, i + 1)
		local b3 = string.byte(data, i + 2)
		local n = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
		local c1 = bit.band(bit.rshift(n, 18), 63) + 1
		local c2 = bit.band(bit.rshift(n, 12), 63) + 1
		local c3 = bit.band(bit.rshift(n, 6), 63) + 1
		local c4 = bit.band(n, 63) + 1
		out[#out + 1] = string.sub(B64, c1, c1)
		out[#out + 1] = string.sub(B64, c2, c2)
		out[#out + 1] = b2 and string.sub(B64, c3, c3) or "="
		out[#out + 1] = b3 and string.sub(B64, c4, c4) or "="
	end
	return table.concat(out)
end

local function b64Decode(str)
	str = str:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #str, 4 do
		local c1 = B64_REV[string.sub(str, i, i)]
		local c2 = B64_REV[string.sub(str, i + 1, i + 1)]
		if not c1 or not c2 then break end
		local ch3 = string.sub(str, i + 2, i + 2)
		local ch4 = string.sub(str, i + 3, i + 3)
		local c3 = B64_REV[ch3] or 0
		local c4 = B64_REV[ch4] or 0
		local n = c1 * 262144 + c2 * 4096 + c3 * 64 + c4
		out[#out + 1] = string.char(bit.band(bit.rshift(n, 16), 255))
		if ch3 ~= "=" then
			out[#out + 1] = string.char(bit.band(bit.rshift(n, 8), 255))
		end
		if ch4 ~= "=" then
			out[#out + 1] = string.char(bit.band(n, 255))
		end
	end
	return table.concat(out)
end

-- Lightweight stream-cipher (xorshift32 keystream seeded from passphrase hash + salt).
local function deriveSeed(key, salt)
	local h = 0x811C9DC5
	local combined = tostring(salt) .. ":" .. tostring(key)
	for i = 1, #combined do
		h = bit.bxor(h, string.byte(combined, i))
		h = (h * 16777619) % 4294967296
	end
	if h == 0 then h = 0x9E3779B9 end
	return h
end

local function xorStream(data, key, salt)
	local s = deriveSeed(key, salt)
	local out = {}
	for i = 1, #data do
		s = bit.bxor(s, bit.lshift(s, 13))
		s = bit.bxor(s, bit.rshift(s, 17))
		s = bit.bxor(s, bit.lshift(s, 5))
		local k = bit.band(s, 255)
		out[i] = string.char(bit.bxor(string.byte(data, i), k))
	end
	return table.concat(out)
end

function M.encrypt(plainText, passphrase)
	if not passphrase or passphrase == "" then
		return "PLAIN:" .. b64Encode(plainText)
	end
	local salt = string.format("%08x", deriveSeed(passphrase, #plainText))
	local cipher = xorStream(plainText, passphrase, salt)
	return "V1:" .. salt .. ":" .. b64Encode(cipher)
end

function M.decrypt(payload, passphrase)
	if type(payload) ~= "string" then return nil, "invalid payload" end
	if payload:sub(1, 6) == "PLAIN:" then
		return b64Decode(payload:sub(7))
	end
	local salt, body = payload:match("^V1:([^:]+):(.+)$")
	if not salt or not body then
		return nil, "unknown vault format"
	end
	if not passphrase or passphrase == "" then
		return nil, "passphrase required"
	end
	return xorStream(b64Decode(body), passphrase, salt)
end

-- Minimal deterministic JSON-like serializer for flat/nested config & history tables.
local function escapeStr(s)
	return (s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t"))
end

local function isArray(t)
	local count = 0
	for k in pairs(t) do
		if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false end
		count = count + 1
	end
	return count == #t
end

local function encodeValue(v)
	local tv = type(v)
	if tv == "nil" then return "null"
	elseif tv == "boolean" then return v and "true" or "false"
	elseif tv == "number" then return tostring(v)
	elseif tv == "string" then return '"' .. escapeStr(v) .. '"'
	elseif tv == "table" then
		if isArray(v) then
			local parts = {}
			for i = 1, #v do parts[i] = encodeValue(v[i]) end
			return "[" .. table.concat(parts, ",") .. "]"
		else
			local keys = {}
			for k in pairs(v) do
				if type(k) == "string" then keys[#keys + 1] = k end
			end
			table.sort(keys)
			local parts = {}
			for i = 1, #keys do
				local k = keys[i]
				parts[#parts + 1] = '"' .. escapeStr(k) .. '":' .. encodeValue(v[k])
			end
			return "{" .. table.concat(parts, ",") .. "}"
		end
	end
	return "null"
end

local function decodeValue(str, pos)
	pos = pos or 1
	local function skipWs()
		local _, e = str:find("^%s*", pos)
		if e then pos = e + 1 end
	end
	skipWs()
	local ch = string.sub(str, pos, pos)
	if ch == '"' then
		pos = pos + 1
		local out = {}
		while pos <= #str do
			local c = string.sub(str, pos, pos)
			if c == '"' then
				return table.concat(out), pos + 1
			elseif c == "\\" then
				local nxt = string.sub(str, pos + 1, pos + 1)
				if nxt == "n" then out[#out + 1] = "\n"
				elseif nxt == "r" then out[#out + 1] = "\r"
				elseif nxt == "t" then out[#out + 1] = "\t"
				else out[#out + 1] = nxt end
				pos = pos + 2
			else
				out[#out + 1] = c
				pos = pos + 1
			end
		end
		error("unterminated string")
	elseif ch == "{" then
		pos = pos + 1
		local obj = {}
		skipWs()
		if string.sub(str, pos, pos) == "}" then return obj, pos + 1 end
		while pos <= #str do
			local k
			k, pos = decodeValue(str, pos)
			skipWs()
			if string.sub(str, pos, pos) ~= ":" then error("expected ':'") end
			pos = pos + 1
			local val
			val, pos = decodeValue(str, pos)
			obj[k] = val
			skipWs()
			local sep = string.sub(str, pos, pos)
			if sep == "}" then return obj, pos + 1 end
			if sep ~= "," then error("expected ',' or '}'") end
			pos = pos + 1
		end
	elseif ch == "[" then
		pos = pos + 1
		local arr = {}
		skipWs()
		if string.sub(str, pos, pos) == "]" then return arr, pos + 1 end
		while pos <= #str do
			local val
			val, pos = decodeValue(str, pos)
			arr[#arr + 1] = val
			skipWs()
			local sep = string.sub(str, pos, pos)
			if sep == "]" then return arr, pos + 1 end
			if sep ~= "," then error("expected ',' or ']'") end
			pos = pos + 1
		end
	elseif str:sub(pos, pos + 3) == "true" then
		return true, pos + 4
	elseif str:sub(pos, pos + 4) == "false" then
		return false, pos + 5
	elseif str:sub(pos, pos + 3) == "null" then
		return nil, pos + 4
	else
		local numStr = str:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
		if numStr and #numStr > 0 then
			return tonumber(numStr), pos + #numStr
		end
		error("unexpected JSON token at " .. tostring(pos))
	end
end

M.encodeJSON = encodeValue
function M.decodeJSON(str)
	if type(str) ~= "string" or str == "" then return nil, "empty JSON" end
	local ok, res = pcall(decodeValue, str, 1)
	if not ok then return nil, res end
	return res
end

-- General file-system helper supporting executor writefile/readfile/isfile/makefolder,
-- optional lua io.open, Studio plugin settings / shared Studio memory fallback,
-- or an isolated in-memory table for tests.
function M.createFS(opts)
	opts = opts or {}
	local envOverride = opts.env
	local studioShared = (type(rawget(_G, "shared")) == "table") and rawget(_G, "shared") or nil
	local memoryStore = opts.memoryStore
	if not memoryStore then
		if studioShared then
			if type(studioShared.__CHESS_RBLX_STUDIO_FS) ~= "table" then
				studioShared.__CHESS_RBLX_STUDIO_FS = {}
			end
			memoryStore = studioShared.__CHESS_RBLX_STUDIO_FS
		else
			memoryStore = {}
		end
	end

	local writeFn = lookupGlobal("writefile", envOverride)
	local readFn = lookupGlobal("readfile", envOverride)
	local isfileFn = lookupGlobal("isfile", envOverride)
	local makefolderFn = lookupGlobal("makefolder", envOverride)
	local isfolderFn = lookupGlobal("isfolder", envOverride)
	local listfilesFn = lookupGlobal("listfiles", envOverride)
	local studioPlugin = lookupGlobal("plugin", envOverride)
	local hasPluginSettings = (studioPlugin ~= nil)
		and (pcall(function() return type(studioPlugin.GetSetting) == "function" and type(studioPlugin.SetSetting) == "function" end))
		and (type(studioPlugin.GetSetting) == "function" and type(studioPlugin.SetSetting) == "function")

	local backend = "memory"
	if opts.disabled ~= true and type(writeFn) == "function" and type(readFn) == "function" then
		backend = "executor_fs"
	elseif opts.useLuaIO and type(io) == "table" and type(io.open) == "function" then
		backend = "lua_io"
	elseif opts.disabled ~= true and hasPluginSettings then
		backend = "studio_plugin"
	end

	local fs = {
		backend = backend,
		supported = (backend == "executor_fs" or backend == "lua_io" or backend == "studio_plugin"),
	}

	function fs.ensureDir(dirPath)
		if not dirPath or dirPath == "" or backend ~= "executor_fs" then return true end
		if type(makefolderFn) ~= "function" then return false end
		local acc = {}
		for part in dirPath:gmatch("[^/]+") do
			acc[#acc + 1] = part
			local path = table.concat(acc, "/")
			local exists = false
			if type(isfolderFn) == "function" then
				local ok, res = pcall(isfolderFn, path)
				exists = ok and (res == true)
			end
			if not exists then
				pcall(makefolderFn, path)
			end
		end
		return true
	end

	function fs.exists(filePath)
		if backend == "executor_fs" then
			if type(isfileFn) == "function" then
				local ok, res = pcall(isfileFn, filePath)
				return ok and (res == true)
			end
			local ok, body = pcall(readFn, filePath)
			return ok and type(body) == "string"
		elseif backend == "lua_io" then
			local fh = io.open(filePath, "rb")
			if fh then fh:close(); return true end
			return false
		else
			return memoryStore[filePath] ~= nil
		end
	end

	function fs.writeText(filePath, content)
		if type(filePath) ~= "string" or filePath == "" then
			return false, "invalid path"
		end
		local parent = filePath:match("^(.+)/[^/]+$")
		if parent then
			fs.ensureDir(parent)
		end
		if backend == "executor_fs" then
			local ok, err = pcall(writeFn, filePath, content)
			return ok, err
		elseif backend == "lua_io" then
			local fh, err = io.open(filePath, "wb")
			if not fh then return false, err end
			fh:write(content)
			fh:close()
			return true
		elseif backend == "studio_plugin" then
			memoryStore[filePath] = content
			local ok, err = pcall(function() studioPlugin:SetSetting("ChessRBLX_FS:" .. filePath, content) end)
			return ok, err
		else
			memoryStore[filePath] = content
			return true
		end
	end

	function fs.readText(filePath)
		if backend == "executor_fs" then
			if type(isfileFn) == "function" then
				local okEx, exists = pcall(isfileFn, filePath)
				if not okEx or exists ~= true then
					return nil, "file not found: " .. tostring(filePath)
				end
			end
			local ok, res = pcall(readFn, filePath)
			if not ok or type(res) ~= "string" then
				return nil, "readfile failed: " .. tostring(res)
			end
			return res
		elseif backend == "lua_io" then
			local fh = io.open(filePath, "rb")
			if not fh then return nil, "file not found: " .. tostring(filePath) end
			local body = fh:read("*a")
			fh:close()
			return body
		elseif backend == "studio_plugin" then
			local ok, res = pcall(function() return studioPlugin:GetSetting("ChessRBLX_FS:" .. filePath) end)
			if ok and type(res) == "string" then
				return res
			end
			local body = memoryStore[filePath]
			if body == nil then return nil, "file not found: " .. tostring(filePath) end
			return body
		else
			local body = memoryStore[filePath]
			if body == nil then return nil, "file not found: " .. tostring(filePath) end
			return body
		end
	end

	function fs.listDir(dirPath)
		if backend == "executor_fs" and type(listfilesFn) == "function" then
			local ok, res = pcall(listfilesFn, dirPath)
			if ok and type(res) == "table" then return res end
		elseif backend == "memory" then
			local prefix = dirPath:gsub("/+$", "") .. "/"
			local out = {}
			for k in pairs(memoryStore) do
				if k:sub(1, #prefix) == prefix then
					out[#out + 1] = k
				end
			end
			table.sort(out)
			return out
		end
		return {}
	end

	return fs
end

function M.createVault(opts)
	opts = opts or {}
	local folder = opts.folder or "ChessRBLX"
	local file = opts.file or (folder .. "/vault.dat")
	local secret = opts.secret or ""
	local fs = opts.fs or M.createFS(opts)

	local vault = {
		backend = fs.backend,
		fs = fs,
		data = {
			settings = {
				preset = "intermediate",
				theme = "slate_dark",
				weights = "balanced",
				flipped = false,
				soundMuted = false,
				timeControl = "untimed",
				useBook = true,
				relayUrl = "",
				relayRoom = "default",
				relayPlayer = "player1",
				botMatchups = {},
				coachStats = {},
			},
			history = {},
		},
	}

	local function ensureBotRow(botId)
		if type(vault.data.settings.botMatchups) ~= "table" then
			vault.data.settings.botMatchups = {}
		end
		local map = vault.data.settings.botMatchups
		local id = tostring(botId or "pip")
		local row = map[id]
		if type(row) ~= "table" then
			row = {
				games = 0,
				wins = 0,
				losses = 0,
				draws = 0,
				streak = 0,
				bestStreak = 0,
				lastResult = "*",
				lastPlayedAt = 0,
			}
			map[id] = row
		end
		return row
	end

	local function ensureCoachRow(coachId)
		if type(vault.data.settings.coachStats) ~= "table" then
			vault.data.settings.coachStats = {}
		end
		local map = vault.data.settings.coachStats
		local id = tostring(coachId or "sunny")
		local row = map[id]
		if type(row) ~= "table" then
			row = {
				games = 0,
				wins = 0,
				losses = 0,
				draws = 0,
				movesGraded = 0,
				brilliant = 0,
				great = 0,
				best = 0,
				excellent = 0,
				good = 0,
				book = 0,
				inaccuracy = 0,
				mistake = 0,
				blunder = 0,
				missedMate = 0,
				vsGames = 0,
				vsWins = 0,
				vsLosses = 0,
				vsDraws = 0,
				vsStreak = 0,
				vsBestStreak = 0,
			}
			map[id] = row
		end
		return row
	end

	function vault.setSecret(newSecret)
		secret = newSecret or ""
	end

	function vault.save()
		local raw = encodeValue(vault.data)
		local sealed = M.encrypt(raw, secret)
		return fs.writeText(file, sealed)
	end

	function vault.load()
		local raw, rerr = fs.readText(file)
		if not raw then return false, rerr end
		local plain, derr = M.decrypt(raw, secret)
		if not plain then return false, derr end
		local parsed, jerr = M.decodeJSON(plain)
		if not parsed or type(parsed) ~= "table" then return false, jerr or "corrupt vault" end
		if type(parsed.settings) == "table" then
			for k, v in pairs(parsed.settings) do
				vault.data.settings[k] = v
			end
		end
		if type(vault.data.settings.botMatchups) ~= "table" then
			vault.data.settings.botMatchups = {}
		end
		if type(vault.data.settings.coachStats) ~= "table" then
			vault.data.settings.coachStats = {}
		end
		vault.data.history = parsed.history or {}
		return true
	end

	function vault.recordGame(entry)
		local list = vault.data.history
		list[#list + 1] = {
			pgn = entry.pgn or "",
			result = entry.result or "*",
			preset = entry.preset or "intermediate",
			fen = entry.fen or "",
			botId = entry.botId,
			coachId = entry.coachId,
			vsCoach = entry.vsCoach == true,
			mode = entry.mode or "bot",
			plyCount = tonumber(entry.plyCount) or 0,
		}
		if #list > 50 then
			table.remove(list, 1)
		end
		return vault.save()
	end

	function vault.recordBotMatchup(botId, outcome, timestamp)
		local row = ensureBotRow(botId)
		row.games = (row.games or 0) + 1
		if outcome == "win" then
			row.wins = (row.wins or 0) + 1
			row.streak = (row.streak or 0) + 1
			if row.streak > (row.bestStreak or 0) then
				row.bestStreak = row.streak
			end
			row.lastResult = "win"
		elseif outcome == "loss" then
			row.losses = (row.losses or 0) + 1
			row.streak = 0
			row.lastResult = "loss"
		else
			row.draws = (row.draws or 0) + 1
			row.streak = 0
			row.lastResult = "draw"
		end
		row.lastPlayedAt = tonumber(timestamp) or os.time()
		vault.save()
		return row
	end

	function vault.getBotMatchup(botId)
		return ensureBotRow(botId)
	end

	function vault.recordCoachGame(coachId, outcome, vsCoach, timestamp)
		local row = ensureCoachRow(coachId)
		if vsCoach then
			row.vsGames = (row.vsGames or 0) + 1
			if outcome == "win" then
				row.vsWins = (row.vsWins or 0) + 1
				row.vsStreak = (row.vsStreak or 0) + 1
				if row.vsStreak > (row.vsBestStreak or 0) then
					row.vsBestStreak = row.vsStreak
				end
			elseif outcome == "loss" then
				row.vsLosses = (row.vsLosses or 0) + 1
				row.vsStreak = 0
			else
				row.vsDraws = (row.vsDraws or 0) + 1
				row.vsStreak = 0
			end
		else
			row.games = (row.games or 0) + 1
			if outcome == "win" then
				row.wins = (row.wins or 0) + 1
			elseif outcome == "loss" then
				row.losses = (row.losses or 0) + 1
			else
				row.draws = (row.draws or 0) + 1
			end
		end
		row.lastPlayedAt = tonumber(timestamp) or os.time()
		vault.save()
		return row
	end

	function vault.recordCoachGrade(coachId, classId, missedMate)
		local row = ensureCoachRow(coachId)
		row.movesGraded = (row.movesGraded or 0) + 1
		if type(classId) == "string" and row[classId] ~= nil then
			row[classId] = (row[classId] or 0) + 1
		end
		if missedMate then
			row.missedMate = (row.missedMate or 0) + 1
		end
		vault.save()
		return row
	end

	function vault.getCoachStats(coachId)
		return ensureCoachRow(coachId)
	end

	function vault.getCareerSummary()
		local botsMap = vault.data.settings.botMatchups or {}
		local coachesMap = vault.data.settings.coachStats or {}
		local summary = {
			backend = vault.backend,
			savedGames = #vault.data.history,
			botGames = 0,
			botWins = 0,
			botLosses = 0,
			botDraws = 0,
			coachVsGames = 0,
			coachBeatenCount = 0,
			coachVsLosses = 0,
			coachVsDraws = 0,
			coachAssistedGames = 0,
			coachAssistedWins = 0,
			movesGraded = 0,
			brilliancies = 0,
			blunders = 0,
			botMatchups = botsMap,
			coachStats = coachesMap,
		}
		for _, r in pairs(botsMap) do
			if type(r) == "table" then
				summary.botGames = summary.botGames + (r.games or 0)
				summary.botWins = summary.botWins + (r.wins or 0)
				summary.botLosses = summary.botLosses + (r.losses or 0)
				summary.botDraws = summary.botDraws + (r.draws or 0)
			end
		end
		for _, r in pairs(coachesMap) do
			if type(r) == "table" then
				summary.coachVsGames = summary.coachVsGames + (r.vsGames or 0)
				summary.coachBeatenCount = summary.coachBeatenCount + (r.vsWins or 0)
				summary.coachVsLosses = summary.coachVsLosses + (r.vsLosses or 0)
				summary.coachVsDraws = summary.coachVsDraws + (r.vsDraws or 0)
				summary.coachAssistedGames = summary.coachAssistedGames + (r.games or 0)
				summary.coachAssistedWins = summary.coachAssistedWins + (r.wins or 0)
				summary.movesGraded = summary.movesGraded + (r.movesGraded or 0)
				summary.brilliancies = summary.brilliancies + (r.brilliant or 0)
				summary.blunders = summary.blunders + (r.blunder or 0)
			end
		end
		return summary
	end

	function vault.listGames()
		return vault.data.history
	end

	function vault.setSetting(key, val)
		vault.data.settings[key] = val
		return vault.save()
	end

	function vault.getSetting(key, fallback)
		local v = vault.data.settings[key]
		if v == nil then return fallback end
		return v
	end

	return vault
end

return M
