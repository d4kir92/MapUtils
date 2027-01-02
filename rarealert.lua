local _, MapUtils = ...
local RareAlert = {}
MapUtils.RareAlert = RareAlert
RareAlert.config = {
	width = 276,
	height = 104,
	portrait = 48,
	macroLimit = 255,
	markLine = "/tm !8",
	skull = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
	fallback = "Interface\\Icons\\INV_Misc_QuestionMark",
	mask = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
	ring = "Interface\\Minimap\\MiniMap-TrackingBorder",
	white = "Interface\\Buttons\\WHITE8X8",
}

RareAlert.PALETTES = {
	modern = {
		window = {0.067, 0.071, 0.082, 0.96},
		edge = {0.22, 0.24, 0.28, 1},
		header = {0.094, 0.098, 0.114, 1},
		control = {0.135, 0.145, 0.175, 1},
		hover = {0.2, 0.22, 0.27, 1},
		border = {0.28, 0.3, 0.35, 1},
		accent = {0.36, 0.78, 0.98, 1},
		title = {1, 0.82, 0.2, 1},
		text = {0.95, 0.96, 0.98, 1},
		buttonText = {0.95, 0.96, 0.98, 1},
	},
	materialdark = {
		window = {0.071, 0.071, 0.071, 0.96},
		edge = {0.22, 0.22, 0.22, 1},
		header = {0.118, 0.118, 0.118, 1},
		control = {0.173, 0.173, 0.173, 1},
		hover = {0.24, 0.24, 0.24, 1},
		border = {0.3, 0.3, 0.3, 1},
		accent = {0.733, 0.525, 0.988, 1},
		title = {0.92, 0.92, 0.92, 1},
		text = {0.95, 0.95, 0.95, 1},
		buttonText = {0.95, 0.95, 0.95, 1},
	},
	materiallight = {
		window = {0.565, 0.643, 0.682, 0.97},
		edge = {0.32, 0.4, 0.44, 1},
		header = {0.471, 0.565, 0.612, 1},
		control = {0.376, 0.49, 0.545, 1},
		hover = {0.3, 0.42, 0.48, 1},
		border = {0.271, 0.353, 0.392, 1},
		accent = {0.082, 0.396, 0.753, 1},
		title = {1, 1, 1, 1},
		text = {1, 1, 1, 1},
		buttonText = {1, 1, 1, 1},
	},
}

RareAlert.rareClassifications = {
	rare = true,
	rareelite = true,
}

RareAlert.seen = {}
RareAlert.pending = {}
RareAlert.scanUnits = {"target", "mouseover", "focus"}
for index = 1, 40 do
	tinsert(RareAlert.scanUnits, "nameplate" .. index)
end

local function IsSecret(value)
	return MapUtils:IsSecret(value)
end

local function SetSolid(tex, col)
	if tex == nil or col == nil then return end
	if tex.SetColorTexture then
		tex:SetColorTexture(col[1], col[2], col[3], col[4] or 1)
	else
		tex:SetTexture(RareAlert.config.white)
		tex:SetVertexColor(col[1], col[2], col[3], col[4] or 1)
	end
end

function MapUtils:GetDesign()
	local value = MapUtils:GetConfig("DESIGN", "modern")
	if value ~= "forever" and not RareAlert.PALETTES[value] then value = "modern" end

	return value
end

function MapUtils:SetDesign(value, fromShared)
	if value ~= "forever" and not RareAlert.PALETTES[value] then value = "modern" end
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, "DESIGN", value)
	RareAlert:ApplyDesign()
	if MapUtils.SetUIDesign ~= nil then MapUtils:SetUIDesign(value) end
	if MapUtils.MapSearch ~= nil and MapUtils.MapSearch.ApplyDesign ~= nil then MapUtils.MapSearch.ApplyDesign() end
	if MapUtils.NavWidget ~= nil and MapUtils.NavWidget.ApplyTheme ~= nil then MapUtils.NavWidget:ApplyTheme() end
	if MapUtils.CommDebug ~= nil and MapUtils.CommDebug.OnDesignChanged ~= nil then MapUtils.CommDebug:OnDesignChanged() end
	if not fromShared and MapUtils.SetSharedSetting ~= nil then MapUtils:SetSharedSetting("DESIGN", value) end
	if MapUtils.SyncDesignControl ~= nil then MapUtils:SyncDesignControl(value) end
end

RareAlert.baseEvents = {"PLAYER_LOGIN", "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED"}
RareAlert.scanEvents = {"NAME_PLATE_UNIT_ADDED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED"}
RareAlert.shownEvents = {"UNIT_HEALTH", "UNIT_PORTRAIT_UPDATE", "PORTRAITS_UPDATED", "UNIT_NAME_UPDATE"}
RareAlert.scanEventsActive = false
RareAlert.shownEventsActive = false

