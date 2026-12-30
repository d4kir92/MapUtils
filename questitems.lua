local _, MapUtils = ...
if GameTooltip == nil then return end
MapUtils.HasQuestItemTooltip = true

local QUEST_ITEM_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local REPEATABLE_COLOR = "|cff3399ff"
local ACTIVE_COLOR = "|cffffd100"
local READY_COLOR = "|cff40ff40"
local COMPLETED_COLOR = "|cff999999"
local INACTIVE_COLOR = "|cffff6b6b"
local MUTED_TITLE_COLOR = "|cffb0b0b0"
local MAX_INACTIVE = 3

local QI = {
	["dirty"] = true,
	["active"] = {},
	["specialItems"] = {},
	["byItemName"] = {},
	["byQuest"] = {},
	["stamped"] = setmetatable({}, {__mode = "k"})
}

function QI.IsSecret(value)
	return MapUtils.IsSecret ~= nil and MapUtils:IsSecret(value)
end

function QI.HasBit(mask, bit)
	return math.floor(mask / 2 ^ (bit - 1)) % 2 == 1
end

function QI.AllDone(list)
	for _, questID in ipairs(list) do
		if not QI.IsQuestDone(questID) then return false end
	end

	return true
end

function QI.AnyDone(list)
	for _, questID in ipairs(list) do
		if QI.IsQuestDone(questID) then return true end
	end

	return false
end

function QI.AnyTaken(list)
	for _, questID in ipairs(list) do
		if QI.active[questID] ~= nil or QI.IsQuestDone(questID) then return true end
	end

	return false
end

function QI.KnowsSpell(spellID)
	if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
	if IsSpellKnown and IsSpellKnown(spellID) then return true end

	return false
end

function QI.NpcIDFromGUID(guid)
	if type(guid) ~= "string" or QI.IsSecret(guid) then return nil end
	local unitType, _, _, _, _, npcID = strsplit("-", guid)
	if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

	return tonumber(npcID)
end

function QI.CanAccessTable(tbl)
	if type(tbl) ~= "table" or QI.IsSecret(tbl) then return false end
	if canaccesstable ~= nil then return canaccesstable(tbl) == true end
	if issecrettable ~= nil then
		local ok, secret = pcall(issecrettable, tbl)
		if ok and secret == true then return false end
	end

	return true
end

function QI.GetUnitNpcID(tooltip, data)
	if QI.CanAccessTable(data) then
		local npcID = QI.NpcIDFromGUID(data.guid)
		if npcID ~= nil then return npcID end
	end

	if tooltip.GetUnit then
		local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
		if ok and type(unit) == "string" and not QI.IsSecret(unit) and UnitGUID then
			local okGuid, guid = pcall(UnitGUID, unit)
			if okGuid then return QI.NpcIDFromGUID(guid) end
		end
	end

	return nil
end

function QI.GetGiverItemName(itemID)
	local cache = QI.giverItemNames
	if cache == nil then
		cache = {}
		local givers = MapUtils.QUESTGIVERS
		if type(givers) == "table" then
			for _, rows in pairs(givers) do
				for _, row in ipairs(rows) do
					local ref = row[11]
					if type(ref) == "number" and ref < 0 and type(row[1]) == "string" and row[1] ~= "" then cache[-ref] = row[1] end
				end
			end
		end

		QI.giverItemNames = cache
	end

	return cache[itemID]
end

function QI.GetItemName(itemID)
	if C_Item and C_Item.GetItemNameByID then
		local name = C_Item.GetItemNameByID(itemID)
		if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then return name end
	end

	if C_Item and C_Item.GetItemInfo then
		local name = C_Item.GetItemInfo(itemID)
		if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then return name end
	elseif GetItemInfo then
		local name = GetItemInfo(itemID)
		if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then return name end
	end

	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
	local fallback = QI.GetGiverItemName(itemID)
	if fallback ~= nil then return fallback end

	return "#" .. tostring(itemID)
end

function QI.GetItemIcon(itemID)
	if C_Item and C_Item.GetItemIconByID then
		local icon = C_Item.GetItemIconByID(itemID)
		if icon and not QI.IsSecret(icon) then return icon end
	elseif GetItemIcon then
		local icon = GetItemIcon(itemID)
		if icon and not QI.IsSecret(icon) then return icon end
	end

	return nil
