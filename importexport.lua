local _, MapUtils = ...
local PREFIX = "!MAU1!"
local MAX_IMPORT_CHARS = 65536
local MAX_DECOMPRESSED_BYTES = 262144
local MAX_DEPTH = 3
local MAX_NODES = 4000
local MAX_STRING_LEN = 4096
local window = nil

local EXCLUDED_KEYS = {
	["BENCH"] = true,
	["PROFILEREPORT"] = true,
	["PROFILERACTIVE"] = true,
	["PROFILERPOS"] = true,
	["PINEDITS"] = true,
	["PINADDS"] = true,
	["CITYLABEL_EDITS"] = true,
	["COMMMUTED"] = true,
	["WHATSNEW"] = true,
	["SHAREDSETTINGS"] = true,
	["CONVERGENCECAPTURES"] = true,
	["POIICONS"] = true,
	["TRANSPORTSYNC"] = true,
	["TRANSPORTLOG"] = true,
	["captures"] = true,
	["flightKnowledge"] = true,
	["flightKnowledgeVersion"] = true,
}

local function CanEncode()
	return C_EncodingUtil ~= nil and C_EncodingUtil.SerializeCBOR ~= nil and C_EncodingUtil.DeserializeCBOR ~= nil and C_EncodingUtil.CompressString ~= nil and C_EncodingUtil.DecompressString ~= nil and C_EncodingUtil.EncodeBase64 ~= nil and C_EncodingUtil.DecodeBase64 ~= nil
end

local function SanitizeValue(value, depth, state)
	state.nodes = state.nodes + 1
	if state.nodes > MAX_NODES then return nil, false end
	local t = type(value)
	if t == "boolean" then return value, true end
	if t == "number" then
		if value ~= value or value == math.huge or value == -math.huge then return nil, false end

		return value, true
	end

	if t == "string" then
		if #value > MAX_STRING_LEN then return nil, false end

		return value, true
	end

	if t == "table" then
		if depth >= MAX_DEPTH then return nil, false end
		local copy = {}
		for k, v in pairs(value) do
			local kt = type(k)
			if kt ~= "string" and kt ~= "number" then return nil, false end
			if kt == "string" and #k > 256 then return nil, false end
			if kt == "number" and (k ~= k or k == math.huge or k == -math.huge) then return nil, false end
			local clean, ok = SanitizeValue(v, depth + 1, state)
			if not ok then return nil, false end
			copy[k] = clean
		end

		return copy, true
	end

	return nil, false
end

function MapUtils:CanImportExport()
	return CanEncode()
end

function MapUtils:EncodeSettingsString()
	if not CanEncode() or type(MAUTTAB) ~= "table" then return nil end
	local exportSettings = {}
	for key, value in pairs(MAUTTAB) do
		if type(key) == "string" and not EXCLUDED_KEYS[key] then exportSettings[key] = value end
	end

	local ok, result = pcall(function()
		local data = C_EncodingUtil.SerializeCBOR({
			["VERSION"] = MapUtils:GetAddonVersion(),
			["SETTINGS"] = exportSettings
		})

		return PREFIX .. C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(data))
	end)

	if ok and type(result) == "string" then return result end
	return nil
end

