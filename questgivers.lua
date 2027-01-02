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
			if info and not info.isHeader and info.questID and not MapUtils:IsSecret(info.questID) then
				inLog[info.questID] = true
				local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID)
				if done == nil then done = info.isComplete end
				local ready = not MapUtils:IsSecret(done) and (done == true or done == 1)
				if ready then complete[info.questID] = true end
				local title = info.title
				if type(title) == "string" and not MapUtils:IsSecret(title) and title ~= "" then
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
			if not isHeader and questID and not MapUtils:IsSecret(questID) then
				inLog[questID] = true
				local ready = not MapUtils:IsSecret(isComplete) and (isComplete == 1 or isComplete == true)
				if ready then complete[questID] = true end
				if type(title) == "string" and not MapUtils:IsSecret(title) and title ~= "" then
					local key = string.lower(title)
					local prev = QG.logByTitle[key]
					if prev == nil or (ready and not prev.ready) then
						QG.logByTitle[key] = {
							["questID"] = questID,
							["title"] = title,
							["level"] = type(level) == "number" and not MapUtils:IsSecret(level) and level or nil,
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

function QG.FindLowLevelTrackingIndex()
	if C_Minimap == nil or C_Minimap.GetNumTrackingTypes == nil or C_Minimap.GetTrackingInfo == nil then return nil end
	local filterID = Enum and Enum.MinimapTrackingFilter and Enum.MinimapTrackingFilter.TrivialQuests
	local count = C_Minimap.GetNumTrackingTypes()
	if type(count) ~= "number" or MapUtils:IsSecret(count) then return nil end
	for index = 1, count do
		local info = C_Minimap.GetTrackingInfo(index)
		if type(info) == "table" and not MapUtils:IsSecret(info) and (canaccesstable == nil or canaccesstable(info)) then
			local filter = filterID and C_Minimap.GetTrackingFilter and C_Minimap.GetTrackingFilter(index)
			local filterMatch = type(filter) == "table" and not MapUtils:IsSecret(filter) and (canaccesstable == nil or canaccesstable(filter)) and not MapUtils:IsSecret(filter.filterID) and filter.filterID == filterID
			local nameMatch = MINIMAP_TRACKING_TRIVIAL_QUESTS ~= nil and not MapUtils:IsSecret(info.name) and info.name == MINIMAP_TRACKING_TRIVIAL_QUESTS
			if filterMatch or nameMatch then return index, info end
		end
	end

	return nil
end

function QG.TracksLowLevelQuests()
	if C_Minimap ~= nil and C_Minimap.SetTracking ~= nil then
		local idx, info = QG.FindLowLevelTrackingIndex()
		if idx ~= nil and info ~= nil then
			local filterID = Enum and Enum.MinimapTrackingFilter and Enum.MinimapTrackingFilter.TrivialQuests
			if filterID ~= nil and C_Minimap.IsFilteredOut ~= nil then
				local filtered = C_Minimap.IsFilteredOut(filterID)
				if not MapUtils:IsSecret(filtered) and type(filtered) == "boolean" then return not filtered end
			end

			return not MapUtils:IsSecret(info.active) and info.active == true
		end
	end

	return MapUtils:GetConfig("QUESTGIVERLOWLEVEL", false) == true
end

function MapUtils:IsLowLevelQuestsShown()
	return QG.TracksLowLevelQuests()
end

function MapUtils:SetLowLevelQuestsShown(value, ensurePins)
	local target = value == true
	local idx = QG.FindLowLevelTrackingIndex()
	local setViaBlizzard = false
	if idx ~= nil and C_Minimap ~= nil and C_Minimap.SetTracking ~= nil then
		setViaBlizzard = pcall(C_Minimap.SetTracking, idx, target) == true
	end

	if not setViaBlizzard then
		MAUTTAB = MAUTTAB or {}
		MapUtils:SV(MAUTTAB, "QUESTGIVERLOWLEVEL", target)
	end

	local effective = setViaBlizzard and QG.TracksLowLevelQuests() or target
	if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox("QUESTGIVERLOWLEVEL", effective) end
	if effective and ensurePins then QG.EnsurePinsEnabled() end
	if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
	MapUtils:RefreshQuestGivers()
	if MapUtils.InvalidateMapSearchQuests ~= nil then MapUtils:InvalidateMapSearchQuests() end
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then QG.Update() end
end

function QG.ReadPlayer()
	player.showLowLevel = QG.TracksLowLevelQuests()
	player.level = UnitLevel("player") or 1
	local faction = UnitFactionGroup("player")
	if MapUtils:IsSecret(faction) then faction = nil end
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
	if QG.IsIgnored(questID) then return false end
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
	if quest[27] and QG.IsDone(quest[27]) then return false end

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
	local questsEnabled = MapUtils.IsModuleEnabled == nil or MapUtils:IsModuleEnabled("QUESTS")
	QG.showStarts = MapUtils:IsPinShownOnMap("QUESTGIVERWORLDMAPPINS", true, mapID) and not QG.QuestieShowsAllStarts(profile)
	QG.showEnds = questsEnabled and MapUtils:GetQuestTurnInDefault() and MapUtils:GetConfig("QUESTGIVERTURNIN", true) == true and not QG.QuestieShowsTurnIns(profile)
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

	key = key .. (QG.showPvP and "1" or "0") .. (QG.showCloth and "1" or "0") .. (QG.showNormal and "1" or "0") .. (QG.showDungeon and "1" or "0") .. (QG.showRaid and "1" or "0") .. (QG.hideReputation and "1" or "0") .. (player.showLowLevel and "1" or "0") .. ":" .. (QG.questieMask or -1) .. ":" .. tostring(QG.ignoredGen or 0)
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
					spot.quests = spotQuests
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
	if type(title) == "string" and not MapUtils:IsSecret(title) and title ~= "" then return title, true end

	return fallback, false
end

function QG.GetQuestColor(questID, quest)
	if MapUtils.GetQuestTypeColor ~= nil then return MapUtils:GetQuestTypeColor(questID, quest) end
	local kind = MapUtils:GetQuestPinKind(questID, quest, true)
	local color = MapUtils.QUEST_KIND_COLORS and MapUtils.QUEST_KIND_COLORS[kind]
	if color then return color end
	if quest and QG.IsRepeatable(questID, quest) then return REPEATABLE_COLOR end

	return MapUtils.QUEST_NORMAL_COLOR or "|cffffd100"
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

function QG.FormatPreQuestTags(questID, quest, ownKind, dimmed)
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
	local dungeonColor = dimmed and MapUtils:DimColorHex(MapUtils.QUEST_DUNGEON_COLOR) or MapUtils.QUEST_DUNGEON_COLOR
	local raidColor = dimmed and MapUtils:DimColorHex(MapUtils.QUEST_RAID_COLOR) or MapUtils.QUEST_RAID_COLOR
	local tag = ""
	if #dungeonNames > 0 then
		tag = tag .. " " .. dungeonColor .. "(" .. MapUtils:Trans(PREQUEST_TAGS[1]) .. ": " .. table.concat(dungeonNames, ", ") .. ")|r"
	elseif ownKind == nil and #entry.dungeons > 0 and #entry.raids == 0 then
		tag = tag .. " " .. dungeonColor .. "(" .. MapUtils:Trans(PREQUEST_TAGS[1]) .. ")|r"
	end

	if #raidNames > 0 then
		tag = tag .. " " .. raidColor .. "(" .. MapUtils:Trans(PREQUEST_TAGS[2]) .. ": " .. table.concat(raidNames, ", ") .. ")|r"
	elseif ownKind == nil and #entry.raids > 0 then
		tag = tag .. " " .. raidColor .. "(" .. MapUtils:Trans(PREQUEST_TAGS[2]) .. ")|r"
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
		if type(data) == "table" and not MapUtils:IsSecret(data) and (canaccesstable == nil or canaccesstable(data)) and type(data.name) == "string" and not MapUtils:IsSecret(data.name) and data.name ~= "" then return data.name end
	end

	if GetFactionInfoByID then
		local name = GetFactionInfoByID(factionID)
		if type(name) == "string" and not MapUtils:IsSecret(name) and name ~= "" then return name end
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
	local title, loaded = QG.GetTitle(questID, quest[3] or tostring(questID))
	local level = QG.GetLevel(quest)
	local formatted = MapUtils:FormatQuestTitle(questID, title, level, quest, true)
	local tag = MapUtils:FormatQuestGroupSuffix(questID, quest, true) .. QG.FormatInstanceTags(questID, quest, true)

	return (indent or QG.CHAIN_INDENT) .. formatted .. tag, loaded
end

function QG.HasFollowUps(questID)
	if questID == nil or INFO == nil then return false end
	if player.side == nil then QG.ReadPlayer() end
	local list = MapUtils.GetQuestFollowUps and MapUtils:GetQuestFollowUps(questID)
	if list == nil then
		local nextID = INFO[questID] and INFO[questID][18]
		if type(nextID) == "table" then nextID = nextID[1] end

		return nextID ~= nil and nextID ~= questID and INFO[nextID] ~= nil and QG.MatchesPlayer(INFO[nextID])
	end

	for _, childID in ipairs(list) do
		if childID ~= questID and INFO[childID] ~= nil and QG.MatchesPlayer(INFO[childID]) then return true end
	end

	return false
end

function QG.CollectFollowUpLines(questID, headerIndent, itemIndent)
	if IsShiftKeyDown == nil or not IsShiftKeyDown() then return nil end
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

function MapUtils:HasQuestFollowUps(questID)
	return QG.HasFollowUps(questID)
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

function QG.FormatInstanceTags(questID, quest, dimmed)
	local instanceKind = MapUtils:GetQuestInstanceKind(questID, quest, true)
	local tagHex = dimmed and " |cff787878(" or " |cff9d9d9d("
	if instanceKind then return tagHex .. QG.InstanceTag(MapUtils:Trans(INSTANCE_TAGS[instanceKind]), questID) .. ")|r" .. QG.FormatPreQuestTags(questID, quest, instanceKind, dimmed) end

	return QG.FormatPreQuestTags(questID, quest, nil, dimmed)
end

function MapUtils:FormatQuestTurnInLine(questID, fallbackTitle, fallbackLevel)
	return QG.FormatTurnInLine(questID, fallbackTitle, fallbackLevel)
end

function QG.FormatTurnInLine(questID, fallbackTitle, fallbackLevel)
	local quest = INFO[questID]
	local formatted, r, g, b, loaded = MapUtils:FormatQuestTitleWithLevel(questID, fallbackTitle, fallbackLevel)

	return formatted .. MapUtils:FormatQuestGroupSuffix(questID, quest, false) .. QG.FormatInstanceTags(questID, quest), r, g, b, loaded
end

function QG.FormatQuestLine(questID, quest, indent)
	local level = QG.GetLevel(quest)
	local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
	local title, loaded = QG.GetTitle(questID, quest and quest[3] or tostring(questID))
	local formatted = MapUtils:FormatQuestTitle(questID, title, level, quest, false)
	local repeatable = quest and QG.IsRepeatable(questID, quest)
	local tag = MapUtils:FormatQuestGroupSuffix(questID, quest, false) .. QG.FormatInstanceTags(questID, quest)
	if QG.IsPvP(questID, quest) then tag = tag .. " |cff9d9d9d(" .. MapUtils:Trans("LID_QUESTTAGPVP") .. ")|r" end
	local category = quest[5] or (repeatable and 3)
	if category then tag = tag .. " |cff9d9d9d(" .. MapUtils:Trans(CATEGORY_TAGS[category]) .. ")|r" end
	local r, g, b = 1, 1, 1
	if color then r, g, b = color.r, color.g, color.b end

	return format("%s%s%s", indent or QG.INDENT, formatted, tag), r, g, b, loaded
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
		local lines = ok and type(data) == "table" and not MapUtils:IsSecret(data) and (canaccesstable == nil or canaccesstable(data)) and data.lines or nil
		local line = type(lines) == "table" and not MapUtils:IsSecret(lines) and (canaccesstable == nil or canaccesstable(lines)) and lines[1] or nil
		text = type(line) == "table" and not MapUtils:IsSecret(line) and (canaccesstable == nil or canaccesstable(line)) and line.leftText or nil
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
				if type(value) == "string" and not MapUtils:IsSecret(value) and value ~= "" then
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

	if MapUtils:IsSecret(name) or type(name) ~= "string" or name == "" then return fallback end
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
	local hasFollowUps = false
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
				local formatted = QG.FormatTurnInLine(questID, quest and quest[3], quest and QG.GetLevel(quest))
				GameTooltip:AddLine(format("%s%s: %s", QG.INDENT, MapUtils:Trans("LID_QUESTTURNIN"), formatted), 0.25, 1, 0.25, true)
				if QG.AddFollowUps(GameTooltip, questID, QG.INDENT, QG.CHAIN_INDENT) then
					hasFollowUps = true
				elseif not hasFollowUps and QG.HasFollowUps(questID) then
					hasFollowUps = true
				end
			end

			if QG.AddQuestLines(entry.quests) then hasQuests = true end
		end
	end

	if hidden > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format("+%d", hidden), 0.6, 0.6, 0.6)
	end

	local shiftHint = (hasQuests or hasFollowUps) and not IsShiftKeyDown()
	if shiftHint or hasQuests or MapUtils:HasWaypointSupport() then GameTooltip:AddLine(" ") end
	if shiftHint then GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_SHIFT"), MapUtils:Trans("LID_QUESTMOREINFO")), 1, 1, 1) end
	if MapUtils:HasWaypointSupport() then GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_SETWAYPOINT")), 1, 1, 1) end
	if hasQuests then GameTooltip:AddLine(format("|cffffd100%s|r %s", MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_IGNOREQUEST")), 1, 1, 1) end
	GameTooltip:Show()
	if MapUtils.EndQuestTitleTooltip ~= nil then MapUtils:EndQuestTitleTooltip(GameTooltip) end
end

function QG.OnClick(pin, button)
	if button == "RightButton" then
		if QG.OpenPinMenu ~= nil and QG.OpenPinMenu(pin) then return end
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
	if mapID == nil or MapUtils:IsSecret(mapID) or not QG.IsShownOnMap(mapID) or not QG.showStarts then return end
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
	QG.minimapSourceKey = nil
	lastCollect = 0
	if MapUtils.ClearQuestTagCache ~= nil then MapUtils:ClearQuestTagCache() end
	QG.HidePins()
	if QG.ScheduleUpdate ~= nil then QG.ScheduleUpdate(0.05) end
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
	if QG.chainInfoCache ~= nil then wipe(QG.chainInfoCache) end
	if MapUtils.QuestInstanceNames ~= nil then MapUtils.QuestInstanceNames[questID] = nil end
	dirty = true
	QG.stale = true
	QG.staleBy = "QUEST_DATA_LOAD_RESULT"
	QG.collectSignature = nil
	QG.sourceGiversKey = nil
	QG.minimapCacheKey = nil
	QG.minimapSourceKey = nil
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

local profiledQGUpdate = MapUtils.Profile("questgivers Update", function()
	QG.updatePending = nil
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	QG.Update()
end)

function QG.ScheduleUpdate(delay)
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	if C_Timer == nil or C_Timer.After == nil then
		QG.Update()

		return
	end

	if QG.updatePending then return end
	QG.updatePending = true
	C_Timer.After(delay or 0.05, profiledQGUpdate)
end

function MapUtils:ScheduleQuestGiversRelayout()
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then QG.ScheduleUpdate(0.2) end
end

updater:RegisterEvent("QUEST_LOG_UPDATE")
updater:RegisterEvent("QUEST_POI_UPDATE")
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

		if event == "QUEST_POI_UPDATE" then
			QG.ScheduleUpdate(0.05)

			return
		end

		if event == "QUEST_LOG_UPDATE" then
			dirty = true
			QG.logDirty = true
			QG.minimapCacheKey = nil
			QG.minimapSourceKey = nil
			if MapUtils.ClearQuestTagCache ~= nil then MapUtils:ClearQuestTagCache() end
			QG.ScheduleWarm()
			QG.ScheduleUpdate(0.05)

			return
		end

		if event ~= "MODIFIER_STATE_CHANGED" then
			dirty = true
			QG.stale = true
			QG.staleBy = event
			QG.collectSignature = nil
			QG.sourceGiversKey = nil
			QG.minimapCacheKey = nil
			QG.minimapSourceKey = nil
			if event == "QUEST_TURNED_IN" then QG.logDirty = true end
			if event == "MINIMAP_UPDATE_TRACKING" then
				if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox("QUESTGIVERLOWLEVEL", QG.TracksLowLevelQuests()) end
				if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
				if MapUtils.InvalidateMapSearchQuests ~= nil then MapUtils:InvalidateMapSearchQuests() end
			end
			if event == "SKILL_LINES_CHANGED" or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "LEARNED_SPELL_IN_TAB" or event == "PLAYER_LEVEL_UP" then QG.skillsDirty = true end
			QG.ScheduleWarm()
			QG.ScheduleUpdate(0.05)
			if event == "UPDATE_FACTION" then
				local hoveredPin = QG.hovered
				if hoveredPin and hoveredPin:IsShown() and GameTooltip:IsOwned(hoveredPin) then QG.OnEnter(hoveredPin) end
			end

			return
		end

		local pin = QG.hovered
		if pin and pin:IsShown() and GameTooltip:IsOwned(pin) then
			QG.OnEnter(pin)
		elseif IsShiftKeyDown ~= nil and IsShiftKeyDown() and QG.nativeTooltipOwner ~= nil and QG.nativeTooltipQuestID ~= nil and not QG.nativeFollowUpsAdded and GameTooltip ~= nil and GameTooltip:IsShown() and GameTooltip:IsOwned(QG.nativeTooltipOwner) then
			if QG.AddFollowUps(GameTooltip, QG.nativeTooltipQuestID, "", QG.INDENT, true) then
				QG.nativeFollowUpsAdded = true
				GameTooltip:Show()
			end
		end
	end
)

WorldMapFrame:HookScript(
	"OnShow",
	function()
		dirty = true
		QG.stylesDirty = true
		QG.ScheduleUpdate(0)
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
	while mapID ~= nil and not MapUtils:IsSecret(mapID) and type(mapID) == "number" and mapID > 0 and not seen[mapID] and steps < 5 do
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
		local pois = C_QuestLog.GetQuestsOnMap(mapID)
		if type(pois) == "table" and not MapUtils:IsSecret(pois) and (canaccesstable == nil or canaccesstable(pois)) then
			for _, poi in ipairs(pois) do
				local accessible = type(poi) == "table" and not MapUtils:IsSecret(poi) and (canaccesstable == nil or canaccesstable(poi))
				local qid = accessible and poi.questID or nil
				if qid and not MapUtils:IsSecret(qid) and not seenTurnins[qid] and C_QuestLog.ReadyForTurnIn(qid) and type(poi.x) == "number" and type(poi.y) == "number" and not MapUtils:AnySecret(poi.x, poi.y) then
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
	end

	local available = QG.GetAvailableCache()
	local sourceKey = format("%d:%d", mapID, QG.availableGen or 0)
	local active
	if QG.minimapSourceKey == sourceKey and QG.minimapSourceGivers ~= nil then
		active = QG.minimapSourceGivers
	else
		active = QG.BuildSourceGivers(mapID, available, true, false)
		QG.minimapSourceKey = sourceKey
		QG.minimapSourceGivers = active
	end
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
	if mapID == nil then
		local curX, curY = GetCursorPosition()
		if curX ~= nil and curY ~= nil and not MapUtils:AnySecret(curX, curY) then
			QG.lastMinimapCursorX, QG.lastMinimapCursorY = curX, curY
		end
		QG.minimapStamped = "none"
		QG.minimapExpectedLines = numLines

		return
	end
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
		if clean ~= nil and string.find(clean, "^%[%d+%+?%]") == nil then
			local lower = string.lower(clean)
			local logEntry = QG.logByTitle[lower]
			local nextClean = rawItems[index + 1] and rawItems[index + 1].clean
			local hasQuestsBelow = nextClean ~= nil and string.find(nextClean, "^%[%d+%+?%]") ~= nil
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
	QG.nativeTooltipOwner = nil
	QG.nativeTooltipQuestID = nil
	QG.nativeFollowUpsAdded = nil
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
	if type(data) == "table" and not MapUtils:IsSecret(data) and (canaccesstable == nil or canaccesstable(data)) then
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
	if QG.IsIgnored(questID) then return false end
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
	if quest[27] and QG.IsDone(quest[27]) then return false end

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
	if QG.minimapBusy or tooltip ~= GameTooltip or Minimap == nil or (tooltip.IsForbidden ~= nil and tooltip:IsForbidden()) or not tooltip:IsShown() or not Minimap:IsMouseOver() then return end
	local owner = tooltip:GetOwner()
	if owner ~= Minimap and owner ~= UIParent then return end
	local now = GetTime()
	if QG.lastMinimapHoverTime ~= nil and now - QG.lastMinimapHoverTime < 0.05 then return end
	QG.lastMinimapHoverTime = now
	if QG.minimapStamped == "none" then
		local cx, cy = GetCursorPosition()
		if cx ~= nil and cy ~= nil and not MapUtils:AnySecret(cx, cy) and QG.lastMinimapCursorX ~= nil and math.abs(cx - QG.lastMinimapCursorX) < 3 and math.abs(cy - QG.lastMinimapCursorY) < 3 then return end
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
		if GameTooltip == nil or (GameTooltip.IsForbidden ~= nil and GameTooltip:IsForbidden()) or not GameTooltip:IsShown() then return end
		if type(questID) ~= "number" or MapUtils:IsSecret(questID) then return end
		local changed = false
		local line1 = _G["GameTooltipTextLeft1"]
		if line1 ~= nil and line1.SetText ~= nil then
			local formatted, r, g, b = QG.FormatTurnInLine(questID)
			if type(formatted) == "string" and formatted ~= "" then
				line1:SetText(formatted)
				if r ~= nil and g ~= nil and b ~= nil and line1.SetTextColor ~= nil then line1:SetTextColor(r, g, b) end
				changed = true
			end
		end

		local ready = C_QuestLog ~= nil and C_QuestLog.ReadyForTurnIn ~= nil and C_QuestLog.ReadyForTurnIn(questID)
		if not MapUtils:IsSecret(ready) and ready then
			QG.nativeTooltipOwner = GameTooltip:GetOwner()
			QG.nativeTooltipQuestID = questID
			QG.nativeFollowUpsAdded = QG.AddFollowUps(GameTooltip, questID, "", QG.INDENT, true)
			if QG.nativeFollowUpsAdded then changed = true end
		end

		if changed then GameTooltip:Show() end
	end), MapUtils)
