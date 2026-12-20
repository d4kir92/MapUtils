local _, MapUtils = ...
if WorldMapFrame == nil or C_Map == nil or MapUtils.QUESTGIVERS == nil or MapUtils.QUESTINFO == nil then return end
local GIVERS = MapUtils.QUESTGIVERS
local INFO = MapUtils.QUESTINFO
local QG = {
	["cacheReasons"] = {}
}

function QG.CountCacheReason(reason)
	local counter = QG.cacheReasons[reason]
	if counter == nil then
		counter = MapUtils.Profile("Quest cache rebuild: " .. reason, function() end)
		QG.cacheReasons[reason] = counter
	end

	counter()
end

local ICON_ATLAS = "QuestNormal"
local ICON_FILE = "Interface\\GossipFrame\\AvailableQuestIcon"
local REPEATABLE_ATLAS = "UI-QuestPoiRecurring-QuestBang"
local REPEATABLE_FILE = "Interface\\GossipFrame\\DailyQuestIcon"
local REPEATABLE_COLOR = "|cff3399ff"
local TURNIN_ATLAS = "QuestTurnin"
local TURNIN_FILE = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_SIZE = 18
local CIRCLE_NORMAL = "UI-QuestPoi-QuestNumber"
local CIRCLE_PUSHED = "UI-QuestPoi-QuestNumber-Pressed"
local CIRCLE_TRACKED = "UI-QuestPoi-QuestNumber-SuperTracked"
local CIRCLE_TRACKED_PUSHED = "UI-QuestPoi-QuestNumber-Pressed-SuperTracked"
local CIRCLE_HIGHLIGHT = "UI-QuestPoi-InnerGlow"
local CIRCLE_SCALE = 1.4
local ICON_SCALE = 0.8
local WAYPOINT_TOLERANCE = 0.001
local WAYPOINT_TEMPLATE = "WaypointLocationPinTemplate"
local PIN_LEVEL = 2500
local TOOLTIP_GIVERS = 8
local COLLECT_DELAY = 0.5
local CATEGORY_KEYS = {"QUESTGIVEREVENT", "QUESTGIVERDAILY", "QUESTGIVERREP"}
local CATEGORY_TAGS = {"LID_QUESTTAGEVENT", "LID_QUESTTAGDAILY", "LID_QUESTTAGREP"}
local INSTANCE_TAGS = {"LID_QUESTTAGDUNGEON", "LID_QUESTTAGRAID"}
local PREQUEST_TAGS = {"LID_QUESTPREQUESTDUNGEON", "LID_QUESTPREQUESTRAID"}
local PREQUEST_RING_COLORS = {
	[1] = {0, 1, 0.91},
	[2] = {0.3, 0.85, 0.21}
}
local SKILL_SPELLS = {
	[129] = 3273,
	[164] = 2018,
	[165] = 2108,
	[171] = 2259,
	[182] = 2366,
	[185] = 2550,
	[186] = 2575,
	[197] = 3908,
	[202] = 4036,
	[333] = 7411,
	[356] = 7620,
	[393] = 8613,
	[755] = 25229,
	[773] = 45357,
}

local updater = CreateFrame("Frame", nil, WorldMapFrame)
local pins = {}
if MapUtils.CanvasPinLists ~= nil then tinsert(MapUtils.CanvasPinLists, pins) end
if MapUtils.RegisterRenderLayer ~= nil then MapUtils:RegisterRenderLayer("Quest givers", function() return pins end) end
local spots = {}
local clusters = {}
local sources = {}
local cells = {}
local inLog = {}
local complete = {}
local nativeQuests = {current = {}, pending = {}}
local skills = {}
local player = {}
local enabledCategories = {}
local dirty = true
local layoutKey = nil
local lastMapID = nil
local lastCollect = 0
local elapsedTime = 0
function QG.IsAddOnLoaded(name)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) == true end
	if IsAddOnLoaded then return IsAddOnLoaded(name) == true end

	return false
end

function QG.GetQuestieProfile()
	if not QG.IsAddOnLoaded("Questie") then return nil end
	local questie = _G.Questie
	if type(questie) ~= "table" or type(questie.db) ~= "table" or type(questie.db.profile) ~= "table" then return false end

	return questie.db.profile
end

function QG.GetQuestieMask(profile)
	if profile == nil then return -1 end
	if profile == false then return -2 end
	local mask = 0
	if profile.enabled ~= false then mask = mask + 1 end
	if profile.enableMapIcons ~= false then mask = mask + 2 end
	if profile.enableTurnins ~= false then mask = mask + 4 end
	if profile.showAvailableQuests ~= false then mask = mask + 8 end
	if profile.enableAvailable ~= false then mask = mask + 16 end
	if profile.showRepeatableQuests ~= false then mask = mask + 32 end
	if profile.showEventQuests ~= false then mask = mask + 64 end
	if profile.showDungeonQuests ~= false then mask = mask + 128 end
	if profile.showRaidQuests ~= false then mask = mask + 256 end
	if profile.showPvPQuests ~= false then mask = mask + 512 end

	return mask
end

function QG.QuestieShowsMap(profile)
	return profile.enabled ~= false and profile.enableMapIcons ~= false
end

function QG.QuestieShowsTurnIns(profile)
	if profile == nil then return false end
	if profile == false then return true end

	return QG.QuestieShowsMap(profile) and profile.enableTurnins ~= false
end

function QG.QuestieShowsAllStarts(profile)
	if profile == nil then return false end
	if profile == false then return true end
	if not QG.QuestieShowsMap(profile) or profile.showAvailableQuests == false then return false end

	return profile.enableAvailable ~= false and profile.showRepeatableQuests ~= false and profile.showEventQuests ~= false and profile.showDungeonQuests ~= false and profile.showRaidQuests ~= false and profile.showPvPQuests ~= false
end

function QG.QuestieShowsStart(profile, questID, quest)
	if profile == nil then return false end
	if profile == false then return true end
	if not QG.QuestieShowsMap(profile) or profile.showAvailableQuests == false then return false end
	local repeatable = QG.IsRepeatable(questID, quest)
	local event = quest[5] == 1
	local instanceKind = MapUtils:GetQuestInstanceKind(questID, quest, true)
	local dungeon = instanceKind == 1
	local raid = instanceKind == 2
	local pvp = QG.IsPvP(questID, quest)
	local normal = not (repeatable or event or dungeon or raid or pvp)
	if (normal and profile.enableAvailable == false) or (repeatable and profile.showRepeatableQuests == false) or (event and profile.showEventQuests == false) or (dungeon and profile.showDungeonQuests == false) or (raid and profile.showRaidQuests == false) or (pvp and profile.showPvPQuests == false) then return false end

	return true
end

function QG.IsDone(questID)
	if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then return C_QuestLog.IsQuestFlaggedCompleted(questID) == true end
	if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(questID) == true end

	return false
end

function QG.HasBit(mask, bit)
	return math.floor(mask / 2 ^ (bit - 1)) % 2 == 1
end

function QG.SpellName(spellID)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
	if GetSpellInfo then return (GetSpellInfo(spellID)) end

	return nil
end

function QG.KnowsSpell(spellID)
	if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
	if IsSpellKnown and IsSpellKnown(spellID) then return true end

	return false
end

QG.STANDING_LABELS = {"Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted"}

function QG.GetStanding(factionID)
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local data = C_Reputation.GetFactionDataByID(factionID)
		if data and data.name and type(data.currentStanding) == "number" and not MapUtils:IsSecret(data.currentStanding) then return data.currentStanding end

		return nil
	end

	if GetFactionInfoByID then
		local name, _, _, _, _, barValue = GetFactionInfoByID(factionID)
		if name and type(barValue) == "number" and not MapUtils:IsSecret(barValue) then return barValue end
	end

	return nil
end

function QG.GetStandingID(value)
	if type(value) ~= "number" then return 4 end
	if value >= 42000 then return 8 end
	if value >= 21000 then return 7 end
	if value >= 9000 then return 6 end
	if value >= 3000 then return 5 end
	if value >= 0 then return 4 end
	if value >= -3000 then return 3 end
	if value >= -6000 then return 2 end

	return 1
end

function QG.GetStandingLabel(value)
	local id = QG.GetStandingID(value)
	if UnitSex and UnitSex("player") == 3 then
		local female = _G["FACTION_STANDING_LABEL" .. id .. "_FEMALE"]
		if type(female) == "string" and female ~= "" then return female end
	end

	local label = _G["FACTION_STANDING_LABEL" .. id]
	if type(label) == "string" and label ~= "" then return label end

	return QG.STANDING_LABELS[id] or QG.STANDING_LABELS[4]
end

function QG.MeetsMinRep(quest)
	if quest == nil or quest[14] == nil then return true end
	local standing = QG.GetStanding(quest[14][1])

	return standing ~= nil and standing >= quest[14][2]
end

function QG.MeetsMaxRep(quest)
	if quest == nil or quest[15] == nil then return true end
	local standing = QG.GetStanding(quest[15][1])

	return (standing or -math.huge) < quest[15][2]
end

function QG.IsInstanceOrPreQuest(questID, quest)
	return MapUtils:GetQuestInstanceKind(questID, quest, true) ~= nil or QG.GetChainInstanceKind(questID, quest) > 0
end

QG.logByTitle = QG.logByTitle or {}
function QG.ReadLog(force)
	local now = GetTime()
	if not force and QG.logDirty == false and QG.logReadTime ~= nil and now - QG.logReadTime < 5 then return end
	QG.logDirty = false
	QG.logReadTime = now
	wipe(inLog)
	wipe(complete)
	wipe(QG.logByTitle)
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for index = 1, C_QuestLog.GetNumQuestLogEntries() or 0 do
			local info = C_QuestLog.GetInfo(index)
			if info and not info.isHeader and info.questID then
				inLog[info.questID] = true
				local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID)
				if done == nil then done = info.isComplete end
				local ready = done == true or done == 1
				if ready then complete[info.questID] = true end
				local title = info.title
				if type(title) == "string" and title ~= "" and not MapUtils:IsSecret(title) then
					local key = string.lower(title)
					local prev = QG.logByTitle[key]
					if prev == nil or (ready and not prev.ready) then
						local lvl = type(info.level) == "number" and not MapUtils:IsSecret(info.level) and info.level or nil
						QG.logByTitle[key] = {
							["questID"] = info.questID,
							["title"] = title,
							["level"] = lvl,
							["ready"] = ready
						}
					end
				end
			end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for index = 1, GetNumQuestLogEntries() or 0 do
			local title, level, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(index)
			if not isHeader and questID then
				inLog[questID] = true
				local ready = isComplete == 1 or isComplete == true
				if ready then complete[questID] = true end
				if type(title) == "string" and title ~= "" and not MapUtils:IsSecret(title) then
					local key = string.lower(title)
					local prev = QG.logByTitle[key]
					if prev == nil or (ready and not prev.ready) then
						QG.logByTitle[key] = {
							["questID"] = questID,
							["title"] = title,
							["level"] = type(level) == "number" and level or nil,
							["ready"] = ready
						}
					end
				end
			end
		end
	end

	if MapUtils.PrefetchQuestAndFollowUps ~= nil then
		if player.side == nil then QG.ReadPlayer() end
		for questID in pairs(complete) do
			MapUtils:PrefetchQuestAndFollowUps(questID, false, 8, QG.MatchesPlayer)
		end

		for questID in pairs(inLog) do
			if not complete[questID] then MapUtils:PrefetchQuestAndFollowUps(questID, false, 8, QG.MatchesPlayer) end
		end
	end
end

function MapUtils:GetQuestTurnInDefault()
	return MapUtils.RefreshQuestTurnIns == nil
end

function QG.ReadSkills(force)
	local now = GetTime()
	if not force and QG.skillsDirty == false and QG.skillsReadTime ~= nil and now - QG.skillsReadTime < 30 then return end
	QG.skillsDirty = false
	QG.skillsReadTime = now
	wipe(skills)
	if GetProfessions and GetProfessionInfo then
		for _, index in pairs({GetProfessions()}) do
			local _, _, rank, _, _, _, skillLine = GetProfessionInfo(index)
			if skillLine then skills[skillLine] = rank or 0 end
		end
	end

	if GetNumSkillLines and GetSkillLineInfo then
		local byName = {}
		for skillID, spellID in pairs(SKILL_SPELLS) do
			local name = QG.SpellName(spellID)
			if name then byName[name] = skillID end
		end

		for index = 1, GetNumSkillLines() or 0 do
			local name, isHeader, _, rank = GetSkillLineInfo(index)
			local skillID = name and byName[name]
			if not isHeader and skillID then skills[skillID] = math.max(skills[skillID] or 0, rank or 0) end
		end
	end
end

function QG.TracksLowLevelQuests()
	if not C_Minimap then return false end
	local filterID = Enum and Enum.MinimapTrackingFilter and Enum.MinimapTrackingFilter.TrivialQuests
	if filterID and C_Minimap.IsFilteredOut then return not C_Minimap.IsFilteredOut(filterID) end
	if not C_Minimap.GetNumTrackingTypes or not C_Minimap.GetTrackingInfo then return false end
	for index = 1, C_Minimap.GetNumTrackingTypes() do
		local info = C_Minimap.GetTrackingInfo(index)
		if info and info.active then
			local filter = filterID and C_Minimap.GetTrackingFilter and C_Minimap.GetTrackingFilter(index)
			if (filter and filter.filterID == filterID) or info.name == MINIMAP_TRACKING_TRIVIAL_QUESTS then return true end
		end
	end

	return false
end

function QG.ReadPlayer()
	player.showLowLevel = QG.TracksLowLevelQuests()
	player.level = UnitLevel("player") or 1
	local faction = UnitFactionGroup("player")
	player.side = faction == "Alliance" and 1 or faction == "Horde" and 2 or 0
	player.race = select(3, UnitRace("player"))
	player.class = select(3, UnitClass("player"))
	local identity = format("%d:%d:%d", player.side or 0, player.race or 0, player.class or 0)
	if QG.chainPlayerIdentity ~= identity then
		QG.chainPlayerIdentity = identity
		if QG.chainInfoCache ~= nil then wipe(QG.chainInfoCache) end
	end
	local range = GetQuestGreenRange and GetQuestGreenRange("player")
	if type(range) ~= "number" then
		if player.level <= 5 then
			range = 5
		elseif player.level <= 39 then
			range = math.floor(player.level / 10) + 5
		else
			range = math.floor(player.level / 5) + 1
		end
	end

	player.green = range
	for index, key in ipairs(CATEGORY_KEYS) do
		enabledCategories[index] = MapUtils:GetConfig(key, false) == true
	end
	QG.showPvP = MapUtils:GetConfig("QUESTGIVERPVP", false) == true
	QG.showCloth = MapUtils:GetConfig("QUESTGIVERCLOTH", false) == true
	QG.showNormal = MapUtils:GetConfig("QUESTGIVERNORMAL", true) == true
	QG.showDungeon = MapUtils:GetConfig("QUESTGIVERDUNGEON", true) == true
	QG.showRaid = MapUtils:GetConfig("QUESTGIVERRAID", true) == true
	QG.hideReputation = MapUtils:GetConfig("QUESTGIVERHIDEREPUTATION", true) == true
	QG.questieProfile = QG.GetQuestieProfile()
	QG.questieMask = QG.GetQuestieMask(QG.questieProfile)
end

