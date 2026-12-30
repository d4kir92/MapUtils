local _, MapUtils = ...
local map = WorldMapFrame
if map == nil or map.ScrollContainer == nil then return end

local BAR_WIDTH = 196
local BAR_HEIGHT = 24
local BTN_SIZE = 26
local DROP_WIDTH = 304
local FILTER_H = 24
local ROW_H = 26
local VISIBLE_ROWS = 10
local MAX_RESULTS = 30
local DEBOUNCE_SEC = 0.12
local INDEX_BUDGET_MS = 3
local SEARCH_ICON = "Interface\\Common\\UI-Searchbox-Icon"

local FILTER_DEFS = {
	{id = "all", label = "LID_SEARCH_ALL"},
	{id = "place", label = "LID_SEARCH_PLACES"},
	{id = "dungeon", label = "LID_SEARCH_DUNGEONS"},
	{id = "npc", label = "LID_SEARCH_NPCS"},
	{id = "quest", label = "LID_SEARCH_QUESTS"},
}

local Search = {
	ready = false,
	activeFilter = "all",
	query = "",
	results = {},
	scrollOffset = 0,
	selectedIdx = 1,
	expanded = false,
	index = nil,
	indexKey = nil,
	indexing = false,
	indexState = nil,
	debounceTimer = nil,
	zoneNames = {},
	rowPool = {},
	filterBtns = {},
}

MapUtils.MapSearch = Search

local function SetSolidColor(tex, r, g, b, a)
	if tex == nil then return end
	if tex.SetColorTexture ~= nil then
		tex:SetColorTexture(r, g, b, a)
	else
		tex:SetTexture(r, g, b, a)
	end
end

local function AddBorder(frame, r, g, b, a)
	local edges = {}
	edges.top = frame:CreateTexture(nil, "OVERLAY")
	edges.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	edges.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	edges.top:SetHeight(1)
	edges.bottom = frame:CreateTexture(nil, "OVERLAY")
	edges.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	edges.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	edges.bottom:SetHeight(1)
	edges.left = frame:CreateTexture(nil, "OVERLAY")
	edges.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -1)
	edges.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 1)
	edges.left:SetWidth(1)
	edges.right = frame:CreateTexture(nil, "OVERLAY")
	edges.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -1)
	edges.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 1)
	edges.right:SetWidth(1)
	function edges:SetColor(cr, cg, cb, ca)
		SetSolidColor(self.top, cr, cg, cb, ca)
		SetSolidColor(self.bottom, cr, cg, cb, ca)
		SetSolidColor(self.left, cr, cg, cb, ca)
		SetSolidColor(self.right, cr, cg, cb, ca)
	end

	edges:SetColor(r, g, b, a)

	return edges
end

local function ApplyRowIcon(tex, spec)
	if tex == nil then return end
	if type(spec) == "table" then
		if spec.atlas ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(spec.atlas) ~= nil and tex.SetAtlas ~= nil then
			tex:SetAtlas(spec.atlas, false)

			return
		end

		spec = spec.fallback or spec.file
	end

	if type(spec) == "number" then
		tex:SetTexture(spec)
		tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	elseif type(spec) == "string" and spec ~= "" then
		tex:SetTexture(spec)
		if string.find(string.lower(spec), "interface\\icons\\", 1, true) ~= nil then
			tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		else
			tex:SetTexCoord(0, 1, 0, 1)
		end
	else
		tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
end

local function GetPlayerFactionCode()
	if UnitFactionGroup == nil then return nil end
	local faction = UnitFactionGroup("player")
	if issecretvalue ~= nil and issecretvalue(faction) then return nil end
	if faction == "Alliance" then return "A" end
	if faction == "Horde" then return "H" end

	return nil
end

local function GetZoneName(mapID)
	if mapID == nil then return "" end
	local cached = Search.zoneNames[mapID]
	if cached ~= nil then return cached end
	local name = ""
	if C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local info = C_Map.GetMapInfo(mapID)
		if type(info) == "table" and type(info.name) == "string" and not MapUtils:IsSecret(info.name) then name = info.name end
	end

	Search.zoneNames[mapID] = name

	return name
end

local function GetCurrentMapID()
	if map ~= nil and map.GetMapID ~= nil then return map:GetMapID() end

	return nil
end

local function GetIndexKey()
	local fac = GetPlayerFactionCode() or "N"
	local loc = GetLocale ~= nil and GetLocale() or "enUS"
	local evSig = MapUtils.GetNpcServiceEventsSignature ~= nil and MapUtils:GetNpcServiceEventsSignature() or ""
	local qGen = Search.questGen or 0

	return fac .. ":" .. loc .. ":" .. evSig .. ":" .. tostring(qGen)
end

local function AddItem(list, cat, name, sub, mapID, x, y, icon, extraHay, priority, displayName, questID, questLevel, questData)
	if type(name) ~= "string" or name == "" or MapUtils:IsSecret(name) or mapID == nil then return end
	local zoneName = GetZoneName(mapID)
	local nameLow = string.lower(name)
	local hay = nameLow
	if sub ~= nil and sub ~= "" and not MapUtils:IsSecret(sub) then hay = hay .. " " .. string.lower(sub) end
	if extraHay ~= nil and extraHay ~= "" and not MapUtils:IsSecret(extraHay) then hay = hay .. " " .. string.lower(extraHay) end
	if zoneName ~= "" then hay = hay .. " " .. string.lower(zoneName) end
	tinsert(list, {
		cat = cat,
		name = name,
		displayName = displayName,
		questID = questID,
		questLevel = questLevel,
		questData = questData,
		nameLow = nameLow,
		sub = sub,
		mapID = mapID,
		zoneName = zoneName,
		x = x,
		y = y,
		icon = icon,
		hay = hay,
		priority = priority or 5,
	})
end