end

function QI.GetStanding(factionID)
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local data = C_Reputation.GetFactionDataByID(factionID)
		if data and data.name and type(data.currentStanding) == "number" and not QI.IsSecret(data.currentStanding) then return data.currentStanding end

		return nil
	end

	if GetFactionInfoByID then
		local name, _, _, _, _, barValue = GetFactionInfoByID(factionID)
		if name and type(barValue) == "number" and not QI.IsSecret(barValue) then return barValue end
	end

	return nil
end

function QI.CanStartQuest(questID, quest, playerSide, playerRace, playerClass, playerLevel)
	if MapUtils.IsQuestIgnored ~= nil and MapUtils:IsQuestIgnored(questID) then return false end
	if QI.active[questID] ~= nil or QI.IsQuestDone(questID) then return false end
	if quest == nil then return true end
	if quest[6] and playerLevel and playerLevel > quest[6] then return false end
	if playerSide > 0 and quest[4] and quest[4] ~= playerSide then return false end
	if quest[7] and playerRace and not QI.HasBit(quest[7], playerRace) then return false end
	if quest[8] and playerClass and not QI.HasBit(quest[8], playerClass) then return false end
	if quest[9] and not QI.AllDone(quest[9]) then return false end
	if quest[10] and not QI.AnyDone(quest[10]) then return false end
	if quest[11] and QI.AnyTaken(quest[11]) then return false end
	if quest[12] and (QI.active[quest[12]] ~= nil or QI.IsQuestDone(quest[12])) then return false end
	if quest[14] and MapUtils:GetConfig("QUESTGIVERHIDEREPUTATION", true) == true then
		local standing = QI.GetStanding(quest[14][1])
		local isInst = MapUtils.GetQuestInstanceKind ~= nil and MapUtils:GetQuestInstanceKind(questID, quest, true) ~= nil
		if not isInst and (standing == nil or standing < quest[14][2]) then return false end
	end

	if quest[15] and (QI.GetStanding(quest[15][1]) or -math.huge) >= quest[15][2] then return false end
	if quest[16] and QI.KnowsSpell(math.abs(quest[16])) ~= (quest[16] > 0) then return false end
	if quest[17] and QI.active[quest[17]] == nil then return false end
	if quest[27] and QI.IsQuestDone(quest[27]) then return false end

	return true
end

function QI.CollectUnitStarters(npcID)
	local npcs = MapUtils.QUESTNPCS
	local row = npcs and npcs[npcID]
	local raw = row and row[3]
	if raw == nil or #raw == 0 then return nil end
	QI.EnsureLog()
	local infoTable = MapUtils.QUESTINFO
	local playerSide = QI.GetPlayerSide()
	local playerRace = UnitRace and select(3, UnitRace("player")) or nil
	local playerClass = UnitClass and select(3, UnitClass("player")) or nil
	local playerLevel = UnitLevel and UnitLevel("player") or nil
	local items, byItem = {}, {}
	for i = 1, #raw, 2 do
		local questID, itemID = raw[i], raw[i + 1]
		if type(questID) == "number" and type(itemID) == "number" then
			local quest = infoTable and infoTable[questID]
			if QI.CanStartQuest(questID, quest, playerSide, playerRace, playerClass, playerLevel) then
				local group = byItem[itemID]
				if group == nil then
					group = {
						["itemID"] = itemID,
						["quests"] = {},
						["seen"] = {}
					}
					byItem[itemID] = group
					tinsert(items, group)
				end

				if not group.seen[questID] then
					group.seen[questID] = true
					local level = quest and quest[1]
					if type(level) ~= "number" or level <= 0 then level = nil end
					local title, loaded = QI.GetQuestTitle(questID, nil, quest)
					tinsert(group.quests, {
						["questID"] = questID,
						["quest"] = quest,
						["title"] = title,
						["loaded"] = loaded,
						["level"] = level
					})
				end
			end
		end
	end

	if #items == 0 then return nil end

	return items
end

function MapUtils:InvalidateQuestItemsLog()
	QI.dirty = true
end

function MapUtils:GetUnitQuestStarters(npcID)
	if type(npcID) ~= "number" then return nil end

	return QI.CollectUnitStarters(npcID)
end

