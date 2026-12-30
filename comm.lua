local _, MapUtils = ...
local Comm = {
	prefix = "MapUtils",
	channel = "MapUtils",
	handlers = {},
	queue = {},
	maxQueue = 40,
	gap = 1.2,
	nextSend = 0,
	joinDelay = 12,
	retry = 5,
	maxWait = 120,
	OWN_CHANNEL = "__OWN_CHANNEL__",
	joined = false,
	EMPTYWINDOW = 2,
	muted = {},
	stats = {},
	statsStarted = GetTime(),
	statsClock = date and date("%H:%M:%S") or "",
	EXT_MAP_PREFIXES = {
		GMD1 = true,
		GuildMapEx1 = true,
		GQHMAP = true,
		GCF1 = true,
		Kinship = true,
	},
	NO_DUPE_CATEGORIES = {
		addons = true,
		none = true,
		mapmu = true,
		mapgh = true,
		mapext = true,
		friends = true,
		community = true,
		instpos = true,
	},
	traffic = {
		muSec = 0,
		muSecCount = 0,
		muSecCats = {},
		muSecSenders = {},
		muPeak = 0,
		muPeakClock = "",
		muPeakCat = "",
		recentCur = {},
		recentPrev = {},
		recentCount = 0,
		recentSwapAt = GetTime(),
		queries = {},
		bursts = {},
		activeBurst = nil,
	},
}

MapUtils.Comm = Comm
function Comm.IsSecret(...)
	if issecretvalue == nil then return false end
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if issecretvalue(value) then return true end
	end

	return false
end

function Comm.IsEnabled()
	return MapUtils:GetConfig("COMMCHANNEL", true) == true
end

function Comm.IsSelf(sender)
	local key, ownName = MapUtils:GetPlayerCharacterKey()
	if key and (sender == key or sender == ownName) then return true end
	if key and not MapUtils:IsForever() then return false end

	local name, realm = UnitFullName("player")
	if not MapUtils:CanAccessValues(name, realm) or name == nil then return key == nil end
	if sender == name then return true end

	return realm ~= nil and realm ~= "" and sender == name .. "-" .. realm
end

function Comm.IsSelfSender(sender)
	if type(sender) ~= "string" or sender == "" then return false end
	if Comm.IsSelf(sender) then return true end
	local guild = MapUtils.GuildMembers
	if guild ~= nil and guild.IsSelfSender ~= nil and guild.IsSelfSender(sender) then return true end

	return false
end

function Comm.GetSenderKey(sender)
	if type(sender) ~= "string" then return "?" end
	local shortName = strsplit("-", sender)

	return strlower(shortName or sender)
end

function Comm.FormatBytes(bytes)
	bytes = bytes or 0
	if bytes < 1024 then return format("%d B", bytes) end
	if bytes < 1048576 then return format("%.1f KB", bytes / 1024) end

	return format("%.2f MB", bytes / 1048576)
end

function Comm.IsOwnCategory(category)
	return category ~= "addons" and category ~= "none" and category ~= "mapgh" and category ~= "mapext"
end

function Comm.GetCategory(prefix, message, channel)
	if prefix == Comm.prefix then
		if type(message) ~= "string" or message == "" then return "unknown" end
		local tag = strsub(message, 1, 1)
		if tag == "G" then
			if channel == nil or channel == "GUILD" then
				local mapID, x, y, _, _, source = strsplit(":", strsub(message, 2))
				if tonumber(mapID) and tonumber(x) and tonumber(y) then
					if source == "GuildHelper" then return "mapgh" end

					return "mapmu"
				end
			end

			return "unknown"
		end
		if tag == "F" then return "friends" end
		if tag == "C" then return "community" end
		if tag == "T" then return "transports" end

		return "unknown"
	end
	if prefix == "MapUtilsCV" then return "convergences" end
	if prefix == "D4InstPos" then return "instpos" end
	if prefix == "OpenMapLoc" then
		if channel == "GUILD" then return "mapext" end

		return "friends"
	end
	if Comm.EXT_MAP_PREFIXES[prefix] then return "mapext" end

	return "addons"
end