local function BuildNpcRoleSummary(row)
	local services = MapUtils.NpcServices
	if services == nil or services.byPriority == nil then return nil, nil end
	local mask = row[6] or 0
	local vmask = row[8] or 0
	local hasSpec = (vmask % 128) ~= 0 or (mask % 4 >= 2) or (math.floor(mask / 4) % 2 == 1)
	local roles = {}
	local primaryIcon = nil
	for _, leaf in ipairs(services.byPriority) do
		local m = leaf.maskSlot == 2 and vmask or mask
		local has = m ~= 0 and (math.floor(m / leaf.bit) % 2 == 1)
		if has then
			if primaryIcon == nil then
				primaryIcon = leaf.atlas ~= nil and {atlas = leaf.atlas[1], fallback = leaf.file} or leaf.file
			end

			if not (hasSpec and leaf.maskSlot == 1 and leaf.bit == 1) then
				tinsert(roles, MapUtils:Trans(leaf.label))
			end
		end
	end

	return #roles > 0 and table.concat(roles, ", ") or nil, primaryIcon
end

local function StageZones(st)
	if C_Map == nil or C_Map.GetMapChildrenInfo == nil or Enum == nil or Enum.UIMapType == nil then return true end
	local seen = {}
	local queue = {946, 947}
	local curMap = GetCurrentMapID()
	if curMap ~= nil then tinsert(queue, curMap) end
	local qi = 1
	while qi <= #queue do
		local mid = queue[qi]
		qi = qi + 1
		if not seen[mid] then
			seen[mid] = true
			local info = C_Map.GetMapInfo ~= nil and C_Map.GetMapInfo(mid) or nil
			if type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
				Search.zoneNames[mid] = info.name
				local mt = info.mapType
				if mt == Enum.UIMapType.Zone or mt == Enum.UIMapType.Continent or mt == Enum.UIMapType.Micro then
					local sub = mt == Enum.UIMapType.Continent and MapUtils:Trans("LID_SEARCH_CONTINENT") or MapUtils:Trans("LID_SEARCH_ZONE")
					AddItem(st.items, "place", info.name, sub, mid, nil, nil, "Interface\\Icons\\INV_Misc_Map_01", nil, 1)
				end
			end

			local children = C_Map.GetMapChildrenInfo(mid)
			if type(children) == "table" then
				for _, child in ipairs(children) do
					if type(child) == "table" and child.mapID ~= nil and not seen[child.mapID] and child.mapType ~= Enum.UIMapType.Dungeon and child.mapType ~= Enum.UIMapType.Orphan then
						tinsert(queue, child.mapID)
					end
				end
			end
		end
	end

	return true
end

local function StageTownsAndDistricts(st)
	local fac = st.faction
	local towns = MapUtils.GetTownData ~= nil and MapUtils:GetTownData() or nil
	if type(towns) == "table" then
		for mapID, rows in pairs(towns) do
			for _, row in ipairs(rows) do
				local side = row[3]
				if side == nil or side == "N" or fac == nil or side == fac then
					local areaID = row[6]
					local name = (areaID ~= nil and C_Map ~= nil and C_Map.GetAreaInfo ~= nil and C_Map.GetAreaInfo(areaID)) or row[5]
					local isCap = row[4] == "c"
					local icon = isCap and "Interface\\Icons\\INV_BannerPVP_02" or "Interface\\Icons\\Spell_Arcane_TeleportStormWind"
					local sub = isCap and MapUtils:Trans("LID_CAPITALPOIS") or MapUtils:Trans("LID_TOWNPOIS")
					AddItem(st.items, "place", name, sub, mapID, row[1], row[2], icon, row[5], isCap and 1 or 2)
				end
			end
		end
	end

	local cl = MapUtils.CityLabels
	if type(cl) == "table" and type(cl.defaults) == "table" then
		for mapID, rawEntries in pairs(cl.defaults) do
			local entries = cl.GetEntries ~= nil and cl.GetEntries(mapID) or rawEntries
			if type(entries) == "table" then
				for _, d in ipairs(entries) do
					local areaName = d.areaID ~= nil and C_Map ~= nil and C_Map.GetAreaInfo ~= nil and C_Map.GetAreaInfo(d.areaID) or nil
					if MapUtils:IsSecret(areaName) then areaName = nil end
					local name = (type(areaName) == "string" and areaName ~= "" and areaName) or d.name
					if type(name) == "string" and name ~= "" and not MapUtils:IsSecret(name) then
						AddItem(st.items, "place", name, MapUtils:Trans("LID_SEARCH_DISTRICT"), mapID, d.x, d.y, "Interface\\Icons\\INV_Misc_Map_01", d.name, 2)
					end
				end
			end
		end
	end

	return true
end

local function StageDungeons(st)
	local dungeons = MapUtils.GetDungeonEntries ~= nil and MapUtils:GetDungeonEntries() or nil
	if type(dungeons) ~= "table" then return true end
	for mapID, list in pairs(dungeons) do
		for _, entry in ipairs(list) do
			local rawName = entry.name
			if type(rawName) == "string" and rawName ~= "" then
				local locName = rawName
				local isRaid = entry.entrance == "raid"
				local tag = isRaid and MapUtils:Trans("LID_QUESTTAGRAID") or MapUtils:Trans("LID_QUESTTAGDUNGEON")
				local sub = tag
				if entry.minLevel ~= nil and entry.maxLevel ~= nil then
					sub = format("%s (%d-%d)", tag, entry.minLevel, entry.maxLevel)
				end

				local icon = isRaid and {atlas = "Raid", fallback = "Interface\\Icons\\INV_Misc_Head_Dragon_01"} or {atlas = "Dungeon", fallback = "Interface\\Icons\\INV_Misc_Bone_Skull_02"}
				AddItem(st.items, "dungeon", locName, sub, mapID, entry.x, entry.y, icon, rawName, 2)
			end
		end
	end

	return true
end

