local _, MapUtils = ...
if C_NamePlate == nil or C_NamePlate.GetNamePlateForUnit == nil or MapUtils.QUESTNPCS == nil then return end
local NPCS = MapUtils.QUESTNPCS
local KILL_ICON = "Interface\\Cursor\\Attack"
local LOOT_ICON = "Interface\\AddOns\\MapUtils\\media\\nameplate_quest_loot"
local QN = {
	["containers"] = setmetatable({}, {__mode = "k"}),
	["units"] = {},
	["log"] = {},
	["logIndex"] = {},
	["partyQuests"] = {},
	["objectiveTypes"] = {},
	["logDirty"] = true,
	["pending"] = false
}

function QN.IsSecret(value)
	return MapUtils.IsSecret ~= nil and MapUtils:IsSecret(value)
end

function QN.Plain(func, unit)
	local ok, value = pcall(func, unit)
	if not ok or QN.IsSecret(value) then return nil end

	return value
end

function QN.IsEnabled()
	return MapUtils:IsModuleEnabled("QUESTS") and MapUtils:GetConfig("QUESTNAMEPLATES", true) == true
end

function QN.Clean(text)
	if type(text) ~= "string" or QN.IsSecret(text) then return nil end
	local cleaned = string.gsub(text, "：", ":")
	cleaned = string.gsub(cleaned, "^%s*%-%s*", "")
	cleaned = string.gsub(cleaned, "%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	cleaned = string.gsub(cleaned, "^%s*%d+%s*/%s*%d+%s*", "")
	cleaned = string.match(cleaned, "^%s*(.-)%s*$") or ""
	if cleaned == "" then return nil end

	return string.lower(cleaned)
end

function QN.AddObjective(list, text, objType, finished)
	local key = QN.Clean(text)
	if key == nil then return end
	tinsert(list, {
		["key"] = key,
		["type"] = objType,
		["finished"] = finished
	})

	if objType ~= nil then QN.objectiveTypes[key] = objType end
end

function QN.ReadObjectives(questID, logIndex)
	local list = {}
	if C_QuestLog and C_QuestLog.GetQuestObjectives then
		local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
		if ok and type(objectives) == "table" then
			for _, obj in ipairs(objectives) do
				if type(obj) == "table" then QN.AddObjective(list, obj.text, obj.type, obj.finished == true) end
			end

			return list
		end
	end

	if logIndex and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
		for i = 1, GetNumQuestLeaderBoards(logIndex) or 0 do
			local text, objType, finished = GetQuestLogLeaderBoard(i, logIndex)
			QN.AddObjective(list, text, objType, finished == true or finished == 1)
		end
	end

	return list
end

function QN.ReadLog()
	if not QN.logDirty then return end
	QN.logDirty = false
	wipe(QN.log)
	wipe(QN.logIndex)
	wipe(QN.partyQuests)
	wipe(QN.objectiveTypes)
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for index = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
			local info = C_QuestLog.GetInfo(index)
			if info and not info.isHeader and info.questID then
				QN.log[info.questID] = QN.ReadObjectives(info.questID, index)
				QN.logIndex[info.questID] = index
			end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for index = 1, GetNumQuestLogEntries() or 0 do
			local _, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(index)
			if not isHeader and questID then
				QN.log[questID] = QN.ReadObjectives(questID, index)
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

function QN.Need(objectives, questID, objType, name)
	if objectives and QN.IsOpen(objectives, objType, name) then return 2 end
	if not MapUtils:IsForever() and QN.IsPartyOnQuest(questID) then return 1 end

	return 0
end

function QN.GetItemName(itemID)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
	if name == nil and GetItemInfo then name = GetItemInfo(itemID) end
	if type(name) ~= "string" or QN.IsSecret(name) then return nil end

	return string.lower(name)
end

function QN.IsOpen(objectives, objType, name)
	local matched, open = false, false
	for _, obj in ipairs(objectives) do
		if obj.type == objType then
			if name ~= nil and string.find(obj.key, name, 1, true) then
				matched = true
				if not obj.finished then return true end
			elseif not obj.finished then
				open = true
			end
		end
	end

	return not matched and open
end

function QN.FromData(npcID, unitName)
	local row = NPCS[npcID]
	if row == nil then return 0, 0 end
	local kill, loot = 0, 0
	for _, questID in ipairs(row[1] or {}) do
		kill = math.max(kill, QN.Need(QN.log[questID], questID, "monster", unitName))
		if kill == 2 then break end
	end

	local drops = row[2]
	if drops then
		for i = 1, #drops, 2 do
			loot = math.max(loot, QN.Need(QN.log[drops[i]], drops[i], "item", QN.GetItemName(drops[i + 1])))
			if loot == 2 then break end
		end
	end

	return kill, loot
end

function QN.FromTooltip(unit)
	if not MapUtils:IsForever() or C_TooltipInfo == nil or C_TooltipInfo.GetUnit == nil then return 0, 0 end
	local types = Enum and Enum.TooltipDataLineType
	if types == nil or types.QuestObjective == nil then return 0, 0 end
	local ok, data = pcall(C_TooltipInfo.GetUnit, unit)
	if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return 0, 0 end
	local me = QN.Plain(UnitName, "player")
	local mine = true
	local kill, loot = 0, 0
	for _, line in ipairs(data.lines) do
		local kind, text = line.type, line.leftText
		if not QN.IsSecret(kind) and not QN.IsSecret(text) and type(text) == "string" then
			if kind == types.QuestTitle then
				mine = true
			elseif kind == types.QuestPlayer then
				mine = me ~= nil and text == me
			elseif kind == types.QuestObjective then
				local have, need = string.match(text, "(%d+)%s*/%s*(%d+)")
				local percent = string.match(text, "(%d+)%%")
				if have and tonumber(have) < tonumber(need) or percent and percent ~= "100" then
					local level = mine and 2 or 1
					if QN.objectiveTypes[QN.Clean(text) or ""] == "item" then
						loot = math.max(loot, level)
					else
						kill = math.max(kill, level)
					end
				end
			end
		end
	end

	return kill, loot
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
	container.kill = container:CreateTexture(nil, "OVERLAY")
	container.kill:SetTexture(KILL_ICON)
	container.loot = container:CreateTexture(nil, "OVERLAY")
	container.loot:SetTexture(LOOT_ICON)
	QN.containers[plate] = container

	return container
end

function QN.GetAnchor(plate)
	local unitFrame = plate.UnitFrame
	if unitFrame ~= nil and not unitFrame:IsForbidden() then return unitFrame.healthBar or unitFrame.HealthBarsContainer or unitFrame end

	return plate
end

function QN.Layout(container, plate, kill, loot)
	local size = MapUtils:GetConfig("QUESTNAMEPLATESIZE", 18)
	local side = MapUtils:GetConfig("QUESTNAMEPLATEANCHOR", "LEFT")
	local offsetX = MapUtils:GetConfig("QUESTNAMEPLATEX", -25)
	local offsetY = MapUtils:GetConfig("QUESTNAMEPLATEY", 0)
	local shown = {}
	if kill > 0 then tinsert(shown, container.kill) end
	if loot > 0 then tinsert(shown, container.loot) end
	container.kill:SetShown(kill > 0)
	container.loot:SetShown(loot > 0)
	container.kill:SetAlpha(kill == 2 and 1 or 0.5)
	container.loot:SetAlpha(loot == 2 and 1 or 0.5)
	container:SetSize(size * #shown + 2 * (#shown - 1), size)
	for index, texture in ipairs(shown) do
		texture:SetSize(size, size)
		texture:ClearAllPoints()
		texture:SetPoint("LEFT", container, "LEFT", (index - 1) * (size + 2), 0)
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

function QN.UpdateUnit(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if plate == nil or plate:IsForbidden() then return end
	local kill, loot = 0, 0
	if QN.IsEnabled() and QN.Plain(UnitIsPlayer, unit) == false and not QN.Plain(UnitIsDead, unit) then
		QN.ReadLog()
		local npcID = QN.GetNpcID(unit)
		if npcID ~= nil then
			local name = QN.Plain(UnitName, unit)
			name = type(name) == "string" and not QN.IsSecret(name) and string.lower(name) or nil
			kill, loot = QN.FromData(npcID, name)
		end

		local tipKill, tipLoot = QN.FromTooltip(unit)
		kill, loot = math.max(kill, tipKill), math.max(loot, tipLoot)
	end

	local container = QN.containers[plate]
	if kill == 0 and loot == 0 then
		if container ~= nil then container:Hide() end

		return
	end

	container = QN.GetContainer(plate)
	QN.Layout(container, plate, kill, loot)
	container:Show()
end

function QN.HideUnit(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local container = plate and QN.containers[plate]
	if container ~= nil then container:Hide() end
end

function QN.UpdateAll()
	QN.pending = false
	for unit in pairs(QN.units) do
		QN.UpdateUnit(unit)
	end
end

function QN.ScheduleUpdate()
	if QN.pending then return end
	QN.pending = true
	C_Timer.After(0.2, QN.UpdateAll)
end

function MapUtils:RefreshQuestNameplates()
	QN.logDirty = true
	QN.ScheduleUpdate()
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "UNIT_HEALTH", "GROUP_ROSTER_UPDATE"}) do
	pcall(frame.RegisterEvent, frame, event)
end

frame:SetScript(
	"OnEvent",
	function(_, event, unit)
		if event == "NAME_PLATE_UNIT_ADDED" then
			QN.units[unit] = true
			QN.UpdateUnit(unit)
		elseif event == "NAME_PLATE_UNIT_REMOVED" then
			QN.units[unit] = nil
			QN.HideUnit(unit)
		elseif event == "UNIT_HEALTH" then
			if QN.units[unit] and QN.Plain(UnitIsDead, unit) then QN.HideUnit(unit) end
		elseif event == "UNIT_QUEST_LOG_CHANGED" then
			if unit == "player" or type(unit) == "string" and string.find(unit, "^party%d") then MapUtils:RefreshQuestNameplates() end
		elseif event == "GET_ITEM_INFO_RECEIVED" then
			QN.ScheduleUpdate()
		else
			MapUtils:RefreshQuestNameplates()
		end
	end
)

if MapUtils.ProfileTable ~= nil then MapUtils.ProfileTable("QN", QN) end
