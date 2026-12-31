local _, MapUtils = ...
if MapUtils.CreateGuildMap == nil then return end

local SHARE_KEYS = {
	GUILD = {"GUILDMEMBERSHAREMODE", "GUILDMEMBERSHARE"},
	FRIEND = {"FRIENDMEMBERSHAREMODE", "FRIENDMEMBERSHARE"},
	COMMUNITY = {"COMMUNITYMEMBERSHAREMODE", "COMMUNITYMEMBERSHARE"},
}

function MapUtils:GetPositionShareMode(channel)
	local keys = SHARE_KEYS[channel]
	if keys == nil then return "OFF" end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	if db == nil then return "OFF" end
	local rawMode = db[keys[1]]
	if rawMode ~= nil then return MapUtils:NormalizePositionShareMode(rawMode) end

	return MapUtils:NormalizePositionShareMode(nil, db[keys[2]] == true)
end

function MapUtils:IsPositionShareEnabled(channel)
	return MapUtils:GetPositionShareMode(channel) ~= "OFF"
end

function MapUtils:CanSharePosition(channel)
	local mode = MapUtils:GetPositionShareMode(channel)
	if mode == "ALWAYS" then return true end
	if mode == "SAFE" then return MapUtils:IsSafePositionShareZone() end

	return false
end

function MapUtils:SetPositionShareMode(channel, mode, fromShared)
	local keys = SHARE_KEYS[channel]
	if keys == nil then return end
	local norm = MapUtils:NormalizePositionShareMode(mode)
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, keys[1], norm)
	MapUtils:SV(MAUTTAB, keys[2], norm ~= "OFF")
	if channel == "GUILD" and not fromShared and MapUtils.SetSharedSetting ~= nil then
		MapUtils:SetSharedSetting("GUILDMEMBERSHAREMODE", norm)
		MapUtils:SetSharedSetting("GUILDMEMBERSHARE", norm ~= "OFF")
	end

	if MapUtils.OnPositionShareChanged ~= nil then MapUtils:OnPositionShareChanged(channel, norm) end
	if channel == "GUILD" then
		if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
	elseif channel == "FRIEND" then
		if MapUtils.RefreshFriendMembers ~= nil then MapUtils:RefreshFriendMembers() end
	elseif channel == "COMMUNITY" then
		if MapUtils.RefreshCommunityMembers ~= nil then MapUtils:RefreshCommunityMembers() end
	end
end

local function EnsureGuildPasswordTables()
	MAUTTAB = MAUTTAB or {}
	if type(MAUTTAB["GUILDPASSWORDS"]) ~= "table" then MAUTTAB["GUILDPASSWORDS"] = {} end
	if type(MAUTTAB["GUILDPASSWORDUSE"]) ~= "table" then MAUTTAB["GUILDPASSWORDUSE"] = {} end
	if type(MAUTTAB["GUILDPASSWORDACTIVE"]) ~= "table" then MAUTTAB["GUILDPASSWORDACTIVE"] = {} end

	return MAUTTAB["GUILDPASSWORDS"], MAUTTAB["GUILDPASSWORDUSE"], MAUTTAB["GUILDPASSWORDACTIVE"]
end

function MapUtils:GetGuildPasswordState(guildKey)
	guildKey = guildKey or MapUtils:GetGuildPasswordKey()
	local isGM = MapUtils:IsPlayerGuildMaster()
	if guildKey == nil then return "", false, nil, isGM, nil end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	local pwds = db ~= nil and type(db["GUILDPASSWORDS"]) == "table" and db["GUILDPASSWORDS"] or nil
	local uses = db ~= nil and type(db["GUILDPASSWORDUSE"]) == "table" and db["GUILDPASSWORDUSE"] or nil
	local actives = db ~= nil and type(db["GUILDPASSWORDACTIVE"]) == "table" and db["GUILDPASSWORDACTIVE"] or nil
	local pwd = pwds ~= nil and type(pwds[guildKey]) == "string" and pwds[guildKey] or ""
	local usePwd = uses ~= nil and uses[guildKey] == true or false
	local activeTag = nil
	if actives ~= nil then activeTag = actives[guildKey] end
	if isGM and pwd ~= "" then
		local gmTag = MapUtils:ComputeGuildPasswordTag(guildKey, pwd)
		if gmTag ~= nil then activeTag = gmTag end
	end

	return pwd, usePwd, activeTag, isGM, guildKey