local function StageNpcServices(st, deadline)
	local data = MapUtils.NPCSERVICES
	if type(data) ~= "table" then return true end
	if st.npcMaps == nil then
		st.npcMaps = {}
		for mapID in pairs(data) do
			tinsert(st.npcMaps, mapID)
		end

		st.npcMapIdx = 1
		st.npcRowIdx = 1
		st.npcSeen = {}
	end

	local fac = st.faction
	local processed = 0
	while st.npcMapIdx <= #st.npcMaps do
		local mapID = st.npcMaps[st.npcMapIdx]
		local rows = data[mapID]
		while rows ~= nil and st.npcRowIdx <= #rows do
			local row = rows[st.npcRowIdx]
			st.npcRowIdx = st.npcRowIdx + 1
			processed = processed + 1
			local faction = row[5]
			local npcID = row[1] or 0
			local eventKey = row[9]
			if npcID > 0 and (faction == nil or fac == nil or faction == fac) and (eventKey == nil or MapUtils.IsNpcServiceEventActive == nil or MapUtils:IsNpcServiceEventActive(eventKey)) then
				local dedupe = mapID .. ":" .. npcID
				if not st.npcSeen[dedupe] then
					st.npcSeen[dedupe] = true
					local name = row[2]
					if type(name) == "string" and name ~= "" then
						local roles, icon = BuildNpcRoleSummary(row)
						local packed = row[4] or 0
						local x = math.floor(packed / 1000) / 1000
						local y = (packed % 1000) / 1000
						local sub = roles or row[3]
						AddItem(st.items, "npc", name, sub, mapID, x, y, icon or "Interface\\GossipFrame\\VendorGossipIcon", row[3], 3)
					end
				end
			end

			if processed >= 80 then
				processed = 0
				if debugprofilestop ~= nil and debugprofilestop() >= deadline then return false end
			end
		end

		st.npcMapIdx = st.npcMapIdx + 1
		st.npcRowIdx = 1
	end

	return true
end

local function IndexQuestGiver(st, mapID, giver, playerSide, isCompleted, getTitle, info)
	local side = giver[4]
	local starts = giver[3]
	if type(starts) ~= "table" or #starts == 0 then return end
	if side ~= nil and playerSide ~= nil and side ~= playerSide then return end
	local spot = type(giver[2]) == "table" and giver[2][1] or nil
	local x = spot ~= nil and math.floor(spot / 1000) / 1000 or nil
	local y = spot ~= nil and (spot % 1000) / 1000 or nil
	local giverName = type(giver[1]) == "string" and giver[1] or ""
	for _, qid in ipairs(starts) do
		local q = not st.qSeen[qid] and info[qid] or nil
		if type(q) == "table" then
			local qSide = q[4]
			local sideOk = qSide == nil or playerSide == nil or qSide == playerSide
			local ignored = MapUtils.IsQuestIgnored ~= nil and MapUtils:IsQuestIgnored(qid)
			local done = isCompleted ~= nil and (isCompleted(qid) == true or (q[27] ~= nil and isCompleted(q[27]) == true))
			if sideOk and not ignored and not done then
				st.qSeen[qid] = true
				local liveTitle = getTitle ~= nil and getTitle(qid) or nil
				if MapUtils:IsSecret(liveTitle) or type(liveTitle) ~= "string" or liveTitle == "" then liveTitle = nil end
				local title = liveTitle or q[3]
				if type(title) == "string" and title ~= "" and not MapUtils:IsSecret(title) then
					local lvl = tonumber(q[1])
					local resolvedLvl = lvl ~= nil and lvl > 0 and lvl or nil
					local sub = giverName ~= "" and giverName or MapUtils:Trans("LID_SEARCH_QUESTS")
					local extra = tostring(qid) .. (resolvedLvl ~= nil and (" " .. tostring(resolvedLvl)) or "")
					AddItem(st.items, "quest", title, sub, mapID, x, y, "Interface\\GossipFrame\\AvailableQuestIcon", extra, 4, nil, qid, resolvedLvl, q)
				end
			end
		end
	end
end

local function StageQuests(st, deadline)
	local givers = MapUtils.QUESTGIVERS
	local info = MapUtils.QUESTINFO
	if type(givers) ~= "table" or type(info) ~= "table" then return true end
	if st.qMaps == nil then
		st.qMaps = {}
		for mapID in pairs(givers) do
			tinsert(st.qMaps, mapID)
		end

		st.qMapIdx = 1
		st.qRowIdx = 1
		st.qSeen = {}
	end

	local playerSide = st.faction == "A" and 1 or (st.faction == "H" and 2 or nil)
	local isCompleted = C_QuestLog ~= nil and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
	local getTitle = C_QuestLog ~= nil and C_QuestLog.GetTitleForQuestID or nil
	local processed = 0
	while st.qMapIdx <= #st.qMaps do
		local mapID = st.qMaps[st.qMapIdx]
		local rows = givers[mapID]
		while rows ~= nil and st.qRowIdx <= #rows do
			local giver = rows[st.qRowIdx]
			st.qRowIdx = st.qRowIdx + 1
			processed = processed + 1
			IndexQuestGiver(st, mapID, giver, playerSide, isCompleted, getTitle, info)
			if processed >= 40 then
				processed = 0
				if debugprofilestop ~= nil and debugprofilestop() >= deadline then return false end
			end
		end

		st.qMapIdx = st.qMapIdx + 1
		st.qRowIdx = 1
	end

	return true
end

local STAGES = {
	StageZones,
	StageTownsAndDistricts,
	StageDungeons,
	StageNpcServices,
	StageQuests,
}

local RunSearch

