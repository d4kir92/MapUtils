local _, MapUtils = ...
local PinVisibility = {
	sizeMin = 50,
	sizeMax = 200,
	sizeStep = 5,
	azerothCache = {},
	enabledKeys = {},
	modKeys = {},
	azerothKeys = {},
	sizeKeys = {},
	minimapSizeKeys = {},
	minimapBaseScale = 0.6,
	kindKeys = {
		["dungeon"] = "DUNGEONWORLDMAPPINS",
		["meetingstone"] = "MEETINGSTONEWORLDMAPPINS",
		["flight"] = "FLIGHTWORLDMAPPINS",
		["crossing"] = "CROSSINGWORLDMAPPINS",
		["spirithealer"] = "SPIRITHEALERWORLDMAPPINS",
		["convergence"] = "CONVERGENCEWORLDMAPPINS",
		["librarybook"] = "LIBRARYBOOKWORLDMAPPINS",
		["profession"] = "PROFESSIONWORLDMAPPINS",
		["darkmoonfaire"] = "DARKMOONWORLDMAPPINS",
		["npcservice"] = "NPCSERVICEWORLDMAPPINS",
		["town"] = "TOWNPOIS",
		["capital"] = "CAPITALPOIS",
	},
	pierKey = "WORLDMAPPINS",
	sizeDefaults = {
		["LIBRARYBOOKWORLDMAPPINS"] = 65,
		["PROFESSIONWORLDMAPPINS"] = 75,
		["NPCSERVICEWORLDMAPPINS"] = 75,
	},
	zoneOnly = {
		["CROSSINGWORLDMAPPINS"] = true,
		["SPIRITHEALERWORLDMAPPINS"] = true,
		["MEETINGSTONEWORLDMAPPINS"] = true,
		["CONVERGENCEWORLDMAPPINS"] = true,
		["NPCSERVICEWORLDMAPPINS"] = true,
	},
	azerothDefaults = {
		["WORLDMAPPINS"] = true,
		["VESSELWORLDMAPPINS"] = true,
		["FLIGHTWORLDMAPPINS"] = true,
		["QUESTGIVERWORLDMAPPINS"] = true,
		["QUESTTURNINWORLDMAPPINS"] = true,
		["GUILDMEMBERPINS"] = true,
		["FRIENDMEMBERPINS"] = true,
		["COMMUNITYMEMBERPINS"] = true,
		["PARTYMEMBERPINS"] = true,
		["DUNGEONWORLDMAPPINS"] = false,
		["TOWNPOIS"] = false,
		["CAPITALPOIS"] = false,
		["LIBRARYBOOKWORLDMAPPINS"] = false,
		["PROFESSIONWORLDMAPPINS"] = true,
		["DARKMOONWORLDMAPPINS"] = true,
		["CUSTOMMARKERWORLDMAPPINS"] = true,
	},
	parentModules = {
		["PIERS"] = "MAPICONS",
		["DUNGEONS"] = "MAPICONS",
		["MEETINGSTONES"] = "MAPICONS",
		["SPIRITHEALERS"] = "MAPICONS",
		["CONVERGENCES"] = "MAPICONS",
		["GATHERNODES"] = "MAPICONS",
		["FLIGHTPOINTS"] = "MAPICONS",
		["ZONECROSSINGS"] = "MAPICONS",
		["AREAPOIS"] = "MAPICONS",
		["LIBRARYBOOKS"] = "MAPICONS",
		["PROFESSIONLOCATIONS"] = "MAPICONS",
		["DARKMOONFAIRE"] = "MAPICONS",
		["NPCSERVICES"] = "MAPICONS",
		["QUESTS"] = "MAPICONS",
	},
	moduleKeys = {
		["WORLDMAPPINS"] = "PIERS",
		["VESSELWORLDMAPPINS"] = "PIERS",
		["DUNGEONWORLDMAPPINS"] = "DUNGEONS",
		["MEETINGSTONEWORLDMAPPINS"] = "MEETINGSTONES",
		["FLIGHTWORLDMAPPINS"] = "FLIGHTPOINTS",
		["CROSSINGWORLDMAPPINS"] = "ZONECROSSINGS",
		["SPIRITHEALERWORLDMAPPINS"] = "SPIRITHEALERS",
		["CONVERGENCEWORLDMAPPINS"] = "CONVERGENCES",
		["LIBRARYBOOKWORLDMAPPINS"] = "LIBRARYBOOKS",
		["PROFESSIONWORLDMAPPINS"] = "PROFESSIONLOCATIONS",
		["DARKMOONWORLDMAPPINS"] = "DARKMOONFAIRE",
		["NPCSERVICEWORLDMAPPINS"] = "NPCSERVICES",
		["TOWNPOIS"] = "AREAPOIS",
		["CAPITALPOIS"] = "AREAPOIS",
		["QUESTGIVERWORLDMAPPINS"] = "QUESTS",
		["QUESTTURNINWORLDMAPPINS"] = "QUESTS",
		["PARTYMEMBERPINS"] = "SOCIAL",
		["GUILDMEMBERPINS"] = "SOCIAL",
		["FRIENDMEMBERPINS"] = "SOCIAL",
		["COMMUNITYMEMBERPINS"] = "SOCIAL",
		["CUSTOMMARKERWORLDMAPPINS"] = "SOCIAL",
	},
}