function Comm.GetSubType(category, prefix, message)
	if category == "addons" then return tostring(prefix or "?"), false end
	if category == "mapmu" then return "MAP:MU", false end
	if category == "mapgh" then return "MAP:GH", false end
	if category == "mapext" then return tostring(prefix or "?"), false end
	if type(message) ~= "string" then return "?", false end
	if category == "friends" then
		if prefix == "OpenMapLoc" then
			local kind = strsplit("\t", message)

			return "OpenMap:" .. strsub(tostring(kind or "?"), 1, 10), kind == "H1"
		end
		local body = strsub(message, 2)
		if body == "H" then return "F:H", true end
		if body == "A" then return "F:A", false end

		return "F:pos", false
	end
	if category == "community" then
		local body = strsub(message, 2)
		if body == "H" then return "C:H", true end
		if body == "A" then return "C:A", false end

		return "C:pos", false
	end
	if category == "transports" then
		local kind = strsub(message, 2, 2)
		if kind == "?" then return "T:?", true end
		if kind == "!" then return "T:!", false end

		return "T:other", false
	end
	if category == "convergences" then
		if message == "Q" then return "CV:Q", true end
		if strsub(message, 1, 2) == "P;" then return "CV:P", false end

		return "CV:other", false
	end
	if category == "instpos" then
		local head = message:match("^([^:;~|]+)") or "?"

		return "IP:" .. strsub(head, 1, 10), false
	end

	return strsub(message, 1, 8), false
end

function Comm.IsMuted(category)
	return category ~= nil and Comm.muted[category] == true
end

function Comm.SetMuted(category, muted)
	if category == nil then return end
	if type(MAUTTAB) == "table" then
		if type(MAUTTAB.COMMMUTED) ~= "table" then MAUTTAB.COMMMUTED = Comm.muted end
		Comm.muted = MAUTTAB.COMMMUTED
	end
	Comm.muted[category] = muted and true or nil
end

function Comm.LoadMuted()
	if type(MAUTTAB) ~= "table" then return end
	if type(MAUTTAB.COMMMUTED) ~= "table" then MAUTTAB.COMMMUTED = {} end
	for k, v in pairs(Comm.muted) do
		if v and MAUTTAB.COMMMUTED[k] == nil then MAUTTAB.COMMMUTED[k] = true end
	end
	Comm.muted = MAUTTAB.COMMMUTED
	local count = 0
	for _ in pairs(Comm.muted) do count = count + 1 end
	if count > 0 then
		print(format("|cffff8000[MapUtils Comm]|r %d message category(ies) muted (/mumute)", count))
	end
end

function Comm.GetQueueCount()
	local total = #Comm.queue
	local friends = MapUtils.FriendMembers
	if friends ~= nil and type(friends.order) == "table" then total = total + #friends.order end
	local community = MapUtils.CommunityMembers
	if community ~= nil and type(community.order) == "table" then total = total + #community.order end

	return total
end

function Comm.Count(category, field)
	local stats = Comm.stats[category]
	if stats == nil then
		stats = {
			sent = 0,
			received = 0,
			empty = 0,
			txBytes = 0,
			rxBytes = 0,
			dupes = 0,
			peak = 0,
			secTime = 0,
			secCount = 0,
			subs = {},
			subCount = 0,
			senders = {},
			senderCount = 0,
			channels = {},
		}
		Comm.stats[category] = stats
	end
	stats[field] = (stats[field] or 0) + 1

	return stats
end

function Comm.ResetStats()
	wipe(Comm.stats)
	local now = GetTime()
	Comm.statsStarted = now
	Comm.statsClock = date and date("%H:%M:%S") or ""
	local t = Comm.traffic
	t.muSec = 0
	t.muSecCount = 0
	wipe(t.muSecCats)
	wipe(t.muSecSenders)
	t.muPeak = 0
	t.muPeakClock = ""
	t.muPeakCat = ""
	t.recentCur = {}
	t.recentPrev = {}
	t.recentCount = 0
	t.recentSwapAt = now
	wipe(t.queries)
	wipe(t.bursts)
	t.activeBurst = nil
end