function RareAlert:RefreshOwnerCache()
	self.compendiumActive = MapUtils.IsAddOnActive ~= nil and MapUtils:IsAddOnActive("AzerothCompendium") or false
end

function RareAlert:IsOwner()
	if _G["D4RareAlertOwner"] == "AzerothCompendium" then return false end
	if self.compendiumActive == nil then self:RefreshOwnerCache() end
	if self.compendiumActive then return false end

	return true
end

function RareAlert:InCombat()
	return InCombatLockdown ~= nil and InCombatLockdown()
end

function RareAlert:GetNpcID(guid)
	if type(guid) ~= "string" or IsSecret(guid) then return nil end
	local unitType, _, _, _, _, npcID = strsplit("-", guid)
	if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end

	return tonumber(npcID)
end

function RareAlert:GetCurrentInstanceID()
	if IsInInstance == nil or GetInstanceInfo == nil then return nil end
	if not IsInInstance() then return nil end
	local instID = select(8, GetInstanceInfo())
	if IsSecret(instID) or type(instID) ~= "number" or instID <= 0 then return nil end

	return instID
end

function RareAlert:GetBossDisplayName(name)
	if IsSecret(name) or type(name) ~= "string" or name == "" then return "" end
	if MapUtils.TransName ~= nil then return MapUtils:TransName(name) end

	return name
end

function RareAlert:AddArtRares(watch, artKey)
	local pins = MapUtils.INSTANCEPINS
	if type(pins) ~= "table" or artKey == nil then return end
	local rows = pins[tostring(artKey)]
	if type(rows) ~= "table" then return end
	for _, row in ipairs(rows) do
		if row[1] == "boss" then
			local npcID, name, level, model, rank = row[4], row[5], row[6], row[7], row[8]
			if type(npcID) == "number" and (rank == 2 or rank == 4) and watch[npcID] == nil then
				watch[npcID] = {
					boss = {
						npcID = npcID,
						name = self:GetBossDisplayName(name),
						level = level,
						model = model,
						rank = rank,
					}
				}
			end
		end
	end
end

function RareAlert:RebuildWatch()
	local watch = {}
	local instID = self:GetCurrentInstanceID()
	self.watchInstance = instID
	if instID ~= nil and type(MapUtils.INSTANCEDATA) == "table" then
		local data = MapUtils.INSTANCEDATA
		local artEntry = data.art and data.art[instID]
		if type(artEntry) == "table" and type(artEntry[2]) == "table" then
			for _, floor in ipairs(artEntry[2]) do
				self:AddArtRares(watch, floor[1])
			end
		elseif data.instanceToMap and data.instanceToMap[instID] then
			self:AddArtRares(watch, data.instanceToMap[instID])
		end
	end

	self.watch = watch
end

function RareAlert:IsEnabledHere()
	if not self:IsOwner() then return false end
	local inInstance = self.inInstance
	if inInstance == nil then inInstance = IsInInstance ~= nil and IsInInstance() == true end
	if inInstance then return MapUtils:GetConfig("RAREALERT_DUNGEON", true) == true end

	return MapUtils:GetConfig("RAREALERT_WORLD", false) == true
end

function RareAlert:GetRareClassification(unit, allowElite)
	local classification = UnitClassification(unit)
	if IsSecret(classification) then return nil end
	if self.rareClassifications[classification] or (allowElite and classification == "elite") then return classification end

	return nil
end

function RareAlert:MatchWatchByLevel(unit)
	local level = UnitLevel(unit)
	if IsSecret(level) then return nil, nil end
	local candidates = {}
	for npcID, info in pairs(self.watch or {}) do
		if info.boss and info.boss.level == level then tinsert(candidates, npcID) end
	end

	table.sort(candidates)

	return #candidates == 1 and candidates[1] or nil, level, candidates
end

function RareAlert:IdentifySecretUnit(unit, allowElite)
	local classification = self:GetRareClassification(unit, allowElite)
	if classification == nil then return nil end
	local match, level, candidates = self:MatchWatchByLevel(unit)
	if match ~= nil then return "npc:" .. match, self.watch[match] end
	local bosses = {}
	for _, npcID in ipairs(candidates or {}) do
		tinsert(bosses, self.watch[npcID].boss)
	end

	return "rare:" .. classification .. ":" .. tostring(level), {
		candidates = bosses
	}
end

function RareAlert:IdentifyUnit(unit, allowElite)
	local instID = self:GetCurrentInstanceID()
	if self.watch == nil or instID ~= self.watchInstance then self:RebuildWatch() end
	local guid = UnitGUID(unit)
	if IsSecret(guid) then return self:IdentifySecretUnit(unit, allowElite) end
	if type(guid) ~= "string" then return nil end
	local npcID = self:GetNpcID(guid)
	if npcID == nil then return nil end
	local info = self.watch[npcID]
	if info == nil then
		if self:GetRareClassification(unit, allowElite) == nil then return nil end
		info = {}
	end

	return guid, info
end