MapUtils.PinVisibility = PinVisibility
function MapUtils:IsModuleEnabled(key)
	if key == nil then return true end
	local db = MAUTTAB
	if type(db) ~= "table" then return true end
	local parent = PinVisibility.parentModules[key]
	if parent ~= nil then
		local pKey = PinVisibility.modKeys[parent]
		if pKey == nil then
			pKey = "MOD_" .. parent
			PinVisibility.modKeys[parent] = pKey
		end

		if db[pKey] == false then return false end
	end

	if key == "INSTANCEMAPS" then
		if MapUtils.nativeInstanceMaps then return db["DUNGEONMAPS"] ~= false or db["RAIDMAPS"] ~= false end
		return db["SHOWINSTANCEMAPS"] ~= false
	end

	if key == "RAREALERTS" then return db["RAREALERT_DUNGEON"] ~= false or db["RAREALERT_WORLD"] == true end
	if key == "GATHERNODES" then return db["GATHERNODEMINIMAPICONS"] ~= false end

	local dbKey = PinVisibility.modKeys[key]
	if dbKey == nil then
		dbKey = "MOD_" .. key
		PinVisibility.modKeys[key] = dbKey
	end

	return db[dbKey] ~= false
end
function PinVisibility.GetDB()
	MAUTTAB = MAUTTAB or {}

	return MAUTTAB
end

function MapUtils:IsAzerothMap(mapID)
	if mapID == nil and WorldMapFrame ~= nil and WorldMapFrame.GetMapID ~= nil then mapID = WorldMapFrame:GetMapID() end
	if mapID == nil then return false end
	local cached = PinVisibility.azerothCache[mapID]
	if cached ~= nil then return cached end
	if C_Map == nil or C_Map.GetMapInfo == nil or Enum == nil or Enum.UIMapType == nil then return false end
	local info = C_Map.GetMapInfo(mapID)
	local mapType = info and info.mapType
	local azeroth = mapType == Enum.UIMapType.Cosmic or mapType == Enum.UIMapType.World or mapType == Enum.UIMapType.Continent
	PinVisibility.azerothCache[mapID] = azeroth

	return azeroth
end

function MapUtils:IsPinScopeAzeroth(mapID)
	if mapID == nil and WorldMapFrame ~= nil and WorldMapFrame.GetMapID ~= nil then mapID = WorldMapFrame:GetMapID() end
	if mapID ~= nil and MapUtils.IsZoneDetailArtFull ~= nil and MapUtils:IsOneMap() and MapUtils:IsZoneDetailMap(mapID) then return not MapUtils:IsZoneDetailArtFull() end

	return MapUtils:IsAzerothMap(mapID)
end

function MapUtils:IsPinCategoryEnabled(key)
	local mod = PinVisibility.moduleKeys[key]
	if mod ~= nil and not MapUtils:IsModuleEnabled(mod) then return false end
	local db = MAUTTAB
	if db == nil then
		db = {}
		MAUTTAB = db
	end

	local ek = PinVisibility.enabledKeys[key]
	if ek == nil then
		ek = key .. "_ENABLED"
		PinVisibility.enabledKeys[key] = ek
	end

	return db[ek] ~= false
