local _, MapUtils = ...
local ICON = MapUtils:GetAddonIcon()
local DEFAULT_WIDTH = 760
local DEFAULT_HEIGHT = 540
local MIN_WIDTH = 620
local PREVIEW_DIR = "Interface\\AddOns\\MapUtils\\media\\previews\\"
local ADDED_0927 = "2026-09-27"
local ADDED_0928 = "2026-09-28"
local ADDED_1004 = "2026-10-04"
local ADDED_1019 = "2026-10-19"
local ADDED_1022 = "2026-10-22"
local ADDED_1104 = "2026-11-04"
local ADDED_1202 = "2026-12-02"
local SHARED_KEYS = {"DUNGEONWORLDMAPPINS", "MEETINGSTONEWORLDMAPPINS", "DUNGEONMINIMAPPINS", "MEETINGSTONEMINIMAPPINS", "INSTANCEMAPTOOLBAR", "INSTANCEMAPGROUPLIST", "INSTANCEPINS_BOSS", "INSTANCEPINS_PATROL", "INSTANCEPINS_ROUTE", "INSTANCEPINS_ROUTEFULL", "INSTANCEPINS_ITEM", "INSTANCEPINS_QUEST", "INSTANCEPINS_ENTRANCE", "INSTANCEPINS_LEVEL", "INSTANCEPLAYERPOS", "INSTANCEGROUPPOS", "BOSSDRAGONS", "BOSSRAREDRAGONS", "RAREALERT_DUNGEON", "RAREALERT_WORLD"}
local function SharedDefault(key)
	if key == "DESIGN" then return "modern" end

	return key ~= "BOSSDRAGONS" and key ~= "BOSSRAREDRAGONS" and key ~= "RAREALERT_WORLD" and key ~= "INSTANCEPINS_ROUTEFULL"
end
local maset = nil
if MapUtils.RegisterInstancePinScale ~= nil then MapUtils:RegisterInstancePinScale(function() return MAUTTAB end) end
local sharedCheckboxes = {}
local cvarCheckboxes = {}
local guildCheckboxes = {}
local optionCheckboxes = {}
local styleControls = {}
local Appearance = {}
local ShareUI = {
	choices = {
		{["value"] = "OFF", ["label"] = "LID_SHAREMODE_OFF"},
		{["value"] = "SAFE", ["label"] = "LID_SHAREMODE_SAFE"},
		{["value"] = "ALWAYS", ["label"] = "LID_SHAREMODE_ALWAYS"},
	},
	dropdowns = {},
}
local Preset = {}
Preset.LIST = {
	{
		["key"] = "CLASSIC",
		["label"] = "LID_PRESETCLASSIC",
		["desc"] = "LID_PRESETCLASSICDESC",
		["oneMap"] = false,
		["mapStyle"] = "MAP",
		["cityStyle"] = "MAP",
		["reveal"] = false,
		["simple"] = false,
		["fade"] = false,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = false,
			["NOTIFYWIDGET"] = false,
			["MAPSETTINGSWIDGET"] = false,
			["PARTYWIDGET"] = false,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = false,
			["DUNGEONWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = false,
			["MEETINGSTONEWORLDMAPPINS"] = false,
			["CROSSINGWORLDMAPPINS"] = false,
			["TOWNPOIS"] = false,
			["CAPITALPOIS"] = false,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = false,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = false,
			["COMMUNITYMEMBERPINS"] = false,
			["LIBRARYBOOKWORLDMAPPINS"] = false,
			["PROFESSIONWORLDMAPPINS"] = false,
			["DARKMOONWORLDMAPPINS"] = false,
			["NPCSERVICEWORLDMAPPINS"] = false,
			["CONVERGENCEWORLDMAPPINS"] = false
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = false,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	},
	{
		["key"] = "RETAIL",
		["label"] = "LID_PRESETRETAIL",
		["desc"] = "LID_PRESETRETAILDESC",
		["oneMap"] = false,
		["mapStyle"] = "MAP",
		["cityStyle"] = "MAP",
		["reveal"] = true,
		["simple"] = false,
		["zoom"] = true,
		["fade"] = true,
		["zoneLevels"] = true,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = true,
			["NOTIFYWIDGET"] = true,
			["MAPSETTINGSWIDGET"] = false,
			["PARTYWIDGET"] = false,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = true,
			["DUNGEONWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["MEETINGSTONEWORLDMAPPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = true,
			["COMMUNITYMEMBERPINS"] = true,
			["LIBRARYBOOKWORLDMAPPINS"] = true,
			["PROFESSIONWORLDMAPPINS"] = true,
			["DARKMOONWORLDMAPPINS"] = true,
			["NPCSERVICEWORLDMAPPINS"] = true,
			["CONVERGENCEWORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = false,
			["CROSSINGWORLDMAPPINS"] = false,
			["TOWNPOIS"] = false,
			["CAPITALPOIS"] = false
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	},
	{
		["key"] = "ONEMAP",
		["label"] = "LID_PRESETONEMAP",
		["desc"] = "LID_PRESETONEMAPDESC",
		["oneMap"] = true,
		["mapStyle"] = "MIXED",
		["cityStyle"] = "MIXED",
		["reveal"] = true,
		["zoom"] = true,
		["fade"] = true,
		["zoneLevels"] = true,
		["widgets"] = {
			["COORDSWIDGET"] = true,
			["TOOLTIPWIDGET"] = true,
			["TOGGLEWIDGET"] = true,
			["NOTIFYWIDGET"] = true,
			["MAPSETTINGSWIDGET"] = true,
			["PARTYWIDGET"] = true,
			["PLAYERWIDGET"] = false
		},
		["pins"] = {
			["WORLDMAPPINS"] = true,
			["VESSELWORLDMAPPINS"] = true,
			["DUNGEONWORLDMAPPINS"] = true,
			["MEETINGSTONEWORLDMAPPINS"] = true,
			["FLIGHTWORLDMAPPINS"] = true,
			["CROSSINGWORLDMAPPINS"] = true,
			["TOWNPOIS"] = true,
			["CAPITALPOIS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true,
			["QUESTTURNINWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["FRIENDMEMBERPINS"] = true,
			["COMMUNITYMEMBERPINS"] = true,
			["LIBRARYBOOKWORLDMAPPINS"] = true,
			["PROFESSIONWORLDMAPPINS"] = true,
			["DARKMOONWORLDMAPPINS"] = true,
			["NPCSERVICEWORLDMAPPINS"] = true,
			["CONVERGENCEWORLDMAPPINS"] = true
		},
		["pinAzeroth"] = {
			["FLIGHTWORLDMAPPINS"] = true,
			["GUILDMEMBERPINS"] = true,
			["QUESTGIVERWORLDMAPPINS"] = true
		}
	}
}

function Preset.MarkWhatsNewSeen()
	if maset == nil or type(MAUTTAB) ~= "table" then return end
	MAUTTAB.WHATSNEW = MAUTTAB.WHATSNEW or {}
	MAUTTAB.WHATSNEW.seen = MAUTTAB.WHATSNEW.seen or {}
	local since = "2026-11-13"
	for _, element in ipairs(maset.elements or {}) do
		if element.settingLabel and not element.isCategory and not element.hidden and element.whatsNew ~= false then
			local added = element.added
			if type(added) == "number" then added = date("%Y-%m-%d", added) end
			if type(added) == "string" and added:match("^%d%d%d%d%-%d%d%-%d%d$") and added >= since then
				local id = tostring(element.added) .. ":" .. element.settingLabel
				if element.frame and element.frame.slider and element.keywords and element.keywords ~= "" then id = id .. ":" .. element.keywords end
				local category = element.category
				local visible = true
				while category do
					if category.hidden then
						visible = false
						break
					end

					id = (category.settingLabel or category.key) .. ":" .. id
					category = category.category
				end

				if visible then MAUTTAB.WHATSNEW.seen[id] = true end
			end
		end
	end
end

function Preset.FindByKey(key)
	for _, entry in ipairs(Preset.LIST) do
		if entry.key == key then return entry end
	end

	return Preset.LIST[2] or Preset.LIST[1]
end

function MapUtils:SetModuleEnabled(key, enabled)
	if key == nil then return end
	local val = enabled == true
	MAUTTAB = MAUTTAB or {}
	if key == "INSTANCEMAPS" then
		if MapUtils.nativeInstanceMaps then
			MapUtils:SetMapOption("DUNGEONMAPS", val)
			MapUtils:SetMapOption("RAIDMAPS", val)
		else
			MapUtils:SetMapOption("SHOWINSTANCEMAPS", val, function()
				if not MapUtils:IsInstanceMapEnabled() and MapUtils:IsInstanceMapShown() then MapUtils:ToggleInstanceMap() end
			end)
		end
	elseif key == "RAREALERTS" then
		if val then
			if not MapUtils:IsModuleEnabled("RAREALERTS") then MapUtils:SetSharedOption("RAREALERT_DUNGEON", true) end
		else
			MapUtils:SetSharedOption("RAREALERT_DUNGEON", false)
			MapUtils:SetSharedOption("RAREALERT_WORLD", false)
			if MapUtils.RareAlert ~= nil then MapUtils.RareAlert:Hide() end
		end
	elseif key == "GATHERNODES" then
		MapUtils:SV(MAUTTAB, "GATHERNODEMINIMAPICONS", val)
		if MapUtils.RefreshGatherNodes then MapUtils:RefreshGatherNodes() end
	else
		MapUtils:SV(MAUTTAB, "MOD_" .. key, val)
		if key == "MAPWINDOW" then
			if MapUtils.RefreshWorldMapFrame then MapUtils:RefreshWorldMapFrame() end
			if MapUtils.RefreshWorldMapPlayerArrow then MapUtils:RefreshWorldMapPlayerArrow() end
			if MapUtils.RefreshSimpleMapFrame then MapUtils:RefreshSimpleMapFrame() end
			if MapUtils.OnOneMapChanged then MapUtils:OnOneMapChanged() end
			if MapUtils.RefreshReveal then MapUtils:RefreshReveal() end
			if MapUtils.RefreshDiscoveryAreas then MapUtils:RefreshDiscoveryAreas() end
			if MapUtils.RefreshCoords then MapUtils:RefreshCoords() end
			if MapUtils.RefreshZoneInfo then MapUtils:RefreshZoneInfo() end
		elseif key == "MAPICONS" or (MapUtils.PinVisibility ~= nil and MapUtils.PinVisibility.parentModules[key] == "MAPICONS") then
			if MapUtils.RefreshPins then MapUtils:RefreshPins() end
			if MapUtils.RefreshTransports then MapUtils:RefreshTransports() end
			if MapUtils.RefreshAreaPOIs then MapUtils:RefreshAreaPOIs() end
			if MapUtils.RefreshLibraryBooks then MapUtils:RefreshLibraryBooks() end
			if MapUtils.RefreshProfessionLocations then MapUtils:RefreshProfessionLocations() end
			if MapUtils.RefreshDarkmoonFaire then MapUtils:RefreshDarkmoonFaire() end
			if MapUtils.RefreshNpcServices then MapUtils:RefreshNpcServices() end
			if MapUtils.RefreshGatherNodes then MapUtils:RefreshGatherNodes() end
			if MapUtils.RefreshQuestGivers then MapUtils:RefreshQuestGivers() end
			if MapUtils.RefreshQuestTurnIns then MapUtils:RefreshQuestTurnIns() end
			if MapUtils.RefreshQuestNameplates then MapUtils:RefreshQuestNameplates() end
			if MapUtils.RefreshPinToggles then MapUtils:RefreshPinToggles() end
			if key == "MAPICONS" then Appearance.Sync() end
		elseif key == "NAVIGATION" then
			if MapUtils.UpdateWaypointPinBadge then MapUtils:UpdateWaypointPinBadge() end
			if MapUtils.RefreshMapSearch then MapUtils:RefreshMapSearch() end
			if MapUtils.RefreshNavWidget then MapUtils:RefreshNavWidget() end
		elseif key == "SOCIAL" then
			if MapUtils.RefreshPartyMembers then MapUtils:RefreshPartyMembers() end
			if MapUtils.RefreshGuildMembers then MapUtils:RefreshGuildMembers() end
			if MapUtils.RefreshFriendMembers then MapUtils:RefreshFriendMembers() end
			if MapUtils.RefreshCommunityMembers then MapUtils:RefreshCommunityMembers() end
			if MapUtils.RefreshCustomMarkers then MapUtils:RefreshCustomMarkers() end
			if MapUtils.RefreshPinToggles then MapUtils:RefreshPinToggles() end
		elseif key == "BATTLEFIELDMAP" then
			if MapUtils.RefreshBattlefieldMap then MapUtils:RefreshBattlefieldMap() end
		end
	end

	if maset ~= nil and maset.SyncModuleToggle ~= nil then
		maset:SyncModuleToggle(key, MapUtils:IsModuleEnabled(key))
	end
end

function Appearance.Sync()
	if Appearance.modeCards ~= nil then
		Appearance.modeCards:SetValue(MapUtils:GetConfig("ONEMAP", true) and "ONEMAP" or "ZONES")
	end

	if Appearance.frameCards ~= nil then
		Appearance.frameCards:SetValue(MapUtils:GetConfig("WORLDMAPSIMPLE", false) and "SIMPLE" or "STANDARD")
	end

	if Appearance.styleCards ~= nil then
		Appearance.styleCards:SetValue(MapUtils:GetMapStyleOption("MAPSTYLE"))
	end

	if Appearance.cityStyleCards ~= nil then
		Appearance.cityStyleCards:SetValue(MapUtils:GetMapStyleOption("CITYMAPSTYLE"))
	end

	if Appearance.moduleGrid ~= nil then
		Appearance.moduleGrid:Refresh()
	end

	if maset ~= nil and maset.RefreshIconMatrices ~= nil then
		maset:RefreshIconMatrices()
	end

	if maset ~= nil and maset.moduleCategories ~= nil then
		for key, header in pairs(maset.moduleCategories) do
			if header.SetModuleEnabled ~= nil then header:SetModuleEnabled(MapUtils:IsModuleEnabled(key), true) end
		end
	end
end

function MapUtils:OpenMapEditMode()
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, "EDITMODETIPSHOWN", true)
	if MapUtils.HideUIHelpTip ~= nil then MapUtils:HideUIHelpTip("MapUtilsEditMode") end
	if maset ~= nil and maset:IsShown() then maset:Hide() end
	if WorldMapFrame ~= nil and not WorldMapFrame:IsShown() and (InCombatLockdown == nil or not InCombatLockdown()) then
		if ToggleWorldMap ~= nil then
			pcall(ToggleWorldMap)
		elseif ShowUIPanel ~= nil then
			pcall(ShowUIPanel, WorldMapFrame)
		else
			WorldMapFrame:Show()
		end
	end

	if MapUtils.SetMapEditMode ~= nil then
		C_Timer.After(0, function()
			if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then MapUtils:SetMapEditMode(true) end
		end)
	end
end

function Preset.Apply(entry, overrides)
	if entry == nil then return end
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB["PRESETSHOWN"] == false then Preset.MarkWhatsNewSeen() end
	MapUtils:SV(MAUTTAB, "PRESETSHOWN", true)
	MapUtils:SV(MAUTTAB, "SHAREPROMPTSHOWN", true)
	MapUtils:SV(MAUTTAB, "MAPPRESET", entry.key)
	local useOneMap
	if overrides ~= nil and overrides.oneMap ~= nil then
		useOneMap = overrides.oneMap == true
	else
		useOneMap = entry.oneMap == true
	end
	if (useOneMap or entry.zoom ~= nil) and MapUtils.IsWorldMapWheelZoomAvailable and MapUtils:IsWorldMapWheelZoomAvailable() then
		MapUtils:SetMapOption("WORLDMAPZOOM", useOneMap or entry.zoom == true)
	end

	MapUtils:SetOneMapEnabled(useOneMap)
	local mapStyle = overrides and overrides.mapStyle or entry.mapStyle
	local cityStyle = overrides and overrides.mapStyle or entry.cityStyle
	MapUtils:SetMapStyleOption("MAPSTYLE", mapStyle)
	MapUtils:SetMapStyleOption("CITYMAPSTYLE", cityStyle)
	if MapUtils:HasRevealData() and entry.reveal ~= nil then
		MapUtils:SetMapOption(
			"REVEALMAP",
			entry.reveal == true,
			function()
				MapUtils:RefreshReveal()
				MapUtils:RefreshZoneDetail()
			end
		)
	end

	local useSimple
	if overrides ~= nil and overrides.simple ~= nil then
		useSimple = overrides.simple == true
	else
		useSimple = entry.simple
	end
	if useSimple ~= nil and MapUtils.IsSimpleMapFrameAvailable and MapUtils:IsSimpleMapFrameAvailable() and not MapUtils:IsSimpleMapFrameByLeatrix() and not MapUtils:IsSimpleMapFrameByEllesmere() then
		MapUtils:SetMapOption("WORLDMAPSIMPLE", useSimple == true, function() MapUtils:RefreshSimpleMapFrame() end)
	end

	if entry.fade ~= nil then MapUtils:SetMapOption("WORLDMAPFADE", entry.fade == true, function() MapUtils:RefreshWorldMapFrame() end) end
	if entry.zoneLevels ~= nil then MapUtils:SetMapOption("ZONELEVELS", entry.zoneLevels == true) end
	for key, shown in pairs(entry.widgets or {}) do
		MapUtils:SV(MAUTTAB, key .. "_SHOWN", shown == true)
	end

	for key, enabled in pairs(entry.pins or {}) do
		MapUtils:SetMapOption(key .. "_ENABLED", enabled == true)
		if enabled == true and key ~= "GUILDMEMBERPINS" then
			if MapUtils.KeepPinAzerothState ~= nil then MapUtils:KeepPinAzerothState(key, true) end
			if (key == "DUNGEONWORLDMAPPINS" or key == "MEETINGSTONEWORLDMAPPINS") and MapUtils.SetSharedSetting ~= nil then
				MapUtils:SetSharedSetting(key, true)
			else
				MapUtils:SV(MAUTTAB, key, true)
			end
		end
	end

	for key, azeroth in pairs(entry.pinAzeroth or {}) do
		if key == "GUILDMEMBERPINS" then
			MapUtils:SV(MAUTTAB, "GUILDMEMBERPINS_ZONE", true)
			MapUtils:SV(MAUTTAB, "GUILDMEMBERPINS_AZEROTH", azeroth == true)
			MapUtils:SetGuildOption("GUILDMEMBERPINS", true)
		else
			MapUtils:SV(MAUTTAB, key, true)
			if MapUtils.SetPinAzerothShown ~= nil then MapUtils:SetPinAzerothShown(key, true, azeroth == true) end
		end
	end

	if overrides ~= nil then
		if overrides.shareGuild ~= nil and MapUtils.SetPositionShareMode ~= nil then MapUtils:SetPositionShareMode("GUILD", overrides.shareGuild) end
		if overrides.shareFriend ~= nil and MapUtils.SetPositionShareMode ~= nil then MapUtils:SetPositionShareMode("FRIEND", overrides.shareFriend) end
		if overrides.shareCommunity ~= nil and MapUtils.SetPositionShareMode ~= nil then MapUtils:SetPositionShareMode("COMMUNITY", overrides.shareCommunity) end
	end

	if MapUtils.RefreshMapEditElements ~= nil then MapUtils:RefreshMapEditElements() end
	if MapUtils.RefreshCoords ~= nil then MapUtils:RefreshCoords() end
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	if MapUtils.RefreshTransports ~= nil then MapUtils:RefreshTransports() end
	if MapUtils.RefreshAreaPOIs ~= nil then MapUtils:RefreshAreaPOIs() end
	if MapUtils.RefreshQuestGivers ~= nil then MapUtils:RefreshQuestGivers() end
	if MapUtils.RefreshQuestTurnIns ~= nil then MapUtils:RefreshQuestTurnIns() end
	if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
	if MapUtils.RefreshFriendMembers ~= nil then MapUtils:RefreshFriendMembers() end
	if MapUtils.RefreshCommunityMembers ~= nil then MapUtils:RefreshCommunityMembers() end
	if MapUtils.RefreshLibraryBooks ~= nil then MapUtils:RefreshLibraryBooks() end
	if MapUtils.RefreshNpcServices ~= nil then MapUtils:RefreshNpcServices() end
	if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
	Appearance.Sync()
	if maset ~= nil then maset:UpdateDependencies() end
	if Preset.wizard ~= nil and Preset.wizard.win ~= nil then Preset.wizard.win:Hide() end
end

function Preset.CreateWizard()
	if Preset.wizard ~= nil then return Preset.wizard end
	local state = {
		["oneMap"] = true,
		["simple"] = false,
		["mapStyle"] = "MIXED",
		["presetKey"] = "ONEMAP",
		["shareGuild"] = "OFF",
		["shareFriend"] = "OFF",
		["shareCommunity"] = "OFF",
	}
	local simpleAvail = MapUtils.IsSimpleMapFrameAvailable and MapUtils:IsSimpleMapFrameAvailable()
	local simpleExt = simpleAvail and (MapUtils:IsSimpleMapFrameByLeatrix() and MapUtils:Trans("LID_REVEALLEATRIX") or MapUtils:IsSimpleMapFrameByEllesmere() and "EllesmereUI") or nil
	local modeGroup, frameGroup, styleGroup, presetGroup
	local editPreviewTitle, editPreviewDesc
	local shareRows, shareNoteTitle, shareNoteDesc

	local function CommitWizard()
		local entry = Preset.FindByKey(state.presetKey)
		local overrides = {
			["oneMap"] = state.oneMap == true,
			["simple"] = simpleAvail and not simpleExt and (state.simple == true) or nil,
			["mapStyle"] = not simpleAvail and state.mapStyle or nil,
			["shareGuild"] = state.shareGuild,
			["shareFriend"] = state.shareFriend,
			["shareCommunity"] = state.shareCommunity,
		}
		Preset.Apply(entry, overrides)
	end

	local wizard = MapUtils:CreateUIWizard({
		["name"] = "MapUtilsPresetDialog",
		["title"] = format("|T%d:16:16:0:0|t %s", ICON, MapUtils:Trans("LID_WIZARDTITLE")),
		["width"] = 560,
		["height"] = 472,
		["steps"] = {
			{
				["title"] = "LID_WIZARDSTEP1TITLE",
				["subtitle"] = "LID_WIZARDSTEP1DESC",
				["build"] = function(panel, wiz)
					modeGroup = wiz:CreateChoiceGroup(panel, {
						["label"] = "LID_MAPMODE",
						["columns"] = 2,
						["imageHeight"] = 78,
						["maxImageHeight"] = 84,
						["cardHeight"] = 130,
						["value"] = "ONEMAP",
						["choices"] = {
							{
								["value"] = "ZONES",
								["label"] = "LID_MAPMODEZONES",
								["desc"] = "LID_MAPMODEZONESDESC",
								["texture"] = PREVIEW_DIR .. "mode_zones.blp",
							},
							{
								["value"] = "ONEMAP",
								["label"] = "LID_MAPMODEONEMAP",
								["desc"] = "LID_MAPMODEONEMAPDESC",
								["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
							},
						},
						["func"] = function(val)
							state.oneMap = val == "ONEMAP"
							if state.oneMap and state.presetKey == "CLASSIC" then
								state.presetKey = "ONEMAP"
							elseif not state.oneMap and state.presetKey == "ONEMAP" then
								state.presetKey = "RETAIL"
							end
						end,
					})
					modeGroup:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)

					if simpleAvail then
						frameGroup = wiz:CreateChoiceGroup(panel, {
							["label"] = "LID_MAPFRAME",
							["columns"] = 2,
							["imageHeight"] = 78,
							["maxImageHeight"] = 84,
							["cardHeight"] = 130,
							["value"] = "STANDARD",
							["choices"] = {
								{
									["value"] = "STANDARD",
									["label"] = "LID_MAPFRAMESTANDARD",
									["desc"] = "LID_MAPFRAMESTANDARDDESC",
									["texture"] = PREVIEW_DIR .. "frame_standard.blp",
									["disabled"] = simpleExt ~= nil,
									["disabledText"] = simpleExt,
								},
								{
									["value"] = "SIMPLE",
									["label"] = "LID_MAPFRAMESIMPLE",
									["desc"] = "LID_MAPFRAMESIMPLEDESC",
									["texture"] = PREVIEW_DIR .. "frame_simple.blp",
									["disabled"] = simpleExt ~= nil,
									["disabledText"] = simpleExt,
								},
							},
							["func"] = function(val) state.simple = val == "SIMPLE" end,
						})
						frameGroup:SetPoint("TOPLEFT", modeGroup, "BOTTOMLEFT", 0, -10)
					else
						styleGroup = wiz:CreateChoiceGroup(panel, {
							["label"] = "LID_ZONEMAPSTYLE",
							["columns"] = 3,
							["imageHeight"] = 72,
							["cardHeight"] = 128,
							["value"] = "MIXED",
							["choices"] = {
								{
									["value"] = "MAP",
									["label"] = "LID_MAPSTYLEMAP",
									["desc"] = "LID_MAPSTYLEMAPSHORT",
									["texture"] = PREVIEW_DIR .. "style_map.blp",
								},
								{
									["value"] = "MIXED",
									["label"] = "LID_MAPSTYLEMIXED",
									["desc"] = "LID_MAPSTYLEMIXEDSHORT",
									["texture"] = PREVIEW_DIR .. "style_mixed.blp",
								},
								{
									["value"] = "TERRAIN",
									["label"] = "LID_MAPSTYLETERRAIN",
									["desc"] = "LID_MAPSTYLETERRAINSHORT",
									["texture"] = PREVIEW_DIR .. "style_terrain.blp",
								},
							},
							["func"] = function(val) state.mapStyle = val end,
						})
						styleGroup:SetPoint("TOPLEFT", modeGroup, "BOTTOMLEFT", 0, -10)
					end
				end,
				["onShow"] = function()
					if modeGroup then modeGroup:SetValue(state.oneMap and "ONEMAP" or "ZONES") end
					if frameGroup then frameGroup:SetValue(state.simple and "SIMPLE" or "STANDARD") end
					if styleGroup then styleGroup:SetValue(state.mapStyle) end
				end,
			},
			{
				["title"] = "LID_WIZARDSTEP2TITLE",
				["subtitle"] = "LID_WIZARDSTEP2DESC",
				["build"] = function(panel, wiz)
					presetGroup = wiz:CreateChoiceGroup(panel, {
						["columns"] = 3,
						["imageHeight"] = 72,
						["cardHeight"] = 148,
						["value"] = "ONEMAP",
						["choices"] = {
							{
								["value"] = "CLASSIC",
								["label"] = "LID_PRESETCLASSIC",
								["desc"] = "LID_PRESETCLASSICDESC",
								["texture"] = PREVIEW_DIR .. "style_map.blp",
							},
							{
								["value"] = "RETAIL",
								["label"] = "LID_PRESETRETAIL",
								["desc"] = "LID_PRESETRETAILDESC",
								["texture"] = PREVIEW_DIR .. "mode_zones.blp",
							},
							{
								["value"] = "ONEMAP",
								["label"] = "LID_PRESETONEMAP",
								["desc"] = "LID_PRESETONEMAPDESC",
								["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
							},
						},
						["func"] = function(val) state.presetKey = val end,
					})
					presetGroup:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)

					local box = CreateFrame("Frame", nil, panel)
					box:SetPoint("TOPLEFT", presetGroup, "BOTTOMLEFT", 0, -14)
					box:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -162)
					box:SetHeight(106)
					local bg = box:CreateTexture(nil, "BACKGROUND")
					bg:SetAllPoints(box)
					MapUtils.UI:SetSolidColor(bg, 0.08, 0.09, 0.12, 0.85)
					local topLine = box:CreateTexture(nil, "BORDER")
					topLine:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
					topLine:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
					topLine:SetHeight(1)
					MapUtils.UI:SetSolidColor(topLine, 1, 0.82, 0, 0.5)

					local preview = box:CreateTexture(nil, "ARTWORK")
					preview:SetSize(164, 82)
					preview:SetPoint("LEFT", box, "LEFT", 12, 0)
					preview:SetTexture(PREVIEW_DIR .. "editmode.blp")

					editPreviewTitle = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
					editPreviewTitle:SetPoint("TOPLEFT", preview, "TOPRIGHT", 12, -4)
					editPreviewTitle:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -14)
					editPreviewTitle:SetJustifyH("LEFT")
					editPreviewTitle:SetTextColor(1, 0.85, 0.25)

					editPreviewDesc = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					editPreviewDesc:SetPoint("TOPLEFT", editPreviewTitle, "BOTTOMLEFT", 0, -6)
					editPreviewDesc:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -12, 10)
					editPreviewDesc:SetJustifyH("LEFT")
					editPreviewDesc:SetJustifyV("TOP")
					editPreviewDesc:SetWordWrap(true)
				end,
				["onShow"] = function()
					if presetGroup then presetGroup:SetValue(state.presetKey) end
					if editPreviewTitle then editPreviewTitle:SetText(MapUtils:Trans("LID_WIZARDEDITMODETITLE")) end
					if editPreviewDesc then editPreviewDesc:SetText(MapUtils:Trans("LID_WIZARDEDITMODEDESC")) end
				end,
			},
			{
				["title"] = "LID_WIZARDSTEP3TITLE",
				["subtitle"] = "LID_WIZARDSTEP3DESC",
				["build"] = function(panel, wiz)
					shareRows = {}
					local card = CreateFrame("Frame", nil, panel)
					card:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
					card:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
					local cardBg = card:CreateTexture(nil, "BACKGROUND")
					cardBg:SetAllPoints(card)
					MapUtils.UI:SetSolidColor(cardBg, 0.08, 0.09, 0.12, 0.85)
					local cardLine = card:CreateTexture(nil, "BORDER")
					cardLine:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
					cardLine:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, 0)
					cardLine:SetHeight(1)
					MapUtils.UI:SetSolidColor(cardLine, 1, 0.82, 0, 0.45)

					local defs = {
						{key = "shareGuild", label = "LID_GUILDMEMBERSHARE", desc = "LID_GUILDMEMBERSHAREDESC"},
					}
					if MapUtils.RefreshFriendMembers ~= nil then
						tinsert(defs, {key = "shareFriend", label = "LID_FRIENDMEMBERSHARE", desc = "LID_FRIENDMEMBERSHAREDESC"})
					end
					if MapUtils.RefreshCommunityMembers ~= nil then
						tinsert(defs, {key = "shareCommunity", label = "LID_COMMUNITYMEMBERSHARE", desc = "LID_COMMUNITYMEMBERSHAREDESC"})
					end

					local rowH = 44
					card:SetHeight(16 + #defs * rowH)
					for idx, def in ipairs(defs) do
						local row = CreateFrame("Frame", nil, card)
						row:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -8 - (idx - 1) * rowH)
						row:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -8 - (idx - 1) * rowH)
						row:SetHeight(rowH - 4)
						local dd = MapUtils.UI:CreateStandaloneDropdown(wiz.win, row, {
							["name"] = "MapUtilsWizardShare" .. idx,
							["width"] = 210,
							["height"] = 26,
							["value"] = state[def.key],
							["choices"] = ShareUI.choices,
							["tooltipTitle"] = def.label,
							["tooltip"] = def.desc,
							["func"] = function(val) state[def.key] = val end,
						})
						dd:SetPoint("RIGHT", row, "RIGHT", 0, 0)
						local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
						lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
						lbl:SetPoint("RIGHT", dd, "LEFT", -12, 0)
						lbl:SetJustifyH("LEFT")
						lbl:SetWordWrap(true)
						lbl:SetText(MapUtils:Trans(def.label))
						tinsert(wiz.groups, dd)
						tinsert(shareRows, {key = def.key, label = def.label, lbl = lbl, dd = dd})
					end

					local info = CreateFrame("Frame", nil, panel)
					info:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -14)
					info:SetPoint("TOPRIGHT", card, "BOTTOMRIGHT", 0, -14)
					info:SetHeight(112)
					local infoBg = info:CreateTexture(nil, "BACKGROUND")
					infoBg:SetAllPoints(info)
					MapUtils.UI:SetSolidColor(infoBg, 0.08, 0.09, 0.12, 0.72)
					local infoLine = info:CreateTexture(nil, "BORDER")
					infoLine:SetPoint("TOPLEFT", info, "TOPLEFT", 0, 0)
					infoLine:SetPoint("TOPRIGHT", info, "TOPRIGHT", 0, 0)
					infoLine:SetHeight(1)
					MapUtils.UI:SetSolidColor(infoLine, 1, 0.82, 0, 0.35)

					shareNoteTitle = info:CreateFontString(nil, "OVERLAY", "GameFontNormal")
					shareNoteTitle:SetPoint("TOPLEFT", info, "TOPLEFT", 14, -12)
					shareNoteTitle:SetPoint("TOPRIGHT", info, "TOPRIGHT", -14, -12)
					shareNoteTitle:SetJustifyH("LEFT")
					shareNoteTitle:SetTextColor(1, 0.85, 0.25)

					shareNoteDesc = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					shareNoteDesc:SetPoint("TOPLEFT", shareNoteTitle, "BOTTOMLEFT", 0, -6)
					shareNoteDesc:SetPoint("BOTTOMRIGHT", info, "BOTTOMRIGHT", -14, 10)
					shareNoteDesc:SetJustifyH("LEFT")
					shareNoteDesc:SetJustifyV("TOP")
					shareNoteDesc:SetWordWrap(true)
				end,
				["onShow"] = function()
					for _, entry in ipairs(shareRows or {}) do
						entry.lbl:SetText(MapUtils:Trans(entry.label))
						entry.dd:SetValue(state[entry.key] or "OFF")
						if entry.dd.ApplyTheme then entry.dd:ApplyTheme() end
					end

					if shareNoteTitle then shareNoteTitle:SetText(MapUtils:Trans("LID_WIZARDSHARENOTETITLE")) end
					if shareNoteDesc then shareNoteDesc:SetText(MapUtils:Trans("LID_WIZARDSHARENOTEDESC")) end
				end,
			},
		},
		["onFinish"] = function() CommitWizard() end,
		["extraFinish"] = {
			["label"] = "LID_WIZARDFINISHANDEDIT",
			["func"] = function() MapUtils:OpenMapEditMode() end,
		},
		["onClose"] = function(_, finished)
			if not finished and MAUTTAB ~= nil and MAUTTAB["PRESETSHOWN"] == false then
				Preset.MarkWhatsNewSeen()
				MapUtils:SV(MAUTTAB, "PRESETSHOWN", true)
				MapUtils:SV(MAUTTAB, "SHAREPROMPTSHOWN", true)
			end
		end,
	})

	Preset.state = state
	Preset.wizard = wizard

	return wizard