end

QG.ignoredGen = 0
QG.ignoredUI = {
	["collapsed"] = {},
	["headerPool"] = {},
	["rowPool"] = {},
	["searchText"] = "",
	["titleRefreshPending"] = false,
	["maxConfirmPreview"] = 10,
	["confirmWidth"] = 360,
	["rowHeight"] = 26,
	["headerHeight"] = 24,
	["groupGap"] = 6,
}

function QG.GetIgnoredStore()
	if type(MAUTTABPC) ~= "table" then MAUTTABPC = {} end
	if type(MAUTTABPC.IGNOREDQUESTS) ~= "table" then MAUTTABPC.IGNOREDQUESTS = {} end

	return MAUTTABPC.IGNOREDQUESTS
end

function QG.IsIgnored(questID)
	if type(questID) ~= "number" or questID <= 0 then return false end
	local store = type(MAUTTABPC) == "table" and MAUTTABPC.IGNOREDQUESTS
	if type(store) ~= "table" then return false end

	return store[questID] ~= nil and store[questID] ~= false
end

function QG.IndexQuestMetaRow(lookup, mapID, giver)
	local starts = giver[3]
	if type(starts) ~= "table" then return end
	for i = 1, #starts do
		local qid = starts[i]
		if lookup[qid] == nil then
			lookup[qid] = {
				["mapID"] = mapID,
				["giverName"] = giver[1],
				["giverRef"] = giver[11],
			}
		end
	end