local function StepIndex(st)
	st = st or Search.indexState
	if st == nil or Search.indexState ~= st or not Search.indexing then return end
	local deadline = debugprofilestop ~= nil and (debugprofilestop() + INDEX_BUDGET_MS) or 0
	while st.stage <= #STAGES do
		local done = STAGES[st.stage](st, deadline)
		if not done then
			if C_Timer ~= nil and C_Timer.After ~= nil then
				C_Timer.After(0, function() StepIndex(st) end)
			else
				StepIndex(st)
			end

			return
		end

		st.stage = st.stage + 1
		if st.stage <= #STAGES and debugprofilestop ~= nil and debugprofilestop() >= deadline then
			if C_Timer ~= nil and C_Timer.After ~= nil then
				C_Timer.After(0, function() StepIndex(st) end)
			else
				StepIndex(st)
			end

			return
		end
	end

	Search.index = st.items
	Search.indexKey = st.key
	Search.indexing = false
	Search.indexState = nil
	if Search.dropdown ~= nil and Search.dropdown:IsShown() then RunSearch() end
end

function Search.EnsureIndex()
	local key = GetIndexKey()
	if Search.index ~= nil and Search.indexKey == key then return true end
	if Search.indexing and Search.indexState ~= nil and Search.indexState.key == key then return false end
	Search.index = nil
	Search.indexing = true
	local st = {
		key = key,
		faction = GetPlayerFactionCode(),
		stage = 1,
		items = {},
	}
	Search.indexState = st

	StepIndex(st)

	return Search.index ~= nil
end

function Search.InvalidateIndex()
	Search.index = nil
	Search.indexKey = nil
	Search.indexing = false
	Search.indexState = nil
end

local function ScoreItem(item, terms, fullQuery, curMapID)
	local hay = item.hay
	for i = 1, #terms do
		if string.find(hay, terms[i], 1, true) == nil then return nil end
	end

	local score = 0
	local nl = item.nameLow
	if nl == fullQuery then
		score = 100
	elseif string.sub(nl, 1, #fullQuery) == fullQuery then
		score = 65
	elseif string.find(nl, " " .. fullQuery, 1, true) ~= nil then
		score = 45
	elseif string.find(nl, fullQuery, 1, true) ~= nil then
		score = 25
	else
		score = 12
	end

	if curMapID ~= nil and item.mapID == curMapID then score = score + 25 end
	score = score - (item.priority or 5)

	return score
end

local function CollectCustomMarkers(results, terms, fullQuery, curMapID)
	if Search.activeFilter ~= "all" and Search.activeFilter ~= "place" then return end
	if type(MAUTTAB) ~= "table" or type(MAUTTAB.CUSTOMMARKERS) ~= "table" then return end
	for _, m in ipairs(MAUTTAB.CUSTOMMARKERS) do
		if type(m) == "table" and m.mapID ~= nil then
			local mapID = m.mapID
			local name = type(m.name) == "string" and m.name ~= "" and m.name or MapUtils:Trans("LID_CUSTOMMARKERS")
			local zoneName = GetZoneName(mapID)
			local item = {
				cat = "place",
				name = name,
				nameLow = string.lower(name),
				sub = MapUtils:Trans("LID_CUSTOMMARKERS"),
				mapID = mapID,
				zoneName = zoneName,
				x = m.x,
				y = m.y,
				icon = m.icon or "Interface\\Icons\\INV_Misc_Map_01",
				hay = string.lower(name .. " " .. zoneName),
				priority = 1,
			}
			local score = ScoreItem(item, terms, fullQuery, curMapID)
			if score ~= nil then
				item._score = score
				tinsert(results, item)
			end
		end
	end
end

local function RenderResults()
	local dd = Search.dropdown
	if dd == nil then return end
	local count = #Search.results
	local maxOff = math.max(0, count - VISIBLE_ROWS)
	if Search.scrollOffset > maxOff then Search.scrollOffset = maxOff end
	if Search.scrollOffset < 0 then Search.scrollOffset = 0 end
	if count == 0 then
		for i = 1, VISIBLE_ROWS do
			Search.rowPool[i]:Hide()
		end

		if Search.indexing then
			dd.status:SetText(MapUtils:Trans("LID_SEARCH_INDEXING"))
		elseif #Search.query < 2 then
			dd.status:SetText(MapUtils:Trans("LID_SEARCH_HINT"))
		else
			dd.status:SetText(MapUtils:Trans("LID_SEARCH_EMPTY"))
		end

		dd.status:Show()
		dd:SetHeight(FILTER_H + 34)

		return
	end

	dd.status:Hide()
	local shown = math.min(VISIBLE_ROWS, count)
	for i = 1, VISIBLE_ROWS do
		local row = Search.rowPool[i]
		local idx = Search.scrollOffset + i
		local item = idx <= count and Search.results[idx] or nil
		if item ~= nil then
			row.item = item
			row.idx = idx
			ApplyRowIcon(row.icon, item.icon)
			local titleText = item.displayName or item.name
			if item.cat == "quest" and item.questID ~= nil and MapUtils.FormatQuestTitle ~= nil then
				local lvl = item.questLevel or (MapUtils.GetQuestLevel ~= nil and MapUtils:GetQuestLevel(item.questID) or nil)
				titleText = MapUtils:FormatQuestTitle(item.questID, item.name, lvl, item.questData, false) .. MapUtils:FormatQuestGroupSuffix(item.questID, item.questData, false)
			end

			row.title:SetText(titleText)
			local zoneLabel = item.zoneName ~= "" and item.zoneName ~= item.name and item.zoneName or (item.sub or "")
			row.zone:SetText(zoneLabel)
			row.selBg:SetShown(idx == Search.selectedIdx)
			row:Show()
		else
			row.item = nil
			row:Hide()
		end
	end

	dd:SetHeight(FILTER_H + shown * ROW_H + 8)
end

RunSearch = function()
	wipe(Search.results)
	Search.scrollOffset = 0
	Search.selectedIdx = 1
	local q = strtrim(string.lower(Search.query or ""))
	if #q < 2 then
		RenderResults()

		return
	end

	if not Search.EnsureIndex() then
		RenderResults()

		return
	end

	local terms = {}
	for w in string.gmatch(q, "%S+") do
		tinsert(terms, w)
	end

	if #terms == 0 then
		RenderResults()

		return
	end

	local curMapID = GetCurrentMapID()
	local filter = Search.activeFilter
	local list = Search.index or {}
	local matches = {}
	for i = 1, #list do
		local item = list[i]
		if filter == "all" or item.cat == filter then
			local score = ScoreItem(item, terms, q, curMapID)
			if score ~= nil then
				item._score = score
				tinsert(matches, item)
			end
		end
	end

	CollectCustomMarkers(matches, terms, q, curMapID)
	table.sort(matches, function(a, b)
		if a._score ~= b._score then return a._score > b._score end

		return a.nameLow < b.nameLow
	end)

	local limit = math.min(MAX_RESULTS, #matches)
	for i = 1, limit do
		Search.results[i] = matches[i]
	end

	RenderResults()
end

local function ScheduleSearch()
	if Search.debounceTimer ~= nil and Search.debounceTimer.Cancel ~= nil then
		Search.debounceTimer:Cancel()
		Search.debounceTimer = nil
	end

	if C_Timer ~= nil and C_Timer.NewTimer ~= nil then
		Search.debounceTimer = C_Timer.NewTimer(DEBOUNCE_SEC, function()
			Search.debounceTimer = nil
			RunSearch()
		end)
	else
		RunSearch()
	end
end

local function PositionDropdown()
	local dd = Search.dropdown
	local bar = Search.bar
	if dd == nil or bar == nil then return end
	dd:ClearAllPoints()
	local uiScale = UIParent ~= nil and UIParent.GetEffectiveScale ~= nil and UIParent:GetEffectiveScale() or 1
	local bScale = bar.GetEffectiveScale ~= nil and bar:GetEffectiveScale() or uiScale
	local mScale = map ~= nil and map.GetEffectiveScale ~= nil and map:GetEffectiveScale() or uiScale
	local bottom = (bar:GetBottom() or 400) * bScale / uiScale
	local up = bottom < 260
	local mapRight = (map.GetRight ~= nil and map:GetRight() ~= nil and (map:GetRight() * mScale / uiScale)) or (UIParent ~= nil and UIParent.GetWidth ~= nil and UIParent:GetWidth()) or 1000
	local barLeft = (bar.GetLeft ~= nil and bar:GetLeft() ~= nil and (bar:GetLeft() * bScale / uiScale)) or 0
	local alignRight = (barLeft + DROP_WIDTH) > (mapRight - 8)
	if up and alignRight then
		dd:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 3)
	elseif up then
		dd:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 3)
	elseif alignRight then
		dd:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -3)
	else
		dd:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -3)
	end
