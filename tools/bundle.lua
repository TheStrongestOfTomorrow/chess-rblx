--!optimize 2
-- tools/bundle.lua
-- Deterministic single-file Luau bundler:
--   mods/ + src/ (including src/ui/assets.lua) + ui-lib/ + init.lua
--   -> dist/chess.lua + dist/chess.manifest.json
--
-- Usage:
--   luajit tools/bundle.lua          (or lua tools/bundle.lua)
--   luajit tools/bundle.lua --check  (verify dist/chess.lua matches current sources)
local WINDOWS = package.config:sub(1, 1) == "\\"
local loadChunk = loadstring or load

local REQUIRED_MODULES = {
	"mods.registry",
	"mods.themes",
	"mods.weights",
	"src.core.bit32",
	"src.core.board",
	"src.core.book",
	"src.core.bot_lines",
	"src.core.bots",
	"src.core.coach_lines",
	"src.core.coach_lines_extra",
	"src.core.coaches",
	"src.core.engine",
	"src.core.evaluate",
	"src.core.explorer",
	"src.core.fen",
	"src.core.gauntlet",
	"src.core.lessons",
	"src.core.moves",
	"src.core.openings",
	"src.core.profile",
	"src.core.puzzles",
	"src.core.repertoire",
	"src.core.search",
	"src.core.studies",
	"src.core.trainer",
	"src.core.variants",
	"src.core.zobrist",
	"src.net.relay",
	"src.storage.storage",
	"src.ui.app",
	"src.ui.assets",
	"src.ui.board",
	"src.ui.palette",
	"src.ui.responsive",
	"ui-lib.window",
}

local checkOnly = false
for _, opt in ipairs(arg or {}) do
	if opt == "--check" then
		checkOnly = true
	else
		io.stderr:write("Unknown option: " .. tostring(opt) .. "\n")
		os.exit(1)
	end
end

