local _, MapUtils = ...
if C_NamePlate == nil or C_NamePlate.GetNamePlateForUnit == nil or MapUtils.QUESTNPCS == nil then return end
local NPCS = MapUtils.QUESTNPCS
local KILL_ICON = "Interface\\Cursor\\Attack"
local LOOT_ICON = "Interface\\AddOns\\MapUtils\\media\\nameplate_quest_loot"
local STARTER_ICONS = {
	[1] = "Interface\\AddOns\\MapUtils\\media\\quest_item_repeatable",
	[2] = "Interface\\AddOns\\MapUtils\\media\\quest_item_start",
	[3] = "Interface\\AddOns\\MapUtils\\media\\quest_item_cloth",
	[4] = "Interface\\AddOns\\MapUtils\\media\\quest_item_event",
	[5] = "Interface\\AddOns\\MapUtils\\media\\quest_item_pvp",
	[6] = "Interface\\AddOns\\MapUtils\\media\\quest_item_dungeon",
	[7] = "Interface\\AddOns\\MapUtils\\media\\quest_item_raid"
}
local DEFAULT_BAR_TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"

local function BuildSubjectAffixes(template)
	if type(template) ~= "string" then return "", "" end
	local s = string.gsub(template, "：", ":")
	s = string.gsub(s, "%%%d+%$d", "0")
	s = string.gsub(s, "%%d", "0")
	s = string.gsub(s, "%%%d+%$s", "\1")
	s = string.gsub(s, "%%s", "\1")
	s = string.gsub(s, "%s*:?%s*0%s*/%s*0%s*$", "")
	s = string.gsub(s, "^%s*0%s*/%s*0%s*", "")
	s = string.match(s, "^%s*(.-)%s*$") or ""
	local prefix, suffix = string.match(s, "^(.-)\1(.-)$")
	if prefix == nil then return "", "" end

	return string.lower(prefix), string.lower(suffix)
end

local MONSTER_PREFIX, MONSTER_SUFFIX = BuildSubjectAffixes(QUEST_MONSTERS_KILLED)