end

local function GetSearchPalette()
	local design = MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever"
	if MapUtils.GetUIPalette ~= nil then return MapUtils:GetUIPalette(design) end

	return {
		windowBg = {0.06, 0.05, 0.04, 0.95},
		cardBorder = {0.44, 0.36, 0.22, 0.9},
		accent = {0.92, 0.75, 0.28, 1},
		accentSoft = {0.85, 0.68, 0.22, 0.24},
		pillBg = {0.14, 0.11, 0.07, 0.9},
		rowHover = {1, 0.82, 0.3, 0.14},
		text = {0.95, 0.92, 0.85},
		textActive = {1, 0.86, 0.36},
		muted = {0.7, 0.65, 0.54},
	}
end

local function CloseDropdown(dropFocus)
	if Search.dropdown ~= nil then Search.dropdown:Hide() end
	if dropFocus and Search.editbox ~= nil and Search.editbox.ClearFocus ~= nil then Search.editbox:ClearFocus() end
	if Search.bar ~= nil and Search.bar.border ~= nil then Search.bar.border:SetColor(unpack(GetSearchPalette().cardBorder)) end
	if MapUtils:GetConfig("SEARCHWIDGETMODE", "BAR") == "BUTTON" and Search.expanded and (dropFocus or strtrim(Search.query or "") == "") then
		Search.expanded = false
		Search.Layout()
	end
end

local function ClearSearchInput()
	if Search.debounceTimer ~= nil and Search.debounceTimer.Cancel ~= nil then
		Search.debounceTimer:Cancel()
		Search.debounceTimer = nil
	end

	Search.query = ""
	Search.scrollOffset = 0
	Search.selectedIdx = 1
	wipe(Search.results)
	if Search.editbox ~= nil then
		Search.editbox:SetText("")
		if Search.editbox.hint ~= nil then Search.editbox.hint:Show() end
	end

	if Search.clearBtn ~= nil then Search.clearBtn:Hide() end
end

local function ActivateResult(item, skipWaypoint)
	if item == nil or item.mapID == nil then return end
	if MapUtils.SetWorldMapID ~= nil then MapUtils:SetWorldMapID(item.mapID) end
	local wantWp = not skipWaypoint and MapUtils:GetConfig("SEARCHSETWAYPOINT", true) == true
	if wantWp and item.x ~= nil and item.y ~= nil and MapUtils.SetTrackedWaypoint ~= nil then
		local ok = MapUtils:SetTrackedWaypoint(item.mapID, item.x, item.y)
		if ok then
			if MapUtils:GetConfig("NAVONWAYPOINT", true) == true and MapUtils.StartNavRoute ~= nil then
				MapUtils:StartNavRoute(item.mapID, item.x, item.y, item.name)
			end

			if SOUNDKIT ~= nil and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON ~= nil and PlaySound ~= nil then
				PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON)
			end
		end
	end

	ClearSearchInput()
	CloseDropdown(true)
end

local function UpdateFilterVisuals()
	local p = GetSearchPalette()
	for _, btn in ipairs(Search.filterBtns) do
		local active = btn.filterID == Search.activeFilter
		if active then
			SetSolidColor(btn.bg, unpack(p.accentSoft))
			btn.label:SetTextColor(unpack(p.textActive))
		else
			SetSolidColor(btn.bg, unpack(p.pillBg))
			btn.label:SetTextColor(unpack(p.muted))
		end
	end
end

