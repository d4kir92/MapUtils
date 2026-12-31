local _, MapUtils = ...
if MapUtils.GuildMembers == nil or MapUtils.Comm == nil or C_Club == nil or C_Club.GetSubscribedClubs == nil then return end
local Comm = MapUtils.Comm
local Community = {
	tag = "C",
	scale = 10000,
	tickInterval = 5,
	sendGap = 10,
	heartbeat = 30,
	moveEpsilon = 0.0015,
	scanDelay = 2,
	sendDelay = 1,
	maxGreet = 50,
	expire = 75,
	members = {},
	rosterZones = {},
	clubNames = {},
	statuses = {},
	online = {},
	known = {},
	greeted = {},
	outbox = {},
	order = {},
	lastSent = {}
}

MapUtils.CommunityMembers = Community
function Community.IsShown()
	if not MapUtils:IsPinCategoryEnabled("COMMUNITYMEMBERPINS") then return false end

	return MapUtils:GetPinScopeShown("COMMUNITYMEMBERPINS", true, false) or MapUtils:GetPinScopeShown("COMMUNITYMEMBERPINS", true, true)
end

function Community.IsZoneShown()
	return Community.IsShown() and MapUtils:GetConfig("COMMUNITYMEMBERZONES", true) == true
end

function Community.IsSharingEnabled()
	return MapUtils:IsPositionShareEnabled("COMMUNITY")
end

function Community.IsSharing()
	return MapUtils:CanSharePosition("COMMUNITY")
end

function Community.IsActive()
	return Community.IsShown() or Community.IsSharingEnabled()
end

function Community.GetName(name)
	if Comm.IsSecret(name) or type(name) ~= "string" or name == "" then return nil end
	if Ambiguate ~= nil then
		name = Ambiguate(name, "none")
		if Comm.IsSecret(name) or type(name) ~= "string" or name == "" then return nil end
	end

	return name
end

function Community.CanAccessTable(tbl)
	if type(tbl) ~= "table" or Comm.IsSecret(tbl) then return false end
	if canaccesstable ~= nil then
		local ok, accessible = pcall(canaccesstable, tbl)
		if not ok or accessible ~= true then return false end
	elseif issecrettable ~= nil then
		local ok, secret = pcall(issecrettable, tbl)
		if not ok or secret == true then return false end
	end

	return true
end

function Community.GetClubName(club)
	if not Community.CanAccessTable(club) then return nil end
	if not Comm.IsSecret(club.shortName) and type(club.shortName) == "string" and club.shortName ~= "" then return club.shortName end
	if not Comm.IsSecret(club.name) and type(club.name) == "string" and club.name ~= "" then return club.name end

	return nil
end

function Community.GetClassFile(classID)
	if Comm.IsSecret(classID) or type(classID) ~= "number" or classID <= 0 then return nil end
	if C_CreatureInfo ~= nil and C_CreatureInfo.GetClassInfo ~= nil then
		local info = C_CreatureInfo.GetClassInfo(classID)
		if Community.CanAccessTable(info) and not Comm.IsSecret(info.classFile) and type(info.classFile) == "string" then return info.classFile end
	end

	if GetClassInfo ~= nil then
		local _, classFile = GetClassInfo(classID)
		if not Comm.IsSecret(classFile) and type(classFile) == "string" then return classFile end
	end

	return nil
end

function Community.ParsePresence(presence)
	if Comm.IsSecret(presence) then return false, nil end
	local pEnum = Enum and Enum.ClubMemberPresence
	local onlineVal = pEnum and pEnum.Online or 1
	local awayVal = pEnum and pEnum.Away or 4
	local busyVal = pEnum and pEnum.Busy or 5
	if presence == onlineVal then return true, nil end
	if presence == awayVal then return true, 1 end
	if presence == busyVal then return true, 2 end

	return false, nil
end

function Community.ScanClub(club, online, rosterZones, clubNames, statuses, charType)
	if not Community.CanAccessTable(club) or Comm.IsSecret(club.clubId, club.clubType) then return end
	local clubName = Community.GetClubName(club)
	local isCharClub = club.clubType == charType
	local okMembers, memberIds = pcall(C_Club.GetClubMembers, club.clubId)
	if not okMembers or not Community.CanAccessTable(memberIds) then return end
	for _, memberId in ipairs(memberIds) do
		if not Comm.IsSecret(memberId) then
			local okInfo, info = pcall(C_Club.GetMemberInfo, club.clubId, memberId)
			local valid = okInfo and Community.CanAccessTable(info) and not Comm.IsSecret(info.isSelf, info.name, info.presence) and not info.isSelf
			local isOnline, status = false, nil
			if valid then isOnline, status = Community.ParsePresence(info.presence) end
			local name = isOnline and Community.GetName(info.name) or nil
			if name ~= nil and not Comm.IsSelf(name) then
				if clubNames[name] == nil then clubNames[name] = clubName or true end
				if status ~= nil and statuses[name] == nil then statuses[name] = status end
				if isCharClub and online[name] == nil then
					online[name] = {
						whisper = info.name,
						clubName = clubName
					}
				end

				if not Comm.IsSecret(info.zone) and type(info.zone) == "string" and info.zone ~= "" and rosterZones[name] == nil then
					rosterZones[name] = {
						name = name,
						zone = info.zone,
						class = Community.GetClassFile(info.classID),
						level = not Comm.IsSecret(info.level) and type(info.level) == "number" and info.level > 0 and info.level or nil,
						status = status,
						clubName = clubName,
						community = clubName or true
					}
				end
			end
		end
	end