function QG.IsClothDonation(quest)
	if MapUtils.IsClothDonationQuest ~= nil then return MapUtils:IsClothDonationQuest(nil, quest) end
	local title = quest and quest[3]
	if type(title) ~= "string" then return false end

	return title:find("^A Donation of ") ~= nil or title == "Additional Runecloth"
end

function QG.AllDone(list)
	for _, questID in ipairs(list) do
		if not QG.IsDone(questID) then return false end
	end

	return true
end

function QG.AnyDone(list)
	for _, questID in ipairs(list) do
		if QG.IsDone(questID) then return true end
	end

	return false
end

function QG.AnyTaken(list)
	for _, questID in ipairs(list) do
		if inLog[questID] or QG.IsDone(questID) then return true end
	end

	return false
end

function QG.GetLevel(quest)
	if quest[1] > 0 then return quest[1] end

	return player.level
end

QG.DAILY_ATLAS = "QuestDaily"
QG.REPEATABLE_TOOLTIP_ATLAS = "quest-recurring-available"

function QG.IsDaily(quest)
	return quest ~= nil and quest[5] == 2
end

function QG.IsRepeatable(questID, quest)
	if quest[5] == 2 or quest[5] == 3 or QG.HasBit(quest[23] or 0, 1) then return true end

	return C_QuestLog and C_QuestLog.IsRepeatableQuest and C_QuestLog.IsRepeatableQuest(questID) == true
end

function QG.IsPvP(questID, quest)
	return MapUtils:IsPvPQuest(questID, quest, true)
end

function QG.IsShownKind(questID, quest)
	local instanceKind = MapUtils.GetQuestInstanceKind and MapUtils:GetQuestInstanceKind(questID, quest, true)
	if instanceKind == 2 then return QG.showRaid end
	if instanceKind == 1 then return QG.showDungeon end
	if QG.showNormal or quest[5] or QG.IsRepeatable(questID, quest) or QG.IsPvP(questID, quest) or QG.IsClothDonation(quest) then return true end

	return false
end

function QG.IsAvailable(questID, quest, giverSide)
	if inLog[questID] or quest[2] > player.level then return false end
	local level = QG.GetLevel(quest)
	if quest[2] <= 1 and level - player.level >= 10 then return false end
	if not player.showLowLevel then
		if player.level - level > player.green then return false end
		if GetQuestDifficultyColor and QuestDifficultyColors and QuestDifficultyColors.trivial and GetQuestDifficultyColor(level) == QuestDifficultyColors.trivial then return false end
	end
	if quest[6] and player.level > quest[6] then return false end
	if player.side ~= 0 and ((quest[4] and quest[4] ~= player.side) or (giverSide and giverSide ~= player.side)) then return false end
	if quest[5] and not enabledCategories[quest[5]] then return false end
	if quest[5] ~= 2 and not enabledCategories[3] and QG.IsRepeatable(questID, quest) then return false end
	if not QG.showPvP and QG.IsPvP(questID, quest) then return false end
	if not QG.showCloth and QG.IsClothDonation(quest) then return false end
	if not (QG.showNormal and QG.showDungeon and QG.showRaid) and not QG.IsShownKind(questID, quest) then return false end
	if QG.QuestieShowsStart(QG.questieProfile, questID, quest) then return false end
	if quest[7] and player.race and not QG.HasBit(quest[7], player.race) then return false end
	if quest[8] and player.class and not QG.HasBit(quest[8], player.class) then return false end
	if QG.IsDone(questID) then return false end
	if quest[9] and not QG.AllDone(quest[9]) then return false end
	if quest[10] and not QG.AnyDone(quest[10]) then return false end
	if quest[11] and QG.AnyTaken(quest[11]) then return false end
	if quest[12] and (inLog[quest[12]] or QG.IsDone(quest[12])) then return false end
	if quest[13] and (skills[quest[13][1]] or -1) < quest[13][2] then return false end
	if QG.hideReputation ~= false and quest[14] and not QG.MeetsMinRep(quest) and not QG.IsInstanceOrPreQuest(questID, quest) then return false end
	if quest[15] and not QG.MeetsMaxRep(quest) then return false end
	if quest[16] and QG.KnowsSpell(math.abs(quest[16])) ~= (quest[16] > 0) then return false end
	if quest[17] and not inLog[quest[17]] then return false end

	return true
end

function QG.GetMapRect(sourceID, targetID)
	local ok, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, sourceID, targetID)
	if ok and minX and maxX and minY and maxY and minX < maxX and minY < maxY then return minX, maxX, minY, maxY end

	return nil
end

function QG.ProjectRect(sourceID, targetID)
	local left, right, top, bottom = 0, 1, 0, 1
	local visited = {}
	while sourceID ~= targetID do
		if visited[sourceID] then return nil end
		visited[sourceID] = true
		local minX, maxX, minY, maxY = QG.GetMapRect(sourceID, targetID)
		if minX then return minX + left * (maxX - minX), minX + right * (maxX - minX), minY + top * (maxY - minY), minY + bottom * (maxY - minY) end
		local info = C_Map.GetMapInfo(sourceID)
		local parentID = info and info.parentMapID
		if parentID == nil or parentID == 0 then return nil end
		minX, maxX, minY, maxY = QG.GetMapRect(sourceID, parentID)
		if minX == nil then return nil end
		left, right, top, bottom = minX + left * (maxX - minX), minX + right * (maxX - minX), minY + top * (maxY - minY), minY + bottom * (maxY - minY)
		sourceID = parentID
	end

	return left, right, top, bottom
end

function QG.GetSources(mapID)
	local foreign = MapUtils:GetOneMapQuestSources(mapID)
	local cached = sources[mapID]
	if cached and cached.foreign == foreign then return cached end
	local list = {
		["foreign"] = foreign
	}

	local seen = {}
	if GIVERS[mapID] then
		seen[mapID] = true
		tinsert(list, {mapID, 0, 1, 0, 1})
	end

	local children = C_Map.GetMapChildrenInfo and C_Map.GetMapChildrenInfo(mapID, nil, true)
	for _, child in ipairs(children or {}) do
		local childID = child.mapID
		if childID and not seen[childID] and GIVERS[childID] then
			seen[childID] = true
			local left, right, top, bottom = QG.ProjectRect(childID, mapID)
			if left then tinsert(list, {childID, left, right, top, bottom}) end
		end
	end

	for _, source in ipairs(foreign or {}) do
		local sourceID = source[1]
		if not seen[sourceID] and GIVERS[sourceID] then
			seen[sourceID] = true
			tinsert(list, {sourceID, source[2], source[3], source[4], source[5], true})
		end
	end

	sources[mapID] = list

	return list
end

function QG.IsShownOnMap(mapID)
	if mapID == nil or C_Map.GetMapInfo(mapID) == nil then return false end
	local profile = QG.GetQuestieProfile()
	QG.showStarts = MapUtils:IsPinShownOnMap("QUESTGIVERWORLDMAPPINS", true, mapID) and not QG.QuestieShowsAllStarts(profile)
	QG.showEnds = MapUtils:GetQuestTurnInDefault() and MapUtils:GetConfig("QUESTGIVERTURNIN", true) == true and not QG.QuestieShowsTurnIns(profile)
	if not QG.showStarts and not QG.showEnds then return false end

	return #QG.GetSources(mapID) > 0
end

function QG.GetTurnIns(giver)
	if not QG.showEnds or giver[5] == nil then return nil end
	local quests = nil
	for _, questID in ipairs(giver[5]) do
		if complete[questID] and not nativeQuests.current[questID] and (QG.showPvP or not QG.IsPvP(questID, INFO[questID])) then
			quests = quests or {}
			tinsert(quests, questID)
		end
	end

	return quests
end

function QG.GetAvailableCache()
	local logCount, logSum, doneCount, doneSum = 0, 0, 0, 0
	for questID in pairs(inLog) do
		logCount, logSum = logCount + 1, logSum + questID
	end

	for questID in pairs(complete) do
		doneCount, doneSum = doneCount + 1, doneSum + questID
	end

	local key = format("%d:%d:%d:%d:%d:%d:%d", player.level or 0, player.green or 0, player.side or 0, logCount, logSum, doneCount, doneSum)
	for index = 1, #CATEGORY_KEYS do
		key = key .. (enabledCategories[index] and "1" or "0")
	end

	key = key .. (QG.showPvP and "1" or "0") .. (QG.showCloth and "1" or "0") .. (QG.showNormal and "1" or "0") .. (QG.showDungeon and "1" or "0") .. (QG.showRaid and "1" or "0") .. (QG.hideReputation and "1" or "0") .. (player.showLowLevel and "1" or "0") .. ":" .. (QG.questieMask or -1)
	local now = GetTime()
	if QG.available == nil or QG.stale or QG.availableKey ~= key or now - (QG.availableTime or 0) > QG.availableMaxAge then
		if QG.available == nil then
			QG.CountCacheReason("first")
		elseif QG.stale then
			QG.CountCacheReason("stale " .. (QG.staleBy or "refresh"))
		elseif QG.availableKey ~= key then
			QG.CountCacheReason("player or quest log")
		else
			QG.CountCacheReason("older than " .. QG.availableMaxAge .. " s")
		end

		QG.available = {}
		QG.availableKey = key
		QG.availableGen = (QG.availableGen or 0) + 1
		QG.availableTime = now
		QG.stale = false
	end

	return QG.available
end

QG.spotPool = QG.spotPool or {}
QG.sourceGivers = QG.sourceGivers or {}

function QG.HasExclusiveLink(quest, otherID)
	local excl = quest and quest[11]
	if excl == nil then return false end
	for i = 1, #excl do
		if excl[i] == otherID then return true end
	end

	return false
end

function QG.AreMutuallyExclusiveVariants(idA, qA, idB, qB)
	if qA == nil or qB == nil or qA[3] == nil or qA[3] ~= qB[3] then return false end

	return QG.HasExclusiveLink(qA, idB) and QG.HasExclusiveLink(qB, idA)
end

function QG.PreferQuestVariant(idA, qA, idB, qB)
	local repA = QG.MeetsMinRep(qA)
	local repB = QG.MeetsMinRep(qB)
	if repA ~= repB then return repA end
	local scoreA = (qA[9] ~= nil or qA[10] ~= nil) and 2 or 0
	local scoreB = (qB[9] ~= nil or qB[10] ~= nil) and 2 or 0
	if qA[14] ~= nil or qA[15] ~= nil then scoreA = scoreA + 1 end
	if qB[14] ~= nil or qB[15] ~= nil then scoreB = scoreB + 1 end
	if scoreA ~= scoreB then return scoreA > scoreB end

	return idA < idB
end