function QI.ItemIDFromLink(link)
	if type(link) ~= "string" or QI.IsSecret(link) then return nil end
	local id = string.match(link, "item:(%d+)")

	return id and tonumber(id) or nil
end

function QI.CleanObjectiveName(text)
	local cleaned = string.gsub(text, "\239\188\154", ":")
	cleaned = string.gsub(cleaned, "%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	cleaned = string.gsub(cleaned, "^%s*%d+%s*/%s*%d+%s*", "")
	cleaned = string.gsub(cleaned, "%s*%(%s*%d+%s*/%s*%d+%s*%)%s*$", "")
	cleaned = string.match(cleaned, "^%s*(.-)%s*$") or ""
	if cleaned == "" then return nil end

	return string.lower(cleaned)
end

function QI.IndexObjective(questID, text, fulfilled, required, finished)
	local key = QI.CleanObjectiveName(text)
	local entry = {
		["questID"] = questID,
		["key"] = key,
		["lowerText"] = string.lower(text),
		["fulfilled"] = fulfilled,
		["required"] = required,
		["finished"] = finished
	}
	local qList = QI.byQuest[questID]
	if qList == nil then
		qList = {}
		QI.byQuest[questID] = qList
	end

	tinsert(qList, entry)
	if key ~= nil then
		local nList = QI.byItemName[key]
		if nList == nil then
			nList = {}
			QI.byItemName[key] = nList
		end

		tinsert(nList, entry)
	end
end

function QI.ParseObjectiveCounts(text, fulfilled, required)
	if fulfilled ~= nil and required ~= nil then return fulfilled, required end
	local a, b = string.match(text, "(%d+)%s*/%s*(%d+)")
	if a and b then return tonumber(a), tonumber(b) end

	return fulfilled, required
end

function QI.IndexQuestObjectives(questID, logIndex)
	if C_QuestLog and C_QuestLog.GetQuestObjectives then
		local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
		if ok and type(objectives) == "table" then
			for _, obj in ipairs(objectives) do
				if type(obj) == "table" and not QI.IsSecret(obj.type) and obj.type == "item" and type(obj.text) == "string" and not QI.IsSecret(obj.text) then
					local fulfilled = type(obj.numFulfilled) == "number" and not QI.IsSecret(obj.numFulfilled) and obj.numFulfilled or nil
					local required = type(obj.numRequired) == "number" and not QI.IsSecret(obj.numRequired) and obj.numRequired or nil
					fulfilled, required = QI.ParseObjectiveCounts(obj.text, fulfilled, required)
					QI.IndexObjective(questID, obj.text, fulfilled, required, not QI.IsSecret(obj.finished) and obj.finished == true)
				end
			end

			return
		end
	end

	if logIndex and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
		local count = GetNumQuestLeaderBoards(logIndex) or 0
		for i = 1, count do
			local desc, objType, finished = GetQuestLogLeaderBoard(i, logIndex)
			if objType == "item" and type(desc) == "string" and not QI.IsSecret(desc) then
				local fulfilled, required = QI.ParseObjectiveCounts(desc, nil, nil)
				QI.IndexObjective(questID, desc, fulfilled, required, finished == true or finished == 1)
			end
		end
	end
end

function QI.IndexSpecialItem(questID, logIndex)
	if not logIndex or not GetQuestLogSpecialItemInfo then return end
	local link = GetQuestLogSpecialItemInfo(logIndex)
	local itemID = QI.ItemIDFromLink(link)
	if itemID == nil then return end
	local list = QI.specialItems[itemID]
	if list == nil then
		list = {}
		QI.specialItems[itemID] = list
	end

	tinsert(list, questID)
end

function QI.EnsureLog()
	if not QI.dirty then return end
	QI.dirty = false
	wipe(QI.active)
	wipe(QI.specialItems)
	wipe(QI.byItemName)
	wipe(QI.byQuest)
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for index = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
			local info = C_QuestLog.GetInfo(index)
			if info and not info.isHeader and info.questID and not QI.IsSecret(info.questID) then
				local questID = info.questID
				local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
				if done == nil then done = info.isComplete end
				local title = type(info.title) == "string" and not QI.IsSecret(info.title) and info.title or nil
				local level = type(info.level) == "number" and not QI.IsSecret(info.level) and info.level or nil
				QI.active[questID] = {
					["title"] = title,
					["level"] = level,
					["complete"] = not QI.IsSecret(done) and (done == true or done == 1)
				}
				QI.IndexQuestObjectives(questID, index)
				QI.IndexSpecialItem(questID, index)
			end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for index = 1, GetNumQuestLogEntries() or 0 do
			local title, level, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(index)
			if not isHeader and questID and not QI.IsSecret(questID) then
				QI.active[questID] = {
					["title"] = type(title) == "string" and not QI.IsSecret(title) and title or nil,
					["level"] = type(level) == "number" and not QI.IsSecret(level) and level or nil,
					["complete"] = not QI.IsSecret(isComplete) and (isComplete == 1 or isComplete == true)
				}
				QI.IndexQuestObjectives(questID, index)
				QI.IndexSpecialItem(questID, index)
			end
		end
	end
end

function QI.IsQuestDone(questID)
	if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then return C_QuestLog.IsQuestFlaggedCompleted(questID) == true end
	if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(questID) == true end

	return false
end

function QI.GetPlayerSide()
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	if QI.IsSecret(faction) then return 0 end
	if faction == "Alliance" then return 1 end
	if faction == "Horde" then return 2 end

	return 0
end

function QI.GetItemDetails(tooltip, data)
	local itemID, itemName = nil, nil
	if QI.CanAccessTable(data) and type(data.id) == "number" and not QI.IsSecret(data.id) then itemID = data.id end
	if tooltip.GetItem then
		local name, link = tooltip:GetItem()
		if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then itemName = name end
		if itemID == nil then itemID = QI.ItemIDFromLink(link) end
	end

	if itemID == nil then return nil, nil, nil end
	local classID = nil
	if C_Item and C_Item.GetItemInfoInstant then
		classID = select(6, C_Item.GetItemInfoInstant(itemID))
	elseif GetItemInfoInstant then
		classID = select(6, GetItemInfoInstant(itemID))
	end

	if itemName == nil then
		if C_Item and C_Item.GetItemNameByID then
			local name = C_Item.GetItemNameByID(itemID)
			if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then itemName = name end
		end

		if itemName == nil then
			local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID) or (GetItemInfo and GetItemInfo(itemID))
			if type(name) == "string" and not QI.IsSecret(name) and name ~= "" then itemName = name end
		end
	end

	return itemID, itemName, classID