function MapUtils:DecodeSettingsString(text)
	if type(text) ~= "string" or not CanEncode() then return nil end
	text = string.gsub(text, "%s", "")
	if #text == 0 or #text > MAX_IMPORT_CHARS then return nil end
	if string.sub(text, 1, #PREFIX) ~= PREFIX then return nil end
	local ok, result = pcall(function()
		local decoded = C_EncodingUtil.DecodeBase64(string.sub(text, #PREFIX + 1))
		if type(decoded) ~= "string" or #decoded == 0 then return nil end
		local data = C_EncodingUtil.DecompressString(decoded)
		if type(data) ~= "string" or #data == 0 or #data > MAX_DECOMPRESSED_BYTES then return nil end

		return C_EncodingUtil.DeserializeCBOR(data)
	end)

	if not ok or type(result) ~= "table" or type(result["SETTINGS"]) ~= "table" then return nil end
	local clean = {}
	local state = {nodes = 0}
	for key, value in pairs(result["SETTINGS"]) do
		if type(key) ~= "string" or #key > 256 then return nil end
		if not EXCLUDED_KEYS[key] then
			local val, valid = SanitizeValue(value, 0, state)
			if not valid then return nil end
			clean[key] = val
		end
	end

	return clean
end

local function CreateWindow()
	local win = MapUtils:CreateUIWindowFrame("MapUtilsImportExport", UIParent, MapUtils:GetWoWBuild() ~= "RETAIL" and "BasicFrameTemplateWithInset" or nil)
	win:SetSize(460, 320)
	win:SetPoint("CENTER")
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	if win.CloseButton ~= nil then win.CloseButton:SetScript("OnClick", function() win:Hide() end) end
	if win.TitleText then win.TitleText:SetText(MapUtils:Trans("LID_IMPORTEXPORT")) end
	win.SF = CreateFrame("ScrollFrame", "MapUtilsImportExportScroll", win, "UIPanelScrollFrameTemplate")
	win.SF:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -30)
	win.SF:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -34, 40)
	win.SF.bg = win.SF:CreateTexture(nil, "BACKGROUND")
	win.SF.bg:SetAllPoints(win.SF)
	win.SF.bg:SetColorTexture(0.03, 0.03, 0.03, 0.5)
	win.EditBox = CreateFrame("EditBox", "MapUtilsImportExportEditBox", win.SF)
	win.EditBox:SetMultiLine(true)
	win.EditBox:SetAutoFocus(false)
	win.EditBox:SetMaxLetters(0)
	win.EditBox:SetFontObject(ChatFontNormal)
	win.EditBox:SetSize(400, 250)
	win.EditBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	win.SF:SetScrollChild(win.EditBox)
	win.SF:SetScript("OnMouseDown", function() win.EditBox:SetFocus() end)
	win.Export = CreateFrame("Button", "MapUtilsImportExportExport", win, "UIPanelButtonTemplate")
	win.Export:SetSize(140, 24)
	win.Export:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 10)
	win.Export:SetText(MapUtils:Trans("LID_EXPORT"))
	win.Export:SetScript("OnClick", function()
		local text = MapUtils:EncodeSettingsString()
		if text == nil then
			MapUtils:INFO("Failed to export settings.")

			return
		end

		win.EditBox:SetText(text)
		win.EditBox:SetFocus()
		win.EditBox:HighlightText()
	end)

	win.Import = CreateFrame("Button", "MapUtilsImportExportImport", win, "UIPanelButtonTemplate")
	win.Import:SetSize(140, 24)
	win.Import:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -14, 10)
	win.Import:SetText(MapUtils:Trans("LID_IMPORT"))
	win.Import:SetScript("OnClick", function()
		local settings = MapUtils:DecodeSettingsString(win.EditBox:GetText())
		if settings == nil then
			MapUtils:MSG(MapUtils:Trans("LID_IMPORTINVALID"))

			return
		end

		if type(MAUTTAB) ~= "table" then MAUTTAB = {} end
		for key in pairs(MAUTTAB) do
			if type(key) == "string" and not EXCLUDED_KEYS[key] then MAUTTAB[key] = nil end
		end

		for key, value in pairs(settings) do
			MAUTTAB[key] = value
			if MapUtils.SetSharedSetting ~= nil and type(value) ~= "table" then MapUtils:SetSharedSetting(key, value) end
		end

		ReloadUI()
	end)

	if not MapUtils:IsGamepadUI() and UISpecialFrames and not tContains(UISpecialFrames, "MapUtilsImportExport") then tinsert(UISpecialFrames, "MapUtilsImportExport") end
	win:Hide()

	return win
end

function MapUtils:ToggleImportExport()
	if window == nil then window = CreateWindow() end
	if window:IsShown() then
		window:Hide()

		return
	end

	window.EditBox:SetText("")
	window:Show()
	window:Raise()
end
