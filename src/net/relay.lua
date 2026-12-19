--!optimize 2
-- src/net/relay.lua
-- Optional 2-player relay adapter (sendMove / pollMove) supporting:
--   1. HTTP relay (executor request()/http_request()/syn.request or HttpService)
--   2. Local file relay ("file://<room>" via writefile/readfile for same-device 2P)
--   3. Custom injected transport functions for standalone tests
local Storage = require("src.storage.storage")

local M = {}

M.DEFAULT_URL = "https://chess-rblx.tazgamerz7867.workers.dev"

local idSeq = 0

function M.generatePlayerId()
	idSeq = idSeq + 1
	local rnd = math.random(0x1000, 0xffff)
	if type(game) == "userdata" or type(game) == "table" then
		local ok, players = pcall(function() return game:GetService("Players") end)
		if ok and players and players.LocalPlayer then
			local lp = players.LocalPlayer
			local tag = tostring(lp.Name or "plr"):gsub("[^%w_]", ""):sub(1, 14)
			local uid = tostring(lp.UserId or 0)
			if tag ~= "" then
				return string.format("%s_%s_%04x", tag, uid, rnd)
			end
		end
	end
	local tPart = math.floor(((os and os.clock and os.clock() or 0) * 1000) % 65536)
	return string.format("p_%04x%04x_%d", tPart, rnd, idSeq)
end

local function sanitizeName(s, fallback)
	local clean = tostring(s or ""):gsub("[^%w%-%_]", "")
	if clean == "" then return fallback or "default" end
	return clean
end

local function urlEncode(s)
	return tostring(s or ""):gsub("([^%w%-%._~])", function(c)
		return string.format("%%%02X", string.byte(c))
	end)
end

local function resolveHttpTransport(customHttp)
	if type(customHttp) == "function" then
		return customHttp
	end

	-- Executor HTTP functions (syn.request / request / http_request).
	local reqFn = rawget(_G, "request") or rawget(_G, "http_request")
	if not reqFn and type(getgenv) == "function" then
		local ok, g = pcall(getgenv)
		if ok and type(g) == "table" then
			reqFn = g.request or g.http_request or (type(g.syn) == "table" and g.syn.request)
		end
	end
	if type(reqFn) == "function" then
		return function(req)
			local ok, res = pcall(reqFn, {
				Url = req.url,
				Method = req.method or "GET",
				Headers = req.headers or { ["Content-Type"] = "application/json" },
				Body = req.body,
			})
			if not ok or type(res) ~= "table" then
				return false, 0, tostring(res)
			end
			local code = res.StatusCode or res.status or 200
			return code >= 200 and code < 300, code, res.Body or res.body or ""
		end
	end

	-- Standard Roblox HttpService fallback (requires HttpEnabled on server or Studio).
	if type(game) == "userdata" or type(game) == "table" then
		local ok, http = pcall(function() return game:GetService("HttpService") end)
		if ok and http then
			return function(req)
				local okReq, res = pcall(function()
					return http:RequestAsync({
						Url = req.url,
						Method = req.method or "GET",
						Headers = req.headers or { ["Content-Type"] = "application/json" },
						Body = req.body,
					})
				end)
				if not okReq or not res then
					return false, 0, tostring(res)
				end
				return res.Success, res.StatusCode, res.Body
			end
		end
	end

	return nil
end