local function IsBoundaryByte(str, pos)
	if pos < 1 or pos > #str then return true end
	local b = string.byte(str, pos)

	return not ((b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or b >= 128)
end

local function IsEndBoundary(str, afterPos)
	if IsBoundaryByte(str, afterPos) then return true end
	local rest = string.sub(str, afterPos)

	return string.find(rest, "^e?s$") ~= nil or string.find(rest, "^e?s[^a-zA-Z0-9]") ~= nil
end

local QN = {
	["containers"] = setmetatable({}, {__mode = "k"}),
	["units"] = {},
	["shownUnits"] = {},
	["shownCount"] = 0,
	["eventsActive"] = false,
	["log"] = {},
	["logIndex"] = {},
	["questTitles"] = {},
	["partyQuests"] = {},
	["objectiveTypes"] = {},
	["logDirty"] = true,
	["pending"] = false
}

local ACTIVE_EVENTS = {"NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "UNIT_QUEST_LOG_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "GROUP_ROSTER_UPDATE"}
local daylightActive = nil
local questieActive = nil

local function RefreshAddonOwners()
	daylightActive = MapUtils:IsAddOnActive("DaylightUI_Nameplates")
	questieActive = MapUtils:IsAddOnActive("Questie")
end

function QN.IsSecret(value)
	return MapUtils.IsSecret ~= nil and MapUtils:IsSecret(value)
end

function QN.Plain(func, unit)
	local ok, value = pcall(func, unit)
	if not ok or QN.IsSecret(value) then return nil end

	return value
end

function MapUtils:GetQuestNameplatesOwner()
	if daylightActive == nil then RefreshAddonOwners() end
	if daylightActive then return "DaylightUI" end
	if questieActive then
		local questie = _G.Questie
		local db = type(questie) == "table" and type(questie.db) == "table" and questie.db or nil
		local profile = db ~= nil and (type(db.profile) == "table" and db.profile or type(db.global) == "table" and db.global) or nil
		if profile == nil or profile.nameplateEnabled ~= false then return "Questie" end
	end

	return nil
end

function QN.IsEnabled()
	return MapUtils:IsModuleEnabled("QUESTS") and MapUtils:GetConfig("QUESTNAMEPLATES", false) == true and MapUtils:GetQuestNameplatesOwner() == nil
end

function QN.Clean(text)
	if type(text) ~= "string" or QN.IsSecret(text) then return nil end
	local cleaned = string.gsub(text, "：", ":")
	cleaned = string.gsub(cleaned, "^%s*%-%s*", "")
	cleaned = string.gsub(cleaned, "%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	cleaned = string.gsub(cleaned, "^%s*%d+%s*/%s*%d+%s*", "")
	cleaned = string.match(cleaned, "^%s*(.-)%s*$") or ""
	if cleaned == "" then return nil end
	local withoutPct = string.gsub(cleaned, "%s*:?%s*%(?%d+%%%)?%s*$", "")
	withoutPct = string.gsub(withoutPct, "^%s*%d+%%%s*", "")
	withoutPct = string.match(withoutPct, "^%s*(.-)%s*$") or ""
	if withoutPct ~= "" then cleaned = withoutPct end

	return string.lower(cleaned)
end

function QN.StripAffixes(key, objType)
	if objType ~= "monster" then return key end
	local s = key
	if MONSTER_PREFIX ~= "" and string.sub(s, 1, #MONSTER_PREFIX) == MONSTER_PREFIX then s = string.sub(s, #MONSTER_PREFIX + 1) end
	if MONSTER_SUFFIX ~= "" and #s >= #MONSTER_SUFFIX and string.sub(s, -#MONSTER_SUFFIX) == MONSTER_SUFFIX then s = string.sub(s, 1, #s - #MONSTER_SUFFIX) end
	s = string.match(s, "^%s*(.-)%s*$") or ""
	if s == "" then return key end

	return s
end

function QN.Progress(text, have, need)
	if type(text) == "string" and not QN.IsSecret(text) then
		local a, b = string.match(text, "(%d+)%s*/%s*(%d+)")
		if a then
			local numA, numB = tonumber(a), tonumber(b)

			return a .. "/" .. b, numA, numB
		end

		local percent = string.match(text, "(%d+)%%")
		if percent then return percent .. "%", tonumber(percent), 100 end
	end

	if type(have) == "number" and type(need) == "number" and not QN.IsSecret(have) and not QN.IsSecret(need) and need > 0 then return have .. "/" .. need, have, need end

	return nil, nil, nil
end

function QN.AddObjective(list, questTitle, text, objType, finished, have, need)
	local key = QN.Clean(text)
	if key == nil then return end
	local progress, numHave, numNeed = QN.Progress(text, have, need)
	tinsert(list, {
		["key"] = key,
		["subject"] = QN.StripAffixes(key, objType),
		["type"] = objType,
		["finished"] = finished,
		["progress"] = progress,
		["have"] = numHave,
		["need"] = numNeed
	})

	if objType ~= nil then
		QN.objectiveTypes[key] = objType
		if questTitle ~= nil then QN.objectiveTypes[questTitle .. "\0" .. key] = objType end
	end
end

function QN.ReadObjectives(questID, logIndex, questTitle)
	local list = {}
	if C_QuestLog and C_QuestLog.GetQuestObjectives then
		local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
		if ok and type(objectives) == "table" then
			for _, obj in ipairs(objectives) do
				if type(obj) == "table" then
					local objType = obj.type
					if QN.IsSecret(objType) then objType = nil end
					local finished = not QN.IsSecret(obj.finished) and obj.finished == true
					QN.AddObjective(list, questTitle, obj.text, objType, finished, obj.numFulfilled, obj.numRequired)
				end
			end

			return list
		end
	end

	if logIndex and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
		for i = 1, GetNumQuestLeaderBoards(logIndex) or 0 do
			local text, objType, finished = GetQuestLogLeaderBoard(i, logIndex)
			if QN.IsSecret(objType) then objType = nil end
			local done = not QN.IsSecret(finished) and (finished == true or finished == 1)
			QN.AddObjective(list, questTitle, text, objType, done)
		end
	end

	return list
end

function QN.ReadLog()
	if not QN.logDirty then return end
	QN.logDirty = false
	wipe(QN.log)
	wipe(QN.logIndex)
	wipe(QN.questTitles)
	wipe(QN.partyQuests)
	wipe(QN.objectiveTypes)
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for index = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
			local info = C_QuestLog.GetInfo(index)
			if info and not info.isHeader and info.questID and not QN.IsSecret(info.questID) then
				local title = type(info.title) == "string" and not QN.IsSecret(info.title) and string.lower(info.title) or nil
				QN.questTitles[info.questID] = title
				QN.log[info.questID] = QN.ReadObjectives(info.questID, index, title)
				QN.logIndex[info.questID] = index
			end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for index = 1, GetNumQuestLogEntries() or 0 do
			local rawTitle, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(index)
			if not isHeader and questID and not QN.IsSecret(questID) then
				local title = type(rawTitle) == "string" and not QN.IsSecret(rawTitle) and string.lower(rawTitle) or nil
				QN.questTitles[questID] = title
				QN.log[questID] = QN.ReadObjectives(questID, index, title)
				QN.logIndex[questID] = index
			end
		end
	end
end

function QN.IsPartyOnQuest(questID)
	local cached = QN.partyQuests[questID]
	if cached ~= nil then return cached end
	local found = false
	if IsInGroup and IsInGroup() and GetNumSubgroupMembers then
		for i = 1, GetNumSubgroupMembers() or 0 do
			local unit = "party" .. i
			local ok, onQuest
			if C_QuestLog and C_QuestLog.IsUnitOnQuest then
				ok, onQuest = pcall(C_QuestLog.IsUnitOnQuest, unit, questID)
			elseif IsUnitOnQuest and QN.logIndex[questID] then
				ok, onQuest = pcall(IsUnitOnQuest, QN.logIndex[questID], unit)
			end

			if ok and not QN.IsSecret(onQuest) and (onQuest == true or onQuest == 1) then
				found = true
				break
			end
		end
	end

	QN.partyQuests[questID] = found

	return found
end

function QN.GetItemName(itemID)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
	if name == nil and GetItemInfo then name = GetItemInfo(itemID) end
	if type(name) ~= "string" or QN.IsSecret(name) then
		if type(itemID) == "number" and itemID > 0 then
			QN.pendingItems = QN.pendingItems or {}
			QN.pendingItems[itemID] = true
		end

		return nil
	end

	return string.lower(name)
end

function QN.MatchScore(subject, name)
	if subject == nil or name == nil or name == "" then return 0, 0 end
	if subject == name then return 4, 0 end
	local nameLen = #name
	local subjLen = #subject
	if subjLen < nameLen then return 0, 0 end
	if string.sub(subject, 1, nameLen) == name and IsEndBoundary(subject, nameLen + 1) then return 3, subjLen - nameLen end
	local startPos = 1
	while true do
		local s, e = string.find(subject, name, startPos, true)
		if s == nil then break end
		if IsBoundaryByte(subject, s - 1) and IsEndBoundary(subject, e + 1) then return 2, subjLen - nameLen end
		startPos = s + 1
	end

	return 0, 0
end

function QN.FindOpen(objectives, objType, name)
	local bestObj, bestScore, bestExtra
	local open, count = nil, 0
	for _, obj in ipairs(objectives) do
		if obj.type == objType then
			if name ~= nil then
				local score, extra = QN.MatchScore(obj.subject, name)
				if score == 0 and obj.key ~= obj.subject then score, extra = QN.MatchScore(obj.key, name) end
				if score > 0 and (bestObj == nil or score > bestScore or (score == bestScore and (extra < bestExtra or (extra == bestExtra and bestObj.finished and not obj.finished)))) then
					bestObj, bestScore, bestExtra = obj, score, extra
				end
			end

			if not obj.finished then
				open = open or obj
				count = count + 1
			end
		end
	end

	if bestObj ~= nil then
		if bestObj.finished then return nil, false, true end

		return bestObj, true, true
	end

	return open, count == 1, false
end

function QN.Need(objectives, questID, objType, name)
	local obj, exact, matched
	if objectives then obj, exact, matched = QN.FindOpen(objectives, objType, name) end
	if obj then return 2, exact and obj.progress or nil, exact and obj.have or nil, exact and obj.need or nil, obj.key, matched end
	if not MapUtils:IsForever() and QN.IsPartyOnQuest(questID) then return 1, nil, nil, nil, nil, false end

	return 0
end

function QN.AddEntry(entries, seen, kind, level, progress, have, need, dedupeKey, texture)
	if dedupeKey ~= nil and seen[dedupeKey] ~= nil then
		local existing = seen[dedupeKey]
		if level > existing.level then existing.level = level end
		if existing.progress == nil and progress ~= nil then existing.progress = progress end
		if existing.have == nil and have ~= nil and need ~= nil then
			existing.have = have
			existing.need = need
		end
		if existing.texture == nil and texture ~= nil then existing.texture = texture end

		return
	end

	local entry = {
		["kind"] = kind,
		["level"] = level,
		["progress"] = progress,
		["have"] = have,
		["need"] = need,
		["texture"] = texture
	}
	tinsert(entries, entry)
	if dedupeKey ~= nil then seen[dedupeKey] = entry end
end

function QN.CanAccessTable(tbl)
	if type(tbl) ~= "table" or QN.IsSecret(tbl) then return false end
	if canaccesstable ~= nil then return canaccesstable(tbl) == true end
	if issecrettable ~= nil then
		local ok, secret = pcall(issecrettable, tbl)
		if ok and secret == true then return false end
	end

	return true
end

function QN.FromTooltip(unit, entries, seen, tipMine)
	if not MapUtils:IsForever() or C_TooltipInfo == nil or C_TooltipInfo.GetUnit == nil then return end
	local types = Enum and Enum.TooltipDataLineType
	if types == nil or types.QuestObjective == nil then return end
	local ok, data = pcall(C_TooltipInfo.GetUnit, unit)
	if not ok or not QN.CanAccessTable(data) or not QN.CanAccessTable(data.lines) then return end
	local me = QN.Plain(UnitName, "player")
	local mine = true
	local questTitle = nil
	for _, line in ipairs(data.lines) do
		local kind, text = nil, nil
		if QN.CanAccessTable(line) then kind, text = line.type, line.leftText end
		if not QN.IsSecret(kind) and not QN.IsSecret(text) and type(text) == "string" then
			if kind == types.QuestTitle then
				questTitle = string.lower(text)
				mine = true
			elseif kind == types.QuestPlayer then
				mine = me ~= nil and text == me
			elseif kind == types.QuestObjective then
				local progress, have, need = QN.Progress(text)
				local objKey = QN.Clean(text)
				local objType = (questTitle and objKey and QN.objectiveTypes[questTitle .. "\0" .. objKey]) or (objKey and QN.objectiveTypes[objKey])
				local entryKind = objType == "item" and "loot" or "kill"
				if mine and questTitle ~= nil then tipMine[questTitle .. "\0" .. entryKind] = true end
				if have ~= nil and need ~= nil and have < need then
					local level = mine and 2 or 1
					local dedupeKey = (questTitle or "") .. "\0" .. (objKey or text)
					QN.AddEntry(entries, seen, entryKind, level, mine and progress or nil, mine and have or nil, mine and need or nil, dedupeKey)
				end
			end
		end
	end
end

function QN.FromData(npcID, unitName, entries, seen, tipMine)
	local row = NPCS[npcID]
	if row == nil then return end
	for _, questID in ipairs(row[1] or {}) do
		local level, progress, have, need, objKey, matched = QN.Need(QN.log[questID], questID, "monster", unitName)
		local questTitle = QN.questTitles[questID]
		if level > 0 and not (level == 2 and not matched and questTitle ~= nil and tipMine[questTitle .. "\0kill"]) then
			local dedupeKey = objKey ~= nil and ((questTitle or tostring(questID)) .. "\0" .. objKey) or (tostring(questID) .. "\0kill")
			QN.AddEntry(entries, seen, "kill", level, progress, have, need, dedupeKey)
		end
	end

	local drops = row[2]
	if drops then
		for i = 1, #drops, 2 do
			local questID, itemID = drops[i], drops[i + 1]
			local level, progress, have, need, objKey, matched = QN.Need(QN.log[questID], questID, "item", QN.GetItemName(itemID))
			local questTitle = QN.questTitles[questID]
			if level > 0 and not (level == 2 and not matched and questTitle ~= nil and tipMine[questTitle .. "\0loot"]) then
				local dedupeKey = objKey ~= nil and ((questTitle or tostring(questID)) .. "\0" .. objKey) or (tostring(questID) .. "\0loot\0" .. tostring(itemID))
				QN.AddEntry(entries, seen, "loot", level, progress, have, need, dedupeKey)
			end
		end
	end
end

function QN.HasItemInBags(itemID)
	local getCount = C_Item and C_Item.GetItemCount or GetItemCount
	if getCount == nil then return false end
	local ok, count = pcall(getCount, itemID)

	return ok and type(count) == "number" and not QN.IsSecret(count) and count > 0
end

function QN.StarterPriority(questID, quest)
	local kind = MapUtils.GetQuestPinKind and MapUtils:GetQuestPinKind(questID, quest, true) or 0
	if kind > 0 then return kind + 2 end
	local repeatable = false
	if type(quest) == "table" and (quest[5] == 2 or quest[5] == 3 or math.floor(quest[23] or 0) % 2 == 1) then
		repeatable = true
	elseif C_QuestLog and C_QuestLog.IsRepeatableQuest and C_QuestLog.IsRepeatableQuest(questID) == true then
		repeatable = true
	end

	return repeatable and 1 or 2
end

function QN.FromStarters(npcID, entries, seen)
	if MapUtils:GetConfig("QUESTNAMEPLATESTARTERS", true) ~= true or MapUtils.GetUnitQuestStarters == nil then return end
	local starters = MapUtils:GetUnitQuestStarters(npcID)
	if starters == nil then return end
	for _, group in ipairs(starters) do
		if not QN.HasItemInBags(group.itemID) then
			local best = 0
			local maxPriority = (MapUtils.QUEST_MAX_PIN_KIND or 5) + 2
			for _, q in ipairs(group.quests or {}) do
				local priority = QN.StarterPriority(q.questID, q.quest)
				if priority > best then best = priority end
				if best == maxPriority then break end
			end

			if best > 0 then QN.AddEntry(entries, seen, "starter", 2, nil, nil, nil, "starter\0" .. tostring(group.itemID), STARTER_ICONS[best] or STARTER_ICONS[2]) end
		end
	end
end

function QN.OrderEntries(entries)
	local ordered = {}
	for _, entry in ipairs(entries) do
		if entry.kind == "kill" then tinsert(ordered, entry) end
	end

	for _, entry in ipairs(entries) do
		if entry.kind == "loot" then tinsert(ordered, entry) end
	end

	for _, entry in ipairs(entries) do
		if entry.kind ~= "kill" and entry.kind ~= "loot" then tinsert(ordered, entry) end
	end

	return ordered
end

function QN.GetNpcID(unit)
	local guid = UnitGUID(unit)
	if type(guid) ~= "string" or QN.IsSecret(guid) then return nil end
	local unitType, _, _, _, _, npcID = strsplit("-", guid)
	if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

	return tonumber(npcID)
end

function QN.GetContainer(plate)
	local container = QN.containers[plate]
	if container ~= nil then return container end
	container = CreateFrame("Frame", nil, plate)
	container:SetFrameStrata(plate:GetFrameStrata())
	container.textLayer = CreateFrame("Frame", nil, container)
	container.textLayer:SetAllPoints(container)
	container.textLayer:SetFrameLevel(container:GetFrameLevel() + 2)
	container.slots = {}
	QN.containers[plate] = container

	return container
end

function QN.GetSlot(container, index)
	local slot = container.slots[index]
	if slot ~= nil then return slot end
	local icon = container:CreateTexture(nil, "OVERLAY")
	local bar = CreateFrame("StatusBar", nil, container)
	bar:SetFrameLevel(container:GetFrameLevel() + 1)
	bar:SetStatusBarTexture(DEFAULT_BAR_TEXTURE)
	local border = bar:CreateTexture(nil, "BACKGROUND", nil, 0)
	border:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
	border:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
	border:SetColorTexture(0, 0, 0, 0.95)
	local bg = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
	bg:SetAllPoints(bar)
	bg:SetColorTexture(0.06, 0.06, 0.06, 0.85)
	local text = container.textLayer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetJustifyH("CENTER")
	text:SetJustifyV("MIDDLE")
	slot = {
		["icon"] = icon,
		["bar"] = bar,
		["text"] = text
	}
	container.slots[index] = slot

	return slot
end

function QN.GetHealthBar(plate)
	local unitFrame = plate.UnitFrame
	if unitFrame == nil or unitFrame:IsForbidden() then return nil end
	local bar = unitFrame.healthBar
	if bar == nil and unitFrame.HealthBarsContainer ~= nil then bar = unitFrame.HealthBarsContainer.healthBar end

	return bar
end

function QN.ApplyBarStyle(bar, plate)
	local healthBar = QN.GetHealthBar(plate)
	local tex = healthBar and healthBar.GetStatusBarTexture and healthBar:GetStatusBarTexture()
	if tex ~= nil then
		local okAtlas, atlas = pcall(tex.GetAtlas, tex)
		if okAtlas and type(atlas) == "string" and not QN.IsSecret(atlas) and atlas ~= "" then
			if bar.SetStatusBarAtlas ~= nil and pcall(bar.SetStatusBarAtlas, bar, atlas) then return end
			local fill = bar:GetStatusBarTexture()
			if fill ~= nil and fill.SetAtlas ~= nil and pcall(fill.SetAtlas, fill, atlas) then return end
		end

		local okTex, path = pcall(tex.GetTexture, tex)
		if okTex and path ~= nil and not QN.IsSecret(path) and path ~= "" and pcall(bar.SetStatusBarTexture, bar, path) then return end
	end

	bar:SetStatusBarTexture(DEFAULT_BAR_TEXTURE)
end

function QN.GetAnchor(plate)
	local unitFrame = plate.UnitFrame
	if unitFrame ~= nil and not unitFrame:IsForbidden() then return unitFrame.healthBar or unitFrame.HealthBarsContainer or unitFrame end

	return plate
end

function QN.BarColor(ratio)
	if ratio <= 0.5 then
		local t = ratio * 2

		return 0.9, 0.22 + 0.5 * t, 0.12 - 0.04 * t
	end

	local t = (ratio - 0.5) * 2

	return 0.9 - 0.72 * t, 0.72 + 0.13 * t, 0.08 + 0.14 * t
end

function QN.Layout(container, plate, entries)
	local size = MapUtils:GetConfig("QUESTNAMEPLATESIZE", 18)
	local side = MapUtils:GetConfig("QUESTNAMEPLATEANCHOR", "LEFT")
	local offsetX = MapUtils:GetConfig("QUESTNAMEPLATEX", -25)
	local offsetY = MapUtils:GetConfig("QUESTNAMEPLATEY", 0)
	local showText = MapUtils:GetConfig("QUESTNAMEPLATETEXT", true) == true
	local showBar = MapUtils:GetConfig("QUESTNAMEPLATEBAR", false) == true
	local barGap = MapUtils:GetConfig("QUESTNAMEPLATEBARGAP", 4)
	local fontSize = math.max(7, math.floor(size * 0.45 + 0.5))
	local textBarH = math.max(fontSize + 4, math.floor(size * 0.65 + 0.5))
	local plainBarH = math.max(6, math.floor(size * 0.4 + 0.5))
	local baseLevel = container:GetFrameLevel()
	container.textLayer:SetFrameLevel(baseLevel + 2)
	local widths = {}
	local hasExtra = false
	for index, entry in ipairs(entries) do
		local slot = QN.GetSlot(container, index)
		slot.bar:SetFrameLevel(baseLevel + 1)
		slot.icon:SetTexture(entry.texture or (entry.kind == "loot" and LOOT_ICON or KILL_ICON))
		slot.icon:SetSize(size, size)
		slot.icon:SetAlpha(entry.level == 2 and 1 or 0.5)
		slot.icon:Show()
		local hasText = showText and entry.level == 2 and entry.progress ~= nil
		slot.text:SetShown(hasText)
		local textW = 0
		if hasText then
			local font = slot.text:GetFont() or STANDARD_TEXT_FONT
			slot.text:SetFont(font, fontSize, "OUTLINE")
			slot.text:SetText(entry.progress)
			textW = math.ceil(slot.text:GetStringWidth() or 0)
		end

		local hasBar = showBar and entry.level == 2 and entry.have ~= nil and entry.need ~= nil and entry.need > 0
		slot.bar:SetShown(hasBar)
		local barTotalW = 0
		if hasBar then
			local barW = hasText and math.max(size + 6, textW + 6) or math.max(size + 4, 22)
			local barH = hasText and textBarH or plainBarH
			local ratio = math.max(0, math.min(1, entry.have / entry.need))
			QN.ApplyBarStyle(slot.bar, plate)
			slot.bar:SetMinMaxValues(0, entry.need)
			slot.bar:SetValue(math.max(0, math.min(entry.need, entry.have)))
			local r, g, b = QN.BarColor(ratio)
			slot.bar:SetStatusBarColor(r, g, b, 1)
			slot.bar:SetSize(barW, barH)
			slot.bar:ClearAllPoints()
			slot.bar:SetPoint("BOTTOM", slot.icon, "TOP", 0, barGap)
			barTotalW = barW + 2
		end

		if hasText then
			slot.text:ClearAllPoints()
			if hasBar then
				slot.text:SetPoint("CENTER", slot.bar, "CENTER", 0, 0)
			else
				slot.text:SetPoint("BOTTOM", slot.icon, "TOP", 0, 1)
			end
		end

		widths[index] = math.max(size, textW, barTotalW)
		if hasText or hasBar then hasExtra = true end
	end

	for index = #entries + 1, #container.slots do
		local slot = container.slots[index]
		slot.icon:Hide()
		slot.bar:Hide()
		slot.text:Hide()
	end

	local gap = hasExtra and 4 or 2
	local totalWidth = 0
	for index, w in ipairs(widths) do
		totalWidth = totalWidth + w
		if index > 1 then totalWidth = totalWidth + gap end
	end

	container:SetSize(totalWidth, size)
	local x = 0
	for index, w in ipairs(widths) do
		local slot = container.slots[index]
		slot.icon:ClearAllPoints()
		slot.icon:SetPoint("CENTER", container, "LEFT", x + w / 2, 0)
		x = x + w + gap
	end

	local anchor = QN.GetAnchor(plate)
	container:ClearAllPoints()
	if side == "RIGHT" then
		container:SetPoint("LEFT", anchor, "RIGHT", 2 + offsetX, offsetY)
	elseif side == "TOP" then
		container:SetPoint("BOTTOM", anchor, "TOP", offsetX, 2 + offsetY)
	else
		container:SetPoint("RIGHT", anchor, "LEFT", -2 + offsetX, offsetY)
	end
end

local frame = CreateFrame("Frame")

function QN.SetShownUnit(unit, shown)
	if unit == nil or QN.IsSecret(unit) then return end
	if shown then
		if not QN.shownUnits[unit] then
			QN.shownUnits[unit] = true
			QN.shownCount = QN.shownCount + 1
			if QN.shownCount == 1 and QN.eventsActive then pcall(frame.RegisterEvent, frame, "UNIT_HEALTH") end
		end
	elseif QN.shownUnits[unit] then
		QN.shownUnits[unit] = nil
		QN.shownCount = QN.shownCount - 1
		if QN.shownCount <= 0 then
			QN.shownCount = 0
			pcall(frame.UnregisterEvent, frame, "UNIT_HEALTH")
		end
	end
end

function QN.HideAll()
	for _, container in pairs(QN.containers) do
		if container ~= nil then container:Hide() end
	end

	wipe(QN.shownUnits)
	QN.shownCount = 0
	pcall(frame.UnregisterEvent, frame, "UNIT_HEALTH")
end

function QN.SeedUnits()
	wipe(QN.units)
	if C_NamePlate.GetNamePlates ~= nil then
		local plates = C_NamePlate.GetNamePlates(false)
		if type(plates) == "table" then
			for _, plate in ipairs(plates) do
				local unit = plate ~= nil and not (plate.IsForbidden ~= nil and plate:IsForbidden()) and plate.namePlateUnitToken or nil
				if type(unit) == "string" and not QN.IsSecret(unit) then QN.units[unit] = true end
			end

			return
		end
	end

	for i = 1, 40 do
		local unit = "nameplate" .. i
		if C_NamePlate.GetNamePlateForUnit(unit) ~= nil then QN.units[unit] = true end
	end
end

function QN.SyncEvents()
	local enabled = QN.IsEnabled()
	if enabled == QN.eventsActive then return enabled end
	QN.eventsActive = enabled
	if enabled then
		for _, event in ipairs(ACTIVE_EVENTS) do
			pcall(frame.RegisterEvent, frame, event)
		end

		QN.SeedUnits()
	else
		for _, event in ipairs(ACTIVE_EVENTS) do
			pcall(frame.UnregisterEvent, frame, event)
		end

		wipe(QN.units)
		QN.HideAll()
		QN.pending = false
	end

	return enabled
end

function QN.UpdateUnit(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if plate == nil or plate:IsForbidden() then
		QN.SetShownUnit(unit, false)

		return
	end

	local container = QN.containers[plate]
	if not QN.IsEnabled() or QN.Plain(UnitIsPlayer, unit) ~= false or QN.Plain(UnitIsDead, unit) then
		if container ~= nil then container:Hide() end
		QN.SetShownUnit(unit, false)

		return
	end

	local entries = {}
	QN.ReadLog()
	local seen = {}
	local tipMine = {}
	QN.FromTooltip(unit, entries, seen, tipMine)
	local npcID = QN.GetNpcID(unit)
	if npcID ~= nil then
		local name = QN.Plain(UnitName, unit)
		name = type(name) == "string" and not QN.IsSecret(name) and string.lower(name) or nil
		QN.FromData(npcID, name, entries, seen, tipMine)
		QN.FromStarters(npcID, entries, seen)
	end

	entries = QN.OrderEntries(entries)
	if #entries == 0 then
		if container ~= nil then container:Hide() end
		QN.SetShownUnit(unit, false)

		return
	end

	container = QN.GetContainer(plate)
	QN.Layout(container, plate, entries)
	container:Show()
	QN.SetShownUnit(unit, true)
end

function QN.HideUnit(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local container = plate and QN.containers[plate]
	if container ~= nil then container:Hide() end
	QN.SetShownUnit(unit, false)
end

function QN.UpdateAll()
	QN.pending = false
	if not QN.eventsActive then return end
	for unit in pairs(QN.units) do
		QN.UpdateUnit(unit)
	end
end

function QN.ScheduleUpdate()
	if QN.pending or not QN.eventsActive then return end
	QN.pending = true
	C_Timer.After(0.2, QN.UpdateAll)
end

function MapUtils:RefreshQuestNameplates()
	QN.logDirty = true
	if MapUtils.InvalidateQuestItemsLog then MapUtils:InvalidateQuestItemsLog() end
	if not QN.SyncEvents() then return end
	QN.ScheduleUpdate()
end

pcall(frame.RegisterEvent, frame, "PLAYER_LOGIN")
pcall(frame.RegisterEvent, frame, "ADDON_LOADED")

frame:SetScript(
	"OnEvent",
	MapUtils.ProfileEvent("questnameplates OnEvent", function(_, event, unit)
		if event == "PLAYER_LOGIN" then
			frame:UnregisterEvent("ADDON_LOADED")
			RefreshAddonOwners()
			if QN.SyncEvents() then QN.ScheduleUpdate() end
		elseif event == "ADDON_LOADED" then
			if unit == "DaylightUI_Nameplates" or unit == "Questie" then
				RefreshAddonOwners()
				QN.SyncEvents()
			end
		elseif event == "NAME_PLATE_UNIT_ADDED" then
			if QN.IsSecret(unit) then return end
			QN.units[unit] = true
			QN.UpdateUnit(unit)
		elseif event == "NAME_PLATE_UNIT_REMOVED" then
			if QN.IsSecret(unit) then return end
			QN.units[unit] = nil
			QN.HideUnit(unit)
		elseif event == "UNIT_HEALTH" then
			if not QN.IsSecret(unit) and QN.shownUnits[unit] and QN.Plain(UnitIsDead, unit) then QN.HideUnit(unit) end
		elseif event == "UNIT_QUEST_LOG_CHANGED" then
			if not QN.IsSecret(unit) and (unit == "player" or (type(unit) == "string" and string.find(unit, "^party%d"))) then MapUtils:RefreshQuestNameplates() end
		elseif event == "GET_ITEM_INFO_RECEIVED" then
			if QN.pendingItems ~= nil and not QN.IsSecret(unit) and QN.pendingItems[unit] then
				QN.pendingItems[unit] = nil
				QN.ScheduleUpdate()
			end
		elseif event == "PLAYER_ENTERING_WORLD" then
			QN.HideAll()
			QN.SeedUnits()
			MapUtils:RefreshQuestNameplates()
		else
			MapUtils:RefreshQuestNameplates()
		end
	end)
)

if MapUtils.ProfileTable ~= nil then MapUtils.ProfileTable("QN", QN) end