function QG.DedupeExclusiveQuests(list)
	if list == nil or #list <= 1 then return list end
	local kept = {}
	for i = 1, #list do
		local id = list[i]
		local quest = INFO[id]
		local replaced = false
		for k = 1, #kept do
			local prevID = kept[k]
			local prevQuest = INFO[prevID]
			if QG.AreMutuallyExclusiveVariants(id, quest, prevID, prevQuest) then
				if QG.PreferQuestVariant(id, quest, prevID, prevQuest) then kept[k] = id end
				replaced = true
				break
			end
		end

		if not replaced then kept[#kept + 1] = id end
	end

	return kept
end

function QG.BuildSourceGivers(sourceID, available, showStarts, showEnds)
	local active = {}
	for _, giver in ipairs(GIVERS[sourceID]) do
		local quests = nil
		if showStarts then
			local starts = giver[3]
			local giverFlags = giver[4] or 0
			for i = 1, #starts do
				local questID = starts[i]
				local key = questID * 4 + giverFlags
				local ok = available[key]
				if ok == nil then
					local quest = INFO[questID]
					ok = quest ~= nil and QG.IsAvailable(questID, quest, giver[4])
					available[key] = ok
				end

				if ok then
					quests = quests or {}
					quests[#quests + 1] = questID
				end
			end

			if quests and #quests > 1 then quests = QG.DedupeExclusiveQuests(quests) end
		end

		local turnins = showEnds and giver[5] ~= nil and QG.GetTurnIns(giver) or nil
		if quests or turnins then active[#active + 1] = {giver, quests, turnins} end
	end

	return active
end

function QG.HidesUnexplored()
	return MapUtils:GetConfig("QUESTGIVERSHOWUNEXPLORED", true) ~= true and not MapUtils:IsDebug()
end

function QG.GetSeenStore()
	if type(MAUTTABPC) ~= "table" then MAUTTABPC = {} end
	if type(MAUTTABPC.QUESTGIVERSEEN) ~= "table" then MAUTTABPC.QUESTGIVERSEEN = {} end

	return MAUTTABPC.QUESTGIVERSEEN
end

QG.noSeen = {}
function QG.GetSeen(mapID)
	return QG.GetSeenStore()[mapID] or QG.noSeen
end

QG.mapYards = {}
function QG.GetMapYards(mapID)
	local cached = QG.mapYards[mapID]
	if cached ~= nil then return cached end
	cached = false
	local firstInstance, first = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
	local lastInstance, last = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
	if first ~= nil and last ~= nil and firstInstance == lastInstance then
		local north, west = first:GetXY()
		local south, east = last:GetXY()
		if north > south and west > east then cached = {west - east, north - south} end
	end

	QG.mapYards[mapID] = cached

	return cached
end

function MapUtils:ScanQuestGiverDiscovery(mapID, radius)
	local givers = GIVERS[mapID]
	if givers == nil then return false end
	local yards = QG.GetMapYards(mapID)
	local pos = yards and C_Map.GetPlayerMapPosition(mapID, "player")
	if pos == nil then return false end
	local px, py = pos:GetXY()
	if px == nil or py == nil or MapUtils:IsSecret(px) or MapUtils:IsSecret(py) then return false end
	local store = QG.GetSeenStore()
	local seen = store[mapID]
	local width, height = yards[1], yards[2]
	local radiusSq = radius * radius
	local changed = false
	for _, giver in ipairs(givers) do
		local coords = giver[2]
		for j = 1, #coords do
			local coord = coords[j]
			if seen == nil or not seen[coord] then
				local dx = (math.floor(coord / 1000) / 1000 - px) * width
				local dy = ((coord % 1000) / 1000 - py) * height
				if dx * dx + dy * dy <= radiusSq then
					if seen == nil then
						seen = {}
						store[mapID] = seen
					end

					seen[coord] = true
					changed = true
				end
			end
		end
	end

	if changed and QG.HidesUnexplored() then MapUtils:RefreshQuestGivers() end

	return changed
end

function QG.Collect(mapID)
	local pool = QG.spotPool
	for i = 1, #spots do
		pool[#pool + 1] = spots[i]
		spots[i] = nil
	end

	if not QG.IsShownOnMap(mapID) then return end
	QG.ReadPlayer()
	QG.ReadLog()
	QG.ReadSkills()
	local available = QG.GetAvailableCache()
	local nativeCount, nativeSum = 0, 0
	for questID in pairs(complete) do
		if nativeQuests.current[questID] then nativeCount, nativeSum = nativeCount + 1, nativeSum + questID end
	end

	local cacheKey = format("%s|%d|%s|%s|%d|%d", QG.availableKey or "", QG.availableGen or 0, QG.showStarts and "1" or "0", QG.showEnds and "1" or "0", nativeCount, nativeSum)
	if QG.sourceGiversKey ~= cacheKey then
		wipe(QG.sourceGivers)
		QG.sourceGiversKey = cacheKey
	end

	local hasComplete = next(complete) ~= nil
	local showStarts = QG.showStarts
	local showEnds = QG.showEnds and hasComplete
	local sourceGivers = QG.sourceGivers
	local hideUnexplored = QG.HidesUnexplored()
	for _, source in ipairs(QG.GetSources(mapID)) do
		local sourceID, left, right, top, bottom, outside = source[1], source[2], source[3], source[4], source[5], source[6]
		local active = sourceGivers[sourceID]
		if active == nil then
			if MapUtils.Profiler ~= nil and MapUtils.Profiler.CountCache ~= nil then MapUtils.Profiler.CountCache("QG.sourceGivers", false) end
			active = QG.BuildSourceGivers(sourceID, available, showStarts, showEnds)
			sourceGivers[sourceID] = active
		elseif MapUtils.Profiler ~= nil and MapUtils.Profiler.CountCache ~= nil then
			MapUtils.Profiler.CountCache("QG.sourceGivers", true)
		end

		local dx, dy = right - left, bottom - top
		local seen = hideUnexplored and QG.GetSeen(sourceID) or nil
		for i = 1, #active do
			local item = active[i]
			local giver, quests, turnins = item[1], item[2], item[3]
			local coords = giver[2]
			local exempt = seen == nil or giver[6] == QG.KIND_ITEMWORLD
			for j = 1, #coords do
				local coord = coords[j]
				local localX, localY = math.floor(coord / 1000) / 1000, (coord % 1000) / 1000
				local x, y = left + localX * dx, top + localY * dy
				local spotQuests = (exempt or seen[coord]) and quests or nil
				if (spotQuests or turnins) and (outside or x >= 0 and x <= 1 and y >= 0 and y <= 1) then
					local pn = #pool
					local spot
					if pn > 0 then
						spot = pool[pn]
						pool[pn] = nil
					else
						spot = {}
					end

					spot.giver = giver
					spot.name = giver[1]
					spot.mapID = sourceID
					spot.localX = localX
					spot.localY = localY
					spot.x = x
					spot.y = y
					spot.quests = quests
					spot.turnins = turnins
					spots[#spots + 1] = spot
				end
			end
		end
	end

	QG.PrefetchMapTitles()
end

function QG.PrefetchMapTitles()
	if MapUtils.PrefetchQuestAndFollowUps == nil then return end
	if MapUtils.ResetQuestTitlePrefetch ~= nil then MapUtils:ResetQuestTitlePrefetch() end
	for questID in pairs(complete) do
		MapUtils:PrefetchQuestAndFollowUps(questID, false, 8, QG.MatchesPlayer)
	end

	for _, spot in ipairs(spots) do
		if spot.turnins ~= nil then
			for _, questID in ipairs(spot.turnins) do
				MapUtils:PrefetchQuestAndFollowUps(questID, true, 8, QG.MatchesPlayer)
			end
		end
	end

	for _, spot in ipairs(spots) do
		if spot.quests ~= nil then
			for _, questID in ipairs(spot.quests) do
				MapUtils:PrefetchQuestAndFollowUps(questID, true, 8, QG.MatchesPlayer)
			end
		end
	end
end

function QG.GetTitle(questID, fallback)
	if MapUtils.GetLocalizedQuestTitle ~= nil then return MapUtils:GetLocalizedQuestTitle(questID, fallback) end
	local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	if type(title) == "string" and title ~= "" and not MapUtils:IsSecret(title) then return title, true end

	return fallback, false
end

function QG.GetQuestColor(questID, quest)
	local kind = MapUtils:GetQuestPinKind(questID, quest, true)
	local color = MapUtils.QUEST_KIND_COLORS and MapUtils.QUEST_KIND_COLORS[kind]
	if color then return color end
	if quest and QG.IsRepeatable(questID, quest) then return REPEATABLE_COLOR end

	return nil
end

function QG.GetColoredTitle(questID, quest)
	local title, loaded = QG.GetTitle(questID, quest and quest[3] or tostring(questID))
	local titleColor = QG.GetQuestColor(questID, quest)
	if titleColor then return titleColor .. title .. "|r", titleColor, loaded end

	return title, nil, loaded
end

function QG.MatchesPlayer(quest)
	if quest == nil then return false end
	if player.side and player.side ~= 0 and quest[4] and quest[4] ~= player.side then return false end
	if quest[7] and player.race and not QG.HasBit(quest[7], player.race) then return false end
	if quest[8] and player.class and not QG.HasBit(quest[8], player.class) then return false end

	return true
end

QG.chainInfoCache = {}
function QG.GetChainInstanceInfo(questID, quest)
	if quest == nil then quest = INFO[questID] end
	if quest == nil then return nil end
	local cached = QG.chainInfoCache[questID]
	if cached ~= nil then return cached end
	local best = 0
	local raids = {}
	local dungeons = {}
	local queue = {}
	local head = 1
	local seen = {
		[questID] = true
	}

	local function Enqueue(parentID)
		local list = MapUtils.GetQuestFollowUps and MapUtils:GetQuestFollowUps(parentID)
		if list == nil then
			local nextID = INFO[parentID] and INFO[parentID][18]
			if type(nextID) == "table" then nextID = nextID[1] end
			if nextID ~= nil and INFO[nextID] ~= nil and not seen[nextID] and QG.MatchesPlayer(INFO[nextID]) then
				seen[nextID] = true
				tinsert(queue, nextID)
			end

			return
		end

		for _, childID in ipairs(list) do
			if not seen[childID] and QG.MatchesPlayer(INFO[childID]) then
				seen[childID] = true
				tinsert(queue, childID)
			end
		end
	end

	Enqueue(questID)
	while head <= #queue do
		local nextID = queue[head]
		head = head + 1
		local nextQuest = INFO[nextID]
		if nextQuest ~= nil then
			local kind = MapUtils:GetQuestInstanceKind(nextID, nextQuest, true)
			if kind == 2 then
				best = 2
				tinsert(raids, nextID)
			elseif kind == 1 then
				if best == 0 then best = 1 end
				tinsert(dungeons, nextID)
			end

			Enqueue(nextID)
		end
	end

	local entry = {
		["kind"] = best,
		["raids"] = raids,
		["dungeons"] = dungeons
	}
	QG.chainInfoCache[questID] = entry

	return entry
end

function QG.GetChainInstanceKind(questID, quest)
	if quest == nil then quest = INFO[questID] end
	if quest == nil then return 0 end
	if MapUtils:GetQuestInstanceKind(questID, quest, true) ~= nil then return 0 end
	local entry = QG.GetChainInstanceInfo(questID, quest)

	return entry and entry.kind or 0
end

function QG.InstanceTag(label, questID)
	local name = questID and MapUtils:GetQuestInstanceName(questID)
	if name then return label .. ": " .. name end

	return label
end

function QG.CollectInstanceNames(questIDs, skipNames)
	local names = {}
	local seen = {}
	for _, id in ipairs(questIDs) do
		local name = MapUtils:GetQuestInstanceName(id)
		if name ~= nil and not seen[name] and (skipNames == nil or not skipNames[name]) then
			seen[name] = true
			tinsert(names, name)
		end
	end

	return names
end

function QG.FormatPreQuestTags(questID, quest, ownKind)
	local entry = QG.GetChainInstanceInfo(questID, quest)
	if entry == nil or entry.kind == 0 then return "" end
	local skip = nil
	if ownKind ~= nil then
		local ownName = MapUtils:GetQuestInstanceName(questID, quest)
		if ownName == nil then return "" end
		skip = {
			[ownName] = true
		}
	end

	local raidNames = QG.CollectInstanceNames(entry.raids, skip)
	local used = {}
	if skip ~= nil then
		for name in pairs(skip) do
			used[name] = true
		end
	end

	for _, name in ipairs(raidNames) do
		used[name] = true
	end

	local dungeonNames = QG.CollectInstanceNames(entry.dungeons, used)
	local tag = ""
	if #dungeonNames > 0 then
		tag = tag .. " " .. MapUtils.QUEST_DUNGEON_COLOR .. "(" .. MapUtils:Trans(PREQUEST_TAGS[1]) .. ": " .. table.concat(dungeonNames, ", ") .. ")|r"
	elseif ownKind == nil and #entry.dungeons > 0 and #entry.raids == 0 then
		tag = tag .. " " .. MapUtils.QUEST_DUNGEON_COLOR .. "(" .. MapUtils:Trans(PREQUEST_TAGS[1]) .. ")|r"
	end

	if #raidNames > 0 then
		tag = tag .. " " .. MapUtils.QUEST_RAID_COLOR .. "(" .. MapUtils:Trans(PREQUEST_TAGS[2]) .. ": " .. table.concat(raidNames, ", ") .. ")|r"
	elseif ownKind == nil and #entry.raids > 0 then
		tag = tag .. " " .. MapUtils.QUEST_RAID_COLOR .. "(" .. MapUtils:Trans(PREQUEST_TAGS[2]) .. ")|r"
	end

	return tag
end

function QG.GetXP(quest)
	local data = quest[19]
	if type(data) ~= "table" then return 0 end
	local charLevel = UnitLevel("player") or 1
	local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel()
	if maxLevel and charLevel >= maxLevel then return 0 end
	local xp = data[2] * math.min(10, math.max(1, 2 * (data[1] - charLevel) + 20)) / 10
	if xp <= 100 then
		xp = 5 * math.floor((xp + 2) / 5)
	elseif xp <= 500 then
		xp = 10 * math.floor((xp + 5) / 10)
	elseif xp <= 1000 then
		xp = 25 * math.floor((xp + 12) / 25)
	else
		xp = 50 * math.floor((xp + 25) / 50)
	end

	return math.floor(xp)
end

function QG.GetMoney(questID)
	if GetQuestLogRewardMoney == nil then return 0 end
	local ok, money = pcall(GetQuestLogRewardMoney, questID)
	if ok and type(money) == "number" and not MapUtils:IsSecret(money) and money > 0 then return money end

	return 0
end

function QG.GetFactionName(factionID)
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local data = C_Reputation.GetFactionDataByID(factionID)
		if data and type(data.name) == "string" and data.name ~= "" and not MapUtils:IsSecret(data.name) then return data.name end
	end

	if GetFactionInfoByID then
		local name = GetFactionInfoByID(factionID)
		if type(name) == "string" and name ~= "" and not MapUtils:IsSecret(name) then return name end
	end

	return nil
end

function QG.GetQuestReputationLine(questID, quest, indent)
	if quest == nil or quest[14] == nil or (QG.MeetsMinRep(quest) and not QG.IsInstanceOrPreQuest(questID, quest)) then return nil end
	local factionID, reqValue = quest[14][1], quest[14][2]
	local factionName = QG.GetFactionName(factionID) or ("#" .. tostring(factionID))
	local standingLabel = QG.GetStandingLabel(reqValue)
	local text = format("%s%s", indent or QG.CHAIN_INDENT, format(MapUtils:Trans("LID_QUESTREQREPUTATION"), factionName, standingLabel))
	if QG.MeetsMinRep(quest) then return text, 0.25, 1, 0.25 end

	return text, 1, 0.3, 0.3
end

function QG.AddQuestReputationLine(tooltip, questID, quest, indent)
	local line, r, g, b = QG.GetQuestReputationLine(questID, quest, indent)
	if line ~= nil then tooltip:AddLine(line, r, g, b, true) end
end

function QG.VisibleLength(text)
	return #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  ")
end

function QG.AddWrapped(text, indent, r, g, b)
	local line = ""
	for word in text:gmatch("%S+") do
		if line == "" then
			line = word
		elseif QG.VisibleLength(line) + 1 + QG.VisibleLength(word) > QG.WRAP then
			GameTooltip:AddLine(indent .. line, r, g, b)
			line = word
		else
			line = line .. " " .. word
		end
	end

	if line ~= "" then GameTooltip:AddLine(indent .. line, r, g, b) end
end

function QG.GetItemIcon(itemID)
	local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
	if icon == nil and GetItemIcon then icon = GetItemIcon(itemID) end

	return icon
end

function QG.FormatRewardIcons(list)
	if type(list) ~= "table" then return nil end
	local parts = {}
	for i = 1, #list - 1, 2 do
		local itemID, count = list[i], list[i + 1]
		local icon = QG.GetItemIcon(itemID)
		if icon then
			local entry = format("|T%s:18:18:0:0:64:64:4:60:4:60|t", tostring(icon))
			if count and count > 1 then entry = entry .. format("|cffffffffx%d|r", count) end
			tinsert(parts, entry)
		end
	end

	if #parts == 0 then return nil end

	return table.concat(parts, " ")
end

QG.WRAP = 44
QG.INDENT = "  "
QG.CHAIN_INDENT = "     "
function QG.FormatFollowUpLine(questID, quest, indent)
	if quest == nil then quest = INFO[questID] end
	if quest == nil then return nil, true end
	local colored, _, loaded = QG.GetColoredTitle(questID, quest)

	return (indent or QG.CHAIN_INDENT) .. colored .. QG.FormatInstanceTags(questID, quest), loaded
end

function QG.CollectFollowUpLines(questID, headerIndent, itemIndent)
	if questID == nil or INFO == nil then return nil end
	if player.side == nil then QG.ReadPlayer() end
	local queue = {}
	local head = 1
	local seen = {
		[questID] = true
	}

	local function EnqueueNext(parentID)
		local list = MapUtils.GetQuestFollowUps and MapUtils:GetQuestFollowUps(parentID)
		if list == nil then
			local nextID = INFO[parentID] and INFO[parentID][18]
			if type(nextID) == "table" then nextID = nextID[1] end
			if nextID ~= nil and INFO[nextID] ~= nil and not seen[nextID] and QG.MatchesPlayer(INFO[nextID]) then
				seen[nextID] = true
				tinsert(queue, nextID)
			end

			return
		end

		for _, childID in ipairs(list) do
			if not seen[childID] and QG.MatchesPlayer(INFO[childID]) then
				seen[childID] = true
				tinsert(queue, childID)
			end
		end
	end

	EnqueueNext(questID)
	local lines = {}
	local shown = 0
	local extra = 0
	local hIndent = headerIndent or QG.INDENT
	local iIndent = itemIndent or QG.CHAIN_INDENT
	while head <= #queue do
		local nextID = queue[head]
		head = head + 1
		local nextQuest = INFO[nextID]
		if nextQuest ~= nil then
			if shown < 8 then
				if shown == 0 then tinsert(lines, {["text"] = format("%s%s:", hIndent, MapUtils:Trans("LID_QUESTNEXT")), ["r"] = 1, ["g"] = 0.82, ["b"] = 0}) end
				local text, loaded = QG.FormatFollowUpLine(nextID, nextQuest, iIndent)
				tinsert(lines, {
					["text"] = text,
					["r"] = 0.75,
					["g"] = 0.75,
					["b"] = 0.75,
					["questID"] = nextID,
					["quest"] = nextQuest,
					["indent"] = iIndent,
					["loaded"] = loaded,
				})
				shown = shown + 1
			else
				extra = extra + 1
			end

			EnqueueNext(nextID)
		end
	end

	if extra > 0 then tinsert(lines, {["text"] = format("%s+%d", iIndent, extra), ["r"] = 0.6, ["g"] = 0.6, ["b"] = 0.6}) end

	return #lines > 0 and lines or nil
end

function QG.AddFollowUps(tooltip, questID, headerIndent, itemIndent, watchLines, onUpdated)
	if tooltip == nil then return false end
	local lines = QG.CollectFollowUpLines(questID, headerIndent, itemIndent)
	if lines == nil then return false end
	for _, line in ipairs(lines) do
		tooltip:AddLine(line.text, line.r, line.g, line.b)
		if watchLines and line.questID ~= nil and not line.loaded and MapUtils.WatchQuestTitleLine ~= nil then
			local lineIndex = tooltip:NumLines()
			local qid, questData, indent = line.questID, line.quest, line.indent
			MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function() return (QG.FormatFollowUpLine(qid, questData, indent)) end, onUpdated)
		end
	end

	return true
end

function MapUtils:AddQuestFollowUpLines(tooltip, questID, headerIndent, itemIndent, watchLines, onUpdated)
	return QG.AddFollowUps(tooltip, questID, headerIndent, itemIndent, watchLines, onUpdated)
end

function QG.AddQuestDetails(questID, quest)
	if quest[20] then QG.AddWrapped(quest[20], QG.INDENT, 0.85, 0.85, 0.85) end
	local rewards = {}
	local xp = QG.GetXP(quest)
	if xp > 0 then tinsert(rewards, format("%s %s", BreakUpLargeNumbers and BreakUpLargeNumbers(xp) or xp, MapUtils:Trans("LID_QUESTXP"))) end
	local money = QG.GetMoney(questID)
	if money > 0 and GetCoinTextureString then tinsert(rewards, GetCoinTextureString(money)) end
	local fixedIcons = QG.FormatRewardIcons(quest[24])
	local choiceIcons = QG.FormatRewardIcons(quest[25])
	local itemRow = fixedIcons and choiceIcons and (fixedIcons .. "  |cff9d9d9d/|r  " .. choiceIcons) or fixedIcons or choiceIcons
	if #rewards > 0 then
		QG.AddWrapped(format("|cffffd100%s:|r %s", MapUtils:Trans("LID_QUESTREWARD"), table.concat(rewards, "  ")), QG.INDENT, 1, 1, 1)
		if itemRow then GameTooltip:AddLine(QG.INDENT .. itemRow, 1, 1, 1) end
	elseif itemRow then
		GameTooltip:AddLine(format("%s|cffffd100%s:|r %s", QG.INDENT, MapUtils:Trans("LID_QUESTREWARD"), itemRow), 1, 1, 1)
	end
	local reputation = quest[21]
	if type(reputation) == "table" then
		local parts = {}
		for i = 1, #reputation - 1, 2 do
			local name = QG.GetFactionName(reputation[i])
			if name then tinsert(parts, format("%+d %s", reputation[i + 1], name)) end
		end

		if #parts > 0 then QG.AddWrapped(format("|cffffd100%s:|r %s", MapUtils:Trans("LID_QUESTREPUTATION"), table.concat(parts, ", ")), QG.INDENT, 0.55, 0.65, 1) end
	end

	QG.AddFollowUps(GameTooltip, questID, QG.INDENT, QG.CHAIN_INDENT)
end

function QG.FormatInstanceTags(questID, quest)
	local instanceKind = MapUtils:GetQuestInstanceKind(questID, quest, true)
	if instanceKind then return " |cff9d9d9d(" .. QG.InstanceTag(MapUtils:Trans(INSTANCE_TAGS[instanceKind]), questID) .. ")|r" .. QG.FormatPreQuestTags(questID, quest, instanceKind) end

	return QG.FormatPreQuestTags(questID, quest, nil)
end

function MapUtils:FormatQuestTurnInLine(questID, fallbackTitle, fallbackLevel)
	return QG.FormatTurnInLine(questID, fallbackTitle, fallbackLevel)
end

function QG.FormatTurnInLine(questID, fallbackTitle, fallbackLevel)
	local formatted, r, g, b, loaded = MapUtils:FormatQuestTitleWithLevel(questID, fallbackTitle, fallbackLevel)

	return formatted .. QG.FormatInstanceTags(questID, INFO[questID]), r, g, b, loaded
end

function QG.FormatQuestLine(questID, quest, indent)
	local level = QG.GetLevel(quest)
	local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
	local title, titleColor, loaded = QG.GetColoredTitle(questID, quest)
	local repeatable = quest and QG.IsRepeatable(questID, quest)
	local levelLabel = titleColor and format("%s[|r%d%s]|r", titleColor, level, titleColor) or format("[%d]", level)
	local tag = QG.FormatInstanceTags(questID, quest)
	if QG.IsPvP(questID, quest) then tag = tag .. " |cff9d9d9d(" .. MapUtils:Trans("LID_QUESTTAGPVP") .. ")|r" end
	local category = quest[5] or (repeatable and 3)
	if category then tag = tag .. " |cff9d9d9d(" .. MapUtils:Trans(CATEGORY_TAGS[category]) .. ")|r" end
	local r, g, b = 1, 1, 1
	if color then r, g, b = color.r, color.g, color.b end

	return format("%s%s %s%s", indent or QG.INDENT, levelLabel, title, tag), r, g, b, loaded
end

function QG.AddQuestLines(quests)
	local details = IsShiftKeyDown()
	for index, questID in ipairs(quests) do
		local quest = INFO[questID]
		if not QG.liveMetadataSeen[questID] then MapUtils:OnQuestMetadataLoaded(questID) end
		if details and index > 1 then GameTooltip:AddLine(" ") end
		local line, r, g, b = QG.FormatQuestLine(questID, quest, QG.INDENT)
		GameTooltip:AddLine(line, r, g, b, true)
		QG.AddQuestReputationLine(GameTooltip, questID, quest, QG.INDENT .. QG.INDENT)
		if details then QG.AddQuestDetails(questID, quest) end
	end

	return #quests > 0
end

function QG.MergeUnique(target, seen, list)
	for _, questID in ipairs(list or {}) do
		if not seen[questID] then
			seen[questID] = true
			tinsert(target, questID)
		end
	end
end

function QG.GroupSpots(list)
	local entries = {}
	local byName = {}
	for _, spot in ipairs(list) do
		local entry = byName[spot.name]
		if entry == nil then
			entry = {
				["name"] = spot.name,
				["quests"] = {},
				["turnins"] = {},
				["givers"] = {},
				["seenQuests"] = {},
				["seenTurnins"] = {},
				["seenGivers"] = {}
			}

			byName[spot.name] = entry
			tinsert(entries, entry)
		end

		if not entry.seenGivers[spot.giver] then
			entry.seenGivers[spot.giver] = true
			tinsert(entry.givers, spot.giver)
		end

		QG.MergeUnique(entry.quests, entry.seenQuests, spot.quests)
		QG.MergeUnique(entry.turnins, entry.seenTurnins, spot.turnins)
	end

	return entries
end

QG.KIND_OBJECT = 1
QG.KIND_ITEMDROP = 2
QG.KIND_ITEMINSTANCE = 3
QG.KIND_ITEMWORLD = 4
QG.KIND_ITEMVENDOR = 5
QG.localNames = {}
function QG.ReadCreatureName(npcID)
	if IsInInstance ~= nil and IsInInstance() then return nil end
	local link = "unit:Creature-0-0-0-0-" .. npcID .. "-0000000000"
	local text = nil
	if C_TooltipInfo ~= nil and C_TooltipInfo.GetHyperlink ~= nil then
		local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
		local line = ok and type(data) == "table" and data.lines and data.lines[1] or nil
		text = line and line.leftText
	end

	if MapUtils:IsSecret(text) then return nil end
	if type(text) ~= "string" or text == "" then
		local tooltip = QG.scanTooltip
		if tooltip == nil then
			tooltip = CreateFrame("GameTooltip", nil, UIParent, "GameTooltipTemplate")
			QG.scanTooltip = tooltip
		end

		tooltip:SetOwner(UIParent, "ANCHOR_NONE")
		tooltip:ClearLines()
		pcall(tooltip.SetHyperlink, tooltip, link)
		text = nil
		for _, region in ipairs({tooltip:GetRegions()}) do
			if region:GetObjectType() == "FontString" then
				local value = region:GetText()
				if type(value) == "string" and value ~= "" and not MapUtils:IsSecret(value) then
					text = value
					break
				end
			end
		end

		tooltip:Hide()
	end

	if MapUtils:IsSecret(text) or type(text) ~= "string" or text == "" or text == RETRIEVING_DATA or text == RETRIEVING_ITEM_INFO then return nil end

	return text
end

function QG.LocalName(ref, fallback)
	if type(ref) ~= "number" or ref == 0 then return fallback end
	local name = QG.localNames[ref]
	if name ~= nil then return name end
	if ref > 0 then
		name = QG.ReadCreatureName(ref)
	elseif C_Item ~= nil and C_Item.GetItemNameByID ~= nil then
		name = C_Item.GetItemNameByID(-ref)
	elseif GetItemInfo ~= nil then
		name = GetItemInfo(-ref)
	end

	if type(name) ~= "string" or name == "" or MapUtils:IsSecret(name) then return fallback end
	QG.localNames[ref] = name

	return name
end

function QG.SourceNames(giver)
	local names, ids = giver[7], giver[10]
	if names == nil then return nil end
	if ids == nil then return table.concat(names, ", ") end
	local list = {}
	for index, name in ipairs(names) do
		list[index] = QG.LocalName(ids[index], name)
	end

	return table.concat(list, ", ")
end

function QG.AddSourceLines(giver)
	local kind = giver[6]
	if kind == nil or kind == QG.KIND_OBJECT then return end
	if kind == QG.KIND_ITEMWORLD then
		QG.AddWrapped(MapUtils:Trans("LID_QUESTITEMWORLDDROP"), QG.INDENT, 0.7, 0.7, 0.7)

		return
	end

	local names = QG.SourceNames(giver)
	if kind == QG.KIND_ITEMVENDOR then
		if names then QG.AddWrapped(format(MapUtils:Trans("LID_QUESTITEMSOLDBY"), names), QG.INDENT, 0.7, 0.7, 0.7) end

		return
	end

	if kind == QG.KIND_ITEMINSTANCE and giver[9] then QG.AddWrapped(format(MapUtils:Trans("LID_QUESTITEMDROPSIN"), giver[9]), QG.INDENT, 0.7, 0.7, 0.7) end
	if giver[8] then
		QG.AddWrapped(format(MapUtils:Trans("LID_QUESTITEMDROPPEDBYMANY"), giver[8]), QG.INDENT, 0.7, 0.7, 0.7)
		if names then QG.AddWrapped(names .. ", ...", QG.INDENT .. QG.INDENT, 0.55, 0.55, 0.55) end
	elseif names then
		QG.AddWrapped(format(MapUtils:Trans("LID_QUESTITEMDROPPEDBY"), names), QG.INDENT, 0.7, 0.7, 0.7)
	end
end

function QG.OnEnter(pin)
	local cluster = pin.cluster
	if cluster == nil then return end
	GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
	if MapUtils.BeginQuestTitleTooltip ~= nil then
		MapUtils:BeginQuestTitleTooltip(GameTooltip, function()
			if pin:IsShown() and GameTooltip:IsOwned(pin) then QG.OnEnter(pin) end
		end)
	end

	QG.hovered = pin
	local hasQuests = false
	local first = true
	local shown = 0
	local hidden = 0
	for _, entry in ipairs(QG.GroupSpots(cluster.spots)) do
		if shown >= TOOLTIP_GIVERS then
			hidden = hidden + 1
		else
			shown = shown + 1
			local title = QG.LocalName(entry.givers[1] and entry.givers[1][11], entry.name)
			if first then
				GameTooltip:SetText(title, 1, 0.82, 0)
				first = false
			else
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(title, 1, 0.82, 0)
			end

			for _, giver in ipairs(entry.givers) do
				QG.AddSourceLines(giver)
			end

			for _, questID in ipairs(entry.turnins) do
				local quest = INFO[questID]
				GameTooltip:AddLine(format("%s%s: %s%s", QG.INDENT, MapUtils:Trans("LID_QUESTTURNIN"), QG.GetColoredTitle(questID, quest), QG.FormatInstanceTags(questID, quest)), 0.25, 1, 0.25, true)
				QG.AddFollowUps(GameTooltip, questID, QG.INDENT, QG.CHAIN_INDENT)
			end

			if QG.AddQuestLines(entry.quests) then hasQuests = true end
		end
	end

	if hidden > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format("+%d", hidden), 0.6, 0.6, 0.6)
	end

	local shiftHint = hasQuests and not IsShiftKeyDown()
	if shiftHint or MapUtils:HasWaypointSupport() then GameTooltip:AddLine(" ") end
	if shiftHint then GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_SHIFT"), MapUtils:Trans("LID_QUESTMOREINFO")), 1, 1, 1) end
	if MapUtils:HasWaypointSupport() then GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_SETWAYPOINT")), 1, 1, 1) end
	GameTooltip:Show()
	if MapUtils.EndQuestTitleTooltip ~= nil then MapUtils:EndQuestTitleTooltip(GameTooltip) end
end

function QG.OnClick(pin, button)
	if button == "RightButton" then
		local info = C_Map.GetMapInfo(WorldMapFrame:GetMapID())
		if info and info.parentMapID and info.parentMapID > 0 then MapUtils:SetWorldMapID(info.parentMapID) end

		return
	end

	local mapID, x, y = QG.GetTarget(pin)
	if mapID == nil or not MapUtils:HasWaypointSupport() then return end
	local key = format("%d|%.4f|%.4f", mapID, x, y)
	if QG.waypoint ~= nil and QG.waypoint.key == key and MapUtils:HasUserWaypoint() then
		MapUtils:ClearUserWaypoint()
		MapUtils:SetWaypointTracked(false)
		if MapUtils.ClearWaypointPinIcon ~= nil then MapUtils:ClearWaypointPinIcon() end
		QG.waypoint = nil
		if SOUNDKIT and SOUNDKIT.UI_MAP_WAYPOINT_REMOVE then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_REMOVE) end
		QG.UpdateStyles(true)

		return
	end

	if MapUtils:SetTrackedWaypoint(mapID, x, y) then
		local point = MapUtils:GetUserWaypoint()
		QG.waypoint = nil
		if point ~= nil and point.position ~= nil then
			QG.waypoint = {
				key = key,
				mapID = point.uiMapID,
				x = point.position.x,
				y = point.position.y
			}
		end

		if MapUtils.SetWaypointPinIcon ~= nil and pin.iconKey ~= nil then MapUtils:SetWaypointPinIcon({icon = pin.iconKey, shift = pin.iconShift}) end
		if SOUNDKIT and SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON then PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_SUPER_TRACK_ON) end
	end

	QG.UpdateStyles(true)
end

function QG.GetTarget(pin)
	local cluster = pin.cluster
	if cluster == nil or lastMapID == nil then return nil end
	local spot = cluster.spots[1]
	if spot.mapID ~= lastMapID then return spot.mapID, spot.localX, spot.localY end

	return lastMapID, cluster.x, cluster.y
end

function QG.GetTrackedKey()
	local waypoint = QG.waypoint
	if waypoint == nil or not MapUtils:HasUserWaypoint() or not MapUtils:IsWaypointTracked() then return nil end
	local point = MapUtils:GetUserWaypoint()
	if point == nil or point.position == nil or point.uiMapID ~= waypoint.mapID then return nil end
	if math.abs(point.position.x - waypoint.x) > WAYPOINT_TOLERANCE or math.abs(point.position.y - waypoint.y) > WAYPOINT_TOLERANCE then return nil end

	return waypoint.key
end

function QG.SetAtlas(texture, atlas)
	if not MapUtils:HasAtlasOrFallback(atlas) then
		texture:Hide()

		return
	end

	MapUtils:SetAtlasOrFallback(texture, atlas)
	texture:Show()
end

function QG.GetWaypointLevel()
	if WorldMapFrame.GetPinFrameLevelsManager == nil then return nil end
	local manager = WorldMapFrame:GetPinFrameLevelsManager()
	if manager == nil or manager.GetValidFrameLevel == nil then return nil end

	return manager:GetValidFrameLevel("PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
end

function QG.ApplyRingColor(pin)
	local kind = not pin.tracked and pin.ringKind or 0
	local color = PREQUEST_RING_COLORS[kind]
	for _, texture in ipairs({pin.normal, pin.pushed}) do
		if color ~= nil then
			if texture.SetDesaturated then texture:SetDesaturated(true) end
			texture:SetVertexColor(color[1], color[2], color[3], 1)
		else
			if texture.SetDesaturated then texture:SetDesaturated(false) end
			texture:SetVertexColor(1, 1, 1, 1)
		end
	end
end

function QG.UpdateStyle(pin, trackedKey)
	local tracked = false
	if trackedKey ~= nil and pin.cluster ~= nil then
		local mapID, x, y = QG.GetTarget(pin)
		tracked = mapID ~= nil and format("%d|%.4f|%.4f", mapID, x, y) == trackedKey
	end

	local level = pin.baseLevel or pin:GetFrameLevel()
	if tracked then
		local waypointLevel = QG.GetWaypointLevel()
		if waypointLevel ~= nil and waypointLevel + 1 >= level then level = waypointLevel + 2 end
	end

	if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
	if pin.tracked ~= tracked then
		pin.tracked = tracked
		QG.SetAtlas(pin.normal, tracked and CIRCLE_TRACKED or CIRCLE_NORMAL)
		QG.SetAtlas(pin.pushed, tracked and CIRCLE_TRACKED_PUSHED or CIRCLE_PUSHED)
	end

	QG.ApplyRingColor(pin)

	return tracked
end

function QG.SetWaypointPinsHidden(hide)
	if WorldMapFrame.EnumeratePinsByTemplate == nil then return end
	for pin in WorldMapFrame:EnumeratePinsByTemplate(WAYPOINT_TEMPLATE) do
		if hide then
			pin:SetAlpha(0)
		elseif QG.waypointHidden then
			pin:SetAlpha(1)
		end
	end

	QG.waypointHidden = hide
end

function MapUtils:IsWaypointHiddenByQuestGiver()
	return QG.waypointHidden == true
end

QG.stylesDirty = true
function QG.UpdateStyles(force)
	if not force and not QG.stylesDirty and QG.styledLayoutKey == layoutKey then return end
	QG.stylesDirty = false
	QG.styledLayoutKey = layoutKey
	local trackedKey = QG.GetTrackedKey()
	local anyTracked = false
	for _, pin in ipairs(pins) do
		if pin:IsShown() and QG.UpdateStyle(pin, trackedKey) then anyTracked = true end
	end

	if anyTracked or QG.waypointHidden then QG.SetWaypointPinsHidden(anyTracked) end
end

function QG.CreatePin(canvas)
	local pin = CreateFrame("Button", nil, canvas)
	if MapUtils.RegisterOwnCanvasFrame ~= nil then MapUtils:RegisterOwnCanvasFrame(pin) end
	pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pin.normal = pin:CreateTexture(nil, "ARTWORK")
	pin.pushed = pin:CreateTexture(nil, "ARTWORK")
	pin.highlight = pin:CreateTexture(nil, "OVERLAY")
	pin.icon = pin:CreateTexture(nil, "ARTWORK", nil, 1)
	for _, texture in ipairs({pin.normal, pin.pushed, pin.highlight, pin.icon}) do
		texture:SetPoint("CENTER")
	end

	QG.SetAtlas(pin.normal, CIRCLE_NORMAL)
	QG.SetAtlas(pin.pushed, CIRCLE_PUSHED)
	QG.SetAtlas(pin.highlight, CIRCLE_HIGHLIGHT)
	pin:SetNormalTexture(pin.normal)
	pin:SetPushedTexture(pin.pushed)
	pin:SetHighlightTexture(pin.highlight, "ADD")
	pin.tracked = false

	pin:SetScript("OnEnter", QG.OnEnter)
	pin:SetScript("OnLeave", function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
	pin:SetScript("OnHide", function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
	pin:SetScript("OnClick", QG.OnClick)

	return pin
end

QG.ICON_SHIFT = {
	[REPEATABLE_ATLAS] = 0.1
}

QG.SOURCE_ICON_SCALE = 0.72
function QG.SetPinIcon(pin, atlas, fallback, scale)
	local key = atlas or fallback
	if pin.iconKey == key then return end
	pin.iconKey = key
	pin.iconScale = scale or 1
	if atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		pin.icon:SetAtlas(atlas)
		pin.iconShift = QG.ICON_SHIFT[atlas] or 0
	else
		pin.icon:SetTexCoord(0, 1, 0, 1)
		pin.icon:SetTexture(fallback)
		pin.iconShift = 0
	end
end

function QG.GetClusterTurnInKind(cluster)
	local best = nil
	local maxKind = MapUtils.QUEST_MAX_PIN_KIND or 5
	for _, spot in ipairs(cluster.spots) do
		if spot.turnins ~= nil then
			for _, questID in ipairs(spot.turnins) do
				local kind = MapUtils:GetQuestPinKind(questID, INFO[questID], true)
				if best == nil or kind > best then best = kind end
				if best == maxKind then return best end
			end
		end
	end

	return best
end

function QG.GetClusterStartPriority(cluster)
	local best = 0
	local hasDaily = false
	local maxPriority = (MapUtils.QUEST_MAX_PIN_KIND or 5) + 2
	for _, spot in ipairs(cluster.spots) do
		if spot.quests ~= nil then
			for _, questID in ipairs(spot.quests) do
				local quest = INFO[questID]
				local kind = MapUtils:GetQuestPinKind(questID, quest, true)
				local priority = kind > 0 and (kind + 2) or (quest and QG.IsRepeatable(questID, quest) and 1 or 2)
				if priority == 1 and QG.IsDaily(quest) then hasDaily = true end
				if priority > best then best = priority end
				if best == maxPriority then return maxPriority, false end
			end
		end
	end

	return best, best == 1 and hasDaily
end

QG.SOURCE_ICONS = {}
for _, source in ipairs({"item", "object"}) do
	local base = "Interface\\AddOns\\MapUtils\\media\\quest_" .. source .. "_"
	QG.SOURCE_ICONS[source] = {
		[1] = base .. "repeatable",
		[2] = base .. "start",
		[3] = base .. "cloth",
		[4] = base .. "event",
		[5] = base .. "pvp",
		[6] = base .. "dungeon",
		[7] = base .. "raid"
	}
end

function QG.GetClusterSource(cluster)
	local source = nil
	for _, spot in ipairs(cluster.spots) do
		if spot.quests ~= nil then
			local kind = spot.giver[6]
			if kind == nil then return nil end
			if kind == QG.KIND_OBJECT then
				source = source or "object"
			else
				source = "item"
			end
		end
	end

	return source
end

function QG.GetClusterChainInstanceKind(cluster)
	local best = 0
	for _, spot in ipairs(cluster.spots) do
		if spot.quests ~= nil then
			for _, questID in ipairs(spot.quests) do
				local kind = QG.GetChainInstanceKind(questID, INFO[questID])
				if kind > best then best = kind end
				if best == 2 then return 2 end
			end
		end
	end

	return best
end

function QG.HidePins()
	for _, pin in ipairs(pins) do
		pin:Hide()
		pin.cluster = nil
	end

	if QG.waypointHidden then QG.SetWaypointPinsHidden(false) end
	layoutKey = nil
	QG.stylesDirty = true
end

QG.clusterPool = {}
local function InsertClusterInCell(grid, key, cluster)
	cluster.cellKey = key
	cluster.nextInCell = grid[key]
	grid[key] = cluster
end

local function RemoveClusterFromCell(grid, cluster)
	local key = cluster.cellKey
	if key == nil then return end
	local head = grid[key]
	if head == cluster then
		grid[key] = cluster.nextInCell
	else
		local prev = head
		while prev ~= nil do
			if prev.nextInCell == cluster then
				prev.nextInCell = cluster.nextInCell
				break
			end
			prev = prev.nextInCell
		end
	end
	cluster.cellKey = nil
	cluster.nextInCell = nil
end

local function MergeNeighborCell(grid, pool, a, cellKey, width, height, limitSquared)
	local didMerge = false
	local b = grid[cellKey]
	while b ~= nil do
		local nextB = b.nextInCell
		if b ~= a and not b.dead then
			local dpx, dpy = (a.x - b.x) * width, (a.y - b.y) * height
			if dpx * dpx + dpy * dpy < limitSquared then
				local count = a.count + b.count
				a.x = (a.x * a.count + b.x * b.count) / count
				a.y = (a.y * a.count + b.y * b.count) / count
				a.count = count
				local aSpots = a.spots
				local bSpots = b.spots
				for s = 1, #bSpots do
					aSpots[#aSpots + 1] = bSpots[s]
				end

				RemoveClusterFromCell(grid, b)
				b.dead = true
				pool[#pool + 1] = b
				didMerge = true
			end
		end

		b = nextB
	end

	return didMerge
end

local function MergeNeighborCells(grid, pool, a, width, height, limitSquared)
	local acx, acy = a.cx, a.cy
	local didMerge = false
	for dx = -1, 1 do
		for dy = -1, 1 do
			if MergeNeighborCell(grid, pool, a, (acx + dx) * 100000 + (acy + dy), width, height, limitSquared) then didMerge = true end
		end
	end

	return didMerge
end

function QG.BuildClusters(width, height, limit)
	local pool = QG.clusterPool
	for i = #clusters, 1, -1 do
		local c = clusters[i]
		c.cellKey = nil
		c.nextInCell = nil
		c.dead = nil
		pool[#pool + 1] = c
		clusters[i] = nil
	end

	wipe(cells)
	local invLimit = 1 / limit
	local scaleX = width * invLimit
	local scaleY = height * invLimit
	for _, spot in ipairs(spots) do
		local cx = math.floor(spot.x * scaleX)
		local cy = math.floor(spot.y * scaleY)
		local key = cx * 100000 + cy
		local cluster = cells[key]
		if cluster == nil then
			cluster = pool[#pool]
			if cluster ~= nil then
				pool[#pool] = nil
				cluster.x, cluster.y, cluster.count = 0, 0, 0
				cluster.dead = nil
				wipe(cluster.spots)
			else
				cluster = {
					["x"] = 0,
					["y"] = 0,
					["count"] = 0,
					["spots"] = {}
				}
			end

			cluster.cx = cx
			cluster.cy = cy
			InsertClusterInCell(cells, key, cluster)
			clusters[#clusters + 1] = cluster
		end

		local n = cluster.count + 1
		cluster.x = (cluster.x * cluster.count + spot.x) / n
		cluster.y = (cluster.y * cluster.count + spot.y) / n
		cluster.count = n
		cluster.spots[#cluster.spots + 1] = spot
	end

	local limitSquared = limit * limit
	local merged = true
	while merged do
		merged = false
		local i = 1
		while i <= #clusters do
			local a = clusters[i]
			if a.dead then
				clusters[i] = clusters[#clusters]
				clusters[#clusters] = nil
			else
				local didMerge = MergeNeighborCells(cells, pool, a, width, height, limitSquared)
				if didMerge then
					merged = true
					local ncx = math.floor(a.x * scaleX)
					local ncy = math.floor(a.y * scaleY)
					local nkey = ncx * 100000 + ncy
					if nkey ~= a.cellKey then
						RemoveClusterFromCell(cells, a)
						a.cx = ncx
						a.cy = ncy
						InsertClusterInCell(cells, nkey, a)
					end
				end

				i = i + 1
			end
		end
	end

	for i = #clusters, 1, -1 do
		if clusters[i].dead then
			clusters[i] = clusters[#clusters]
			clusters[#clusters] = nil
		end
	end
end

function QG.Layout(canvas)
	if layoutKey ~= nil and MapUtils.IsSmoothZooming ~= nil and MapUtils:IsSmoothZooming() then return end
	local scale = canvas:GetScale()
	local width, height = canvas:GetWidth(), canvas:GetHeight()
	if scale == nil or scale <= 0 or width <= 0 or height <= 0 then return end
	local factor = MapUtils:GetPinSizeFactor("QUESTGIVERWORLDMAPPINS")
	local key = format("%s|%s|%s|%d|%s", scale, width, height, #spots, factor)
	if key == layoutKey then return end
	layoutKey = key
	local size = ICON_SIZE / scale * factor
	QG.BuildClusters(width, height, size)
	local level = canvas:GetFrameLevel() + PIN_LEVEL
	for index, cluster in ipairs(clusters) do
		local pin = pins[index]
		if pin == nil then
			pin = QG.CreatePin(canvas)
			pins[index] = pin
		end

		pin.cluster = cluster
		local turnInKind = QG.GetClusterTurnInKind(cluster)
		local ringKind = 0
		if turnInKind ~= nil then
			local turnInIcon = MapUtils.QUEST_KIND_TURNIN_ICONS and MapUtils.QUEST_KIND_TURNIN_ICONS[turnInKind]
			if turnInIcon ~= nil then
				QG.SetPinIcon(pin, nil, turnInIcon)
			else
				QG.SetPinIcon(pin, TURNIN_ATLAS, TURNIN_FILE)
			end
		else
			local priority, isDaily = QG.GetClusterStartPriority(cluster)
			local source = QG.GetClusterSource(cluster)
			local startIcon = priority >= 3 and MapUtils.QUEST_KIND_START_ICONS and MapUtils.QUEST_KIND_START_ICONS[priority - 2] or nil
			if source ~= nil then
				QG.SetPinIcon(pin, nil, QG.SOURCE_ICONS[source][priority] or QG.SOURCE_ICONS[source][2], QG.SOURCE_ICON_SCALE)
				if priority <= 5 then ringKind = QG.GetClusterChainInstanceKind(cluster) end
			elseif startIcon ~= nil then
				QG.SetPinIcon(pin, nil, startIcon)
				if priority <= 5 then ringKind = QG.GetClusterChainInstanceKind(cluster) end
			elseif priority == 1 then
				QG.SetPinIcon(pin, isDaily and QG.DAILY_ATLAS or REPEATABLE_ATLAS, REPEATABLE_FILE)
				ringKind = QG.GetClusterChainInstanceKind(cluster)
			else
				QG.SetPinIcon(pin, ICON_ATLAS, ICON_FILE)
				ringKind = QG.GetClusterChainInstanceKind(cluster)
			end
		end

		pin.ringKind = ringKind
		QG.ApplyRingColor(pin)
		pin:SetSize(size, size)
		local circle = size * CIRCLE_SCALE
		pin.normal:SetSize(circle, circle)
		pin.pushed:SetSize(circle, circle)
		pin.highlight:SetSize(circle, circle)

		local iconSize = size * ICON_SCALE * (pin.iconScale or 1)
		pin.icon:SetSize(iconSize, iconSize)
		pin.icon:ClearAllPoints()
		pin.icon:SetPoint("CENTER", size * ICON_SCALE * (pin.iconShift or 0), 0)
		local extend = (circle - size) / 2
		pin:SetHitRectInsets(-extend, -extend, -extend, -extend)
		pin.baseLevel = level
		pin:SetFrameLevel(level)
		MapUtils:SetCanvasPinScale(pin, scale)
		pin:ClearAllPoints()
		pin:SetPoint("CENTER", canvas, "TOPLEFT", width * cluster.x, -height * cluster.y)
		pin:Show()
		if GameTooltip:IsOwned(pin) then QG.OnEnter(pin) end
	end

	for index = #clusters + 1, #pins do
		pins[index]:Hide()
		pins[index].cluster = nil
	end
end

QG.collectMaxAge = 600
QG.availableMaxAge = 600
function QG.GetLogSignature()
	QG.ReadLog()
	local logCount, logSum, doneCount, doneSum, nativeCount, nativeSum = 0, 0, 0, 0, 0, 0
	for questID in pairs(inLog) do
		logCount, logSum = logCount + 1, logSum + questID
	end

	for questID in pairs(complete) do
		doneCount, doneSum = doneCount + 1, doneSum + questID
		if nativeQuests.current[questID] then nativeCount, nativeSum = nativeCount + 1, nativeSum + questID end
	end

	return format("%d:%d:%d:%d:%d:%d", logCount, logSum, doneCount, doneSum, nativeCount, nativeSum)
end

function QG.Update()
	if MapUtils:UpdateVisibleQuestPins(nativeQuests) then dirty = true end
	local mapID = WorldMapFrame:GetMapID()
	local now = GetTime()
	local scope = MapUtils:IsPinScopeAzeroth(mapID)
	if scope ~= QG.scope then
		QG.scope = scope
		QG.collectSignature = nil
		dirty = true
		lastCollect = 0
	end

	local questieMask = QG.GetQuestieMask(QG.GetQuestieProfile())
	if questieMask ~= QG.questieMask then
		QG.questieMask = questieMask
		QG.collectSignature = nil
		dirty = true
		lastCollect = 0
	end

	if mapID ~= lastMapID or (dirty and now - lastCollect >= COLLECT_DELAY) then
		if mapID ~= lastMapID then QG.HidePins() end
		dirty = false
		lastCollect = now
		local signature = QG.GetLogSignature()
		if mapID ~= lastMapID or QG.stale or signature ~= QG.collectSignature or now - (QG.collectTime or 0) > QG.collectMaxAge then
			lastMapID = mapID
			layoutKey = nil
			QG.collectSignature = signature
			QG.collectTime = now
			QG.Collect(mapID)
		end
	end

	local canvas = WorldMapFrame:GetCanvas()
	if canvas then QG.Layout(canvas) end
	QG.UpdateStyles()
end

QG.warm = {budget = 2, delay = 1}
function QG.ScheduleWarm()
	local warm = QG.warm
	if warm.pending then return end
	warm.pending = true
	C_Timer.After(
		warm.delay,
		function()
			warm.pending = false
			QG.StartWarm()
		end
	)
end

function QG.StartWarm()
	if WorldMapFrame:IsShown() or InCombatLockdown() then return end
	local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or WorldMapFrame:GetMapID()
	if mapID == nil or not QG.IsShownOnMap(mapID) or not QG.showStarts then return end
	local questieMask = QG.GetQuestieMask(QG.GetQuestieProfile())
	if questieMask ~= QG.questieMask then
		QG.questieMask = questieMask
		QG.collectSignature = nil
	end

	QG.ReadPlayer()
	QG.ReadLog()
	QG.ReadSkills()
	local list = {}
	for _, source in ipairs(QG.GetSources(mapID)) do
		for _, giver in ipairs(GIVERS[source[1]] or {}) do
			tinsert(list, giver)
		end
	end

	local warm = QG.warm
	warm.list, warm.index, warm.available = list, 0, QG.GetAvailableCache()
	QG.StepWarm()
end

function QG.StepWarm()
	local warm = QG.warm
	if warm.list == nil then return end
	if WorldMapFrame:IsShown() or warm.available ~= QG.available then
		warm.list = nil

		return
	end

	local start = debugprofilestop()
	repeat
		warm.index = warm.index + 1
		local giver = warm.list[warm.index]
		if giver == nil then
			warm.list = nil

			return
		end

		for _, questID in ipairs(giver[3]) do
			local key = questID * 4 + (giver[4] or 0)
			if warm.available[key] == nil then
				local quest = INFO[questID]
				warm.available[key] = quest ~= nil and QG.IsAvailable(questID, quest, giver[4])
				if warm.available[key] and MapUtils.PrefetchQuestAndFollowUps ~= nil then
					MapUtils:PrefetchQuestAndFollowUps(questID, true, 8, QG.MatchesPlayer)
				end
			end
		end
	until debugprofilestop() - start >= warm.budget
	C_Timer.After(0, QG.StepWarm)
end

C_Timer.After(10, function() QG.ScheduleWarm() end)
if MapUtils.CanvasPinUpdaters ~= nil then tinsert(MapUtils.CanvasPinUpdaters, QG.Update) end
function MapUtils:RefreshQuestGivers()
	dirty = true
	QG.stale = true
	QG.staleBy = "refresh"
	QG.logDirty = true
	QG.skillsDirty = true
	QG.collectSignature = nil
	QG.sourceGiversKey = nil
	QG.minimapCacheKey = nil
	lastCollect = 0
	QG.HidePins()
end

QG.liveMetadataSeen = {}
QG.metadataRefreshPending = false
function QG.HasLiveMetadataChange(questID)
	local quest = INFO[questID]
	if quest == nil then return false end
	local staticFlags = quest[23] or 0
	if math.floor(staticFlags / 2) % 2 == 0 and MapUtils.IsPvPQuest ~= nil and MapUtils:IsPvPQuest(questID, quest, true) then return true end
	local staticInst = quest[22]
	if staticInst ~= 1 and staticInst ~= 2 and MapUtils.GetQuestInstanceKind ~= nil and MapUtils:GetQuestInstanceKind(questID, quest, true) ~= nil then return true end
	if quest[5] ~= 1 and MapUtils.IsEventQuest ~= nil and MapUtils:IsEventQuest(questID, quest, true) then return true end
	if quest[5] ~= 2 and quest[5] ~= 3 and not QG.HasBit(staticFlags, 1) and C_QuestLog and C_QuestLog.IsRepeatableQuest and C_QuestLog.IsRepeatableQuest(questID) == true then return true end

	return false
end

function MapUtils:OnQuestMetadataLoaded(questID)
	if type(questID) ~= "number" or questID <= 0 or QG.liveMetadataSeen[questID] then return false end
	if not QG.HasLiveMetadataChange(questID) then return false end
	QG.liveMetadataSeen[questID] = true
	dirty = true
	QG.stale = true
	QG.staleBy = "QUEST_DATA_LOAD_RESULT"
	QG.collectSignature = nil
	QG.sourceGiversKey = nil
	QG.minimapCacheKey = nil
	layoutKey = nil
	lastCollect = 0
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() and not QG.metadataRefreshPending then
		QG.metadataRefreshPending = true
		if C_Timer and C_Timer.After then
			C_Timer.After(
				0.1,
				function()
					QG.metadataRefreshPending = false
					if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then QG.Update() end
				end
			)
		else
			QG.metadataRefreshPending = false
			QG.Update()
		end
	end

	return true
end

updater:RegisterEvent("QUEST_LOG_UPDATE")
updater:RegisterEvent("QUEST_TURNED_IN")
updater:RegisterEvent("PLAYER_LEVEL_UP")
updater:RegisterEvent("MINIMAP_UPDATE_TRACKING")
updater:RegisterEvent("SKILL_LINES_CHANGED")
updater:RegisterEvent("UPDATE_FACTION")
updater:RegisterEvent("MODIFIER_STATE_CHANGED")
pcall(updater.RegisterEvent, updater, "LEARNED_SPELL_IN_SKILL_LINE")
pcall(updater.RegisterEvent, updater, "LEARNED_SPELL_IN_TAB")
pcall(updater.RegisterEvent, updater, "USER_WAYPOINT_UPDATED")
pcall(updater.RegisterEvent, updater, "SUPER_TRACKING_CHANGED")
updater:SetScript(
	"OnEvent",
	function(_, event)
		if event == "USER_WAYPOINT_UPDATED" or event == "SUPER_TRACKING_CHANGED" then
			QG.stylesDirty = true
			if WorldMapFrame:IsShown() then QG.UpdateStyles(true) end

			return
		end

		if event == "QUEST_LOG_UPDATE" then
			dirty = true
			QG.logDirty = true
			QG.minimapCacheKey = nil
			QG.ScheduleWarm()

			return
		end

		if event ~= "MODIFIER_STATE_CHANGED" then
			dirty = true
			QG.stale = true
			QG.staleBy = event
			QG.collectSignature = nil
			QG.sourceGiversKey = nil
			QG.minimapCacheKey = nil
			if event == "QUEST_TURNED_IN" then QG.logDirty = true end
			if event == "SKILL_LINES_CHANGED" or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "LEARNED_SPELL_IN_TAB" or event == "PLAYER_LEVEL_UP" then QG.skillsDirty = true end
			QG.ScheduleWarm()
			if event == "UPDATE_FACTION" then
				local hoveredPin = QG.hovered
				if hoveredPin and hoveredPin:IsShown() and GameTooltip:IsOwned(hoveredPin) then QG.OnEnter(hoveredPin) end
			end

			return
		end

		local pin = QG.hovered
		if pin and pin:IsShown() and GameTooltip:IsOwned(pin) then QG.OnEnter(pin) end
	end
)
updater:SetScript(
	"OnUpdate",
	MapUtils.Profile("questgivers OnUpdate", function(_, elapsed)
		elapsedTime = elapsedTime + elapsed
		if elapsedTime < 0.25 then return end
		elapsedTime = 0
		QG.Update()
	end)
)

WorldMapFrame:HookScript(
	"OnShow",
	function()
		dirty = true
		QG.stylesDirty = true
		elapsedTime = 0.25
	end
)

WorldMapFrame:HookScript("OnHide", QG.HidePins)

function QG.CleanMinimapLine(text)
	if type(text) ~= "string" or MapUtils:IsSecret(text) then return nil end
	local clean = string.gsub(text, "|T.-|t", "")
	clean = string.gsub(clean, "|A.-|a", "")
	clean = string.gsub(clean, "|c%x%x%x%x%x%x%x%x", "")
	clean = string.gsub(clean, "|r", "")
	clean = string.match(clean, "^%s*(.-)%s*$") or ""
	if clean == "" then return nil end

	return clean
end

function QG.SplitLines(str)
	local out = {}
	local start = 1
	while true do
		local pos = string.find(str, "\n", start, true)
		if pos == nil then
			tinsert(out, string.sub(str, start))
			break
		end

		tinsert(out, string.sub(str, start, pos - 1))
		start = pos + 1
	end

	return out
end

function QG.GetMinimapSearchMaps()
	local maps = {}
	local seen = {}
	local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local steps = 0
	while mapID ~= nil and mapID > 0 and not MapUtils:IsSecret(mapID) and not seen[mapID] and steps < 5 do
		seen[mapID] = true
		steps = steps + 1
		if GIVERS[mapID] ~= nil then tinsert(maps, mapID) end
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
		if info == nil or info.mapType == nil or (Enum and Enum.UIMapType and info.mapType <= Enum.UIMapType.Zone) then break end
		mapID = info.parentMapID
	end

	return maps
end

function QG.AddMinimapGiverQuests(cache, seenMap, name, quests)
	if type(name) ~= "string" or name == "" then return end
	local key = string.lower(name)
	local list = cache[key]
	if list == nil then
		list = {}
		cache[key] = list
		seenMap[key] = {}
	end

	QG.MergeUnique(list, seenMap[key], quests)
end

function QG.GetMinimapGiverLookup()
	QG.ReadLog()
	QG.ReadSkills()
	QG.ReadPlayer()
	local available = QG.GetAvailableCache()
	local maps = QG.GetMinimapSearchMaps()
	local key = (QG.availableKey or "") .. ":" .. (QG.availableGen or 0) .. ":" .. table.concat(maps, ",")
	local now = GetTime()
	if QG.minimapCache ~= nil and QG.minimapCacheKey == key and (not QG.minimapHasUnresolved or now - (QG.minimapCacheTime or 0) < 2) then return QG.minimapCache end
	local cache = {}
	local seenMap = {}
	local unresolved = false
	for _, mapID in ipairs(maps) do
		local active = QG.BuildSourceGivers(mapID, available, true, false)
		for _, item in ipairs(active) do
			local giver, quests = item[1], item[2]
			if quests ~= nil and (giver[6] == nil or giver[6] == QG.KIND_OBJECT) then
				QG.AddMinimapGiverQuests(cache, seenMap, giver[1], quests)
				if giver[11] ~= nil then
					local localName = QG.LocalName(giver[11], giver[1])
					if QG.localNames[giver[11]] == nil then unresolved = true end
					if localName ~= giver[1] then QG.AddMinimapGiverQuests(cache, seenMap, localName, quests) end
				end
			end
		end
	end

	QG.minimapCache = cache
	QG.minimapCacheKey = key
	QG.minimapHasUnresolved = unresolved
	QG.minimapCacheTime = now

	return cache
end

function QG.GetMinimapTooltipSignature(tooltip, prefix, numLines)
	local parts = {}
	local hasSecret = false
	for index = 1, numLines do
		local fs = _G[prefix .. "TextLeft" .. index]
		local text = fs ~= nil and fs:GetText() or nil
		if MapUtils:IsSecret(text) then
			hasSecret = true
		elseif type(text) == "string" then
			tinsert(parts, text)
		end
	end

	return table.concat(parts, "\0"), hasSecret
end

function QG.GetMinimapViewYards()
	if C_Minimap ~= nil and C_Minimap.GetViewRadius ~= nil then
		local radius = C_Minimap.GetViewRadius()
		if type(radius) == "number" and not MapUtils:IsSecret(radius) and radius > 0 then return radius * 2 end
	end

	if MapUtils.GetMinimapYards ~= nil then return MapUtils:GetMinimapYards() end

	return nil
end

function QG.GetMinimapCursorMapPos()
	local maps = QG.GetMinimapSearchMaps()
	local mapID = maps[1]
	if mapID == nil then return nil end
	local mapYards = QG.GetMapYards(mapID)
	local pos = mapYards and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
	if pos == nil then return nil end
	local px, py = pos:GetXY()
	if px == nil or py == nil or MapUtils:IsSecret(px) or MapUtils:IsSecret(py) then return nil end
	local viewYards = QG.GetMinimapViewYards()
	local width = Minimap:GetWidth()
	local centerX, centerY = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	if viewYards == nil or viewYards <= 0 or width == nil or width <= 0 or centerX == nil or centerY == nil or scale == nil or scale <= 0 then return nil end
	local cursorX, cursorY = GetCursorPosition()
	if cursorX == nil or cursorY == nil or MapUtils:IsSecret(cursorX) or MapUtils:IsSecret(cursorY) then return nil end
	local offsetX = cursorX / scale - centerX
	local offsetY = cursorY / scale - centerY
	local unitsPerYard = width / viewYards
	local a = offsetX / unitsPerYard
	local b = offsetY / unitsPerYard
	local facing = 0
	if GetPlayerFacing ~= nil and ((C_CVar and C_CVar.GetCVarBool and C_CVar.GetCVarBool("rotateMinimap")) or (GetCVar and GetCVar("rotateMinimap") == "1")) then
		local f = GetPlayerFacing()
		if type(f) == "number" and not MapUtils:IsSecret(f) then facing = f end
	end

	local cosF = math.cos(facing)
	local sinF = math.sin(facing)
	local dx = sinF * a + cosF * b
	local dy = sinF * b - cosF * a
	local cx = px - dy / mapYards[1]
	local cy = py - dx / mapYards[2]
	if cx < 0 or cx > 1 or cy < 0 or cy > 1 then return nil end

	return mapID, cx, cy, mapYards[1], mapYards[2], unitsPerYard, cursorX, cursorY
end

function QG.FindMinimapAtCursor(mapID, cx, cy, mapW, mapH, unitsPerYard)
	QG.ReadLog()
	QG.ReadSkills()
	QG.ReadPlayer()
	local hitPx = math.max(12, 6 * unitsPerYard)
	local hitSq = hitPx * hitPx
	local turnins = {}
	local seenTurnins = {}
	if C_QuestLog and C_QuestLog.GetQuestsOnMap and C_QuestLog.ReadyForTurnIn then
		for _, poi in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
			local qid = poi.questID
			if qid and not seenTurnins[qid] and not MapUtils:IsSecret(qid) and C_QuestLog.ReadyForTurnIn(qid) and type(poi.x) == "number" and type(poi.y) == "number" then
				local dx = (poi.x - cx) * mapW * unitsPerYard
				local dy = (poi.y - cy) * mapH * unitsPerYard
				local d2 = dx * dx + dy * dy
				if d2 <= hitSq then
					seenTurnins[qid] = true
					tinsert(turnins, {["questID"] = qid, ["dist"] = d2})
				end
			end
		end
	end

	local available = QG.GetAvailableCache()
	local active = QG.BuildSourceGivers(mapID, available, true, false)
	local giverQuests = {}
	local seenGiverQuests = {}
	for _, item in ipairs(active) do
		local giver, quests = item[1], item[2]
		if quests ~= nil and (giver[6] == nil or giver[6] == QG.KIND_OBJECT) then
			local coords = giver[2]
			for j = 1, #coords do
				local coord = coords[j]
				local gx = math.floor(coord / 1000) / 1000
				local gy = (coord % 1000) / 1000
				local dx = (gx - cx) * mapW * unitsPerYard
				local dy = (gy - cy) * mapH * unitsPerYard
				if dx * dx + dy * dy <= hitSq then
					QG.MergeUnique(giverQuests, seenGiverQuests, quests)
					break
				end
			end
		end
	end

	for _, giver in ipairs(GIVERS[mapID] or {}) do
		local ends = giver[5]
		if ends ~= nil and (giver[6] == nil or giver[6] == QG.KIND_OBJECT) then
			local hitDist = nil
			local coords = giver[2]
			for j = 1, #coords do
				local coord = coords[j]
				local dx = (math.floor(coord / 1000) / 1000 - cx) * mapW * unitsPerYard
				local dy = ((coord % 1000) / 1000 - cy) * mapH * unitsPerYard
				local d2 = dx * dx + dy * dy
				if d2 <= hitSq and (hitDist == nil or d2 < hitDist) then hitDist = d2 end
			end

			if hitDist ~= nil then
				for _, qid in ipairs(ends) do
					if complete[qid] and not seenTurnins[qid] then
						seenTurnins[qid] = true
						tinsert(turnins, {["questID"] = qid, ["dist"] = hitDist})
					end
				end
			end
		end
	end

	if #turnins > 1 then table.sort(turnins, function(a, b) return a.dist < b.dist end) end

	return turnins, giverQuests
end

function QG.EnhanceSecretMinimapTooltip(tooltip, prefix, numLines, skipShow)
	local mapID, cx, cy, mapW, mapH, unitsPerYard, cursorX, cursorY = QG.GetMinimapCursorMapPos()
	if mapID == nil then return end
	QG.lastMinimapCursorX, QG.lastMinimapCursorY = cursorX, cursorY
	local turnins, giverQuests = QG.FindMinimapAtCursor(mapID, cx, cy, mapW, mapH, unitsPerYard)
	if #turnins == 0 and #giverQuests == 0 then
		QG.minimapStamped = "none"
		QG.minimapExpectedLines = numLines

		return
	end

	QG.minimapBusy = true
	if #giverQuests > 0 then
		for _, questID in ipairs(giverQuests) do
			local quest = INFO[questID]
			if quest ~= nil then
				local qLine, qr, qg, qb, loaded = QG.FormatQuestLine(questID, quest, QG.INDENT)
				tooltip:AddLine(qLine, qr, qg, qb, true)
				if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
					local lineIndex = tooltip:NumLines()
					local qid, questData = questID, quest
					MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function() return (QG.FormatQuestLine(qid, questData, QG.INDENT)) end)
				end

				QG.AddQuestReputationLine(tooltip, questID, quest, QG.INDENT .. QG.INDENT)
			end
		end

		for _, item in ipairs(turnins) do
			local formatted, qr, qg, qb, loaded = QG.FormatTurnInLine(item.questID)
			tooltip:AddLine(QG.INDENT .. formatted, qr, qg, qb, true)
			if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
				local lineIndex = tooltip:NumLines()
				local qid = item.questID
				MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function() return QG.INDENT .. (QG.FormatTurnInLine(qid)) end)
			end

			QG.AddFollowUps(tooltip, item.questID, QG.INDENT, QG.CHAIN_INDENT, true)
		end
	else
		local first = turnins[1]
		local formatted, qr, qg, qb, loaded = QG.FormatTurnInLine(first.questID)
		local fs = numLines == 1 and _G[prefix .. "TextLeft1"] or nil
		local indent = QG.INDENT
		local firstLineIndex = 1
		if fs ~= nil and pcall(fs.SetText, fs, formatted) then
			pcall(fs.SetTextColor, fs, qr, qg, qb)
			indent = ""
		else
			tooltip:AddLine(indent .. formatted, qr, qg, qb, true)
			firstLineIndex = tooltip:NumLines()
		end

		if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
			local qid, lineIndent = first.questID, indent
			MapUtils:WatchQuestTitleLine(tooltip, qid, firstLineIndex, function() return lineIndent .. (QG.FormatTurnInLine(qid)) end)
		end

		QG.AddFollowUps(tooltip, first.questID, indent, indent .. "   ", true)

		for i = 2, #turnins do
			local line, r, g, b, itemLoaded = QG.FormatTurnInLine(turnins[i].questID)
			tooltip:AddLine(indent .. line, r, g, b, true)
			if not itemLoaded and MapUtils.WatchQuestTitleLine ~= nil then
				local lineIndex = tooltip:NumLines()
				local qid, lineIndent = turnins[i].questID, indent
				MapUtils:WatchQuestTitleLine(tooltip, qid, lineIndex, function() return lineIndent .. (QG.FormatTurnInLine(qid)) end)
			end

			QG.AddFollowUps(tooltip, turnins[i].questID, indent, indent .. "   ", true)
		end
	end

	if not skipShow then tooltip:Show() end
	QG.minimapStamped = "hit"
	QG.minimapExpectedLines = tooltip:NumLines() or numLines
	QG.minimapBusy = false
end

function QG.MakeFollowUpWatch(questID, quest, indent)
	return function() return (QG.FormatFollowUpLine(questID, quest, indent)) end
end

function QG.MakeQuestLineWatch(questID, quest, indent)
	return function() return (QG.FormatQuestLine(questID, quest, indent)) end
end

function QG.AppendMinimapGiverQuests(outLines, added, giverQuests)
	local changed = false
	for _, questID in ipairs(giverQuests) do
		local quest = INFO[questID]
		if quest ~= nil then
			local qLine, qr, qg, qb, loaded = QG.FormatQuestLine(questID, quest, QG.INDENT)
			local watchQid = not loaded and questID or nil
			local watchBuild = watchQid and QG.MakeQuestLineWatch(questID, quest, QG.INDENT) or nil
			local entry = {["text"] = qLine, ["r"] = qr, ["g"] = qg, ["b"] = qb, ["wrap"] = true, ["watchQuestID"] = watchQid, ["watchBuild"] = watchBuild}
			tinsert(outLines, entry)
			tinsert(added, entry)
			local repLine, rr, rg, rb = QG.GetQuestReputationLine(questID, quest, QG.INDENT .. QG.INDENT)
			if repLine ~= nil then
				local repEntry = {["text"] = repLine, ["r"] = rr, ["g"] = rg, ["b"] = rb, ["wrap"] = true}
				tinsert(outLines, repEntry)
				tinsert(added, repEntry)
			end

			changed = true
		end
	end

	return changed
end

function QG.EnhanceMinimapTooltip(tooltip, skipShow)
	if QG.minimapBusy or tooltip == nil or tooltip ~= GameTooltip or Minimap == nil then return end
	if not MapUtils:IsModuleEnabled("QUESTS") then return end
	local numLines = tooltip:NumLines()
	if numLines == nil or numLines <= 0 then return end
	local prefix = tooltip:GetName()
	if prefix == nil then return end
	local sig, hasSecret = QG.GetMinimapTooltipSignature(tooltip, prefix, numLines)
	if hasSecret then
		if QG.minimapStamped == "hit" and numLines >= (QG.minimapExpectedLines or 0) then return end
		QG.EnhanceSecretMinimapTooltip(tooltip, prefix, numLines, skipShow)

		return
	end

	if sig == "" or sig == QG.lastMinimapSig then return end
	local rawItems = {}
	local hasMultiPart = false
	for index = 1, numLines do
		local fs = _G[prefix .. "TextLeft" .. index]
		local raw = fs ~= nil and fs:GetText() or nil
		if type(raw) == "string" and not MapUtils:IsSecret(raw) then
			local r, g, b = fs:GetTextColor()
			local parts = QG.SplitLines(raw)
			if #parts > 1 then hasMultiPart = true end
			for _, part in ipairs(parts) do
				tinsert(rawItems, {["text"] = part, ["r"] = r, ["g"] = g, ["b"] = b, ["clean"] = QG.CleanMinimapLine(part), ["lineIndex"] = index})
			end
		end
	end

	if #rawItems == 0 then return end
	local giverLookup = QG.GetMinimapGiverLookup()
	local outLines = {}
	local changed = false
	local insertedMid = false
	local appendedAfterLast = nil
	for index, item in ipairs(rawItems) do
		local clean = item.clean
		if clean ~= nil and string.find(clean, "^%[%d+%]") == nil then
			local lower = string.lower(clean)
			local logEntry = QG.logByTitle[lower]
			local nextClean = rawItems[index + 1] and rawItems[index + 1].clean
			local hasQuestsBelow = nextClean ~= nil and string.find(nextClean, "^%[%d+%]") ~= nil
			local giverQuests = logEntry == nil and not hasQuestsBelow and giverLookup[lower] or nil
			if logEntry ~= nil then
				local formatted, qr, qg, qb, loaded = QG.FormatTurnInLine(logEntry.questID, logEntry.title, logEntry.level)
				local watchQid = not loaded and logEntry.questID or nil
				local watchBuild = watchQid and function() return (QG.FormatTurnInLine(logEntry.questID, logEntry.title, logEntry.level)) end or nil
				tinsert(outLines, {["text"] = formatted, ["r"] = qr, ["g"] = qg, ["b"] = qb, ["wrap"] = false, ["lineIndex"] = item.lineIndex, ["replaced"] = true, ["watchQuestID"] = watchQid, ["watchBuild"] = watchBuild})
				changed = true
				local followLines = logEntry.ready and QG.CollectFollowUpLines(logEntry.questID, "", QG.INDENT) or nil
				if followLines ~= nil then
					local addedFollows = {}
					for _, fl in ipairs(followLines) do
						local flWatch = fl.questID ~= nil and not fl.loaded and fl.questID or nil
						local flBuild = flWatch and QG.MakeFollowUpWatch(fl.questID, fl.quest, fl.indent) or nil
						local entry = {["text"] = fl.text, ["r"] = fl.r, ["g"] = fl.g, ["b"] = fl.b, ["wrap"] = false, ["watchQuestID"] = flWatch, ["watchBuild"] = flBuild}
						tinsert(outLines, entry)
						tinsert(addedFollows, entry)
					end
					if index < #rawItems then
						insertedMid = true
					else
						appendedAfterLast = addedFollows
					end
				end
			elseif giverQuests ~= nil and #giverQuests > 0 then
				tinsert(outLines, {["text"] = item.text, ["r"] = item.r, ["g"] = item.g, ["b"] = item.b, ["wrap"] = false, ["lineIndex"] = item.lineIndex})
				local added = {}
				if QG.AppendMinimapGiverQuests(outLines, added, giverQuests) then changed = true end
				if #added > 0 then
					if index < #rawItems then
						insertedMid = true
					else
						appendedAfterLast = added
					end
				end
			else
				tinsert(outLines, {["text"] = item.text, ["r"] = item.r, ["g"] = item.g, ["b"] = item.b, ["wrap"] = false, ["lineIndex"] = item.lineIndex})
			end
		else
			tinsert(outLines, {["text"] = item.text, ["r"] = item.r, ["g"] = item.g, ["b"] = item.b, ["wrap"] = false, ["lineIndex"] = item.lineIndex})
		end
	end

	if not changed or #outLines == 0 then
		QG.lastMinimapSig = sig

		return
	end

	QG.minimapBusy = true
	if not hasMultiPart and not insertedMid then
		for _, item in ipairs(outLines) do
			if item.replaced and item.lineIndex ~= nil then
				local fs = _G[prefix .. "TextLeft" .. item.lineIndex]
				if fs ~= nil then
					fs:SetText(item.text)
					fs:SetTextColor(item.r, item.g, item.b)
					if item.watchQuestID ~= nil and MapUtils.WatchQuestTitleLine ~= nil then
						MapUtils:WatchQuestTitleLine(tooltip, item.watchQuestID, item.lineIndex, item.watchBuild, QG.UpdateMinimapTooltipSig)
					end
				end
			end
		end

		if appendedAfterLast ~= nil then
			for _, item in ipairs(appendedAfterLast) do
				tooltip:AddLine(item.text, item.r, item.g, item.b, item.wrap)
				if item.watchQuestID ~= nil and MapUtils.WatchQuestTitleLine ~= nil then
					MapUtils:WatchQuestTitleLine(tooltip, item.watchQuestID, tooltip:NumLines(), item.watchBuild, QG.UpdateMinimapTooltipSig)
				end
			end
		end

		if not skipShow then tooltip:Show() end
	else
		tooltip:ClearLines()
		for i, item in ipairs(outLines) do
			if i == 1 then
				tooltip:SetText(item.text, item.r, item.g, item.b)
			else
				tooltip:AddLine(item.text, item.r, item.g, item.b, item.wrap)
			end

			if item.watchQuestID ~= nil and MapUtils.WatchQuestTitleLine ~= nil then
				MapUtils:WatchQuestTitleLine(tooltip, item.watchQuestID, i, item.watchBuild, QG.UpdateMinimapTooltipSig)
			end
		end

		if not skipShow then tooltip:Show() end
	end

	QG.lastMinimapSig = QG.GetMinimapTooltipSignature(tooltip, prefix, tooltip:NumLines() or 0)
	QG.minimapBusy = false
end

function QG.UpdateMinimapTooltipSig(tooltip)
	if tooltip == nil or QG.lastMinimapSig == nil then return end
	local prefix = tooltip:GetName()
	if prefix == nil then return end
	QG.lastMinimapSig = QG.GetMinimapTooltipSignature(tooltip, prefix, tooltip:NumLines() or 0)
end

function QG.ClearMinimapTooltipSig(tooltip)
	QG.lastMinimapSig = nil
	QG.minimapStamped = nil
	QG.minimapExpectedLines = 0
	QG.lastMinimapCursorX = nil
	QG.lastMinimapCursorY = nil
	if tooltip ~= nil then
		QG.unitStamped[tooltip] = nil
	else
		wipe(QG.unitStamped)
	end

	if MapUtils.ClearQuestTitleTooltip ~= nil then MapUtils:ClearQuestTitleTooltip(GameTooltip) end
end

MapUtils.HasQuestNpcTooltip = true
QG.UNIT_MAX_AVAILABLE = 12
QG.INCOMPLETE_FILE = "Interface\\GossipFrame\\IncompleteQuestIcon"
QG.UNIT_READY_COLOR = "|cff40ff40"
QG.UNIT_ACTIVE_COLOR = "|cffffd100"
QG.unitStamped = setmetatable({}, {__mode = "k"})

function QG.NpcIDFromGUID(guid)
	if type(guid) ~= "string" or MapUtils:IsSecret(guid) then return nil end
	local unitType, _, _, _, _, npcID = strsplit("-", guid)
	if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

	return tonumber(npcID)
end

function QG.GetUnitNpcID(tooltip, data)
	if type(data) == "table" then
		local npcID = QG.NpcIDFromGUID(data.guid)
		if npcID ~= nil then return npcID end
	end

	if tooltip.GetUnit ~= nil then
		local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
		if ok and type(unit) == "string" and not MapUtils:IsSecret(unit) and UnitGUID ~= nil then
			local okGuid, guid = pcall(UnitGUID, unit)
			if okGuid then return QG.NpcIDFromGUID(guid) end
		end
	end

	return nil
end

function QG.GetNpcIndex()
	if QG.byNpcID ~= nil then return QG.byNpcID end
	local byNpc = {}
	for _, rows in pairs(GIVERS) do
		for _, giver in ipairs(rows) do
			local ref = giver[11]
			if type(ref) == "number" and ref > 0 and giver[6] == nil then
				local entry = byNpc[ref]
				if entry == nil then
					entry = {
						["side"] = giver[4],
						["starts"] = {},
						["turnins"] = {},
						["seenStarts"] = {},
						["seenTurnins"] = {},
					}
					byNpc[ref] = entry
				elseif entry.side ~= giver[4] then
					entry.side = nil
				end

				QG.MergeUnique(entry.starts, entry.seenStarts, giver[3])
				QG.MergeUnique(entry.turnins, entry.seenTurnins, giver[5])
			end
		end
	end

	for _, entry in pairs(byNpc) do
		entry.seenStarts = nil
		entry.seenTurnins = nil
	end

	QG.byNpcID = byNpc

	return byNpc
end

function QG.IsNpcQuestAvailable(questID, quest, giverSide)
	if quest == nil then return false end
	if inLog[questID] or quest[2] > player.level then return false end
	local level = QG.GetLevel(quest)
	if quest[2] <= 1 and level - player.level >= 10 then return false end
	if not player.showLowLevel then
		if player.level - level > player.green then return false end
		if GetQuestDifficultyColor and QuestDifficultyColors and QuestDifficultyColors.trivial and GetQuestDifficultyColor(level) == QuestDifficultyColors.trivial then return false end
	end

	if quest[6] and player.level > quest[6] then return false end
	if player.side ~= 0 and ((quest[4] and quest[4] ~= player.side) or (giverSide and giverSide ~= player.side)) then return false end
	if quest[5] == 1 and not enabledCategories[1] then return false end
	if quest[7] and player.race and not QG.HasBit(quest[7], player.race) then return false end
	if quest[8] and player.class and not QG.HasBit(quest[8], player.class) then return false end
	if QG.IsDone(questID) then return false end
	if quest[9] and not QG.AllDone(quest[9]) then return false end
	if quest[10] and not QG.AnyDone(quest[10]) then return false end
	if quest[11] and QG.AnyTaken(quest[11]) then return false end
	if quest[12] and (inLog[quest[12]] or QG.IsDone(quest[12])) then return false end
	if quest[13] and (skills[quest[13][1]] or -1) < quest[13][2] then return false end
	if QG.hideReputation ~= false and quest[14] and not QG.MeetsMinRep(quest) and not QG.IsInstanceOrPreQuest(questID, quest) then return false end
	if quest[15] and not QG.MeetsMaxRep(quest) then return false end
	if quest[16] and QG.KnowsSpell(math.abs(quest[16])) ~= (quest[16] > 0) then return false end
	if quest[17] and not inLog[quest[17]] then return false end

	return true
end

function QG.GetUnitStartIcon(questID, quest)
	local kind = MapUtils:GetQuestPinKind(questID, quest, true)
	local startIcon = MapUtils.QUEST_KIND_START_ICONS and MapUtils.QUEST_KIND_START_ICONS[kind]
	if startIcon ~= nil then return startIcon, false end
	if quest ~= nil and QG.IsRepeatable(questID, quest) then
		if not QG.IsDaily(quest) and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(QG.REPEATABLE_TOOLTIP_ATLAS) then return QG.REPEATABLE_TOOLTIP_ATLAS, true end

		return REPEATABLE_FILE, false
	end

	return ICON_FILE, false
end

function QG.GetUnitTurnInIcon(questID, quest, ready)
	if not ready then return QG.INCOMPLETE_FILE, false end
	local kind = MapUtils:GetQuestPinKind(questID, quest, true)
	local turnInIcon = MapUtils.QUEST_KIND_TURNIN_ICONS and MapUtils.QUEST_KIND_TURNIN_ICONS[kind]
	if turnInIcon ~= nil then return turnInIcon, false end

	return TURNIN_FILE, false
end

function QG.FormatUnitIcon(path, isAtlas)
	if isAtlas then
		if CreateAtlasMarkup ~= nil then return CreateAtlasMarkup(path, 14, 14) .. " " end

		return "|A:" .. path .. ":14:14|a "
	end

	return "|T" .. path .. ":14:14:0:0|t "
end

function QG.SortUnitQuests(a, b)
	local qa, qb = INFO[a], INFO[b]
	local la = qa ~= nil and QG.GetLevel(qa) or 0
	local lb = qb ~= nil and QG.GetLevel(qb) or 0
	if la ~= lb then return la < lb end

	return a < b
end

function QG.CollectUnitQuests(npcID)
	local entry = QG.GetNpcIndex()[npcID]
	if entry == nil then return nil, nil, nil end
	QG.ReadLog()
	QG.ReadSkills()
	QG.ReadPlayer()
	local readyTurnins, activeTurnins, available = {}, {}, {}
	for _, questID in ipairs(entry.turnins) do
		if complete[questID] then
			tinsert(readyTurnins, questID)
		elseif inLog[questID] then
			tinsert(activeTurnins, questID)
		end
	end

	for _, questID in ipairs(entry.starts) do
		local quest = INFO[questID]
		if quest ~= nil and QG.IsNpcQuestAvailable(questID, quest, entry.side) then tinsert(available, questID) end
	end

	if #available > 1 then available = QG.DedupeExclusiveQuests(available) end
	if #readyTurnins == 0 and #activeTurnins == 0 and #available == 0 then return nil, nil, nil end
	if #readyTurnins > 1 then table.sort(readyTurnins, QG.SortUnitQuests) end
	if #activeTurnins > 1 then table.sort(activeTurnins, QG.SortUnitQuests) end
	if #available > 1 then table.sort(available, QG.SortUnitQuests) end

	return readyTurnins, activeTurnins, available
end

function QG.MakeUnitTurnInWatch(questID, fallbackTitle, iconPrefix)
	return function() return iconPrefix .. (QG.FormatTurnInLine(questID, fallbackTitle)) end
end

function QG.OnTooltipSetUnit(tooltip, data)
	if tooltip == nil or (tooltip.IsForbidden ~= nil and tooltip:IsForbidden()) then return end
	if tooltip ~= GameTooltip then return end
	if not MapUtils:IsModuleEnabled("QUESTS") or not MapUtils:GetConfig("QUESTNPCTOOLTIP", true) then return end
	if QG.unitStamped[tooltip] then return end
	local npcID = QG.GetUnitNpcID(tooltip, data)
	if npcID == nil then return end
	local readyTurnins, activeTurnins, available = QG.CollectUnitQuests(npcID)
	if readyTurnins == nil then return end
	QG.unitStamped[tooltip] = true
	local addonIcon = MapUtils.GetAddonIcon and MapUtils:GetAddonIcon()
	local headerPrefix = addonIcon and ("|T" .. addonIcon .. ":14:14:0:0|t ") or ""
	tooltip:AddLine(headerPrefix .. MapUtils:Trans("LID_QUESTS"), 1, 0.82, 0)
	local readyLabel = QG.UNIT_READY_COLOR .. MapUtils:Trans("LID_QUESTITEMREADY") .. "|r"
	for _, questID in ipairs(readyTurnins) do
		local quest = INFO[questID]
		local fallbackTitle = quest and quest[3] or nil
		local iconPrefix = QG.INDENT .. QG.FormatUnitIcon(QG.GetUnitTurnInIcon(questID, quest, true))
		local line, r, g, b, loaded = QG.FormatTurnInLine(questID, fallbackTitle)
		tooltip:AddDoubleLine(iconPrefix .. line, readyLabel, r, g, b, 0.25, 1, 0.25)
		if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
			MapUtils:WatchQuestTitleLine(tooltip, questID, tooltip:NumLines(), QG.MakeUnitTurnInWatch(questID, fallbackTitle, iconPrefix))
		end

		QG.AddFollowUps(tooltip, questID, QG.CHAIN_INDENT, QG.CHAIN_INDENT .. QG.INDENT, true)
	end

	local activeLabel = QG.UNIT_ACTIVE_COLOR .. MapUtils:Trans("LID_QUESTITEMACTIVE") .. "|r"
	for _, questID in ipairs(activeTurnins) do
		local quest = INFO[questID]
		local fallbackTitle = quest and quest[3] or nil
		local iconPrefix = QG.INDENT .. QG.FormatUnitIcon(QG.GetUnitTurnInIcon(questID, quest, false))
		local line, r, g, b, loaded = QG.FormatTurnInLine(questID, fallbackTitle)
		tooltip:AddDoubleLine(iconPrefix .. line, activeLabel, r, g, b, 1, 0.82, 0)
		if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
			MapUtils:WatchQuestTitleLine(tooltip, questID, tooltip:NumLines(), QG.MakeUnitTurnInWatch(questID, fallbackTitle, iconPrefix))
		end
	end

	local shown = 0
	local overflow = 0
	for _, questID in ipairs(available) do
		if shown < QG.UNIT_MAX_AVAILABLE then
			shown = shown + 1
			local quest = INFO[questID]
			local iconPrefix = QG.INDENT .. QG.FormatUnitIcon(QG.GetUnitStartIcon(questID, quest))
			local line, r, g, b, loaded = QG.FormatQuestLine(questID, quest, iconPrefix)
			tooltip:AddLine(line, r, g, b, true)
			if not loaded and MapUtils.WatchQuestTitleLine ~= nil then
				MapUtils:WatchQuestTitleLine(tooltip, questID, tooltip:NumLines(), QG.MakeQuestLineWatch(questID, quest, iconPrefix))
			end

			QG.AddQuestReputationLine(tooltip, questID, quest, QG.CHAIN_INDENT)
		else
			overflow = overflow + 1
		end
	end

	if overflow > 0 then tooltip:AddLine(QG.INDENT .. "+" .. overflow, 0.6, 0.6, 0.6) end
end

function QG.OnMinimapTooltipPostCall(tooltip)
	QG.minimapStamped = nil
	QG.minimapExpectedLines = 0
	QG.minimapPostCallDone = true
	QG.EnhanceMinimapTooltip(tooltip, true)
end

function QG.OnMinimapTooltipHover(tooltip)
	if QG.minimapBusy or tooltip ~= GameTooltip or Minimap == nil or not tooltip:IsShown() or not Minimap:IsMouseOver() then return end
	local owner = tooltip:GetOwner()
	if owner ~= Minimap and owner ~= UIParent then return end
	if QG.minimapStamped == "none" then
		local cx, cy = GetCursorPosition()
		if cx ~= nil and cy ~= nil and QG.lastMinimapCursorX ~= nil and math.abs(cx - QG.lastMinimapCursorX) < 3 and math.abs(cy - QG.lastMinimapCursorY) < 3 then return end
		QG.minimapStamped = nil
	elseif QG.minimapStamped == "hit" and (tooltip:NumLines() or 0) < (QG.minimapExpectedLines or 0) then
		QG.minimapStamped = nil
	end

	QG.EnhanceMinimapTooltip(tooltip, false)
end

if GameTooltip ~= nil then
	if GameTooltip:HasScript("OnHide") then GameTooltip:HookScript("OnHide", QG.ClearMinimapTooltipSig) end
	if GameTooltip:HasScript("OnTooltipCleared") then GameTooltip:HookScript("OnTooltipCleared", QG.ClearMinimapTooltipSig) end
	if TooltipDataProcessor ~= nil and TooltipDataProcessor.AddTooltipPostCall ~= nil and Enum ~= nil and Enum.TooltipDataType ~= nil and Enum.TooltipDataType.MinimapMouseover ~= nil then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.MinimapMouseover, QG.OnMinimapTooltipPostCall)
	end

	if GameTooltip.SetMinimapMouseover ~= nil then
		hooksecurefunc(GameTooltip, "SetMinimapMouseover", MapUtils.Profile("questgivers minimap tooltip", function(tooltip)
			if QG.minimapPostCallDone then
				QG.minimapPostCallDone = nil
				if tooltip:IsShown() then tooltip:Show() end

				return
			end

			QG.minimapStamped = nil
			QG.EnhanceMinimapTooltip(tooltip, false)
		end))
	end

	if GameTooltip:HasScript("OnTooltipSetUnit") then
		GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip) QG.OnTooltipSetUnit(tooltip) end)
	elseif TooltipDataProcessor ~= nil and TooltipDataProcessor.AddTooltipPostCall ~= nil and Enum ~= nil and Enum.TooltipDataType ~= nil and Enum.TooltipDataType.Unit ~= nil then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data) QG.OnTooltipSetUnit(tooltip, data) end)
	end

	if GameTooltip:HasScript("OnShow") then GameTooltip:HookScript("OnShow", QG.OnMinimapTooltipHover) end
	if GameTooltip:HasScript("OnUpdate") then GameTooltip:HookScript("OnUpdate", QG.OnMinimapTooltipHover) end
end

if EventRegistry ~= nil and EventRegistry.RegisterCallback ~= nil then
	pcall(EventRegistry.RegisterCallback, EventRegistry, "MapCanvas.QuestPin.OnEnter", MapUtils.Profile("questgivers questpin tooltip", function(_, _, questID)
		if not MapUtils:IsModuleEnabled("QUESTS") then return end
		if GameTooltip == nil or not GameTooltip:IsShown() then return end
		if type(questID) ~= "number" or MapUtils:IsSecret(questID) then return end
		if C_QuestLog == nil or C_QuestLog.ReadyForTurnIn == nil or not C_QuestLog.ReadyForTurnIn(questID) then return end
		if QG.AddFollowUps(GameTooltip, questID, "", QG.INDENT, true) then GameTooltip:Show() end
	end), MapUtils)
end

MapUtils.ProfileTable("QG", QG)