end

function MapUtils:IsGuildPasswordActive(guildKey)
	local _, _, activeTag = MapUtils:GetGuildPasswordState(guildKey)

	return type(activeTag) == "string" and activeTag ~= ""
end

function MapUtils:IsGuildPasswordOptionVisible(guildKey)
	local _, _, activeTag, isGM, key = MapUtils:GetGuildPasswordState(guildKey)
	if key == nil then return false end
	if isGM then return true end

	return type(activeTag) == "string" and activeTag ~= ""
end

function MapUtils:SaveGuildPassword(password, asGM, fromSync)
	local guildKey = MapUtils:GetGuildPasswordKey()
	if guildKey == nil then return false end
	local clean = strtrim(tostring(password or ""))
	if #clean > 32 then clean = clean:sub(1, 32) end
	local pwds, uses, actives = EnsureGuildPasswordTables()
	if clean ~= "" then
		pwds[guildKey] = clean
	else
		pwds[guildKey] = nil
	end

	local gmMode = asGM == true and MapUtils:IsPlayerGuildMaster()
	if gmMode then
		if clean ~= "" then
			actives[guildKey] = MapUtils:ComputeGuildPasswordTag(guildKey, clean)
			if uses[guildKey] == nil then uses[guildKey] = true end
		else
			actives[guildKey] = false
			uses[guildKey] = false
		end
	else
		if clean ~= "" then
			if uses[guildKey] == nil then uses[guildKey] = true end
		else
			uses[guildKey] = false
		end
	end

	if not fromSync and MapUtils.SyncGuildPassword ~= nil then
		MapUtils:SyncGuildPassword("MapUtils", guildKey, clean, uses[guildKey] == true, actives[guildKey], gmMode)
	end

	if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
	if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end

	return true
end

function MapUtils:SetUseGuildPassword(enabled, fromSync)
	local guildKey = MapUtils:GetGuildPasswordKey()
	if guildKey == nil then return false end
	local pwds, uses, actives = EnsureGuildPasswordTables()
	local val = enabled == true
	uses[guildKey] = val
	if not fromSync and MapUtils.SyncGuildPassword ~= nil then
		MapUtils:SyncGuildPassword("MapUtils", guildKey, pwds[guildKey] or "", val, actives[guildKey], false)
	end

	if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
	if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end

	return true
end