end

function Preset.Show(confirm)
	Preset.confirm = confirm == true
	local wiz = Preset.CreateWizard()
	Preset.state.oneMap = MapUtils:IsOneMap() == true
	Preset.state.simple = MapUtils:GetConfig("WORLDMAPSIMPLE", false) == true
	Preset.state.mapStyle = MapUtils:GetMapStyleOption("MAPSTYLE")
	Preset.state.presetKey = MapUtils:GetConfig("MAPPRESET", Preset.state.oneMap and "ONEMAP" or "RETAIL")
	Preset.state.shareGuild = MapUtils.GetPositionShareMode ~= nil and MapUtils:GetPositionShareMode("GUILD") or "OFF"
	Preset.state.shareFriend = MapUtils.GetPositionShareMode ~= nil and MapUtils:GetPositionShareMode("FRIEND") or "OFF"
	Preset.state.shareCommunity = MapUtils.GetPositionShareMode ~= nil and MapUtils:GetPositionShareMode("COMMUNITY") or "OFF"
	wiz:Open(1)
end

function ShareUI.CreateWorldMapPopup()
	if ShareUI.popup ~= nil then return ShareUI.popup end
	local defs = {
		{channel = "GUILD", label = "LID_GUILDMEMBERSHARE", desc = "LID_GUILDMEMBERSHAREDESC"},
	}
	if MapUtils.RefreshFriendMembers ~= nil then
		tinsert(defs, {channel = "FRIEND", label = "LID_FRIENDMEMBERSHARE", desc = "LID_FRIENDMEMBERSHAREDESC"})
	end
	if MapUtils.RefreshCommunityMembers ~= nil then
		tinsert(defs, {channel = "COMMUNITY", label = "LID_COMMUNITYMEMBERSHARE", desc = "LID_COMMUNITYMEMBERSHAREDESC"})
	end

	local rowH = 42
	local width = 490
	local height = 150 + #defs * rowH
	local popup = CreateFrame("Frame", "MapUtilsSharePrompt", UIParent)
	popup:SetSize(width, height)
	popup:SetFrameStrata("FULLSCREEN_DIALOG")
	popup:SetToplevel(true)
	popup:EnableMouse(true)
	popup:SetClampedToScreen(true)
	popup:Hide()

	local UI = MapUtils.UI
	local bg = popup:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(popup)
	local roundBorder = UI:CreateRoundShape(popup, "BACKGROUND", -8, UI.RADIUS.window, popup, 0)
	local roundBg = UI:CreateRoundShape(popup, "BACKGROUND", -7, UI.RADIUS.window - 1, popup, 1)
	local edges = {}
	local function MakeEdge(p1, p2, w, h)
		local t = popup:CreateTexture(nil, "BORDER")
		t:SetPoint(p1, popup, p1, 0, 0)
		t:SetPoint(p2, popup, p2, 0, 0)
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
		tinsert(edges, t)
	end

	MakeEdge("TOPLEFT", "TOPRIGHT", nil, 1)
	MakeEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	MakeEdge("TOPLEFT", "BOTTOMLEFT", 1, nil)
	MakeEdge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)

	local header = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	header:SetPoint("TOPLEFT", popup, "TOPLEFT", 16, -14)
	header:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -40, -14)
	header:SetJustifyH("LEFT")

	local closeBtn = CreateFrame("Button", nil, popup)
	closeBtn:SetSize(22, 22)
	closeBtn:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -10, -10)
	local closeTex = closeBtn:CreateTexture(nil, "OVERLAY")
	closeTex:SetTexture(UI.MEDIA .. "close")
	closeTex:SetSize(12, 12)
	closeTex:SetPoint("CENTER")
	closeBtn:HookScript("OnEnter", function() closeTex:SetVertexColor(1, 1, 1, 1) end)
	closeBtn:HookScript("OnLeave", function()
		local p = UI:GetPalette(popup.design or (MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever"))
		closeTex:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
	end)
	closeBtn:SetScript("OnClick", function()
		popup:Hide()
	end)

	local desc = popup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	desc:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
	desc:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -16, -38)
	desc:SetJustifyH("LEFT")
	desc:SetWordWrap(true)

	local sep = popup:CreateTexture(nil, "ARTWORK")
	sep:SetPoint("TOPLEFT", popup, "TOPLEFT", 14, -74)
	sep:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -14, -74)
	sep:SetHeight(1)

	local pending = {}
	local rows = {}
	for idx, def in ipairs(defs) do
		local row = CreateFrame("Frame", nil, popup)
		row:SetPoint("TOPLEFT", popup, "TOPLEFT", 16, -84 - (idx - 1) * rowH)
		row:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -16, -84 - (idx - 1) * rowH)
		row:SetHeight(rowH - 4)
		local dd = UI:CreateStandaloneDropdown(popup, row, {
			["name"] = "MapUtilsSharePromptDD" .. idx,
			["width"] = 215,
			["height"] = 26,
			["value"] = "OFF",
			["choices"] = ShareUI.choices,
			["tooltipTitle"] = def.label,
			["tooltip"] = def.desc,
			["func"] = function(val) pending[def.channel] = val end,
		})
		dd:SetPoint("RIGHT", row, "RIGHT", 0, 0)
		local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
		lbl:SetPoint("RIGHT", dd, "LEFT", -10, 0)
		lbl:SetJustifyH("LEFT")
		lbl:SetWordWrap(true)
		tinsert(rows, {channel = def.channel, label = def.label, lbl = lbl, dd = dd})
	end

	local saveBtn = CreateFrame("Button", "MapUtilsSharePromptSave", popup)
	saveBtn:SetSize(96, 26)
	saveBtn:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -16, 12)
	local saveBorder = UI:CreateRoundShape(saveBtn, "BACKGROUND", -8, UI.RADIUS.control, saveBtn, 0)
	local saveBg = UI:CreateRoundShape(saveBtn, "BACKGROUND", -7, UI.RADIUS.control - 1, saveBtn, 1)
	local saveLabel = saveBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	saveLabel:SetPoint("CENTER", saveBtn, "CENTER", 0, 0)
	local saveHovered = false
	local function PaintSaveButton(p)
		p = p or UI:GetPalette(popup.design or (MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever"))
		saveBorder:SetShown(true)
		saveBg:SetShown(true)
		if p.native == true then
			saveBorder:Paint(saveHovered and p.accent or p.pillBorder)
			saveBg:Paint(saveHovered and p.cardSelected or p.pillBg)
			saveLabel:SetTextColor(1, 0.9, 0.55)
		else
			saveBorder:Paint(p.accent)
			saveBg:Paint(saveHovered and p.accent or (p.accentDark or p.selected))
			saveLabel:SetTextColor(1, 1, 1)
		end
	end

	saveBtn:HookScript("OnEnter", function()
		saveHovered = true
		PaintSaveButton()
	end)
	saveBtn:HookScript("OnLeave", function()
		saveHovered = false
		PaintSaveButton()
	end)
	saveBtn:SetScript("OnClick", function()
		MAUTTAB = MAUTTAB or {}
		for _, entry in ipairs(rows) do
			if pending[entry.channel] ~= nil and MapUtils.SetPositionShareMode ~= nil then
				MapUtils:SetPositionShareMode(entry.channel, pending[entry.channel])
			end
		end

		MapUtils:SV(MAUTTAB, "SHAREPROMPTSHOWN", true)
		popup:Hide()
	end)

	local allOffBtn = CreateFrame("Button", "MapUtilsSharePromptAllOff", popup)
	allOffBtn:SetSize(112, 26)
	allOffBtn:SetPoint("RIGHT", saveBtn, "LEFT", -8, 0)
	local allOffBorder = UI:CreateRoundShape(allOffBtn, "BACKGROUND", -8, UI.RADIUS.control, allOffBtn, 0)
	local allOffBg = UI:CreateRoundShape(allOffBtn, "BACKGROUND", -7, UI.RADIUS.control - 1, allOffBtn, 1)
	local allOffLabel = allOffBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	allOffLabel:SetPoint("CENTER", allOffBtn, "CENTER", 0, 0)
	local allOffHovered = false
	local function PaintAllOffButton(p)
		p = p or UI:GetPalette(popup.design or (MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever"))
		allOffBorder:SetShown(true)
		allOffBg:SetShown(true)
		if p.native == true then
			allOffBorder:Paint(allOffHovered and p.accent or p.cardBorder)
			allOffBg:Paint(allOffHovered and p.cardHead or p.cardBg)
			allOffLabel:SetTextColor(unpack(allOffHovered and {1, 0.9, 0.55} or p.text))
		else
			allOffBorder:Paint(allOffHovered and p.accent or (p.cardBorder or p.windowBorder))
			allOffBg:Paint(allOffHovered and (p.hover or p.selected) or (p.control or p.cardBg))
			allOffLabel:SetTextColor(unpack(allOffHovered and {1, 1, 1} or p.text))
		end
	end

	allOffBtn:HookScript("OnEnter", function()
		allOffHovered = true
		PaintAllOffButton()
	end)
	allOffBtn:HookScript("OnLeave", function()
		allOffHovered = false
		PaintAllOffButton()
	end)
	allOffBtn:SetScript("OnClick", function()
		MAUTTAB = MAUTTAB or {}
		for _, entry in ipairs(rows) do
			pending[entry.channel] = "OFF"
			entry.dd:SetValue("OFF")
			if MapUtils.SetPositionShareMode ~= nil then MapUtils:SetPositionShareMode(entry.channel, "OFF") end
		end

		MapUtils:SV(MAUTTAB, "SHAREPROMPTSHOWN", true)
		popup:Hide()
	end)

	local settingsHint = popup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	settingsHint:SetPoint("LEFT", popup, "BOTTOMLEFT", 16, 24)
	settingsHint:SetPoint("RIGHT", allOffBtn, "LEFT", -10, 0)
	settingsHint:SetJustifyH("LEFT")
	settingsHint:SetWordWrap(true)

	function popup:ApplyTheme()
		local design = MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever"
		popup.design = design
		local p = UI:GetPalette(design)
		local modern = p.native ~= true
		bg:SetShown(not modern)
		roundBorder:SetShown(modern)
		roundBg:SetShown(modern)
		for _, e in ipairs(edges) do
			e:SetShown(not modern)
			if not modern then UI:SetSolidColor(e, unpack(p.windowBorder)) end
		end

		if modern then
			roundBorder:Paint(p.windowBorder)
			roundBg:Paint(p.windowBg)
		else
			UI:SetSolidColor(bg, unpack(p.windowBg))
		end

		UI:SetSolidColor(sep, unpack(p.sectionLine or p.windowBorder))
		header:SetTextColor(unpack(p.title or {1, 0.82, 0}))
		desc:SetTextColor(unpack(p.text or {0.92, 0.92, 0.92}))
		settingsHint:SetTextColor(unpack(p.muted or {0.65, 0.65, 0.65}))
		closeTex:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
		PaintSaveButton(p)
		PaintAllOffButton(p)
		for _, entry in ipairs(rows) do
			entry.lbl:SetTextColor(unpack(p.labelText or {1, 0.82, 0}))
			if entry.dd.ApplyTheme then entry.dd:ApplyTheme() end
		end
	end

	function popup:RefreshContent()
		header:SetText(format("|T%d:16:16:0:0|t %s", ICON, MapUtils:Trans("LID_SHAREPROMPTTITLE")))
		desc:SetText(MapUtils:Trans("LID_SHAREPROMPTDESC"))
		settingsHint:SetText(MapUtils:Trans("LID_SHAREPROMPTHINT"))
		saveLabel:SetText(MapUtils:Trans("LID_SAVE"))
		allOffLabel:SetText(MapUtils:Trans("LID_SHAREPROMPTALLOFF"))
		saveBtn:SetWidth(math.max(90, math.ceil((saveLabel:GetStringWidth() or 60) + 28)))
		allOffBtn:SetWidth(math.max(106, math.ceil((allOffLabel:GetStringWidth() or 80) + 26)))
		for _, entry in ipairs(rows) do
			local cur = MapUtils.GetPositionShareMode ~= nil and MapUtils:GetPositionShareMode(entry.channel) or "OFF"
			pending[entry.channel] = cur
			entry.lbl:SetText(MapUtils:Trans(entry.label))
			entry.dd:SetValue(cur)
		end

		self:ApplyTheme()
	end

	ShareUI.popup = popup

	return popup
end

function ShareUI.MaybeShowWorldMapPopup()
	if type(MAUTTAB) ~= "table" or MAUTTAB["PRESETSHOWN"] ~= true or MAUTTAB["SHAREPROMPTSHOWN"] == true then return end
	if Preset.wizard ~= nil and Preset.wizard.win ~= nil and Preset.wizard.win:IsShown() then return end
	if InCombatLockdown ~= nil and InCombatLockdown() then return end
	if WorldMapFrame == nil or not WorldMapFrame:IsShown() then return end
	local popup = ShareUI.CreateWorldMapPopup()
	if popup:IsShown() then return end
	popup:RefreshContent()
	popup:SetFrameStrata("FULLSCREEN_DIALOG")
	popup:SetFrameLevel(math.max(100, (WorldMapFrame:GetFrameLevel() or 0) + 50))
	popup:ClearAllPoints()
	popup:SetPoint("CENTER", WorldMapFrame, "CENTER", 0, 0)
	popup:Show()
	popup:Raise()
end

if WorldMapFrame ~= nil then
	WorldMapFrame:HookScript("OnShow", function()
		if type(MAUTTAB) ~= "table" or MAUTTAB["PRESETSHOWN"] ~= true or MAUTTAB["SHAREPROMPTSHOWN"] == true then return end
		C_Timer.After(0.15, ShareUI.MaybeShowWorldMapPopup)
	end)
	WorldMapFrame:HookScript("OnHide", function()
		if ShareUI.popup ~= nil and ShareUI.popup:IsShown() then ShareUI.popup:Hide() end
	end)
end

function MapUtils:OnPositionShareChanged(channel, mode)
	local dd = ShareUI.dropdowns[channel]
	if dd ~= nil and dd.SetValue ~= nil and dd.value ~= mode then dd:SetValue(mode) end
end

function MapUtils:RefreshGuildPasswordUI()
	if maset == nil or ShareUI.gmPwdEdit == nil then return end
	local pwd, usePwd, activeTag, isGM, guildKey = MapUtils:GetGuildPasswordState()
	local hasActive = type(activeTag) == "string" and activeTag ~= ""
	local showGM = guildKey ~= nil and isGM
	local showMember = guildKey ~= nil and not isGM and hasActive
	local showAny = showGM or showMember
	local showUse = (showGM and pwd ~= "") or showMember

	maset:SetElementShown(ShareUI.gmPwdEdit, showGM)
	maset:SetElementShown(ShareUI.memberPwdEdit, showMember)
	maset:SetElementShown(ShareUI.pwdActionRow, showAny)
	maset:SetElementShown(ShareUI.usePwdCheck, showUse)

	if showGM and ShareUI.gmPwdEdit.control ~= nil and not ShareUI.gmPwdEdit.control:HasFocus() then
		ShareUI.gmPwdEdit:SetValue(pwd)
	end

	if showMember and ShareUI.memberPwdEdit.control ~= nil and not ShareUI.memberPwdEdit.control:HasFocus() then
		ShareUI.memberPwdEdit:SetValue(pwd)
	end

	local matches = false
	if pwd ~= "" and guildKey ~= nil then
		if isGM or not hasActive then
			matches = true
		else
			matches = MapUtils:ComputeGuildPasswordTag(guildKey, pwd) == activeTag
		end
	end

	if ShareUI.pwdActionRow ~= nil and ShareUI.pwdActionRow.Label ~= nil then
		if showGM then
			if pwd ~= "" then
				ShareUI.pwdActionRow.Label:SetText("|cff40ff60" .. MapUtils:Trans("LID_GUILDPASSWORDSTATUS_GMACTIVE") .. "|r")
			else
				ShareUI.pwdActionRow.Label:SetText("|cffaaaaaa" .. MapUtils:Trans("LID_GUILDPASSWORDSTATUS_GMOFF") .. "|r")
			end
		elseif showMember then
			if pwd == "" then
				ShareUI.pwdActionRow.Label:SetText("|cffaaaaaa" .. MapUtils:Trans("LID_GUILDPASSWORDSTATUS_OPTIONAL") .. "|r")
			elseif matches then
				ShareUI.pwdActionRow.Label:SetText("|cff40ff60" .. MapUtils:Trans("LID_GUILDPASSWORDSTATUS_MATCH") .. "|r")
			else
				ShareUI.pwdActionRow.Label:SetText("|cffff5555" .. MapUtils:Trans("LID_GUILDPASSWORDSTATUS_MISMATCH") .. "|r")
			end
		end
	end

	if ShareUI.usePwdCheck ~= nil then
		ShareUI.usePwdCheck:SetChecked(usePwd and matches)
		if ShareUI.usePwdCheck.SetEnabled ~= nil then ShareUI.usePwdCheck:SetEnabled(matches) end
	end
end

function MapUtils:ShowPresetDialog(confirm)
	Preset.Show(confirm ~= false)
end

MapUtils:RegisterSharedSettings({
	keys = {"GUILDMEMBERPINS", "GUILDMEMBERLEVEL", "GUILDMEMBERNAME", "GUILDMEMBERSHARE", "GUILDMEMBERZONES"},
	rawKeys = {"GUILDMEMBERSHAREMODE"},
	getDB = function()
		MAUTTAB = MAUTTAB or {}

		return MAUTTAB
	end,
	get = function(key)
		if key == "GUILDMEMBERSHAREMODE" then return MapUtils.GetPositionShareMode ~= nil and MapUtils:GetPositionShareMode("GUILD") or "OFF" end
		local value = MAUTTAB[key]
		if value == nil and GHTABPC then value = GHTABPC[key] end
		if value == nil then value = key == "GUILDMEMBERPINS" or key == "GUILDMEMBERZONES" end
		MAUTTAB[key] = value

		return value
	end,
	set = function(key, value)
		if key == "GUILDMEMBERSHAREMODE" then
			local norm = MapUtils:NormalizePositionShareMode(value)
			MAUTTAB["GUILDMEMBERSHAREMODE"] = norm
			MAUTTAB["GUILDMEMBERSHARE"] = norm ~= "OFF"

			return
		end

		MAUTTAB[key] = value
		if key == "GUILDMEMBERSHARE" then
			if value == false then
				MAUTTAB["GUILDMEMBERSHAREMODE"] = "OFF"
			elseif MAUTTAB["GUILDMEMBERSHAREMODE"] == nil or MAUTTAB["GUILDMEMBERSHAREMODE"] == "OFF" then
				MAUTTAB["GUILDMEMBERSHAREMODE"] = "ALWAYS"
			end
		end
	end,
	onChange = function(key, value)
		if key == "GUILDMEMBERSHAREMODE" or key == "GUILDMEMBERSHARE" then
			if MapUtils.OnPositionShareChanged ~= nil and MapUtils.GetPositionShareMode ~= nil then
				MapUtils:OnPositionShareChanged("GUILD", MapUtils:GetPositionShareMode("GUILD"))
			end

			if MapUtils.RefreshGuildMembers then MapUtils:RefreshGuildMembers() end

			return
		end

		if guildCheckboxes[key] then
			guildCheckboxes[key]:SetChecked(value)
			maset:UpdateDependencies()
		end
		if MapUtils.RefreshGuildMembers then MapUtils:RefreshGuildMembers() end
	end
})

function MapUtils:GetConfig(key, value)
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB[key] == nil then MAUTTAB[key] = value end

	return MAUTTAB[key]
end

function MapUtils:GetMapViewMode()
	MAUTTAB = MAUTTAB or {}
	if MAUTTAB["MAPVIEWMODE"] == nil then MAUTTAB["MAPVIEWMODE"] = MAUTTAB["REMEMBERMAPVIEW"] and "LOCATION" or "PLAYER" end
	if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("MAPWINDOW") then return "PLAYER" end

	return MAUTTAB["MAPVIEWMODE"]
end

function MapUtils:ToggleSettings()
	if maset == nil then return end
	maset:Toggle()
end

function MapUtils:IsBossDragonShown(rank)
	return MapUtils:GetConfig((rank == 2 or rank == 4) and "BOSSRAREDRAGONS" or "BOSSDRAGONS", false) ~= false
end

function MapUtils:SyncDesignControl(value)
	if Appearance.designDropdown ~= nil and Appearance.designDropdown.SetValue ~= nil and Appearance.designDropdown.value ~= value then
		Appearance.designDropdown:SetValue(value)
	end

	if maset ~= nil and maset.SetDesign ~= nil then maset:SetDesign(value) end
	if ShareUI.popup ~= nil and ShareUI.popup.ApplyTheme ~= nil then ShareUI.popup:ApplyTheme() end
end

function MapUtils:OnSharedOptionChanged(key, value)
	if key == "DESIGN" then
		if MapUtils.SetDesign ~= nil then MapUtils:SetDesign(value, true) end
		return
	end

	if sharedCheckboxes[key] ~= nil then sharedCheckboxes[key]:SetChecked(value) end
	if maset ~= nil then maset:UpdateDependencies() end
	if key == "RAREALERT_DUNGEON" or key == "RAREALERT_WORLD" then
		if MapUtils.RareAlert ~= nil then
			if not MapUtils:IsModuleEnabled("RAREALERTS") then
				MapUtils.RareAlert:Hide()
			elseif MapUtils.RareAlert.SyncEvents ~= nil then
				MapUtils.RareAlert:SyncEvents()
			end
		end
		if maset ~= nil and maset.SyncModuleToggle ~= nil then maset:SyncModuleToggle("RAREALERTS", MapUtils:IsModuleEnabled("RAREALERTS")) end
		Appearance.Sync()
		return
	end

	MapUtils:RefreshPins()
	if MapUtils.RefreshInstanceMap ~= nil then MapUtils:RefreshInstanceMap() end
	if MapUtils.RefreshInstancePosition ~= nil then MapUtils:RefreshInstancePosition() end
	Appearance.Sync()
end

function MapUtils:SetSharedOption(key, value)
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, key, value)
	MapUtils:SetSharedSetting(key, value)
	MapUtils:OnSharedOptionChanged(key, value)
end

function MapUtils:SetMapOption(key, value, func)
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, key, value)
	if optionCheckboxes[key] then optionCheckboxes[key]:SetChecked(value) end
	if maset ~= nil then maset:UpdateDependencies() end
	if func then func() end
	Appearance.Sync()
end

function MapUtils:OnOneMapChanged()
	MapUtils:RefreshZoneDetail()
	MapUtils.OneMapPinCache = {}
	MapUtils:RefreshPins()
	MapUtils:InstallCombatPins()
	if MapUtils.RefreshMapSettingsWidget ~= nil then MapUtils:RefreshMapSettingsWidget() end
	Appearance.Sync()
end

function MapUtils:SetOneMapEnabled(value)
	MapUtils:SetMapOption("ONEMAP", value == true, function() MapUtils:OnOneMapChanged() end)
end

function MapUtils:GetMapStyleOption(key)
	MAUTTAB = MAUTTAB or {}
	if key == "CITYMAPSTYLE" then
		local city = MAUTTAB["CITYMAPSTYLE"]
		if city ~= nil then return city end
		local zone = MAUTTAB["MAPSTYLE"] or "MIXED"
		if zone == "RELIEF" or zone == "MIX3D" then return "MIXED" end

		return zone
	end

	local style = MAUTTAB["MAPSTYLE"] or "MIXED"
	if (style == "RELIEF" or style == "MIX3D") and (MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData()) then return "MIXED" end

	return style
end

function MapUtils:OnMapStyleChanged(key, style)
	local controls = styleControls[key]
	if controls ~= nil and controls[2] ~= nil then controls[2](style) end
	MapUtils:RefreshZoneDetail()
	if MapUtils.RefreshMapSettingsWidget ~= nil then MapUtils:RefreshMapSettingsWidget() end
	Appearance.Sync()
end

function MapUtils:SetMapStyleOption(key, style)
	if key == "MAPSTYLE" and (style == "RELIEF" or style == "MIX3D") and (MapUtils.HasMap3DData == nil or not MapUtils:HasMap3DData()) then return end
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, key, style)
	local controls = styleControls[key]
	if controls ~= nil and controls[1] ~= nil and controls[1].SetValue ~= nil then controls[1]:SetValue(style) end
	if maset ~= nil then maset:UpdateDependencies() end
	MapUtils:OnMapStyleChanged(key, style)
end

function MapUtils:SetGuildOption(key, value)
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, key, value)
	MapUtils:SetSharedSetting(key, value)
	if guildCheckboxes[key] then
		guildCheckboxes[key]:SetChecked(value)
		if maset ~= nil then maset:UpdateDependencies() end
	end
	if MapUtils.RefreshGuildMembers then MapUtils:RefreshGuildMembers() end