end

function QI.ScanTooltipFlags(tooltip, data)
	local isQuestLine, isStartLine = false, false
	if QI.CanAccessTable(data) and QI.CanAccessTable(data.lines) then
		for _, entry in ipairs(data.lines) do
			local text = QI.CanAccessTable(entry) and entry.leftText or nil
			if type(text) == "string" and not QI.IsSecret(text) then
				if ITEM_BIND_QUEST and text == ITEM_BIND_QUEST then isQuestLine = true end
				if ITEM_STARTS_QUEST and text == ITEM_STARTS_QUEST then
					isQuestLine = true
					isStartLine = true
				end
			end
		end

		if isQuestLine or isStartLine then return isQuestLine, isStartLine end
	end

	local name = tooltip.GetName and tooltip:GetName()
	if type(name) ~= "string" then return false, false end
	local numLines = tooltip.NumLines and tooltip:NumLines() or 0
	for i = 2, numLines do
		local line = _G[name .. "TextLeft" .. i]
		local text = line and line.GetText and line:GetText()
		if type(text) == "string" and not QI.IsSecret(text) then
			if ITEM_BIND_QUEST and text == ITEM_BIND_QUEST then isQuestLine = true end
			if ITEM_STARTS_QUEST and text == ITEM_STARTS_QUEST then
				isQuestLine = true
				isStartLine = true
			end
		end
	end

	return isQuestLine, isStartLine
end