function M.create(opts)
	opts = opts or {}
	local baseUrl = (opts.baseUrl or ""):gsub("/+$", "")
	local roomId = sanitizeName(opts.roomId, "default")
	local playerId = (opts.playerId and tostring(opts.playerId) ~= "") and tostring(opts.playerId) or M.generatePlayerId()
	local fileDir = (opts.fileDir or "chess-rblx/relay"):gsub("/+$", "")
	local fs = opts.fs or Storage.createFS({ env = opts.env, useLuaIO = opts.useLuaIO, memoryStore = opts.memoryStore })
	local customTransport = (type(opts.transport) == "function") and opts.transport or nil
	local httpTransport = resolveHttpTransport(customTransport)

	local adapter = {
		enabled = false,
		mode = "none",
		baseUrl = baseUrl,
		roomId = roomId,
		playerId = playerId,
		lastPly = 0,
		lastChatId = 0,
		fs = fs,
	}

	local function refreshMode()
		local isFileMode = (opts.transport == "file") or (baseUrl:sub(1, 7) == "file://")
		if isFileMode then
			local urlRoom = baseUrl:sub(8):gsub("^/+", "")
			if urlRoom ~= "" then
				roomId = sanitizeName(urlRoom, roomId)
				adapter.roomId = roomId
			end
			adapter.mode = "file"
			adapter.enabled = (fs ~= nil)
		elseif baseUrl ~= "" and httpTransport ~= nil then
			adapter.mode = "http"
			adapter.enabled = true
		else
			adapter.mode = "none"
			adapter.enabled = false
		end
	end
	refreshMode()

	local function roomFilePath()
		return fileDir .. "/" .. sanitizeName(roomId, "default") .. ".json"
	end

	local function queueFilePath(variant, timeControl)
		return fileDir .. "/_queue_" .. sanitizeName(variant, "standard") .. "_" .. sanitizeName(timeControl, "5+0") .. ".json"
	end

	local function ensureDefaultHttp()
		if adapter.mode == "none" and baseUrl == "" and httpTransport ~= nil then
			baseUrl = M.DEFAULT_URL
			adapter.baseUrl = baseUrl
			refreshMode()
		end
	end

	function adapter.hasHttpTransport()
		return httpTransport ~= nil
	end

	function adapter.configure(cfg)
		if cfg.baseUrl ~= nil then baseUrl = (cfg.baseUrl):gsub("/+$", ""); adapter.baseUrl = baseUrl end
		if cfg.roomId ~= nil then roomId = sanitizeName(cfg.roomId, "default"); adapter.roomId = roomId end
		if cfg.playerId ~= nil and tostring(cfg.playerId) ~= "" then playerId = tostring(cfg.playerId); adapter.playerId = playerId end
		if cfg.transport ~= nil then
			opts.transport = cfg.transport
			if type(cfg.transport) == "function" then
				httpTransport = cfg.transport
			elseif cfg.transport ~= "file" then
				httpTransport = resolveHttpTransport(nil)
			end
		end
		refreshMode()
	end

	function adapter.reset()
		adapter.lastPly = 0
		adapter.lastChatId = 0
		if not adapter.enabled then return false end
		if adapter.mode == "file" then
			return fs.writeText(roomFilePath(), Storage.encodeJSON({ roomId = roomId, moves = {}, chats = {} }))
		end
		local ok = httpTransport({
			url = baseUrl .. "/rooms/" .. urlEncode(roomId) .. "/reset",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = "{}",
		})
		return ok == true
	end

	function adapter.health()
		ensureDefaultHttp()
		if adapter.mode == "file" then
			return true, { ok = true, mode = "file" }
		end
		if not adapter.enabled then
			return false, "no HTTP transport"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/health",
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		return true, Storage.decodeJSON(resBody) or { ok = true }
	end

	local lastQueueVariant = "standard"
	local lastQueueTC = "5+0"

	function adapter.joinQueue(qOpts)
		qOpts = qOpts or {}
		ensureDefaultHttp()
		local variant = sanitizeName(qOpts.variant or "standard", "standard")
		local tc = tostring(qOpts.timeControl or "5+0"):gsub("[^%w%+%-_]", "")
		if tc == "" then tc = "5+0" end
		lastQueueVariant = variant
		lastQueueTC = tc

		if adapter.mode == "file" then
			local qPath = queueFilePath(variant, tc)
			local state = { waiting = nil, matches = {} }
			local existing = fs.readText(qPath)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					state.waiting = parsed.waiting
					state.matches = (type(parsed.matches) == "table") and parsed.matches or {}
				end
			end
			state.matches[playerId] = nil
			if type(state.waiting) == "table" and state.waiting.playerId and state.waiting.playerId ~= playerId then
				local opp = tostring(state.waiting.playerId)
				local seed = tonumber(state.waiting.seed) or tonumber(qOpts.seed) or math.random(0, 959)
				local rId = sanitizeName("m_" .. opp:sub(1, 6) .. "_" .. playerId:sub(1, 6) .. "_" .. tostring(math.random(1000, 9999)), "match")
				local oppSide = (math.random(0, 1) == 0) and 1 or -1
				if qOpts.forceHostSide == 1 or qOpts.forceHostSide == -1 then
					oppSide = qOpts.forceHostSide
				end
				local mySide = -oppSide
				state.matches[opp] = {
					roomId = rId,
					side = oppSide,
					opponentId = playerId,
					variant = variant,
					timeControl = tc,
					seed = seed,
				}
				state.waiting = nil
				fs.writeText(qPath, Storage.encodeJSON(state))
				return true, {
					ok = true,
					status = "matched",
					roomId = rId,
					side = mySide,
					opponentId = opp,
					variant = variant,
					timeControl = tc,
					seed = seed,
				}
			end
			state.waiting = {
				playerId = playerId,
				variant = variant,
				timeControl = tc,
				seed = tonumber(qOpts.seed) or math.random(0, 959),
			}
			fs.writeText(qPath, Storage.encodeJSON(state))
			return true, {
				ok = true,
				status = "waiting",
				playerId = playerId,
				variant = variant,
				timeControl = tc,
				waiting = 1,
			}
		end

		if adapter.mode ~= "http" then
			return false, "HTTP relay unavailable (executor request() or HttpService required)"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/join",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = Storage.encodeJSON({
				playerId = playerId,
				variant = variant,
				timeControl = tc,
			}),
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded, err = Storage.decodeJSON(resBody)
		if not decoded then
			return false, err or "invalid queue JSON"
		end
		return true, decoded
	end

	function adapter.pollQueue()
		ensureDefaultHttp()
		if adapter.mode == "file" then
			local qPath = queueFilePath(lastQueueVariant, lastQueueTC)
			local raw = fs.readText(qPath)
			if not raw then return true, { ok = true, status = "idle" } end
			local state = Storage.decodeJSON(raw)
			if type(state) ~= "table" then return true, { ok = true, status = "idle" } end
			if type(state.matches) == "table" and type(state.matches[playerId]) == "table" then
				local match = state.matches[playerId]
				state.matches[playerId] = nil
				fs.writeText(qPath, Storage.encodeJSON(state))
				match.ok = true
				match.status = "matched"
				return true, match
			end
			if type(state.waiting) == "table" and state.waiting.playerId == playerId then
				return true, { ok = true, status = "waiting", waiting = 1 }
			end
			return true, { ok = true, status = "idle" }
		end
		if adapter.mode ~= "http" then
			return false, "HTTP relay unavailable"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/poll?player=" .. urlEncode(playerId),
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded, err = Storage.decodeJSON(resBody)
		if not decoded then
			return false, err or "invalid queue poll JSON"
		end
		return true, decoded
	end

	function adapter.cancelQueue()
		if adapter.mode == "file" then
			local qPath = queueFilePath(lastQueueVariant, lastQueueTC)
			local raw = fs.readText(qPath)
			if raw then
				local state = Storage.decodeJSON(raw)
				if type(state) == "table" then
					if type(state.waiting) == "table" and state.waiting.playerId == playerId then
						state.waiting = nil
					end
					if type(state.matches) == "table" then
						state.matches[playerId] = nil
					end
					fs.writeText(qPath, Storage.encodeJSON(state))
				end
			end
			return true, { ok = true, status = "cancelled" }
		end
		if adapter.mode ~= "http" then
			return false, "not connected"
		end
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/queue/cancel",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = Storage.encodeJSON({ playerId = playerId }),
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		return true, Storage.decodeJSON(resBody) or { ok = true, status = "cancelled" }
	end

	function adapter.sendMove(payload)
		if not adapter.enabled then
			return false, "relay not configured"
		end
		local record = {
			roomId = roomId,
			playerId = playerId,
			ply = payload.ply or 0,
			uci = payload.uci or "",
			san = payload.san or "",
			fen = payload.fen or "",
		}
		if adapter.mode == "file" then
			local path = roomFilePath()
			local state = { roomId = roomId, moves = {}, chats = {} }
			local existing = fs.readText(path)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					if type(parsed.moves) == "table" then state.moves = parsed.moves end
					if type(parsed.chats) == "table" then state.chats = parsed.chats end
				end
			end
			local replaced = false
			for i = 1, #state.moves do
				if state.moves[i].ply == record.ply and state.moves[i].playerId == record.playerId then
					state.moves[i] = record
					replaced = true
					break
				end
			end
			if not replaced then
				state.moves[#state.moves + 1] = record
			end
			local ok, err = fs.writeText(path, Storage.encodeJSON(state))
			if ok and record.ply > adapter.lastPly then
				adapter.lastPly = record.ply
			end
			return ok, err
		end

		local body = Storage.encodeJSON(record)
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/rooms/" .. roomId .. "/moves",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = body,
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		if payload.ply and payload.ply > adapter.lastPly then
			adapter.lastPly = payload.ply
		end
		local decoded = Storage.decodeJSON(resBody)
		return true, decoded or resBody
	end

	function adapter.pollMove(afterPly)
		if not adapter.enabled then
			return nil, "relay not configured"
		end
		local since = afterPly or adapter.lastPly

		if adapter.mode == "file" then
			local raw = fs.readText(roomFilePath())
			if not raw then return nil end
			local data = Storage.decodeJSON(raw)
			if type(data) ~= "table" or type(data.moves) ~= "table" then return nil end
			for i = 1, #data.moves do
				local mv = data.moves[i]
				if mv.ply and mv.ply > since and (not mv.playerId or mv.playerId ~= playerId) then
					if mv.ply > adapter.lastPly then adapter.lastPly = mv.ply end
					return mv
				end
			end
			return nil
		end

		local url = string.format("%s/rooms/%s/moves?after=%d&player=%s", baseUrl, urlEncode(roomId), since, urlEncode(playerId))
		local ok, status, resBody = httpTransport({
			url = url,
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return nil, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local data, err = Storage.decodeJSON(resBody)
		if not data then
			return nil, err or "invalid JSON"
		end
		if type(data) == "table" and data.uci and (not data.ply or data.ply > since) then
			if data.playerId and data.playerId == playerId then
				return nil
			end
			if data.ply then adapter.lastPly = data.ply end
			return data
		end
		if type(data) == "table" and type(data.moves) == "table" and #data.moves > 0 then
			for i = 1, #data.moves do
				local mv = data.moves[i]
				if (not mv.ply or mv.ply > since) and (not mv.playerId or mv.playerId ~= playerId) then
					if mv.ply then adapter.lastPly = mv.ply end
					return mv
				end
			end
		end
		return nil
	end

	function adapter.sendChat(text, extra)
		if not adapter.enabled then
			return false, "relay not configured"
		end
		local clean = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 240)
		if clean == "" then
			return false, "empty chat message"
		end
		extra = extra or {}

		if adapter.mode == "file" then
			local path = roomFilePath()
			local state = { roomId = roomId, moves = {}, chats = {} }
			local existing = fs.readText(path)
			if existing then
				local parsed = Storage.decodeJSON(existing)
				if type(parsed) == "table" then
					if type(parsed.moves) == "table" then state.moves = parsed.moves end
					if type(parsed.chats) == "table" then state.chats = parsed.chats end
				end
			end
			local prevId = (#state.chats > 0 and tonumber(state.chats[#state.chats].id)) or 0
			local nextId = prevId + 1
			local msg = {
				id = nextId,
				roomId = roomId,
				playerId = playerId,
				text = clean,
				quickId = extra.quickId or "",
			}
			state.chats[#state.chats + 1] = msg
			if #state.chats > 200 then
				local trimmed = {}
				for i = #state.chats - 199, #state.chats do
					trimmed[#trimmed + 1] = state.chats[i]
				end
				state.chats = trimmed
			end
			local ok, err = fs.writeText(path, Storage.encodeJSON(state))
			if ok and nextId > adapter.lastChatId then
				adapter.lastChatId = nextId
			end
			return ok, ok and msg or err
		end

		local body = Storage.encodeJSON({
			roomId = roomId,
			playerId = playerId,
			text = clean,
			quickId = extra.quickId or "",
		})
		local ok, status, resBody = httpTransport({
			url = baseUrl .. "/rooms/" .. urlEncode(roomId) .. "/chat",
			method = "POST",
			headers = { ["Content-Type"] = "application/json" },
			body = body,
		})
		if not ok then
			return false, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local decoded = Storage.decodeJSON(resBody)
		local cid = type(decoded) == "table" and (tonumber(decoded.id) or tonumber(decoded.seq)) or nil
		if cid and cid > adapter.lastChatId then
			adapter.lastChatId = cid
		end
		return true, decoded or resBody
	end

	function adapter.pollChat(afterId)
		if not adapter.enabled then
			return nil, "relay not configured"
		end
		local since = afterId or adapter.lastChatId

		if adapter.mode == "file" then
			local raw = fs.readText(roomFilePath())
			if not raw then return {} end
			local data = Storage.decodeJSON(raw)
			if type(data) ~= "table" or type(data.chats) ~= "table" then return {} end
			local out = {}
			for i = 1, #data.chats do
				local msg = data.chats[i]
				local mid = tonumber(msg.id) or tonumber(msg.seq) or 0
				if mid > since then
					if mid > adapter.lastChatId then adapter.lastChatId = mid end
					if not msg.playerId or msg.playerId ~= playerId then
						out[#out + 1] = msg
					end
				end
			end
			return out
		end

		local url = string.format("%s/rooms/%s/chat?after=%d&player=%s", baseUrl, urlEncode(roomId), since, urlEncode(playerId))
		local ok, status, resBody = httpTransport({
			url = url,
			method = "GET",
			headers = { ["Accept"] = "application/json" },
		})
		if not ok then
			return nil, "HTTP " .. tostring(status) .. ": " .. tostring(resBody)
		end
		local data, err = Storage.decodeJSON(resBody)
		if not data then
			return nil, err or "invalid JSON"
		end
		local list = (type(data) == "table" and type(data.messages) == "table") and data.messages or (type(data) == "table" and data) or {}
		local out = {}
		for i = 1, #list do
			local msg = list[i]
			if type(msg) == "table" and msg.text then
				local mid = tonumber(msg.id) or tonumber(msg.seq) or 0
				if mid > adapter.lastChatId then adapter.lastChatId = mid end
				if (not msg.playerId or msg.playerId ~= playerId) and mid > since then
					out[#out + 1] = msg
				end
			end
		end
		return out
	end

	return adapter
end

return M