local Guild = MapUtils:CreateGuildMap({
	owner = "MapUtils",
	priority = 10,
	isHidden = function(mapID, kind)
		if MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown() then return true end
		if kind == "friend" then return not MapUtils:IsPinCategoryEnabled("FRIENDMEMBERPINS") or not MapUtils:GetPinScopeShown("FRIENDMEMBERPINS", true, MapUtils:IsPinScopeAzeroth(mapID)) end
		if kind == "community" then return not MapUtils:IsPinCategoryEnabled("COMMUNITYMEMBERPINS") or not MapUtils:GetPinScopeShown("COMMUNITYMEMBERPINS", true, MapUtils:IsPinScopeAzeroth(mapID)) end
		if not MapUtils:IsPinCategoryEnabled("GUILDMEMBERPINS") then return true end

		return not MapUtils:GetGuildPinScopeShown(MapUtils:IsPinScopeAzeroth(mapID))
	end,
	getShareMode = function() return MapUtils:GetPositionShareMode("GUILD") end,
	getGuildPasswordConfig = function(guildKey)
		local pwd, usePwd, activeTag = MapUtils:GetGuildPasswordState(guildKey)

		return pwd, usePwd, activeTag
	end,
	onGuildPasswordState = function(guildKey, activeTag)
		local _, uses, actives = EnsureGuildPasswordTables()
		local prev = actives[guildKey]
		actives[guildKey] = activeTag
		if activeTag == false and not MapUtils:IsPlayerGuildMaster() then uses[guildKey] = false end
		if prev ~= activeTag and MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
	end,
	onGuildPasswordSync = function(guildKey, password, usePassword, activeTag)
		local pwds, uses, actives = EnsureGuildPasswordTables()
		pwds[guildKey] = (type(password) == "string" and password ~= "") and password or nil
		uses[guildKey] = usePassword == true
		if activeTag ~= nil then actives[guildKey] = activeTag end
		if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
		if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
	end,
	getClip = function(mapID)
		if MapUtils.IsOneMap ~= nil and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsOneMap() and MapUtils:IsZoneDetailMap(mapID) then return -50, 51 end

		return 0, 1
	end,
	getZoneSpace = function(mapID)
		if MapUtils.IsZoneDetailMap ~= nil and MapUtils.GetZoneDetailSpace ~= nil and MapUtils:IsZoneDetailMap(mapID) then return MapUtils:GetZoneDetailSpace(mapID) end
	end,
	setPinScale = function(pin, scale) if MapUtils.SetCanvasPinScale ~= nil then MapUtils:SetCanvasPinScale(pin, scale) end end,
	getPinSizeFactor = function(kind) return MapUtils:GetPinSizeFactor(kind == "friend" and "FRIENDMEMBERPINS" or (kind == "community" and "COMMUNITYMEMBERPINS" or "GUILDMEMBERPINS")) end,
	getFriends = function() return MapUtils.FriendMembers ~= nil and MapUtils.FriendMembers.members or nil end,
	isFriend = function(name) return MapUtils.FriendMembers ~= nil and MapUtils.FriendMembers.online[name] ~= nil end,
	friendLabel = function() return MapUtils:Trans("LID_FRIEND") end,
	getCommunities = function() return MapUtils.CommunityMembers ~= nil and MapUtils.CommunityMembers.members or nil end,
	getCommunityZones = function() return MapUtils.CommunityMembers ~= nil and MapUtils.CommunityMembers.IsZoneShown() and MapUtils.CommunityMembers.rosterZones or nil end,
	isCommunity = function(name) return MapUtils.CommunityMembers ~= nil and MapUtils.CommunityMembers.clubNames[name] or false end,
	communityLabel = function() return MapUtils:Trans("LID_COMMUNITY") end,
	attach = function(guild)
		if MapUtils.CanvasPinLists ~= nil then tinsert(MapUtils.CanvasPinLists, guild.pins) end
		if MapUtils.RegisterRenderLayer ~= nil then MapUtils:RegisterRenderLayer("Guild pins", function() return guild.pins end) end
		if MapUtils.CanvasPinUpdaters ~= nil then
			tinsert(MapUtils.CanvasPinUpdaters, function()
				if guild.IsActive == nil or guild.IsActive() then
					guild.UpdatePins()
				else
					guild.HidePins()
				end
			end)
		end
	end
})

if Guild == nil then return end
local baseSend = Guild.Send
Guild.Send = function(message)
	if MapUtils.Comm ~= nil and MapUtils.Comm.IsMuted ~= nil and MapUtils.Comm.IsMuted("mapmu") then return false end

	return baseSend(message)
end
MapUtils.GuildMembers = Guild
function MapUtils:RefreshGuildMembers()
	Guild.Refresh()
end

function MapUtils:GetGuildPinScopeShown(azeroth)
	if MapUtils:ArePinsHidden() then return false end

	return MapUtils:GetGuildPinScopeSetting(azeroth)
end

function MapUtils:GetGuildPinScopeSetting(azeroth)
	if MapUtils:GetConfig("GUILDMEMBERPINS", true) ~= true then return false end
	local db = type(MAUTTAB) == "table" and MAUTTAB or nil
	local zone = db == nil or db["GUILDMEMBERPINS_ZONE"] ~= false
	if not azeroth then return zone end
	if db == nil or db["GUILDMEMBERPINS_AZEROTH"] == nil then return MapUtils:GetPinAzerothDefault("GUILDMEMBERPINS", zone) end

	return db["GUILDMEMBERPINS_AZEROTH"] == true
end

function MapUtils:SetGuildPinScopeShown(azeroth, value)
	if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
	local zone, az = MapUtils:GetGuildPinScopeSetting(false), MapUtils:GetGuildPinScopeSetting(true)
	if azeroth then
		az = value == true
	else
		zone = value == true
	end

	MapUtils:SV(MAUTTAB, "GUILDMEMBERPINS_ZONE", zone)
	MapUtils:SV(MAUTTAB, "GUILDMEMBERPINS_AZEROTH", az)
	MapUtils:SetGuildOption("GUILDMEMBERPINS", zone or az)
end