end

MapUtils:RegisterSharedSettings(
	{
		["keys"] = SHARED_KEYS,
		["rawKeys"] = {"DESIGN"},
		["getDB"] = function() return MAUTTAB end,
		["get"] = function(key)
			if key == "DESIGN" and MapUtils.GetDesign ~= nil then return MapUtils:GetDesign() end

			return MapUtils:GetConfig(key, SharedDefault(key))
		end,
		["set"] = function(key, value) MAUTTAB[key] = value end,
		["onChange"] = function(key, value) MapUtils:OnSharedOptionChanged(key, value) end,
	}
)

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(MAUTTAB) ~= "table" then return nil end
	if type(MAUTTAB["COLLAPSED"]) ~= "table" then return nil end

	return MAUTTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(MAUTTAB) ~= "table" then return end
	if type(MAUTTAB["COLLAPSED"]) ~= "table" then MAUTTAB["COLLAPSED"] = {} end
	if collapsed then
		MAUTTAB["COLLAPSED"][key] = true
	else
		MAUTTAB["COLLAPSED"][key] = nil
	end
end

local function AddCategory(key, level, label, added, desc, toggle, isPage, navIcon, navSection, hideInNav)
	return maset:AddCategory({
		["label"] = label or ("LID_" .. key),
		["desc"] = desc,
		["key"] = key,
		["search"] = key,
		["level"] = level,
		["added"] = added,
		["toggle"] = toggle,
		["isPage"] = isPage,
		["navIcon"] = navIcon,
		["navSection"] = navSection,
		["hideInNav"] = hideInNav
	})
end

local function Requires(control, key)
	return maset:AddDependency(control, function() return type(MAUTTAB) == "table" and MAUTTAB[key] == true end)
end

local function MakeCheckboxTextFunc(labelKey, icon, suffixFunc)
	if icon == nil and suffixFunc == nil then return nil end

	return function()
		local prefix
		if type(icon) == "table" then
			local atlas = icon.atlas
			if atlas ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(atlas) then
				prefix = CreateAtlasMarkup ~= nil and CreateAtlasMarkup(atlas, 16, 16) or format("|A:%s:16:16|a", atlas)
			elseif icon.fallback ~= nil then
				prefix = format("|T%s:16:16:0:0|t", icon.fallback)
			end
		elseif icon ~= nil then
			prefix = format("|T%s:16:16:0:0|t", icon)
		end

		local text = MapUtils:Trans(labelKey)
		if prefix ~= nil then text = prefix .. " " .. text end
		if suffixFunc ~= nil then
			local suffix = suffixFunc()
			if suffix ~= nil and suffix ~= "" then text = text .. " " .. suffix end
		end

		return text
	end
end

local function AddCheckbox(key, default, func, label, added, icon, suffixFunc)
	local labelKey = label or ("LID_" .. key)
	optionCheckboxes[key] = maset:AddCheckbox({
		["label"] = labelKey,
		["textFunc"] = MakeCheckboxTextFunc(labelKey, icon, suffixFunc),
		["search"] = key,
		["added"] = added,
		["value"] = MapUtils:GetConfig(key, default),
		["func"] = function(value)
			MapUtils:SV(MAUTTAB, key, value)
			if func then func() end
			Appearance.Sync()
			maset:UpdateDependencies()
		end
	})

	return optionCheckboxes[key]
end

function MapUtils:SyncOptionCheckbox(key, value)
	local box = optionCheckboxes[key]
	if box ~= nil and box.SetChecked ~= nil then box:SetChecked(value == true) end
	if maset ~= nil and maset.RefreshIconMatrices ~= nil then maset:RefreshIconMatrices() end
end

local function AddSharedCheckbox(key, label, added)
	sharedCheckboxes[key] = maset:AddCheckbox(
		{
			["label"] = label,
			["search"] = key,
			["added"] = added,
			["value"] = MapUtils:GetConfig(key, SharedDefault(key)),
			["func"] = function(value) MapUtils:SetSharedOption(key, value) end
		}
	)
	return sharedCheckboxes[key]
end

local function GetCVarValue(cvar)
	local getter = C_CVar and C_CVar.GetCVar or GetCVar
	if getter == nil then return nil end

	return getter(cvar)
end

local function AddCVarCheckbox(cvar, label, added)
	if GetCVarValue(cvar) == nil then return AddCheckbox(strupper(cvar), MapUtils:GetCoordsOptionDefault(cvar), function() MapUtils:RefreshCoords() end, label, added) end
	cvarCheckboxes[strlower(cvar)] = maset:AddCheckbox(
		{
			["label"] = label,
			["search"] = cvar,
			["added"] = added,
			["value"] = GetCVarValue(cvar) == "1",
			["func"] = function(value)
				local setter = C_CVar and C_CVar.SetCVar or SetCVar
				if setter ~= nil then setter(cvar, value and "1" or "0") end
				MapUtils:RefreshCoords()
				maset:UpdateDependencies()
			end
		}
	)

	return cvarCheckboxes[strlower(cvar)]
end

local function IsAnyCoordsShown()
	return MapUtils:IsCoordsOptionEnabled("worldMapShowPlayerCoords") or MapUtils:IsCoordsOptionEnabled("worldMapShowCursorCoords")
end