end

function MapUtils:IsPinZoneOnly(key)
	return PinVisibility.zoneOnly[key] == true
end

function MapUtils:ArePinsHidden()
	return PinVisibility.hidden == true
end

function MapUtils:SetPinsHidden(value)
	PinVisibility.hidden = value == true
end

function MapUtils:GetPinScopeShown(key, default, azeroth)
	if PinVisibility.hidden then return false end

	return MapUtils:GetPinScopeSetting(key, default, azeroth)
end

function MapUtils:GetPinScopeSetting(key, default, azeroth)
	if azeroth and PinVisibility.zoneOnly[key] then return false end
	local db = MAUTTAB
	if db == nil then
		db = {}
		MAUTTAB = db
	end

	if db[key] == nil then db[key] = default end
	local zone = db[key] == true
	if not azeroth then return zone end
	local ak = PinVisibility.azerothKeys[key]
	if ak == nil then
		ak = key .. "_AZEROTH"
		PinVisibility.azerothKeys[key] = ak
	end

	local value = db[ak]
	if value == nil then return MapUtils:GetPinAzerothDefault(key, zone) end

	return value == true
end

function MapUtils:GetPinAzerothDefault(key, fallback)
	local value = PinVisibility.azerothDefaults[key]
	if value == nil then return fallback end

	return value
end

function MapUtils:KeepPinAzerothState(key, default)
	local db = MAUTTAB
	if db == nil then
		db = {}
		MAUTTAB = db
	end

	if PinVisibility.zoneOnly[key] then return end
	local ak = PinVisibility.azerothKeys[key]
	if ak == nil then
		ak = key .. "_AZEROTH"
		PinVisibility.azerothKeys[key] = ak
	end

	if db[ak] == nil then db[ak] = MapUtils:GetPinScopeSetting(key, default, true) end
end

function MapUtils:SetPinAzerothShown(key, default, value)
	if PinVisibility.zoneOnly[key] then return end
	MapUtils:KeepPinAzerothState(key, default)
	local ak = PinVisibility.azerothKeys[key]
	if ak == nil then
		ak = key .. "_AZEROTH"
		PinVisibility.azerothKeys[key] = ak
	end

	MapUtils:SV(PinVisibility.GetDB(), ak, value == true)
end

function MapUtils:IsPinShownOnMap(key, default, mapID)
	if not MapUtils:IsPinCategoryEnabled(key) then return false end

	return MapUtils:GetPinScopeShown(key, default, MapUtils:IsPinScopeAzeroth(mapID))
end

function MapUtils:GetPinSizeDefault(key)
	return PinVisibility.sizeDefaults[key] or 100
end

function PinVisibility.ReadSize(cache, key, suffix, default)
	local sk = cache[key]
	if sk == nil then
		sk = key .. suffix
		cache[key] = sk
	end

	local value = tonumber(PinVisibility.GetDB()[sk]) or default
	if value < PinVisibility.sizeMin then
		value = PinVisibility.sizeMin
	elseif value > PinVisibility.sizeMax then
		value = PinVisibility.sizeMax
	end

	return value / 100
end

function MapUtils:GetPinSizeFactor(key)
	return PinVisibility.ReadSize(PinVisibility.sizeKeys, key, "_SIZE", PinVisibility.sizeDefaults[key] or 100)
end

function MapUtils:GetPinKindSizeFactor(kind)
	return MapUtils:GetPinSizeFactor(PinVisibility.kindKeys[kind] or PinVisibility.pierKey)
end

function MapUtils:GetPinMinimapSizeFactor(key)
	return PinVisibility.ReadSize(PinVisibility.minimapSizeKeys, key, "_MINIMAPSIZE", 100) * PinVisibility.minimapBaseScale
end

function MapUtils:GetPinKindMinimapSizeFactor(kind)
	return MapUtils:GetPinMinimapSizeFactor(PinVisibility.kindKeys[kind] or PinVisibility.pierKey)
end