function RareAlert:GetUnitName(unit, info)
	local name = UnitName(unit)
	if IsSecret(name) then
		if info.boss and info.boss.name ~= "" then return info.boss.name end

		return name
	end

	if type(name) ~= "string" or name == "" then return nil end

	return name
end

function RareAlert:CheckUnit(unit, allowElite, force)
	if unit == nil or IsSecret(unit) or type(unit) ~= "string" or (not force and not self:IsEnabledHere()) then return false end
	local exists = UnitExists(unit)
	if IsSecret(exists) or not exists then return false end
	local key, info = self:IdentifyUnit(unit, allowElite)
	if key == nil or (not force and self.seen[key]) then return false end
	local combat = self:InCombat()
	if combat and self.pending[key] then return false end
	local dead = UnitIsDead(unit)
	if IsSecret(dead) or dead then return false end
	local name = self:GetUnitName(unit, info)
	if name == nil then return false end
	if combat then
		self.pending[key] = {
			name = name,
			boss = info.boss,
			candidates = info.candidates
		}

		self:Announce(not IsSecret(name) and name or nil)

		return true
	end

	self.seen[key] = true
	self.pending[key] = nil
	self:Show(unit, name, info.boss, info.candidates, key)

	return true
end

function RareAlert:Announce(name)
	local text = MapUtils:Trans("LID_RAREALERT")
	if not IsSecret(name) and type(name) == "string" and name ~= "" then text = text .. " " .. name end
	if RaidNotice_AddMessage ~= nil and RaidWarningFrame ~= nil then pcall(RaidNotice_AddMessage, RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]) end
	if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING, "Master") end
end

function RareAlert:Plain(func, ...)
	if func == nil then return nil end
	local value = func(...)
	if IsSecret(value) then return nil end

	return value
end

function RareAlert:Rescan()
	if not self:IsOwner() then return end
	if self.shownKey == nil and not self:IsEnabledHere() and next(self.pending) == nil then return end
	for _, unit in ipairs(self.scanUnits) do
		if next(self.pending) ~= nil and self:Plain(UnitExists, unit) and self:Plain(UnitIsDead, unit) then
			local deadKey = self:IdentifyUnit(unit)
			if deadKey ~= nil and self.pending[deadKey] ~= nil then
				self.pending[deadKey] = nil
				self.seen[deadKey] = true
			end
		end

		if not self:RefreshShown(unit) then self:CheckUnit(unit) end
	end

	if not self:IsEnabledHere() then
		wipe(self.pending)

		return
	end

	for key, entry in pairs(self.pending) do
		self.pending[key] = nil
		if not self.seen[key] then
			self.seen[key] = true
			self:Show(nil, entry.name, entry.boss, entry.candidates, key)
		end
	end
end

function RareAlert:SavePosition()
	local frame = self.frame
	if frame == nil then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	if left == nil or top == nil then return end
	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, "RAREALERTPOS", {left, top})
end

function RareAlert:RestorePosition()
	local frame = self.frame
	if frame == nil or self:InCombat() then return end
	local pos = MapUtils:GetConfig("RAREALERTPOS", nil)
	frame:ClearAllPoints()
	if type(pos) == "table" and pos[1] and pos[2] then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	else
		frame:SetPoint("TOP", UIParent, "TOP", 0, -180)
	end
end

function RareAlert:StartDrag(frame)
	frame = frame or self.frame
	if frame == nil or self:InCombat() then return end
	self.isMoving = true
	self.stopMovingAfterCombat = nil
	frame:StartMoving()
end

function RareAlert:StopDrag(frame)
	frame = frame or self.frame
	if frame == nil then return end
	if self:InCombat() then
		if self.isMoving then self.stopMovingAfterCombat = true end

		return
	end

	if not self.isMoving then return end
	self.isMoving = nil
	self.stopMovingAfterCombat = nil
	frame:StopMovingOrSizing()
	self:SavePosition()
end

function RareAlert:CreateSecureButton(parent, width, height, template)
	local button = CreateFrame("Button", nil, parent, template)
	button:SetSize(width, height)
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetAttribute("type", "macro")

	return button
end

function RareAlert:StyleButton(button, palette, isClassic)
	if button == nil then return end
	local showClassic = isClassic == true
	for _, key in ipairs({"Left", "Middle", "Right"}) do
		if button[key] then button[key]:SetShown(showClassic) end
	end

	if button.GetNormalTexture and button:GetNormalTexture() then button:GetNormalTexture():SetAlpha(showClassic and 1 or 0) end
	if button.GetPushedTexture and button:GetPushedTexture() then button:GetPushedTexture():SetAlpha(showClassic and 1 or 0) end
	if button.GetHighlightTexture and button:GetHighlightTexture() then button:GetHighlightTexture():SetAlpha(showClassic and 1 or 0) end
	if button.modBg then
		button.modBg:SetShown(not showClassic)
		button.modBorderTop:SetShown(not showClassic)
		button.modBorderBot:SetShown(not showClassic)
		button.modBorderLeft:SetShown(not showClassic)
		button.modBorderRight:SetShown(not showClassic)
		if not showClassic and palette then
			SetSolid(button.modBg, button.hovered and palette.hover or palette.control)
			SetSolid(button.modBorderTop, palette.border)
			SetSolid(button.modBorderBot, palette.border)
			SetSolid(button.modBorderLeft, palette.border)
			SetSolid(button.modBorderRight, palette.border)
		end
	end

	local fs = button.GetFontString and button:GetFontString()
	if fs then
		if showClassic then
			fs:SetTextColor(1, 0.82, 0)
		elseif palette then
			fs:SetTextColor(unpack(palette.buttonText))
		end
	end