function Comm.TrackBurst(now, sec, category, senderKey)
	local t = Comm.traffic
	local clock = date and date("%H:%M:%S") or ""
	if t.muSec ~= sec then
		t.muSec = sec
		t.muSecCount = 0
		wipe(t.muSecCats)
		wipe(t.muSecSenders)
		if t.activeBurst and sec - t.activeBurst.lastActiveSec > 3 then t.activeBurst = nil end
	end
	t.muSecCount = t.muSecCount + 1
	t.muSecCats[category] = (t.muSecCats[category] or 0) + 1
	if senderKey then t.muSecSenders[senderKey] = (t.muSecSenders[senderKey] or 0) + 1 end
	if t.muSecCount > t.muPeak then
		t.muPeak = t.muSecCount
		t.muPeakClock = clock
		local topCat, topN = category, 0
		for k, v in pairs(t.muSecCats) do
			if v > topN then
				topCat = k
				topN = v
			end
		end
		t.muPeakCat = topCat
	end

	local burst = t.activeBurst
	if not burst and t.muSecCount >= 10 then
		local trigger, fallback
		for index = #t.queries, 1, -1 do
			local q = t.queries[index]
			if now - q.t <= 20 then
				if not fallback then fallback = q end
				if q.cat == category then
					trigger = q
					break
				end
			end
		end
		trigger = trigger or fallback

		burst = {
			startT = now,
			startClock = clock,
			endT = now,
			endClock = clock,
			lastActiveSec = sec,
			peakRate = t.muSecCount,
			totalMsgs = t.muSecCount,
			cats = {},
			senders = {},
			senderCount = 0,
			trigger = trigger,
		}
		for k, v in pairs(t.muSecCats) do burst.cats[k] = v end
		for k, v in pairs(t.muSecSenders) do
			burst.senders[k] = v
			burst.senderCount = burst.senderCount + 1
		end
		t.activeBurst = burst
		tinsert(t.bursts, burst)
		if #t.bursts > 15 then tremove(t.bursts, 1) end
	elseif burst then
		burst.totalMsgs = burst.totalMsgs + 1
		burst.cats[category] = (burst.cats[category] or 0) + 1
		if senderKey then
			if not burst.senders[senderKey] and burst.senderCount < 250 then
				burst.senders[senderKey] = 1
				burst.senderCount = burst.senderCount + 1
			elseif burst.senders[senderKey] then
				burst.senders[senderKey] = burst.senders[senderKey] + 1
			end
		end
		if t.muSecCount >= 5 then
			burst.lastActiveSec = sec
			burst.endT = now
			burst.endClock = clock
		end
		if t.muSecCount > burst.peakRate then burst.peakRate = t.muSecCount end
	end
end

function Comm.RecordMessage(category, field, prefix, message, channel, sender)
	local stats = Comm.Count(category, field)
	local bytes = type(message) == "string" and #message or 0
	if field == "sent" then
		stats.txBytes = stats.txBytes + bytes
	else
		stats.rxBytes = stats.rxBytes + bytes
	end

	local ch = type(channel) == "string" and channel ~= "" and channel or "?"
	stats.channels[ch] = (stats.channels[ch] or 0) + 1

	local now = GetTime()
	local sec = floor(now)
	if stats.secTime == sec then
		stats.secCount = stats.secCount + 1
	else
		stats.secTime = sec
		stats.secCount = 1
	end
	if stats.secCount > stats.peak then stats.peak = stats.secCount end

	local subKey, isQuery = Comm.GetSubType(category, prefix, message)
	local sub = stats.subs[subKey]
	if not sub then
		if stats.subCount >= 40 then
			subKey = "(other)"
			sub = stats.subs[subKey]
		end
		if not sub then
			sub = {sent = 0, received = 0, txBytes = 0, rxBytes = 0, dupes = 0}
			stats.subs[subKey] = sub
			stats.subCount = stats.subCount + 1
		end
	end
	sub[field] = sub[field] + 1
	if field == "sent" then
		sub.txBytes = sub.txBytes + bytes
	else
		sub.rxBytes = sub.rxBytes + bytes
	end

	local senderKey
	if field == "received" and type(sender) == "string" and category ~= "addons" then
		senderKey = Comm.GetSenderKey(sender)
		if stats.senders[senderKey] then
			stats.senders[senderKey] = stats.senders[senderKey] + 1
		elseif stats.senderCount < 250 then
			stats.senders[senderKey] = 1
			stats.senderCount = stats.senderCount + 1
		end
	end

	if field == "received" and type(message) == "string" and not Comm.NO_DUPE_CATEGORIES[category] then
		local t = Comm.traffic
		if now - t.recentSwapAt >= 60 or t.recentCount >= 2000 then
			t.recentPrev = t.recentCur
			t.recentCur = {}
			t.recentCount = 0
			t.recentSwapAt = now
		end
		local fp = category .. "\001" .. tostring(prefix or "") .. "\001" .. message
		if t.recentCur[fp] or t.recentPrev[fp] then
			stats.dupes = stats.dupes + 1
			sub.dupes = sub.dupes + 1
		end
		if not t.recentCur[fp] then
			t.recentCur[fp] = true
			t.recentCount = t.recentCount + 1
		end
	end

	if Comm.IsOwnCategory(category) then
		if isQuery then
			local q = {
				t = now,
				clock = date and date("%H:%M:%S") or "",
				cat = category,
				dir = field == "sent" and "TX" or "RX",
				sub = subKey,
				sender = field == "sent" and "self" or (sender and strsplit("-", sender) or "?"),
				senderKey = senderKey,
				payload = type(message) == "string" and strsub(message, 1, 48) or "",
			}
			tinsert(Comm.traffic.queries, q)
			if #Comm.traffic.queries > 50 then tremove(Comm.traffic.queries, 1) end
		end
		Comm.TrackBurst(now, sec, category, senderKey)
	end