local function AddTooltip(control, titleKey, textKey)
	if control == nil then return nil end
	if maset ~= nil and maset.AddTooltip ~= nil then return maset:AddTooltip(control, titleKey, textKey) end
	local function OnEnter(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(MapUtils:Trans(titleKey), 1, 1, 1)
		GameTooltip:AddLine(MapUtils:Trans(textKey), nil, nil, nil, true)
		GameTooltip:Show()
	end

	local function OnLeave(sel)
		if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
	end

	for _, region in ipairs({control, control.holder}) do
		if region.EnableMouse ~= nil and (region ~= control or region.IsMouseEnabled ~= nil and not region:IsMouseEnabled()) then region:EnableMouse(true) end
		region:HookScript("OnEnter", OnEnter)
		region:HookScript("OnLeave", OnLeave)
	end

	return control
end

local function AddDropdown(key, default, choices, func, label, added)
	return maset:AddDropdown({
		["label"] = label or ("LID_" .. key),
		["search"] = key,
		["added"] = added,
		["value"] = MapUtils:GetConfig(key, default),
		["choices"] = choices,
		["func"] = function(value)
			MapUtils:SV(MAUTTAB, key, value)
			if func then func(value) end
		end
	})
end

local function AddSlider(key, default, minValue, maxValue, step, func, label, added, commitOnRelease)
	return maset:AddSlider({
		["label"] = label or ("LID_" .. key),
		["search"] = key,
		["added"] = added,
		["value"] = MapUtils:GetConfig(key, default),
		["min"] = minValue,
		["max"] = maxValue,
		["step"] = step,
		["decimals"] = 0,
		["commitOnRelease"] = commitOnRelease,
		["func"] = function(value)
			MapUtils:SV(MAUTTAB, key, value)
			if func then func() end
		end
	})
end

local function AddPlayerArrowSettings()
	AddCategory("PLAYERARROW", 2, "LID_PLAYERARROW", "2027-01-01")
	local arrowChoices = {{["value"] = "DEFAULT", ["label"] = "LID_WORLDMAPPLAYERDEFAULT", ["menuAtlas"] = MapUtils.worldMapArrowAtlas}}
	for _, style in ipairs(MapUtils.worldMapArrowStyles) do
		local name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[string.upper(style)] or style
		table.insert(arrowChoices, {["value"] = style, ["label"] = name, ["menuIcon"] = MapUtils.worldMapArrowTextures[style]})
	end

	local previewRow = CreateFrame("Frame", nil, maset.content)
	local preview = previewRow:CreateTexture(nil, "ARTWORK")
	preview.d4KeepTexture = true
	preview:SetPoint("CENTER")
	local function UpdatePreview()
		local texture = MapUtils.worldMapArrowTextures[MAUTTAB["WORLDMAPPLAYERSTYLE"]]
		if texture then
			preview:SetTexture(texture)
			preview:SetTexCoord(0, 1, 0, 1)
		else
			preview:SetAtlas(MapUtils.worldMapArrowAtlas)
		end

		local size = MapUtils:GetWorldMapPlayerArrowSize()
		preview:SetSize(size, size)
	end

	local function RefreshArrow()
		UpdatePreview()
		MapUtils:RefreshWorldMapPlayerArrow()
	end

	local style = AddDropdown("WORLDMAPPLAYERSTYLE", "DEFAULT", arrowChoices, RefreshArrow, nil, "2027-01-01")
	local size = AddSlider("WORLDMAPPLAYERSIZE", 100, 50, 400, 5, RefreshArrow, nil, "2027-01-01")
	-- Reserve space for the 400% preview so dragging never moves the slider.
	previewRow:SetSize(maset.contentWidth - 8, 116)
	MapUtils.UI:Add(maset, previewRow, 116, MapUtils:Trans("LID_PLAYERARROW"), true, "WORLDMAPPLAYERSTYLE WORLDMAPPLAYERSIZE")
	UpdatePreview()

	local function ResetArrow()
		MapUtils:SV(MAUTTAB, "WORLDMAPPLAYERSTYLE", "DEFAULT")
		MapUtils:SV(MAUTTAB, "WORLDMAPPLAYERSIZE", 100)
		-- Sync both controls without firing a second refresh from the slider.
		style:SetValue("DEFAULT")
		size:SetValue(100, true)
		RefreshArrow()
	end

	maset:AddActionRow({
		["search"] = "PLAYERARROW WORLDMAPPLAYERSTYLE WORLDMAPPLAYERSIZE",
		["buttons"] = {{["label"] = "LID_RESET", ["func"] = ResetArrow}},
	})
end

local function AddPinEnabled(key, refresh, label, added, icon)
	return AddCheckbox(key .. "_ENABLED", true, function()
		if refresh then refresh() end
		if MapUtils.RefreshPinToggles then MapUtils:RefreshPinToggles() end
	end, label or "LID_WORLDMAPPINS", added, icon)
end

local function AddPinSize(key, refresh, added)
	local pv = MapUtils.PinVisibility
	local slider = AddSlider(key .. "_SIZE", MapUtils:GetPinSizeDefault(key), pv.sizeMin, pv.sizeMax, pv.sizeStep, refresh, "LID_PINSIZE", added or "2026-11-13", true)
	Requires(slider, key .. "_ENABLED")

	return slider
end

local function AddPinCategory(key, refresh, label, added, icon)
	local control = AddPinEnabled(key, refresh, label, added, icon)
	AddPinSize(key, refresh)

	return control
end

local function RefreshPins()
	MapUtils:RefreshPins()
end

local function AddPinMinimapSize(key, minimapKey, refresh)
	local pv = MapUtils.PinVisibility
	local slider = AddSlider(key .. "_MINIMAPSIZE", 100, pv.sizeMin, pv.sizeMax, pv.sizeStep, refresh or RefreshPins, "LID_MINIMAPPINSIZE", "2026-12-02", true)
	Requires(slider, minimapKey)

	return slider
end

local function AddTerrainFadeSliders(prefix, city, dep)
	local startValue, endValue = MapUtils:GetTerrainFadeThresholds(city, city)
	local modeDropdown, start, finish
	local currentStyle = MapUtils:GetMapStyleOption(city and "CITYMAPSTYLE" or "MAPSTYLE")
	local function UpdateVisibility(style)
		if style ~= nil then currentStyle = style end
		local mixed = currentStyle == "MIXED"
		if modeDropdown ~= nil then maset:SetElementShown(modeDropdown, mixed) end
		local showSliders = mixed and (not city or MapUtils:GetCityTerrainFadeMode() == "CUSTOM")
		maset:SetElementShown(start, showSliders)
		maset:SetElementShown(finish, showSliders)
	end

	if city then
		modeDropdown = AddDropdown(
			"CITYTERRAINFADEMODE",
			MapUtils:GetCityTerrainFadeMode(),
			{
				{["value"] = "MAP", ["label"] = "LID_CITYTERRAINFADEMAP"},
				{["value"] = "CUSTOM", ["label"] = "LID_CITYTERRAINFADECUSTOM"}
			},
			function()
				UpdateVisibility()
				MapUtils:RefreshZoneDetail()
			end,
			nil,
			"2026-12-12"
		)
	end

	start = AddSlider(prefix .. "START", startValue, 0, 1990, 10, function()
		if start.value >= finish.value then
			finish.slider:SetValue(start.value + 10)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-11-11", true)
	finish = AddSlider(prefix .. "END", endValue, 10, 2000, 10, function()
		if finish.value <= start.value then
			start.slider:SetValue(finish.value - 10)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-11-11", true)
	if dep ~= nil then
		if modeDropdown ~= nil then maset:AddDependency(modeDropdown, dep, 0) end
		maset:AddDependency(start, dep, 0)
		maset:AddDependency(finish, dep, 0)
	end

	return UpdateVisibility
end

function Appearance.AddMap3DControls(dep)
	if MapUtils.IsMap3DSupported == nil or not MapUtils:IsMap3DSupported() then return nil end
	local hasData = MapUtils.HasMap3DData ~= nil and MapUtils:HasMap3DData()
	if not hasData then
		if maset.AddWarningBanner ~= nil then
			maset:AddWarningBanner({
				["style"] = "info",
				["title"] = "LID_MAP3DREQUIREDTITLE",
				["text"] = "LID_MAP3DREQUIREDDESC",
				["search"] = "maputils 3d relief map addon curseforge github download",
				["whatsNew"] = false,
			})
		end

		local function AddCopyUrlBox(labelKey, url)
			local box = maset:AddEditbox({
				["label"] = labelKey,
				["search"] = "maputils 3d curseforge github download link",
				["whatsNew"] = false,
				["value"] = url,
			})
			if box ~= nil and box.control ~= nil then
				local edit = box.control
				edit:SetScript("OnTextChanged", function(sel, userInput)
					if userInput and sel:GetText() ~= url then
						sel:SetText(url)
						sel:HighlightText()
					end
				end)
				edit:SetScript("OnEditFocusGained", function(sel) sel:HighlightText() end)
				edit:SetScript("OnMouseUp", function(sel)
					sel:SetFocus()
					sel:HighlightText()
				end)
				edit:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
				edit:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
			end

			return box
		end

		AddCopyUrlBox("LID_MAP3DGETCURSE", "https://www.curseforge.com/wow/addons/maputils-3d")
		AddCopyUrlBox("LID_MAP3DGETGITHUB", "https://github.com/d4kir92/MapUtils_3D/releases")
	end

	local bandChoices = {
		{["value"] = "MAP", ["label"] = "LID_MAP3DBANDMAP"},
		{["value"] = "3D", ["label"] = "LID_MAP3DBAND3D"},
		{["value"] = "TERRAIN", ["label"] = "LID_MAP3DBANDTERRAIN"},
	}
	local overlayChoices = {
		{["value"] = "AUTOFADE", ["label"] = "LID_MAP3DOVERLAYAUTOFADE"},
		{["value"] = "ON", ["label"] = "LID_MAP3DOVERLAYON"},
		{["value"] = "OFF", ["label"] = "LID_MAP3DOVERLAYOFF"},
	}
	local timeModeChoices = {
		{["value"] = "STATIC", ["label"] = "LID_MAP3DTIMESTATIC"},
		{["value"] = "SERVER", ["label"] = "LID_MAP3DTIMESERVER"},
		{["value"] = "LOCAL", ["label"] = "LID_MAP3DTIMELOCAL"},
	}
	local currentStyle = MapUtils:GetMapStyleOption("MAPSTYLE")
	local farDrop, midDrop, nearDrop, f1s, f1e, f2s, f2e, treesDrop, treeAlpha, roofsDrop, roofAlpha, timeModeDrop, staticTimeSlider, animateWater
	local function UpdateVisibility(style)
		if style ~= nil then currentStyle = style end
		local isMix = not hasData or currentStyle == "MIX3D"
		local far, mid, near = MapUtils:GetMap3DBands()
		local uses3D = not hasData or currentStyle == "RELIEF" or isMix and (far == "3D" or mid == "3D" or near == "3D")
		maset:SetElementShown(farDrop, isMix)
		maset:SetElementShown(midDrop, isMix)
		maset:SetElementShown(nearDrop, isMix)
		maset:SetElementShown(f1s, isMix and far ~= mid)
		maset:SetElementShown(f1e, isMix and far ~= mid)
		maset:SetElementShown(f2s, isMix and mid ~= near)
		maset:SetElementShown(f2e, isMix and mid ~= near)
		maset:SetElementShown(treesDrop, uses3D)
		maset:SetElementShown(treeAlpha, uses3D and (not hasData or MapUtils:GetMap3DTreesMode() ~= "OFF"))
		maset:SetElementShown(roofsDrop, uses3D)
		maset:SetElementShown(roofAlpha, uses3D and (not hasData or MapUtils:GetMap3DRoofsMode() ~= "OFF"))
		maset:SetElementShown(timeModeDrop, uses3D)
		maset:SetElementShown(staticTimeSlider, uses3D and (not hasData or MapUtils:GetMap3DTimeMode() == "STATIC"))
		maset:SetElementShown(animateWater, uses3D)
	end

	local function OnChange()
		UpdateVisibility()
		MapUtils:RefreshZoneDetail()
	end

	local function OnRefresh()
		MapUtils:RefreshZoneDetail()
	end

	farDrop = AddTooltip(AddDropdown("MAP3DFAR", "3D", bandChoices, OnChange, nil, "2026-12-31"), "LID_MAP3DFAR", "LID_MAP3DFARDESC")
	midDrop = AddTooltip(AddDropdown("MAP3DMID", "3D", bandChoices, OnChange, nil, "2026-12-31"), "LID_MAP3DMID", "LID_MAP3DMIDDESC")
	nearDrop = AddTooltip(AddDropdown("MAP3DNEAR", "TERRAIN", bandChoices, OnChange, nil, "2026-12-31"), "LID_MAP3DNEAR", "LID_MAP3DNEARDESC")
	f1s = AddSlider("MAP3DFADE1START", 45, 0, 1990, 10, function()
		if f1s.value >= f1e.value then
			f1e.slider:SetValue(f1s.value + 10)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-12-31", true)
	f1e = AddSlider("MAP3DFADE1END", 110, 10, 2000, 10, function()
		if f1e.value <= f1s.value then
			f1s.slider:SetValue(f1e.value - 10)
		elseif f1e.value > f2s.value then
			f2s.slider:SetValue(f1e.value)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-12-31", true)
	f2s = AddSlider("MAP3DFADE2START", 260, 0, 1990, 10, function()
		if f2s.value < f1e.value then
			f1e.slider:SetValue(f2s.value)
		elseif f2s.value >= f2e.value then
			f2e.slider:SetValue(f2s.value + 10)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-12-31", true)
	f2e = AddSlider("MAP3DFADE2END", 480, 10, 2000, 10, function()
		if f2e.value <= f2s.value then
			f2s.slider:SetValue(f2e.value - 10)
		else
			MapUtils:RefreshZoneDetail()
		end
	end, nil, "2026-12-31", true)
	treesDrop = AddTooltip(AddDropdown("MAP3DTREES", "AUTOFADE", overlayChoices, OnChange, nil, "2026-12-31"), "LID_MAP3DTREES", "LID_MAP3DTREESDESC")
	treeAlpha = AddSlider("MAP3DTREEALPHA", 100, 0, 100, 5, OnRefresh, nil, "2026-12-31", true)
	roofsDrop = AddTooltip(AddDropdown("MAP3DROOFS", "AUTOFADE", overlayChoices, OnChange, nil, "2026-12-31"), "LID_MAP3DROOFS", "LID_MAP3DROOFSDESC")
	roofAlpha = AddSlider("MAP3DROOFALPHA", 100, 0, 100, 5, OnRefresh, nil, "2026-12-31", true)
	timeModeDrop = AddTooltip(AddDropdown("MAP3DTIMEMODE", "STATIC", timeModeChoices, function()
		UpdateVisibility()
		MapUtils:UpdateZoneDetailView()
	end, nil, "2027-01-02"), "LID_MAP3DTIMEMODE", "LID_MAP3DTIMEMODEDESC")
	staticTimeSlider = AddTooltip(AddSlider("MAP3DSTATICTIME", 12, 0, 24, 1, function() MapUtils:UpdateZoneDetailView() end, nil, "2027-01-02", false), "LID_MAP3DSTATICTIME", "LID_MAP3DSTATICTIMEDESC")
	animateWater = AddTooltip(AddCheckbox("MAP3DANIMATEWATER", true, function() MapUtils:UpdateZoneDetailView() end, nil, "2027-01-02"), "LID_MAP3DANIMATEWATER", "LID_MAP3DANIMATEWATERDESC")
	local function IsMap3DEnabled()
		return hasData and (dep == nil or dep())
	end

	for _, ctrl in ipairs({farDrop, midDrop, nearDrop, f1s, f1e, f2s, f2e, treesDrop, treeAlpha, roofsDrop, roofAlpha, timeModeDrop, staticTimeSlider, animateWater}) do
		maset:AddDependency(ctrl, IsMap3DEnabled, 0)
	end

	Appearance.syncMap3D = function()
		if treesDrop ~= nil and treesDrop.SetValue ~= nil then treesDrop:SetValue(MapUtils:GetMap3DTreesMode()) end
		if roofsDrop ~= nil and roofsDrop.SetValue ~= nil then roofsDrop:SetValue(MapUtils:GetMap3DRoofsMode()) end
		if timeModeDrop ~= nil and timeModeDrop.SetValue ~= nil then timeModeDrop:SetValue(MapUtils:GetMap3DTimeMode()) end
		if staticTimeSlider ~= nil and staticTimeSlider.SetValue ~= nil then staticTimeSlider:SetValue(MapUtils:GetMap3DStaticTime(), true) end
		if animateWater ~= nil and animateWater.SetChecked ~= nil then animateWater:SetChecked(MapUtils:IsMap3DWaterAnimated()) end
		UpdateVisibility()
	end

	return UpdateVisibility
end

function MapUtils:RefreshMap3DSettings()
	if Appearance.syncMap3D ~= nil then Appearance.syncMap3D() end
end

local function HandleSlash(args)
	local sub = strlower(strtrim(args or ""))
	if sub:match("^debug%s+help$") then
		MapUtils:PrintDebugHelp()
	elseif sub == "debug masks" then
		MapUtils:ToggleDebugMaskWindow()
	elseif sub == "debug" then
		MapUtils:ToggleDebug()
	elseif sub == "profile" or sub:match("^profile%s") then
		MapUtils:ProfilerCommand(strtrim(sub:sub(8)))
	elseif sub == "layers" and MapUtils.ToggleRenderProfiler ~= nil then
		MapUtils:ToggleRenderProfiler()
	elseif sub == "count" and MapUtils.ToggleProfilerTextureCount ~= nil then
		MapUtils:ToggleProfilerTextureCount()
	elseif sub == "report" and MapUtils.ShowProfilerReport ~= nil then
		MapUtils:ShowProfilerReport()
	elseif sub == "bench" and MapUtils.RunRenderBenchmark ~= nil then
		MapUtils:RunRenderBenchmark()
	elseif sub == "pos" then
		MapUtils:PrintPlayerPosition()
	elseif sub == "instpos" and MapUtils.PrintInstancePositionStatus ~= nil then
		MapUtils:PrintInstancePositionStatus()
	elseif (sub == "insttest" or sub == "instprobe") and MapUtils.ShowInstancePosProbe ~= nil then
		MapUtils:ShowInstancePosProbe()
	elseif sub == "instrec" and MapUtils.ToggleInstancePosRecord ~= nil then
		MapUtils:ToggleInstancePosRecord()
	elseif (sub == "instmon" or sub == "instdebug") and MapUtils.ToggleInstancePosMonitor ~= nil then
		MapUtils:ToggleInstancePosMonitor()
	elseif sub == "instcal" and MapUtils.ToggleInstanceCalibration ~= nil then
		if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
		MapUtils:ToggleInstanceCalibration(MAUTTAB)
	elseif sub == "fade" then
		MapUtils:PrintFadeDebug()
	elseif sub == "preload" and MapUtils.TogglePreloadVisible ~= nil then
		MapUtils:TogglePreloadVisible()
	elseif sub == "tiles" and MapUtils.PrintMinimapTileDebug ~= nil then
		MapUtils:PrintMinimapTileDebug()
	elseif sub == "map" then
		MapUtils:ToggleInstanceMap()
	elseif sub == "transports" and MapUtils.PrintTransports ~= nil then
		MapUtils:PrintTransports()
	elseif sub == "shiplog clear" and MapUtils.ClearTransportLog ~= nil then
		MapUtils:ClearTransportLog()
	elseif sub == "shiplog" and MapUtils.ToggleTransportLog ~= nil then
		MapUtils:ToggleTransportLog()
	elseif sub == "taint" and MapUtils.PrintTaintReport ~= nil then
		MapUtils:PrintTaintReport()
	elseif sub == "mute" and MapUtils.CommDebug ~= nil then
		MapUtils.CommDebug:Toggle()
	elseif sub == "netreport" and MapUtils.CommDebug ~= nil then
		MapUtils.CommDebug:ShowReport()
	elseif sub == "preset" then
		MapUtils:ShowPresetDialog(true)
	elseif sub == "raretest" or sub:match("^raretest%s") then
		if MapUtils.RareAlert ~= nil then MapUtils.RareAlert:Test(strtrim(sub:sub(9))) end
	else
		MapUtils:ToggleSettings()
	end
end

function MapUtils:InitSetting()
	if maset ~= nil then return end
	MAUTTAB = MAUTTAB or {}
	local isFirstUse = MAUTTAB["PRESETSHOWN"] == nil and MAUTTAB["MMBTN"] == nil and MAUTTAB["WINDOWWIDTH"] == nil
	if isFirstUse then
		MAUTTAB["PRESETSHOWN"] = false
		MAUTTAB["SHAREPROMPTSHOWN"] = false
		MAUTTAB["GUILDMEMBERSHAREMODE"] = "OFF"
		MAUTTAB["GUILDMEMBERSHARE"] = false
		MAUTTAB["FRIENDMEMBERSHAREMODE"] = "OFF"
		MAUTTAB["FRIENDMEMBERSHARE"] = false
		MAUTTAB["COMMUNITYMEMBERSHAREMODE"] = "OFF"
		MAUTTAB["COMMUNITYMEMBERSHARE"] = false
	else
		if MAUTTAB["PRESETSHOWN"] == nil then MAUTTAB["PRESETSHOWN"] = true end
		if MAUTTAB["GUILDMEMBERSHAREMODE"] == nil then MAUTTAB["GUILDMEMBERSHAREMODE"] = (MAUTTAB["GUILDMEMBERSHARE"] == true) and "ALWAYS" or "OFF" end
		if MAUTTAB["FRIENDMEMBERSHAREMODE"] == nil then MAUTTAB["FRIENDMEMBERSHAREMODE"] = (MAUTTAB["FRIENDMEMBERSHARE"] == true) and "ALWAYS" or "OFF" end
		if MAUTTAB["COMMUNITYMEMBERSHAREMODE"] == nil then MAUTTAB["COMMUNITYMEMBERSHAREMODE"] = (MAUTTAB["COMMUNITYMEMBERSHARE"] == true) and "ALWAYS" or "OFF" end
	end

	if not isFirstUse and MAUTTAB["SEARCHWIDGET"] == nil then
		MAUTTAB["SEARCHWIDGET"] = true
		if MapUtils.RefreshMapSearch ~= nil then MapUtils:RefreshMapSearch() end
	end

	MapUtils:SetVersion()
	MapUtils:SetAppendTab(MAUTTAB)
	local importBtn = nil
	MapUtils:InitLanguage({
		["getDB"] = function() return MAUTTAB end,
		["onChange"] = function()
			if importBtn ~= nil then importBtn:SetText(MapUtils:Trans("LID_IMPORTEXPORT")) end
			if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
		end,
	})
	maset = MapUtils:CreateUIWindow({
		["name"] = "MapUtilsSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, MapUtils:GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = MapUtils:GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT),
		["minWidth"] = MIN_WIDTH,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or "forever",
		["minHeight"] = 300,
		["onResize"] = function(width, height)
			MapUtils:SV(MAUTTAB, "WINDOWWIDTH", width)
			MapUtils:SV(MAUTTAB, "WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = format("|T%d:16:16:0:0|t MapUtils v%s", ICON, MapUtils:GetAddonVersion())
	})

	MAUTTAB.WHATSNEW = MAUTTAB.WHATSNEW or {}
	if type(MAUTTAB.WHATSNEW.seen) == "table" then
		local seen = MAUTTAB.WHATSNEW.seen
		local oldPrefix = "LID_MAPICONS:LID_QUESTS:2026-12-03:"
		local migrated = false
		local staleKeys = {}
		for key, value in pairs(seen) do
			if value and type(key) == "string" and key:sub(1, #oldPrefix) == oldPrefix and key:sub(#oldPrefix + 1, #oldPrefix + 4) ~= "LID_" then
				migrated = true
				tinsert(staleKeys, key)
			end
		end

		if migrated then
			seen[oldPrefix .. "LID_QUESTNAMEPLATES"] = true
			for _, key in ipairs(staleKeys) do
				seen[key] = nil
			end
		end
	end

	MapUtils.WhatsNew = MapUtils:CreateUIWhatsNew({
		["name"] = "MapUtilsWhatsNew",
		["title"] = format("|T%d:16:16:0:0|t MapUtils v%s", ICON, MapUtils:GetAddonVersion()),
		["db"] = MAUTTAB.WHATSNEW,
		["since"] = "2026-11-13",
		["getSettings"] = function() return maset end
	})

	maset:SuspendLayout()
	local canImport = MapUtils:CanImportExport()
	maset:AddSearch({["rightInset"] = canImport and 128 or 0})
	if canImport then
		importBtn = CreateFrame("Button", "MapUtilsSettingsImportExport", maset.header, "UIPanelButtonTemplate")
		importBtn:SetSize(120, 22)
		importBtn:SetPoint("RIGHT", maset.header, "RIGHT", -2, 1)
		importBtn:SetText(MapUtils:Trans("LID_IMPORTEXPORT"))
		importBtn:SetScript("OnClick", function() MapUtils:ToggleImportExport() end)
		if maset.SkinButton then maset:SkinButton(importBtn) end
	end

	local wheelZoomAvailable = MapUtils.IsWorldMapWheelZoomAvailable and MapUtils:IsWorldMapWheelZoomAvailable()
	local simpleAvail = MapUtils.IsSimpleMapFrameAvailable and MapUtils:IsSimpleMapFrameAvailable()
	local simpleByLeatrix = simpleAvail and MapUtils:IsSimpleMapFrameByLeatrix()
	local simpleByEllesmere = simpleAvail and MapUtils:IsSimpleMapFrameByEllesmere()
	local simpleExt = simpleByLeatrix and MapUtils:Trans("LID_REVEALLEATRIX") or simpleByEllesmere and "EllesmereUI" or nil

	local function MakeModuleEntry(key, label, desc, icon, hasPage)
		return {
			["key"] = key,
			["label"] = label,
			["desc"] = desc,
			["icon"] = icon,
			["hasPage"] = hasPage,
			["getEnabled"] = function() return MapUtils:IsModuleEnabled(key) end,
			["setEnabled"] = function(val) MapUtils:SetModuleEnabled(key, val) end,
		}
	end

	local function MakeModuleToggle(key)
		return {
			["value"] = MapUtils:IsModuleEnabled(key),
			["hideChildrenWhenOff"] = true,
			["func"] = function(val) MapUtils:SetModuleEnabled(key, val) end,
		}
	end

	AddCategory("MODULES", 1, "LID_MODULES", ADDED_1202, "LID_MODULESDESC", nil, nil, "Interface\\Icons\\Trade_Engineering", "LID_NAV_OVERVIEW")
	maset:AddActionRow({
		["search"] = "editmode layout preset wizard",
		["whatsNew"] = false,
		["buttons"] = {
			{
				["label"] = "LID_OPENEDITMODE",
				["tooltip"] = "LID_OPENEDITMODEDESC",
				["func"] = function() MapUtils:OpenMapEditMode() end,
			},
			{
				["label"] = "LID_MAPPRESET",
				["tooltip"] = "LID_MAPPRESETDESC",
				["func"] = function() Preset.Show(true) end,
			},
		},
	})

	local mainModules = {
		MakeModuleEntry("MAPWINDOW", "LID_MODMAPBEHAVIOR", "LID_MODMAPBEHAVIORDESC", "Interface\\Icons\\INV_Misc_Map_01"),
		MakeModuleEntry("MAPICONS", "LID_MAPICONS", "LID_MODMAPICONSDESC", "Interface\\Icons\\Ability_Tracking"),
	}
	if MapUtils.HasNpcServicesData ~= nil and MapUtils:HasNpcServicesData() then
		tinsert(mainModules, MakeModuleEntry("NPCSERVICES", "LID_NPCSERVICES", "LID_SUBNPCSERVICESDESC", "Interface\\Icons\\INV_Misc_Coin_02"))
	end
	if MapUtils:IsForever() or MapUtils.RefreshQuestTurnIns or MapUtils.RefreshQuestGivers or MapUtils.HasQuestItemTooltip then
		tinsert(mainModules, MakeModuleEntry("QUESTS", "LID_QUESTS", "LID_MODQUESTSDESC", "Interface\\GossipFrame\\AvailableQuestIcon"))
	end
	tinsert(mainModules, MakeModuleEntry("SOCIAL", "LID_SOCIAL", "LID_MODSOCIALDESC", "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend"))
	tinsert(mainModules, MakeModuleEntry("INSTANCEMAPS", "LID_INSTANCEMAPS", "LID_MODINSTANCESDESC", "Interface\\Icons\\INV_Misc_Key_14"))
	tinsert(mainModules, MakeModuleEntry("RAREALERTS", "LID_RAREALERTS", "LID_MODRAREALERTSDESC", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"))
	tinsert(mainModules, MakeModuleEntry("BATTLEFIELDMAP", "LID_BATTLEFIELDMAP", "LID_MODBATTLEFIELDDESC", "Interface\\Icons\\INV_Misc_Map02"))
	tinsert(mainModules, MakeModuleEntry("NAVIGATION", "LID_NAVIGATION", "LID_MODNAVIGATIONDESC", "Interface\\Icons\\INV_Misc_Spyglass_02"))
	Appearance.moduleGrid = maset:AddModuleGrid({
		["label"] = "LID_MODULES",
		["search"] = "modules overview",
		["whatsNew"] = false,
		["columns"] = 2,
		["modules"] = mainModules,
	})

	AddCategory("APPEARANCE", 1, "LID_APPEARANCE_ONLY", ADDED_1202, "LID_APPEARANCE_ONLYDESC", nil, nil, "Interface\\Icons\\INV_Misc_Map_01", "LID_NAV_OVERVIEW")

	MapUtils:IsOneMap()
	Appearance.modeCards = maset:AddChoiceCards({
		["label"] = "LID_MAPMODE",
		["search"] = "onemap zones stepless zoom mode " .. MapUtils:Trans("LID_ONEMAP"),
		["whatsNew"] = false,
		["columns"] = 2,
		["imageHeight"] = 74,
		["cardHeight"] = 128,
		["value"] = MapUtils:IsOneMap() and "ONEMAP" or "ZONES",
		["choices"] = {
			{
				["value"] = "ZONES",
				["label"] = "LID_MAPMODEZONES",
				["desc"] = "LID_MAPMODEZONESDESC",
				["texture"] = PREVIEW_DIR .. "mode_zones.blp",
			},
			{
				["value"] = "ONEMAP",
				["label"] = "LID_MAPMODEONEMAP",
				["desc"] = "LID_MAPMODEONEMAPDESC",
				["tooltip"] = "LID_ONEMAPDESC",
				["texture"] = PREVIEW_DIR .. "mode_onemap.blp",
			},
		},
		["func"] = function(val)
			local on = val == "ONEMAP"
			if on and wheelZoomAvailable and not MapUtils:GetConfig("WORLDMAPZOOM", true) then
				MapUtils:SetMapOption("WORLDMAPZOOM", true)
			end
			MapUtils:SetOneMapEnabled(on)
		end,
	})

	if simpleAvail then
		Appearance.frameCards = maset:AddChoiceCards({
			["label"] = "LID_MAPFRAME",
			["search"] = "worldmapsimple simple frame border " .. MapUtils:Trans("LID_WORLDMAPSIMPLE"),
			["whatsNew"] = false,
			["columns"] = 2,
			["imageHeight"] = 74,
			["cardHeight"] = 128,
			["value"] = MapUtils:GetConfig("WORLDMAPSIMPLE", false) and "SIMPLE" or "STANDARD",
			["choices"] = {
				{
					["value"] = "STANDARD",
					["label"] = "LID_MAPFRAMESTANDARD",
					["desc"] = "LID_MAPFRAMESTANDARDDESC",
					["texture"] = PREVIEW_DIR .. "frame_standard.blp",
					["disabled"] = simpleExt ~= nil,
					["disabledText"] = simpleExt,
				},
				{
					["value"] = "SIMPLE",
					["label"] = "LID_MAPFRAMESIMPLE",
					["desc"] = "LID_MAPFRAMESIMPLEDESC",
					["tooltip"] = "LID_WORLDMAPSIMPLEDESC",
					["texture"] = PREVIEW_DIR .. "frame_simple.blp",
					["disabled"] = simpleExt ~= nil,
					["disabledText"] = simpleExt,
				},
			},
			["func"] = function(val)
				MapUtils:SetMapOption("WORLDMAPSIMPLE", val == "SIMPLE", function() MapUtils:RefreshSimpleMapFrame() end)
			end,
		})
	end

	local function MakeStyleChoices(city)
		local choices = {
			{
				["value"] = "MAP",
				["label"] = "LID_MAPSTYLEMAP",
				["desc"] = city and "LID_CITYMAPSTYLEMAPSHORT" or "LID_MAPSTYLEMAPSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_map.blp",
			},
			{
				["value"] = "MIXED",
				["label"] = "LID_MAPSTYLEMIXED",
				["desc"] = "LID_MAPSTYLEMIXEDSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_mixed.blp",
			},
			{
				["value"] = "TERRAIN",
				["label"] = "LID_MAPSTYLETERRAIN",
				["desc"] = "LID_MAPSTYLETERRAINSHORT",
				["tooltip"] = "LID_MAPSTYLEDESC",
				["texture"] = PREVIEW_DIR .. "style_terrain.blp",
			},
		}
		if not city and MapUtils.IsMap3DSupported ~= nil and MapUtils:IsMap3DSupported() then
			local has3D = MapUtils.HasMap3DData ~= nil and MapUtils:HasMap3DData()
			tinsert(choices, {
				["value"] = "RELIEF",
				["label"] = "LID_MAPSTYLERELIEF",
				["desc"] = "LID_MAPSTYLERELIEFSHORT",
				["tooltip"] = has3D and "LID_MAPSTYLERELIEFDESC" or "LID_MAP3DREQUIREDDESC",
				["texture"] = PREVIEW_DIR .. "style_3d.blp",
				["disabled"] = not has3D,
				["disabledText"] = not has3D and "LID_MAP3DREQUIREDSHORT" or nil,
			})
			tinsert(choices, {
				["value"] = "MIX3D",
				["label"] = "LID_MAPSTYLEMIX3D",
				["desc"] = "LID_MAPSTYLEMIX3DSHORT",
				["tooltip"] = has3D and "LID_MAPSTYLEMIX3DDESC" or "LID_MAP3DREQUIREDDESC",
				["texture"] = PREVIEW_DIR .. "style_3dmixed.blp",
				["disabled"] = not has3D,
				["disabledText"] = not has3D and "LID_MAP3DREQUIREDSHORT" or nil,
			})
		end

		return choices
	end

	Appearance.styleCards = maset:AddChoiceCards({
		["label"] = "LID_ZONEMAPSTYLE",
		["search"] = "mapstyle terrain mixed map 3d relief",
		["whatsNew"] = false,
		["columns"] = 3,
		["imageHeight"] = 66,
		["cardHeight"] = 120,
		["value"] = MapUtils:GetMapStyleOption("MAPSTYLE"),
		["choices"] = MakeStyleChoices(false),
		["func"] = function(val) MapUtils:SetMapStyleOption("MAPSTYLE", val) end,
	})
	local function IsMapWindowEnabled()
		return MapUtils:IsModuleEnabled("MAPWINDOW")
	end

	maset:AddDependency(Appearance.modeCards, IsMapWindowEnabled, 0)
	if Appearance.frameCards ~= nil then maset:AddDependency(Appearance.frameCards, IsMapWindowEnabled, 0) end
	maset:AddDependency(Appearance.styleCards, IsMapWindowEnabled, 0)
	local updateZoneFade = AddTerrainFadeSliders("ZONETERRAINFADE", false, IsMapWindowEnabled)
	local updateMap3D = Appearance.AddMap3DControls(IsMapWindowEnabled)
	styleControls["MAPSTYLE"] = {
		Appearance.styleCards,
		function(style)
			updateZoneFade(style)
			if updateMap3D ~= nil then updateMap3D(style) end
		end
	}
	styleControls["MAPSTYLE"][2](MapUtils:GetMapStyleOption("MAPSTYLE"))

	Appearance.cityStyleCards = maset:AddChoiceCards({
		["label"] = "LID_CITYMAPSTYLE",
		["search"] = "citymapstyle terrain mixed map " .. MapUtils:Trans("LID_CITYMAPSTYLE"),
		["added"] = ADDED_1022,
		["whatsNew"] = false,
		["columns"] = 3,
		["imageHeight"] = 66,
		["cardHeight"] = 120,
		["value"] = MapUtils:GetMapStyleOption("CITYMAPSTYLE"),
		["choices"] = MakeStyleChoices(true),
		["func"] = function(val) MapUtils:SetMapStyleOption("CITYMAPSTYLE", val) end,
	})
	maset:AddDependency(Appearance.cityStyleCards, IsMapWindowEnabled, 0)
	styleControls["CITYMAPSTYLE"] = {Appearance.cityStyleCards, AddTerrainFadeSliders("CITYTERRAINFADE", true, IsMapWindowEnabled)}
	styleControls["CITYMAPSTYLE"][2](MapUtils:GetMapStyleOption("CITYMAPSTYLE"))
	if MapUtils.HasMinimapCaves and MapUtils:HasMinimapCaves() then
		AddTooltip(maset:AddDependency(AddCheckbox("WORLDMAPCAVES", true, function() MapUtils:RefreshZoneDetail() end, nil, "2026-11-27"), IsMapWindowEnabled, 0), "LID_WORLDMAPCAVES", "LID_WORLDMAPCAVESDESC")
	end
	if MapUtils.HasMinimapBuildings and MapUtils:HasMinimapBuildings() then
		AddTooltip(maset:AddDependency(AddCheckbox("WORLDMAPBUILDINGS", true, function() MapUtils:RefreshZoneDetail() end, nil, "2026-11-28"), IsMapWindowEnabled, 0), "LID_WORLDMAPBUILDINGS", "LID_WORLDMAPBUILDINGSDESC")
	end

	AddCategory("MAPWINDOW", 1, "LID_MODMAPBEHAVIOR", ADDED_0927, "LID_MODMAPBEHAVIORDESC", MakeModuleToggle("MAPWINDOW"), nil, "Interface\\Icons\\INV_Misc_Spyglass_02", "LID_NAV_MAP")
	AddCategory("MAPWINDOWOPTS", 2, "LID_MAPWINDOW", ADDED_0927)
	local mover = MapUtils:GetWorldMapMover()
	local moverSuffix = mover and function() return "|cffff8000(" .. MapUtils:Trans("LID_HANDLEDBYADDON", nil, mover) .. ")|r" end or nil
	local moveCheckbox = AddCheckbox("WORLDMAPMOVE", true, function() MapUtils:RefreshWorldMapFrame() end, nil, ADDED_0927, nil, moverSuffix)
	if mover then maset:AddDependency(moveCheckbox, function() return false end, 0) end
	AddCheckbox("WORLDMAPSCALE", true, function() MapUtils:RefreshWorldMapFrame() end, nil, ADDED_0927)

	if MapUtils.HasWorldMapFullscreen ~= nil and MapUtils:HasWorldMapFullscreen() then AddTooltip(AddCheckbox("WORLDMAPMAXIMIZEFULLSCREEN", false, function() MapUtils:RefreshWorldMapFrame() end, nil, "2026-12-28"), "LID_WORLDMAPMAXIMIZEFULLSCREEN", "LID_WORLDMAPMAXIMIZEFULLSCREENDESC") end
	if MapUtils.HasAzerothNoText ~= nil and MapUtils:HasAzerothNoText() then AddTooltip(AddCheckbox("WORLDMAPAZEROTHNOTEXT", true, function() if MapUtils.RefreshZoneDetail ~= nil then MapUtils:RefreshZoneDetail() end end, nil, "2026-12-23"), "LID_WORLDMAPAZEROTHNOTEXT", "LID_WORLDMAPAZEROTHNOTEXTDESC") end
	if MapUtils.HasZephrasShortcut ~= nil and MapUtils:HasZephrasShortcut() then AddTooltip(AddCheckbox("WORLDMAPZEPHRAS", false, function() if MapUtils.RefreshZoneDetail ~= nil then MapUtils:RefreshZoneDetail() end end, nil, "2026-12-23"), "LID_WORLDMAPZEPHRAS", "LID_WORLDMAPZEPHRASDESC") end
	if wheelZoomAvailable then AddCheckbox("WORLDMAPZOOM", true, nil, nil, "2026-10-08") end
	MapUtils:GetMapViewMode()
	AddTooltip(
		AddDropdown(
			"MAPVIEWMODE",
			"PLAYER",
			{
				{["value"] = "PLAYER", ["label"] = "LID_MAPVIEWPLAYER"},
				{["value"] = "CENTERED", ["label"] = "LID_MAPVIEWCENTERED"},
				{["value"] = "CENTEREDZOOM", ["label"] = "LID_MAPVIEWCENTEREDZOOM"},
				{["value"] = "ZOOM", ["label"] = "LID_MAPVIEWZOOM"},
				{["value"] = "LOCATION", ["label"] = "LID_MAPVIEWLOCATION"}
			}, nil, nil, "2026-11-14"
		),
		"LID_MAPVIEWMODE",
		"LID_MAPVIEWMODEDESC"
	)
	local function IsOneMapSelected()
		return type(MAUTTAB) == "table" and MAUTTAB["ONEMAP"] == true
	end

	maset:AddDependency(AddCheckbox("ONEMAPTRANSITIONS", false, nil, nil, "2026-11-16"), IsOneMapSelected, 0)
	maset:AddDependency(AddCheckbox("ONEMAPHOVER", false, function() MapUtils:RefreshOneMapHover() end, nil, "2026-11-22"), IsOneMapSelected, 0)
	maset:AddDependency(
		maset:AddColorPicker(
			{
				["label"] = "LID_ONEMAPHOVERCOLOR",
				["search"] = "ONEMAPHOVERCOLOR",
				["added"] = "2026-11-22",
				["value"] = {MapUtils:GetOneMapHoverColor()},
				["func"] = function(r, g, b, a)
					MapUtils:SV(MAUTTAB, "ONEMAPHOVERCOLOR", {["r"] = r, ["g"] = g, ["b"] = b, ["a"] = a})
					MapUtils:RefreshOneMapHover()
				end
			}
		),
		function() return IsOneMapSelected() and MAUTTAB["ONEMAPHOVER"] == true end,
		1
	)

	AddPlayerArrowSettings()

	AddCategory("MAPFADE", 2, nil, ADDED_0927)
	AddCheckbox("WORLDMAPFADE", true, function() MapUtils:RefreshWorldMapFrame() end, nil, ADDED_0927)
	Requires(AddSlider("WORLDMAPFADEOPACITY", 50, 0, 100, 5, nil, nil, ADDED_0927), "WORLDMAPFADE")

	AddCategory("MAPLABELS", 2)
	AddCVarCheckbox("worldMapShowPlayerCoords", "LID_SHOWPLAYERCOORDS", ADDED_1019)
	AddCVarCheckbox("worldMapShowCursorCoords", "LID_SHOWCURSORCOORDS", ADDED_1019)
	maset:AddDependency(
		AddDropdown(
			"COORDSSTYLE",
			"WIDGET",
			{
				{["value"] = "WIDGET", ["label"] = "LID_COORDSSTYLEWIDGET"},
				{["value"] = "POSITION", ["label"] = "LID_COORDSSTYLEPOSITION"}
			},
			function() MapUtils:RefreshCoords() end, nil, "2026-11-12"
		),
		IsAnyCoordsShown
	)
	maset:AddDependency(AddCVarCheckbox("coordsByTenths", "LID_COORDSBYTENTHS", ADDED_1019), IsAnyCoordsShown)
	AddCheckbox("ZONELEVELS", true)
	AddCheckbox("ZONERECLEVELS", true, nil, nil, "2026-10-02")
	AddCheckbox("FISHINGLEVELS", true)
	if MapUtils.GetLegacyProgressLines ~= nil then AddCheckbox("LEGACYPROGRESS", true, function() if MapUtils.RefreshZoneInfo ~= nil then MapUtils:RefreshZoneInfo() end end, nil, "2026-11-19") end

	if MapUtils:HasRevealData() or (MapUtils.HasDiscoveryAreas ~= nil and MapUtils:HasDiscoveryAreas()) then
		AddCategory("REVEAL", 2, nil, ADDED_0928)
		if MapUtils:HasRevealData() then
			local revealSuffix = MapUtils:IsRevealedByLeatrix() and function() return "|cffff8000(" .. MapUtils:Trans("LID_REVEALLEATRIX") .. ")|r" end or nil
			AddCheckbox("REVEALMAP", true, function() MapUtils:RefreshReveal() MapUtils:RefreshZoneDetail() end, nil, ADDED_0928, nil, revealSuffix)
			local tint = AddDropdown("REVEALTINT", "BLUE", MapUtils:GetRevealTintChoices(), function() MapUtils:RefreshReveal() MapUtils:RefreshZoneDetail() end, nil, ADDED_0928)
			maset:AddDependency(tint, function() return type(MAUTTAB) == "table" and (MAUTTAB["REVEALMAP"] == true or MAUTTAB["MAPSTYLE"] ~= "MAP" or (MAUTTAB["CITYMAPSTYLE"] or MAUTTAB["MAPSTYLE"]) ~= "MAP") end, 0)
		end

		if MapUtils.HasDiscoveryAreas ~= nil and MapUtils:HasDiscoveryAreas() then
			AddTooltip(AddCheckbox("DISCOVERYAREAS", false, function() MapUtils:RefreshDiscoveryAreas() end, nil, "2026-12-12"), "LID_DISCOVERYAREAS", "LID_DISCOVERYAREASDESC")
			local areaTint = AddDropdown("DISCOVERYAREATINT", "GOLD", MapUtils:GetDiscoveryAreaTintChoices(), function() MapUtils:RefreshDiscoveryAreas() end, nil, "2026-12-12")
			maset:AddDependency(areaTint, function() return type(MAUTTAB) == "table" and MAUTTAB["DISCOVERYAREAS"] == true end, 0)
		end
	end

	AddCategory("MAPICONS", 1, nil, nil, "LID_MODMAPICONSDESC", MakeModuleToggle("MAPICONS"), nil, "Interface\\Icons\\Ability_Tracking", "LID_NAV_ONTHEMAP")
	local pv = MapUtils.PinVisibility
	local function MakeExtraCheckbox(key, default, label, desc, refreshFn, isShared, isEnabled)
		return {
			["kind"] = "checkbox",
			["label"] = label or ("LID_" .. key),
			["desc"] = desc,
			["search"] = key,
			["isEnabled"] = isEnabled,
			["get"] = function()
				if isShared then return MapUtils:GetConfig(key, SharedDefault(key)) end

				return MapUtils:GetConfig(key, default)
			end,
			["set"] = function(val)
				if isShared then
					MapUtils:SetSharedOption(key, val)
				else
					MapUtils:SV(MAUTTAB, key, val)
					if refreshFn then refreshFn(val) end
				end
			end,
		}
	end

	local function MakeExtraMinimapSize(key, minimapKey, refreshFn, minimapDefault, isShared)
		return {
			["kind"] = "slider",
			["label"] = "LID_MINIMAPPINSIZE",
			["search"] = key .. "_MINIMAPSIZE minimap size",
			["min"] = pv.sizeMin,
			["max"] = pv.sizeMax,
			["step"] = pv.sizeStep,
			["default"] = 100,
			["resetHint"] = "LID_ICONMATRIX_SIZE_RESET",
			["isEnabled"] = function()
				if isShared then return MapUtils:GetConfig(minimapKey, SharedDefault(minimapKey)) end

				return MapUtils:GetConfig(minimapKey, minimapDefault)
			end,
			["get"] = function() return MapUtils:GetConfig(key .. "_MINIMAPSIZE", 100) end,
			["set"] = function(val)
				MapUtils:SV(MAUTTAB, key .. "_MINIMAPSIZE", val)
				if refreshFn then refreshFn() else RefreshPins() end
			end,
		}
	end

	local function MakeExtraExplore(prefix)
		return MakeExtraCheckbox(prefix .. "SHOWUNEXPLORED", true, "LID_SHOWUNEXPLORED", "LID_SHOWUNEXPLOREDDESC", function() MapUtils:RefreshExploredPins() end)
	end

	local function MakeMatrixPinRow(cfg)
		local key = cfg.key
		local mod = cfg.mod
		local mmKey = cfg.minimapKey
		local mmDef = cfg.minimapDefault ~= false
		local mmShared = cfg.minimapShared == true
		local zoneDef = cfg.zoneDefault ~= false
		local refreshFn = cfg.refresh or RefreshPins
		local isZoneOnly = cfg.zoneOnly == true or MapUtils:IsPinZoneOnly(key)
		local function SyncControls()
			local enCb = optionCheckboxes[key .. "_ENABLED"]
			if enCb ~= nil then enCb:SetChecked(MapUtils:GetConfig(key .. "_ENABLED", true) == true) end
			if mmKey ~= nil then
				local mmCb = optionCheckboxes[mmKey]
				if mmCb ~= nil then mmCb:SetChecked(MapUtils:GetConfig(mmKey, mmShared and SharedDefault(mmKey) or mmDef) == true) end
			end
			if mod ~= nil and maset ~= nil and maset.SyncModuleToggle ~= nil then maset:SyncModuleToggle(mod, MapUtils:IsModuleEnabled(mod)) end
		end

		local function NotifyAll()
			refreshFn()
			SyncControls()
			if MapUtils.RefreshPinToggles then MapUtils:RefreshPinToggles() end
			Appearance.Sync()
			if maset ~= nil then maset:UpdateDependencies() end
		end

		local function GetMM()
			if mmKey == nil then return false end
			if mod ~= nil and not MapUtils:IsModuleEnabled(mod) then return false end
			if mmShared then return MapUtils:GetConfig(mmKey, SharedDefault(mmKey)) end

			return MapUtils:GetConfig(mmKey, mmDef)
		end

		local function SetMM(val)
			if mmKey == nil then return end
			if val and mod ~= nil and not MapUtils:IsModuleEnabled(mod) then MapUtils:SV(MAUTTAB, "MOD_" .. mod, true) end
			if mmShared then
				MapUtils:SetSharedOption(mmKey, val)
			else
				MapUtils:SV(MAUTTAB, mmKey, val)
				NotifyAll()
			end
		end

		local function EnsureEnabled()
			if mod ~= nil and not MapUtils:IsModuleEnabled(mod) then MapUtils:SV(MAUTTAB, "MOD_" .. mod, true) end
			MapUtils:SV(MAUTTAB, key .. "_ENABLED", true)
		end

		local worldShared = cfg.worldShared == true
		local function SetWorldKey(val)
			if worldShared and MapUtils.SetSharedSetting ~= nil then
				MapUtils:SetSharedSetting(key, val)
			else
				MapUtils:SV(MAUTTAB, key, val)
			end
		end

		local row = {
			["label"] = cfg.label,
			["desc"] = cfg.desc,
			["icon"] = cfg.icon,
			["added"] = cfg.added,
			["search"] = (cfg.search or "") .. " " .. key .. " " .. (mod or ""),
			["extras"] = cfg.extras,
			["onConfigure"] = cfg.onConfigure,
			["configureTooltip"] = cfg.configureTooltip,
			["pageTooltip"] = cfg.pageTooltip,
			["getEnabled"] = function()
				local worldOn = MapUtils:IsPinCategoryEnabled(key) and (MapUtils:GetPinScopeSetting(key, zoneDef, false) or (not isZoneOnly and MapUtils:GetPinScopeSetting(key, zoneDef, true)))

				return worldOn or GetMM()
			end,
			["setEnabled"] = function(val)
				if val then
					EnsureEnabled()
					MapUtils:KeepPinAzerothState(key, zoneDef)
					if not MapUtils:GetPinScopeSetting(key, zoneDef, false) and (isZoneOnly or not MapUtils:GetPinScopeSetting(key, zoneDef, true)) then
						SetWorldKey(true)
					end
					if mmKey ~= nil and mmDef then SetMM(true) end
				else
					MapUtils:SV(MAUTTAB, key .. "_ENABLED", false)
					if mmKey ~= nil then SetMM(false) end
				end

				NotifyAll()
			end,
			["getZone"] = function() return MapUtils:IsPinCategoryEnabled(key) and MapUtils:GetPinScopeSetting(key, zoneDef, false) end,
			["setZone"] = function(val)
				MapUtils:KeepPinAzerothState(key, zoneDef)
				if val then EnsureEnabled() end
				SetWorldKey(val)
				NotifyAll()
			end,
			["resetRow"] = function()
				if mod ~= nil then MapUtils:SV(MAUTTAB, "MOD_" .. mod, true) end
				MAUTTAB[key .. "_ENABLED"] = nil
				if worldShared and MapUtils.SetSharedSetting ~= nil then
					MapUtils:SetSharedSetting(key, SharedDefault(key))
				else
					MAUTTAB[key] = nil
				end
				MAUTTAB[key .. "_AZEROTH"] = nil
				MAUTTAB[key .. "_SIZE"] = nil
				MAUTTAB[key .. "_MINIMAPSIZE"] = nil
				if mmKey ~= nil then
					if mmShared then
						MapUtils:SetSharedOption(mmKey, SharedDefault(mmKey))
					else
						MAUTTAB[mmKey] = nil
					end
				end

				SyncControls()
			end,
		}

		if not isZoneOnly then
			row.getAzeroth = function() return MapUtils:IsPinCategoryEnabled(key) and MapUtils:GetPinScopeSetting(key, zoneDef, true) end
			row.setAzeroth = function(val)
				if val then EnsureEnabled() end
				MapUtils:SetPinAzerothShown(key, zoneDef, val)
				NotifyAll()
			end
		end

		if mmKey ~= nil then
			row.getMinimap = GetMM
			row.setMinimap = SetMM
		end

		if cfg.hasSize ~= false then
			row.sizeMin = pv.sizeMin
			row.sizeMax = pv.sizeMax
			row.sizeStep = pv.sizeStep
			row.sizeDefault = MapUtils:GetPinSizeDefault(key)
			row.getSize = function() return MapUtils:GetConfig(key .. "_SIZE", row.sizeDefault) end
			row.setSize = function(val)
				MapUtils:SV(MAUTTAB, key .. "_SIZE", val)
				NotifyAll()
			end
		end

		return row
	end

	local travelRows = {
		MakeMatrixPinRow({
			["key"] = "WORLDMAPPINS",
			["mod"] = "PIERS",
			["label"] = "LID_PIERS",
			["desc"] = "LID_SUBPIERSDESC",
			["icon"] = "Interface\\AddOns\\MapUtils\\media\\vessel_ship",
			["minimapKey"] = "MINIMAPPINS",
			["extras"] = {
				{
					["kind"] = "cycle",
					["label"] = "LID_PIERICONSTYLE",
					["search"] = "PIERICONSTYLE",
					["choices"] = {
						{["value"] = "NEW", ["label"] = "LID_PIERICONNEW"},
						{["value"] = "PORTALS", ["label"] = "LID_PIERICONPORTALS"},
					},
					["get"] = function() return MapUtils:GetConfig("PIERICONSTYLE", "NEW") end,
					["set"] = function(v)
						MapUtils:SV(MAUTTAB, "PIERICONSTYLE", v)
						RefreshPins()
					end,
				},
				MakeExtraMinimapSize("WORLDMAPPINS", "MINIMAPPINS", RefreshPins, true),
				MakeExtraExplore("PIER"),
			},
		}),
	}
	if MapUtils.TRANSPORTROUTES ~= nil then
		tinsert(travelRows, MakeMatrixPinRow({
			["key"] = "VESSELWORLDMAPPINS",
			["mod"] = "PIERS",
			["label"] = "LID_VESSELS",
			["desc"] = "LID_VESSELWORLDMAPPINS",
			["icon"] = "Interface\\AddOns\\MapUtils\\media\\vessel_zeppelin",
			["minimapKey"] = "VESSELMINIMAPPINS",
			["refresh"] = function() MapUtils:RefreshTransports() end,
			["extras"] = {
				MakeExtraMinimapSize("VESSELWORLDMAPPINS", "VESSELMINIMAPPINS", function() MapUtils:RefreshTransports() end, true),
			},
		}))
	end

	tinsert(travelRows, MakeMatrixPinRow({
		["key"] = "DUNGEONWORLDMAPPINS",
		["mod"] = "DUNGEONS",
		["label"] = "LID_DUNGEONS",
		["desc"] = "LID_SUBDUNGEONSDESC",
		["icon"] = "Interface\\Icons\\INV_Misc_Bone_Skull_02",
		["minimapKey"] = "DUNGEONMINIMAPPINS",
		["minimapShared"] = true,
		["worldShared"] = true,
		["extras"] = {
			MakeExtraMinimapSize("DUNGEONWORLDMAPPINS", "DUNGEONMINIMAPPINS", RefreshPins, true, true),
			MakeExtraExplore("DUNGEON"),
		},
	}))
	tinsert(travelRows, MakeMatrixPinRow({
		["key"] = "MEETINGSTONEWORLDMAPPINS",
		["mod"] = "MEETINGSTONES",
		["label"] = "LID_MEETINGSTONES",
		["desc"] = "LID_SUBMEETINGSTONESDESC",
		["icon"] = "Interface\\AddOns\\MapUtils\\media\\meetingstone",
		["minimapKey"] = "MEETINGSTONEMINIMAPPINS",
		["minimapShared"] = true,
		["worldShared"] = true,
		["extras"] = {
			MakeExtraMinimapSize("MEETINGSTONEWORLDMAPPINS", "MEETINGSTONEMINIMAPPINS", RefreshPins, true, true),
			MakeExtraExplore("MEETINGSTONE"),
		},
	}))
	tinsert(travelRows, MakeMatrixPinRow({
		["key"] = "FLIGHTWORLDMAPPINS",
		["mod"] = "FLIGHTPOINTS",
		["label"] = "LID_FLIGHTPOINTS",
		["desc"] = "LID_SUBFLIGHTPOINTSDESC",
		["icon"] = "Interface\\Icons\\Ability_Mount_Gryphon_01",
		["minimapKey"] = "FLIGHTMINIMAPPINS",
		["extras"] = {
			MakeExtraMinimapSize("FLIGHTWORLDMAPPINS", "FLIGHTMINIMAPPINS", RefreshPins, true),
			MakeExtraCheckbox("FLIGHTOPPOSITEFACTION", false, "LID_FLIGHTOPPOSITEFACTION", "LID_FLIGHTOPPOSITEFACTIONDESC", RefreshPins),
			MakeExtraExplore("FLIGHT"),
		},
	}))
	tinsert(travelRows, MakeMatrixPinRow({
		["key"] = "CROSSINGWORLDMAPPINS",
		["mod"] = "ZONECROSSINGS",
		["label"] = "LID_ZONECROSSINGS",
		["desc"] = "LID_SUBZONECROSSINGSDESC",
		["icon"] = "Interface\\Icons\\INV_Misc_Map_01",
		["extras"] = {
			MakeExtraExplore("CROSSING"),
		},
	}))
	if MapUtils:IsForever() then
		tinsert(travelRows, MakeMatrixPinRow({
			["key"] = "SPIRITHEALERWORLDMAPPINS",
			["mod"] = "SPIRITHEALERS",
			["label"] = "LID_SPIRITHEALERS",
			["desc"] = "LID_SUBSPIRITHEALERSDESC",
			["icon"] = "Interface\\AddOns\\MapUtils\\media\\spirithealer",
			["zoneDefault"] = false,
			["minimapKey"] = "SPIRITHEALERMINIMAPPINS",
			["minimapDefault"] = false,
			["extras"] = {
				{
					["kind"] = "cycle",
					["label"] = "LID_SPIRITHEALERSTYLE",
					["search"] = "SPIRITHEALERSTYLE",
					["choices"] = {
						{["value"] = "NORMAL", ["label"] = "LID_NORMAL"},
						{["value"] = "CHIBI", ["label"] = "Chibi"},
						{["value"] = "SIMPLE", ["label"] = "LID_SPIRITHEALERSIMPLE"},
					},
					["get"] = function() return MapUtils:GetConfig("SPIRITHEALERSTYLE", "NORMAL") end,
					["set"] = function(v)
						MapUtils:SV(MAUTTAB, "SPIRITHEALERSTYLE", v)
						RefreshPins()
					end,
				},
				MakeExtraMinimapSize("SPIRITHEALERWORLDMAPPINS", "SPIRITHEALERMINIMAPPINS", RefreshPins, false),
				MakeExtraExplore("SPIRITHEALER"),
			},
		}))
	end

	local worldRows = {}
	if MapUtils.RefreshAreaPOIs ~= nil then
		local refreshPoi = function() MapUtils:RefreshAreaPOIs() end
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "TOWNPOIS",
			["mod"] = "AREAPOIS",
			["label"] = "LID_ICONROW_TOWNS",
			["desc"] = "LID_TOWNPOIS",
			["icon"] = "Interface\\Icons\\Spell_Arcane_TeleportStormWind",
			["zoneDefault"] = false,
			["refresh"] = refreshPoi,
			["extras"] = {
				MakeExtraCheckbox("TOWNPOISEXTENDED", false, "LID_TOWNPOISEXTENDED", "LID_TOWNPOISEXTENDEDDESC", refreshPoi),
				MakeExtraCheckbox("TOWNPOISOPPOSITEFACTION", false, "LID_TOWNPOISOPPOSITEFACTION", "LID_TOWNPOISOPPOSITEFACTIONDESC", refreshPoi),
			},
		}))
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "CAPITALPOIS",
			["mod"] = "AREAPOIS",
			["label"] = "LID_ICONROW_CAPITALS",
			["desc"] = "LID_CAPITALPOIS",
			["icon"] = "Interface\\Icons\\INV_BannerPVP_02",
			["zoneDefault"] = false,
			["refresh"] = refreshPoi,
			["extras"] = {
				MakeExtraCheckbox("CAPITALPOISOPPOSITEFACTION", false, "LID_CAPITALPOISOPPOSITEFACTION", "LID_CAPITALPOISOPPOSITEFACTIONDESC", refreshPoi),
			},
		}))
	end

	if MapUtils.RefreshDarkmoonFaire ~= nil then
		local refreshDmf = function() MapUtils:RefreshDarkmoonFaire() end
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "DARKMOONWORLDMAPPINS",
			["mod"] = "DARKMOONFAIRE",
			["label"] = "LID_DARKMOONFAIRE",
			["desc"] = "LID_SUBDARKMOONFAIREDESC",
			["icon"] = "Interface\\Icons\\INV_Misc_Ticket_Darkmoon_01",
			["minimapKey"] = "DARKMOONMINIMAPPINS",
			["refresh"] = refreshDmf,
			["extras"] = {
				MakeExtraMinimapSize("DARKMOONWORLDMAPPINS", "DARKMOONMINIMAPPINS", refreshDmf, true),
			},
		}))
	end

	if MapUtils:IsForever() then
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "CONVERGENCEWORLDMAPPINS",
			["mod"] = "CONVERGENCES",
			["label"] = "LID_CONVERGENCES",
			["desc"] = "LID_SUBCONVERGENCESDESC",
			["icon"] = "Interface\\Icons\\Spell_Arcane_Arcane04",
			["minimapKey"] = "CONVERGENCEMINIMAPPINS",
			["minimapDefault"] = false,
			["extras"] = {
				MakeExtraMinimapSize("CONVERGENCEWORLDMAPPINS", "CONVERGENCEMINIMAPPINS", RefreshPins, false),
				MakeExtraCheckbox("CONVERGENCENONSKYBORNE", false, "LID_CONVERGENCENONSKYBORNE", nil, function()
					RefreshPins()
					if MapUtils.RefreshPinToggles ~= nil then MapUtils:RefreshPinToggles() end
				end),
				MakeExtraExplore("CONVERGENCE"),
			},
		}))
	end

	if MapUtils.LibraryBookPinsAvailable ~= nil and MapUtils:LibraryBookPinsAvailable() then
		local refreshBooks = function() MapUtils:RefreshLibraryBooks() end
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "LIBRARYBOOKWORLDMAPPINS",
			["mod"] = "LIBRARYBOOKS",
			["label"] = "LID_LIBRARYBOOKS",
			["desc"] = "LID_SUBLIBRARYBOOKSDESC",
			["icon"] = "Interface\\Icons\\INV_Misc_Book_09",
			["minimapKey"] = "LIBRARYBOOKMINIMAPPINS",
			["refresh"] = refreshBooks,
			["extras"] = {
				MakeExtraMinimapSize("LIBRARYBOOKWORLDMAPPINS", "LIBRARYBOOKMINIMAPPINS", RefreshPins, true),
				MakeExtraCheckbox("LIBRARYBOOKSHOWUNEXPLORED", true, "LID_SHOWUNEXPLORED", "LID_LIBRARYBOOKSHOWUNEXPLOREDDESC", function(v)
					MapUtils.LibraryBooks.Set("LIBRARYBOOKSHOWUNEXPLORED", v == true)
				end),
			},
		}))
	end

	if MapUtils.RefreshProfessionLocations ~= nil then
		local refreshProf = function() MapUtils:RefreshProfessionLocations() end
		tinsert(worldRows, MakeMatrixPinRow({
			["key"] = "PROFESSIONWORLDMAPPINS",
			["mod"] = "PROFESSIONLOCATIONS",
			["label"] = "LID_PROFESSIONLOCATIONS",
			["desc"] = "LID_SUBPROFESSIONLOCATIONSDESC",
			["icon"] = "Interface\\Icons\\Spell_Nature_MoonGlow",
			["minimapKey"] = "PROFESSIONMINIMAPPINS",
			["refresh"] = refreshProf,
			["extras"] = {
				MakeExtraMinimapSize("PROFESSIONWORLDMAPPINS", "PROFESSIONMINIMAPPINS", refreshProf, true),
				MakeExtraExplore("PROFESSION"),
			},
		}))
	end

	if MapUtils.CanShowGatherNodes ~= nil and MapUtils:CanShowGatherNodes() then
		tinsert(worldRows, {
			["label"] = "LID_GATHERNODES",
			["desc"] = "LID_SUBGATHERNODESDESC",
			["icon"] = "Interface\\Icons\\Trade_Herbalism",
			["search"] = "GATHERNODES GATHERNODEMINIMAPICONS",
			["getEnabled"] = function() return MapUtils:IsModuleEnabled("GATHERNODES") end,
			["setEnabled"] = function(val) MapUtils:SetModuleEnabled("GATHERNODES", val) end,
			["getMinimap"] = function() return MapUtils:IsModuleEnabled("GATHERNODES") end,
			["setMinimap"] = function(val) MapUtils:SetModuleEnabled("GATHERNODES", val) end,
			["resetRow"] = function() MapUtils:SetModuleEnabled("GATHERNODES", true) end,
		})
	end

	local serviceQuestRows = {}
	if MapUtils.HasNpcServicesData ~= nil and MapUtils:HasNpcServicesData() then
		local refreshNpc = function() MapUtils:RefreshNpcServices() end
		tinsert(serviceQuestRows, MakeMatrixPinRow({
			["key"] = "NPCSERVICEWORLDMAPPINS",
			["mod"] = "NPCSERVICES",
			["label"] = "LID_NPCSERVICES",
			["desc"] = "LID_SUBNPCSERVICESDESC",
			["icon"] = "Interface\\Icons\\INV_Misc_Coin_02",
			["minimapKey"] = "NPCSERVICEMINIMAPPINS",
			["refresh"] = refreshNpc,
			["extras"] = {
				MakeExtraMinimapSize("NPCSERVICEWORLDMAPPINS", "NPCSERVICEMINIMAPPINS", refreshNpc, true),
			},
			["onConfigure"] = function() maset:SelectPage("NPCSERVICES") end,
			["pageTooltip"] = "LID_NPCSERVICES",
		}))
	end

	if MapUtils.RefreshQuestGivers then
		tinsert(serviceQuestRows, MakeMatrixPinRow({
			["key"] = "QUESTGIVERWORLDMAPPINS",
			["mod"] = "QUESTS",
			["label"] = "LID_ICONROW_QUESTGIVERS",
			["desc"] = "LID_QUESTGIVERWORLDMAPPINSDESC",
			["icon"] = "Interface\\GossipFrame\\AvailableQuestIcon",
			["refresh"] = function() MapUtils:RefreshQuestGivers() end,
			["onConfigure"] = function() maset:SelectPage("QUESTS") end,
			["pageTooltip"] = "LID_QUESTS",
		}))
	end

	if MapUtils.RefreshQuestTurnIns then
		tinsert(serviceQuestRows, MakeMatrixPinRow({
			["key"] = "QUESTTURNINWORLDMAPPINS",
			["mod"] = "QUESTS",
			["label"] = "LID_ICONROW_QUESTTURNINS",
			["desc"] = "LID_QUESTTURNINWORLDMAPPINS",
			["icon"] = "Interface\\GossipFrame\\ActiveQuestIcon",
			["refresh"] = function() MapUtils:RefreshQuestTurnIns() end,
			["onConfigure"] = function() maset:SelectPage("QUESTS") end,
			["pageTooltip"] = "LID_QUESTS",
		}))
	end

	local iconMatrixGroups = {
		{
			["key"] = "TRAVEL",
			["label"] = "LID_ICONGRP_TRAVEL",
			["icon"] = "Interface\\Icons\\Ability_Mount_Gryphon_01",
			["rows"] = travelRows,
		},
	}
	if #worldRows > 0 then
		tinsert(iconMatrixGroups, {
			["key"] = "WORLD",
			["label"] = "LID_ICONGRP_WORLD",
			["icon"] = "Interface\\Icons\\Spell_Arcane_TeleportStormWind",
			["rows"] = worldRows,
		})
	end
	if #serviceQuestRows > 0 then
		tinsert(iconMatrixGroups, {
			["key"] = "SERVICESQUESTS",
			["label"] = "LID_ICONGRP_SERVICESQUESTS",
			["icon"] = "Interface\\Icons\\INV_Misc_Coin_02",
			["rows"] = serviceQuestRows,
		})
	end

	local function SetAllIconMatrix(val)
		for _, grp in ipairs(iconMatrixGroups) do
			for _, row in ipairs(grp.rows) do
				if row.setEnabled then row.setEnabled(val) end
			end
		end
	end

	local function ResetAllIconMatrix()
		for _, grp in ipairs(iconMatrixGroups) do
			for _, row in ipairs(grp.rows) do
				if row.resetRow then row.resetRow() end
			end
		end
		MapUtils:RefreshPins()
		if MapUtils.RefreshTransports then MapUtils:RefreshTransports() end
		if MapUtils.RefreshAreaPOIs then MapUtils:RefreshAreaPOIs() end
		if MapUtils.RefreshLibraryBooks then MapUtils:RefreshLibraryBooks() end
		if MapUtils.RefreshProfessionLocations then MapUtils:RefreshProfessionLocations() end
		if MapUtils.RefreshDarkmoonFaire then MapUtils:RefreshDarkmoonFaire() end
		if MapUtils.RefreshNpcServices then MapUtils:RefreshNpcServices() end
		if MapUtils.RefreshQuestGivers then MapUtils:RefreshQuestGivers() end
		if MapUtils.RefreshQuestTurnIns then MapUtils:RefreshQuestTurnIns() end
		if MapUtils.RefreshPinToggles then MapUtils:RefreshPinToggles() end
		Appearance.Sync()
		if maset ~= nil then maset:UpdateDependencies() end
	end

	maset:AddIconMatrix({
		["label"] = "LID_MAPICONS",
		["search"] = "mapicons pins icons zone azeroth minimap size",
		["whatsNew"] = false,
		["summaryFunc"] = function()
			local total, active = 0, 0
			for _, grp in ipairs(iconMatrixGroups) do
				for _, row in ipairs(grp.rows) do
					total = total + 1
					if row.getEnabled and row.getEnabled() then active = active + 1 end
				end
			end

			return format(MapUtils:Trans("LID_ICONMATRIX_SUMMARY"), active, total)
		end,
		["actions"] = {
			{["label"] = "LID_DEFAULTS", ["func"] = ResetAllIconMatrix},
			{["label"] = "LID_SHOWALL", ["func"] = function() SetAllIconMatrix(true) end},
			{["label"] = "LID_HIDEALL", ["func"] = function() SetAllIconMatrix(false) end},
		},
		["columns"] = {
			["nameLabel"] = "LID_ICONCOL_CATEGORY",
			["zoneLabel"] = "LID_ICONCOL_ZONE",
			["zoneDesc"] = "LID_ICONMATRIX_COL_ZONE_DESC",
			["azerothLabel"] = "LID_ICONCOL_WORLD",
			["azerothDesc"] = "LID_ICONMATRIX_COL_AZEROTH_DESC",
			["minimapLabel"] = "LID_ICONCOL_MINIMAP",
			["minimapDesc"] = "LID_ICONMATRIX_COL_MINIMAP_DESC",
			["sizeLabel"] = "LID_ICONCOL_SIZE",
			["sizeDesc"] = "LID_ICONMATRIX_COL_SIZE_DESC",
			["sizeResetHint"] = "LID_ICONMATRIX_SIZE_RESET",
		},
		["groups"] = iconMatrixGroups,
	})

	if MapUtils.HasNpcServicesData ~= nil and MapUtils:HasNpcServicesData() then
		local refreshNpc = function() MapUtils:RefreshNpcServices() end
		AddCategory("NPCSERVICES", 1, nil, "2026-12-22", "LID_SUBNPCSERVICESDESC", MakeModuleToggle("NPCSERVICES"), nil, "Interface\\Icons\\INV_Misc_Coin_02", "LID_NAV_ONTHEMAP")
		AddTooltip(AddPinCategory("NPCSERVICEWORLDMAPPINS", refreshNpc, "LID_NPCSERVICEWORLDMAPPINS", "2026-12-22"), "LID_NPCSERVICEWORLDMAPPINS", "LID_NPCSERVICEWORLDMAPPINSDESC")
		AddCheckbox("NPCSERVICEMINIMAPPINS", true, refreshNpc, "LID_MINIMAPPINS", "2026-12-22")
		AddPinMinimapSize("NPCSERVICEWORLDMAPPINS", "NPCSERVICEMINIMAPPINS", refreshNpc)
		AddTooltip(
			maset:AddDependency(
				AddCheckbox("NPCSERVICEALLCLASSES", false, refreshNpc, nil, "2026-12-22"),
				function() return MapUtils:GetConfig("NPCSERVICEWORLDMAPPINS_ENABLED", true) or MapUtils:GetConfig("NPCSERVICEMINIMAPPINS", true) end
			),
			"LID_NPCSERVICEALLCLASSES",
			"LID_NPCSERVICEALLCLASSESDESC"
		)
		AddTooltip(
			maset:AddDependency(
				AddCheckbox("NPCSERVICEPATROLPATH", true, refreshNpc, nil, "2026-12-30"),
				function() return MapUtils:GetConfig("NPCSERVICEWORLDMAPPINS_ENABLED", true) end
			),
			"LID_NPCSERVICEPATROLPATH",
			"LID_NPCSERVICEPATROLPATHDESC"
		)
		AddTooltip(
			maset:AddDependency(
				AddCheckbox("NPCSERVICEPATROLMOVE", true, refreshNpc, nil, "2026-12-30"),
				function() return MapUtils:GetConfig("NPCSERVICEWORLDMAPPINS_ENABLED", true) end
			),
			"LID_NPCSERVICEPATROLMOVE",
			"LID_NPCSERVICEPATROLMOVEDESC"
		)

		local npcGroups = {}
		local allNpcLeaves = {}
		local function MakeNpcServiceRow(leaf)
			local iconSpec = leaf.atlas ~= nil and {["atlas"] = leaf.atlas[1], ["fallback"] = leaf.file} or leaf.file

			return {
				["label"] = leaf.label,
				["icon"] = iconSpec,
				["added"] = leaf.added,
				["search"] = leaf.key .. " " .. leaf.id,
				["getEnabled"] = function()
					return MapUtils:GetNpcServiceOption(leaf.key, leaf.default) or MapUtils:GetNpcServiceMinimapOption(leaf.key, leaf.default)
				end,
				["setEnabled"] = function(v) MapUtils:SetNpcServiceBothOptions(leaf.key, v) end,
				["getZone"] = function() return MapUtils:GetNpcServiceOption(leaf.key, leaf.default) end,
				["setZone"] = function(v) MapUtils:SetNpcServiceOption(leaf.key, v) end,
				["getMinimap"] = function() return MapUtils:GetNpcServiceMinimapOption(leaf.key, leaf.default) end,
				["setMinimap"] = function(v) MapUtils:SetNpcServiceMinimapOption(leaf.key, v) end,
			}
		end

		local function CollectNpcLeaves(nodes, outRows)
			for _, node in ipairs(nodes or {}) do
				local avail = MapUtils:IsNpcServiceNodeAvailable(node)
				if avail and node.children ~= nil then
					CollectNpcLeaves(node.children, outRows)
				elseif avail and node.key ~= nil then
					tinsert(allNpcLeaves, node)
					tinsert(outRows, MakeNpcServiceRow(node))
				end
			end
		end

		for _, topNode in ipairs(MapUtils:GetNpcServiceTree() or {}) do
			if MapUtils:IsNpcServiceNodeAvailable(topNode) then
				local grpRows = {}
				CollectNpcLeaves(topNode.children, grpRows)
				if #grpRows > 0 then
					local curNode = topNode
					local iconSpec = topNode.atlas ~= nil and {["atlas"] = topNode.atlas[1], ["fallback"] = topNode.file} or topNode.file
					tinsert(npcGroups, {
						["key"] = "NPC_" .. strupper(topNode.id),
						["label"] = topNode.label,
						["icon"] = iconSpec,
						["setGroup"] = function(v) MapUtils:SetNpcServiceGroupBoth(curNode, v) end,
						["rows"] = grpRows,
					})
				end
			end
		end

		maset:AddIconMatrix({
			["label"] = "LID_NPCSERVICES",
			["search"] = "npcservices vendors facilities trainers minimap",
			["whatsNew"] = false,
			["summaryFunc"] = function()
				local active = 0
				for _, leaf in ipairs(allNpcLeaves) do
					if MapUtils:GetNpcServiceOption(leaf.key, leaf.default) or MapUtils:GetNpcServiceMinimapOption(leaf.key, leaf.default) then active = active + 1 end
				end

				return format(MapUtils:Trans("LID_NPCSERVICES_MATRIX_SUMMARY"), active, #allNpcLeaves)
			end,
			["actions"] = {
				{["label"] = "LID_DEFAULTS", ["func"] = function() MapUtils:ResetNpcServiceDefaults() end},
				{["label"] = "LID_SHOWALL", ["func"] = function() MapUtils:SetAllNpcServices(true) end},
				{["label"] = "LID_HIDEALL", ["func"] = function() MapUtils:SetAllNpcServices(false) end},
			},
			["columns"] = {
				["nameLabel"] = "LID_ICONCOL_CATEGORY",
				["zoneLabel"] = "LID_ICONCOL_ZONE",
				["zoneDesc"] = "LID_ICONMATRIX_COL_ZONE_DESC",
				["azeroth"] = false,
				["minimap"] = true,
				["minimapLabel"] = "LID_ICONCOL_MINIMAP",
				["minimapDesc"] = "LID_ICONMATRIX_COL_MINIMAP_DESC",
				["size"] = false,
				["configure"] = false,
			},
			["groups"] = npcGroups,
		})
	end

	if MapUtils:IsForever() or MapUtils.RefreshQuestTurnIns or MapUtils.RefreshQuestGivers or MapUtils.HasQuestItemTooltip then
		AddCategory("QUESTS", 1, nil, ADDED_1104, "LID_MODQUESTSDESC", MakeModuleToggle("QUESTS"), nil, "Interface\\GossipFrame\\AvailableQuestIcon", "LID_NAV_ONTHEMAP")
		if MapUtils.RefreshQuestGivers then
			AddCategory("QUESTSGIVERS", 2, "LID_QUESTS_GIVERS_GRP", ADDED_1104)
			local questIcons = {
				["QUESTGIVERNORMAL"] = "Interface\\GossipFrame\\AvailableQuestIcon",
				["QUESTGIVERDUNGEON"] = MapUtils.QUEST_DUNGEON_START_ICON or "Interface\\AddOns\\MapUtils\\media\\quest_dungeon_start",
				["QUESTGIVERRAID"] = MapUtils.QUEST_RAID_START_ICON or "Interface\\AddOns\\MapUtils\\media\\quest_raid_start",
				["QUESTGIVEREVENT"] = MapUtils.QUEST_EVENT_START_ICON or "Interface\\AddOns\\MapUtils\\media\\quest_event_start",
				["QUESTGIVERDAILY"] = "Interface\\GossipFrame\\DailyQuestIcon",
				["QUESTGIVERREP"] = {
					["atlas"] = "quest-recurring-available",
					["fallback"] = "Interface\\GossipFrame\\DailyQuestIcon"
				},
				["QUESTGIVERPVP"] = MapUtils.QUEST_PVP_START_ICON or "Interface\\AddOns\\MapUtils\\media\\quest_pvp_start",
				["QUESTGIVERCLOTH"] = MapUtils.QUEST_CLOTH_START_ICON or "Interface\\AddOns\\MapUtils\\media\\quest_cloth_start",
			}
			AddTooltip(AddPinCategory("QUESTGIVERWORLDMAPPINS", function() MapUtils:RefreshQuestGivers() end, "LID_QUESTGIVERWORLDMAPPINS", ADDED_1104, "Interface\\GossipFrame\\AvailableQuestIcon"), "LID_QUESTGIVERWORLDMAPPINS", "LID_QUESTGIVERWORLDMAPPINSDESC")
			for _, key in ipairs({"QUESTGIVERNORMAL", "QUESTGIVERDUNGEON", "QUESTGIVERRAID"}) do
				Requires(AddCheckbox(key, true, function() MapUtils:RefreshQuestGivers() end, nil, "2026-11-30", questIcons[key]), "QUESTGIVERWORLDMAPPINS_ENABLED")
			end

			for _, key in ipairs({"QUESTGIVEREVENT", "QUESTGIVERDAILY", "QUESTGIVERREP", "QUESTGIVERPVP", "QUESTGIVERCLOTH"}) do
				local added = key == "QUESTGIVERCLOTH" and "2026-11-20" or (key == "QUESTGIVERREP" or key == "QUESTGIVERPVP") and "2026-11-16" or ADDED_1104
				Requires(AddCheckbox(key, false, function() MapUtils:RefreshQuestGivers() end, nil, added, questIcons[key]), "QUESTGIVERWORLDMAPPINS_ENABLED")
			end

			if MapUtils.IsLowLevelQuestsShown ~= nil and MapUtils.SetLowLevelQuestsShown ~= nil then
				local lowLevelIcon = {
					["atlas"] = "TrivialQuests",
					["fallback"] = "Interface\\Minimap\\Tracking\\TrivialQuests",
				}
				local lowLevel = maset:AddCheckbox({
					["label"] = "LID_QUESTGIVERLOWLEVEL",
					["textFunc"] = MakeCheckboxTextFunc("LID_QUESTGIVERLOWLEVEL", lowLevelIcon),
					["search"] = "QUESTGIVERLOWLEVEL low level trivial",
					["added"] = "2026-12-30",
					["value"] = MapUtils:IsLowLevelQuestsShown(),
					["func"] = function(value)
						MapUtils:SetLowLevelQuestsShown(value)
						Appearance.Sync()
						maset:UpdateDependencies()
					end,
				})
				optionCheckboxes["QUESTGIVERLOWLEVEL"] = lowLevel
				Requires(lowLevel, "QUESTGIVERWORLDMAPPINS_ENABLED")
				AddTooltip(lowLevel, "LID_QUESTGIVERLOWLEVEL", "LID_QUESTGIVERLOWLEVELDESC")
			end

			local unexplored = AddCheckbox("QUESTGIVERSHOWUNEXPLORED", true, function() MapUtils:RefreshQuestGivers() end, "LID_SHOWUNEXPLORED", "2026-12-07")
			Requires(unexplored, "QUESTGIVERWORLDMAPPINS_ENABLED")
			AddTooltip(unexplored, "LID_SHOWUNEXPLORED", "LID_QUESTGIVERSHOWUNEXPLOREDDESC")
			local hideRep = AddCheckbox("QUESTGIVERHIDEREPUTATION", true, function()
				MapUtils:RefreshQuestGivers()
				if MapUtils.RefreshQuestNameplates ~= nil then MapUtils:RefreshQuestNameplates() end
			end, nil, "2026-12-20")
			Requires(hideRep, "QUESTGIVERWORLDMAPPINS_ENABLED")
			AddTooltip(hideRep, "LID_QUESTGIVERHIDEREPUTATION", "LID_QUESTGIVERHIDEREPUTATIONDESC")
			if hideRep.uiElement ~= nil and hideRep.uiElement.setting ~= nil then hideRep.uiElement.setting.tooltip = "LID_QUESTGIVERHIDEREPUTATIONDESC" end
			if MapUtils:GetQuestTurnInDefault() then AddTooltip(AddCheckbox("QUESTGIVERTURNIN", true, function() MapUtils:RefreshQuestGivers() end, nil, ADDED_1104, "Interface\\GossipFrame\\ActiveQuestIcon"), "LID_QUESTGIVERTURNIN", "LID_QUESTGIVERTURNINDESC") end
		end

		if MapUtils.RefreshQuestTurnIns or MapUtils.HasQuestItemTooltip or MapUtils.HasQuestNpcTooltip then
			AddCategory("QUESTSTURNINS", 2, "LID_QUESTS_TURNINS_GRP")
			if MapUtils.RefreshQuestTurnIns then AddPinCategory("QUESTTURNINWORLDMAPPINS", function() MapUtils:RefreshQuestTurnIns() end, "LID_QUESTTURNINWORLDMAPPINS", "2026-10-07", "Interface\\GossipFrame\\ActiveQuestIcon") end
			if MapUtils.HasQuestItemTooltip then AddTooltip(AddCheckbox("QUESTITEMTOOLTIP", true, nil, nil, "2026-11-24"), "LID_QUESTITEMTOOLTIP", "LID_QUESTITEMTOOLTIPDESC") end
			if MapUtils.HasQuestNpcTooltip then AddTooltip(AddCheckbox("QUESTNPCTOOLTIP", true, nil, nil, "2026-12-12"), "LID_QUESTNPCTOOLTIP", "LID_QUESTNPCTOOLTIPDESC") end
		end

		if MapUtils.RefreshQuestNameplates then
			AddCategory("QUESTSNAMEPLATES", 2, "LID_QUESTS_NAMEPLATES_GRP", "2026-12-03")
			local function RefreshNameplates()
				MapUtils:RefreshQuestNameplates()
			end

			local owner = MapUtils:GetQuestNameplatesOwner()
			local function RequiresNameplates(control)
				return maset:AddDependency(control, function() return owner == nil and type(MAUTTAB) == "table" and MAUTTAB["QUESTNAMEPLATES"] == true end)
			end

			local nameplateSuffix = owner and function() return "|cffff8000(" .. MapUtils:Trans("LID_HANDLEDBYADDON", nil, owner) .. ")|r" end or nil
			local nameplates = AddCheckbox("QUESTNAMEPLATES", false, RefreshNameplates, nil, "2026-12-03", "Interface\\Cursor\\Attack", nameplateSuffix)
			AddTooltip(nameplates, "LID_QUESTNAMEPLATES", "LID_QUESTNAMEPLATESDESC")
			if owner then maset:AddDependency(nameplates, function() return false end, 0) end
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATESTARTERS", true, RefreshNameplates, nil, "2026-12-10", "Interface\\AddOns\\MapUtils\\media\\quest_item_start")), "LID_QUESTNAMEPLATESTARTERS", "LID_QUESTNAMEPLATESTARTERSDESC")
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATETEXT", true, RefreshNameplates, nil, "2026-12-07")), "LID_QUESTNAMEPLATETEXT", "LID_QUESTNAMEPLATETEXTDESC")
			AddTooltip(RequiresNameplates(AddCheckbox("QUESTNAMEPLATEBAR", false, RefreshNameplates, nil, "2026-12-07")), "LID_QUESTNAMEPLATEBAR", "LID_QUESTNAMEPLATEBARDESC")
			maset:AddDependency(
				AddSlider("QUESTNAMEPLATEBARGAP", 4, 0, 20, 1, RefreshNameplates, nil, "2026-12-07"),
				function() return owner == nil and type(MAUTTAB) == "table" and MAUTTAB["QUESTNAMEPLATES"] == true and MAUTTAB["QUESTNAMEPLATEBAR"] == true end,
				2
			)
			RequiresNameplates(
				AddDropdown(
					"QUESTNAMEPLATEANCHOR",
					"LEFT",
					{
						{["value"] = "LEFT", ["label"] = "LID_QUESTNAMEPLATELEFT"},
						{["value"] = "RIGHT", ["label"] = "LID_QUESTNAMEPLATERIGHT"},
						{["value"] = "TOP", ["label"] = "LID_QUESTNAMEPLATETOP"}
					},
					RefreshNameplates,
					nil,
					"2026-12-03"
				)
			)

			RequiresNameplates(AddSlider("QUESTNAMEPLATEX", -25, -60, 60, 1, RefreshNameplates, nil, "2026-12-03"))
			RequiresNameplates(AddSlider("QUESTNAMEPLATEY", 0, -40, 40, 1, RefreshNameplates, nil, "2026-12-03"))
			RequiresNameplates(AddSlider("QUESTNAMEPLATESIZE", 18, 8, 40, 1, RefreshNameplates, nil, "2026-12-03"))
		end
	end

	AddCategory("SOCIAL", 1, nil, ADDED_1202, "LID_MODSOCIALDESC", MakeModuleToggle("SOCIAL"), nil, "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", "LID_NAV_ONTHEMAP")
	if MapUtils.RefreshPartyMembers then
		AddCategory("SOCIALPARTY", 2, "LID_PARTYWIDGET", "2026-11-28")
		local refreshParty = function() MapUtils:RefreshPartyMembers() end
		AddTooltip(AddPinEnabled("PARTYMEMBERPINS", refreshParty, "LID_PARTYMEMBERPINS", "2026-11-28"), "LID_PARTYMEMBERPINS", "LID_PARTYMEMBERPINSDESC")
		AddPinSize("PARTYMEMBERPINS", refreshParty, ADDED_1202)
		AddTooltip(AddCheckbox("GROUPTOOLTIPCLASSCOLOR", true, nil, nil, "2026-12-17"), "LID_GROUPTOOLTIPCLASSCOLOR", "LID_GROUPTOOLTIPCLASSCOLORDESC")
	end
	if MapUtils.RefreshGuildMembers then
		AddCategory("SOCIALGUILD", 2, "LID_GUILDMEMBERS", "2026-10-29")
		local refreshGuild = function() MapUtils:RefreshGuildMembers() end
		local guildPins = AddPinEnabled("GUILDMEMBERPINS", refreshGuild, "LID_GUILDMEMBERPINS", "2026-10-29")
		AddTooltip(guildPins, "LID_GUILDMEMBERPINS", "LID_GUILDMEMBERPINSDESC")
		AddPinSize("GUILDMEMBERPINS", refreshGuild, ADDED_1202)
		for _, key in ipairs({"GUILDMEMBERLEVEL", "GUILDMEMBERNAME", "GUILDMEMBERZONES"}) do
			local default = key == "GUILDMEMBERZONES"
			local control = AddCheckbox(key, default, function()
				MapUtils:SetSharedSetting(key, MapUtils:GetConfig(key, default))
				MapUtils:RefreshGuildMembers()
			end, nil, key == "GUILDMEMBERZONES" and "2026-11-11" or "2026-11-06")
			guildCheckboxes[key] = control
			Requires(control, "GUILDMEMBERPINS_ENABLED")
			AddTooltip(control, "LID_" .. key, "LID_" .. key .. "DESC")
		end

		local guildShare = maset:AddDropdown({
			["label"] = "LID_GUILDMEMBERSHARE",
			["search"] = "GUILDMEMBERSHARE GUILDMEMBERSHAREMODE PRIVACY PVP",
			["added"] = "2026-12-31",
			["value"] = MapUtils:GetPositionShareMode("GUILD"),
			["choices"] = ShareUI.choices,
			["tooltipTitle"] = "LID_GUILDMEMBERSHARE",
			["tooltip"] = "LID_GUILDMEMBERSHAREDESC",
			["func"] = function(value) MapUtils:SetPositionShareMode("GUILD", value) end,
		})
		ShareUI.dropdowns.GUILD = guildShare

		ShareUI.gmPwdEdit = maset:AddEditbox({
			["label"] = "LID_GUILDPASSWORDSETUP",
			["search"] = "GUILDPASSWORD PASSWORD ENCRYPT PRIVACY",
			["added"] = "2026-12-31",
			["maxLetters"] = 32,
			["placeholder"] = "LID_GUILDPASSWORDPLACEHOLDER",
			["tooltip"] = "LID_GUILDPASSWORDSETUPDESC",
			["value"] = select(1, MapUtils:GetGuildPasswordState()),
		})
		if ShareUI.gmPwdEdit.control ~= nil then
			ShareUI.gmPwdEdit.control:HookScript("OnEnterPressed", function(sel)
				MapUtils:SaveGuildPassword(sel:GetText(), true)
			end)
		end

		ShareUI.memberPwdEdit = maset:AddEditbox({
			["label"] = "LID_GUILDPASSWORDENTER",
			["search"] = "GUILDPASSWORD PASSWORD ENCRYPT PRIVACY",
			["added"] = "2026-12-31",
			["maxLetters"] = 32,
			["placeholder"] = "LID_GUILDPASSWORDENTERPLACEHOLDER",
			["tooltip"] = "LID_GUILDPASSWORDENTERDESC",
			["value"] = select(1, MapUtils:GetGuildPasswordState()),
		})
		if ShareUI.memberPwdEdit.control ~= nil then
			ShareUI.memberPwdEdit.control:HookScript("OnEnterPressed", function(sel)
				MapUtils:SaveGuildPassword(sel:GetText(), false)
			end)
		end

		ShareUI.pwdActionRow = maset:AddActionRow({
			["label"] = " ",
			["search"] = "GUILDPASSWORD PASSWORD SAVE CLEAR",
			["whatsNew"] = false,
			["buttons"] = {
				{
					["label"] = "LID_GUILDPASSWORDSAVE",
					["width"] = 130,
					["func"] = function()
						local isGM = MapUtils:IsPlayerGuildMaster()
						local edit = isGM and ShareUI.gmPwdEdit or ShareUI.memberPwdEdit
						local val = edit ~= nil and edit.control ~= nil and edit.control:GetText() or ""
						if edit ~= nil and edit.control ~= nil then edit.control:ClearFocus() end
						MapUtils:SaveGuildPassword(val, isGM)
					end,
				},
				{
					["label"] = "LID_GUILDPASSWORDCLEAR",
					["width"] = 100,
					["func"] = function()
						local isGM = MapUtils:IsPlayerGuildMaster()
						local edit = isGM and ShareUI.gmPwdEdit or ShareUI.memberPwdEdit
						if edit ~= nil and edit.control ~= nil then edit.control:ClearFocus() end
						MapUtils:SaveGuildPassword("", isGM)
					end,
				},
			},
		})

		ShareUI.usePwdCheck = maset:AddCheckbox({
			["label"] = "LID_GUILDPASSWORDUSE",
			["search"] = "GUILDPASSWORDUSE PASSWORD ENCRYPT",
			["added"] = "2026-12-31",
			["checked"] = select(2, MapUtils:GetGuildPasswordState()),
			["func"] = function(checked) MapUtils:SetUseGuildPassword(checked) end,
		})
		AddTooltip(ShareUI.usePwdCheck, "LID_GUILDPASSWORDUSE", "LID_GUILDPASSWORDUSEDESC")
	end
	if MapUtils.RefreshFriendMembers then
		AddCategory("SOCIALFRIENDS", 2, "LID_FRIENDMEMBERS", "2026-11-18")
		local refreshFriends = function() MapUtils:RefreshFriendMembers() end
		AddTooltip(AddPinEnabled("FRIENDMEMBERPINS", refreshFriends, "LID_FRIENDMEMBERPINS", "2026-11-18"), "LID_FRIENDMEMBERPINS", "LID_FRIENDMEMBERPINSDESC")
		AddPinSize("FRIENDMEMBERPINS", refreshFriends, ADDED_1202)
		ShareUI.dropdowns.FRIEND = maset:AddDropdown({
			["label"] = "LID_FRIENDMEMBERSHARE",
			["search"] = "FRIENDMEMBERSHARE FRIENDMEMBERSHAREMODE PRIVACY PVP",
			["added"] = "2026-12-31",
			["value"] = MapUtils:GetPositionShareMode("FRIEND"),
			["choices"] = ShareUI.choices,
			["tooltipTitle"] = "LID_FRIENDMEMBERSHARE",
			["tooltip"] = "LID_FRIENDMEMBERSHAREDESC",
			["func"] = function(value) MapUtils:SetPositionShareMode("FRIEND", value) end,
		})
	end
	if MapUtils.RefreshCommunityMembers then
		AddCategory("SOCIALCOMMUNITY", 2, "LID_COMMUNITYMEMBERS", "2026-12-07")
		local refreshCommunity = function() MapUtils:RefreshCommunityMembers() end
		AddTooltip(AddPinEnabled("COMMUNITYMEMBERPINS", refreshCommunity, "LID_COMMUNITYMEMBERPINS", "2026-12-07"), "LID_COMMUNITYMEMBERPINS", "LID_COMMUNITYMEMBERPINSDESC")
		AddPinSize("COMMUNITYMEMBERPINS", refreshCommunity, "2026-12-07")
		AddTooltip(Requires(AddCheckbox("COMMUNITYMEMBERZONES", true, refreshCommunity, nil, "2026-12-07"), "COMMUNITYMEMBERPINS_ENABLED"), "LID_COMMUNITYMEMBERZONES", "LID_COMMUNITYMEMBERZONESDESC")
		ShareUI.dropdowns.COMMUNITY = maset:AddDropdown({
			["label"] = "LID_COMMUNITYMEMBERSHARE",
			["search"] = "COMMUNITYMEMBERSHARE COMMUNITYMEMBERSHAREMODE PRIVACY PVP",
			["added"] = "2026-12-31",
			["value"] = MapUtils:GetPositionShareMode("COMMUNITY"),
			["choices"] = ShareUI.choices,
			["tooltipTitle"] = "LID_COMMUNITYMEMBERSHARE",
			["tooltip"] = "LID_COMMUNITYMEMBERSHAREDESC",
			["func"] = function(value) MapUtils:SetPositionShareMode("COMMUNITY", value) end,
		})
	end
	if MapUtils.RefreshCustomMarkers then
		AddCategory("SOCIALMARKERS", 2, "LID_CUSTOMMARKERS", "2026-11-13")
		AddTooltip(AddPinCategory("CUSTOMMARKERWORLDMAPPINS", function() MapUtils:RefreshCustomMarkers() end, "LID_CUSTOMMARKERWORLDMAPPINS", "2026-11-13"), "LID_CUSTOMMARKERWORLDMAPPINS", "LID_CUSTOMMARKERWORLDMAPPINSDESC")
	end

	AddCategory("INSTANCEMAPS", 1, nil, ADDED_1004, "LID_MODINSTANCESDESC", MakeModuleToggle("INSTANCEMAPS"), nil, "Interface\\Icons\\INV_Misc_Key_14", "LID_NAV_WORLD")
	if MapUtils.nativeInstanceMaps then
		AddCheckbox("DUNGEONMAPS", true, nil, nil, ADDED_0927)
		AddCheckbox("RAIDMAPS", true, nil, nil, ADDED_0927)
	else
		if MapUtils.IsInstancePositionAvailable ~= nil and MapUtils:IsInstancePositionAvailable() then
			AddTooltip(AddSharedCheckbox("INSTANCEPLAYERPOS", "LID_INSTANCEPLAYERPOS", "2026-11-26"), "LID_INSTANCEPLAYERPOS", "LID_INSTANCEPLAYERPOSDESC")
			AddTooltip(AddSharedCheckbox("INSTANCEGROUPPOS", "LID_INSTANCEGROUPPOS", "2026-11-28"), "LID_INSTANCEGROUPPOS", "LID_INSTANCEGROUPPOSDESC")
		end
		if MapUtils.GetInstancePinScale ~= nil then
			local pinScale = maset:AddSlider({
				["label"] = "LID_INSTANCEPINSCALE",
				["search"] = "INSTANCEPINSCALE",
				["added"] = "2026-11-30",
				["value"] = math.floor(MapUtils:GetInstancePinScale() * 100 + 0.5),
				["min"] = 50,
				["max"] = 250,
				["step"] = 5,
				["decimals"] = 0,
				["func"] = function(value) MapUtils:SetInstancePinScale(value / 100) end
			})
			maset:AddDependency(pinScale, function() return type(MAUTTAB) ~= "table" or MAUTTAB["INSTANCEPLAYERPOS"] ~= false or MAUTTAB["INSTANCEGROUPPOS"] ~= false end, 0)
		end
		AddTooltip(AddSharedCheckbox("INSTANCEMAPTOOLBAR", "LID_INSTANCEMAPTOOLBAR", "2026-12-17"), "LID_INSTANCEMAPTOOLBAR", "LID_INSTANCEMAPTOOLBARDESC")
		AddTooltip(AddSharedCheckbox("INSTANCEMAPGROUPLIST", "LID_INSTANCEMAPGROUPLIST", "2026-12-17"), "LID_INSTANCEMAPGROUPLIST", "LID_INSTANCEMAPGROUPLISTDESC")
		AddSharedCheckbox("INSTANCEPINS_BOSS", "LID_SHOWBOSSPINS", ADDED_1004)
		AddTooltip(AddSharedCheckbox("INSTANCEPINS_PATROL", "LID_ANIMATEPATROLBOSSES", "2026-12-11"), "LID_ANIMATEPATROLBOSSES", "LID_ANIMATEPATROLBOSSESDESC")
		AddTooltip(AddSharedCheckbox("INSTANCEPINS_ROUTE", "LID_SHOWINSTANCEROUTE", "2026-12-17"), "LID_SHOWINSTANCEROUTE", "LID_SHOWINSTANCEROUTEDESC")
		AddTooltip(AddSharedCheckbox("BOSSDRAGONS", "LID_BOSSDRAGONS", "2026-11-30"), "LID_BOSSDRAGONS", "LID_BOSSDRAGONSDESC")
		AddTooltip(AddSharedCheckbox("BOSSRAREDRAGONS", "LID_BOSSRAREDRAGONS", "2026-11-30"), "LID_BOSSRAREDRAGONS", "LID_BOSSRAREDRAGONSDESC")
		AddSharedCheckbox("INSTANCEPINS_ITEM", "LID_SHOWQUESTITEMPINS", ADDED_1004)
		AddSharedCheckbox("INSTANCEPINS_QUEST", "LID_SHOWQUESTPINS", "2026-11-15")
		AddSharedCheckbox("INSTANCEPINS_ENTRANCE", "LID_SHOWENTRANCEPINS", ADDED_1004)
		AddSharedCheckbox("INSTANCEPINS_LEVEL", "LID_SHOWLEVELPINS", ADDED_1004)
	end

	AddCategory("RAREALERTS", 1, nil, ADDED_1202, "LID_MODRAREALERTSDESC", MakeModuleToggle("RAREALERTS"), nil, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", "LID_NAV_WORLD")
	AddSharedCheckbox("RAREALERT_DUNGEON", "LID_RAREALERT_DUNGEON", ADDED_1202)
	AddSharedCheckbox("RAREALERT_WORLD", "LID_RAREALERT_WORLD", ADDED_1202)
	maset:AddActionRow({
		["search"] = "rarealert raretest test",
		["whatsNew"] = false,
		["buttons"] = {
			{
				["label"] = "LID_RAREALERTTEST",
				["func"] = function()
					if MapUtils.RareAlert ~= nil then MapUtils.RareAlert:Test() end
				end,
			},
		},
	})

	AddCategory("BATTLEFIELDMAP", 1, nil, ADDED_0927, "LID_MODBATTLEFIELDDESC", MakeModuleToggle("BATTLEFIELDMAP"), nil, "Interface\\Icons\\INV_Misc_Map02", "LID_NAV_WORLD")
	AddCheckbox("BATTLEFIELDMAPSCALE", true, function() MapUtils:RefreshBattlefieldMap() end, nil, ADDED_0927)
	AddCheckbox("BATTLEFIELDMAPFADE", true, function() MapUtils:RefreshBattlefieldMap() end, nil, ADDED_0927)
	Requires(AddSlider("BATTLEFIELDMAPFADEOPACITY", 50, 0, 100, 5, function() MapUtils:RefreshBattlefieldMap() end, "LID_WORLDMAPFADEOPACITY", ADDED_0927), "BATTLEFIELDMAPFADE")

	AddCategory("NAVIGATION", 1, nil, ADDED_0928, "LID_MODNAVIGATIONDESC", MakeModuleToggle("NAVIGATION"), nil, "Interface\\Icons\\INV_Misc_Map_01", "LID_NAV_ADDON")
	if MapUtils.RefreshMapSearch ~= nil then
		AddCategory("MAPSEARCH", 2, "LID_SEARCHWIDGET", "2026-12-28")
		local refreshSearch = function() MapUtils:RefreshMapSearch() end
		AddTooltip(AddCheckbox("SEARCHWIDGET", false, refreshSearch, nil, "2026-12-28"), "LID_SEARCHWIDGET", "LID_SEARCHWIDGETDESC")
		Requires(AddDropdown("SEARCHWIDGETMODE", "BAR", {
			{["value"] = "BAR", ["label"] = "LID_SEARCHMODE_BAR"},
			{["value"] = "BUTTON", ["label"] = "LID_SEARCHMODE_BUTTON"},
		}, refreshSearch, nil, "2026-12-28"), "SEARCHWIDGET")
		AddTooltip(Requires(AddCheckbox("SEARCHSETWAYPOINT", true, nil, nil, "2026-12-28"), "SEARCHWIDGET"), "LID_SEARCHSETWAYPOINT", "LID_SEARCHSETWAYPOINTDESC")
	end

	AddCategory("WAYPOINTNAV", 2, "LID_NAVIGATION", ADDED_0928)
	AddTooltip(AddCheckbox("ALWAYSSHOWWAYPOINT", false, nil, nil, ADDED_0928), "LID_ALWAYSSHOWWAYPOINT", "LID_ALWAYSSHOWWAYPOINTDESC")
	AddTooltip(AddCheckbox("WAYPOINTPINICON", true, function() if MapUtils.UpdateWaypointPinBadge ~= nil then MapUtils:UpdateWaypointPinBadge() end end, nil, "2026-12-01"), "LID_WAYPOINTPINICON", "LID_WAYPOINTPINICONDESC")
	AddTooltip(AddCheckbox("WAYPOINTFADE", true, nil, nil, "2026-11-30"), "LID_WAYPOINTFADE", "LID_WAYPOINTFADEDESC")
	Requires(AddSlider("WAYPOINTFADERADIUS", 15, 5, 100, 5, nil, nil, "2026-11-30"), "WAYPOINTFADE")
	if (C_Navigation and C_Navigation.GetDistance) or WorldMapPin_GetDistance then
		AddDropdown("WAYPOINTDISTANCE", "METERS", {
			{["value"] = "METERS", ["label"] = "LID_DISTANCEMETERS"},
			{["value"] = "YARDS", ["label"] = "LID_DISTANCEYARDS"}
		})
	end

	if MapUtils.RefreshNavWidget ~= nil then
		AddCategory("NAVROUTE", 2, "LID_NAV_TITLE", "2026-12-29")
		if maset.AddWarningBanner ~= nil then
			maset:AddWarningBanner({
				["title"] = "LID_NAV_IMMERSION_TITLE",
				["text"] = "LID_NAV_IMMERSION_WARN",
			})
		end
		local refreshNav = function() MapUtils:RefreshNavWidget() end
		AddTooltip(AddCheckbox("NAVENABLED", false, refreshNav, "LID_NAVENABLED", "2026-12-29"), "LID_NAVENABLED", "LID_NAVENABLEDDESC")
		AddTooltip(Requires(AddCheckbox("NAVONWAYPOINT", true, refreshNav, "LID_NAVONWAYPOINT", "2026-12-29"), "NAVENABLED"), "LID_NAVONWAYPOINT", "LID_NAVONWAYPOINTDESC")
		AddTooltip(Requires(AddCheckbox("NAVMAPROUTE", true, refreshNav, "LID_NAVMAPROUTE", "2026-12-29"), "NAVENABLED"), "LID_NAVMAPROUTE", "LID_NAVMAPROUTEDESC")
		AddTooltip(Requires(AddCheckbox("NAVHIGHLIGHTTAXI", true, refreshNav, "LID_NAVHIGHLIGHTTAXI", "2026-12-29"), "NAVENABLED"), "LID_NAVHIGHLIGHTTAXI", "LID_NAVHIGHLIGHTTAXIDESC")
		AddTooltip(Requires(AddCheckbox("NAVAUTOFLY", false, refreshNav, "LID_NAVAUTOFLY", "2026-12-29"), "NAVENABLED"), "LID_NAVAUTOFLY", "LID_NAVAUTOFLYDESC")
	end

	AddCategory("GENERAL", 1, nil, nil, "LID_MODGENERALDESC", nil, nil, "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	if MapUtils.GetDesign ~= nil then
		Appearance.designDropdown = maset:AddDropdown({
			["label"] = "LID_DESIGN",
			["search"] = "DESIGN",
			["added"] = ADDED_1202,
			["value"] = MapUtils:GetDesign(),
			["choices"] = {
				{["value"] = "modern", ["label"] = "LID_DESIGNMODERN"},
				{["value"] = "materialdark", ["label"] = "LID_DESIGNMATERIALDARK"},
				{["value"] = "materiallight", ["label"] = "LID_DESIGNMATERIALLIGHT"},
				{["value"] = "forever", ["label"] = "LID_DESIGNFOREVER"},
			},
			["func"] = function(value) MapUtils:SetDesign(value) end
		})
	end

	AddCheckbox("MMBTN", MapUtils:GetWoWBuild() ~= "RETAIL", function()
		if MAUTTAB["MMBTN"] then
			MapUtils:ShowMMBtn("MapUtils")
		else
			MapUtils:HideMMBtn("MapUtils")
		end
	end)

	if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon and MapUtils.SetAddonCompartmentEnabled then
		AddCheckbox("ADDONCOMPARTMENT", true, function()
			MapUtils:SetAddonCompartmentEnabled("MapUtils", MapUtils:GetConfig("ADDONCOMPARTMENT", true))
		end, nil, "2026-11-16")
	end

	MapUtils.WhatsNew:AddSettingsCheckbox(maset, "2026-11-13")
	if MapUtils.RefreshCommChannel then AddTooltip(AddCheckbox("COMMCHANNEL", true, function() MapUtils:RefreshCommChannel() end, nil, "2026-10-28"), "LID_COMMCHANNEL", "LID_COMMCHANNELDESC") end

	Appearance.Sync()
	if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
	maset:HookScript("OnShow", function()
		if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
	end)
	maset:UpdateDependencies()
	if maset.ApplyDesign ~= nil then maset:ApplyDesign() end
	maset:ResumeLayout()
	if MapUtils.RefreshGuildMembers ~= nil then MapUtils:RefreshGuildMembers() end
	if MapUtils.RefreshFriendMembers ~= nil then MapUtils:RefreshFriendMembers() end
	if MapUtils.RefreshCommunityMembers ~= nil then MapUtils:RefreshCommunityMembers() end
	MapUtils:CreateMinimapButton({
		["name"] = "MapUtils",
		["icon"] = ICON,
		["dbtab"] = MAUTTAB,
		["vTT"] = {{format("|T%d:16:16:0:0|t MapUtils", ICON), "v" .. MapUtils:GetAddonVersion()}, {MapUtils:Trans("LID_LEFTCLICK"), MapUtils:Trans("LID_OPENSETTINGS")}, {MapUtils:Trans("LID_RIGHTCLICK"), MapUtils:Trans("LID_OPENSETTINGS")}, {MapUtils:Trans("LID_SHIFTRIGHTCLICK"), MapUtils:Trans("LID_HIDEMINIMAPBUTTON")}},
		["funcL"] = function() MapUtils:ToggleSettings() end,
		["funcR"] = function() MapUtils:ToggleSettings() end,
		["funcSR"] = function()
			MapUtils:SV(MAUTTAB, "MMBTN", false)
			MapUtils:INFO("Minimap Button is now hidden.")
			MapUtils:HideMMBtn("MapUtils")
		end,
		["addoncompEnabled"] = MapUtils:GetConfig("ADDONCOMPARTMENT", true),
		["dbkey"] = "MMBTN"
	})

	MapUtils:AddSlash("maputils", HandleSlash)
	MapUtils:AddSlash("mu", HandleSlash)
	if MapUtils.SetInstanceGroupPosEnabled ~= nil then
		MapUtils:SetInstanceGroupPosEnabled(MapUtils:GetConfig("INSTANCEGROUPPOS", true) ~= false)
	end
end

local loader = CreateFrame("FRAME")
MapUtils:RegisterEvent(loader, "PLAYER_LOGIN")

function MapUtils:RegisterCompendiumTabs()
	local api = _G["AzerothCompendiumAPI"]
	if type(api) ~= "table" or type(api.RegisterTab) ~= "function" then return end
	api.RegisterTab("MapUtils", {
		label = "MapUtils",
		icon = ICON,
		onClick = function()
			if maset ~= nil then maset:Show() end
		end
	})
end

loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("CVAR_UPDATE")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:RegisterEvent("PLAYER_GUILD_UPDATE")
loader:RegisterEvent("GUILD_ROSTER_UPDATE")
loader:SetScript("OnEvent", function(_, event, name)
	if event == "CVAR_UPDATE" then
		local checkbox = type(name) == "string" and cvarCheckboxes[strlower(name)]
		if checkbox then
			checkbox:SetChecked(GetCVarValue(name) == "1")
			maset:UpdateDependencies()
		end
	elseif event == "PLAYER_GUILD_UPDATE" or event == "GUILD_ROSTER_UPDATE" then
		if MapUtils.RefreshGuildPasswordUI ~= nil then MapUtils:RefreshGuildPasswordUI() end
	elseif event == "PLAYER_LOGIN" then
		MapUtils:InitSetting()
		MapUtils:RegisterCompendiumTabs()
	elseif event == "PLAYER_ENTERING_WORLD" then
		loader:UnregisterEvent(event)
		if MAUTTAB ~= nil and MAUTTAB["PRESETSHOWN"] == false then
			Preset.MarkWhatsNewSeen()
			Preset.Show(false)
		elseif MapUtils.WhatsNew ~= nil then
			MapUtils.WhatsNew:ShowIfNew()
		end
	elseif name == "AzerothCompendium" then
		MapUtils:RegisterCompendiumTabs()
	end
end)
MapUtils:RegisterCompendiumTabs()
