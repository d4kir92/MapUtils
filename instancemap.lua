local _, MapUtils = ...
local MEDIA_PATH = "Interface\\AddOns\\MapUtils\\media\\"
local PIN_TOGGLE_KEYS = {
	["boss"] = "BOSSPINS",
	["item"] = "QUESTITEMPINS",
	["quest"] = "QUESTPINS",
	["entrance"] = "ENTRANCEPINS",
	["level"] = "LEVELPINS",
}

function MapUtils:IsInstanceMapEnabled()
	return not MapUtils.nativeInstanceMaps and MapUtils:GetConfig("SHOWINSTANCEMAPS", true) ~= false
end

local compendium = _G["AzerothCompendiumAPI"]
if type(compendium) == "table" and compendium.ShowInstanceMap ~= nil then
	function MapUtils:ShowInstanceMap(instances, level)
		return compendium.ShowInstanceMap(instances, level)
	end

	function MapUtils:IsInstanceMapShown()
		return compendium.IsInstanceMapShown()
	end

	function MapUtils:ToggleInstanceMap()
		if not compendium.ToggleInstanceMap() then MapUtils:INFO("No own map for this instance") end
	end

	function MapUtils:RefreshInstanceMap()
		if MapUtils.ClearDebugInstancePins ~= nil then MapUtils:ClearDebugInstancePins() end
		if compendium.RefreshInstanceMap ~= nil then compendium.RefreshInstanceMap() end
	end

	function MapUtils:GetInstanceMapMenuEntries()
		if compendium.GetInstanceMapMenuEntries ~= nil then return compendium.GetInstanceMapMenuEntries() end
		return nil
	end

	function MapUtils:SelectInstanceMapLevel(artKey)
		if compendium.SelectWorldMapInstanceLevel ~= nil then return compendium.SelectWorldMapInstanceLevel(artKey) end
		return false
	end

	if compendium.SetInstanceMapDebugHook ~= nil then
		local function ResolveArtKey(info)
			if info == nil then return nil end
			if info.file ~= nil then
				local stem = strmatch(tostring(info.file), "([^\\/]+)$")
				if stem ~= nil and stem ~= "" then return gsub(stem, "%.[^%.]+$", "") end
			end
			return info.key ~= nil and tostring(info.key) or nil
		end
		compendium.SetInstanceMapDebugHook({
			["isDebug"] = function() return MapUtils.IsDebug ~= nil and MapUtils:IsDebug() end,
			["getPins"] = function(info)
				local key = ResolveArtKey(info)
				MapUtils.activeInstanceArtKey = key
				MapUtils.activeInstanceID = info ~= nil and (type(info.inst) == "table" and info.inst.id or info.instanceID) or nil
				MapUtils.activeInstanceName = info ~= nil and (type(info.inst) == "table" and info.inst.name or info.instance) or nil
				if key == nil or MapUtils.GetDebugInstancePins == nil then return nil end
				return MapUtils:GetDebugInstancePins({["key"] = key})
			end,
			["onPinClick"] = function(pin, button)
				if button == "LeftButton" and MapUtils.IsDebug ~= nil and MapUtils:IsDebug() and MapUtils.HandleDebugRoutePinClick ~= nil and MapUtils:HandleDebugRoutePinClick(pin, button) then
					return true
				end
				if button == "LeftButton" and MapUtils.IsDebug ~= nil and MapUtils:IsDebug() and pin.row ~= nil and pin.row.debugEntry ~= nil then
					MapUtils:SelectDebugPin(pin.row.debugMapKey, pin.row.debugEntry)
					return true
				end
				return false
			end,
			["onCanvasClick"] = function(info, u, v, button)
				if MapUtils.HandleDebugInstanceCanvasClick ~= nil then return MapUtils:HandleDebugInstanceCanvasClick(ResolveArtKey(info), u, v, button) end
				return false
			end,
			["getPinAlpha"] = function(row)
				if row ~= nil and row.debugEntry ~= nil and MapUtils.GetDebugPinAlpha ~= nil then return MapUtils:GetDebugPinAlpha(row.debugEntry) end
				return nil
			end,
			["getPatrolDebug"] = function()
				if MapUtils.GetDebugPatrolState ~= nil then return MapUtils:GetDebugPatrolState() end
				return nil
			end,
			["onPatrolPointClick"] = function(index, button, entry)
				if MapUtils.OnDebugPatrolPointClick ~= nil then MapUtils:OnDebugPatrolPointClick(index, button, entry) end
			end,
		})
	end

	return
end

