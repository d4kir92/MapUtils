local _, MapUtils = ...
if MapUtils.CreateGuildMap == nil then return end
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