function Search.ApplyDesign()
	local p = GetSearchPalette()
	if Search.bar ~= nil then
		SetSolidColor(Search.bar.bg, unpack(p.windowBg))
		local focused = Search.editbox ~= nil and Search.editbox.HasFocus ~= nil and Search.editbox:HasFocus()
		Search.bar.border:SetColor(unpack(focused and p.accent or p.cardBorder))
		Search.bar.icon:SetVertexColor(unpack(p.muted))
	end

	if Search.compactBtn ~= nil then
		SetSolidColor(Search.compactBtn.bg, unpack(p.windowBg))
		Search.compactBtn.border:SetColor(unpack(p.cardBorder))
		if Search.compactBtn.hl ~= nil then SetSolidColor(Search.compactBtn.hl, unpack(p.rowHover)) end
	end

	if Search.editbox ~= nil then Search.editbox:SetTextColor(unpack(p.text)) end
	if Search.clearBtn ~= nil then Search.clearBtn.label:SetTextColor(unpack(p.muted)) end
	if Search.dropdown ~= nil then
		SetSolidColor(Search.dropdown.bg, unpack(p.windowBg))
		Search.dropdown.border:SetColor(unpack(p.cardBorder))
		if Search.dropdown.sep ~= nil then SetSolidColor(Search.dropdown.sep, unpack(p.cardBorder)) end
		Search.dropdown.status:SetTextColor(unpack(p.muted))
	end

	for _, row in ipairs(Search.rowPool) do
		SetSolidColor(row.selBg, unpack(p.accentSoft))
		if row.hl ~= nil then SetSolidColor(row.hl, unpack(p.rowHover)) end
		row.title:SetTextColor(unpack(p.text))
		row.zone:SetTextColor(unpack(p.muted))
	end

	UpdateFilterVisuals()
end

local function OpenDropdown()
	if Search.dropdown == nil then return end
	PositionDropdown()
	Search.dropdown:Show()
	UpdateFilterVisuals()
	Search.EnsureIndex()
	RenderResults()
end