local art = {}
local function AddArt(instanceMapID, instanceName, levels)
	art[instanceMapID] = {}
	for i, level in ipairs(levels) do
		local mm = level[4]
		art[instanceMapID][i] = {
			["file"] = MEDIA_PATH .. level[1],
			["key"] = tostring(level[1]),
			["instanceID"] = instanceMapID,
			["instance"] = instanceName,
			["name"] = level[2],
			["source"] = level[3],
			["minimap"] = mm,
			["width"] = mm ~= nil and mm.w or 1024,
			["height"] = mm ~= nil and mm.h or (MapUtils.INSTANCEARTHEIGHTS ~= nil and MapUtils.INSTANCEARTHEIGHTS[tostring(level[1])] or 683),
			["fileWidth"] = mm ~= nil and mm.w or 1024,
			["fileHeight"] = mm ~= nil and mm.h or 1024,
			["zoom"] = 1,
		}
	end
end

for instanceMapID, entry in pairs(MapUtils.INSTANCEDATA ~= nil and MapUtils.INSTANCEDATA.art or {}) do
	AddArt(instanceMapID, entry[1], entry[2])
end

local function GetLevelLabel(levels, level)
	local instanceName = MapUtils:TransName(level.instance)
	if level.name == nil then return instanceName end
	for _, other in ipairs(levels) do
		if other.instance ~= level.instance then return instanceName .. " - " .. MapUtils:TransName(level.name) end
	end

	return MapUtils:TransName(level.name)
end

local activeInstanceName
local fdjSavedStrata
local fdjJournalHooked
local fdjOpenToken = 0

local function GetFDJ()
	local ac = _G["AzerothCompendiumAPI"]
	if type(ac) == "table" and ac.ShowBossLoot ~= nil then return nil end
	local fdj = _G["ForeverDungeonJournal_NS"]
	local journal = _G["ForeverDungeonJournalFrame"]
	if type(fdj) ~= "table" or type(fdj.DB) ~= "table" or type(fdj.OpenBossPage) ~= "function" or journal == nil then return nil end
	return fdj, journal
end

local function NormalizeFDJText(text)
	if type(text) ~= "string" or text == "" then return "" end
	local clean = strlower(text)
	clean = gsub(clean, "^the%s+", "")
	clean = gsub(clean, "%sthe%s+", " ")
	clean = gsub(clean, "[^%w]+", "")
	return clean
end

local function InstanceMatchesFDJ(instanceName, dungeonName)
	local instKey = NormalizeFDJText(instanceName)
	local fdjKey = NormalizeFDJText(dungeonName)
	if instKey == "" or fdjKey == "" then return false end
	if instKey == fdjKey then return true end
	return strfind(fdjKey, instKey, 1, true) ~= nil or strfind(instKey, fdjKey, 1, true) ~= nil
end

local function MatchesBossPart(fdjBossName, targetKey)
	if type(fdjBossName) ~= "string" or targetKey == "" then return false end
	local replaced = gsub(gsub(fdjBossName, "%s+[Aa][Nn][Dd]%s+", "|"), "[&/]", "|")
	if not strfind(replaced, "|", 1, true) then return false end
	for part in gmatch(replaced, "[^|]+") do
		if NormalizeFDJText(part) == targetKey then return true end
	end
	return false
end

local function MatchesBossExact(boss, fullKey, baseKey, angleKey, allowAngle)
	local bossKey = NormalizeFDJText(boss.name)
	if bossKey ~= "" and (bossKey == fullKey or bossKey == baseKey or (allowAngle and angleKey ~= "" and bossKey == angleKey)) then return true end
	if type(boss.aliases) == "table" then
		for _, alias in ipairs(boss.aliases) do
			local aliasKey = NormalizeFDJText(alias)
			if aliasKey ~= "" and (aliasKey == fullKey or aliasKey == baseKey or (allowAngle and angleKey ~= "" and aliasKey == angleKey)) then return true end
		end
	end
	return false
end

