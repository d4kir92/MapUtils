local _, MapUtils = ...
function MapUtils:UpdateVisibleQuestPins(state)
	wipe(state.pending)
	if WorldMapFrame and WorldMapFrame.EnumeratePinsByTemplate then
		for pin in WorldMapFrame:EnumeratePinsByTemplate("QuestPinTemplate") do
			local questID = pin.GetQuestID and pin:GetQuestID() or pin.questID
			local alpha = pin:GetAlpha()
			if questID and not self:IsSecret(questID) and pin:IsVisible() and not self:IsSecret(alpha) and alpha > 0 then state.pending[questID] = true end
		end
	end

	local changed = false
	for questID in pairs(state.current) do
		if not state.pending[questID] then changed = true end
	end

	for questID in pairs(state.pending) do
		if not state.current[questID] then changed = true end
	end

	state.current, state.pending = state.pending, state.current

	return changed
end

MapUtils.clusterGrids = MapUtils.clusterGrids or {}
MapUtils.clusterPool = MapUtils.clusterPool or {}
MapUtils.clusterResult = MapUtils.clusterResult or {}
function MapUtils:ClusterMapPins(items, width, height)
	local clusters = MapUtils.clusterResult
	local pool = MapUtils.clusterPool
	for i = 1, #clusters do
		local c = clusters[i]
		c.items = nil
		c.nextInCell = nil
		pool[#pool + 1] = c
		clusters[i] = nil
	end

	if #items == 0 then return clusters end
	local grids = MapUtils.clusterGrids
	local stride = 1048576
	for _, item in ipairs(items) do
		local kind = item.kind or ""
		local grid = grids[kind]
		if grid == nil then
			grid = {}
			grids[kind] = grid
		end

		local distance = item.distance
		local x, y = item.x * width / distance, item.y * height / distance
		local col, row = math.floor(x), math.floor(y)
		local target, nearest = nil, 1
		for i = col - 1, col + 1 do
			for j = row - 1, row + 1 do
				local cluster = grid[i * stride + j]
				while cluster ~= nil do
					local dx, dy = x - cluster.x, y - cluster.y
					local squared = dx * dx + dy * dy
					if squared < nearest then
						target, nearest = cluster, squared
					end

					cluster = cluster.nextInCell
				end
			end
		end

		if target == nil then
			local cell = col * stride + row
			local pn = #pool
			if pn > 0 then
				target = pool[pn]
				pool[pn] = nil
				target.x, target.y, target.items, target.nextInCell = x, y, {}, grid[cell]
			else
				target = {x = x, y = y, items = {}, nextInCell = grid[cell]}
			end

			grid[cell] = target
			clusters[#clusters + 1] = target
		end

		local list = target.items
		list[#list + 1] = item
	end

	for _, grid in pairs(grids) do
		wipe(grid)
	end

	for i = 1, #clusters do
		clusters[i].nextInCell = nil
	end

	return clusters
end

MapUtils.CanvasPinLists = MapUtils.CanvasPinLists or {}
MapUtils.CanvasPinUpdaters = MapUtils.CanvasPinUpdaters or {}
function MapUtils:SetCanvasPinScale(pin, scale)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(pin) end
	pin.canvasScale = scale
	pin.canvasMapID = WorldMapFrame and WorldMapFrame:GetMapID()
	if pin:GetScale() ~= 1 then pin:SetScale(1) end
	pin.rescaleFactor = 1
	pin.basePoint = nil
	MapUtils.lastRescaleScale = nil
end

function MapUtils:CachePinBasePoint(pin, old)
	local p, rel, rp, x, y = pin:GetPoint(1)
	if p ~= nil and x ~= nil and y ~= nil then
		pin.basePoint, pin.baseRel, pin.baseRelPoint, pin.baseX, pin.baseY = p, rel, rp, x * old, y * old
	end
end

function MapUtils:RescaleCanvasPins(force)
	local canvas = WorldMapFrame and WorldMapFrame:GetCanvas()
	local scale = canvas and canvas:GetScale()
	if scale == nil or scale <= 0 then return end
	local mapID = WorldMapFrame:GetMapID()
	if not force and MapUtils.lastRescaleScale == scale and MapUtils.lastRescaleMapID == mapID then return end
	local scaleChanged = MapUtils.lastRescaleScale ~= scale
	MapUtils.lastRescaleScale = scale
	MapUtils.lastRescaleMapID = mapID
	if scaleChanged then
		if MapUtils.ScheduleQuestTurnInsRelayout ~= nil then MapUtils:ScheduleQuestTurnInsRelayout() end
		if MapUtils.ScheduleQuestGiversRelayout ~= nil then MapUtils:ScheduleQuestGiversRelayout() end
	end
	for _, list in ipairs(MapUtils.CanvasPinLists) do
		for i = 1, #list do
			local pin = list[i]
			if pin.canvasScale ~= nil and pin:IsShown() then
				if pin.canvasMapID ~= mapID then
					pin:Hide()
				else
					local old = pin.rescaleFactor or pin:GetScale()
					local factor = pin.canvasScale / scale
					if math.abs(old - factor) > 0.0005 then
						if pin.basePoint == nil then self:CachePinBasePoint(pin, old) end
						pin:SetScale(factor)
						pin.rescaleFactor = factor
						if pin.basePoint ~= nil then pin:SetPoint(pin.basePoint, pin.baseRel, pin.baseRelPoint, pin.baseX / factor, pin.baseY / factor) end
					end
				end
			end
		end
	end
end

function MapUtils:UpdateCanvasPinsNow()
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	for _, updater in ipairs(MapUtils.CanvasPinUpdaters) do
		updater()
	end

	MapUtils:RescaleCanvasPins()
end

if WorldMapFrame ~= nil and WorldMapFrame.OnCanvasScaleChanged ~= nil then hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", MapUtils.Profile("questturnins canvas scale", function() MapUtils:RescaleCanvasPins() end)) end
function MapUtils:QueueCanvasPinsUpdate()
	MapUtils:RescaleCanvasPins()
	if MapUtils.canvasPinsQueued then return end
	MapUtils.canvasPinsQueued = true
	C_Timer.After(0, function()
		MapUtils.canvasPinsQueued = false
		MapUtils:UpdateCanvasPinsSpread()
	end)
end

MapUtils.CanvasPinSpread = {budget = 1.5}
function MapUtils.CanvasPinSpread.Step()
	local spread = MapUtils.CanvasPinSpread
	if spread.index == nil then return end
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then
		spread.index = nil

		return
	end

	local start = debugprofilestop()
	repeat
		spread.index = spread.index + 1
		local updater = MapUtils.CanvasPinUpdaters[spread.index]
		if updater == nil then
			spread.index = nil
			MapUtils:RescaleCanvasPins()

			return
		end

		updater()
	until debugprofilestop() - start >= spread.budget
	MapUtils:RescaleCanvasPins()
	C_Timer.After(0, spread.Step)
end

function MapUtils:UpdateCanvasPinsSpread()
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	local spread = MapUtils.CanvasPinSpread
	local running = spread.index ~= nil
	spread.index = 0
	if not running then spread.Step() end
end

if WorldMapFrame ~= nil and WorldMapFrame.OnMapChanged ~= nil then hooksecurefunc(WorldMapFrame, "OnMapChanged", MapUtils.Profile("questturnins map changed", function() MapUtils:QueueCanvasPinsUpdate() end)) end
function MapUtils:GetOneMapQuestSources(mapID)
	if mapID == nil or MapUtils.IsOneMap == nil or not MapUtils:IsOneMap() or MapUtils.IsZoneDetailMap == nil or MapUtils.GetZoneDetailSources == nil or not MapUtils:IsZoneDetailMap(mapID) then return nil end
	local cache = MapUtils.OneMapQuestSources
	if cache == nil then
		cache = {}
		MapUtils.OneMapQuestSources = cache
	end

	local now = GetTime()
	if cache.mapID == mapID and now - cache.time < 1 then return cache.list end
	local space = MapUtils:GetZoneDetailSpace(mapID)
	local all = MapUtils:GetZoneDetailSources()
	local key = format("%d:%d:%d", mapID, space, #all)
	cache.mapID = mapID
	cache.time = now
	if cache.key == key then return cache.list end
	cache.key = nil
	cache.list = nil
	local hostLeft, hostRight, hostTop, hostBottom = 0, 1, 0, 1
	if mapID ~= space then hostLeft, hostRight, hostTop, hostBottom = C_Map.GetMapRectOnMap(mapID, space) end
	if hostLeft == nil or hostRight <= hostLeft or hostBottom <= hostTop then return nil end
	local hostWidth, hostHeight = hostRight - hostLeft, hostBottom - hostTop
	local list = {}
	for _, sourceID in ipairs(all) do
		if sourceID ~= mapID then
			local left, right, top, bottom = C_Map.GetMapRectOnMap(sourceID, space)
			if left ~= nil and right > left and bottom > top then tinsert(list, {sourceID, (left - hostLeft) / hostWidth, (right - hostLeft) / hostWidth, (top - hostTop) / hostHeight, (bottom - hostTop) / hostHeight}) end
		end
	end

	cache.key = key
	cache.list = list

	return list
end

MapUtils.QUEST_NORMAL_COLOR = "|cffffd100"
MapUtils.QUEST_REPEATABLE_COLOR = "|cff3399ff"
MapUtils.QUEST_CLOTH_COLOR = "|cffff8c1a"
MapUtils.QUEST_EVENT_COLOR = "|cffb366ff"
MapUtils.QUEST_PVP_COLOR = "|cffff4d4d"
MapUtils.QUEST_DUNGEON_COLOR = "|cff00ffe8"
MapUtils.QUEST_RAID_COLOR = "|cff4cd936"
MapUtils.QUEST_CLOTH_START_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_cloth_start"
MapUtils.QUEST_CLOTH_TURNIN_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_cloth_turnin"
MapUtils.QUEST_EVENT_START_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_event_start"
MapUtils.QUEST_EVENT_TURNIN_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_event_turnin"
MapUtils.QUEST_PVP_START_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_pvp_start"
MapUtils.QUEST_PVP_TURNIN_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_pvp_turnin"
MapUtils.QUEST_DUNGEON_START_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_dungeon_start"
MapUtils.QUEST_DUNGEON_TURNIN_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_dungeon_turnin"
MapUtils.QUEST_RAID_START_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_raid_start"
MapUtils.QUEST_RAID_TURNIN_ICON = "Interface\\AddOns\\MapUtils\\media\\quest_raid_turnin"
MapUtils.QUEST_KIND_COLORS = {
	[1] = MapUtils.QUEST_CLOTH_COLOR,
	[2] = MapUtils.QUEST_EVENT_COLOR,
	[3] = MapUtils.QUEST_PVP_COLOR,
	[4] = MapUtils.QUEST_DUNGEON_COLOR,
	[5] = MapUtils.QUEST_RAID_COLOR
}
MapUtils.QUEST_KIND_START_ICONS = {
	[1] = MapUtils.QUEST_CLOTH_START_ICON,
	[2] = MapUtils.QUEST_EVENT_START_ICON,
	[3] = MapUtils.QUEST_PVP_START_ICON,
	[4] = MapUtils.QUEST_DUNGEON_START_ICON,
	[5] = MapUtils.QUEST_RAID_START_ICON
}
MapUtils.QUEST_KIND_TURNIN_ICONS = {
	[1] = MapUtils.QUEST_CLOTH_TURNIN_ICON,
	[2] = MapUtils.QUEST_EVENT_TURNIN_ICON,
	[3] = MapUtils.QUEST_PVP_TURNIN_ICON,
	[4] = MapUtils.QUEST_DUNGEON_TURNIN_ICON,
	[5] = MapUtils.QUEST_RAID_TURNIN_ICON
}
MapUtils.QUEST_MAX_PIN_KIND = 5
local questTagCache = {}
function MapUtils:ClearQuestTagCache(questID)
	if questID ~= nil then
		questTagCache[questID] = nil
	else
		for k, v in pairs(questTagCache) do
			if v == false then questTagCache[k] = nil end
		end
	end
end

function MapUtils:GetCachedQuestTagInfo(questID)
	if self:IsSecret(questID) or type(questID) ~= "number" or questID <= 0 then return nil end
	local cached = questTagCache[questID]
	if cached ~= nil then return cached ~= false and cached or nil end
	if C_QuestLog == nil or C_QuestLog.GetQuestTagInfo == nil then return nil end
	local tag = C_QuestLog.GetQuestTagInfo(questID)
	if type(tag) == "table" and not self:IsSecret(tag) and (canaccesstable == nil or canaccesstable(tag)) then
		local tagID = tag.tagID
		local tagName = tag.tagName
		local isElite = tag.isElite
		if tagID ~= nil and self:IsSecret(tagID) then tagID = nil end
		if tagName ~= nil and self:IsSecret(tagName) then tagName = nil end
		if isElite ~= nil and self:IsSecret(isElite) then isElite = nil end
		if tagID ~= nil or isElite == true then
			local entry = {
				["tagID"] = tagID,
				["tagName"] = type(tagName) == "string" and tagName ~= "" and tagName or nil,
				["isElite"] = isElite == true,
			}
			questTagCache[questID] = entry

			return entry
		end
	end

	local title = C_QuestLog.GetTitleForQuestID ~= nil and C_QuestLog.GetTitleForQuestID(questID) or nil
	if type(title) == "string" and not self:IsSecret(title) and title ~= "" then
		questTagCache[questID] = false
	end

	return nil
end

function MapUtils:GetCachedQuestTagID(questID)
	local info = self:GetCachedQuestTagInfo(questID)

	return info and info.tagID or nil
end

function MapUtils:GetQuestInstanceKind(questID, quest, allowTagFallback)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	if quest and (quest[22] == 1 or quest[22] == 2) then return quest[22] end
	if quest == nil or allowTagFallback then
		local tagID = self:GetCachedQuestTagID(questID)
		if tagID ~= nil then
			if tagID == 62 or tagID == 88 or tagID == 89 then return 2 end
			if tagID == 81 or tagID == 85 then return 1 end
		end
	end

	return nil
end

MapUtils.QuestAreaNames = {}
MapUtils.QuestInstanceNames = {}
MapUtils.InstanceDisplayNames = {}

function MapUtils:GetInstanceNamePatterns()
	if self.instanceNamePatterns ~= nil then return self.instanceNamePatterns end
	local patterns = {}
	local seenPattern = {}
	local function AddPattern(pat, instID, fallback)
		if type(pat) ~= "string" or #pat < 5 or seenPattern[pat] then return end
		seenPattern[pat] = true
		tinsert(patterns, {pat, instID, fallback})
	end

	local art = self.INSTANCEDATA and self.INSTANCEDATA.art
	if type(art) == "table" then
		local realByTable = {}
		for id, entry in pairs(art) do
			if type(id) == "number" and id < 900000 and type(entry) == "table" then realByTable[entry] = id end
		end

		for id, entry in pairs(art) do
			if type(id) == "number" and type(entry) == "table" and type(entry[1]) == "string" then
				local instID = realByTable[entry] or id
				if instID < 900000 and instID == id then
					local name = entry[1]
					local lower = string.lower(name)
					AddPattern(lower, instID, name)
					local noThe = string.match(lower, "^the%s+(.+)$")
					if noThe then AddPattern(noThe, instID, name) end
					local beforeColon = string.match(lower, "^([^:]+):")
					if beforeColon then AddPattern(beforeColon, instID, name) end
				end
			end
		end

		if art[3039] then AddPattern("krol'dok", 3039, art[3039][1]) end
		if art[2974] then AddPattern("blackmaw", 2974, art[2974][1]) end
		if art[2970] then AddPattern("atal'byzal", 2970, art[2970][1]) end
	end

	table.sort(patterns, function(a, b) return #a[1] > #b[1] end)
	self.instanceNamePatterns = patterns

	return patterns
end

function MapUtils:GetInstanceDisplayName(instanceMapID, fallbackName)
	if type(instanceMapID) ~= "number" or instanceMapID <= 0 then return fallbackName end
	local cached = self.InstanceDisplayNames[instanceMapID]
	if cached ~= nil then return cached or fallbackName end
	local name = nil
	local uiMapID = self.INSTANCEDATA and self.INSTANCEDATA.instanceToMap and self.INSTANCEDATA.instanceToMap[instanceMapID]
	if uiMapID and C_Map and C_Map.GetMapInfo then
		local info = C_Map.GetMapInfo(uiMapID)
		if info and type(info.name) == "string" and not self:IsSecret(info.name) and info.name ~= "" then name = info.name end
	end

	if name == nil and GetRealZoneText ~= nil then
		local ok, localized = pcall(GetRealZoneText, instanceMapID)
		if ok and type(localized) == "string" and not self:IsSecret(localized) and localized ~= "" then
			local okCur, current = pcall(GetRealZoneText)
			local curInst = GetInstanceInfo and select(8, GetInstanceInfo())
			if not okCur or (not self:IsSecret(current) and localized ~= current) or curInst == instanceMapID then name = localized end
		end
	end

	self.InstanceDisplayNames[instanceMapID] = name or false

	return name or fallbackName
end

function MapUtils:ResolveDirectInstanceName(questID, quest)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	local area = quest and quest[26]
	if type(area) == "number" and area > 0 then
		local cached = MapUtils.QuestAreaNames[area]
		if cached == nil then
			local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
			if self:IsSecret(name) or type(name) ~= "string" or name == "" then name = false end
			MapUtils.QuestAreaNames[area] = name
			cached = name
		end

		if cached then return cached end
	end

	if GetQuestUiMapID ~= nil and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local ok, uiMapID = pcall(GetQuestUiMapID, questID)
		if ok and type(uiMapID) == "number" and not self:IsSecret(uiMapID) and uiMapID > 0 then
			local info = C_Map.GetMapInfo(uiMapID)
			local instData = self.INSTANCEDATA
			local isDungeonMap = (info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Dungeon) or (instData and ((instData.dungeonMaps and instData.dungeonMaps[uiMapID]) or (instData.raidMaps and instData.raidMaps[uiMapID])))
			if isDungeonMap and info and type(info.name) == "string" and not self:IsSecret(info.name) and info.name ~= "" then return info.name end
		end
	end

	if quest ~= nil then
		local text = string.lower((quest[3] or "") .. " " .. (quest[20] or ""))
		if text ~= " " then
			for _, pat in ipairs(self:GetInstanceNamePatterns()) do
				if string.find(text, pat[1], 1, true) ~= nil then return self:GetInstanceDisplayName(pat[2], pat[3]) end
			end
		end
	end

	return nil
end

function MapUtils:GetQuestFollowUps(questID)
	local info = self.QUESTINFO
	if info == nil or questID == nil then return nil end
	local followUps = self.questFollowUps
	if followUps == nil then
		followUps = {}
		local seen = {}
		local function AddEdge(parentID, childID)
			if parentID == nil or childID == nil or parentID == childID or info[parentID] == nil or info[childID] == nil then return end
			local edgeSeen = seen[parentID]
			if edgeSeen == nil then
				edgeSeen = {}
				seen[parentID] = edgeSeen
				followUps[parentID] = {}
			end

			if not edgeSeen[childID] then
				edgeSeen[childID] = true
				tinsert(followUps[parentID], childID)
			end
		end

		for qid, quest in pairs(info) do
			if type(quest) == "table" then
				if type(quest[18]) == "number" then
					AddEdge(qid, quest[18])
				elseif type(quest[18]) == "table" then
					for _, nextID in ipairs(quest[18]) do
						AddEdge(qid, nextID)
					end
				end

				if type(quest[12]) == "number" then AddEdge(qid, quest[12]) end
				if type(quest[9]) == "table" then
					for _, prereqID in ipairs(quest[9]) do
						AddEdge(prereqID, qid)
					end
				end

				if type(quest[10]) == "table" then
					for _, prereqID in ipairs(quest[10]) do
						AddEdge(prereqID, qid)
					end
				end
			end
		end

		for parentID, list in pairs(followUps) do
			if #list > 1 then
				local primary = info[parentID] and info[parentID][18]
				if type(primary) == "table" then primary = primary[1] end
				table.sort(list, function(a, b)
					if a == primary then return true end
					if b == primary then return false end

					return a < b
				end)
			end
		end

		self.questFollowUps = followUps
	end

	return followUps[questID]
end

function MapUtils:GetQuestInstanceName(questID, quest)
	if questID == nil then return nil end
	local cached = MapUtils.QuestInstanceNames[questID]
	if cached ~= nil then return cached or nil end
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	local name = self:ResolveDirectInstanceName(questID, quest)
	if name == nil and quest ~= nil and MapUtils.QUESTINFO ~= nil then
		local queue = {}
		local head = 1
		local seen = {[questID] = true}
		local function Enqueue(parentID)
			local list = self:GetQuestFollowUps(parentID)
			if list == nil then return end
			for _, childID in ipairs(list) do
				if not seen[childID] then
					seen[childID] = true
					tinsert(queue, childID)
				end
			end
		end

		Enqueue(questID)
		while head <= #queue do
			local curID = queue[head]
			head = head + 1
			local nextQuest = MapUtils.QUESTINFO[curID]
			if nextQuest ~= nil then
				if self:GetQuestInstanceKind(curID, nextQuest, true) ~= nil then
					name = self:ResolveDirectInstanceName(curID, nextQuest)
					if name ~= nil then break end
				end

				Enqueue(curID)
			end
		end
	end

	MapUtils.QuestInstanceNames[questID] = name or false

	return name
end

function MapUtils:IsPvPQuest(questID, quest, allowTagFallback)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	if quest and quest[23] and math.floor(quest[23] / 2) % 2 == 1 then return true end
	if (quest == nil or allowTagFallback) and self:GetCachedQuestTagID(questID) == 41 then return true end

	return false
end

function MapUtils:IsEventQuest(questID, quest, allowTagFallback)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	if quest and quest[5] == 1 then return true end
	if (quest == nil or allowTagFallback) and self:GetCachedQuestTagID(questID) == 82 then return true end

	return false
end

function MapUtils:IsClothDonationQuest(questID, quest)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	local title = quest and quest[3]
	if type(title) ~= "string" then return false end

	return title:find("^A Donation of ") ~= nil or title == "Additional Runecloth"
end

function MapUtils:GetQuestPinKind(questID, quest, allowTagFallback)
	local instanceKind = self:GetQuestInstanceKind(questID, quest, allowTagFallback)
	if instanceKind == 2 then return 5 end
	if instanceKind == 1 then return 4 end
	if self:IsPvPQuest(questID, quest, allowTagFallback) then return 3 end
	if self:IsEventQuest(questID, quest, allowTagFallback) then return 2 end
	if self:IsClothDonationQuest(questID, quest) then return 1 end

	return 0
end

function MapUtils:IsRepeatableQuest(questID, quest)
	if quest == nil and MapUtils.QUESTINFO ~= nil then quest = MapUtils.QUESTINFO[questID] end
	if quest and (quest[5] == 2 or quest[5] == 3 or (quest[23] and math.floor(quest[23]) % 2 == 1)) then return true end

	return C_QuestLog ~= nil and C_QuestLog.IsRepeatableQuest ~= nil and C_QuestLog.IsRepeatableQuest(questID) == true
end

function MapUtils:GetQuestGroupTag(questID, quest)
	local info = self:GetCachedQuestTagInfo(questID)
	if info == nil then return nil end
	local groupTagID = Enum and Enum.QuestTag and Enum.QuestTag.Group or 1
	if info.tagID == groupTagID then return info.tagName or GROUP or ELITE end
	if info.isElite and self:GetQuestInstanceKind(questID, quest, true) == nil then return ELITE or GROUP end

	return nil
end

function MapUtils:GetQuestTypeColor(questID, quest)
	local kind = self:GetQuestPinKind(questID, quest, true)
	local color = self.QUEST_KIND_COLORS[kind]
	if color then return color end
	if self:IsRepeatableQuest(questID, quest) then return self.QUEST_REPEATABLE_COLOR end

	return self.QUEST_NORMAL_COLOR
end

function MapUtils:DimColorHex(hex)
	if type(hex) ~= "string" then return "|cff888888" end
	self.DimmedColorCache = self.DimmedColorCache or {}
	local cached = self.DimmedColorCache[hex]
	if cached ~= nil then return cached end
	local rHex, gHex, bHex = hex:match("^|cff(%x%x)(%x%x)(%x%x)$")
	if rHex == nil then return hex end
	local r = math.floor(tonumber(rHex, 16) * 0.58 + 120 * 0.42 + 0.5)
	local g = math.floor(tonumber(gHex, 16) * 0.58 + 120 * 0.42 + 0.5)
	local b = math.floor(tonumber(bHex, 16) * 0.58 + 120 * 0.42 + 0.5)
	local out = format("|cff%02x%02x%02x", r, g, b)
	self.DimmedColorCache[hex] = out

	return out
end

function MapUtils:GetQuestDifficultyHex(level, dimmed)
	local color = type(level) == "number" and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
	local hex = color and format("|cff%02x%02x%02x", math.floor((color.r or 1) * 255 + 0.5), math.floor((color.g or 0.82) * 255 + 0.5), math.floor((color.b or 0) * 255 + 0.5)) or self.QUEST_NORMAL_COLOR
	if dimmed then return self:DimColorHex(hex) end

	return hex
end

function MapUtils:FormatQuestTitle(questID, title, level, quest, dimmed)
	local titleHex = self:GetQuestTypeColor(questID, quest)
	if dimmed then titleHex = self:DimColorHex(titleHex) end
	if type(level) == "number" and level > 0 then
		local levelHex = self:GetQuestDifficultyHex(level, dimmed)
		local plus = self:GetQuestGroupTag(questID, quest) ~= nil and "+" or ""

		return format("%s[%s%d%s%s] %s|r", titleHex, levelHex, level, plus, titleHex, title), titleHex
	end

	return format("%s%s|r", titleHex, title), titleHex
end

function MapUtils:FormatQuestGroupSuffix(questID, quest, dimmed)
	local groupTag = self:GetQuestGroupTag(questID, quest)
	if groupTag == nil then return "" end

	return (dimmed and " |cff787878(" or " |cff9d9d9d(") .. groupTag .. ")|r"
end

function MapUtils:GetQuestLevel(questID, fallbackLevel)
	if type(fallbackLevel) == "number" and fallbackLevel > 0 then return fallbackLevel end
	if C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetInfo then
		local idx = C_QuestLog.GetLogIndexForQuestID(questID)
		local info = idx and C_QuestLog.GetInfo(idx)
		if info and type(info.level) == "number" and not self:IsSecret(info.level) and info.level > 0 then return info.level end
	end

	local quest = MapUtils.QUESTINFO and MapUtils.QUESTINFO[questID]
	if quest and type(quest[1]) == "number" and quest[1] > 0 then return quest[1] end

	return UnitLevel and UnitLevel("player") or 1
end

local QTL = {
	["state"] = {},
	["requestedAt"] = {},
	["queue"] = {},
	["queueHead"] = 1,
	["queueTail"] = 0,
	["pumpPending"] = false,
	["flushPending"] = false,
	["batchSize"] = 8,
	["interval"] = 0.1,
	["retryDelay"] = 15,
	["maxQueue"] = 160,
	["tooltips"] = {},
	["hooked"] = {},
	["activeBuild"] = nil,
}

function QTL.NeedsLocalized()
	local loc = GetLocale and GetLocale() or "enUS"

	return loc ~= "enUS" and loc ~= "enGB"
end

function QTL.ReadTitle(questID)
	if type(questID) ~= "number" or questID <= 0 then return nil end
	local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	if type(title) == "string" and not MapUtils:IsSecret(title) and title ~= "" then
		QTL.state[questID] = "loaded"
		QTL.requestedAt[questID] = nil

		return title
	end

	return nil
end

function QTL.RequestNow(questID)
	local request = C_QuestLog and C_QuestLog.RequestLoadQuestByID
	if request == nil or type(questID) ~= "number" or questID <= 0 then return false end
	local st = QTL.state[questID]
	if st == "loaded" or st == "failed" then return false end
	local now = GetTime and GetTime() or 0
	if st == "pending" and now - (QTL.requestedAt[questID] or 0) < QTL.retryDelay then return false end
	QTL.state[questID] = "pending"
	QTL.requestedAt[questID] = now
	pcall(request, questID)

	return true
end

function QTL.ResetPrefetch()
	for i = QTL.queueHead, QTL.queueTail do
		local qid = QTL.queue[i]
		if qid ~= nil and QTL.state[qid] == "queued" then QTL.state[qid] = nil end
		QTL.queue[i] = nil
	end

	QTL.queueHead = 1
	QTL.queueTail = 0
end

function QTL.Pump()
	QTL.pumpPending = false
	local request = C_QuestLog and C_QuestLog.RequestLoadQuestByID
	if request == nil then
		QTL.ResetPrefetch()

		return
	end

	local sent = 0
	local now = GetTime and GetTime() or 0
	while sent < QTL.batchSize and QTL.queueHead <= QTL.queueTail do
		local qid = QTL.queue[QTL.queueHead]
		QTL.queue[QTL.queueHead] = nil
		QTL.queueHead = QTL.queueHead + 1
		if qid ~= nil and QTL.state[qid] == "queued" and QTL.ReadTitle(qid) == nil then
			QTL.state[qid] = "pending"
			QTL.requestedAt[qid] = now
			pcall(request, qid)
			sent = sent + 1
		end
	end

	if QTL.queueHead > QTL.queueTail then
		QTL.queueHead = 1
		QTL.queueTail = 0
	elseif not QTL.pumpPending then
		QTL.pumpPending = true
		if C_Timer and C_Timer.After then
			C_Timer.After(QTL.interval, QTL.Pump)
		else
			QTL.Pump()
		end
	end
end

function QTL.Queue(questID)
	if not QTL.NeedsLocalized() then return false end
	if C_QuestLog == nil or C_QuestLog.RequestLoadQuestByID == nil then return false end
	if type(questID) ~= "number" or questID <= 0 then return false end
	if QTL.state[questID] ~= nil then return false end
	if QTL.ReadTitle(questID) ~= nil then return false end
	if QTL.queueTail - QTL.queueHead + 1 >= QTL.maxQueue then return false end
	QTL.state[questID] = "queued"
	QTL.queueTail = QTL.queueTail + 1
	QTL.queue[QTL.queueTail] = questID
	if not QTL.pumpPending then
		QTL.pumpPending = true
		if C_Timer and C_Timer.After then
			C_Timer.After(0, QTL.Pump)
		else
			QTL.Pump()
		end
	end

	return true
end

function QTL.ClearTooltip(tooltip)
	if tooltip == nil then return end
	QTL.tooltips[tooltip] = nil
end

function QTL.HookTooltip(tooltip)
	if tooltip == nil or QTL.hooked[tooltip] then return end
	QTL.hooked[tooltip] = true
	if tooltip.HasScript then
		if tooltip:HasScript("OnTooltipCleared") then
			tooltip:HookScript("OnTooltipCleared", function(self) QTL.ClearTooltip(self) end)
		end

		if tooltip:HasScript("OnHide") then
			tooltip:HookScript("OnHide", function(self) QTL.ClearTooltip(self) end)
		end
	end
end

function QTL.UpdateLine(prefix, numLines, rec)
	if prefix == nil or rec.lineIndex > numLines then return false end
	local fs = _G[prefix .. "TextLeft" .. rec.lineIndex]
	if fs == nil then return false end
	local ok, newText = pcall(rec.build)
	if not ok or type(newText) ~= "string" or newText == "" then return false end

	return pcall(fs.SetText, fs, newText) == true
end

function QTL.FlushEntry(tooltip, entry)
	if QTL.tooltips[tooltip] ~= entry then return end
	local isShown = tooltip.IsShown and tooltip:IsShown()
	local owner = tooltip.GetOwner and tooltip:GetOwner() or nil
	if not isShown or (entry.owner ~= nil and owner ~= entry.owner) then
		QTL.tooltips[tooltip] = nil

		return
	end

	if entry.rebuild ~= nil then
		QTL.tooltips[tooltip] = nil
		pcall(entry.rebuild)

		return
	end

	if entry.lines == nil then return end
	local prefix = tooltip.GetName and tooltip:GetName() or nil
	local numLines = tooltip.NumLines and tooltip:NumLines() or 0
	local remaining = {}
	local updated = false
	local postHooks = nil
	for _, rec in ipairs(entry.lines) do
		if rec.ready then
			if QTL.UpdateLine(prefix, numLines, rec) then
				updated = true
				if rec.onUpdated ~= nil then
					postHooks = postHooks or {}
					postHooks[rec.onUpdated] = true
				end
			end
		else
			tinsert(remaining, rec)
		end
	end

	if #remaining > 0 then
		entry.lines = remaining
	else
		QTL.tooltips[tooltip] = nil
	end

	if not updated then return end
	if tooltip.Show then pcall(tooltip.Show, tooltip) end
	if postHooks ~= nil then
		for fn in pairs(postHooks) do
			pcall(fn, tooltip)
		end
	end
end

function QTL.Flush()
	QTL.flushPending = false
	local toProcess = {}
	for tooltip, entry in pairs(QTL.tooltips) do
		if entry.dirty then
			entry.dirty = nil
			tinsert(toProcess, {
				["tooltip"] = tooltip,
				["entry"] = entry
			})
		end
	end

	for _, item in ipairs(toProcess) do
		QTL.FlushEntry(item.tooltip, item.entry)
	end
end

function QTL.OnQuestDataLoadResult(questID, success)
	if MapUtils:IsSecret(questID) or type(questID) ~= "number" or questID <= 0 then return end
	QTL.requestedAt[questID] = nil
	if success then
		QTL.state[questID] = "loaded"
	elseif QTL.ReadTitle(questID) == nil then
		QTL.state[questID] = "failed"

		return
	end

	if questID ~= nil then questTagCache[questID] = nil end
	if MapUtils.MarkQuestTurnInsTagDirty ~= nil then MapUtils:MarkQuestTurnInsTagDirty() end
	if MapUtils.OnQuestMetadataLoaded ~= nil then MapUtils:OnQuestMetadataLoaded(questID) end
	if MapUtils.OnIgnoredQuestTitleLoaded ~= nil then MapUtils:OnIgnoredQuestTitleLoaded(questID) end

	local matched = false
	for _, entry in pairs(QTL.tooltips) do
		if entry.quests ~= nil and entry.quests[questID] then
			entry.dirty = true
			matched = true
		end

		if entry.lines ~= nil then
			for _, rec in ipairs(entry.lines) do
				if rec.questID == questID then
					rec.ready = true
					entry.dirty = true
					matched = true
				end
			end
		end
	end

	if matched and not QTL.flushPending then
		QTL.flushPending = true
		if C_Timer and C_Timer.After then
			C_Timer.After(0, QTL.Flush)
		else
			QTL.Flush()
		end
	end
end

local titleEventFrame = CreateFrame and CreateFrame("Frame") or nil
if titleEventFrame ~= nil then
	if MapUtils.RegisterEvent ~= nil then
		MapUtils:RegisterEvent(titleEventFrame, "QUEST_DATA_LOAD_RESULT")
	else
		pcall(titleEventFrame.RegisterEvent, titleEventFrame, "QUEST_DATA_LOAD_RESULT")
	end

	titleEventFrame:SetScript("OnEvent", MapUtils.ProfileEvent("questturnins TitleOnEvent", function(_, event, questID, success)
		if event == "QUEST_DATA_LOAD_RESULT" then QTL.OnQuestDataLoadResult(questID, success) end
	end))
end

function MapUtils:GetLocalizedQuestTitle(questID, fallback)
	local title = QTL.ReadTitle(questID)
	if title ~= nil then return title, true end
	if type(questID) == "number" and questID > 0 and (QTL.NeedsLocalized() or fallback == nil or fallback == "") then
		if QTL.RequestNow(questID) then
			title = QTL.ReadTitle(questID)
			if title ~= nil then return title, true end
		end

		if QTL.state[questID] ~= "failed" then
			local build = QTL.activeBuild
			if build ~= nil then
				build.quests = build.quests or {}
				build.quests[questID] = true
			end

			return fallback, false
		end
	end

	return fallback, true
end

function MapUtils:ResetQuestTitlePrefetch()
	QTL.ResetPrefetch()
end

function MapUtils:PrefetchQuestTitle(questID)
	return QTL.Queue(questID)
end

function MapUtils:PrefetchQuestAndFollowUps(questID, includeSelf, maxFollowUps, filterFn)
	if not QTL.NeedsLocalized() or type(questID) ~= "number" or questID <= 0 then return end
	if C_QuestLog == nil or C_QuestLog.RequestLoadQuestByID == nil then return end
	if includeSelf then QTL.Queue(questID) end
	local info = self.QUESTINFO
	if info == nil then return end
	local limit = maxFollowUps or 8
	local queue = {}
	local head = 1
	local seen = {
		[questID] = true
	}

	local function EnqueueNext(parentID)
		local list = self:GetQuestFollowUps(parentID)
		if list == nil then
			local nextID = info[parentID] and info[parentID][18]
			if type(nextID) == "table" then nextID = nextID[1] end
			if nextID ~= nil and info[nextID] ~= nil and not seen[nextID] and (filterFn == nil or filterFn(info[nextID])) then
				seen[nextID] = true
				tinsert(queue, nextID)
			end

			return
		end

		for _, childID in ipairs(list) do
			if info[childID] ~= nil and not seen[childID] and (filterFn == nil or filterFn(info[childID])) then
				seen[childID] = true
				tinsert(queue, childID)
			end
		end
	end

	EnqueueNext(questID)
	local count = 0
	while head <= #queue and count < limit do
		local nextID = queue[head]
		head = head + 1
		count = count + 1
		QTL.Queue(nextID)
		if QTL.queueTail - QTL.queueHead + 1 >= QTL.maxQueue then break end
		EnqueueNext(nextID)
	end
end

function MapUtils:BeginQuestTitleTooltip(tooltip, rebuildFn)
	if tooltip == nil or type(rebuildFn) ~= "function" then return end
	QTL.activeBuild = {
		["tooltip"] = tooltip,
		["rebuild"] = rebuildFn,
		["quests"] = nil,
	}
end

function MapUtils:EndQuestTitleTooltip(tooltip)
	local build = QTL.activeBuild
	QTL.activeBuild = nil
	if build == nil or build.tooltip ~= tooltip or build.quests == nil then return end
	QTL.HookTooltip(tooltip)
	QTL.tooltips[tooltip] = {
		["owner"] = tooltip.GetOwner and tooltip:GetOwner() or nil,
		["rebuild"] = build.rebuild,
		["quests"] = build.quests,
	}
end

function MapUtils:ClearQuestTitleTooltip(tooltip)
	QTL.ClearTooltip(tooltip)
end

function MapUtils:WatchQuestTitleLine(tooltip, questID, lineIndex, buildText, onUpdated)
	if tooltip == nil or type(questID) ~= "number" or questID <= 0 or type(lineIndex) ~= "number" or lineIndex <= 0 or type(buildText) ~= "function" then return end
	if QTL.state[questID] == "loaded" or QTL.state[questID] == "failed" then return end
	QTL.HookTooltip(tooltip)
	local entry = QTL.tooltips[tooltip]
	if entry == nil then
		entry = {
			["owner"] = tooltip.GetOwner and tooltip:GetOwner() or nil,
			["lines"] = {},
		}
		QTL.tooltips[tooltip] = entry
	else
		entry.lines = entry.lines or {}
		if entry.owner == nil and tooltip.GetOwner then entry.owner = tooltip:GetOwner() end
	end

	tinsert(entry.lines, {
		["questID"] = questID,
		["lineIndex"] = lineIndex,
		["build"] = buildText,
		["onUpdated"] = onUpdated,
	})
end

function MapUtils:FormatQuestTitleWithLevel(questID, fallbackTitle, fallbackLevel, dimmed)
	local quest = MapUtils.QUESTINFO and MapUtils.QUESTINFO[questID]
	local title, loaded = self:GetLocalizedQuestTitle(questID, fallbackTitle or (quest and quest[3]))
	if type(title) ~= "string" or title == "" then title = QUESTS_LABEL or tostring(questID) end
	local level = self:GetQuestLevel(questID, fallbackLevel)
	local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
	local r, g, b = 1, 0.82, 0
	if color then r, g, b = color.r, color.g, color.b end
	local formatted = self:FormatQuestTitle(questID, title, level, quest, dimmed)

	return formatted, r, g, b, loaded
end

if WorldMapFrame == nil or C_Map == nil or C_QuestLog == nil then return end
if C_Map.GetMapChildrenInfo == nil or C_Map.GetMapRectOnMap == nil or C_QuestLog.GetQuestsOnMap == nil or C_QuestLog.ReadyForTurnIn == nil then return end
local updater = CreateFrame("Frame", nil, WorldMapFrame)
local pins = {}
tinsert(MapUtils.CanvasPinLists, pins)
if MapUtils.RegisterRenderLayer ~= nil then MapUtils:RegisterRenderLayer("Quest turn-ins", function() return pins end) end
local entries = {}
local seen = {}
local nativeQuests = {current = {}, pending = {}}
local nativeTurnInOverlays = setmetatable({}, {__mode = "k"})
local nativeOverlayHooked = setmetatable({}, {__mode = "k"})
local customTurnInProbes = {}
local UpdatePins
local mapTypes = {}
local zoneChildren = {}
local dirty = true
local lastMapID
local ScheduleUpdate
local function HidePins()
	for _, pin in ipairs(pins) do
		pin:Hide()
	end

	updater.layoutMapID = nil
end

local function ProjectPosition(sourceID, targetID, x, y)
	local visited = {}
	while sourceID ~= targetID do
		if visited[sourceID] then return end
		visited[sourceID] = true
		local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceID, targetID)
		if minX ~= nil and maxX ~= nil and minY ~= nil and maxY ~= nil and minX < maxX and minY < maxY then return minX + x * (maxX - minX), minY + y * (maxY - minY) end
		local info = C_Map.GetMapInfo(sourceID)
		local parentID = info and info.parentMapID
		if parentID == nil or parentID == 0 then return end
		minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceID, parentID)
		if minX == nil or maxX == nil or minY == nil or maxY == nil or minX >= maxX or minY >= maxY then return end
		x, y = minX + x * (maxX - minX), minY + y * (maxY - minY)
		sourceID = parentID
	end
	return x, y
end

local function GetMapType(mapID)
	if mapID == nil then return nil end
	if mapTypes[mapID] == nil then
		local info = C_Map.GetMapInfo(mapID)
		if info == nil then return nil end
		mapTypes[mapID] = info.mapType or false
	end

	return mapTypes[mapID] or nil
end

local function GetZoneChildren(mapID)
	if zoneChildren[mapID] ~= nil then return zoneChildren[mapID] end
	local children = C_Map.GetMapChildrenInfo(mapID, nil, true)
	if children == nil then return {} end
	table.sort(children, function(a, b)
		if a.mapType ~= b.mapType then return a.mapType > b.mapType end
		return a.mapID < b.mapID
	end)

	local list = {}
	for _, source in ipairs(children) do
		if source.mapType >= Enum.UIMapType.Zone then table.insert(list, source) end
	end

	zoneChildren[mapID] = list

	return list
end

local function CollectEntries(mapID)
	wipe(entries)
	wipe(seen)

	for _, source in ipairs(GetZoneChildren(mapID)) do
		local pois = C_QuestLog.GetQuestsOnMap(source.mapID)
		if type(pois) == "table" and not MapUtils:IsSecret(pois) and (canaccesstable == nil or canaccesstable(pois)) then
			for _, poi in ipairs(pois) do
				local accessible = type(poi) == "table" and not MapUtils:IsSecret(poi) and (canaccesstable == nil or canaccesstable(poi))
				local questID = accessible and poi.questID or nil
				if questID and not MapUtils:IsSecret(questID) and not seen[questID] and C_QuestLog.ReadyForTurnIn(questID) and not MapUtils:AnySecret(poi.x, poi.y) and type(poi.x) == "number" and type(poi.y) == "number" and poi.x >= 0 and poi.x <= 1 and poi.y >= 0 and poi.y <= 1 then
					local x, y = ProjectPosition(source.mapID, mapID, poi.x, poi.y)
					if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
						seen[questID] = true
						table.insert(entries, {
							questID = questID,
							mapID = source.mapID,
							name = source.name,
							x = x,
							y = y
						})
					end
				end
			end
		end
	end

	for _, source in ipairs(MapUtils:GetOneMapQuestSources(mapID) or {}) do
		local sourceID, left, right, top, bottom = source[1], source[2], source[3], source[4], source[5]
		if GetMapType(sourceID) == Enum.UIMapType.Zone then
			local pois = C_QuestLog.GetQuestsOnMap(sourceID)
			if type(pois) == "table" and not MapUtils:IsSecret(pois) and (canaccesstable == nil or canaccesstable(pois)) then
				for _, poi in ipairs(pois) do
					local accessible = type(poi) == "table" and not MapUtils:IsSecret(poi) and (canaccesstable == nil or canaccesstable(poi))
					local questID = accessible and poi.questID or nil
					if questID and not MapUtils:IsSecret(questID) and not seen[questID] and C_QuestLog.ReadyForTurnIn(questID) and type(poi.x) == "number" and type(poi.y) == "number" and not MapUtils:AnySecret(poi.x, poi.y) and poi.x >= 0 and poi.x <= 1 and poi.y >= 0 and poi.y <= 1 then
						seen[questID] = true
						local info = C_Map.GetMapInfo(sourceID)
						table.insert(entries, {
							questID = questID,
							mapID = sourceID,
							name = info and info.name,
							x = left + poi.x * (right - left),
							y = top + poi.y * (bottom - top)
						})
					end
				end
			end
		end
	end

	for _, entry in ipairs(entries) do
		MapUtils:PrefetchQuestAndFollowUps(entry.questID, true, 8)
	end
end

local function SetPinAtlas(texture, atlas, fallback)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	texture:SetPoint("CENTER")
	if info then
		texture:SetAtlas(atlas)
		texture.pixelWidth, texture.pixelHeight = info.width, info.height
		texture:Show()
	elseif fallback then
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetTexture(fallback)
		texture.pixelWidth, texture.pixelHeight = 24, 24
		texture:Show()
	else
		texture:Hide()
	end
end

local function IsTextureLoaded(texture)
	if texture == nil then return false end
	if texture.IsObjectLoaded ~= nil then
		local loaded = texture:IsObjectLoaded()
		if MapUtils:IsSecret(loaded) then return false end
		return loaded == true
	end

	local tex = texture.GetTexture ~= nil and texture:GetTexture() or nil
	return tex ~= nil and not MapUtils:IsSecret(tex) and tex ~= ""
end

local function IsCustomTurnInIconReady(tex)
	if type(tex) ~= "string" or tex == "" then return false end
	local probe = customTurnInProbes[tex]
	if probe == nil then
		probe = updater:CreateTexture(nil, "BACKGROUND")
		probe:SetSize(1, 1)
		probe:SetAlpha(0)
		probe:SetTexture(tex)
		probe:Show()
		customTurnInProbes[tex] = probe
	end

	return IsTextureLoaded(probe)
end

local function ScheduleTurnInLoadRetry()
	if updater.loadRetryPending or (updater.loadRetryCount or 0) >= 6 then return end
	if C_Timer == nil or C_Timer.After == nil then return end
	updater.loadRetryPending = true
	updater.loadRetryCount = (updater.loadRetryCount or 0) + 1
	C_Timer.After(0.05, function()
		updater.loadRetryPending = false
		updater.nativeDirty = true
		updater.layoutMapID = nil
		if WorldMapFrame ~= nil and WorldMapFrame:IsShown() and UpdatePins ~= nil then UpdatePins() end
	end)
end

local function RestoreNativePinIcon(pin)
	local overlay = nativeTurnInOverlays[pin]
	if overlay ~= nil then overlay:Hide() end
	local icon = pin.Display and pin.Display.Icon or pin.Texture
	if icon ~= nil then
		local alpha = icon:GetAlpha()
		if not MapUtils:IsSecret(alpha) and alpha == 0 then icon:SetAlpha(1) end
	end
end

local function IsNativeTurnInPin(pin)
	if POIButtonUtil ~= nil and POIButtonUtil.Style ~= nil and POIButtonUtil.Style.QuestComplete ~= nil and pin.GetStyle ~= nil then
		local style = pin:GetStyle()
		if MapUtils:IsSecret(style) or style ~= POIButtonUtil.Style.QuestComplete then return false end
	end

	return true
end

local function SetPinTurnInIcon(pin, kind)
	local icon = MapUtils.QUEST_KIND_TURNIN_ICONS[kind]
	if icon ~= nil then
		if IsCustomTurnInIconReady(icon) then
			if pin.iconKind == kind then return end
			pin.iconKind = kind
			local size = (pin.normal.pixelHeight or 32) * 0.5
			pin.icon:SetPoint("CENTER")
			pin.icon:SetTexCoord(0, 1, 0, 1)
			pin.icon:SetTexture(icon)
			pin.icon.pixelWidth, pin.icon.pixelHeight = size, size
			pin.icon:Show()
			return
		end

		ScheduleTurnInLoadRetry()
		kind = 0
	end

	if pin.iconKind == kind then return end
	pin.iconKind = kind
	SetPinAtlas(pin.icon, "UI-QuestIcon-TurnIn-Normal", "Interface\\GossipFrame\\ActiveQuestIcon")
end

local function CreatePin(canvas)
	local pin = CreateFrame("Button", nil, canvas)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(pin) end
	pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pin.normal = pin:CreateTexture(nil, "ARTWORK")
	pin.pushed = pin:CreateTexture(nil, "ARTWORK")
	pin.highlight = pin:CreateTexture(nil, "OVERLAY")
	pin.icon = pin:CreateTexture(nil, "ARTWORK", nil, 1)
	pin.textures = {pin.normal, pin.pushed, pin.highlight, pin.icon}
	SetPinAtlas(pin.normal, "UI-QuestPoi-QuestNumber")
	SetPinAtlas(pin.pushed, "UI-QuestPoi-QuestNumber-Pressed")
	SetPinAtlas(pin.highlight, "UI-QuestPoi-InnerGlow")
	SetPinTurnInIcon(pin, 0)
	pin:SetNormalTexture(pin.normal)
	pin:SetPushedTexture(pin.pushed)
	pin:SetHighlightTexture(pin.highlight, "ADD")
	local function ShowPinTooltip(self)
		updater.hoveredPin = self
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		MapUtils:BeginQuestTitleTooltip(GameTooltip, function()
			if self:IsShown() and GameTooltip:IsOwned(self) then ShowPinTooltip(self) end
		end)
		local hasFollowUps = false
		for index, item in ipairs(self.cluster) do
			local entry = item.entry
			if index > 1 then GameTooltip:AddLine(" ") end
			local title, r, g, b
			if MapUtils.FormatQuestTurnInLine then
				title, r, g, b = MapUtils:FormatQuestTurnInLine(entry.questID)
			else
				title, r, g, b = MapUtils:FormatQuestTitleWithLevel(entry.questID)
			end
			GameTooltip:AddLine(title, r, g, b)
			GameTooltip:AddLine(entry.name or "", 1, 1, 1)
			if MapUtils.AddQuestFollowUpLines and MapUtils:AddQuestFollowUpLines(GameTooltip, entry.questID, "", "  ") then
				hasFollowUps = true
			elseif not hasFollowUps and MapUtils.HasQuestFollowUps ~= nil and MapUtils:HasQuestFollowUps(entry.questID) then
				hasFollowUps = true
			end
		end
		if hasFollowUps and (IsShiftKeyDown == nil or not IsShiftKeyDown()) then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_SHIFT"), MapUtils:Trans("LID_QUESTMOREINFO")), 1, 1, 1)
		end
		GameTooltip:Show()
		MapUtils:EndQuestTitleTooltip(GameTooltip)
	end

	pin:SetScript("OnEnter", ShowPinTooltip)

	pin:SetScript("OnLeave", function(self)
		if updater.hoveredPin == self then updater.hoveredPin = nil end
		GameTooltip:Hide()
	end)
	pin:SetScript("OnHide", function(self)
		if updater.hoveredPin == self then updater.hoveredPin = nil end
		if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	end)
	pin:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			local info = C_Map.GetMapInfo(WorldMapFrame:GetMapID())
			if info and info.parentMapID and info.parentMapID > 0 then MapUtils:SetWorldMapID(info.parentMapID) end
		else
			local entry = self.entry
			if C_QuestLog.AddQuestWatch and (QuestUtils_IsQuestWatched == nil or not QuestUtils_IsQuestWatched(entry.questID)) then C_QuestLog.AddQuestWatch(entry.questID) end
			if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then C_SuperTrack.SetSuperTrackedQuestID(entry.questID) end
			if QuestMapFrame_ShowQuestDetails and not MapUtils:IsForever() then
				QuestMapFrame_ShowQuestDetails(entry.questID)
			elseif C_QuestLog.SetSelectedQuest then
				C_QuestLog.SetSelectedQuest(entry.questID)
			end

			MapUtils:SetWorldMapID(entry.mapID)
		end
	end)
	return pin
end

local function UpdateNativeTurnInPins()
	if WorldMapFrame == nil or WorldMapFrame.EnumeratePinsByTemplate == nil then return end
	local moduleOn = MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("QUESTS")
	for pin in WorldMapFrame:EnumeratePinsByTemplate("QuestPinTemplate") do
		if not moduleOn then
			if nativeTurnInOverlays[pin] ~= nil then RestoreNativePinIcon(pin) end
		else
			local questID = pin.GetQuestID and pin:GetQuestID() or pin.questID
			local icon = pin.Display and pin.Display.Icon or pin.Texture
			local overlay = nativeTurnInOverlays[pin]
			local kind = 0
			local pinAlpha = pin:GetAlpha()
			if questID and not MapUtils:IsSecret(questID) and pin:IsVisible() and not MapUtils:IsSecret(pinAlpha) and pinAlpha > 0 and C_QuestLog.ReadyForTurnIn(questID) and IsNativeTurnInPin(pin) then
				kind = MapUtils:GetQuestPinKind(questID, nil, true)
			end

			local tex = MapUtils.QUEST_KIND_TURNIN_ICONS[kind]
			if tex ~= nil and icon ~= nil and icon:IsShown() then
				if overlay == nil then
					overlay = (icon:GetParent() or pin):CreateTexture(nil, "OVERLAY", nil, 7)
					overlay:SetPoint("CENTER", icon, "CENTER")
					overlay:SetTexCoord(0, 1, 0, 1)
					nativeTurnInOverlays[pin] = overlay
				end

				if not nativeOverlayHooked[pin] and pin.HookScript ~= nil then
					nativeOverlayHooked[pin] = true
					pin:HookScript("OnHide", function(self)
						RestoreNativePinIcon(self)
						updater.nativeDirty = true
						if ScheduleUpdate ~= nil then ScheduleUpdate(0.05) end
					end)
				end

				local normal = pin.NormalTexture or (pin.GetNormalTexture and pin:GetNormalTexture())
				local normalH = normal and normal:GetHeight() or 0
				if MapUtils:IsSecret(normalH) then normalH = 0 end
				local pinH = pin:GetHeight() or 24
				if MapUtils:IsSecret(pinH) then pinH = 24 end
				local size = normalH > 20 and normalH * 0.5 or math.max(14, pinH * 0.65)
				if overlay.turnInTex ~= tex then
					overlay.turnInTex = tex
					overlay:SetTexture(tex)
				end

				overlay:SetSize(size, size)
				if IsCustomTurnInIconReady(tex) and IsTextureLoaded(overlay) then
					overlay:SetAlpha(1)
					overlay:Show()
					local iconAlpha = icon:GetAlpha()
					if not MapUtils:IsSecret(iconAlpha) and iconAlpha ~= 0 then icon:SetAlpha(0) end
				else
					overlay:SetAlpha(0)
					overlay:Show()
					local iconAlpha = icon:GetAlpha()
					if not MapUtils:IsSecret(iconAlpha) and iconAlpha == 0 then icon:SetAlpha(1) end
					ScheduleTurnInLoadRetry()
				end
			elseif overlay ~= nil then
				RestoreNativePinIcon(pin)
			end
		end
	end
end

UpdatePins = function()
	local mapID = WorldMapFrame:GetMapID()
	local nativeChanged = MapUtils:UpdateVisibleQuestPins(nativeQuests)
	if dirty or nativeChanged or mapID ~= updater.lastNativeMapID or updater.nativeDirty then
		updater.lastNativeMapID = mapID
		updater.nativeDirty = false
		UpdateNativeTurnInPins()
	end

	local mapType = GetMapType(mapID)
	local getter = C_CVar and C_CVar.GetCVarBool or GetCVarBool
	if mapType == nil or Enum == nil or Enum.UIMapType == nil or (mapType ~= Enum.UIMapType.World and mapType ~= Enum.UIMapType.Continent and MapUtils:GetOneMapQuestSources(mapID) == nil) or not MapUtils:IsPinShownOnMap("QUESTTURNINWORLDMAPPINS", true, mapID) or (getter and not getter("questPOI")) then
		if lastMapID ~= nil or #pins > 0 then HidePins() end
		lastMapID = nil
		dirty = false
		return
	end

	local canvas = WorldMapFrame:GetCanvas()
	if canvas == nil then return end
	local scale = canvas:GetScale()
	local width, height = canvas:GetWidth(), canvas:GetHeight()
	if scale == nil or scale <= 0 or width <= 0 or height <= 0 then
		HidePins()
		return
	end

	local collected = false
	if dirty or mapID ~= lastMapID then
		CollectEntries(mapID)
		dirty = false
		lastMapID = mapID
		collected = true
	end

	local pinScale = scale / MapUtils:GetPinSizeFactor("QUESTTURNINWORLDMAPPINS")
	local superTracked = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID() or 0
	if MapUtils:IsSecret(superTracked) then superTracked = 0 end
	if not collected and not nativeChanged and updater.layoutMapID == mapID and updater.layoutScale == scale and updater.layoutWidth == width and updater.layoutHeight == height and updater.layoutPinScale == pinScale and updater.layoutSuperTracked == superTracked then return end
	updater.layoutMapID, updater.layoutScale, updater.layoutWidth, updater.layoutHeight, updater.layoutPinScale, updater.layoutSuperTracked = mapID, scale, width, height, pinScale, superTracked
	local items = updater.items
	if items == nil then
		items = {}
		updater.items = items
	else
		wipe(items)
	end

	for _, entry in ipairs(entries) do
		if not nativeQuests.current[entry.questID] then
			tinsert(items, {entry = entry, x = entry.x, y = entry.y, distance = 20 / pinScale})
		end
	end

	local clusters = MapUtils:ClusterMapPins(items, width, height)
	local level = canvas:GetFrameLevel() + 30
	for index, cluster in ipairs(clusters) do
		local entry = cluster.items[1].entry
		local pin = pins[index]
		if pin == nil then
			pin = CreatePin(canvas)
			pins[index] = pin
		end

		pin.entry = entry
		pin.cluster = cluster.items
		local iconKind = 0
		for _, item in ipairs(cluster.items) do
			local kind = MapUtils:GetQuestPinKind(item.entry.questID, nil, true)
			if kind > iconKind then iconKind = kind end
			if iconKind == MapUtils.QUEST_MAX_PIN_KIND then break end
		end

		SetPinTurnInIcon(pin, iconKind)
		local selected = superTracked == entry.questID
		if pin.selected ~= selected then
			pin.selected = selected
			SetPinAtlas(pin.normal, selected and "UI-QuestPoi-QuestNumber-SuperTracked" or "UI-QuestPoi-QuestNumber")
			SetPinAtlas(pin.pushed, selected and "UI-QuestPoi-QuestNumber-Pressed-SuperTracked" or "UI-QuestPoi-QuestNumber-Pressed")
		end

		pin:SetSize(20 / pinScale, 20 / pinScale)
		for _, texture in ipairs(pin.textures) do
			if texture.pixelWidth then texture:SetSize(texture.pixelWidth / pinScale, texture.pixelHeight / pinScale) end
		end

		pin:SetFrameLevel(level)
		MapUtils:SetCanvasPinScale(pin, scale)
		pin:ClearAllPoints()
		pin:SetPoint("CENTER", canvas, "TOPLEFT", width * entry.x, -height * entry.y)
		pin:Show()
		if GameTooltip:IsOwned(pin) then pin:GetScript("OnEnter")(pin) end
	end

	for index = #clusters + 1, #pins do
		pins[index]:Hide()
	end
end

local profiledUpdatePins = MapUtils.Profile("questturnins Update", function()
	updater.updatePending = nil
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	UpdatePins()
end)

ScheduleUpdate = function(delay)
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	if C_Timer == nil or C_Timer.After == nil then
		UpdatePins()

		return
	end

	if updater.updatePending then return end
	updater.updatePending = true
	C_Timer.After(delay or 0.05, profiledUpdatePins)
end

local QUEST_CVARS = {
	["questPOI"] = true,
	["showQuestObjectivesOnMap"] = true,
	["trackQuestSorting"] = true,
}

tinsert(MapUtils.CanvasPinUpdaters, UpdatePins)
function MapUtils:ScheduleQuestTurnInsRelayout()
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then ScheduleUpdate(0.2) end
end

function MapUtils:MarkQuestTurnInsTagDirty()
	updater.nativeDirty = true
	updater.layoutMapID = nil
	ScheduleUpdate(0.05)
end

function MapUtils:RefreshQuestTurnIns()
	dirty = true
	updater.nativeDirty = true
	updater.loadRetryCount = 0
	HidePins()
	ScheduleUpdate(0.05)
end

updater:RegisterEvent("QUEST_LOG_UPDATE")
updater:RegisterEvent("QUEST_POI_UPDATE")
updater:RegisterEvent("CVAR_UPDATE")
updater:RegisterEvent("MODIFIER_STATE_CHANGED")
pcall(updater.RegisterEvent, updater, "SUPER_TRACKING_CHANGED")
updater:SetScript("OnEvent", MapUtils.ProfileEvent("questturnins OnEvent", function(_, event, arg1)
	if event == "MODIFIER_STATE_CHANGED" then
		local pin = updater.hoveredPin
		if pin ~= nil and pin:IsShown() and GameTooltip:IsOwned(pin) then
			local onEnter = pin:GetScript("OnEnter")
			if onEnter ~= nil then onEnter(pin) end
		end

		return
	end

	if event == "CVAR_UPDATE" and (type(arg1) ~= "string" or not QUEST_CVARS[arg1]) then return end
	dirty = true
	updater.nativeDirty = true
	updater.loadRetryCount = 0
	ScheduleUpdate(0.05)
end))

WorldMapFrame:HookScript("OnShow", function()
	dirty = true
	updater.nativeDirty = true
	updater.loadRetryCount = 0
	ScheduleUpdate(0)
end)

WorldMapFrame:HookScript("OnHide", HidePins)
