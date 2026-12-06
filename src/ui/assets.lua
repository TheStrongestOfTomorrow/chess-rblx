--!optimize 2
-- src/ui/assets.lua
-- Auto-caching PNG piece loader for Roblox clients with executor filesystem APIs
-- (getcustomasset / getsynasset + writefile + isfile + makefolder).
-- Fetches the 12 transparent Staunton piece PNGs (wK..bP) once, caches them under
-- chess-rblx/assets/, and returns getcustomasset URIs. Falls back gracefully in
-- standard Studio LocalScripts where custom asset APIs are unavailable.
local M = {}

M.DEFAULT_BASE_URL = "https://raw.githubusercontent.com/TheStrongestOfTomorrow/chess-rblx/main/assets/pieces"
M.DEFAULT_CACHE_DIR = "chess-rblx/assets"
M.PIECE_CODES = {
	"wK", "wQ", "wR", "wB", "wN", "wP",
	"bK", "bQ", "bR", "bB", "bN", "bP",
}

local PIECE_IMAGE_KEYS = {
	[1]  = "wP", [2]  = "wN", [3]  = "wB", [4]  = "wR", [5]  = "wQ", [6]  = "wK",
	[-1] = "bP", [-2] = "bN", [-3] = "bB", [-4] = "bR", [-5] = "bQ", [-6] = "bK",
}
M.PIECE_IMAGE_KEYS = PIECE_IMAGE_KEYS

local PNG_MAGIC = "\137PNG\r\n\026\n"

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

local function resolveHttpGet(envOverride)
	if type(envOverride) == "table" and type(envOverride.httpGet) == "function" then
		return envOverride.httpGet
	end
	if type(game) == "userdata" or type(game) == "table" then
		local ok, fn = pcall(function() return game.HttpGet end)
		if ok and type(fn) == "function" then
			return function(url)
				return game:HttpGet(url)
			end
		end
	end
	local reqFn = lookupGlobal("request", envOverride) or lookupGlobal("http_request", envOverride)
	if not reqFn then
		local synTbl = lookupGlobal("syn", envOverride)
		if type(synTbl) == "table" then reqFn = synTbl.request end
	end
	if type(reqFn) == "function" then
		return function(url)
			local ok, res = pcall(reqFn, { Url = url, Method = "GET" })
			if ok and type(res) == "table" then
				local code = res.StatusCode or res.status or 200
				if code >= 200 and code < 300 then
					return res.Body or res.body
				end
			end
			return nil
		end
	end
	return nil
end

function M.createLoader(opts)
	opts = opts or {}
	local envOverride = opts.env
	local baseUrl = (opts.baseUrl or M.DEFAULT_BASE_URL):gsub("/+$", "")
	local cacheDir = (opts.cacheDir or M.DEFAULT_CACHE_DIR):gsub("/+$", "")

	local getCustomAsset = lookupGlobal("getcustomasset", envOverride) or lookupGlobal("getsynasset", envOverride)
	local writeFile = lookupGlobal("writefile", envOverride)
	local isFile = lookupGlobal("isfile", envOverride)
	local makeFolder = lookupGlobal("makefolder", envOverride)
	local isFolder = lookupGlobal("isfolder", envOverride)
	local httpGet = resolveHttpGet(envOverride)

	local supported = (
		opts.disabled ~= true
		and type(getCustomAsset) == "function"
		and type(writeFile) == "function"
		and type(isFile) == "function"
		and type(makeFolder) == "function"
	)

	local uris = {}
	local loading = false
	local folderPrepared = false

	local function ensureCacheDirs()
		if not supported or folderPrepared then return end
		local acc = {}
		for part in cacheDir:gmatch("[^/]+") do
			acc[#acc + 1] = part
			local path = table.concat(acc, "/")
			local exists = false
			if type(isFolder) == "function" then
				local ok, res = pcall(isFolder, path)
				exists = ok and (res == true)
			end
			if not exists then
				pcall(makeFolder, path)
			end
		end
		folderPrepared = true
	end

	local function loadCachedOnly()
		if not supported then return 0 end
		local count = 0
		for i = 1, #M.PIECE_CODES do
			local code = M.PIECE_CODES[i]
			local filePath = cacheDir .. "/" .. code .. ".png"
			local okExists, exists = pcall(isFile, filePath)
			if okExists and exists == true then
				local okUri, uri = pcall(getCustomAsset, filePath)
				if okUri and type(uri) == "string" and uri ~= "" then
					uris[code] = uri
					count = count + 1
				end
			end
		end
		return count
	end

	local function fetchMissing()
		if not supported or type(httpGet) ~= "function" then
			return 0
		end
		ensureCacheDirs()
		local downloaded = 0
		for i = 1, #M.PIECE_CODES do
			local code = M.PIECE_CODES[i]
			if not uris[code] then
				local filePath = cacheDir .. "/" .. code .. ".png"
				local okExists, exists = pcall(isFile, filePath)
				if not (okExists and exists == true) or opts.forceRefresh == true then
					local okFetch, body = pcall(httpGet, baseUrl .. "/" .. code .. ".png")
					if okFetch and type(body) == "string" and #body >= 8 and string.sub(body, 1, 8) == PNG_MAGIC then
						local okWrite = pcall(writeFile, filePath, body)
						if okWrite then
							downloaded = downloaded + 1
						end
					end
				end
				local okCheck, existsNow = pcall(isFile, filePath)
				if okCheck and existsNow == true then
					local okUri, uri = pcall(getCustomAsset, filePath)
					if okUri and type(uri) == "string" and uri ~= "" then
						uris[code] = uri
					end
				end
			end
		end
		return downloaded
	end

	local loader = {
		supported = supported,
		baseUrl = baseUrl,
		cacheDir = cacheDir,
		uris = uris,
	}

	function loader.getUri(pieceOrCode)
		if type(pieceOrCode) == "string" then
			return uris[pieceOrCode]
		end
		local code = PIECE_IMAGE_KEYS[pieceOrCode]
		return code and uris[code] or nil
	end

	function loader.warm(onReady)
		if not supported then return false end
		local cached = loadCachedOnly()
		if cached == #M.PIECE_CODES and opts.forceRefresh ~= true then
			if type(onReady) == "function" then pcall(onReady, uris) end
			return true
		end
		if loading then return true end
		loading = true

		local function run()
			fetchMissing()
			loading = false
			if type(onReady) == "function" then
				pcall(onReady, uris)
			end
		end

		if opts.sync ~= true and type(task) == "table" and type(task.spawn) == "function" then
			task.spawn(run)
		else
			run()
		end
		return true
	end

	return loader
end

return M