end

function Comm.OnEmptyLine()
	local last = Comm.lastAddonSend
	local recent = last and GetTime() - last[3] <= Comm.EMPTYWINDOW
	Comm.Count(recent and last[5] or "none", "empty")
	if not Comm.reportEmpty then return end
	if last then
		print(format("|cffff8000[MapUtils Comm] Empty system line!|r Last addon message: %s %s %.1fs ago: %s", last[1], last[2], GetTime() - last[3], last[4]))
	else
		print("|cffff8000[MapUtils Comm] Empty system line!|r No addon message sent since tracking started")
	end
end

function Comm.WatchTraffic()
	if Comm.trafficWatched then return end
	Comm.trafficWatched = true
	local function onSend(prefix, message, channel)
		if not MapUtils:CanAccessValues(prefix, message, channel) or type(message) ~= "string" then return end
		local category = Comm.GetCategory(prefix, message, channel)
		Comm.RecordMessage(category, "sent", prefix, message, channel)
		Comm.lastAddonSend = {tostring(prefix), tostring(channel or "?"), GetTime(), strsub(message, 1, 16), category}
	end
	if C_ChatInfo and C_ChatInfo.SendAddonMessage then
		hooksecurefunc(C_ChatInfo, "SendAddonMessage", onSend)
	elseif SendAddonMessage then
		hooksecurefunc("SendAddonMessage", onSend)
	end
	if BNSendGameData then
		hooksecurefunc("BNSendGameData", function(_, prefix, message)
			if not MapUtils:CanAccessValues(prefix, message) or type(message) ~= "string" then return end
			local category = Comm.GetCategory(prefix, message, "BNET")
			Comm.RecordMessage(category, "sent", prefix, message, "BNET")
			Comm.lastAddonSend = {tostring(prefix), "BNET", GetTime(), strsub(message, 1, 16), category}
		end)
	end

	local watcher = CreateFrame("FRAME")
	watcher:RegisterEvent("CHAT_MSG_ADDON")
	watcher:RegisterEvent("CHAT_MSG_SYSTEM")
	pcall(watcher.RegisterEvent, watcher, "BN_CHAT_MSG_ADDON")
	watcher:SetScript("OnEvent", function(_, event, first, message, channel, sender)
		if event == "CHAT_MSG_ADDON" then
			if not MapUtils:CanAccessValues(first, message, sender) or type(sender) ~= "string" or Comm.IsSelfSender(sender) then return end
			local ch = MapUtils:CanAccessValue(channel) and channel or "?"
			Comm.RecordMessage(Comm.GetCategory(first, message, ch), "received", first, message, ch, sender)

			return
		end
		if event == "BN_CHAT_MSG_ADDON" then
			if not MapUtils:CanAccessValues(first, message) or type(message) ~= "string" then return end
			local acc = MapUtils:CanAccessValue(sender) and sender or nil
			local friends = MapUtils.FriendMembers
			local name = acc ~= nil and friends ~= nil and friends.accounts ~= nil and friends.accounts[acc] or (acc ~= nil and ("BNet#" .. tostring(acc)) or "BNet")
			Comm.RecordMessage(Comm.GetCategory(first, message, "BNET"), "received", first, message, "BNET", name)

			return
		end
		if not MapUtils:CanAccessValue(first) or first ~= "" then return end
		Comm.OnEmptyLine()
	end)
	Comm.watcher = watcher
end

function Comm.GetChannelNumber()
	if GetChannelName == nil then return nil end
	local number = GetChannelName(Comm.channel)
	if Comm.IsSecret(number) or type(number) ~= "number" or number <= 0 then return nil end

	return number
end