function QI.GetBagQuestInfo(tooltip, itemID)
	local owner = tooltip.GetOwner and tooltip:GetOwner()
	if owner == nil or (owner.IsForbidden and owner:IsForbidden()) then return false, nil end
	local bag = owner.GetBagID and owner:GetBagID()
	if bag == nil then
		local parent = owner.GetParent and owner:GetParent()
		if parent and parent.GetID then bag = parent:GetID() end
	end

	local slot = owner.GetID and owner:GetID()
	if type(bag) ~= "number" or type(slot) ~= "number" or bag < 0 or slot < 1 then return false, nil end
	local bagItemID = nil
	if C_Container and C_Container.GetContainerItemID then
		bagItemID = C_Container.GetContainerItemID(bag, slot)
	elseif GetContainerItemID then
		bagItemID = GetContainerItemID(bag, slot)
	end

	if QI.IsSecret(bagItemID) or bagItemID ~= itemID then return false, nil end
	if C_Container and C_Container.GetContainerItemQuestInfo then
		local info = C_Container.GetContainerItemQuestInfo(bag, slot)
		if QI.CanAccessTable(info) then
			local qid = not QI.IsSecret(info.questID) and type(info.questID) == "number" and info.questID > 0 and info.questID or nil
			local isQ = not QI.IsSecret(info.isQuestItem) and info.isQuestItem == true

			return isQ or qid ~= nil, qid
		end
	elseif GetContainerItemQuestInfo then
		local isQuest, questID = GetContainerItemQuestInfo(bag, slot)
		local qid = not QI.IsSecret(questID) and type(questID) == "number" and questID > 0 and questID or nil
		local isQ = not QI.IsSecret(isQuest) and (isQuest == true or isQuest == 1)

		return isQ or qid ~= nil, qid
	end

	return false, nil
end

function QI.FindObjectiveProgress(questID, lowerName)
	local list = QI.byQuest[questID]
	if list == nil or #list == 0 then return nil end
	if lowerName then
		for _, obj in ipairs(list) do
			if obj.key == lowerName then return obj end
		end

		for _, obj in ipairs(list) do
			if string.find(obj.lowerText, lowerName, 1, true) then return obj end
		end
	end

	if #list == 1 then return list[1] end

	return nil
end

function QI.GetQuestTitle(questID, activeInfo, quest)
	if activeInfo and activeInfo.title and activeInfo.title ~= "" then return activeInfo.title, true end
	local fallback = quest and type(quest[3]) == "string" and quest[3] ~= "" and quest[3] or tostring(questID)
	if MapUtils.GetLocalizedQuestTitle ~= nil then
		local title, loaded = MapUtils:GetLocalizedQuestTitle(questID, fallback)

		return title or fallback, loaded
	end

	local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	if type(title) == "string" and not QI.IsSecret(title) and title ~= "" then return title, true end

	return fallback, false
end

function QI.GetQuestColor(questID, quest, muted)
	if MapUtils.GetQuestPinKind and MapUtils.QUEST_KIND_COLORS then
		local kind = MapUtils:GetQuestPinKind(questID, quest, true)
		local color = MapUtils.QUEST_KIND_COLORS[kind]
		if color then return color end
	end

	if quest then
		local cat = quest[5]
		if cat == 2 or cat == 3 or (cat == 1 and quest[23] and math.floor(quest[23]) % 2 == 1) then return REPEATABLE_COLOR end
	end

	return muted and MUTED_TITLE_COLOR or ACTIVE_COLOR
end

function QI.AddCandidate(candidates, order, questID, startsQuest)
	if type(questID) ~= "number" or questID <= 0 then return end
	local existing = candidates[questID]
	if existing == nil then
		candidates[questID] = {
			["questID"] = questID,
			["starts"] = startsQuest == true
		}
		tinsert(order, questID)
	elseif startsQuest then
		existing.starts = true
	end
end