end

function Community.Scan()
	Community.scanPending = nil
	local online, rosterZones, clubNames, statuses = {}, {}, {}, {}
	local guildType = Enum and Enum.ClubType and Enum.ClubType.Guild or 2
	local charType = Enum and Enum.ClubType and Enum.ClubType.Character or 1
	local okClubs, clubs = pcall(C_Club.GetSubscribedClubs)
	if okClubs and Community.CanAccessTable(clubs) then
		for _, club in ipairs(clubs) do
			if Community.CanAccessTable(club) and not Comm.IsSecret(club.clubId, club.clubType) and club.clubId ~= nil and club.clubType ~= guildType then
				Community.ScanClub(club, online, rosterZones, clubNames, statuses, charType)
			end
		end
	end

	Community.online = online
	Community.rosterZones = rosterZones
	Community.clubNames = clubNames
	Community.statuses = statuses
	for _, list in ipairs({Community.known, Community.greeted}) do
		for name in pairs(list) do
			if online[name] == nil then list[name] = nil end
		end
	end

	for name, member in pairs(Community.members) do
		if online[name] == nil then
			Community.members[name] = nil
		else
			member.clubName = clubNames[name]
			member.status = statuses[name]
		end
	end

	Community.GreetAll()
	MapUtils:MarkGuildMapDirty()
end

function Community.QueueScan()
	if Community.scanPending then return end
	Community.scanPending = true
	C_Timer.After(Community.scanDelay, Community.Scan)
end

function Community.Deliver(name, message)
	if Comm.IsMuted ~= nil and Comm.IsMuted("community") then return end
	local how = Community.online[name]
	if how == nil then return end
	if message:sub(2, 2):match("%d") and not Community.IsSharing() then return end
	Comm.RawSend(Comm.prefix, message, "WHISPER", how.whisper)
end

function Community.Pump()
	if C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown ~= nil and C_ChatInfo.InChatMessagingLockdown() then return end
	local key = tremove(Community.order, 1)
	if key == nil then
		Community.sender:Cancel()
		Community.sender = nil

		return
	end

	local item = Community.outbox[key]
	Community.outbox[key] = nil
	if item ~= nil then Community.Deliver(item[1], item[2]) end
end

function Community.Queue(name, message, isPos)
	local key = isPos and (name .. "\001P") or name
	if Community.outbox[key] == nil then tinsert(Community.order, key) end
	Community.outbox[key] = {name, message}
	if Community.sender == nil then Community.sender = C_Timer.NewTicker(Community.sendDelay, MapUtils.Profile("community Pump", Community.Pump)) end
end

function Community.GreetAll()
	if not Community.IsActive() then return end
	local sent = 0
	local guild = MapUtils:GetActiveGuildMap()
	local friends = MapUtils.FriendMembers
	for name in pairs(Community.online) do
		if sent >= Community.maxGreet then break end
		local coveredByGuild = guild ~= nil and guild.IsSharing() and IsInGuild() and guild.online[name] == true
		local coveredByFriends = friends ~= nil and friends.IsActive() and friends.online[name] ~= nil
		if not Community.greeted[name] and not coveredByGuild and not coveredByFriends then
			Community.greeted[name] = true
			Community.Queue(name, Community.tag .. "H")
			sent = sent + 1
		end
	end
end

function Community.BuildMessage(mapID, x, y)
	local taxi = UnitOnTaxi ~= nil and UnitOnTaxi("player")
	local faction = UnitFactionGroup("player")
	local _, class = UnitClass("player")
	local level = UnitLevel("player")
	if Comm.IsSecret(taxi, faction, class, level) then return nil end
	if faction ~= "Horde" and faction ~= "Alliance" then faction = "" end

	return format("%s%d:%d:%d:%s:%d:%d:%s", Community.tag, mapID, x * Community.scale + 0.5, y * Community.scale + 0.5, class or "", level or 0, taxi and 1 or 0, faction)
end