function Comm.HideChannel()
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local frame = _G["ChatFrame" .. i]
		if frame ~= nil then
			if ChatFrame_RemoveChannel ~= nil then
				pcall(ChatFrame_RemoveChannel, frame, Comm.channel)
			elseif frame.RemoveChannel ~= nil then
				pcall(frame.RemoveChannel, frame, Comm.channel)
			end
		end
	end
end

function Comm.GetLastChannelNumber()
	local last = 0
	local list = {GetChannelList()}
	for i = 1, #list, 3 do
		local id = list[i]
		if not Comm.IsSecret(id) and type(id) == "number" and id > last then last = id end
	end

	return last
end

function Comm.MoveLast()
	Comm.movePending = nil
	if GetChannelList == nil or C_ChatInfo == nil or C_ChatInfo.SwapChatChannelsByChannelIndex == nil then return end
	if InCombatLockdown() then
		Comm.ScheduleMoveLast(5)

		return
	end

	local own = Comm.GetChannelNumber()
	if own == nil then return end
	local last = Comm.GetLastChannelNumber()
	if own >= last then return end
	for index = own, last - 1 do
		pcall(C_ChatInfo.SwapChatChannelsByChannelIndex, index, index + 1)
	end

	C_Timer.After(0.5, Comm.HideChannel)
end

function Comm.ScheduleMoveLast(delay)
	if Comm.movePending then return end
	Comm.movePending = true
	C_Timer.After(delay or 1, Comm.MoveLast)
end

function Comm.Join()
	if not Comm.IsEnabled() or JoinTemporaryChannel == nil then return end
	if Comm.GetChannelNumber() == nil then pcall(JoinTemporaryChannel, Comm.channel) end
	Comm.joined = true
	C_Timer.After(1, Comm.HideChannel)
	C_Timer.After(5, Comm.HideChannel)
	Comm.ScheduleMoveLast(2)
end

function Comm.HasDefaultChannels()
	if GetChannelName == nil then return true end
	local number = GetChannelName(1)
	if Comm.IsSecret(number) then return true end

	return type(number) == "number" and number > 0
end

function Comm.ScheduleJoin(delay)
	if Comm.waiting then return end
	Comm.waiting = true
	C_Timer.After(delay, Comm.TryJoin)
end

function Comm.TryJoin()
	Comm.waiting = nil
	if not Comm.IsEnabled() then return end
	if Comm.GetChannelNumber() ~= nil then return Comm.Join() end
	if IsInInstance() then
		Comm.deadline = GetTime() + Comm.maxWait
	elseif Comm.HasDefaultChannels() or GetTime() >= (Comm.deadline or 0) then
		return Comm.Join()
	end

	Comm.ScheduleJoin(Comm.retry)
end

function Comm.Leave()
	Comm.joined = false
	if LeaveChannelByName ~= nil and Comm.GetChannelNumber() ~= nil then pcall(LeaveChannelByName, Comm.channel) end
end

function MapUtils:RefreshCommChannel()
	if Comm.IsEnabled() then
		Comm.deadline = GetTime()
		Comm.TryJoin()
	else
		Comm.Leave()
	end
end

function Comm.GetGroupType()
	if LE_PARTY_CATEGORY_INSTANCE ~= nil and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid() then return "RAID" end
	if IsInGroup() then return "PARTY" end

	return nil
end

function Comm.GetTargets(dist, target)
	local targets = {}
	if dist == "ALL" or dist == "CHANNEL" then
		local ownNumber = Comm.GetChannelNumber()
		local number = target or ownNumber
		if number ~= nil and Comm.IsEnabled() then
			local queuedTarget = (target == nil or target == ownNumber) and Comm.OWN_CHANNEL or tostring(number)
			tinsert(targets, {"CHANNEL", queuedTarget})
		end
	end

	if (dist == "ALL" or dist == "GUILD") and IsInGuild() then tinsert(targets, {"GUILD"}) end
	if dist == "ALL" or dist == "GROUP" then
		local group = Comm.GetGroupType()
		if group ~= nil then tinsert(targets, {group}) end
	elseif dist == "PARTY" or dist == "RAID" or dist == "INSTANCE_CHAT" or dist == "WHISPER" then
		tinsert(targets, {dist, target})
	end

	return targets
end

function Comm.RawSend(prefix, message, chatType, target)
	if Comm.IsMuted(Comm.GetCategory(prefix, message, chatType)) then return false end
	if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return false end
	if C_ChatInfo.InChatMessagingLockdown ~= nil and C_ChatInfo.InChatMessagingLockdown() then return false end
	local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, message, chatType, target)

	return ok and (result == nil or result == true or result == 0)