end

function QG.GetQuestMeta(questID)
	if type(questID) ~= "number" or questID <= 0 then return nil end
	local lookup = QG.questMetaLookup
	if lookup == nil then
		lookup = {}
		for mapID, rows in pairs(GIVERS) do
			for _, giver in ipairs(rows) do
				QG.IndexQuestMetaRow(lookup, mapID, giver)
			end
		end

		QG.questMetaLookup = lookup
	end

	return lookup[questID]
end

function QG.GetZoneName(mapID)
	if type(mapID) == "number" and mapID > 0 and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local info = C_Map.GetMapInfo(mapID)
		if info ~= nil and type(info.name) == "string" and not MapUtils:IsSecret(info.name) and info.name ~= "" then return info.name, false end
	end

	return MapUtils:Trans("LID_IGNOREDQUESTSZONEUNKNOWN"), true
end

function QG.SaveIgnoredQuest(store, questID, mapID)
	if type(questID) ~= "number" or questID <= 0 then return false end
	local quest = INFO[questID]
	local meta = mapID == nil and QG.GetQuestMeta(questID) or nil
	local resolvedMapID = (type(mapID) == "number" and mapID > 0) and mapID or (meta and meta.mapID) or nil
	local fallbackTitle = quest and type(quest[3]) == "string" and quest[3] ~= "" and quest[3] or nil
	local title = QG.GetTitle(questID, fallbackTitle or tostring(questID))
	local level = quest and quest[1] or nil
	if type(level) ~= "number" or level <= 0 then level = nil end
	store[questID] = {
		["mapID"] = resolvedMapID,
		["title"] = title,
		["level"] = level,
	}

	return true
end

function QG.NotifyIgnoredChanged()
	QG.ignoredGen = (QG.ignoredGen or 0) + 1
	MapUtils:RefreshQuestGivers()
	if MapUtils.InvalidateMapSearchQuests ~= nil then MapUtils:InvalidateMapSearchQuests() end
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then QG.Update() end
	if MapUtils.RefreshQuestNameplates ~= nil then MapUtils:RefreshQuestNameplates() end
	if QG.RefreshIgnoredWindow ~= nil then QG.RefreshIgnoredWindow() end
end

function MapUtils:GetIgnoredQuests()
	return QG.GetIgnoredStore()
end

function MapUtils:IsQuestIgnored(questID)
	return QG.IsIgnored(questID)
end

function MapUtils:GetIgnoredQuestCount()
	local store = type(MAUTTABPC) == "table" and MAUTTABPC.IGNOREDQUESTS
	if type(store) ~= "table" then return 0 end
	local count = 0
	for questID, value in pairs(store) do
		if type(questID) == "number" and questID > 0 and value ~= nil and value ~= false then count = count + 1 end
	end

	return count
end

function MapUtils:IgnoreQuest(questID, mapID)
	local store = QG.GetIgnoredStore()
	if not QG.SaveIgnoredQuest(store, questID, mapID) then return false end
	QG.NotifyIgnoredChanged()

	return true
end

function MapUtils:IgnoreQuests(list)
	if type(list) ~= "table" or #list == 0 then return false end
	local store = QG.GetIgnoredStore()
	local changed = false
	for _, item in ipairs(list) do
		local qid = type(item) == "table" and item.questID or item
		local mid = type(item) == "table" and item.mapID or nil
		if QG.SaveIgnoredQuest(store, qid, mid) then changed = true end
	end

	if changed then QG.NotifyIgnoredChanged() end

	return changed
end

function MapUtils:UnignoreQuest(questID)
	if type(questID) ~= "number" or questID <= 0 then return false end
	local store = QG.GetIgnoredStore()
	if store[questID] == nil then return false end
	store[questID] = nil
	QG.NotifyIgnoredChanged()

	return true
end

function MapUtils:UnignoreAllQuests()
	local store = QG.GetIgnoredStore()
	if next(store) == nil then return false end
	wipe(store)
	QG.NotifyIgnoredChanged()

	return true
end

function QG.GetLevelHex(level)
	if type(level) ~= "number" or level <= 0 then return "|cffffd100" end
	local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
	if color == nil then return "|cffffd100" end

	return format("|cff%02x%02x%02x", math.floor((color.r or 1) * 255 + 0.5), math.floor((color.g or 1) * 255 + 0.5), math.floor((color.b or 1) * 255 + 0.5))