end

function RareAlert:ApplyDesign()
	local frame = self.frame
	if frame == nil then return end
	local design = MapUtils:GetDesign()
	local isClassic = design == "forever"
	local palette = not isClassic and (self.PALETTES[design] or self.PALETTES.modern) or nil
	if frame.classicBg then frame.classicBg:SetShown(isClassic) end
	if frame.modernChrome then frame.modernChrome:SetShown(not isClassic) end
	if frame.closeBtn then frame.closeBtn:SetShown(not isClassic) end
	if isClassic then
		frame.titleText:SetTextColor(1, 0.82, 0)
		frame.name:SetTextColor(1, 1, 1)
	else
		SetSolid(frame.modBg, palette.window)
		SetSolid(frame.modHeader, palette.header)
		SetSolid(frame.modAccent, palette.accent)
		SetSolid(frame.modTop, palette.edge)
		SetSolid(frame.modBot, palette.edge)
		SetSolid(frame.modLeft, palette.edge)
		SetSolid(frame.modRight, palette.edge)
		frame.titleText:SetTextColor(unpack(palette.title))
		frame.name:SetTextColor(unpack(palette.text))
		if frame.closeText then frame.closeText:SetTextColor(unpack(palette.text)) end
	end

	self:StyleButton(frame.target, palette, isClassic)
	if frame.markBg then
		frame.markBg:SetShown(not isClassic)
		if not isClassic and palette then SetSolid(frame.markBg, frame.mark.hovered and palette.hover or palette.control) end
	end
end