function Community.Broadcast()
	if not Community.IsSharing() or next(Community.known) == nil then return end
	local mapID, x, y = MapUtils.GuildMembers.GetOwnPosition()
	if mapID == nil then return end
	local last, now = Community.lastSent, GetTime()
	local moved = last.mapID ~= mapID or last.x == nil or math.abs(last.x - x) > Community.moveEpsilon or math.abs(last.y - y) > Community.moveEpsilon
	if last.time ~= nil and now - last.time < (moved and Community.sendGap or Community.heartbeat) then return end
	local message = Community.BuildMessage(mapID, x, y)
	if message == nil then return end
	local guild = MapUtils:GetActiveGuildMap()
	local guildShares = guild ~= nil and guild.IsSharing() and IsInGuild()
	local friends = MapUtils.FriendMembers
	local friendsShare = friends ~= nil and friends.IsSharing()
	for name in pairs(Community.known) do
		if Community.online[name] ~= nil and not (guildShares and guild.online[name] == true) and not (friendsShare and friends.online[name] ~= nil) then
			Community.Queue(name, message, true)
		end
	end

	last.mapID, last.x, last.y, last.time = mapID, x, y, now
end

function Community.SendPositionTo(name)
	if not Community.IsSharing() or name == nil or Community.online[name] == nil then return end
	local guild = MapUtils:GetActiveGuildMap()
	if guild ~= nil and guild.IsSharing() and IsInGuild() and guild.online[name] == true then return end
	local friends = MapUtils.FriendMembers
	if friends ~= nil and friends.IsSharing() and friends.online[name] ~= nil then return end
	local mapID, x, y = MapUtils.GuildMembers.GetOwnPosition()
	if mapID == nil then return end
	local message = Community.BuildMessage(mapID, x, y)
	if message ~= nil then Community.Queue(name, message, true) end
end

function Community.Store(name, mapID, x, y, class, level, taxi, faction)
	if type(mapID) ~= "number" or mapID <= 0 or type(x) ~= "number" or type(y) ~= "number" then return end
	if not (x >= 0 and x <= 1 and y >= 0 and y <= 1) or (x == 0 and y == 0) then return end
	local now = GetTime()
	local member = Community.members[name]
	if member == nil then
		member = {
			name = name
		}

		Community.members[name] = member
	end

	member.source = "MapUtils"
	member.clubName = Community.clubNames[name]
	member.status = Community.statuses[name]
	member.mapID, member.x, member.y = mapID, x, y
	member.taxi = taxi == "1"
	member.faction = (faction == "Horde" or faction == "Alliance") and faction or nil
	if type(class) == "string" and RAID_CLASS_COLORS[class] ~= nil then member.class = class end
	if type(level) == "number" and level > 0 then member.level = level end
	member.time = now
	member.expire = now + Community.expire
	MapUtils:MarkGuildMapDirty()
end

function Community.Receive(name, payload)
	if name == nil or Community.online[name] == nil or not Community.IsActive() then return end
	Community.known[name] = true
	if payload == "H" then
		Community.Queue(name, Community.tag .. "A")
		Community.SendPositionTo(name)

		return
	end

	if payload == "A" then
		Community.SendPositionTo(name)

		return
	end

	local mapID, x, y, class, level, taxi, faction = strsplit(":", payload)
	x, y = tonumber(x), tonumber(y)
	if x == nil or y == nil then return end
	Community.Store(name, tonumber(mapID), x / Community.scale, y / Community.scale, class, tonumber(level), taxi, faction)
end

function Community.Tick()
	local now = GetTime()
	for name, member in pairs(Community.members) do
		if now > member.expire then
			Community.members[name] = nil
			MapUtils:MarkGuildMapDirty()
		end
	end

	Community.Broadcast()
end

function Community.RefreshTicker()
	local active = Community.IsActive()
	if active and Community.ticker == nil then
		Community.lastSent.time = nil
		Community.ticker = C_Timer.NewTicker(Community.tickInterval, MapUtils.Profile("community Tick", Community.Tick))
	elseif not active and Community.ticker ~= nil then
		Community.ticker:Cancel()
		Community.ticker = nil
	end
end

function MapUtils:RefreshCommunityMembers()
	Community.RefreshTicker()
	Community.GreetAll()
	MapUtils:MarkGuildMapDirty()
end

function Community.OnEvent(_, event)
	if event == "PLAYER_LOGIN" then
		MapUtils:RefreshCommunityMembers()
		Community.QueueScan()

		return
	end

	Community.QueueScan()
end

Comm.Register(Community.tag, function(payload, sender, chatType)
	if chatType ~= "WHISPER" or type(payload) ~= "string" or #payload > 254 then return end
	local name = Community.GetName(sender)
	if name ~= nil and not Comm.IsSelfSender(name) then Community.Receive(name, payload) end
end)

Community.frame = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "CLUB_ADDED", "CLUB_REMOVED", "CLUB_UPDATED", "CLUB_MEMBER_ADDED", "CLUB_MEMBER_REMOVED", "CLUB_MEMBER_UPDATED", "CLUB_MEMBER_PRESENCE_UPDATED", "CLUB_MEMBERS_UPDATED"}) do
	pcall(Community.frame.RegisterEvent, Community.frame, event)
end

Community.frame:SetScript("OnEvent", MapUtils.ProfileEvent("community OnEvent", Community.OnEvent))
