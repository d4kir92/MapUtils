local _, MapUtils = ...
local Discovery = {
	radius = 60,
	interval = 1,
	moveYards = 5,
	maxDepth = 6,
	options = {
		pier = "PIERSHOWUNEXPLORED",
		dungeon = "DUNGEONSHOWUNEXPLORED",
		meetingstone = "MEETINGSTONESHOWUNEXPLORED",
		spirithealer = "SPIRITHEALERSHOWUNEXPLORED",
		convergence = "CONVERGENCESHOWUNEXPLORED",
		flight = "FLIGHTSHOWUNEXPLORED",
		crossing = "CROSSINGSHOWUNEXPLORED",
		librarybook = "LIBRARYBOOKSHOWUNEXPLORED",
		profession = "PROFESSIONSHOWUNEXPLORED",
	},
}

MapUtils.Discovery = Discovery
function Discovery.GetStore()
	if type(MAUTTABPC) ~= "table" then MAUTTABPC = {} end
	if type(MAUTTABPC.DISCOVERED) ~= "table" then MAUTTABPC.DISCOVERED = {} end

	return MAUTTABPC.DISCOVERED
end

function Discovery.GetKind(entry)
	return entry.kind or "pier"
end

function Discovery.GetKey(mapID, entry)
	local kind = Discovery.GetKind(entry)
	if kind == "flight" and entry.nodeID ~= nil then return "flight:" .. tostring(entry.nodeID) end
	if entry.source ~= nil and entry.sourceMapID ~= nil then mapID, entry = entry.sourceMapID, entry.source end
	local x, y = entry.origX or entry.x, entry.origY or entry.y
	if type(x) ~= "number" or type(y) ~= "number" then return nil end

	return format("%s:%s:%d:%d", kind, tostring(mapID), math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5))
end

function Discovery.ShowsUnexplored(kind)
	local option = Discovery.options[kind]
	if option == nil then return true end

	return MapUtils:GetConfig(option, true) == true
end

function MapUtils:IsPinDiscovered(mapID, entry)
	if entry.seen == true then return true end
	local key = Discovery.GetKey(mapID, entry)
	if key == nil then return true end

	return Discovery.GetStore()[key] == true
end

function MapUtils:FilterUnexploredPins(mapID, list)
	if list == nil or not Discovery.ready or MapUtils:IsDebug() then return list end
	local active = false
	for kind in pairs(Discovery.options) do
		if not Discovery.ShowsUnexplored(kind) then
			active = true
			break
		end
	end

	if not active then return list end
	local result = {}
	for _, entry in ipairs(list) do
		if Discovery.ShowsUnexplored(Discovery.GetKind(entry)) or MapUtils:IsPinDiscovered(mapID, entry) then tinsert(result, entry) end
	end

	if #result == 0 then return nil end

	return result
end

function MapUtils:RefreshExploredPins()
	MapUtils.OneMapPinCache = {}
	MapUtils:RefreshPins()
end

function Discovery.IsSecret(...)
	if issecretvalue == nil then return false end
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if issecretvalue(value) then return true end
	end

	return false
end

function Discovery.ScanMap(mapID, wx, wy, store, changed)
	local forever = MapUtils:IsForever()
	local list = MapUtils.BuildPinList(mapID, true, true, true, true, true, forever, forever, true, forever, true)
	local radiusSq = Discovery.radius * Discovery.radius
	for _, entry in ipairs(list or {}) do
		local key = Discovery.GetKey(mapID, entry)
		if key ~= nil and store[key] == nil then
			local pos = MapUtils.GetEntryWorldPos(mapID, entry)
			if pos ~= nil then
				local dx, dy = pos.x - wx, pos.y - wy
				if dx * dx + dy * dy <= radiusSq then
					store[key] = true
					changed[Discovery.GetKind(entry)] = true
				end
			end
		end
	end
end

function Discovery.Scan()
	if not Discovery.ready or C_Map == nil or C_Map.GetBestMapForUnit == nil then return end
	if InCombatLockdown ~= nil and InCombatLockdown() then return end
	if IsInInstance ~= nil and IsInInstance() then return end
	local mapID = C_Map.GetBestMapForUnit("player")
	local wx, wy = UnitPosition("player")
	if mapID == nil or wx == nil or wy == nil or MapUtils:AnySecret(mapID, wx, wy) then return end
	local last = Discovery.last
	if last ~= nil and last.mapID == mapID and math.abs(last.x - wx) < Discovery.moveYards and math.abs(last.y - wy) < Discovery.moveYards then return end
	if last == nil then
		last = {}
		Discovery.last = last
	end

	last.mapID, last.x, last.y = mapID, wx, wy

	local store = Discovery.GetStore()
	local changed = {}
	local depth = 0
	while mapID ~= nil and depth < Discovery.maxDepth do
		local info = C_Map.GetMapInfo(mapID)
		if info == nil or info.mapType == nil or info.mapType < 2 then break end
		Discovery.ScanMap(mapID, wx, wy, store, changed)
		if MapUtils.ScanQuestGiverDiscovery ~= nil then MapUtils:ScanQuestGiverDiscovery(mapID, Discovery.radius) end
		mapID = info.parentMapID
		depth = depth + 1
	end

	for kind in pairs(changed) do
		if not Discovery.ShowsUnexplored(kind) then
			MapUtils:RefreshExploredPins()
			break
		end
	end
end

local profiledScan = MapUtils.Profile("discovery Scan", Discovery.Scan)

function Discovery.SyncTicker()
	if not Discovery.ready or C_Timer == nil or C_Timer.NewTicker == nil then return end
	local inInst = IsInInstance ~= nil and IsInInstance()
	local onTaxi = UnitOnTaxi ~= nil and UnitOnTaxi("player")
	if inInst or (not Discovery.moving and not onTaxi) then
		if Discovery.ticker ~= nil then
			Discovery.ticker:Cancel()
			Discovery.ticker = nil
		end
	elseif Discovery.ticker == nil then
		Discovery.ticker = C_Timer.NewTicker(Discovery.interval, profiledScan)
	end
end

Discovery.moving = false
Discovery.frame = CreateFrame("FRAME")
Discovery.frame:RegisterEvent("PLAYER_LOGIN")
Discovery.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(Discovery.frame.RegisterEvent, Discovery.frame, "PLAYER_STARTED_MOVING")
pcall(Discovery.frame.RegisterEvent, Discovery.frame, "PLAYER_STOPPED_MOVING")
pcall(Discovery.frame.RegisterEvent, Discovery.frame, "ZONE_CHANGED")
pcall(Discovery.frame.RegisterEvent, Discovery.frame, "ZONE_CHANGED_INDOORS")
pcall(Discovery.frame.RegisterEvent, Discovery.frame, "ZONE_CHANGED_NEW_AREA")
Discovery.frame:SetScript(
	"OnEvent",
	MapUtils.ProfileEvent("discovery OnEvent", function(_, event)
		if event == "PLAYER_LOGIN" then
			Discovery.ready = true
			Discovery.SyncTicker()
			Discovery.last = nil
			Discovery.Scan()

			return
		end

		if event == "PLAYER_STARTED_MOVING" then
			Discovery.moving = true
			Discovery.SyncTicker()
			Discovery.Scan()

			return
		end

		if event == "PLAYER_STOPPED_MOVING" then
			Discovery.moving = false
			Discovery.Scan()
			Discovery.SyncTicker()

			return
		end

		Discovery.last = nil
		Discovery.SyncTicker()
		Discovery.Scan()
	end)
)