function QI.CollectEntries(itemID, itemName, isQuestItem, isStartItem, bagQuestID)
	QI.EnsureLog()
	local candidates, order = {}, {}
	local dbItems = MapUtils.QUESTITEMS
	local raw = dbItems and dbItems[itemID]
	if type(raw) == "number" then
		QI.AddCandidate(candidates, order, math.abs(raw), raw < 0)
	elseif type(raw) == "table" then
		for _, v in ipairs(raw) do
			if type(v) == "number" then QI.AddCandidate(candidates, order, math.abs(v), v < 0) end
		end
	end

	if bagQuestID then QI.AddCandidate(candidates, order, bagQuestID, true) end
	local special = QI.specialItems[itemID]
	if special then
		for _, qid in ipairs(special) do
			QI.AddCandidate(candidates, order, qid, false)
		end
	end

	local lowerName = itemName and string.lower(itemName) or nil
	if lowerName then
		local byName = QI.byItemName[lowerName]
		if byName then
			for _, obj in ipairs(byName) do
				QI.AddCandidate(candidates, order, obj.questID, false)
			end
		end
	end

	if #order == 0 then return nil end
	local infoTable = MapUtils.QUESTINFO
	local playerSide = QI.GetPlayerSide()
	local activeList, startsList, inactiveList = {}, {}, {}
	for _, questID in ipairs(order) do
		local cand = candidates[questID]
		local activeInfo = QI.active[questID]
		local isActive = activeInfo ~= nil
		local isDone = not isActive and QI.IsQuestDone(questID)
		local quest = infoTable and infoTable[questID]
		local side = quest and quest[4]
		local wrongSide = not isActive and not isDone and playerSide > 0 and side and side > 0 and side ~= playerSide
		if not wrongSide then
			local title, loaded = QI.GetQuestTitle(questID, activeInfo, quest)
			local level = (activeInfo and activeInfo.level) or (quest and quest[1])
			if type(level) ~= "number" or level <= 0 then level = nil end
			if isActive then
				local status, statusColor = nil, ACTIVE_COLOR
				if activeInfo.complete then
					status = MapUtils:Trans("LID_QUESTITEMREADY")
					statusColor = READY_COLOR
				else
					local prog = QI.FindObjectiveProgress(questID, lowerName)
					if prog and prog.fulfilled ~= nil and prog.required ~= nil and prog.required > 0 then
						status = prog.fulfilled .. "/" .. prog.required
						statusColor = prog.finished and READY_COLOR or ACTIVE_COLOR
					else
						status = MapUtils:Trans("LID_QUESTITEMACTIVE")
						statusColor = ACTIVE_COLOR
					end
				end

				tinsert(activeList, {
					["questID"] = questID,
					["quest"] = quest,
					["title"] = title,
					["loaded"] = loaded,
					["level"] = level,
					["status"] = status,
					["statusColor"] = statusColor,
					["muted"] = false
				})
			elseif isQuestItem or isStartItem then
				if not isDone and (cand.starts or (isStartItem and #order == 1)) then
					tinsert(startsList, {
						["questID"] = questID,
						["quest"] = quest,
						["title"] = title,
						["loaded"] = loaded,
						["level"] = level,
						["status"] = MapUtils:Trans("LID_QUESTITEMSTARTS"),
						["statusColor"] = ACTIVE_COLOR,
						["muted"] = false
					})
				elseif isDone then
					tinsert(inactiveList, {
						["questID"] = questID,
						["quest"] = quest,
						["title"] = title,
						["loaded"] = loaded,
						["level"] = level,
						["status"] = MapUtils:Trans("LID_QUESTITEMCOMPLETED"),
						["statusColor"] = COMPLETED_COLOR,
						["muted"] = true,
						["priority"] = 1
					})
				else
					tinsert(inactiveList, {
						["questID"] = questID,
						["quest"] = quest,
						["title"] = title,
						["loaded"] = loaded,
						["level"] = level,
						["status"] = MapUtils:Trans("LID_QUESTITEMNOTINLOG"),
						["statusColor"] = INACTIVE_COLOR,
						["muted"] = true,
						["priority"] = 2
					})
				end
			end
		end
	end

	if #activeList > 0 or #startsList > 0 then
		local out = {}
		for _, entry in ipairs(activeList) do
			tinsert(out, entry)
		end

		for _, entry in ipairs(startsList) do
			tinsert(out, entry)
		end

		return out, 0
	end

	if not (isQuestItem or isStartItem) or #inactiveList == 0 then return nil, 0 end
	table.sort(inactiveList, function(a, b)
		if a.priority ~= b.priority then return a.priority < b.priority end

		return a.questID < b.questID
	end)
	local out = {}
	local limit = math.min(#inactiveList, MAX_INACTIVE)
	for i = 1, limit do
		tinsert(out, inactiveList[i])
	end

	return out, #inactiveList - limit
end

function QI.OnTooltipSetItem(tooltip, data)
	if tooltip == nil or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
	if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
	if (MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("QUESTS")) or not MapUtils:GetConfig("QUESTITEMTOOLTIP", true) then return end
	if QI.stamped[tooltip] then return end
	local itemID, itemName, classID = QI.GetItemDetails(tooltip, data)
	if itemID == nil then return end
	local isQuestLine, isStartLine = QI.ScanTooltipFlags(tooltip, data)
	local bagQuestItem, bagQuestID = false, nil
	if tooltip == GameTooltip then bagQuestItem, bagQuestID = QI.GetBagQuestInfo(tooltip, itemID) end
	local isQuestItem = classID == QUEST_ITEM_CLASS or isQuestLine or bagQuestItem
	local isStartItem = isStartLine or bagQuestID ~= nil
	local entries, overflow = QI.CollectEntries(itemID, itemName, isQuestItem, isStartItem, bagQuestID)
	if entries == nil or #entries == 0 then return end
	QI.stamped[tooltip] = true
	local icon = MapUtils.GetAddonIcon and MapUtils:GetAddonIcon()
	local prefix = icon and ("|T" .. icon .. ":14:14:0:0|t ") or ""
	for _, entry in ipairs(entries) do
		local formatted
		if MapUtils.FormatQuestTitle ~= nil then
			formatted = MapUtils:FormatQuestTitle(entry.questID, entry.title, entry.level, entry.quest, entry.muted) .. MapUtils:FormatQuestGroupSuffix(entry.questID, entry.quest, entry.muted)
		else
			local color = QI.GetQuestColor(entry.questID, entry.quest, entry.muted)
			local levelText = entry.level and ("[" .. entry.level .. "] ") or ""
			formatted = color .. levelText .. entry.title .. "|r"
		end

		local left = prefix .. formatted
		local right = entry.statusColor .. entry.status .. "|r"
		tooltip:AddDoubleLine(left, right)
		if not entry.loaded and MapUtils.WatchQuestTitleLine ~= nil then
			local lineIndex = tooltip:NumLines()
			local qid, questData, linePrefix, lineLevel, lineMuted = entry.questID, entry.quest, prefix, entry.level, entry.muted
			MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function()
				local updatedTitle = QI.GetQuestTitle(qid, nil, questData)
				if MapUtils.FormatQuestTitle ~= nil then return linePrefix .. MapUtils:FormatQuestTitle(qid, updatedTitle, lineLevel, questData, lineMuted) .. MapUtils:FormatQuestGroupSuffix(qid, questData, lineMuted) end

				return linePrefix .. QI.GetQuestColor(qid, questData, lineMuted) .. (lineLevel and ("[" .. lineLevel .. "] ") or "") .. updatedTitle .. "|r"
			end)
		end
	end

	if overflow > 0 then tooltip:AddLine(prefix .. MUTED_TITLE_COLOR .. "+" .. overflow .. "|r") end
end

function QI.OnTooltipSetUnit(tooltip, data)
	if tooltip == nil or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
	if tooltip ~= GameTooltip then return end
	if (MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("QUESTS")) or not MapUtils:GetConfig("QUESTITEMTOOLTIP", true) then return end
	if QI.stamped[tooltip] then return end
	local npcID = QI.GetUnitNpcID(tooltip, data)
	if npcID == nil then return end
	local items = QI.CollectUnitStarters(npcID)
	if items == nil or #items == 0 then return end
	QI.stamped[tooltip] = true
	local icon = MapUtils.GetAddonIcon and MapUtils:GetAddonIcon()
	local prefix = icon and ("|T" .. icon .. ":14:14:0:0|t ") or ""
	local startsLabel = ACTIVE_COLOR .. MapUtils:Trans("LID_QUESTITEMSTARTS") .. "|r"
	for _, group in ipairs(items) do
		local itemIcon = QI.GetItemIcon(group.itemID)
		local itemIconText = itemIcon and ("|T" .. itemIcon .. ":14:14:0:0|t ") or ""
		local itemText = itemIconText .. "|cffffffff" .. QI.GetItemName(group.itemID) .. "|r"
		local left = prefix .. format(MapUtils:Trans("LID_QUESTITEMDROPS"), itemText)
		tooltip:AddDoubleLine(left, startsLabel, 0.7, 0.7, 0.7)
		for _, entry in ipairs(group.quests) do
			local formatted
			if MapUtils.FormatQuestTitle ~= nil then
				formatted = MapUtils:FormatQuestTitle(entry.questID, entry.title, entry.level, entry.quest, false) .. MapUtils:FormatQuestGroupSuffix(entry.questID, entry.quest, false)
			else
				local color = QI.GetQuestColor(entry.questID, entry.quest, false)
				local levelText = entry.level and ("[" .. entry.level .. "] ") or ""
				formatted = color .. levelText .. entry.title .. "|r"
			end

			tooltip:AddLine("   " .. formatted)
			if not entry.loaded and MapUtils.WatchQuestTitleLine ~= nil then
				local lineIndex = tooltip:NumLines()
				local qid, questData, lineLevel = entry.questID, entry.quest, entry.level
				MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function()
					local updatedTitle = QI.GetQuestTitle(qid, nil, questData)
					if MapUtils.FormatQuestTitle ~= nil then return "   " .. MapUtils:FormatQuestTitle(qid, updatedTitle, lineLevel, questData, false) .. MapUtils:FormatQuestGroupSuffix(qid, questData, false) end

					return "   " .. QI.GetQuestColor(qid, questData, false) .. (lineLevel and ("[" .. lineLevel .. "] ") or "") .. updatedTitle .. "|r"
				end)
			end
		end
	end
end

function QI.ClearStamp(tooltip)
	QI.stamped[tooltip] = nil
end

function QI.AddQuestItemMap(map, itemID, raw)
	if type(raw) == "number" then
		local qid = math.abs(raw)
		map[qid] = map[qid] or {}
		tinsert(map[qid], itemID)
		return
	end

	if type(raw) ~= "table" then return end
	for _, v in ipairs(raw) do
		if type(v) == "number" then
			local qid = math.abs(v)
			map[qid] = map[qid] or {}
			tinsert(map[qid], itemID)
		end
	end
end

function QI.GetItemsForQuests(questSet)
	local out = {}
	if type(questSet) ~= "table" then return out end
	local map = QI.questToItems
	if map == nil then
		map = {}
		local dbItems = MapUtils.QUESTITEMS
		if type(dbItems) == "table" then
			for itemID, raw in pairs(dbItems) do
				QI.AddQuestItemMap(map, itemID, raw)
			end
		end
		QI.questToItems = map
	end

	for questID in pairs(questSet) do
		local list = map[questID]
		if list ~= nil then
			for _, itemID in ipairs(list) do
				tinsert(out, {itemID, questID})
			end
		end
	end

	return out
end

function QI.RegisterCompendiumProvider()
	local api = _G["AzerothCompendiumAPI"]
	if type(api) == "table" and type(api.RegisterQuestItemProvider) == "function" then
		api.RegisterQuestItemProvider("MapUtils", QI.GetItemsForQuests)
	end
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "UNIT_QUEST_LOG_CHANGED", "BAG_UPDATE_DELAYED"}) do
	if MapUtils.RegisterEvent then
		MapUtils:RegisterEvent(eventFrame, event)
	else
		pcall(eventFrame.RegisterEvent, eventFrame, event)
	end