function RareAlert:CreateFrame()
	if self.frame then return self.frame end
	local c = self.config
	local frame = CreateFrame("Frame", "MapUtilsRareAlert", UIParent)
	frame:SetSize(c.width, c.height)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(sel) RareAlert:StartDrag(sel) end)
	frame:SetScript("OnDragStop", function(sel) RareAlert:StopDrag(sel) end)
	MapUtils:SetClampedToScreen(frame, true)

	local baseLevel = frame:GetFrameLevel()
	local classic = MapUtils:CreateUIWindowFrame("MapUtilsRareAlertClassic", frame, MapUtils:GetWoWBuild() ~= "RETAIL" and "BasicFrameTemplateWithInset" or nil)
	classic:SetAllPoints(frame)
	classic:EnableMouse(false)
	if classic.CloseButton then classic.CloseButton:SetScript("OnClick", function() RareAlert:Hide() end) end
	if classic.TitleText then classic.TitleText:Hide() end
	if type(classic.Inset) == "table" then classic.Inset:Hide() end
	classic:SetFrameLevel(baseLevel + 1)
	frame.classicBg = classic

	local modern = CreateFrame("Frame", nil, frame)
	modern:SetAllPoints(frame)
	modern:EnableMouse(false)
	modern:SetFrameLevel(baseLevel + 1)
	frame.modernChrome = modern
	frame.modBg = modern:CreateTexture(nil, "BACKGROUND")
	frame.modBg:SetAllPoints(modern)
	frame.modHeader = modern:CreateTexture(nil, "ARTWORK")
	frame.modHeader:SetPoint("TOPLEFT", modern, "TOPLEFT", 1, -1)
	frame.modHeader:SetPoint("TOPRIGHT", modern, "TOPRIGHT", -1, -1)
	frame.modHeader:SetHeight(24)
	frame.modAccent = modern:CreateTexture(nil, "OVERLAY")
	frame.modAccent:SetPoint("TOPLEFT", modern, "TOPLEFT", 1, -1)
	frame.modAccent:SetPoint("TOPRIGHT", modern, "TOPRIGHT", -1, -1)
	frame.modAccent:SetHeight(2)
	frame.modTop = modern:CreateTexture(nil, "BORDER")
	frame.modTop:SetPoint("TOPLEFT", modern, "TOPLEFT", 0, 0)
	frame.modTop:SetPoint("TOPRIGHT", modern, "TOPRIGHT", 0, 0)
	frame.modTop:SetHeight(1)
	frame.modBot = modern:CreateTexture(nil, "BORDER")
	frame.modBot:SetPoint("BOTTOMLEFT", modern, "BOTTOMLEFT", 0, 0)
	frame.modBot:SetPoint("BOTTOMRIGHT", modern, "BOTTOMRIGHT", 0, 0)
	frame.modBot:SetHeight(1)
	frame.modLeft = modern:CreateTexture(nil, "BORDER")
	frame.modLeft:SetPoint("TOPLEFT", modern, "TOPLEFT", 0, -1)
	frame.modLeft:SetPoint("BOTTOMLEFT", modern, "BOTTOMLEFT", 0, 1)
	frame.modLeft:SetWidth(1)
	frame.modRight = modern:CreateTexture(nil, "BORDER")
	frame.modRight:SetPoint("TOPRIGHT", modern, "TOPRIGHT", 0, -1)
	frame.modRight:SetPoint("BOTTOMRIGHT", modern, "BOTTOMRIGHT", 0, 1)
	frame.modRight:SetWidth(1)

	local content = CreateFrame("Frame", nil, frame)
	content:SetAllPoints(frame)
	content:EnableMouse(false)
	content:SetFrameLevel(baseLevel + 5)

	frame.titleText = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.titleText:SetPoint("TOPLEFT", content, "TOPLEFT", 12, -7)
	frame.titleText:SetPoint("TOPRIGHT", content, "TOPRIGHT", -28, -7)
	frame.titleText:SetJustifyH("LEFT")
	frame.titleText:SetText(MapUtils:Trans("LID_RAREALERT"))

	local close = CreateFrame("Button", nil, content)
	close:SetSize(20, 20)
	close:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, -3)
	frame.closeText = close:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.closeText:SetPoint("CENTER", close, "CENTER", 0, 1)
	frame.closeText:SetText("x")
	close:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	close:SetScript("OnClick", function() RareAlert:Hide() end)
	frame.closeBtn = close

	frame.rarePortrait = content:CreateTexture(nil, "ARTWORK")
	frame.rarePortrait:SetSize(c.portrait, c.portrait)
	frame.rarePortrait:SetPoint("TOPLEFT", content, "TOPLEFT", 14, -38)
	if content.CreateMaskTexture and frame.rarePortrait.AddMaskTexture then
		local mask = content:CreateMaskTexture()
		mask:SetAllPoints(frame.rarePortrait)
		mask:SetTexture(c.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		frame.rarePortrait:AddMaskTexture(mask)
	end

	local ring = content:CreateTexture(nil, "OVERLAY")
	ring:SetSize(c.portrait + 14, c.portrait + 14)
	ring:SetPoint("CENTER", frame.rarePortrait, "CENTER", 8, -8)
	ring:SetTexture(c.ring)
	ring:SetDesaturated(true)
	ring:SetVertexColor(0.82, 0.88, 0.96, 0.9)

	frame.name = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	frame.name:SetPoint("TOPLEFT", frame.rarePortrait, "TOPRIGHT", 12, -2)
	frame.name:SetPoint("RIGHT", content, "RIGHT", -12, 0)
	frame.name:SetJustifyH("LEFT")
	frame.name:SetWordWrap(false)

	frame.target = self:CreateSecureButton(content, 114, 24, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	frame.target:SetPoint("BOTTOMLEFT", content, "TOPLEFT", 14 + c.portrait + 12, -(38 + c.portrait))
	frame.target.modBg = frame.target:CreateTexture(nil, "BACKGROUND")
	frame.target.modBg:SetAllPoints(frame.target)
	frame.target.modBorderTop = frame.target:CreateTexture(nil, "BORDER")
	frame.target.modBorderTop:SetPoint("TOPLEFT")
	frame.target.modBorderTop:SetPoint("TOPRIGHT")
	frame.target.modBorderTop:SetHeight(1)
	frame.target.modBorderBot = frame.target:CreateTexture(nil, "BORDER")
	frame.target.modBorderBot:SetPoint("BOTTOMLEFT")
	frame.target.modBorderBot:SetPoint("BOTTOMRIGHT")
	frame.target.modBorderBot:SetHeight(1)
	frame.target.modBorderLeft = frame.target:CreateTexture(nil, "BORDER")
	frame.target.modBorderLeft:SetPoint("TOPLEFT", 0, -1)
	frame.target.modBorderLeft:SetPoint("BOTTOMLEFT", 0, 1)
	frame.target.modBorderLeft:SetWidth(1)
	frame.target.modBorderRight = frame.target:CreateTexture(nil, "BORDER")
	frame.target.modBorderRight:SetPoint("TOPRIGHT", 0, -1)
	frame.target.modBorderRight:SetPoint("BOTTOMRIGHT", 0, 1)
	frame.target.modBorderRight:SetWidth(1)
	frame.target:HookScript("OnEnter", function(sel)
		sel.hovered = true
		RareAlert:ApplyDesign()
	end)
	frame.target:HookScript("OnLeave", function(sel)
		sel.hovered = false
		RareAlert:ApplyDesign()
	end)

	frame.mark = self:CreateSecureButton(content, 24, 24, "SecureActionButtonTemplate")
	frame.mark:SetPoint("LEFT", frame.target, "RIGHT", 6, 0)
	frame.markBg = frame.mark:CreateTexture(nil, "BACKGROUND")
	frame.markBg:SetAllPoints(frame.mark)
	frame.mark.icon = frame.mark:CreateTexture(nil, "ARTWORK")
	frame.mark.icon:SetSize(20, 20)
	frame.mark.icon:SetPoint("CENTER")
	frame.mark.icon:SetTexture(c.skull)
	frame.mark:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	frame.mark:SetScript("OnEnter", function(sel)
		sel.hovered = true
		RareAlert:ApplyDesign()
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(MapUtils:Trans("LID_RAREMARK"))
		GameTooltip:Show()
	end)
	frame.mark:SetScript("OnLeave", function(sel)
		sel.hovered = false
		RareAlert:ApplyDesign()
		if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
	end)

	frame:Hide()
	self.frame = frame
	self:ApplyDesign()
	self:RestorePosition()

	return frame
end

function RareAlert:GetCandidateNames(candidates)
	local names = {}
	for _, boss in ipairs(type(candidates) == "table" and candidates or {}) do
		local name = (boss.name or ""):gsub("%s*<.->", "")
		name = strtrim(name)
		if name ~= "" then tinsert(names, name) end
	end

	return names
end

function RareAlert:BuildCandidateMacros(names)
	local limit = self.config.macroLimit
	local target, mark = {}, {"/cleartarget"}
	local targetLength, markLength = -1, #mark[1]
	for _, name in ipairs(names) do
		local line = "/target " .. name
		local markAdd = #line + #self.config.markLine + 2
		if targetLength + #line + 1 > limit or markLength + markAdd > limit then break end
		tinsert(target, line)
		tinsert(mark, line)
		tinsert(mark, self.config.markLine)
		targetLength = targetLength + #line + 1
		markLength = markLength + markAdd
	end

	if #target == 0 then return nil end

	return table.concat(target, "\n"), table.concat(mark, "\n")
end

function RareAlert:SetTargetMacros(frame, target, mark)
	frame.target:SetAttribute("macrotext", target)
	frame.mark:SetAttribute("macrotext", mark or target .. "\n" .. self.config.markLine)
end

function RareAlert:ApplyTargetMacros(frame, unit, name, names)
	if #names > 0 then
		local target, mark = self:BuildCandidateMacros(names)
		if target ~= nil then
			self:SetTargetMacros(frame, target, mark)

			return true
		end
	end

	if not IsSecret(name) and type(name) == "string" and name ~= "" then
		self:SetTargetMacros(frame, "/target " .. name)

		return true
	end

	if not IsSecret(unit) and type(unit) == "string" and unit ~= "mouseover" then
		self:SetTargetMacros(frame, "/target " .. unit)

		return true
	end

	return false
end

function RareAlert:SetDisplayName(frame, name, names)
	if name ~= nil then
		frame.name:SetFontObject("GameFontHighlightLarge")
		frame.name:SetWordWrap(false)
		if frame.name.SetMaxLines then frame.name:SetMaxLines(1) end
		if pcall(frame.name.SetText, frame.name, name) then return end
	end

	local list = type(names) == "table" and #names > 1
	frame.name:SetFontObject(list and "GameFontHighlight" or "GameFontHighlightLarge")
	frame.name:SetWordWrap(list)
	if frame.name.SetMaxLines then frame.name:SetMaxLines(list and 2 or 1) end
	if list then
		frame.name:SetText(table.concat(names, ", "))
	else
		frame.name:SetText("")
	end
end

function RareAlert:GetUnitPriority(unit)
	if unit == "target" then return 3 end
	if unit == "focus" or unit == "mouseover" then return 2 end
	if type(unit) == "string" then return 1 end

	return 0
end

function RareAlert:ApplyPortrait(frame, unit, boss, preserveExisting)
	if boss and boss.model and SetPortraitTextureFromCreatureDisplayID and pcall(SetPortraitTextureFromCreatureDisplayID, frame.rarePortrait, boss.model) then
		self.shownPortraitFixed = true
		self.shownPortraitApplied = true
		self.shownPortraitPriority = 4

		return true
	end

	local priority = self:GetUnitPriority(unit)
	local exists = unit ~= nil and not IsSecret(unit) and self:Plain(UnitExists, unit)
	if exists and SetPortraitTexture and (not preserveExisting or not self.shownPortraitApplied or priority >= (self.shownPortraitPriority or 0)) then
		local visible = UnitIsVisible == nil or UnitIsVisible(unit)
		if (IsSecret(visible) or visible) and pcall(SetPortraitTexture, frame.rarePortrait, unit) then
			self.shownPortraitApplied = true
			self.shownPortraitPriority = priority
			self.shownUnit = unit

			return true
		end
	end

	if not preserveExisting then
		frame.rarePortrait:SetTexture(self.config.fallback)
		self.shownPortraitApplied = false
		self.shownPortraitPriority = 0
	end

	return false
end

function RareAlert:SchedulePortraitRetry(key)
	if self.shownPortraitFixed or self.retryScheduled or C_Timer == nil or C_Timer.After == nil then return end
	self.retryScheduled = true
	C_Timer.After(0.25, function()
		RareAlert.retryScheduled = nil
		if RareAlert.shownKey == key and not RareAlert.shownPortraitFixed then RareAlert:RefreshShownFromScan() end
	end)
end

function RareAlert:IsBossInCandidates(boss, candidates)
	if type(boss) ~= "table" or type(candidates) ~= "table" then return false end
	for _, candidate in ipairs(candidates) do
		if candidate == boss then return true end
		if boss.npcID ~= nil and candidate.npcID == boss.npcID then return true end
	end

	return false
end

function RareAlert:MatchesShown(key, info)
	if self.shownKey == nil or key == nil then return false, false end
	if key == self.shownKey then return true, false end
	if type(self.shownKey) == "string" and strsub(self.shownKey, 1, 5) == "rare:" and type(info) == "table" and self:IsBossInCandidates(info.boss, self.shownCandidates) then return true, true end

	return false, false
end

function RareAlert:RefreshShown(unit)
	if self.shownKey == nil or self.frame == nil or not self.frame:IsShown() or unit == nil or IsSecret(unit) or type(unit) ~= "string" then return false end
	local exists = UnitExists(unit)
	if IsSecret(exists) or not exists then return false end
	local dead = UnitIsDead(unit)
	if IsSecret(dead) or dead then return false end
	local key, info = self:IdentifyUnit(unit)
	local matched, upgraded = self:MatchesShown(key, info)
	if not matched then return false end
	if upgraded then
		self.shownKey = key
		self.seen[key] = true
		if info.boss then
			self.shownBoss = info.boss
			self.shownCandidates = nil
			self.shownNames = {}
		end
	end

	local boss = (info and info.boss) or self.shownBoss
	if not self.shownPortraitFixed then self:ApplyPortrait(self.frame, unit, boss, self.shownPortraitApplied) end
	local name = self:GetUnitName(unit, info or {})
	if name ~= nil then self:SetDisplayName(self.frame, name, self.shownNames or {}) end
	if upgraded and not self:InCombat() and name ~= nil then
		local targetable = self:ApplyTargetMacros(self.frame, unit, name, self.shownNames or {})
		self.frame.target:SetShown(targetable)
		self.frame.mark:SetShown(targetable)
	end

	return true
end

function RareAlert:RefreshShownFromScan()
	if self.shownKey == nil or self.frame == nil or not self.frame:IsShown() then return end
	for _, unit in ipairs(self.scanUnits) do
		if self:RefreshShown(unit) then return end
	end
end

function RareAlert:CheckDeath(unit)
	if self.shownKey == nil or self.frame == nil or not self.frame:IsShown() or unit == nil or IsSecret(unit) or type(unit) ~= "string" then return end
	local exists = UnitExists(unit)
	if IsSecret(exists) or not exists then return end
	local dead = UnitIsDead(unit)
	if IsSecret(dead) or not dead then return end
	local key, info = self:IdentifyUnit(unit)
	if self:MatchesShown(key, info) then
		local shownKey = self.shownKey
		self:Hide()
		if type(shownKey) == "string" and strsub(shownKey, 1, 5) == "rare:" then self.seen[shownKey] = nil end
	end
end

function RareAlert:Show(unit, name, boss, candidates, key)
	if self:InCombat() then return end
	local frame = self:CreateFrame()
	local names = self:GetCandidateNames(candidates)
	if #names == 1 then names = {} end
	self.shownKey = key
	self.shownBoss = boss
	self.shownCandidates = candidates
	self.shownNames = names
	self.shownUnit = unit
	self.shownPortraitFixed = false
	self.shownPortraitApplied = false
	self.shownPortraitPriority = 0
	frame.titleText:SetText(MapUtils:Trans("LID_RAREALERT"))
	self:SetDisplayName(frame, name, names)
	frame.target:SetText(MapUtils:Trans("LID_RARETARGET"))
	self:ApplyDesign()
	self:ApplyPortrait(frame, unit, boss, false)
	if not self.shownPortraitFixed then self:SchedulePortraitRetry(key) end
	local targetable = self:ApplyTargetMacros(frame, unit, name, names)
	frame.target:SetShown(targetable)
	frame.mark:SetShown(targetable)
	frame:Show()
	self:SyncEvents()
	if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING, "Master") end
end

function RareAlert:Hide()
	self.shownKey = nil
	self.shownBoss = nil
	self.shownCandidates = nil
	self.shownNames = nil
	self.shownUnit = nil
	self.shownPortraitFixed = false
	self.shownPortraitApplied = false
	self.shownPortraitPriority = 0
	self:SyncEvents()
	if self.frame == nil then return end
	if self:InCombat() then
		self.hideAfterCombat = true

		return
	end

	if self.isMoving then
		self.isMoving = nil
		self.stopMovingAfterCombat = nil
		self.frame:StopMovingOrSizing()
	end

	self.frame:Hide()
end

function RareAlert:Test(mode)
	if not self:IsOwner() then
		if type(_G["D4RareAlertTest"]) == "function" then _G["D4RareAlertTest"](mode) end
		return
	end

	if mode == "elite" then
		for _, unit in ipairs(self.scanUnits) do
			if self:CheckUnit(unit, true, true) then return end
		end
	end

	local sampleBoss = nil
	local bosses = MapUtils.INSTANCEPININFO and MapUtils.INSTANCEPININFO.bosses
	if type(bosses) == "table" then
		for npcID, boss in pairs(bosses) do
			if boss[4] == 2 or boss[4] == 4 then
				sampleBoss = {
					npcID = npcID,
					name = self:GetBossDisplayName(boss[1]),
					level = boss[2],
					model = boss[3],
					rank = boss[4],
				}
				break
			end
		end
	end

	self:Show(nil, sampleBoss and sampleBoss.name or "Rare Preview", sampleBoss, nil, "test")
end

function RareAlert:HandleUnit(unit)
	self:CheckDeath(unit)
	if not self:RefreshShown(unit) then self:CheckUnit(unit) end
end

function RareAlert:SyncEvents()
	local frame = self.eventFrame
	if frame == nil then return end
	local isOwner = self:IsOwner()
	local wantShown = isOwner and self.shownKey ~= nil
	local wantScan = isOwner and (wantShown or self:IsEnabledHere())
	if wantScan ~= self.scanEventsActive then
		self.scanEventsActive = wantScan
		local fn = wantScan and frame.RegisterEvent or frame.UnregisterEvent
		for _, event in ipairs(self.scanEvents) do
			pcall(fn, frame, event)
		end
	end

	if wantShown ~= self.shownEventsActive then
		self.shownEventsActive = wantShown
		local fn = wantShown and frame.RegisterEvent or frame.UnregisterEvent
		for _, event in ipairs(self.shownEvents) do
			pcall(fn, frame, event)
		end
	end
end

function RareAlert:OnEvent(event, ...)
	if event == "ADDON_LOADED" then
		local addonName = ...
		if addonName == "AzerothCompendium" then
			self.compendiumActive = true
			if self.frame ~= nil and self.frame:IsShown() then
				self:Hide()
			else
				self:SyncEvents()
			end
		elseif addonName == "MapUtils" then
			self:SyncEvents()
		end

		return
	elseif event == "PLAYER_LOGIN" then
		self.eventFrame:UnregisterEvent("ADDON_LOADED")
		self:RefreshOwnerCache()
		self.inInstance = IsInInstance ~= nil and IsInInstance() == true
		if not self:IsOwner() and self.frame ~= nil and self.frame:IsShown() then
			self:Hide()
		else
			self:SyncEvents()
		end

		return
	end

	if not self:IsOwner() then
		if self.frame ~= nil and self.frame:IsShown() then
			self:Hide()
		else
			self:SyncEvents()
		end

		return
	end

	if event == "UNIT_HEALTH" then
		self:CheckDeath(...)
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		self:HandleUnit(...)
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		self:HandleUnit("mouseover")
	elseif event == "PLAYER_TARGET_CHANGED" then
		self:HandleUnit("target")
	elseif event == "PLAYER_FOCUS_CHANGED" then
		self:HandleUnit("focus")
	elseif event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_NAME_UPDATE" then
		self:RefreshShown(...)
	elseif event == "PORTRAITS_UPDATED" then
		if self.shownKey ~= nil and not self.shownPortraitFixed then self:RefreshShownFromScan() end
	elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
		self.inInstance = IsInInstance ~= nil and IsInInstance() == true
		self.watch = nil
		wipe(self.seen)
		wipe(self.pending)
		self:SyncEvents()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if self.stopMovingAfterCombat then self:StopDrag(self.frame) end
		if self.hideAfterCombat then
			self.hideAfterCombat = nil
			self:Hide()
		end

		self:Rescan()
	end
end

RareAlert.eventFrame = CreateFrame("Frame")
for _, event in ipairs(RareAlert.baseEvents) do
	pcall(RareAlert.eventFrame.RegisterEvent, RareAlert.eventFrame, event)
end

RareAlert.eventFrame:SetScript("OnEvent", MapUtils.ProfileEvent("rarealert OnEvent", function(_, event, ...) RareAlert:OnEvent(event, ...) end))
if MapUtils.ProfileTable ~= nil then MapUtils.ProfileTable("RareAlert", RareAlert) end