end

function QG.FormatMenuQuestLabel(questID, quest)
	local level = quest ~= nil and QG.GetLevel(quest) or 0
	local title = QG.GetTitle(questID, quest and quest[3] or tostring(questID))
	if MapUtils.FormatQuestTitle ~= nil then return MapUtils:FormatQuestTitle(questID, title, level, quest, false) end
	if level > 0 then return format("%s[%d]|r %s", QG.GetLevelHex(level), level, title) end

	return title
end

function QG.CollectPinIgnoreGroups(pin)
	local groups = {}
	local byName = {}
	local allQuests = {}
	local seenAll = {}
	local cluster = pin and pin.cluster
	if cluster == nil or type(cluster.spots) ~= "table" then return groups, allQuests end
	for _, spot in ipairs(cluster.spots) do
		if type(spot.quests) == "table" and #spot.quests > 0 then
			local group = byName[spot.name]
			if group == nil then
				local title = QG.LocalName(spot.giver and spot.giver[11], spot.name)
				group = {
					["title"] = title or spot.name or "",
					["quests"] = {},
				}
				byName[spot.name] = group
				tinsert(groups, group)
			end

			for _, questID in ipairs(spot.quests) do
				if not seenAll[questID] then
					seenAll[questID] = true
					local entry = {
						["questID"] = questID,
						["mapID"] = spot.mapID,
					}
					tinsert(group.quests, entry)
					tinsert(allQuests, entry)
				end
			end
		end
	end

	return groups, allQuests
end