end

function Comm.Pump()
	if #Comm.queue == 0 then
		if Comm.ticker ~= nil then Comm.ticker:Cancel() end
		Comm.ticker = nil

		return
	end

	if GetTime() < Comm.nextSend then return end
	if C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown ~= nil and C_ChatInfo.InChatMessagingLockdown() then return end
	while #Comm.queue > 0 do
		local item = tremove(Comm.queue, 1)
		local chatType, target = item[3], item[4]
		local valid = true
		if chatType == "CHANNEL" and target == Comm.OWN_CHANNEL then
			local number = Comm.IsEnabled() and Comm.GetChannelNumber() or nil
			if number ~= nil then
				target = tostring(number)
			else
				valid = false
			end
		elseif chatType == "GUILD" then
			valid = IsInGuild()
		elseif chatType == "PARTY" or chatType == "RAID" or chatType == "INSTANCE_CHAT" then
			valid = Comm.GetGroupType() == chatType
		end

		if valid then
			Comm.nextSend = GetTime() + Comm.gap
			Comm.RawSend(item[1], item[2], chatType, target)

			return
		end
	end

	if #Comm.queue == 0 and Comm.ticker ~= nil then
		Comm.ticker:Cancel()
		Comm.ticker = nil
	end
end

function Comm.Enqueue(prefix, message, chatType, target)
	if Comm.IsMuted(Comm.GetCategory(prefix, message, chatType)) then return false end
	if #Comm.queue >= Comm.maxQueue then return false end
	tinsert(Comm.queue, {prefix, message, chatType, target})
	if Comm.ticker == nil then Comm.ticker = C_Timer.NewTicker(0.2, MapUtils.Profile("comm Pump", Comm.Pump)) end

	return true
end

function Comm.SendPrefixed(prefix, message, dist, target)
	local sent = {}
	for _, item in ipairs(Comm.GetTargets(dist, target)) do
		if Comm.Enqueue(prefix, message, item[1], item[2]) then tinsert(sent, item[1] == "CHANNEL" and Comm.channel or item[1]) end
	end

	return sent
end

function Comm.Send(tag, payload, dist, target)
	return Comm.SendPrefixed(Comm.prefix, tag .. payload, dist, target)
end

function Comm.Register(tag, handler)
	Comm.handlers[tag] = handler
end

function Comm.GetReplyTarget(chatType)
	if chatType == "CHANNEL" then return "CHANNEL", Comm.GetChannelNumber() end
	if chatType == "GUILD" or chatType == "PARTY" or chatType == "RAID" or chatType == "INSTANCE_CHAT" then return chatType, nil end

	return nil, nil
end

function Comm.OnNotice(...)
	local baseName = select(9, ...)
	if Comm.IsSecret(baseName) then return end
	if type(baseName) == "string" and strlower(baseName) == strlower(Comm.channel) then C_Timer.After(0.5, Comm.HideChannel) end
	if Comm.joined then Comm.ScheduleMoveLast(1) end
end

function Comm.OnEvent(_, event, ...)
	if event == "PLAYER_LOGIN" then
		Comm.LoadMuted()
		Comm.deadline = GetTime() + Comm.maxWait
		Comm.ScheduleJoin(Comm.joinDelay)

		return
	end

	if event == "CHAT_MSG_CHANNEL_NOTICE" then
		Comm.OnNotice(...)

		return
	end

	local prefix, message, chatType, sender = ...
	if Comm.IsSecret(prefix, message, chatType, sender) or prefix ~= Comm.prefix then return end
	if type(message) ~= "string" or type(sender) ~= "string" or message == "" or Comm.IsSelfSender(sender) then return end
	local handler = Comm.handlers[message:sub(1, 1)]
	if handler ~= nil then pcall(handler, message:sub(2), sender, chatType) end
end

if C_ChatInfo ~= nil and C_ChatInfo.RegisterAddonMessagePrefix ~= nil then C_ChatInfo.RegisterAddonMessagePrefix(Comm.prefix) end
Comm.frame = CreateFrame("FRAME")
Comm.frame:RegisterEvent("PLAYER_LOGIN")
Comm.frame:RegisterEvent("CHAT_MSG_ADDON")
Comm.frame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
Comm.frame:SetScript("OnEvent", MapUtils.ProfileEvent("comm OnEvent", Comm.OnEvent))
Comm.WatchTraffic()