local function listLuaFiles(dir)
	local out = {}
	local cmd = WINDOWS
		and ('dir /b /s "' .. dir:gsub("/", "\\") .. '\\*.lua" 2>nul')
		or ('find "' .. dir .. '" -name "*.lua" -type f 2>/dev/null')
	local pipe = io.popen(cmd)
	if not pipe then return out end
	for line in pipe:lines() do
		local clean = line:gsub("\\", "/"):gsub("%s+$", "")
		if clean ~= "" then
			out[#out + 1] = clean
		end
	end
	pipe:close()
	table.sort(out)
	return out
end

local function readFile(path)
	local fh = io.open(path, "rb")
	if not fh then return nil end
	local body = fh:read("*a")
	fh:close()
	return body
end

local function writeFile(path, body)
	local fh = io.open(path, "wb")
	if not fh then return false, "cannot open " .. path end
	fh:write(body)
	fh:close()
	return true
end

-- Pure-Lua FNV-1a / dual-32 deterministic hash (no external C bit lib required).
local function bxor32(a, b)
	local r, m = 0, 1
	for _ = 0, 31 do
		local am = a % 2
		local bm = b % 2
		if am ~= bm then r = r + m end
		a = (a - am) / 2
		b = (b - bm) / 2
		m = m * 2
	end
	return r
end

local function dual32Hash(text)
	local h1, h2 = 2166136261, 2654435761
	for i = 1, #text do
		local b = string.byte(text, i)
		h1 = (bxor32(h1, b) * 16777619) % 4294967296
		h2 = (bxor32(h2 + b, i) * 2246822519) % 4294967296
	end
	return string.format("%08x%08x", h1, h2)
end

local ROOTS = { "mods", "src", "ui-lib" }
local modules = {}
local foundById = {}
for _, root in ipairs(ROOTS) do
	for _, path in ipairs(listLuaFiles(root)) do
		local normalized = path:gsub("^%./", "")
		local id = normalized:gsub("%.lua$", ""):gsub("/", ".")
		local source = readFile(normalized)
		if not source then
			io.stderr:write("Failed to read " .. normalized .. "\n")
			os.exit(1)
		end
		source = source:gsub("\r\n", "\n"):gsub("%s+$", "")
		if loadChunk then
			local fn, err = loadChunk(source, "@" .. normalized)
			if not fn then
				io.stderr:write("Syntax error in " .. normalized .. ": " .. tostring(err) .. "\n")
				os.exit(1)
			end
		end
		local rec = {
			id = id,
			path = normalized,
			source = source,
			bytes = #source,
			hash = dual32Hash(source),
		}
		modules[#modules + 1] = rec
		foundById[id] = true
	end
end

table.sort(modules, function(a, b) return a.id < b.id end)
if #modules == 0 then
	io.stderr:write("No Lua modules found under mods/, src/, or ui-lib/\n")
	os.exit(1)
end

for _, reqId in ipairs(REQUIRED_MODULES) do
	if not foundById[reqId] then
		io.stderr:write("Bundle refused: missing required module " .. reqId .. "\n")
		os.exit(1)
	end
end

local bootSource = readFile("init.lua")
if not bootSource then
	io.stderr:write("init.lua is missing\n")
	os.exit(1)
end
bootSource = bootSource:gsub("\r\n", "\n"):gsub("%s+$", "")
if loadChunk then
	local fn, err = loadChunk(bootSource, "@init.lua")
	if not fn then
		io.stderr:write("Syntax error in init.lua: " .. tostring(err) .. "\n")
		os.exit(1)
	end
end

local version = bootSource:match('local VERSION = "([^"]+)"')
if not version then
	io.stderr:write('init.lua must declare local VERSION = "<version>"\n')
	os.exit(1)
end

local fingerprintParts = { version, dual32Hash(bootSource) }
local totalBytes = 0
for _, m in ipairs(modules) do
	totalBytes = totalBytes + m.bytes
	fingerprintParts[#fingerprintParts + 1] = m.id .. ":" .. m.hash
end
local buildId = version .. "-" .. dual32Hash(table.concat(fingerprintParts, "\n")):sub(1, 12)

local out = {}
local nextLine = 1
local function emit(text)
	out[#out + 1] = text
	local startLine = nextLine
	local _, breaks = text:gsub("\n", "")
	nextLine = nextLine + breaks + 1
	return startLine, nextLine - 1
end

emit("--!optimize 2")
emit("-- Chess.rblx " .. version .. " -- Pure-Luau Chess Engine & Interactive ScreenGui Workbench")
emit("-- Build: " .. buildId)
emit("-- Generated deterministically by tools/bundle.lua. Do not edit manually.")
emit(string.format("-- %d modules, %d bytes of source.", #modules, totalBytes))
emit("--")
for _, m in ipairs(modules) do
	emit(string.format("--   %-28s %6d bytes  %s", m.id, m.bytes, m.hash))
end
emit("")
emit(string.format("local __CHESS_BUILD = %q", buildId))
emit("local __CHESS_MODULES = {}")
emit("local __CHESS_LOADED = {}")
emit("local __CHESS_LOADING = {}")
emit("")
emit([[local function __CHESS_REQUIRE(id)
	local key = id:gsub("/", "."):gsub("%.lua$", "")
	if __CHESS_LOADED[key] ~= nil then
		return __CHESS_LOADED[key]
	end
	local factory = __CHESS_MODULES[key]
	if not factory then
		error("[chess-rblx] module not found in bundle: " .. tostring(id))
	end
	if __CHESS_LOADING[key] then
		error("[chess-rblx] cyclic require detected: " .. tostring(key))
	end
	__CHESS_LOADING[key] = true
	local res = factory(__CHESS_REQUIRE)
	if res == nil then res = true end
	__CHESS_LOADING[key] = nil
	__CHESS_LOADED[key] = res
	return res
end]])
emit("")

for _, m in ipairs(modules) do
	emit("-- " .. string.rep("=", 74))
	emit("-- " .. m.id)
	emit("-- " .. string.rep("=", 74))
	emit(string.format('__CHESS_MODULES[%q] = function(require)', m.id))
	m.sourceStartLine, m.sourceEndLine = emit(m.source)
	emit("end")
	emit("")
end

emit("-- " .. string.rep("=", 74))
emit("-- bootstrap (init.lua)")
emit("-- " .. string.rep("=", 74))
local bootStart, bootEnd = emit(bootSource)
emit("")

local bundle = table.concat(out, "\n")

if loadChunk then
	local fn, err = loadChunk(bundle, "@dist/chess.lua")
	if not fn then
		io.stderr:write("Bundled output failed syntax verification: " .. tostring(err) .. "\n")
		os.exit(1)
	end
end

local manifestParts = {
	'{"format":"chess-rblx-build","version":1,"hashAlgorithm":"dual32-fnv1a",',
	string.format('"buildId":%q,"bootstrapHash":%q,', buildId, dual32Hash(bootSource)),
	string.format('"bootstrap":{"sourceStartLine":%d,"sourceEndLine":%d},"modules":[', bootStart, bootEnd),
}
for i, m in ipairs(modules) do
	manifestParts[#manifestParts + 1] = (i > 1 and "," or "") .. string.format(
		'{"id":%q,"path":%q,"bytes":%d,"hash":%q,"sourceStartLine":%d,"sourceEndLine":%d}',
		m.id, m.path, m.bytes, m.hash, m.sourceStartLine, m.sourceEndLine
	)
end
manifestParts[#manifestParts + 1] = "]}\n"
local manifest = table.concat(manifestParts)

if checkOnly then
	local curBundle = readFile("dist/chess.lua")
	local curManifest = readFile("dist/chess.manifest.json")
	if not curBundle or curBundle:gsub("\r\n", "\n") ~= bundle
		or not curManifest or curManifest:gsub("\r\n", "\n") ~= manifest then
		io.stderr:write("dist/chess.lua or dist/chess.manifest.json is out of date; run tools/bundle.lua\n")
		os.exit(1)
	end
	print("dist/chess.lua is up-to-date (" .. buildId .. ")")
	return
end

os.execute(WINDOWS and "if not exist dist mkdir dist" or "mkdir -p dist")
local ok1, err1 = writeFile("dist/chess.lua", bundle)
if not ok1 then
	io.stderr:write(tostring(err1) .. "\n")
	os.exit(1)
end
local ok2, err2 = writeFile("dist/chess.manifest.json", manifest)
if not ok2 then
	io.stderr:write(tostring(err2) .. "\n")
	os.exit(1)
end

print(string.format("Built dist/chess.lua (%s): %d modules, %d bytes", buildId, #modules, #bundle))