function QG.OpenPinMenu(pin)
	if pin == nil or pin.cluster == nil or MapUtils.ShowEntryMenu == nil then return false end
	local groups, allQuests = QG.CollectPinIgnoreGroups(pin)
	if #allQuests == 0 then return false end
	if GameTooltip ~= nil and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
	local entries = {}
	if #allQuests == 1 then
		local item = allQuests[1]
		tinsert(entries, {
			["title"] = true,
			["text"] = QG.FormatMenuQuestLabel(item.questID, INFO[item.questID]),
		})
		tinsert(entries, {
			["text"] = MapUtils:Trans("LID_IGNOREQUEST"),
			["func"] = function() MapUtils:IgnoreQuest(item.questID, item.mapID) end,
		})
	else
		tinsert(entries, {
			["title"] = true,
			["text"] = MapUtils:Trans("LID_IGNOREQUEST"),
		})
		for _, group in ipairs(groups) do
			if #groups > 1 and group.title ~= "" then
				tinsert(entries, {
					["title"] = true,
					["text"] = group.title,
				})
			end

			for _, item in ipairs(group.quests) do
				local qid, mid = item.questID, item.mapID
				tinsert(entries, {
					["text"] = QG.FormatMenuQuestLabel(qid, INFO[qid]),
					["func"] = function() MapUtils:IgnoreQuest(qid, mid) end,
				})
			end
		end

		tinsert(entries, {["divider"] = true})
		tinsert(entries, {
			["text"] = format(MapUtils:Trans("LID_IGNOREALLQUESTSHERE"), #allQuests),
			["func"] = function() MapUtils:IgnoreQuests(allQuests) end,
		})
	end

	MapUtils:ShowEntryMenu(pin, entries)

	return true
end

function QG.GetIgnoredGroupBy()
	local val = type(MAUTTAB) == "table" and MAUTTAB["IGNOREDQUESTSGROUP"] or "ZONE"
	if val ~= "ZONE" and val ~= "LEVEL" and val ~= "NONE" then return "ZONE" end

	return val
end

function QG.SetIgnoredGroupBy(val)
	if val ~= "ZONE" and val ~= "LEVEL" and val ~= "NONE" then val = "ZONE" end
	if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
	MAUTTAB["IGNOREDQUESTSGROUP"] = val
	QG.RefreshIgnoredWindow()
end

function QG.GetIgnoredSortBy()
	local val = type(MAUTTAB) == "table" and MAUTTAB["IGNOREDQUESTSSORT"] or "LEVEL"
	if val ~= "LEVEL" and val ~= "ZONE" and val ~= "NAME" then return "LEVEL" end

	return val
end

function QG.SetIgnoredSortBy(val)
	if val ~= "LEVEL" and val ~= "ZONE" and val ~= "NAME" then val = "LEVEL" end
	if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
	MAUTTAB["IGNOREDQUESTSSORT"] = val
	QG.RefreshIgnoredWindow()
end

function QG.IsIgnoredSortAsc()
	if type(MAUTTAB) ~= "table" then return true end

	return MAUTTAB["IGNOREDQUESTSASC"] ~= false
end

function QG.SetIgnoredSortAsc(asc)
	if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
	MAUTTAB["IGNOREDQUESTSASC"] = asc ~= false
	QG.RefreshIgnoredWindow()
end

function QG.GetIgnoredGroupLabel(val)
	if val == "LEVEL" then return MapUtils:Trans("LID_IGNOREDQUESTSGROUPLEVEL") end
	if val == "NONE" then return MapUtils:Trans("LID_IGNOREDQUESTSGROUPNONE") end

	return MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE")
end

function QG.GetIgnoredSortLabel(val)
	if val == "ZONE" then return MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE") end
	if val == "NAME" then return MapUtils:Trans("LID_IGNOREDQUESTSSORTNAME") end

	return MapUtils:Trans("LID_IGNOREDQUESTSGROUPLEVEL")
end

function QG.CollectIgnoredEntries()
	local store = type(MAUTTABPC) == "table" and MAUTTABPC.IGNOREDQUESTS
	local items = {}
	if type(store) ~= "table" then return items end
	for questID, saved in pairs(store) do
		if type(questID) == "number" and questID > 0 and saved ~= nil and saved ~= false then
			local quest = INFO[questID]
			local meta = QG.GetQuestMeta(questID)
			local savedMapID = type(saved) == "table" and saved.mapID or nil
			local savedTitle = type(saved) == "table" and saved.title or nil
			local savedLevel = type(saved) == "table" and saved.level or nil
			local mapID = (type(savedMapID) == "number" and savedMapID > 0) and savedMapID or (meta and meta.mapID) or nil
			local zoneName, zoneUnknown = QG.GetZoneName(mapID)
			local fallbackTitle = (quest and type(quest[3]) == "string" and quest[3] ~= "" and quest[3]) or (type(savedTitle) == "string" and savedTitle ~= "" and savedTitle) or tostring(questID)
			local title = QG.GetTitle(questID, fallbackTitle)
			if type(title) ~= "string" or title == "" then title = fallbackTitle end
			local level = (quest and type(quest[1]) == "number" and quest[1] > 0 and quest[1]) or (type(savedLevel) == "number" and savedLevel > 0 and savedLevel) or 0
			local giverName = ""
			if meta ~= nil and meta.giverName ~= nil then giverName = QG.LocalName(meta.giverRef, meta.giverName) or meta.giverName end
			tinsert(items, {
				["questID"] = questID,
				["quest"] = quest,
				["title"] = title,
				["lowerTitle"] = string.lower(title),
				["lowerFallback"] = string.lower(fallbackTitle),
				["level"] = level,
				["mapID"] = mapID,
				["zoneName"] = zoneName,
				["lowerZone"] = string.lower(zoneName),
				["zoneUnknown"] = zoneUnknown == true,
				["giverName"] = giverName,
				["lowerGiver"] = string.lower(giverName),
			})
		end
	end

	return items
end

function QG.MatchesIgnoredSearch(item, query)
	if query == nil or query == "" then return true end
	if string.find(item.lowerTitle, query, 1, true) ~= nil then return true end
	if item.lowerFallback ~= item.lowerTitle and string.find(item.lowerFallback, query, 1, true) ~= nil then return true end
	if string.find(item.lowerZone, query, 1, true) ~= nil then return true end
	if item.lowerGiver ~= "" and string.find(item.lowerGiver, query, 1, true) ~= nil then return true end
	if string.find(tostring(item.questID), query, 1, true) ~= nil then return true end
	if item.level > 0 then
		local lvlStr = tostring(item.level)
		if string.find(lvlStr, query, 1, true) ~= nil or string.find("[" .. lvlStr .. "]", query, 1, true) ~= nil then return true end
	end

	return false
end

function QG.CompareIgnoredItems(a, b, sortBy, asc)
	if sortBy == "ZONE" then
		if a.zoneUnknown ~= b.zoneUnknown then return not a.zoneUnknown end
		if a.lowerZone ~= b.lowerZone then
			if asc then return a.lowerZone < b.lowerZone end

			return a.lowerZone > b.lowerZone
		end

		if a.level ~= b.level then
			if a.level == 0 then return false end
			if b.level == 0 then return true end

			return a.level < b.level
		end

		if a.lowerTitle ~= b.lowerTitle then return a.lowerTitle < b.lowerTitle end

		return a.questID < b.questID
	end

	if sortBy == "NAME" then
		if a.lowerTitle ~= b.lowerTitle then
			if asc then return a.lowerTitle < b.lowerTitle end

			return a.lowerTitle > b.lowerTitle
		end

		if a.level ~= b.level then
			if a.level == 0 then return false end
			if b.level == 0 then return true end

			return a.level < b.level
		end

		if a.lowerZone ~= b.lowerZone then return a.lowerZone < b.lowerZone end

		return a.questID < b.questID
	end

	if a.level ~= b.level then
		if a.level == 0 then return false end
		if b.level == 0 then return true end
		if asc then return a.level < b.level end

		return a.level > b.level
	end

	if a.zoneUnknown ~= b.zoneUnknown then return not a.zoneUnknown end
	if a.lowerZone ~= b.lowerZone then return a.lowerZone < b.lowerZone end
	if a.lowerTitle ~= b.lowerTitle then return a.lowerTitle < b.lowerTitle end

	return a.questID < b.questID
end

function QG.BuildIgnoredGroups(items, groupBy, sortBy, asc)
	if groupBy == "NONE" then
		table.sort(items, function(a, b) return QG.CompareIgnoredItems(a, b, sortBy, asc) end)
		if #items == 0 then return {} end

		return {
			{
				["key"] = nil,
				["label"] = nil,
				["items"] = items,
			}
		}
	end

	local groups = {}
	local byKey = {}
	if groupBy == "LEVEL" then
		for _, item in ipairs(items) do
			local bracket = item.level > 0 and (math.floor((item.level - 1) / 10) * 10 + 1) or 0
			local key = "LEVEL:" .. tostring(bracket)
			local group = byKey[key]
			if group == nil then
				local label = bracket > 0 and format(MapUtils:Trans("LID_IGNOREDQUESTSLEVELRANGE"), bracket, bracket + 9) or MapUtils:Trans("LID_IGNOREDQUESTSLEVELUNKNOWN")
				group = {
					["key"] = key,
					["label"] = label,
					["bracket"] = bracket,
					["items"] = {},
				}
				byKey[key] = group
				tinsert(groups, group)
			end

			tinsert(group.items, item)
		end

		local groupAsc = sortBy == "LEVEL" and asc or true
		table.sort(groups, function(a, b)
			if a.bracket == b.bracket then return false end
			if a.bracket == 0 then return false end
			if b.bracket == 0 then return true end
			if groupAsc then return a.bracket < b.bracket end

			return a.bracket > b.bracket
		end)

		for _, group in ipairs(groups) do
			table.sort(group.items, function(a, b) return QG.CompareIgnoredItems(a, b, sortBy, asc) end)
		end

		return groups
	end

	for _, item in ipairs(items) do
		local key = "ZONE:" .. (item.zoneUnknown and "__UNKNOWN__" or item.lowerZone)
		local group = byKey[key]
		if group == nil then
			group = {
				["key"] = key,
				["label"] = item.zoneName,
				["lowerZone"] = item.lowerZone,
				["unknown"] = item.zoneUnknown,
				["items"] = {},
			}
			byKey[key] = group
			tinsert(groups, group)
		end

		tinsert(group.items, item)
	end

	local groupAsc = sortBy == "ZONE" and asc or true
	local innerSort = sortBy == "ZONE" and "LEVEL" or sortBy
	table.sort(groups, function(a, b)
		if a.unknown ~= b.unknown then return not a.unknown end
		if a.lowerZone ~= b.lowerZone then
			if groupAsc then return a.lowerZone < b.lowerZone end

			return a.lowerZone > b.lowerZone
		end

		return false
	end)

	for _, group in ipairs(groups) do
		table.sort(group.items, function(a, b) return QG.CompareIgnoredItems(a, b, innerSort, asc) end)
	end

	return groups
end

function QG.ShowIgnoredRowTooltip(row)
	local item = row and row.item
	if item == nil or GameTooltip == nil then return end
	local questID = item.questID
	local quest = item.quest or INFO[questID]
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	if MapUtils.BeginQuestTitleTooltip ~= nil then
		MapUtils:BeginQuestTitleTooltip(GameTooltip, function()
			if row:IsShown() and GameTooltip:IsOwned(row) then QG.ShowIgnoredRowTooltip(row) end
		end)
	end

	if quest ~= nil then
		local line, r, g, b = QG.FormatQuestLine(questID, quest, "")
		GameTooltip:SetText(line, r, g, b, 1, true)
		GameTooltip:AddLine(format("|cffffd100%s:|r %s", MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE"), item.zoneName), 1, 1, 1)
		if item.giverName ~= "" then GameTooltip:AddLine(item.giverName, 1, 0.82, 0) end
		QG.AddQuestReputationLine(GameTooltip, questID, quest, "")
		QG.AddQuestDetails(questID, quest)
	else
		local levelTag = item.level > 0 and format("[%d] ", item.level) or ""
		GameTooltip:SetText(levelTag .. item.title, 1, 0.82, 0, 1, true)
		GameTooltip:AddLine(format("|cffffd100%s:|r %s", MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE"), item.zoneName), 1, 1, 1)
	end

	GameTooltip:AddLine(format("|cff888888ID: %d|r", questID), 0.55, 0.55, 0.55)
	GameTooltip:Show()
	if MapUtils.EndQuestTitleTooltip ~= nil then MapUtils:EndQuestTitleTooltip(GameTooltip) end
end

function QG.AcquireIgnoredHeader(index)
	local ui = QG.ignoredUI
	local header = ui.headerPool[index]
	if header ~= nil then return header end
	local parent = ui.window.content
	header = CreateFrame("Button", nil, parent)
	header:SetHeight(ui.headerHeight)
	header.Icon = header:CreateTexture(nil, "OVERLAY")
	header.Icon:SetSize(16, 16)
	header.Icon:SetPoint("LEFT", header, "LEFT", 0, 0)
	header.Label = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header.Label:SetPoint("LEFT", header.Icon, "RIGHT", 4, 0)
	header.Label:SetPoint("RIGHT", header, "RIGHT", -4, 0)
	header.Label:SetJustifyH("LEFT")
	header.Label:SetWordWrap(false)
	header.Line = header:CreateTexture(nil, "ARTWORK")
	header.Line:SetHeight(1)
	header.Line:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
	header.Line:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
	if header.Line.SetColorTexture then
		header.Line:SetColorTexture(1, 0.82, 0, 0.35)
	else
		header.Line:SetTexture(1, 0.82, 0, 0.35)
	end

	local highlight = header:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints(header)
	if highlight.SetColorTexture then
		highlight:SetColorTexture(1, 1, 1, 0.1)
	else
		highlight:SetTexture(1, 1, 1, 0.1)
	end

	header:SetScript("OnClick", function(sel)
		if sel.groupKey == nil then return end
		ui.collapsed[sel.groupKey] = not ui.collapsed[sel.groupKey]
		QG.LayoutIgnoredContent()
	end)
	ui.headerPool[index] = header

	return header
end

function QG.AcquireIgnoredRow(index)
	local ui = QG.ignoredUI
	local row = ui.rowPool[index]
	if row ~= nil then return row end
	local parent = ui.window.content
	row = CreateFrame("Button", nil, parent)
	row:SetHeight(ui.rowHeight)
	row.Background = row:CreateTexture(nil, "BACKGROUND")
	row.Background:SetAllPoints(row)
	local highlight = row:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints(row)
	if highlight.SetColorTexture then
		highlight:SetColorTexture(1, 1, 1, 0.1)
	else
		highlight:SetTexture(1, 1, 1, 0.1)
	end

	row.Icon = row:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(16, 16)
	row.Icon:SetPoint("LEFT", row, "LEFT", 4, 0)
	row.UnignoreBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.UnignoreBtn:SetHeight(20)
	row.UnignoreBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.UnignoreBtn:SetScript("OnClick", function()
		if row.item ~= nil then MapUtils:UnignoreQuest(row.item.questID) end
	end)
	row.ZoneText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	row.ZoneText:SetPoint("RIGHT", row.UnignoreBtn, "LEFT", -8, 0)
	row.ZoneText:SetJustifyH("RIGHT")
	row.ZoneText:SetWordWrap(false)
	row.Title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	row.Title:SetPoint("LEFT", row.Icon, "RIGHT", 6, 0)
	row.Title:SetJustifyH("LEFT")
	row.Title:SetWordWrap(false)
	row:SetScript("OnEnter", function(sel) QG.ShowIgnoredRowTooltip(sel) end)
	row:SetScript("OnLeave", function(sel) if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
	row:SetScript("OnHide", function(sel) if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
	ui.rowPool[index] = row

	return row
end

function QG.ApplyRowQuestIcon(texture, questID, quest)
	local path, isAtlas = QG.GetUnitStartIcon(questID, quest)
	if isAtlas and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(path) ~= nil then
		texture:SetAtlas(path)
	else
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetTexture(path)
	end
end

function QG.UpdateIgnoredArrow(button, ascending)
	if button == nil or button.arrow == nil then return end
	local arrow = button.arrow
	if arrow.isAtlas then
		if ascending then
			arrow:SetTexCoord(0, 1, 1, 0)
		else
			arrow:SetTexCoord(0, 1, 0, 1)
		end
	elseif ascending then
		arrow:SetTexCoord(0, 0.5625, 0, 1)
	else
		arrow:SetTexCoord(0, 0.5625, 1, 0)
	end
end

function QG.SetIgnoredDropdownText(dropdown, text)
	if dropdown == nil then return end
	if dropdown.SetDefaultText ~= nil then dropdown:SetDefaultText(text) end
	if dropdown.Update ~= nil then dropdown:Update() end
	if dropdown.SetText ~= nil then dropdown:SetText(text) end
end

function QG.CreateIgnoredDropdown(parent, width, getChoices, getValue, setValue)
	local modern = not MapUtils:IsGamepadUI() and not MapUtils:IsForever() and MapUtils.CheckTemplates ~= nil and MapUtils:CheckTemplates("WowStyle1DropdownTemplate")
	local dropdown = modern and CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate") or CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	dropdown:SetSize(width, 22)
	if modern and dropdown.SetupMenu ~= nil then
		dropdown:SetupMenu(function(_, root)
			for _, choice in ipairs(getChoices()) do
				local val = choice.value
				root:CreateRadio(choice.label, function() return getValue() == val end, function() setValue(val) end)
			end
		end)
	else
		dropdown:SetScript("OnClick", function(btn)
			if MapUtils.ShowEntryMenu == nil then return end
			local entries = {}
			for _, choice in ipairs(getChoices()) do
				local val = choice.value
				tinsert(entries, {
					["text"] = choice.label,
					["radio"] = true,
					["checked"] = function() return getValue() == val end,
					["func"] = function() setValue(val) end,
				})
			end

			MapUtils:ShowEntryMenu(btn, entries)
		end)
	end

	return dropdown
end

function QG.LayoutIgnoredContent()
	local ui = QG.ignoredUI
	local win = ui.window
	if win == nil or not win:IsShown() then return end
	local content = win.content
	local contentWidth = math.max(200, (win.contentWidth or (win:GetWidth() - 56)) - 8)
	content:SetWidth(contentWidth)
	local groupBy = QG.GetIgnoredGroupBy()
	local sortBy = QG.GetIgnoredSortBy()
	local asc = QG.IsIgnoredSortAsc()
	local query = string.lower(strtrim(ui.searchText or ""))
	local searching = query ~= ""
	local allItems = QG.CollectIgnoredEntries()
	local filtered = {}
	for _, item in ipairs(allItems) do
		if QG.MatchesIgnoredSearch(item, query) then tinsert(filtered, item) end
	end

	local groups = QG.BuildIgnoredGroups(filtered, groupBy, sortBy, asc)
	local headerIndex = 0
	local rowIndex = 0
	local y = -4
	local indent = groupBy ~= "NONE" and 10 or 0
	local showZoneCol = groupBy ~= "ZONE"
	local unignoreLabel = MapUtils:Trans("LID_STOPIGNORE")
	for gIdx, group in ipairs(groups) do
		local isCollapsed = false
		if group.key ~= nil then
			headerIndex = headerIndex + 1
			if gIdx > 1 then y = y - ui.groupGap end
			isCollapsed = not searching and ui.collapsed[group.key] == true
			local header = QG.AcquireIgnoredHeader(headerIndex)
			header.groupKey = group.key
			header:SetWidth(contentWidth)
			header:ClearAllPoints()
			header:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
			header.Icon:SetTexture(isCollapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
			header.Label:SetText(format("%s (%d)", group.label, #group.items))
			header:Show()
			y = y - ui.headerHeight - 2
		end

		if not isCollapsed then
			for itemIdx, item in ipairs(group.items) do
				rowIndex = rowIndex + 1
				local row = QG.AcquireIgnoredRow(rowIndex)
				row.item = item
				row:SetWidth(math.max(120, contentWidth - indent))
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", content, "TOPLEFT", indent, y)
				if itemIdx % 2 == 0 then
					if row.Background.SetColorTexture then
						row.Background:SetColorTexture(1, 1, 1, 0.04)
					else
						row.Background:SetTexture(1, 1, 1, 0.04)
					end
				elseif row.Background.SetColorTexture then
					row.Background:SetColorTexture(0, 0, 0, 0)
				else
					row.Background:SetTexture(0, 0, 0, 0)
				end

				QG.ApplyRowQuestIcon(row.Icon, item.questID, item.quest)
				row.UnignoreBtn:SetText(unignoreLabel)
				local fs = row.UnignoreBtn.GetFontString and row.UnignoreBtn:GetFontString()
				local btnWidth = math.max(92, math.ceil((fs and fs:GetStringWidth() or 80) + 20))
				row.UnignoreBtn:SetWidth(btnWidth)
				if MapUtils.FormatQuestTitle ~= nil then
					row.Title:SetText(MapUtils:FormatQuestTitle(item.questID, item.title, item.level, item.quest, false))
				else
					local titleColor = QG.GetQuestColor(item.questID, item.quest)
					local displayTitle = titleColor and (titleColor .. item.title .. "|r") or item.title
					if item.level > 0 then
						row.Title:SetText(format("%s[%d]|r %s", QG.GetLevelHex(item.level), item.level, displayTitle))
					else
						row.Title:SetText(displayTitle)
					end
				end

				row.Title:ClearAllPoints()
				row.Title:SetPoint("LEFT", row.Icon, "RIGHT", 6, 0)
				if showZoneCol then
					local zoneMaxW = math.min(140, math.max(70, math.floor((contentWidth - indent - btnWidth) * 0.34)))
					row.ZoneText:SetWidth(zoneMaxW)
					row.ZoneText:SetText(item.zoneName)
					row.ZoneText:Show()
					row.Title:SetPoint("RIGHT", row.ZoneText, "LEFT", -8, 0)
				else
					row.ZoneText:Hide()
					row.Title:SetPoint("RIGHT", row.UnignoreBtn, "LEFT", -8, 0)
				end

				row:Show()
				y = y - ui.rowHeight
			end
		end
	end

	for i = headerIndex + 1, #ui.headerPool do
		ui.headerPool[i].groupKey = nil
		ui.headerPool[i]:Hide()
	end

	for i = rowIndex + 1, #ui.rowPool do
		ui.rowPool[i].item = nil
		ui.rowPool[i]:Hide()
	end

	if #filtered == 0 then
		win.emptyText:SetWidth(math.max(120, contentWidth - 16))
		if #allItems == 0 then
			win.emptyText:SetText(MapUtils:Trans("LID_IGNOREDQUESTSEMPTY"))
		else
			win.emptyText:SetText(MapUtils:Trans("LID_IGNOREDQUESTSNOMATCH"))
		end

		win.emptyText:Show()
		y = -52
	else
		win.emptyText:Hide()
	end

	content:SetHeight(math.max(1, -y + 6))
	if win.UpdateScroll ~= nil then win:UpdateScroll() end
	if win.countText ~= nil then
		if searching then
			win.countText:SetText(format(MapUtils:Trans("LID_IGNOREDQUESTSCOUNTFILTERED"), #filtered, #allItems))
		elseif #allItems == 1 then
			win.countText:SetText(MapUtils:Trans("LID_IGNOREDQUESTSCOUNTONE"))
		else
			win.countText:SetText(format(MapUtils:Trans("LID_IGNOREDQUESTSCOUNT"), #allItems))
		end
	end

	if win.stopAllBtn ~= nil then
		win.stopAllBtn:SetText(MapUtils:Trans("LID_STOPIGNOREALL"))
		local sfs = win.stopAllBtn.GetFontString and win.stopAllBtn:GetFontString()
		win.stopAllBtn:SetWidth(math.max(130, math.ceil((sfs and sfs:GetStringWidth() or 110) + 24)))
		win.stopAllBtn:SetEnabled(#allItems > 0)
	end
end

function QG.RefreshIgnoredWindow()
	local ui = QG.ignoredUI
	local win = ui.window
	if win == nil or not win:IsShown() then return end
	if win.titleBar ~= nil and win.titleBar.Title ~= nil then
		local icon = MapUtils.GetAddonIcon and MapUtils:GetAddonIcon()
		local prefix = icon and format("|T%s:16:16:0:0|t ", tostring(icon)) or ""
		win.titleBar.Title:SetText(prefix .. MapUtils:Trans("LID_IGNOREDQUESTS"))
	end

	if win.searchBox ~= nil and win.searchBox.Hint ~= nil then win.searchBox.Hint:SetText(MapUtils:Trans("LID_SEARCH")) end
	if win.groupLabel ~= nil then win.groupLabel:SetText(MapUtils:Trans("LID_IGNOREDQUESTSGROUPBY") .. ":") end
	if win.sortLabel ~= nil then win.sortLabel:SetText(MapUtils:Trans("LID_IGNOREDQUESTSSORTBY") .. ":") end
	QG.SetIgnoredDropdownText(win.groupDropdown, QG.GetIgnoredGroupLabel(QG.GetIgnoredGroupBy()))
	QG.SetIgnoredDropdownText(win.sortDropdown, QG.GetIgnoredSortLabel(QG.GetIgnoredSortBy()))
	QG.UpdateIgnoredArrow(win.dirBtn, QG.IsIgnoredSortAsc())
	QG.LayoutIgnoredContent()
end

function QG.CreateUnignoreAllDialog()
	local ui = QG.ignoredUI
	if ui.confirmDialog ~= nil then return ui.confirmDialog end
	local dialog = MapUtils:CreateUIWindowFrame("MapUtilsUnignoreAllDialog", UIParent)
	dialog:SetSize(ui.confirmWidth, 160)
	dialog:SetPoint("CENTER")
	dialog:SetFrameStrata("FULLSCREEN_DIALOG")
	dialog:SetToplevel(true)
	dialog:EnableMouse(true)
	dialog:SetMovable(true)
	dialog:SetClampedToScreen(true)
	dialog:RegisterForDrag("LeftButton")
	dialog:SetScript("OnDragStart", dialog.StartMoving)
	dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
	dialog.title = dialog.TitleText
	if dialog.title == nil then
		dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		dialog.title:SetPoint("TOP", 0, -6)
	end

	if dialog.CloseButton ~= nil then dialog.CloseButton:SetScript("OnClick", function() dialog:Hide() end) end
	dialog.message = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	dialog.message:SetPoint("TOPLEFT", 16, -34)
	dialog.message:SetPoint("TOPRIGHT", -16, -34)
	dialog.message:SetJustifyH("LEFT")
	dialog.message:SetWordWrap(true)
	dialog.list = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	dialog.list:SetPoint("TOPLEFT", dialog.message, "BOTTOMLEFT", 0, -10)
	dialog.list:SetPoint("TOPRIGHT", dialog.message, "BOTTOMRIGHT", 0, -10)
	dialog.list:SetJustifyH("LEFT")
	dialog.list:SetWordWrap(true)
	local buttonWidth = math.floor((ui.confirmWidth - 40) / 2)
	dialog.confirmButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.confirmButton:SetSize(buttonWidth, 22)
	dialog.confirmButton:SetPoint("BOTTOMLEFT", 16, 12)
	dialog.confirmButton:SetText(YES or "Yes")
	dialog.confirmButton:SetScript("OnClick", function()
		dialog:Hide()
		MapUtils:UnignoreAllQuests()
	end)
	dialog.cancelButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.cancelButton:SetSize(buttonWidth, 22)
	dialog.cancelButton:SetPoint("BOTTOMRIGHT", -16, 12)
	dialog.cancelButton:SetText(NO or "No")
	dialog.cancelButton:SetScript("OnClick", function() dialog:Hide() end)
	dialog:Hide()
	ui.confirmDialog = dialog

	return dialog
end

function QG.OpenUnignoreAllConfirm()
	local items = QG.CollectIgnoredEntries()
	if #items == 0 then return end
	table.sort(items, function(a, b) return QG.CompareIgnoredItems(a, b, "ZONE", true) end)
	local dialog = QG.CreateUnignoreAllDialog()
	local ui = QG.ignoredUI
	dialog.title:SetText(MapUtils:Trans("LID_STOPIGNOREALLTITLE"))
	if #items == 1 then
		dialog.message:SetText(MapUtils:Trans("LID_STOPIGNOREALLCONFIRMONE"))
	else
		dialog.message:SetFormattedText(MapUtils:Trans("LID_STOPIGNOREALLCONFIRM"), #items)
	end

	local lines = {}
	local shown = math.min(#items, ui.maxConfirmPreview)
	for i = 1, shown do
		local item = items[i]
		local levelTag = item.level > 0 and format("[%d] ", item.level) or ""
		tinsert(lines, format("|cffaaaaaa- %s%s|r", levelTag, item.title))
	end

	if #items > shown then tinsert(lines, format("|cff888888... (+%d)|r", #items - shown)) end
	dialog.list:SetText(table.concat(lines, "\n"))
	local textHeight = math.ceil((dialog.message:GetStringHeight() or 28) + (dialog.list:GetStringHeight() or 16))
	dialog:SetHeight(math.max(132, textHeight + 96))
	if ui.window ~= nil then dialog:SetFrameLevel(math.max(200, (ui.window:GetFrameLevel() or 1) + 50)) end
	dialog:Show()
	dialog:Raise()
end

function QG.CreateIgnoredWindow()
	local ui = QG.ignoredUI
	if ui.window ~= nil then return ui.window end
	local icon = MapUtils.GetAddonIcon and MapUtils:GetAddonIcon()
	local prefix = icon and format("|T%s:16:16:0:0|t ", tostring(icon)) or ""
	local win = MapUtils:CreateUIWindow({
		["name"] = "MapUtilsIgnoredQuests",
		["pTab"] = {"CENTER"},
		["width"] = math.max(460, MapUtils:GetConfig("IGNOREDQUESTSWIDTH", 580)),
		["height"] = math.max(280, MapUtils:GetConfig("IGNOREDQUESTSHEIGHT", 460)),
		["minWidth"] = 460,
		["minHeight"] = 280,
		["resizable"] = true,
		["onResize"] = function(width, height)
			MapUtils:SV(MAUTTAB, "IGNOREDQUESTSWIDTH", width)
			MapUtils:SV(MAUTTAB, "IGNOREDQUESTSHEIGHT", height)
		end,
		["title"] = prefix .. MapUtils:Trans("LID_IGNOREDQUESTS"),
	})

	win.layoutSuspended = true
	win:SetFrameStrata("FULLSCREEN_DIALOG")
	local header = win:AddHeader({["height"] = 58})
	local searchBox = CreateFrame("EditBox", "MapUtilsIgnoredQuestsSearch", header, "InputBoxTemplate")
	searchBox:SetPoint("TOPLEFT", header, "TOPLEFT", 9, -2)
	searchBox:SetPoint("TOPRIGHT", header, "TOPRIGHT", -3, -2)
	searchBox:SetHeight(24)
	for _, region in pairs({searchBox:GetRegions()}) do
		if region:IsObjectType("Texture") then region:SetHeight(24) end
	end

	searchBox:SetAutoFocus(false)
	searchBox:SetMaxLetters(60)
	searchBox.Hint = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	searchBox.Hint:SetPoint("LEFT", searchBox, "LEFT", 4, 0)
	searchBox.Hint:SetText(MapUtils:Trans("LID_SEARCH"))
	local clearBtn = CreateFrame("Button", nil, searchBox)
	clearBtn:SetSize(16, 16)
	clearBtn:SetPoint("RIGHT", searchBox, "RIGHT", -4, 0)
	clearBtn.text = clearBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	clearBtn.text:SetPoint("CENTER", 0, 0)
	clearBtn.text:SetText("x")
	clearBtn.text:SetTextColor(0.7, 0.7, 0.7)
	clearBtn:SetScript("OnEnter", function(sel) sel.text:SetTextColor(1, 1, 1) end)
	clearBtn:SetScript("OnLeave", function(sel) sel.text:SetTextColor(0.7, 0.7, 0.7) end)
	clearBtn:SetScript("OnClick", function()
		searchBox:SetText("")
		searchBox:ClearFocus()
	end)
	clearBtn:Hide()
	searchBox:SetScript("OnTextChanged", function(sel)
		local text = sel:GetText() or ""
		ui.searchText = text
		searchBox.Hint:SetShown(text == "")
		clearBtn:SetShown(text ~= "")
		QG.LayoutIgnoredContent()
	end)
	searchBox:SetScript("OnEscapePressed", function(sel)
		sel:SetText("")
		sel:ClearFocus()
	end)
	searchBox:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
	win.searchBox = searchBox

	local groupLabel = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	groupLabel:SetPoint("TOPLEFT", header, "TOPLEFT", 6, -36)
	groupLabel:SetText(MapUtils:Trans("LID_IGNOREDQUESTSGROUPBY") .. ":")
	win.groupLabel = groupLabel

	local groupDropdown = QG.CreateIgnoredDropdown(
		header,
		104,
		function()
			return {
				{["value"] = "ZONE", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE")},
				{["value"] = "LEVEL", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSGROUPLEVEL")},
				{["value"] = "NONE", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSGROUPNONE")},
			}
		end,
		QG.GetIgnoredGroupBy,
		QG.SetIgnoredGroupBy
	)
	groupDropdown:SetPoint("LEFT", groupLabel, "RIGHT", 6, 0)
	win.groupDropdown = groupDropdown

	local sortLabel = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	sortLabel:SetPoint("LEFT", groupDropdown, "RIGHT", 14, 0)
	sortLabel:SetText(MapUtils:Trans("LID_IGNOREDQUESTSSORTBY") .. ":")
	win.sortLabel = sortLabel

	local sortDropdown = QG.CreateIgnoredDropdown(
		header,
		104,
		function()
			return {
				{["value"] = "LEVEL", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSGROUPLEVEL")},
				{["value"] = "ZONE", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSGROUPZONE")},
				{["value"] = "NAME", ["label"] = MapUtils:Trans("LID_IGNOREDQUESTSSORTNAME")},
			}
		end,
		QG.GetIgnoredSortBy,
		QG.SetIgnoredSortBy
	)
	sortDropdown:SetPoint("LEFT", sortLabel, "RIGHT", 6, 0)
	win.sortDropdown = sortDropdown

	local dirBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
	dirBtn:SetSize(24, 22)
	dirBtn:SetPoint("LEFT", sortDropdown, "RIGHT", 4, 0)
	dirBtn.arrow = dirBtn:CreateTexture(nil, "OVERLAY")
	if C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo("auctionhouse-ui-sortarrow") ~= nil then
		dirBtn.arrow:SetAtlas("auctionhouse-ui-sortarrow", true)
		dirBtn.arrow.isAtlas = true
	else
		dirBtn.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
		dirBtn.arrow:SetSize(10, 9)
	end

	dirBtn.arrow:SetPoint("CENTER", dirBtn, "CENTER", 0, 0)
	dirBtn:SetScript("OnClick", function() QG.SetIgnoredSortAsc(not QG.IsIgnoredSortAsc()) end)
	win.dirBtn = dirBtn

	local footer = win:AddFooter({["height"] = 28})
	local countText = footer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	countText:SetPoint("LEFT", footer, "LEFT", 8, 0)
	countText:SetTextColor(0.8, 0.8, 0.8)
	win.countText = countText

	local stopAllBtn = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
	stopAllBtn:SetSize(150, 22)
	stopAllBtn:SetPoint("RIGHT", footer, "RIGHT", -4, 0)
	stopAllBtn:SetText(MapUtils:Trans("LID_STOPIGNOREALL"))
	stopAllBtn:SetScript("OnClick", QG.OpenUnignoreAllConfirm)
	win.stopAllBtn = stopAllBtn

	local emptyText = win.content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	emptyText:SetPoint("TOP", win.content, "TOP", 0, -20)
	emptyText:SetJustifyH("CENTER")
	emptyText:SetWordWrap(true)
	emptyText:Hide()
	win.emptyText = emptyText

	win:HookScript("OnSizeChanged", function()
		if win:IsShown() then QG.LayoutIgnoredContent() end
	end)
	win:HookScript("OnShow", function() QG.RefreshIgnoredWindow() end)
	win:HookScript("OnHide", function()
		if ui.confirmDialog ~= nil and ui.confirmDialog:IsShown() then ui.confirmDialog:Hide() end
	end)

	ui.window = win

	return win
end

function MapUtils:OpenIgnoredQuestsWindow()
	local win = QG.CreateIgnoredWindow()
	win:Show()
	win:Raise()
	QG.RefreshIgnoredWindow()
end

function MapUtils:ToggleIgnoredQuestsWindow()
	local win = QG.CreateIgnoredWindow()
	if win:IsShown() then
		win:Hide()
	else
		win:Show()
		win:Raise()
		QG.RefreshIgnoredWindow()
	end
end

function MapUtils:OnIgnoredQuestTitleLoaded(questID)
	local ui = QG.ignoredUI
	if ui.window == nil or not ui.window:IsShown() or not QG.IsIgnored(questID) then return end
	if ui.titleRefreshPending then return end
	ui.titleRefreshPending = true
	if C_Timer ~= nil and C_Timer.After ~= nil then
		C_Timer.After(0.05, function()
			ui.titleRefreshPending = false
			QG.RefreshIgnoredWindow()
		end)
	else
		ui.titleRefreshPending = false
		QG.RefreshIgnoredWindow()
	end
end

QG.TYPE_OPTIONS = {
	{
		id = "normal",
		key = "QUESTGIVERNORMAL",
		default = true,
		label = "LID_QUESTTYPENORMAL",
		file = ICON_FILE,
	},
	{
		id = "dungeon",
		key = "QUESTGIVERDUNGEON",
		default = true,
		label = "LID_QUESTTYPEDUNGEON",
		fileKey = "QUEST_DUNGEON_START_ICON",
		file = "Interface\\AddOns\\MapUtils\\media\\quest_dungeon_start",
	},
	{
		id = "raid",
		key = "QUESTGIVERRAID",
		default = true,
		label = "LID_QUESTTYPERAID",
		fileKey = "QUEST_RAID_START_ICON",
		file = "Interface\\AddOns\\MapUtils\\media\\quest_raid_start",
	},
	{
		id = "event",
		key = "QUESTGIVEREVENT",
		default = false,
		label = "LID_QUESTTYPEEVENT",
		fileKey = "QUEST_EVENT_START_ICON",
		file = "Interface\\AddOns\\MapUtils\\media\\quest_event_start",
	},
	{
		id = "daily",
		key = "QUESTGIVERDAILY",
		default = false,
		label = "LID_QUESTTYPEDAILY",
		file = REPEATABLE_FILE,
	},
	{
		id = "rep",
		key = "QUESTGIVERREP",
		default = false,
		label = "LID_QUESTTYPEREP",
		atlas = {QG.REPEATABLE_TOOLTIP_ATLAS},
		file = REPEATABLE_FILE,
	},
	{
		id = "pvp",
		key = "QUESTGIVERPVP",
		default = false,
		label = "LID_QUESTTYPEPVP",
		fileKey = "QUEST_PVP_START_ICON",
		file = "Interface\\AddOns\\MapUtils\\media\\quest_pvp_start",
	},
	{
		id = "cloth",
		key = "QUESTGIVERCLOTH",
		default = false,
		label = "LID_QUESTTYPECLOTH",
		fileKey = "QUEST_CLOTH_START_ICON",
		file = "Interface\\AddOns\\MapUtils\\media\\quest_cloth_start",
	},
}

function QG.GetTypeOption(opt)
	return MapUtils:GetConfig(opt.key, opt.default) == true
end

function QG.IsOnlyType(targetKey)
	if targetKey == nil then return false end
	local matched = false
	for _, opt in ipairs(QG.TYPE_OPTIONS) do
		local on = QG.GetTypeOption(opt)
		if opt.key == targetKey then
			if not on then return false end
			matched = true
		elseif on then
			return false
		end
	end

	return matched
end

function QG.EnsurePinsEnabled()
	MAUTTAB = MAUTTAB or {}
	local changed = false
	if MAUTTAB["QUESTGIVERWORLDMAPPINS_ENABLED"] == false then
		MapUtils:SV(MAUTTAB, "QUESTGIVERWORLDMAPPINS_ENABLED", true)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox("QUESTGIVERWORLDMAPPINS_ENABLED", true) end
		changed = true
	end

	if MapUtils.GetPinScopeSetting ~= nil and not MapUtils:GetPinScopeSetting("QUESTGIVERWORLDMAPPINS", true, false) and not MapUtils:GetPinScopeSetting("QUESTGIVERWORLDMAPPINS", true, true) then
		if MapUtils.KeepPinAzerothState ~= nil then MapUtils:KeepPinAzerothState("QUESTGIVERWORLDMAPPINS", true) end
		MapUtils:SV(MAUTTAB, "QUESTGIVERWORLDMAPPINS", true)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox("QUESTGIVERWORLDMAPPINS", true) end
		changed = true
	end

	if changed and MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
end

function QG.ApplyTypeValues(values, ensureOn)
	MAUTTAB = MAUTTAB or {}
	for _, opt in ipairs(QG.TYPE_OPTIONS) do
		local value = values[opt.key] == true
		MapUtils:SV(MAUTTAB, opt.key, value)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(opt.key, value) end
	end

	if ensureOn then QG.EnsurePinsEnabled() end
	MapUtils:RefreshQuestGivers()
end

function QG.SoloTypeOption(opt)
	if QG.IsOnlyType(opt.key) then
		local restore = QG.soloTarget == opt.key and QG.soloRestore or nil
		QG.soloRestore = nil
		QG.soloTarget = nil
		if restore ~= nil then
			local anyOn = false
			for _, item in ipairs(QG.TYPE_OPTIONS) do
				if restore[item.key] == true then anyOn = true end
			end

			QG.ApplyTypeValues(restore, anyOn)
		else
			MapUtils:ResetQuestGiverTypeDefaults()
		end

		return
	end

	if QG.soloRestore == nil or not QG.IsOnlyType(QG.soloTarget) then
		local snapshot = {}
		for _, item in ipairs(QG.TYPE_OPTIONS) do
			snapshot[item.key] = QG.GetTypeOption(item)
		end

		QG.soloRestore = snapshot
	end

	QG.soloTarget = opt.key
	local only = {}
	for _, item in ipairs(QG.TYPE_OPTIONS) do
		only[item.key] = item.key == opt.key
	end

	QG.ApplyTypeValues(only, true)
end

function QG.ToggleTypeOption(opt, mouseButton)
	if mouseButton == "RightButton" then
		QG.SoloTypeOption(opt)

		return
	end

	QG.soloRestore = nil
	QG.soloTarget = nil
	MAUTTAB = MAUTTAB or {}
	local target = not QG.GetTypeOption(opt)
	MapUtils:SV(MAUTTAB, opt.key, target)
	if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(opt.key, target) end
	if target then QG.EnsurePinsEnabled() end
	MapUtils:RefreshQuestGivers()
end

function QG.SetAllTypeOptions(value)
	QG.soloRestore = nil
	QG.soloTarget = nil
	local target = value == true
	local values = {}
	for _, opt in ipairs(QG.TYPE_OPTIONS) do
		values[opt.key] = target
	end

	QG.ApplyTypeValues(values, target)
end

function MapUtils:ResetQuestGiverTypeDefaults()
	QG.soloRestore = nil
	QG.soloTarget = nil
	MAUTTAB = MAUTTAB or {}
	for _, opt in ipairs(QG.TYPE_OPTIONS) do
		MAUTTAB[opt.key] = nil
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(opt.key, opt.default) end
	end

	MapUtils:RefreshQuestGivers()
end

function MapUtils:GetQuestGiverMenuNodes()
	local out = {}
	for _, opt in ipairs(QG.TYPE_OPTIONS) do
		local cur = opt
		tinsert(out, {
			id = cur.id,
			key = cur.key,
			label = cur.label,
			atlas = cur.atlas,
			file = cur.fileKey ~= nil and MapUtils[cur.fileKey] or cur.file,
			rightClick = true,
			getChecked = function() return QG.GetTypeOption(cur) end,
			toggle = function(mouseButton) QG.ToggleTypeOption(cur, mouseButton) end,
		})
	end

	tinsert(out, {divider = true})
	tinsert(out, {
		id = "lowlevel",
		key = "QUESTGIVERLOWLEVEL",
		label = "LID_QUESTTYPELOWLEVEL",
		atlas = {"TrivialQuests"},
		file = "Interface\\Minimap\\Tracking\\TrivialQuests",
		getChecked = function() return MapUtils:IsLowLevelQuestsShown() end,
		toggle = function() MapUtils:SetLowLevelQuestsShown(not MapUtils:IsLowLevelQuestsShown(), true) end,
	})
	tinsert(out, {divider = true})
	tinsert(out, {
		id = "showall",
		label = "LID_SHOWALL",
		action = true,
		toggle = function() QG.SetAllTypeOptions(true) end,
	})
	tinsert(out, {
		id = "hideall",
		label = "LID_HIDEALL",
		action = true,
		toggle = function() QG.SetAllTypeOptions(false) end,
	})
	tinsert(out, {
		id = "defaults",
		label = "LID_DEFAULTS",
		action = true,
		toggle = function() MapUtils:ResetQuestGiverTypeDefaults() end,
	})
	tinsert(out, {divider = true})
	tinsert(out, {
		id = "onlyhint",
		label = "LID_QUESTTYPEONLYHINT",
		hint = true,
	})

	return out
end

MapUtils.ProfileTable("QG", QG)