local function ScoreFDJBoss(boss, sameInst, npcID, fullKey, baseKey, angleKey)
	if type(boss) ~= "table" then return 0 end
	if npcID ~= nil and tonumber(boss.npcID) == npcID then return sameInst and 6 or 5 end
	if fullKey == "" and baseKey == "" then return 0 end
	if sameInst and MatchesBossExact(boss, fullKey, baseKey, angleKey, true) then return 4 end
	if sameInst and baseKey ~= "" and MatchesBossPart(boss.name, baseKey) then return 3 end
	if MatchesBossExact(boss, fullKey, baseKey, "", false) then return 2 end
	if baseKey ~= "" and MatchesBossPart(boss.name, baseKey) then return 1 end
	if sameInst and #baseKey >= 4 then
		local bossKey = NormalizeFDJText(boss.name)
		if strsub(bossKey, 1, #baseKey) == baseKey then return 1 end
	end
	return 0
end

local function ResolveFDJBoss(instanceName, row)
	local fdj = GetFDJ()
	if fdj == nil or type(row) ~= "table" then return nil end
	local npcID = tonumber(row[4])
	local bossName = type(row[5]) == "string" and row[5] or nil
	local fullKey = NormalizeFDJText(bossName)
	local baseText = bossName ~= nil and gsub(gsub(bossName, "%s*<[^>]*>%s*", " "), ",.*$", "") or nil
	local baseKey = NormalizeFDJText(baseText)
	local angleKey = NormalizeFDJText(bossName ~= nil and strmatch(bossName, "<([^>]+)>") or nil)
	local bestScore = 0
	local bestDungeon, bestIndex
	local bestCount = 0
	for dungeonName, data in pairs(fdj.DB) do
		if type(dungeonName) == "string" and type(data) == "table" and type(data.bosses) == "table" then
			local sameInst = InstanceMatchesFDJ(instanceName, dungeonName)
			for idx, boss in ipairs(data.bosses) do
				local score = ScoreFDJBoss(boss, sameInst, npcID, fullKey, baseKey, angleKey)
				if score > bestScore then
					bestScore = score
					bestDungeon = dungeonName
					bestIndex = idx
					bestCount = 1
				elseif score == bestScore and score > 0 then
					bestCount = bestCount + 1
				end
			end
		end
	end
	if bestScore == 0 then return nil end
	if bestScore <= 2 and bestCount > 1 then return nil end
	return bestDungeon, bestIndex
end

local function OpenBossInFDJ(level, row)
	local fdj, journal = GetFDJ()
	if fdj == nil then return false end
	local dungeonName, bossIndex = ResolveFDJBoss(level ~= nil and level.instance or activeInstanceName, row)
	if dungeonName == nil or bossIndex == nil then return false end
	if not fdjJournalHooked and journal.HookScript ~= nil then
		fdjJournalHooked = true
		journal:HookScript("OnHide", function(self)
			if fdjSavedStrata ~= nil then
				local prev = fdjSavedStrata
				fdjSavedStrata = nil
				pcall(self.SetFrameStrata, self, prev)
			end
		end)
	end
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() and WorldMapFrame.GetFrameStrata ~= nil and WorldMapFrame:GetFrameStrata() == "FULLSCREEN" and journal.GetFrameStrata ~= nil and journal.SetFrameStrata ~= nil then
		local cur = journal:GetFrameStrata()
		if cur ~= "FULLSCREEN_DIALOG" and cur ~= "TOOLTIP" then
			fdjSavedStrata = fdjSavedStrata or cur
			pcall(journal.SetFrameStrata, journal, "FULLSCREEN_DIALOG")
		end
	end
	if not journal:IsShown() then pcall(journal.Show, journal) end
	if journal.Raise ~= nil then pcall(journal.Raise, journal) end
	pcall(fdj.OpenBossPage, dungeonName, bossIndex)
	fdjOpenToken = fdjOpenToken + 1
	local token = fdjOpenToken
	if C_Timer ~= nil and C_Timer.After ~= nil then
		C_Timer.After(0, function()
			if token == fdjOpenToken and journal:IsShown() then pcall(fdj.OpenBossPage, dungeonName, bossIndex) end
		end)
	end
	return true
end

local CreateInstancePins = MapUtils.CreateInstancePins
function MapUtils:CreateInstancePins(parent, options)
	local onEnter = options.onEnter
	local getLevel = options.getLevel
	options.getLevel = function(row)
		local level = getLevel ~= nil and getLevel(row) or nil
		return level or (MapUtils:IsDebug() and 1 or nil)
	end
	options.onEnter = function(pin)
		if not pin.hoverHooked then
			pin.hoverHooked = true
			pin:HookScript("OnLeave", function(button) MapUtils:HidePinHighlight(button) end)
			pin:HookScript("OnHide", function(button) MapUtils:HidePinHighlight(button) end)
		end
		MapUtils:ShowPinHighlight(pin)
		if onEnter ~= nil then onEnter(pin) end
	end
	local onMouseUp = options.onMouseUp
	options.onMouseUp = function(pin, button)
		if button == "LeftButton" and MapUtils:IsDebug() and MapUtils.HandleDebugRoutePinClick ~= nil and MapUtils:HandleDebugRoutePinClick(pin, button) then
			return
		end
		if button == "LeftButton" and MapUtils:IsDebug() and pin.row ~= nil and pin.row.debugEntry ~= nil then
			MapUtils:SelectDebugPin(pin.row.debugMapKey, pin.row.debugEntry)
		elseif onMouseUp ~= nil then
			onMouseUp(pin, button)
		end
	end
	local set = CreateInstancePins(self, parent, options)
	local update = set.Update
	set.Update = function(pinSet, ...)
		update(pinSet, ...)
		for _, pin in ipairs(pinSet.pins) do
			if pin.row ~= nil and pin.row.debugEntry ~= nil then pin:SetAlpha(MapUtils:GetDebugPinAlpha(pin.row.debugEntry)) end
			pin.highlight:SetAlpha(0)
		end
	end
	return set
end
local instanceMap = MapUtils:CreateInstanceMap(
	{
		["media"] = MEDIA_PATH,
		["isDisabled"] = function() return not MapUtils:IsInstanceMapEnabled() end,
		["getLevels"] = function(instanceMapID) return art[instanceMapID] end,
		["getLabel"] = GetLevelLabel,
		["getLevelsTitle"] = function() return MapUtils:Trans("LID_MAPLEVELS") end,
		["getLevelPanelPos"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELPOS", nil) end,
		["setLevelPanelPos"] = function(pos) MapUtils:SetMapOption("INSTANCEMAPLEVELPOS", pos) end,
		["getLevelPanelCollapsed"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELCOLLAPSED", false) end,
		["setLevelPanelCollapsed"] = function(collapsed) MapUtils:SetMapOption("INSTANCEMAPLEVELCOLLAPSED", collapsed) end,
		["getToolbarPos"] = function() return MapUtils:GetConfig("INSTANCEMAPTOOLBARPOS", nil) end,
		["setToolbarPos"] = function(pos) MapUtils:SetMapOption("INSTANCEMAPTOOLBARPOS", pos) end,
		["isToolbarEnabled"] = function() return MapUtils:GetConfig("INSTANCEMAPTOOLBAR", true) ~= false end,
		["setToolbarEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEMAPTOOLBAR", enabled) end,
		["isGroupListEnabled"] = function() return MapUtils:GetConfig("INSTANCEMAPGROUPLIST", true) ~= false end,
		["setGroupListEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEMAPGROUPLIST", enabled) end,
		["hasExternalMenuButton"] = function() return true end,
		["getLevelUseNav"] = function() return MapUtils:GetConfig("INSTANCEMAPLEVELNAV", false) == true end,
		["setLevelUseNav"] = function(useNav) MapUtils:SetMapOption("INSTANCEMAPLEVELNAV", useNav == true) end,
		["getLevelToNavTooltip"] = function() return MapUtils:Trans("LID_MAPLEVELSTONAV") end,
		["getLevelToWidgetLabel"] = function() return MapUtils:Trans("LID_MAPLEVELSTOWIDGET") end,
		["getLevelToNavConfirm"] = function() return MapUtils:Trans("LID_MAPLEVELSTONAVCONFIRM") end,
		["getLevelToWidgetConfirm"] = function() return MapUtils:Trans("LID_MAPLEVELSTOWIDGETCONFIRM") end,
		["getPins"] = function(info)
			MapUtils.activeInstanceArtKey = info ~= nil and info.key or nil
			MapUtils.activeInstanceID = info ~= nil and info.instanceID or nil
			MapUtils.activeInstanceName = info ~= nil and info.instance or nil
			activeInstanceName = info ~= nil and info.instance or nil
			return MapUtils:GetDebugInstancePins(info)
		end,
		["onCanvasClick"] = function(info, u, v, button)
			if MapUtils.HandleDebugInstanceCanvasClick ~= nil then return MapUtils:HandleDebugInstanceCanvasClick(info ~= nil and info.key or nil, u, v, button) end
			return false
		end,
		["getPatrolDebug"] = function()
			if MapUtils.GetDebugPatrolState ~= nil then return MapUtils:GetDebugPatrolState() end
			return nil
		end,
		["onPatrolPointClick"] = function(index, button, entry)
			if MapUtils.OnDebugPatrolPointClick ~= nil then MapUtils:OnDebugPatrolPointClick(index, button, entry) end
		end,
		["getBossName"] = function(row) return MapUtils:TransName(row[5]) end,
		["getBossHint"] = function(row)
			if ResolveFDJBoss(activeInstanceName, row) == nil then return nil end
			return format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_OPENINDUNGEONJOURNAL"))
		end,
		["onBossClick"] = function(level, row) OpenBossInFDJ(level, row) end,
		["getLevelHint"] = function() return format("|cffffd100%s|r  %s", MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_SHOWDESTMAP")) end,
		["getCredit"] = function(level) return level.source and format(MapUtils:Trans("LID_MAPSOURCE"), level.source) or nil end,
		["getEntranceText"] = function(row) return MapUtils:Trans(row[4] == "raid" and "LID_RAIDENTRANCE" or "LID_DUNGEONENTRANCE") end,
		["isQuestPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceQuestPinVisible(row) end,
		["isItemPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceItemPinVisible(row[4]) end,
		["isMarkerPinVisible"] = function(row) return MapUtils:IsDebug() or MapUtils:IsInstanceMarkerPinVisible(row) end,
		["getQuestKindText"] = function(row) return MapUtils:Trans(row[1] == "queststart" and "LID_MAPPINQUESTSTART" or "LID_MAPPINQUESTEND") end,
		["getQuestTurnInLabel"] = function() return MapUtils:Trans("LID_QUESTTURNIN") end,
		["isPinEnabled"] = function(kind) return MapUtils:IsDebug() or MapUtils:GetConfig("INSTANCEPINS_" .. strupper(kind), true) ~= false end,
		["isPatrolEnabled"] = function() return MapUtils:GetConfig("INSTANCEPINS_PATROL", true) ~= false end,
		["isRouteEnabled"] = function() return MapUtils:GetConfig("INSTANCEPINS_ROUTE", true) ~= false end,
		["isRouteFullEnabled"] = function() return MapUtils:GetConfig("INSTANCEPINS_ROUTEFULL", false) == true end,
		["getRouteBossName"] = function(npcID)
			local bosses = MapUtils.INSTANCEPININFO and MapUtils.INSTANCEPININFO.bosses
			local b = bosses and bosses[npcID]
			return b ~= nil and MapUtils:TransName(b[1]) or tostring(npcID)
		end,
		["isPlayerPosEnabled"] = function() return MapUtils:GetConfig("INSTANCEPLAYERPOS", true) ~= false end,
		["isGroupPosEnabled"] = function() return MapUtils:GetConfig("INSTANCEGROUPPOS", true) ~= false end,
		["setPinEnabled"] = function(kind, enabled) MapUtils:SetSharedOption("INSTANCEPINS_" .. strupper(kind), enabled) end,
		["setPatrolEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEPINS_PATROL", enabled) end,
		["setRouteEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEPINS_ROUTE", enabled) end,
		["setRouteFullEnabled"] = function(enabled) MapUtils:SetSharedOption("INSTANCEPINS_ROUTEFULL", enabled) end,
		["getBossScale"] = function() return tonumber(MapUtils:GetConfig("INSTANCEPINS_BOSSSCALE", 1)) or 1 end,
		["setBossScale"] = function(value) MapUtils:SetMapOption("INSTANCEPINS_BOSSSCALE", value) end,
		["getBossScaleText"] = function(percent) return format(MapUtils:Trans("LID_BOSSPINSCALE"), percent) end,
		["getToggleText"] = function(kind, enabled) return MapUtils:Trans("LID_" .. (enabled and "HIDE" or "SHOW") .. PIN_TOGGLE_KEYS[kind]) end,
		["getPatrolToggleText"] = function(enabled) return MapUtils:Trans(enabled and "LID_PAUSEPATROLBOSSES" or "LID_PLAYPATROLBOSSES") end,
		["getRouteToggleText"] = function(enabled) return MapUtils:Trans(enabled and "LID_HIDEINSTANCEROUTE" or "LID_SHOWINSTANCEROUTE"), MapUtils:Trans("LID_RIGHTCLICK") .. ": " .. MapUtils:Trans("LID_SELECTINSTANCEROUTE") end,
	}
)

function MapUtils:ShowInstanceMap(instances, level)
	return instanceMap:Show(instances, level)
end

function MapUtils:IsInstanceMapShown()
	return instanceMap:IsShown()
end

function MapUtils:SelectInstanceMapLevel(artKey)
	return instanceMap:SelectLevelByKey(artKey)
end

function MapUtils:RefreshInstanceMap()
	if MapUtils.ClearDebugInstancePins ~= nil then MapUtils:ClearDebugInstancePins() end
	instanceMap:Invalidate()
end

function MapUtils:ToggleInstanceMap()
	if not instanceMap:Toggle() then MapUtils:INFO("No own map for this instance") end
end

function MapUtils:GetInstanceMapMenuEntries()
	return instanceMap:GetMenuEntries()
end