local function CreateDropdown()
	local dd = CreateFrame("Frame", "MapUtilsSearchDropdown", UIParent)
	dd:SetFrameStrata("FULLSCREEN_DIALOG")
	dd:SetFrameLevel(320)
	dd:SetClampedToScreen(true)
	dd:SetWidth(DROP_WIDTH)
	dd:SetHeight(FILTER_H + 34)
	dd:EnableMouse(true)
	dd:EnableMouseWheel(true)
	dd.bg = dd:CreateTexture(nil, "BACKGROUND")
	dd.bg:SetAllPoints(dd)
	SetSolidColor(dd.bg, 0.06, 0.08, 0.12, 0.96)
	dd.border = AddBorder(dd, 0.28, 0.38, 0.52, 0.92)

	local filterBar = CreateFrame("Frame", nil, dd)
	filterBar:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -3)
	filterBar:SetPoint("TOPRIGHT", dd, "TOPRIGHT", -4, -3)
	filterBar:SetHeight(FILTER_H - 4)
	local chipW = math.floor((DROP_WIDTH - 8 - (#FILTER_DEFS - 1) * 3) / #FILTER_DEFS)
	for i, def in ipairs(FILTER_DEFS) do
		local chip = CreateFrame("Button", nil, filterBar)
		chip:SetSize(chipW, FILTER_H - 4)
		chip:SetPoint("LEFT", filterBar, "LEFT", (i - 1) * (chipW + 3), 0)
		chip.filterID = def.id
		chip.labelKey = def.label
		chip.bg = chip:CreateTexture(nil, "BACKGROUND")
		chip.bg:SetAllPoints(chip)
		local hl = chip:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(chip)
		SetSolidColor(hl, 0.35, 0.72, 1, 0.18)
		chip.label = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		chip.label:SetAllPoints(chip)
		chip.label:SetJustifyH("CENTER")
		chip.label:SetWordWrap(false)
		chip.label:SetText(MapUtils:Trans(def.label))
		chip:SetScript("OnClick", function()
			Search.activeFilter = def.id
			UpdateFilterVisuals()
			RunSearch()
			if Search.editbox ~= nil and Search.editbox.SetFocus ~= nil then Search.editbox:SetFocus() end
		end)
		Search.filterBtns[i] = chip
	end

	dd.sep = dd:CreateTexture(nil, "ARTWORK")
	dd.sep:SetPoint("TOPLEFT", dd, "TOPLEFT", 1, -(FILTER_H + 1))
	dd.sep:SetPoint("TOPRIGHT", dd, "TOPRIGHT", -1, -(FILTER_H + 1))
	dd.sep:SetHeight(1)

	dd.status = dd:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	dd.status:SetPoint("TOPLEFT", dd, "TOPLEFT", 10, -(FILTER_H + 10))
	dd.status:SetPoint("TOPRIGHT", dd, "TOPRIGHT", -10, -(FILTER_H + 10))
	dd.status:SetJustifyH("CENTER")
	dd.status:SetTextColor(0.64, 0.72, 0.82)

	for i = 1, VISIBLE_ROWS do
		local row = CreateFrame("Button", nil, dd)
		row:SetHeight(ROW_H)
		row:SetPoint("TOPLEFT", dd, "TOPLEFT", 2, -(FILTER_H + 4 + (i - 1) * ROW_H))
		row:SetPoint("TOPRIGHT", dd, "TOPRIGHT", -2, -(FILTER_H + 4 + (i - 1) * ROW_H))
		row.selBg = row:CreateTexture(nil, "BACKGROUND")
		row.selBg:SetAllPoints(row)
		SetSolidColor(row.selBg, 0.24, 0.56, 0.92, 0.26)
		row.selBg:Hide()
		row.hl = row:CreateTexture(nil, "HIGHLIGHT")
		row.hl:SetAllPoints(row)
		row.icon = row:CreateTexture(nil, "OVERLAY")
		row.icon:SetSize(16, 16)
		row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.zone = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.zone:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.zone:SetWidth(104)
		row.zone:SetJustifyH("RIGHT")
		row.zone:SetWordWrap(false)
		row.zone:SetTextColor(0.58, 0.68, 0.8)
		row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.title:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
		row.title:SetPoint("RIGHT", row.zone, "LEFT", -6, 0)
		row.title:SetJustifyH("LEFT")
		row.title:SetWordWrap(false)
		row:SetScript("OnClick", function(sel)
			if sel.item ~= nil then ActivateResult(sel.item, IsShiftKeyDown ~= nil and IsShiftKeyDown()) end
		end)
		row:SetScript("OnEnter", function(sel)
			local it = sel.item
			if it == nil then return end
			Search.selectedIdx = sel.idx or 1
			for j = 1, VISIBLE_ROWS do
				Search.rowPool[j].selBg:SetShown(Search.rowPool[j].idx == Search.selectedIdx)
			end

			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			local tipTitle = it.name or ""
			if it.cat == "quest" and it.questID ~= nil and MapUtils.FormatQuestTitle ~= nil then
				local lvl = it.questLevel or (MapUtils.GetQuestLevel ~= nil and MapUtils:GetQuestLevel(it.questID) or nil)
				tipTitle = MapUtils:FormatQuestTitle(it.questID, it.name, lvl, it.questData, false) .. MapUtils:FormatQuestGroupSuffix(it.questID, it.questData, false)
			end

			GameTooltip:SetText(tipTitle, 1, 1, 1)
			if it.sub ~= nil and it.sub ~= "" then GameTooltip:AddLine(it.sub, 1, 0.82, 0, true) end
			if it.zoneName ~= nil and it.zoneName ~= "" then
				if it.x ~= nil and it.y ~= nil then
					GameTooltip:AddLine(format("%s (%.1f, %.1f)", it.zoneName, it.x * 100, it.y * 100), 0.7, 0.78, 0.88)
				else
					GameTooltip:AddLine(it.zoneName, 0.7, 0.78, 0.88)
				end
			end

			if it.x ~= nil and it.y ~= nil and MapUtils:GetConfig("SEARCHSETWAYPOINT", true) then
				GameTooltip:AddLine(MapUtils:Trans("LID_SEARCH_CLICK_HINT"), 0.55, 0.82, 1, true)
			else
				GameTooltip:AddLine(MapUtils:Trans("LID_CLICKTOOPENMAP"), 0.55, 0.82, 1, true)
			end

			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
		row:SetScript("OnHide", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
		row:Hide()
		Search.rowPool[i] = row
	end

	dd:SetScript("OnMouseWheel", function(_, delta)
		if #Search.results <= VISIBLE_ROWS then return end
		Search.scrollOffset = Search.scrollOffset - delta * 2
		RenderResults()
	end)

	dd:Hide()
	Search.dropdown = dd
end

function Search.Layout()
	local frame = Search.frame
	if frame == nil then return end
	local isEditing = MapUtils.IsMapEditMode ~= nil and MapUtils:IsMapEditMode()
	local instShown = MapUtils.IsInstanceMapShown ~= nil and MapUtils:IsInstanceMapShown()
	local enabled = type(MAUTTAB) == "table" and MAUTTAB["SEARCHWIDGET"] == true
	local visible = enabled
	if visible and MapUtils.IsMapEditElementVisible ~= nil then visible = MapUtils:IsMapEditElementVisible(Search.element) end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("NAVIGATION") then visible = false end
	if instShown and not isEditing then visible = false end
	frame:SetShown(visible)
	if not visible then
		CloseDropdown(true)

		return
	end

	local mode = MapUtils:GetConfig("SEARCHWIDGETMODE", "BAR")
	local showBar = mode ~= "BUTTON" or Search.expanded or isEditing
	if showBar then
		frame:SetSize(BAR_WIDTH, BAR_HEIGHT)
		Search.bar:Show()
		Search.compactBtn:Hide()
	else
		frame:SetSize(BTN_SIZE, BTN_SIZE)
		Search.bar:Hide()
		Search.compactBtn:Show()
	end

	if Search.editbox ~= nil then Search.editbox:EnableMouse(not isEditing) end
	if Search.compactBtn ~= nil then Search.compactBtn:EnableMouse(not isEditing) end
	if isEditing then CloseDropdown(true) end
end

function Search.Create()
	if Search.ready or MapUtils.RegisterMapEditElement == nil or MapUtils.GetConfig == nil then return end
	Search.ready = true
	local container = map.ScrollContainer
	local frame = CreateFrame("Frame", "MapUtilsSearchWidget", map)
	frame:SetSize(BAR_WIDTH, BAR_HEIGHT)
	frame:SetFrameLevel(container:GetFrameLevel() + 1000)
	Search.frame = frame

	local compactBtn = CreateFrame("Button", nil, frame)
	compactBtn:SetAllPoints(frame)
	compactBtn.bg = compactBtn:CreateTexture(nil, "BACKGROUND")
	compactBtn.bg:SetAllPoints(compactBtn)
	SetSolidColor(compactBtn.bg, 0.07, 0.09, 0.13, 0.92)
	compactBtn.border = AddBorder(compactBtn, 0.26, 0.34, 0.46, 0.9)
	compactBtn.hl = compactBtn:CreateTexture(nil, "HIGHLIGHT")
	compactBtn.hl:SetAllPoints(compactBtn)
	compactBtn.icon = compactBtn:CreateTexture(nil, "OVERLAY")
	compactBtn.icon:SetSize(15, 15)
	compactBtn.icon:SetPoint("CENTER", compactBtn, "CENTER", 1, -1)
	compactBtn.icon:SetTexture(SEARCH_ICON)
	compactBtn:SetScript("OnClick", function()
		Search.expanded = true
		Search.Layout()
		if Search.editbox ~= nil then Search.editbox:SetFocus() end
	end)
	compactBtn:SetScript("OnEnter", function(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(MapUtils:Trans("LID_SEARCHWIDGET"), 1, 1, 1)
		GameTooltip:AddLine(MapUtils:Trans("LID_SEARCHWIDGETDESC"), nil, nil, nil, true)
		GameTooltip:Show()
	end)
	compactBtn:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
	compactBtn:Hide()
	Search.compactBtn = compactBtn

	local bar = CreateFrame("Frame", nil, frame)
	bar:SetAllPoints(frame)
	bar.bg = bar:CreateTexture(nil, "BACKGROUND")
	bar.bg:SetAllPoints(bar)
	SetSolidColor(bar.bg, 0.07, 0.09, 0.13, 0.92)
	bar.border = AddBorder(bar, 0.26, 0.34, 0.46, 0.9)
	bar.icon = bar:CreateTexture(nil, "OVERLAY")
	bar.icon:SetSize(14, 14)
	bar.icon:SetPoint("LEFT", bar, "LEFT", 6, -1)
	bar.icon:SetTexture(SEARCH_ICON)
	bar.icon:SetVertexColor(0.68, 0.76, 0.88)
	Search.bar = bar

	local clearBtn = CreateFrame("Button", nil, bar)
	clearBtn:SetSize(16, 16)
	clearBtn:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
	clearBtn.label = clearBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	clearBtn.label:SetAllPoints(clearBtn)
	clearBtn.label:SetText("x")
	clearBtn.label:SetTextColor(0.68, 0.74, 0.82)
	clearBtn:Hide()
	Search.clearBtn = clearBtn

	local eb = CreateFrame("EditBox", "MapUtilsSearchEditBox", bar)
	eb:SetAutoFocus(false)
	eb:SetFontObject("GameFontHighlightSmall")
	eb:SetPoint("TOPLEFT", bar.icon, "TOPRIGHT", 4, 2)
	eb:SetPoint("BOTTOMRIGHT", clearBtn, "BOTTOMLEFT", -2, -2)
	eb:SetMaxLetters(60)
	eb.hint = eb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	eb.hint:SetPoint("LEFT", eb, "LEFT", 2, 0)
	eb.hint:SetText(MapUtils:Trans("LID_SEARCH_PLACEHOLDER"))
	Search.editbox = eb

	clearBtn:SetScript("OnClick", function()
		ClearSearchInput()
		RenderResults()
		CloseDropdown(true)
	end)

	eb:SetScript("OnEditFocusGained", function()
		bar.border:SetColor(unpack(GetSearchPalette().accent))
		OpenDropdown()
	end)
	eb:SetScript("OnEditFocusLost", function()
		bar.border:SetColor(unpack(GetSearchPalette().cardBorder))
		if C_Timer ~= nil and C_Timer.After ~= nil then
			C_Timer.After(0.14, function()
				if eb:HasFocus() then return end
				if Search.dropdown ~= nil and Search.dropdown:IsMouseOver() then return end
				CloseDropdown(false)
			end)
		end
	end)
	eb:SetScript("OnEscapePressed", function() CloseDropdown(true) end)
	eb:SetScript("OnEnterPressed", function()
		local pick = Search.results[Search.selectedIdx] or Search.results[1]
		if pick ~= nil then ActivateResult(pick, IsShiftKeyDown ~= nil and IsShiftKeyDown()) end
	end)
	eb:SetScript("OnKeyDown", function(_, key)
		if #Search.results == 0 then return end
		if key == "DOWN" then
			Search.selectedIdx = math.min(#Search.results, Search.selectedIdx + 1)
			if Search.selectedIdx > Search.scrollOffset + VISIBLE_ROWS then Search.scrollOffset = Search.selectedIdx - VISIBLE_ROWS end
			RenderResults()
		elseif key == "UP" then
			Search.selectedIdx = math.max(1, Search.selectedIdx - 1)
			if Search.selectedIdx <= Search.scrollOffset then Search.scrollOffset = math.max(0, Search.selectedIdx - 1) end
			RenderResults()
		end
	end)
	eb:SetScript("OnTextChanged", function(sel, userInput)
		local txt = sel:GetText() or ""
		Search.query = txt
		eb.hint:SetShown(txt == "")
		clearBtn:SetShown(txt ~= "")
		if not userInput and txt == "" then return end
		if Search.dropdown ~= nil and not Search.dropdown:IsShown() and sel:HasFocus() then OpenDropdown() end
		ScheduleSearch()
	end)

	CreateDropdown()
	Search.element = {
		key = "SEARCHWIDGET",
		title = "LID_SEARCHWIDGET",
		frame = frame,
		defaultPoint = {"TOPRIGHT", -50, -14},
		defaultAlign = "RIGHT",
		options = {
			scale = true,
		},
		OnLayout = Search.Layout,
		OnEditMode = Search.Layout,
	}

	MapUtils:RegisterMapEditElement(Search.element)
	map:HookScript("OnShow", function() Search.Layout() end)
	map:HookScript("OnHide", function() CloseDropdown(true) end)
	Search.ApplyDesign()
	Search.Layout()
end

function MapUtils:InvalidateMapSearchQuests()
	Search.questGen = (Search.questGen or 0) + 1
	Search.InvalidateIndex()
end

function MapUtils:RefreshMapSearch()
	if not Search.ready then Search.Create() end
	if Search.editbox ~= nil and Search.editbox.hint ~= nil then Search.editbox.hint:SetText(MapUtils:Trans("LID_SEARCH_PLACEHOLDER")) end
	for _, btn in ipairs(Search.filterBtns) do
		btn.label:SetText(MapUtils:Trans(btn.labelKey))
	end

	Search.ApplyDesign()
	Search.Layout()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("QUEST_TURNED_IN")
MapUtils:RegisterEvent(loader, "PLAYER_LOGIN")
loader:SetScript("OnEvent", function(_, event)
	if event == "QUEST_TURNED_IN" then
		MapUtils:InvalidateMapSearchQuests()
	elseif event == "PLAYER_LOGIN" then
		Search.Create()
	end
end)
MapUtils.ProfileTable("MapSearch", Search)