end

eventFrame:SetScript("OnEvent", MapUtils.ProfileEvent("questitems OnEvent", function(_, event)
	QI.dirty = true
	if event == "PLAYER_ENTERING_WORLD" then QI.RegisterCompendiumProvider() end
end))

QI.RegisterCompendiumProvider()

for _, tip in ipairs({GameTooltip, ItemRefTooltip}) do
	if tip then
		if tip:HasScript("OnTooltipCleared") then tip:HookScript("OnTooltipCleared", QI.ClearStamp) end
		if tip:HasScript("OnHide") then tip:HookScript("OnHide", QI.ClearStamp) end
	end
end

if ItemRefTooltip and GameTooltip and ItemRefTooltip:HasScript("OnTooltipSetItem") and GameTooltip:HasScript("OnTooltipSetItem") then
	ItemRefTooltip:HookScript("OnTooltipSetItem", function(tooltip) QI.OnTooltipSetItem(tooltip) end)
	GameTooltip:HookScript("OnTooltipSetItem", function(tooltip) QI.OnTooltipSetItem(tooltip) end)
elseif TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, QI.OnTooltipSetItem)
end

if GameTooltip and GameTooltip:HasScript("OnTooltipSetUnit") then
	GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip) QI.OnTooltipSetUnit(tooltip) end)
elseif TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, QI.OnTooltipSetUnit)
end
