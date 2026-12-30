local _, MapUtils = ...
local Comm = MapUtils.Comm
if Comm == nil then return end

local CommDebug = {}
MapUtils.CommDebug = CommDebug

CommDebug.WIDTH = 900
CommDebug.HEIGHT = 620
CommDebug.MINWIDTH = 760
CommDebug.MINHEIGHT = 500
CommDebug.MIN_GRAPH_HEIGHT = 120
CommDebug.MIN_TABLE_HEIGHT = 140
CommDebug.SPLITTER_HEIGHT = 12
CommDebug.ROWHEIGHT = 24
CommDebug.REFRESH = 0.5
CommDebug.SAMPLE_INTERVAL = 1.0
CommDebug.HISTORY_SIZE = 360
CommDebug.TOTAL_KEY = "__TOTAL__"
CommDebug.TOTAL_COLOR = {1, 0.82, 0}
CommDebug.TOTAL_COLOR_LIGHT = {0.68, 0.52, 0}

local GRAPH_LEFT = 54
local GRAPH_BOTTOM = 16
local GRAPH_TOP = 8
local GRAPH_RIGHT = 8
local LEGEND_WIDTH = 194
local LEGEND_LINE = 15
local LEGEND_SWATCH = 8
local GRIDLINES = 4
local XLABELS = 5
local DASH_LEN = 6
local GAP_LEN = 4
local DASH_PERIOD = DASH_LEN + GAP_LEN
local MAX_DASHES = 240
local NICE = {1, 2, 2.5, 5, 10}

CommDebug.PALETTE = {
	{0.25, 0.8, 1},
	{1, 0.5, 0.2},
	{0.5, 0.92, 0.32},
	{1, 0.35, 0.6},
	{0.75, 0.55, 1},
	{0.25, 0.92, 0.78},
	{1, 0.28, 0.28},
	{0.45, 0.6, 1},
	{0.92, 0.68, 0.35},
	{0.58, 0.85, 1},
	{1, 0.72, 0.48},
	{0.7, 0.95, 0.52},
	{1, 0.58, 0.78},
	{0.6, 0.38, 0.92},
	{0.18, 0.74, 0.62},
	{0.88, 0.22, 0.32},
	{0.75, 0.78, 0.84},
	{0.32, 0.45, 0.88},
	{0.85, 0.82, 0.28},
	{0.96, 0.48, 0.42},
}

CommDebug.PALETTE_LIGHT = {}
for i, c in ipairs(CommDebug.PALETTE) do
	CommDebug.PALETTE_LIGHT[i] = {c[1] * 0.68, c[2] * 0.68, c[3] * 0.68}
end

CommDebug.DIRS = {
	{key = "ALL", label = "Combined"},
	{key = "SENT", label = "Sent"},
	{key = "RECV", label = "Recv"},
	{key = "BOTH", label = "Sent + Recv"},
}

CommDebug.TIMEWINDOWS = {
	{sec = 30, label = "30s"},
	{sec = 120, label = "2m"},
	{sec = 300, label = "5m"},
	{sec = 0, label = "All"},
}

CommDebug.COLUMNS = {
	{"sent", "Sent", -284, 56},
	{"received", "Recv", -224, 56},
	{"dupes", "Dupes", -168, 52},
	{"peak", "Peak/s", -108, 56},
	{"bytes", "KB", -56, 48},
	{"empty", "Empty", -8, 46},
}

CommDebug.ROWS = {
	{"mapmu", "Guild map position (MapUtils)"},
	{"mapgh", "Guild map position (GuildHelper)", true},
	{"mapext", "Guild map (compat addons)", true},
	{"friends", "Friend map position (F / OpenMap)"},
	{"community", "Community map position (C)"},
	{"transports", "Boats & zeppelins (T)"},
	{"convergences", "Convergences (MapUtilsCV)"},
	{"instpos", "Instance group position (D4InstPos)", true},
	{"unknown", "Other MapUtils"},
	{"addons", "Other addons", true},
	{"none", "No addon message before", true},
}

CommDebug.ROWLABELS = {}
for _, row in ipairs(CommDebug.ROWS) do
	CommDebug.ROWLABELS[row[1]] = row[2]
end

CommDebug.dir = "BOTH"
CommDebug.unit = "MSG"
CommDebug.timeWindow = 0
CommDebug.showTotal = true
CommDebug.paused = false
CommDebug.graphed = {}
CommDebug.colorCursor = 0
CommDebug.sortKey = nil
CommDebug.sortAsc = false
CommDebug.graphHeight = nil

local function Hex(value, alpha)
	return {
		tonumber(strsub(value, 1, 2), 16) / 255,
		tonumber(strsub(value, 3, 4), 16) / 255,
		tonumber(strsub(value, 5, 6), 16) / 255,
		alpha or 1,
	}
end

local Theme = {}
Theme.WHITE = "Interface\\Buttons\\WHITE8X8"
Theme.MEDIA = "Interface\\AddOns\\MapUtils\\media\\ui\\"
Theme.DEFAULT = "modern"
Theme.TEMPLATES = {"ButtonFrameTemplate", "PortraitFrameTemplate", "BasicFrameTemplateWithInset"}
Theme.FLIPCORNERS = {
	{"TopLeftCorner", "UI-Frame-Metal-CornerBottomLeft", "TOPLEFT", -8, 3, "BottomLeftCorner"},
	{"TopRightCorner", "UI-Frame-Metal-CornerBottomRight", "TOPRIGHT", 4, 3, "BottomRightCorner"},
}
Theme.FLIPEDGE = "_UI-Frame-Metal-EdgeBottom"
Theme.FLIPSHADOW = 5
Theme.BGINSET = 6
Theme.WESTERN = {
	enUS = true,
	enGB = true,
	deDE = true,
	esES = true,
	esMX = true,
	frFR = true,
	itIT = true,
	ptBR = true,
}
Theme.CORNERS = {
	{"TOPLEFT", 0, 0.5, 0, 0.5, 1, -1},
	{"TOPRIGHT", 0.5, 1, 0, 0.5, -1, -1},
	{"BOTTOMLEFT", 0, 0.5, 0.5, 1, 1, 1},
	{"BOTTOMRIGHT", 0.5, 1, 0.5, 1, -1, 1},
}
Theme.DIALOG = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = {left = 11, right = 12, top = 12, bottom = 11},
}
Theme.TOOLTIP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 16,
	insets = {left = 4, right = 4, top = 4, bottom = 4},
}
Theme.DESIGNS = {
	materialdark = {
		font = "Fonts\\ARIALN.TTF",
		colors = {
			window = Hex("141218"),
			border = Hex("49454f"),
			divider = Hex("2b2930"),
			panel = Hex("1d1b20"),
			card = Hex("2b2930"),
			control = Hex("211f26"),
			hover = Hex("36343b"),
			pillActive = Hex("4a4458"),
			rowHover = Hex("e6e0e9", 0.08),
			rowSelected = Hex("4f378b"),
			accent = Hex("d0bcff"),
			text = Hex("e6e0e9"),
			muted = Hex("938f99"),
			thumb = Hex("938f99"),
		},
	},
	materiallight = {
		font = "Fonts\\ARIALN.TTF",
		colors = {
			window = Hex("fef7ff"),
			border = Hex("cac4d0"),
			divider = Hex("ece6f0"),
			panel = Hex("f7f2fa"),
			card = Hex("ece6f0"),
			control = Hex("f3edf7"),
			hover = Hex("e6e0e9"),
			pillActive = Hex("e8def8"),
			rowHover = Hex("1d1b20", 0.08),
			rowSelected = Hex("eaddff"),
			accent = Hex("6750a4"),
			text = Hex("1d1b20"),
			muted = Hex("79747e"),
			thumb = Hex("79747e"),
		},
	},
	modern = {
		font = "Fonts\\ARIALN.TTF",
		colors = {
			window = {0.067, 0.071, 0.082, 0.98},
			border = {0.2, 0.215, 0.25, 1},
			divider = {0.135, 0.145, 0.17, 1},
			panel = {0.094, 0.098, 0.114, 1},
			card = {0.125, 0.13, 0.15, 1},
			control = {0.12, 0.128, 0.15, 1},
			hover = {0.17, 0.18, 0.21, 1},
			pillActive = {0.12, 0.25, 0.33, 1},
			rowHover = {1, 1, 1, 0.06},
			rowSelected = {0.13, 0.3, 0.4, 1},
			accent = {0.36, 0.78, 0.98, 1},
			text = {0.93, 0.94, 0.96, 1},
			muted = {0.56, 0.58, 0.63, 1},
			thumb = {0.42, 0.44, 0.5, 1},
		},
	},
	obsidian = {
		font = "Fonts\\ARIALN.TTF",
		colors = {
			window = {0.071, 0.075, 0.086, 0.98},
			border = {0.16, 0.165, 0.19, 1},
			divider = {0.12, 0.125, 0.145, 1},
			panel = {0.086, 0.09, 0.102, 1},
			card = {0.114, 0.118, 0.137, 1},
			control = {0.098, 0.102, 0.118, 1},
			hover = {0.14, 0.145, 0.165, 1},
			pillActive = {0.17, 0.13, 0.06, 1},
			rowHover = {1, 1, 1, 0.035},
			rowSelected = {0.14, 0.115, 0.07, 1},
			accent = {0.95, 0.71, 0.29, 1},
			text = {0.92, 0.92, 0.94, 1},
			muted = {0.55, 0.56, 0.6, 1},
			thumb = {0.25, 0.26, 0.29, 1},
		},
	},
	forever = {
		native = true,
		colors = {
			window = {1, 1, 1, 1},
			border = {0.75, 0.75, 0.75, 1},
			divider = {0.4, 0.4, 0.4, 0.6},
			panel = {0, 0, 0, 0.8},
			card = {0.08, 0.08, 0.08, 0.9},
			control = {0.08, 0.08, 0.08, 0.9},
			hover = {0.3, 0.3, 0.3, 0.6},
			pillActive = {1, 0.82, 0, 0.18},
			rowHover = {1, 1, 1, 0.08},
			rowSelected = {1, 0.82, 0, 0.16},
			accent = {1, 0.82, 0, 1},
			text = {1, 1, 1, 1},
			muted = {0.62, 0.62, 0.62, 1},
			thumb = {0.55, 0.55, 0.55, 1},
		},
	},
}
Theme.DESIGNS.daylight = {
	daylight = true,
	colors = setmetatable({}, {__index = Theme.DESIGNS.obsidian.colors}),
}
Theme.DAYLIGHTCOLORS = {text = "TEXT", muted = "LABEL", thumb = "LABEL"}
Theme.DAYLIGHTACCENT = {accent = 1, pillActive = 0.18, rowSelected = 0.16}
Theme.DAYLIGHTSHELLS = {window = true, panel = true, card = true}
Theme.elements = {}

local Shape = {}
Shape.__index = Shape
function Shape:SetColor(r, g, b, a)
	for _, part in ipairs(self.parts) do
		part:SetVertexColor(r, g, b, a or 1)
	end
end

function Shape:SetShown(shown)
	for _, part in ipairs(self.parts) do
		part:SetShown(shown)
	end
end

local Backdrop = {}
Backdrop.__index = Backdrop
function Backdrop:SetColor(r, g, b, a)
	if self.isBorder then
		self.frame:SetBackdropBorderColor(r, g, b, a or 1)
	else
		self.frame:SetBackdropColor(r, g, b, a or 1)
	end
end

function Backdrop:SetShown()
end

function Theme:GetDaylightAPI()
	local api = DaylightUI and DaylightUI.API
	if type(api) == "table" and api.major == 1 and api.Accent and api.Colors then return api end

	return nil
end

function Theme:GetDesignKey()
	local value = MapUtils.GetDesign ~= nil and MapUtils:GetDesign() or MapUtils:GetConfig("DESIGN", self.DEFAULT)
	if self.DESIGNS[value] == nil then
		value = self.DEFAULT
	elseif self.DESIGNS[value].daylight and not self:GetDaylightAPI() then
		value = self.DEFAULT
	end

	return value
end

function Theme:GetDesignTable()
	return self.DESIGNS[self:GetDesignKey()] or self.DESIGNS[self.DEFAULT]
end

function Theme:IsNative()
	return self:GetDesignTable().native == true
end

function Theme:IsDaylight()
	return self:GetDesignTable().daylight == true and self:GetDaylightAPI() ~= nil
end

function Theme:GetBuildKind()
	if self:IsNative() then return "native" end

	return self:IsDaylight() and "daylight" or "flat"
end

function Theme:Reset()
	wipe(self.elements)
end

function Theme:HasAtlas(atlas)
	if C_Texture and C_Texture.GetAtlasInfo then return C_Texture.GetAtlasInfo(atlas) ~= nil end
	if GetAtlasInfo then return GetAtlasInfo(atlas) ~= nil end

	return false
end

function Theme:GetAtlas(name)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
	if info == nil or (info.file == nil and info.filename == nil) or not info.width or info.width <= 0 then return nil end

	return info
end

function Theme:GetDaylightColor(key)
	local api = self:GetDaylightAPI()
	if not api then return nil end
	local mix = self.DAYLIGHTACCENT[key]
	if mix then
		local r, g, b = api.Accent()
		if r then
			local base = self.DESIGNS.obsidian.colors.panel

			return base[1] + (r - base[1]) * mix, base[2] + (g - base[2]) * mix, base[3] + (b - base[3]) * mix, 1
		end
	end
	local name = self.DAYLIGHTCOLORS[key]
	local colors = name and api.Colors()
	local color = colors and colors[name]
	if type(color) ~= "table" then return nil end

	return color.r or color[1], color.g or color[2], color.b or color[3], 1
end

function Theme:GetColor(key)
	local design = self:GetDesignTable()
	if design.daylight then
		local r, g, b, a = self:GetDaylightColor(key)
		if r then return r, g, b, a end
	end
	local color = design.colors[key] or self.DESIGNS[self.DEFAULT].colors[key]
	if color == nil then return 1, 1, 1, 1 end

	return color[1], color[2], color[3], color[4]
end

function Theme:GetFont()
	local design = self:GetDesignTable()
	local font = design.font
	local api = design.daylight and self:GetDaylightAPI()
	if api and api.Font then font = api.Font() or font end
	local clientLocale = GetLocale and GetLocale() or "enUS"
	if font and self.WESTERN[clientLocale] then return font end

	return STANDARD_TEXT_FONT
end

function Theme:NoShadow(obj)
	if obj and obj.SetShadowOffset then
		obj:SetShadowOffset(0, 0)
		obj:SetShadowColor(0, 0, 0, 0)
	end

	return obj
end

function Theme:Apply(element)
	local obj = element.obj
	if element.kind == "text" then
		self:NoShadow(obj)
		if element.size then obj:SetFont(self:GetFont(), element.size, element.flags or "") end
		if element.key then obj:SetTextColor(self:GetColor(element.key)) end
	elseif element.kind == "shape" then
		obj:SetColor(self:GetColor(element.key))
	else
		obj:SetVertexColor(self:GetColor(element.key))
	end
end

function Theme:Track(obj, kind, key, size, flags)
	local element = {
		obj = obj,
		kind = kind,
		key = key,
		size = size,
		flags = flags,
	}
	obj.muTheme = element
	tinsert(self.elements, element)
	self:Apply(element)

	return obj
end

function Theme:SetKey(obj, key)
	local element = obj and obj.muTheme
	if element == nil or element.key == key then return end
	element.key = key
	self:Apply(element)
end

function Theme:Fill(texture, key)
	texture:SetTexture(self.WHITE)

	return self:Track(texture, "texture", key)
end

function Theme:Icon(parent, name, size, key, layer)
	local texture = parent:CreateTexture(nil, layer or "ARTWORK")
	texture:SetTexture(self.MEDIA .. name)
	texture:SetSize(size, size)

	return self:Track(texture, "texture", key)
end

function Theme:Text(parent, size, key, flags)
	local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetWordWrap(false)
	text:SetJustifyH("LEFT")

	return self:Track(text, "text", key, size, flags)
end

function Theme:Line(parent, key, layer)
	local texture = parent:CreateTexture(nil, layer or "BORDER")

	return self:Fill(texture, key)
end

function Theme:CreateShape(frame, radius, layer, sublevel, inset)
	inset = inset or 0
	local shape = setmetatable({parts = {}}, Shape)
	local function Part(file)
		local texture = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
		texture:SetTexture(file)
		tinsert(shape.parts, texture)

		return texture
	end

	for _, corner in ipairs(self.CORNERS) do
		local texture = Part(self.MEDIA .. "circle")
		texture:SetSize(radius, radius)
		texture:SetTexCoord(corner[2], corner[3], corner[4], corner[5])
		texture:SetPoint(corner[1], frame, corner[1], corner[6] * inset, corner[7] * inset)
	end

	local center = Part(self.WHITE)
	center:SetPoint("TOPLEFT", frame, "TOPLEFT", inset + radius, -inset)
	center:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset - radius, inset)
	local left = Part(self.WHITE)
	left:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset - radius)
	left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", inset + radius, inset + radius)
	local right = Part(self.WHITE)
	right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset - radius)
	right:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -inset - radius, inset + radius)

	return shape
end

function Theme:Round(frame, key, radius, layer, sublevel, inset)
	return self:Track(self:CreateShape(frame, radius, layer, sublevel, inset), "shape", key)
end

function Theme:InsideFrame(frame)
	if not self:HasAtlas("common-insideframe") then return false end
	local border = frame:CreateTexture(nil, "BORDER", nil, -7)
	border:SetAtlas("common-insideframe")
	border:SetPoint("TOPLEFT", frame, "TOPLEFT", -4, 4)
	border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -4)
	local background = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	background:SetAllPoints(frame)
	if self:HasAtlas("collections-background-tile") then
		background:SetAtlas("collections-background-tile")
		background:SetHorizTile(true)
		background:SetVertTile(true)
	else
		background:SetColorTexture(0.05, 0.04, 0.03, 0.92)
	end

	return true
end

function Theme:NativePanel(frame, fillKey, borderKey)
	if (fillKey == "panel" or fillKey == "card") and self:InsideFrame(frame) then
		local static = {SetColor = function() end, SetShown = function() end}

		return static, static
	end
	if frame.SetBackdrop == nil and BackdropTemplateMixin then
		Mixin(frame, BackdropTemplateMixin)
		frame:HookScript("OnSizeChanged", frame.OnBackdropSizeChanged)
	end
	if frame.SetBackdrop then
		frame:SetBackdrop(fillKey == "window" and self.DIALOG or self.TOOLTIP)
		local fill = self:Track(setmetatable({frame = frame}, Backdrop), "shape", fillKey)
		local border = self:Track(setmetatable({frame = frame, isBorder = true}, Backdrop), "shape", borderKey or "border")

		return fill, border
	end
	local static = {SetColor = function() end, SetShown = function() end}

	return static, static
end

function Theme:DaylightPanel(frame, fillKey)
	local api = self:GetDaylightAPI()
	api.Skin(frame, {window = fillKey == "window"})
	frame:HookScript("OnSizeChanged", function(sel) api.Skin(sel) end)
	local static = {SetColor = function() end, SetShown = function() end}

	return static, static
end

function Theme:Panel(frame, fillKey, borderKey, radius, layer)
	if self:IsNative() then return self:NativePanel(frame, fillKey, borderKey) end
	if self.DAYLIGHTSHELLS[fillKey] and self:IsDaylight() then return self:DaylightPanel(frame, fillKey) end
	local border = borderKey and self:Round(frame, borderKey, radius, layer, 0)
	local fill = self:Round(frame, fillKey, borderKey and radius - 1 or radius, layer, 1, borderKey and 1 or 0)

	return fill, border
end

function Theme:SetFlipped(texture, info, width)
	local crop = min(self.FLIPSHADOW, info.height - 1)
	local right = info.leftTexCoord + (info.rightTexCoord - info.leftTexCoord) * (width or info.width) / info.width
	local bottom = info.bottomTexCoord - (info.bottomTexCoord - info.topTexCoord) * crop / info.height
	texture:SetTexture(info.file or info.filename)
	texture:SetTexCoord(info.leftTexCoord, right, bottom, info.topTexCoord)
	texture:SetSize(width or info.width, info.height - crop)
end

function Theme:FlipTopBorder(frame)
	local slice = frame.NineSlice
	if slice == nil or slice.TopEdge == nil or C_Texture == nil then return end
	local edge = self:GetAtlas(self.FLIPEDGE)
	if edge == nil then return end
	for _, entry in ipairs(self.FLIPCORNERS) do
		if slice[entry[1]] == nil or self:GetAtlas(entry[2]) == nil then return end
	end
	for _, entry in ipairs(self.FLIPCORNERS) do
		local corner = slice[entry[1]]
		local x, y = entry[4], entry[5]
		local source = slice[entry[6]]
		if source and source:GetNumPoints() > 0 then
			local _, _, _, sourceX, sourceY = source:GetPoint(1)
			if sourceX then x = sourceX end
			if sourceY then y = -sourceY end
		end
		local info = self:GetAtlas(entry[2])
		corner:ClearAllPoints()
		corner:SetPoint(entry[3], slice, entry[3], x, y - min(self.FLIPSHADOW, info.height - 1))
		self:SetFlipped(corner, info)
	end

	slice.TopEdge:Hide()
	slice.muEdges = {}
	local function layout()
		local left, right = slice.TopLeftCorner:GetRight(), slice.TopRightCorner:GetLeft()
		if not left or not right then return end
		local scale = slice.TopLeftCorner:GetEffectiveScale() / slice:GetEffectiveScale()
		local total = max(0, (right - left) * scale)
		local count = ceil(total / edge.width)
		for index = 1, count do
			local piece = slice.muEdges[index]
			if piece == nil then
				piece = slice:CreateTexture(nil, "OVERLAY")
				slice.muEdges[index] = piece
			end
			local offset = (index - 1) * edge.width
			piece:ClearAllPoints()
			piece:SetPoint("TOPLEFT", slice.TopLeftCorner, "TOPRIGHT", offset, 0)
			self:SetFlipped(piece, edge, min(edge.width, total - offset))
			piece:Show()
		end
		for index = count + 1, #slice.muEdges do
			slice.muEdges[index]:Hide()
		end
	end
	frame:HookScript("OnSizeChanged", layout)
	frame:HookScript("OnShow", layout)
	C_Timer.After(0, layout)
end

function Theme:CreateStyledFrame(parent)
	if self:IsNative() and DoesTemplateExist then
		for _, template in ipairs(self.TEMPLATES) do
			if DoesTemplateExist(template) then
				local frame = CreateFrame("Frame", nil, parent, template)
				frame.muTemplate = template

				return frame
			end
		end
	end

	return CreateFrame("Frame", nil, parent)
end

function Theme:SetupMainFrame(frame)
	if frame.muTemplate == nil then
		self:Panel(frame, "window", "border", 10)

		return
	end
	if frame.muTemplate == "ButtonFrameTemplate" and ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
	for _, key in ipairs({"Inset", "InsetBg", "PortraitContainer", "portrait", "TitleBg", "TitleContainer", "TitleText", "TopTileStreaks"}) do
		if frame[key] and frame[key].Hide then frame[key]:Hide() end
	end
	self:FlipTopBorder(frame)
	if frame.CloseButton then
		frame.CloseButton:ClearAllPoints()
		local slice = frame.NineSlice
		if slice and slice.muEdges and slice.TopRightCorner then
			frame.CloseButton:SetPoint("TOPRIGHT", slice.TopRightCorner, "TOPRIGHT", -7, self.FLIPSHADOW - 11)
		else
			frame.CloseButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -8)
		end
		frame.CloseButton:SetFrameLevel(max(frame:GetFrameLevel(), frame.NineSlice and frame.NineSlice:GetFrameLevel() or 0) + 10)
	end
	if frame.Bg then
		frame.Bg:ClearAllPoints()
		frame.Bg:SetPoint("TOPLEFT", frame, "TOPLEFT", self.BGINSET, -3)
		frame.Bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	end
end

function Theme:CreateCloseButton(frame, offsetX, offsetY)
	if frame.muTemplate then
		if frame.CloseButton then
			frame.CloseButton:SetScript("OnClick", function() frame:Hide() end)

			return frame.CloseButton
		end
		local native = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
		native:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -8)
		native:SetFrameLevel(frame:GetFrameLevel() + 10)
		native:SetScript("OnClick", function() frame:Hide() end)

		return native
	end
	local api = self:IsDaylight() and self:GetDaylightAPI()
	if api and api.Close then
		local daylight = api.Close(frame, function() frame:Hide() end)
		daylight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", offsetX or -16, offsetY or -12)
		daylight:SetFrameLevel(frame:GetFrameLevel() + 10)

		return daylight
	end
	local close = CreateFrame("Button", nil, frame)
	close:SetSize(31, 31)
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", offsetX or -16, offsetY or -12)
	close:SetFrameLevel(frame:GetFrameLevel() + 10)
	close.bg = self:Panel(close, "control", "border", 7)
	close.icon = self:Icon(close, "close", 10, "muted")
	close.icon:SetPoint("CENTER", close, "CENTER", 0, 0)
	close:SetScript("OnEnter", function(sel)
		Theme:SetKey(sel.bg, "hover")
		Theme:SetKey(sel.icon, "text")
	end)
	close:SetScript("OnLeave", function(sel)
		Theme:SetKey(sel.bg, "control")
		Theme:SetKey(sel.icon, "muted")
	end)
	close:SetScript("OnClick", function() frame:Hide() end)

	return close
end

function Theme:BindScrollDrag(thumb, getScroll, setScroll)
	local function stop(frame)
		frame:SetScript("OnUpdate", nil)
	end
	thumb:SetHitRectInsets(-4, -4, 0, 0)
	thumb:SetScript("OnMouseDown", function(frame, button)
		if button ~= "LeftButton" then return end
		local scale = frame:GetEffectiveScale()
		if not scale or scale <= 0 then return end
		local startY = select(2, GetCursorPosition()) / scale
		local startOffset, range, travel = getScroll()
		if range <= 0 or travel <= 0 then return end
		frame:SetScript("OnUpdate", function()
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stop(frame) end
			local y = select(2, GetCursorPosition()) / scale
			setScroll(min(range, max(0, startOffset + (startY - y) / travel * range)))
		end)
	end)
	thumb:SetScript("OnMouseUp", function(frame, button)
		if button == "LeftButton" then stop(frame) end
	end)
	thumb:SetScript("OnHide", stop)
end

function Theme:Refresh()
	for _, element in ipairs(self.elements) do
		self:Apply(element)
	end
end

local function SetSolidColor(texture, r, g, b, a)
	if texture.SetColorTexture then
		texture:SetColorTexture(r, g, b, a or 1)
	else
		texture:SetTexture(r, g, b, a or 1)
	end
end

local function NiceCeil(value, minimum)
	minimum = (type(minimum) == "number" and minimum > 0) and minimum or 1
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		value = minimum
	end
	value = max(value, minimum)
	local pow = 10 ^ floor(math.log10(value))
	for _, m in ipairs(NICE) do
		if value <= m * pow + 1e-12 then return m * pow end
	end

	return 10 * pow
end

local function IsLightTheme()
	local r, g, b = Theme:GetColor("panel")

	return (0.299 * r + 0.587 * g + 0.114 * b) > 0.55
end

function CommDebug:FormatDuration(seconds)
	seconds = max(0, floor(seconds or 0))
	local mins = floor(seconds / 60)
	local secs = seconds % 60
	if mins >= 60 then
		local hrs = floor(mins / 60)

		return format("%dh %02dm %02ds", hrs, mins % 60, secs)
	end
	if mins > 0 then return format("%dm %02ds", mins, secs) end

	return format("%ds", secs)
end

function CommDebug:FormatClock(t)
	if type(t) ~= "number" then return "" end
	local h = self.history
	local offset = h and h.epochOffset or (time() - GetTime())

	return date and date("%H:%M:%S", floor(offset + t + 0.5)) or format("%.0fs", t)
end

function CommDebug:FormatRate(value, isBytes)
	value = value or 0
	if isBytes then
		if value < 1 then return "0 B/s" end
		if value < 1024 then return format("%.0f B/s", value) end
		if value < 1048576 then return format("%.1f KB/s", value / 1024) end

		return format("%.2f MB/s", value / 1048576)
	end
	if value <= 0.005 then return "0/s" end
	if value < 10 then return format("%.1f/s", value) end

	return format("%.0f/s", value)
end

function CommDebug:EnsureHistory()
	if self.history then return self.history end
	local now = GetTime()
	self.history = {
		head = 0,
		count = 0,
		times = {},
		series = {},
		prev = {},
		lastSampleT = now,
		epochOffset = time() - now,
	}

	return self.history
end

function CommDebug:GetIndex(k)
	local h = self.history
	if not h or h.count == 0 or k < 1 or k > h.count then return nil end

	return ((h.head - h.count + k - 1) % self.HISTORY_SIZE) + 1
end

function CommDebug:GetOrCreateSeries(key)
	local h = self:EnsureHistory()
	local s = h.series[key]
	if not s then
		s = {
			sent = {},
			recv = {},
			both = {},
			txB = {},
			rxB = {},
			allB = {},
		}
		h.series[key] = s
	end

	return s
end

function CommDebug:SyncBaseline()
	local h = self:EnsureHistory()
	local now = GetTime()
	h.lastSampleT = now
	h.epochOffset = time() - now
	for _, row in ipairs(self.ROWS) do
		local key = row[1]
		local s = Comm.stats[key]
		local p = h.prev[key]
		if not p then
			p = {}
			h.prev[key] = p
		end
		p.sent = s and s.sent or 0
		p.recv = s and s.received or 0
		p.txB = s and s.txBytes or 0
		p.rxB = s and s.rxBytes or 0
	end
	if h.count == 0 then
		h.head = 1
		h.count = 1
		h.times[1] = now
		local totalSer = self:GetOrCreateSeries(self.TOTAL_KEY)
		totalSer.sent[1] = 0
		totalSer.recv[1] = 0
		totalSer.both[1] = 0
		totalSer.txB[1] = 0
		totalSer.rxB[1] = 0
		totalSer.allB[1] = 0
	end
end

function CommDebug:ResetHistory()
	local h = self:EnsureHistory()
	h.head = 0
	h.count = 0
	wipe(h.times)
	wipe(h.series)
	wipe(h.prev)
	self:SyncBaseline()
end

function CommDebug:RecordSample(now)
	if self.paused then return false end
	local h = self:EnsureHistory()
	now = now or GetTime()
	local prevT = h.lastSampleT
	if not prevT then
		self:SyncBaseline()

		return false
	end
	local dt = now - prevT
	if dt < 0.05 then return false end
	if dt > 15 then
		self:SyncBaseline()

		return false
	end

	h.lastSampleT = now
	h.head = (h.head % self.HISTORY_SIZE) + 1
	if h.count < self.HISTORY_SIZE then h.count = h.count + 1 end
	local idx = h.head
	h.times[idx] = now

	local totSent, totRecv, totTxB, totRxB = 0, 0, 0, 0
	for _, row in ipairs(self.ROWS) do
		local key = row[1]
		local st = Comm.stats[key]
		local curSent = st and st.sent or 0
		local curRecv = st and st.received or 0
		local curTxB = st and st.txBytes or 0
		local curRxB = st and st.rxBytes or 0
		local p = h.prev[key]
		if not p then
			p = {sent = curSent, recv = curRecv, txB = curTxB, rxB = curRxB}
			h.prev[key] = p
		end
		local dSent = curSent >= p.sent and (curSent - p.sent) or curSent
		local dRecv = curRecv >= p.recv and (curRecv - p.recv) or curRecv
		local dTxB = curTxB >= p.txB and (curTxB - p.txB) or curTxB
		local dRxB = curRxB >= p.rxB and (curRxB - p.rxB) or curRxB
		p.sent, p.recv, p.txB, p.rxB = curSent, curRecv, curTxB, curRxB

		if Comm.IsOwnCategory(key) then
			totSent = totSent + dSent
			totRecv = totRecv + dRecv
			totTxB = totTxB + dTxB
			totRxB = totRxB + dRxB
		end

		local existing = h.series[key]
		if existing or dSent > 0 or dRecv > 0 or self.graphed[key] then
			local ser = existing or self:GetOrCreateSeries(key)
			ser.sent[idx] = dSent / dt
			ser.recv[idx] = dRecv / dt
			ser.both[idx] = (dSent + dRecv) / dt
			ser.txB[idx] = dTxB / dt
			ser.rxB[idx] = dRxB / dt
			ser.allB[idx] = (dTxB + dRxB) / dt
		end
	end

	local totalSer = self:GetOrCreateSeries(self.TOTAL_KEY)
	totalSer.sent[idx] = totSent / dt
	totalSer.recv[idx] = totRecv / dt
	totalSer.both[idx] = (totSent + totRecv) / dt
	totalSer.txB[idx] = totTxB / dt
	totalSer.rxB[idx] = totRxB / dt
	totalSer.allB[idx] = (totTxB + totRxB) / dt

	return true
end

function CommDebug:GetSeriesColor(key)
	local light = IsLightTheme()
	if key == self.TOTAL_KEY then return light and self.TOTAL_COLOR_LIGHT or self.TOTAL_COLOR end
	local idx = self.graphed[key]
	local slot = idx and (((idx - 1) % #self.PALETTE) + 1) or 1

	return light and self.PALETTE_LIGHT[slot] or self.PALETTE[slot]
end

function CommDebug:CountGraphed()
	local count = 0
	for _ in pairs(self.graphed) do count = count + 1 end

	return count
end

function CommDebug:AllocColorIndex()
	local used = {}
	for _, idx in pairs(self.graphed) do used[idx] = true end
	for idx = 1, #self.PALETTE do
		if not used[idx] then return idx end
	end
	self.colorCursor = (self.colorCursor % #self.PALETTE) + 1

	return self.colorCursor
end

function CommDebug:ToggleGraphRow(key)
	if key == self.TOTAL_KEY or key == "total" then
		self.showTotal = not self.showTotal
	elseif self.graphed[key] then
		self.graphed[key] = nil
	else
		self.graphed[key] = self:AllocColorIndex()
	end
	self:UpdateControls()
	self:Update()
	self:RenderGraph()
end

function CommDebug:ClearGraphed()
	wipe(self.graphed)
	self:UpdateControls()
	self:Update()
	self:RenderGraph()
end

function CommDebug:GetSortValue(line, key)
	if key == "name" then return strlower(self.ROWLABELS[line.key] or line.key) end
	local s = Comm.stats[line.key]
	if not s then return 0 end
	if key == "sent" then return s.sent or 0 end
	if key == "received" then return s.received or 0 end
	if key == "dupes" then return s.dupes or 0 end
	if key == "peak" then return s.peak or 0 end
	if key == "bytes" then return (s.txBytes or 0) + (s.rxBytes or 0) end
	if key == "empty" then return s.empty or 0 end

	return 0
end

function CommDebug:UpdateSortHeaders()
	if not self.headerBtns then return end
	for key, btn in pairs(self.headerBtns) do
		local active = self.sortKey == key
		local over = btn:IsMouseOver()
		Theme:SetKey(btn.text, active and "accent" or (over and "text" or "muted"))
		if active then
			btn.arrow:SetTexture(Theme.MEDIA .. (self.sortAsc and "arrowup" or "arrowdown"))
			Theme:SetKey(btn.arrow, "accent")
			btn.arrow:Show()
		else
			btn.arrow:Hide()
		end
	end
end

function CommDebug:ToggleSort(key)
	local defaultAsc = key == "name"
	if self.sortKey ~= key then
		self.sortKey = key
		self.sortAsc = defaultAsc
	elseif self.sortAsc == defaultAsc then
		self.sortAsc = not self.sortAsc
	else
		self.sortKey = nil
		self.sortAsc = false
	end
	self:UpdateSortHeaders()
	if self.scroll then
		self.scroll:SetVerticalScroll(0)
		if self.thumb then self:UpdateThumb(self.scroll, self.thumb) end
	end
	self:Update()
end

local sortCurKey = nil
local sortCurAsc = false

local function CompareSortLines(a, b)
	local va = CommDebug:GetSortValue(a, sortCurKey)
	local vb = CommDebug:GetSortValue(b, sortCurKey)
	if va ~= vb then
		if sortCurAsc then return va < vb end

		return va > vb
	end

	return (a.defaultIndex or 0) < (b.defaultIndex or 0)
end

function CommDebug:SortRows()
	if not self.lines or not self.scrollBody then return end
	local body = self.scrollBody
	local key = self.sortKey
	if not key then
		for index, line in ipairs(self.lines) do
			if line.displayIndex ~= index then
				line.displayIndex = index
				local y = -(index - 1) * self.ROWHEIGHT
				line.frame:ClearAllPoints()
				line.frame:SetPoint("TOPLEFT", body, "TOPLEFT", 0, y)
				line.frame:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, y)
			end
		end
		local ordered = self.sortedLines or {}
		self.sortedLines = ordered
		for i, line in ipairs(self.lines) do ordered[i] = line end
		for i = #self.lines + 1, #ordered do ordered[i] = nil end

		return
	end
	local ordered = self.sortedLines or {}
	self.sortedLines = ordered
	for i, line in ipairs(self.lines) do ordered[i] = line end
	for i = #self.lines + 1, #ordered do ordered[i] = nil end
	sortCurKey = key
	sortCurAsc = self.sortAsc
	table.sort(ordered, CompareSortLines)
	for index, line in ipairs(ordered) do
		if line.displayIndex ~= index then
			line.displayIndex = index
			local y = -(index - 1) * self.ROWHEIGHT
			line.frame:ClearAllPoints()
			line.frame:SetPoint("TOPLEFT", body, "TOPLEFT", 0, y)
			line.frame:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, y)
		end
	end
end

function CommDebug:SortedSubs(stats)
	local list = {}
	for subKey, sub in pairs(stats and stats.subs or {}) do
		local total = (sub.sent or 0) + (sub.received or 0)
		if total > 0 then
			tinsert(list, {
				key = subKey,
				sent = sub.sent or 0,
				received = sub.received or 0,
				dupes = sub.dupes or 0,
				bytes = (sub.txBytes or 0) + (sub.rxBytes or 0),
				total = total,
			})
		end
	end
	table.sort(list, function(a, b)
		if a.total ~= b.total then return a.total > b.total end

		return a.key < b.key
	end)

	return list
end

function CommDebug:SortedSenders(senderMap)
	local list = {}
	for senderKey, count in pairs(senderMap or {}) do
		tinsert(list, {key = senderKey, count = count})
	end
	table.sort(list, function(a, b)
		if a.count ~= b.count then return a.count > b.count end

		return a.key < b.key
	end)

	return list
end

function CommDebug:ShowRowTooltip(line, anchor)
	if not GameTooltip then return end
	local stats = Comm.stats[line.key]
	GameTooltip:SetOwner(anchor, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.ROWLABELS[line.key] or line.key, 1, 0.82, 0)
	if not stats then
		GameTooltip:AddLine("No traffic recorded yet.", 0.7, 0.7, 0.7)
		GameTooltip:AddLine("Click row to toggle graph line.", 0.55, 0.55, 0.55)
		GameTooltip:Show()

		return
	end

	local rx = stats.received or 0
	local dupes = stats.dupes or 0
	local dupePct = rx > 0 and floor(dupes * 100 / rx + 0.5) or 0
	GameTooltip:AddDoubleLine("Sent / Recv:", format("%d / %d", stats.sent or 0, rx), 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine("Traffic (Sent / Recv):", format("%s / %s", Comm.FormatBytes(stats.txBytes), Comm.FormatBytes(stats.rxBytes)), 0.8, 0.8, 0.8, 1, 1, 1)
	if dupes > 0 then
		GameTooltip:AddDoubleLine("Duplicates (Recv):", format("%d (%d%%)", dupes, dupePct), 0.8, 0.8, 0.8, 1, 0.55, 0.2)
	end
	GameTooltip:AddDoubleLine("Peak rate (msg/s):", format("%d/s", stats.peak or 0), 0.8, 0.8, 0.8, 1, 1, 1)

	local chParts = {}
	for ch, cnt in pairs(stats.channels or {}) do
		tinsert(chParts, format("%s:%d", ch, cnt))
	end
	table.sort(chParts)
	if #chParts > 0 then
		GameTooltip:AddDoubleLine("Channels:", table.concat(chParts, ", "), 0.8, 0.8, 0.8, 0.9, 0.9, 0.9)
	end

	local subs = self:SortedSubs(stats)
	if #subs > 0 then
		GameTooltip:AddLine(" ")
		local title = (line.key == "addons" or line.key == "mapext") and "Top prefixes:" or "Sub-types:"
		GameTooltip:AddLine(title, 1, 0.82, 0)
		for index = 1, min(#subs, 10) do
			local s = subs[index]
			local extra = s.dupes > 0 and format(" (%d dup)", s.dupes) or ""
			GameTooltip:AddDoubleLine(
				"  " .. s.key,
				format("Sent:%d Recv:%d%s  %s", s.sent, s.received, extra, Comm.FormatBytes(s.bytes)),
				0.9, 0.9, 0.9, 1, 1, 1
			)
		end
	end

	if line.key ~= "addons" and line.key ~= "none" then
		local senders = self:SortedSenders(stats.senders)
		if #senders > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(format("Senders: %d unique (top 5):", #senders), 1, 0.82, 0)
			for index = 1, min(#senders, 5) do
				local s = senders[index]
				GameTooltip:AddDoubleLine("  " .. s.key, tostring(s.count), 0.9, 0.9, 0.9, 1, 1, 1)
			end
		end
	end

	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(self.graphed[line.key] and "Click row to remove from graph." or "Click row to show on graph.", 0.55, 0.55, 0.55)
	GameTooltip:Show()
end

function CommDebug:GetOwnerStatusText()
	local owner = MapUtils.GetGuildMapOwner ~= nil and MapUtils:GetGuildMapOwner() or "MapUtils"
	local chNum = Comm.GetChannelNumber ~= nil and Comm.GetChannelNumber() or nil
	local chText = not Comm.IsEnabled() and "disabled" or (chNum and format("#%d", chNum) or "not joined")

	return format("Guild Map owner: %s   |   Channel %s: %s", tostring(owner or "-"), tostring(Comm.channel), chText)
end

function CommDebug:BuildReport()
	local lines = {}
	local now = GetTime()
	local elapsed = max(1, now - (Comm.statsStarted or now))
	local ownVer = MapUtils.GetAddonVersion and MapUtils:GetAddonVersion() or "?"
	local guildName = GetGuildInfo and GetGuildInfo("player") or nil
	if Comm.IsSecret(guildName) or type(guildName) ~= "string" or guildName == "" then guildName = "-" end
	local wowVer = GetBuildInfo and select(1, GetBuildInfo()) or "?"
	local isForever = MapUtils.IsForever and MapUtils:IsForever() and "Forever" or "Standard"
	local t = Comm.traffic

	local muSent, muRecv, muDupes, muTxB, muRxB, muEmpty = 0, 0, 0, 0, 0, 0
	local catList = {}
	for _, row in ipairs(self.ROWS) do
		local key = row[1]
		local s = Comm.stats[key]
		if s then
			local total = (s.sent or 0) + (s.received or 0)
			if total > 0 or (s.empty or 0) > 0 then
				tinsert(catList, {key = key, label = row[2], stats = s, total = total})
			end
			if Comm.IsOwnCategory(key) then
				muSent = muSent + (s.sent or 0)
				muRecv = muRecv + (s.received or 0)
				muDupes = muDupes + (s.dupes or 0)
				muTxB = muTxB + (s.txBytes or 0)
				muRxB = muRxB + (s.rxBytes or 0)
				muEmpty = muEmpty + (s.empty or 0)
			end
		end
	end

	table.sort(catList, function(a, b)
		if a.total ~= b.total then return a.total > b.total end

		return a.key < b.key
	end)

	local muTotal = muSent + muRecv
	local muDupePct = muRecv > 0 and floor(muDupes * 100 / muRecv + 0.5) or 0
	tinsert(lines, format("MapUtils Addon Messages Report (v%s, WoW %s %s)", tostring(ownVer), tostring(wowVer), isForever))
	tinsert(lines, format(
		"Guild: %s | Running: %s (since %s) | Queue: %d",
		tostring(guildName), self:FormatDuration(elapsed), tostring(Comm.statsClock or ""), Comm.GetQueueCount()
	))
	tinsert(lines, self:GetOwnerStatusText())
	tinsert(lines, format(
		"MapUtils Total: Sent=%d (%s) Recv=%d (%s) Dupes=%d (%d%%) Avg=%.2f msg/s Peak=%d msg/s (%s %s) Empty=%d",
		muSent, Comm.FormatBytes(muTxB), muRecv, Comm.FormatBytes(muRxB), muDupes, muDupePct,
		muTotal / elapsed, t.muPeak or 0, t.muPeakCat or "-", t.muPeakClock or "-", muEmpty
	))

	local mutedList = {}
	for key, val in pairs(Comm.muted) do
		if val then tinsert(mutedList, key) end
	end
	if #mutedList > 0 then
		table.sort(mutedList)
		tinsert(lines, "Muted categories: " .. table.concat(mutedList, ", "))
	end

	tinsert(lines, "")
	tinsert(lines, "=== Categories ===")
	for _, item in ipairs(catList) do
		local s = item.stats
		local rx = s.received or 0
		local dup = s.dupes or 0
		local pct = rx > 0 and floor(dup * 100 / rx + 0.5) or 0
		local senders = self:SortedSenders(s.senders)
		local senderStr = #senders > 0 and format(" | senders=%d", #senders) or ""
		tinsert(lines, format(
			"- %s: Sent=%d Recv=%d Dup=%d(%d%%) Peak=%d/s Size=%s Empty=%d%s",
			item.key, s.sent or 0, rx, dup, pct, s.peak or 0,
			Comm.FormatBytes((s.txBytes or 0) + (s.rxBytes or 0)), s.empty or 0, senderStr
		))
	end

	tinsert(lines, "")
	tinsert(lines, "=== Sub-types (MapUtils) ===")
	local shownSubs = 0
	for _, item in ipairs(catList) do
		if Comm.IsOwnCategory(item.key) and item.total > 0 then
			local subs = self:SortedSubs(item.stats)
			if #subs > 0 then
				local parts = {}
				for index = 1, min(#subs, 10) do
					local sub = subs[index]
					local dStr = sub.dupes > 0 and format("/%ddup", sub.dupes) or ""
					tinsert(parts, format("%s=%d sent/%d recv%s(%s)", sub.key, sub.sent, sub.received, dStr, Comm.FormatBytes(sub.bytes)))
				end
				tinsert(lines, format("- %s: %s", item.key, table.concat(parts, ", ")))
				shownSubs = shownSubs + 1
			end
		end
	end
	if shownSubs == 0 then tinsert(lines, "(none)") end

	tinsert(lines, "")
	tinsert(lines, "=== Top senders (top 3 categories) ===")
	local shownSenders = 0
	for _, item in ipairs(catList) do
		if shownSenders >= 3 then break end
		if item.key ~= "addons" and item.key ~= "none" and (item.stats.received or 0) > 0 then
			local senders = self:SortedSenders(item.stats.senders)
			if #senders > 0 then
				local parts = {}
				for index = 1, min(#senders, 8) do
					local sn = senders[index]
					tinsert(parts, format("%s=%d", sn.key, sn.count))
				end
				tinsert(lines, format("- %s: %s", item.key, table.concat(parts, ", ")))
				shownSenders = shownSenders + 1
			end
		end
	end
	if shownSenders == 0 then tinsert(lines, "(none)") end

	tinsert(lines, "")
	tinsert(lines, "=== Bursts (>=10 MU msg/s) ===")
	if #t.bursts == 0 then
		tinsert(lines, "(none)")
	else
		for _, b in ipairs(t.bursts) do
			local dur = max(1, floor((b.endT or b.startT) - b.startT + 0.5))
			local bcats = {}
			for k, v in pairs(b.cats) do tinsert(bcats, {k = k, v = v}) end
			table.sort(bcats, function(a, c) return a.v > c.v end)
			local catParts = {}
			for index = 1, min(#bcats, 4) do
				tinsert(catParts, format("%s=%d", bcats[index].k, bcats[index].v))
			end
			local trigStr = "(no query <20s)"
			if b.trigger then
				local dirLabel = b.trigger.dir == "TX" and "SENT" or "RECV"
				trigStr = format("%s %s %s by %s [%s]", b.trigger.clock, dirLabel, b.trigger.sub, b.trigger.sender, b.trigger.payload)
			end
			tinsert(lines, format(
				"- %s..%s (%ds): peak=%d/s msgs=%d | %s | senders=%d | trigger: %s",
				b.startClock, b.endClock, dur, b.peakRate, b.totalMsgs,
				table.concat(catParts, ","), b.senderCount or 0, trigStr
			))
		end
	end

	tinsert(lines, "")
	tinsert(lines, "=== Recent queries (last 15) ===")
	if #t.queries == 0 then
		tinsert(lines, "(none)")
	else
		local startIdx = max(1, #t.queries - 14)
		for index = startIdx, #t.queries do
			local q = t.queries[index]
			local dirLabel = q.dir == "TX" and "SENT" or "RECV"
			tinsert(lines, format("- %s %s %s by %s: %s", q.clock, dirLabel, q.sub, q.sender, q.payload))
		end
	end

	local extStats = Comm.stats.mapext
	if extStats and ((extStats.sent or 0) + (extStats.received or 0)) > 0 then
		tinsert(lines, "")
		tinsert(lines, "=== Compat guild map prefixes ===")
		local subs = self:SortedSubs(extStats)
		local parts = {}
		for index = 1, min(#subs, 10) do
			local sub = subs[index]
			tinsert(parts, format("%s=%d sent/%d recv(%s)", sub.key, sub.sent, sub.received, Comm.FormatBytes(sub.bytes)))
		end
		tinsert(lines, table.concat(parts, ", "))
	end

	local addonStats = Comm.stats.addons
	if addonStats and ((addonStats.sent or 0) + (addonStats.received or 0)) > 0 then
		tinsert(lines, "")
		tinsert(lines, "=== Top other addon prefixes ===")
		local subs = self:SortedSubs(addonStats)
		local parts = {}
		for index = 1, min(#subs, 10) do
			local sub = subs[index]
			tinsert(parts, format("%s=%d sent/%d recv(%s)", sub.key, sub.sent, sub.received, Comm.FormatBytes(sub.bytes)))
		end
		tinsert(lines, table.concat(parts, ", "))
	end

	return table.concat(lines, "\n")
end

function CommDebug:StylePill(pill)
	if pill.native then
		if pill.disabled then
			pill:Disable()
			pill:SetAlpha(0.45)
		else
			pill:Enable()
			pill:SetAlpha(1)
		end
		if pill.active then
			pill:LockHighlight()
		else
			pill:UnlockHighlight()
		end

		return
	end
	if pill.disabled then
		pill:SetAlpha(0.45)
		Theme:SetKey(pill.fill, "control")
		Theme:SetKey(pill.border, "border")
		Theme:SetKey(pill.text, "muted")

		return
	end
	pill:SetAlpha(1)
	local active = pill.active == true
	local over = pill:IsMouseOver()
	Theme:SetKey(pill.fill, active and "pillActive" or (over and "hover" or "control"))
	Theme:SetKey(pill.border, active and "accent" or "border")
	Theme:SetKey(pill.text, active and "accent" or "text")
end

function CommDebug:SetPillText(pill, label, minWidth, pad)
	pill.text:SetText(label or "")
	local width = max(minWidth or 44, floor((pill.text:GetStringWidth() or 0) + (pad or 18)))
	pill:SetWidth(width)
end

function CommDebug:SetPillState(pill, active, disabled)
	if not pill then return end
	pill.active = active == true
	pill.disabled = disabled == true
	self:StylePill(pill)
end

function CommDebug:CreatePill(parent, label, onClick, minWidth, height)
	height = height or 22
	if Theme:IsNative() then
		local native = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
		native:SetHeight(height)
		native:SetText(" ")
		native.text = native:GetFontString()
		native.native = true
		self:SetPillText(native, label, minWidth or 44, 22)
		native:SetScript("OnClick", function(sel)
			if not sel.disabled and onClick then onClick(sel) end
		end)

		return native
	end

	local pill = CreateFrame("Button", nil, parent)
	pill:SetHeight(height)
	pill.fill, pill.border = Theme:Panel(pill, "control", "border", 7)
	pill.text = Theme:Text(pill, 11.5, "text")
	pill.text:SetPoint("CENTER", pill, "CENTER", 0, 0)
	self:SetPillText(pill, label, minWidth or 44, 18)
	pill:SetScript("OnEnter", function(sel) CommDebug:StylePill(sel) end)
	pill:SetScript("OnLeave", function(sel) CommDebug:StylePill(sel) end)
	pill:SetScript("OnClick", function(sel)
		if not sel.disabled and onClick then onClick(sel) end
	end)

	return pill
end

function CommDebug:CreateCheck(parent, compact)
	if Theme:IsNative() then
		local native = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
		native:SetSize(compact and 20 or 22, compact and 20 or 22)

		return native
	end

	local size = compact and 16 or 18
	local inset = 4
	local check = CreateFrame("Button", nil, parent)
	check:SetSize(size, size)
	check.fill, check.border = Theme:Panel(check, "control", "border", 4)
	check.mark = CreateFrame("Frame", nil, check)
	check.mark:SetPoint("TOPLEFT", check, "TOPLEFT", inset, -inset)
	check.mark:SetPoint("BOTTOMRIGHT", check, "BOTTOMRIGHT", -inset, inset)
	Theme:Round(check.mark, "accent", 2)
	check.SetChecked = function(sel, value)
		sel.checked = value == true
		sel.mark:SetShown(sel.checked)
		Theme:SetKey(sel.border, sel.checked and "accent" or "border")
	end
	check.GetChecked = function(sel) return sel.checked == true end
	check:SetChecked(false)

	return check
end

function CommDebug:UpdateThumb(scroll, thumb)
	local range = scroll:GetVerticalScrollRange()
	if range <= 0 then
		thumb:Hide()

		return
	end
	local offset = scroll:GetVerticalScroll()
	local track = max(1, scroll:GetHeight() - 12)
	local height = min(track, max(24, track * scroll:GetHeight() / (scroll:GetHeight() + range)))
	thumb:SetHeight(height)
	thumb:ClearAllPoints()
	thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 8, -6 - (track - height) * offset / range)
	thumb:Show()
end

local GraphMixin = {}

function GraphMixin:AcquireLine()
	local pool = self.lines
	pool.used = pool.used + 1
	local line = pool[pool.used]
	if not line then
		line = self.plot:CreateLine(nil, "ARTWORK")
		pool[pool.used] = line
	end
	line:Show()

	return line
end

function GraphMixin:ReleaseLines()
	local pool = self.lines
	for i = 1, pool.used do
		pool[i]:Hide()
	end
	pool.used = 0
end

function GraphMixin:TimeToX(t)
	if self.tMax == self.tMin then return 0 end

	return (t - self.tMin) / (self.tMax - self.tMin) * self.plotWidth
end

function GraphMixin:XToTime(x)
	return self.tMin + x / max(1, self.plotWidth) * (self.tMax - self.tMin)
end

function GraphMixin:ValueToY(v)
	return min(1, v / max(1e-9, self.yMax)) * self.plotHeight
end

function GraphMixin:LayoutAxes()
	local rightInset = LEGEND_WIDTH + GRAPH_RIGHT * 2
	local h = max(1, self:GetHeight() - GRAPH_TOP - GRAPH_BOTTOM)
	local w = max(1, self:GetWidth() - GRAPH_LEFT - rightInset)
	if self.layoutInit ~= true then
		self.layoutInit = true
		self.rightInset = rightInset
		self.plot:ClearAllPoints()
		self.plot:SetPoint("TOPLEFT", self, "TOPLEFT", GRAPH_LEFT, -GRAPH_TOP)
		self.plot:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -rightInset, GRAPH_BOTTOM)
	end
	if self.layoutHeight ~= h then
		self.layoutHeight = h
		for i = 0, GRIDLINES do
			local y = h * i / GRIDLINES
			self.ylabels[i].grid:ClearAllPoints()
			self.ylabels[i].grid:SetPoint("BOTTOMLEFT", self.plot, "BOTTOMLEFT", 0, y)
			self.ylabels[i].grid:SetPoint("BOTTOMRIGHT", self.plot, "BOTTOMRIGHT", 0, y)
			self.ylabels[i]:ClearAllPoints()
			self.ylabels[i]:SetPoint("RIGHT", self.plot, "BOTTOMLEFT", -5, y)
		end
	end
	if self.layoutWidth ~= w then
		self.layoutWidth = w
		for i = 1, XLABELS do
			local label = self.xlabels[i]
			label:ClearAllPoints()
			local x = w * (i - 1) / (XLABELS - 1)
			if i == 1 then
				label:SetPoint("TOPLEFT", self.plot, "BOTTOMLEFT", x, -2)
			elseif i == XLABELS then
				label:SetPoint("TOPRIGHT", self.plot, "BOTTOMLEFT", x, -2)
			else
				label:SetPoint("TOP", self.plot, "BOTTOMLEFT", x, -2)
			end
		end
	end
end

function GraphMixin:GetLegendEntry(index)
	local entry = self.legend[index]
	if entry then return entry end
	entry = CreateFrame("Button", nil, self)
	entry:SetSize(LEGEND_WIDTH, LEGEND_LINE)
	entry:SetPoint("TOPRIGHT", self, "TOPRIGHT", -GRAPH_RIGHT, -4 - (index - 1) * LEGEND_LINE)
	entry.hl = entry:CreateTexture(nil, "HIGHLIGHT")
	entry.hl:SetAllPoints(entry)
	Theme:Fill(entry.hl, "rowHover")
	entry.swatch = entry:CreateTexture(nil, "OVERLAY")
	entry.swatch:SetSize(LEGEND_SWATCH, LEGEND_SWATCH)
	entry.swatch:SetPoint("LEFT", entry, "LEFT", 2, 0)
	entry.text = Theme:Text(entry, 11, "text")
	entry.text:SetPoint("LEFT", entry.swatch, "RIGHT", 5, 0)
	entry.text:SetPoint("RIGHT", entry, "RIGHT", -2, 0)
	entry.text:SetJustifyH("LEFT")
	entry.text:SetWordWrap(false)
	entry:SetScript("OnClick", function(sel)
		if sel.key then CommDebug:ToggleGraphRow(sel.key) end
	end)
	entry:SetScript("OnEnter", function(sel)
		if not sel.key or not GameTooltip then return end
		GameTooltip:SetOwner(sel, "ANCHOR_LEFT")
		GameTooltip:AddLine(sel.label, sel.r, sel.g, sel.b)
		GameTooltip:AddLine("Click to toggle line", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	entry:SetScript("OnLeave", function()
		if GameTooltip then GameTooltip:Hide() end
	end)
	self.legend[index] = entry

	return entry
end

function GraphMixin:SetLegend(items, hint)
	self.legendItems = items
	self.legendHintText = hint
	local slots = max(1, floor((self:GetHeight() - 8) / LEGEND_LINE))
	local count = #items
	local shown = count > slots and (slots - 1) or count
	for i = 1, shown do
		local entry = self:GetLegendEntry(i)
		local item = items[i]
		local alpha = item.off and 0.38 or 1
		entry.key = item.key
		entry.label = item.label
		entry.r, entry.g, entry.b = item.color[1], item.color[2], item.color[3]
		SetSolidColor(entry.swatch, item.color[1], item.color[2], item.color[3], alpha)
		entry.swatch:Show()
		entry.text:SetText(item.label)
		entry.text:SetTextColor(item.color[1], item.color[2], item.color[3], alpha)
		entry:Show()
	end

	local used = shown
	if count > shown then
		used = used + 1
		local entry = self:GetLegendEntry(used)
		entry.key = nil
		entry.swatch:Hide()
		entry.text:SetText("+" .. (count - shown))
		entry.text:SetTextColor(Theme:GetColor("muted"))
		entry:Show()
	end

	for i = used + 1, #self.legend do
		self.legend[i].key = nil
		self.legend[i]:Hide()
	end

	self.legendHint:ClearAllPoints()
	self.legendHint:SetPoint("TOPRIGHT", self, "TOPRIGHT", -GRAPH_RIGHT, -8 - used * LEGEND_LINE)
	self.legendHint:SetText(hint or "")
end

function GraphMixin:DrawSegment(x1, y1, x2, y2, thickness, color, alpha)
	local line = self:AcquireLine()
	line:SetThickness(thickness)
	SetSolidColor(line, color[1], color[2], color[3], alpha)
	line:SetStartPoint("BOTTOMLEFT", self.plot, x1, y1)
	line:SetEndPoint("BOTTOMLEFT", self.plot, x2, y2)
end

function GraphMixin:DrawDashedSegment(px, py, x, y, thickness, color, alpha, dashPhase, dashCount)
	local dx = x - px
	local dy = y - py
	local dist = math.sqrt(dx * dx + dy * dy)
	if dist <= 0.01 then return dashPhase, dashCount end
	local pos = 0
	while pos < dist do
		local inPeriod = (dashPhase + pos) % DASH_PERIOD
		if inPeriod < DASH_LEN then
			local segEnd = min(dist, pos + (DASH_LEN - inPeriod))
			if segEnd - pos >= 0.4 then
				local t1 = pos / dist
				local t2 = segEnd / dist
				self:DrawSegment(px + dx * t1, py + dy * t1, px + dx * t2, py + dy * t2, thickness, color, alpha)
				dashCount = dashCount + 1
				if dashCount >= MAX_DASHES then
					if segEnd < dist then
						self:DrawSegment(px + dx * t2, py + dy * t2, x, y, thickness, color, alpha * 0.65)
					end
					break
				end
			end
			pos = segEnd
		else
			pos = min(dist, pos + (DASH_PERIOD - inPeriod))
		end
	end

	return (dashPhase + dist) % DASH_PERIOD, dashCount
end

function GraphMixin:DrawSeries(series, startK, n)
	local h = CommDebug.history
	local spanCount = n - startK + 1
	local buckets = max(2, floor(self.plotWidth / 2))
	local step = max(1, spanCount / buckets)
	local px, py = nil, nil
	local dashed = series.dashed == true
	local thickness = series.thickness or 1.6
	local color = series.color
	local alpha = series.alpha or 1
	local dashPhase = 0
	local dashCount = 0
	local k = startK
	while k <= n do
		local last = min(n, floor(k + step - 1))
		local best = nil
		local bestT = nil
		for j = k, last do
			local idx = CommDebug:GetIndex(j)
			local v = (series.values and idx) and (series.values[idx] or 0) or 0
			if best == nil or v > best then
				best = v
				bestT = idx and h.times[idx] or nil
			end
		end

		if bestT ~= nil then
			local x = self:TimeToX(bestT)
			local y = self:ValueToY(best)
			if px then
				if not dashed or dashCount >= MAX_DASHES then
					self:DrawSegment(px, py, x, y, thickness, color, dashed and (alpha * 0.65) or alpha)
				else
					dashPhase, dashCount = self:DrawDashedSegment(px, py, x, y, thickness, color, alpha, dashPhase, dashCount)
				end
			end
			px, py = x, y
		end
		k = last + 1
	end
end

function GraphMixin:FindSample(t)
	local lo, hi = self.startK or 1, self.n
	local times = CommDebug.history.times
	while hi - lo > 1 do
		local mid = floor((lo + hi) / 2)
		if times[CommDebug:GetIndex(mid)] < t then
			lo = mid
		else
			hi = mid
		end
	end
	local tLo = times[CommDebug:GetIndex(lo)]
	local tHi = times[CommDebug:GetIndex(hi)]
	if abs(tHi - t) < abs(t - tLo) then return hi end

	return lo
end

function GraphMixin:UpdateHover(force)
	if not GameTooltip then return end
	if self.n == nil or self.n < 2 or self.empty:IsShown() or not self.series or #self.series == 0 then
		self.cursor:Hide()
		GameTooltip:Hide()

		return
	end
	local scale = self.plot:GetEffectiveScale()
	local left = self.plot:GetLeft()
	if scale == nil or scale <= 0 or left == nil then return end
	local cx = GetCursorPosition() / scale - left
	cx = max(0, min(self.plotWidth, cx))
	if not force and self.lastCursor == cx then return end
	self.lastCursor = cx

	local k = self:FindSample(self:XToTime(cx))
	local idx = CommDebug:GetIndex(k)
	if idx == nil then return end
	local t = CommDebug.history.times[idx]
	if t == nil then return end

	local x = self:TimeToX(t)
	self.cursor:ClearAllPoints()
	self.cursor:SetPoint("TOPLEFT", self.plot, "TOPLEFT", x, 0)
	self.cursor:SetPoint("BOTTOMLEFT", self.plot, "BOTTOMLEFT", x, 0)
	self.cursor:Show()

	GameTooltip:SetOwner(self.plot, "ANCHOR_CURSOR")
	GameTooltip:AddLine(CommDebug:FormatClock(t), 1, 1, 1)
	local order = self.tooltipOrder or {}
	self.tooltipOrder = order
	wipe(order)
	for _, s in ipairs(self.series) do
		if not s.skipTooltip then tinsert(order, s) end
	end
	table.sort(order, function(a, b)
		local va = a.sortValues and (a.sortValues[idx] or 0) or (a.values and a.values[idx] or 0)
		local vb = b.sortValues and (b.sortValues[idx] or 0) or (b.values and b.values[idx] or 0)

		return va > vb
	end)

	local isBytes = self.isBytes == true
	for _, s in ipairs(order) do
		local val
		if s.splitNet and s.txValues and s.rxValues then
			val = format(
				"Sent: %s   Recv: %s",
				CommDebug:FormatRate(s.txValues[idx] or 0, isBytes),
				CommDebug:FormatRate(s.rxValues[idx] or 0, isBytes)
			)
		else
			local primary = CommDebug:FormatRate(s.values and s.values[idx] or 0, isBytes)
			if s.txValues and s.rxValues then
				val = format(
					"%s  |cff999999(Sent: %s, Recv: %s)|r",
					primary,
					CommDebug:FormatRate(s.txValues[idx] or 0, isBytes),
					CommDebug:FormatRate(s.rxValues[idx] or 0, isBytes)
				)
			else
				val = primary
			end
		end
		GameTooltip:AddDoubleLine(s.label, val, s.color[1], s.color[2], s.color[3], 1, 1, 1)
	end
	GameTooltip:Show()
end

function GraphMixin:Render(series, isBytes, timeWindow)
	self.series = series
	self.isBytes = isBytes == true
	self:LayoutAxes()
	self:ReleaseLines()
	self.plotWidth = self:GetWidth() - GRAPH_LEFT - self.rightInset
	self.plotHeight = self:GetHeight() - GRAPH_TOP - GRAPH_BOTTOM

	local h = CommDebug.history
	local n = h and h.count or 0
	self.n = n
	if n < 2 or self.plotWidth < 10 or self.plotHeight < 10 then
		self.empty:SetText("Collecting data...")
		self.empty:Show()
		for i = 0, GRIDLINES do self.ylabels[i]:SetText("") end
		for i = 1, XLABELS do self.xlabels[i]:SetText("") end

		return
	end
	if #series == 0 then
		self.empty:SetText("Click a row below or enable Total")
		self.empty:Show()
		for i = 0, GRIDLINES do self.ylabels[i]:SetText("") end
		for i = 1, XLABELS do self.xlabels[i]:SetText("") end

		return
	end

	self.empty:Hide()
	local newestT = h.times[CommDebug:GetIndex(n)]
	local startK = 1
	if timeWindow and timeWindow > 0 then
		local cutoff = newestT - timeWindow
		while startK < n - 1 and h.times[CommDebug:GetIndex(startK)] < cutoff do
			startK = startK + 1
		end
	end
	self.startK = startK
	self.tMin = h.times[CommDebug:GetIndex(startK)]
	self.tMax = newestT

	local peak = 0
	for _, s in ipairs(series) do
		if s.values then
			for k = startK, n do
				local v = s.values[CommDebug:GetIndex(k)] or 0
				if v > peak then peak = v end
			end
		end
	end
	self.yMax = NiceCeil(peak * 1.1, isBytes and 128 or 1)

	for i = 0, GRIDLINES do
		self.ylabels[i]:SetText(CommDebug:FormatRate(self.yMax * i / GRIDLINES, isBytes))
	end
	for i = 1, XLABELS do
		local t = self.tMin + (self.tMax - self.tMin) * (i - 1) / (XLABELS - 1)
		self.xlabels[i]:SetText(CommDebug:FormatClock(t))
	end

	for _, s in ipairs(series) do
		self:DrawSeries(s, startK, n)
	end
	if self.hovering then self:UpdateHover(true) end
end

function GraphMixin:ApplyTheme()
	local isLight = IsLightTheme()
	local pr, pg, pb = Theme:GetColor("control")
	if Theme:IsNative() then
		SetSolidColor(self.plotBg, 0, 0, 0, 0.45)
	else
		SetSolidColor(self.plotBg, pr, pg, pb, isLight and 0.85 or 0.92)
	end
	local dr, dg, db = Theme:GetColor("divider")
	local mr, mg, mb = Theme:GetColor("muted")
	for i = 0, GRIDLINES do
		if Theme:IsNative() then
			SetSolidColor(self.ylabels[i].grid, 1, 1, 1, i == 0 and 0.25 or 0.08)
		else
			SetSolidColor(self.ylabels[i].grid, dr, dg, db, i == 0 and 0.95 or 0.55)
		end
		self.ylabels[i]:SetTextColor(mr, mg, mb, 1)
	end
	for i = 1, XLABELS do
		self.xlabels[i]:SetTextColor(mr, mg, mb, 1)
	end
	local cr, cg, cb = Theme:GetColor("accent")
	SetSolidColor(self.cursor, cr, cg, cb, 0.7)
	self.empty:SetTextColor(mr, mg, mb, 1)
	self.legendHint:SetTextColor(mr, mg, mb, 1)
end

function CommDebug:CreateGraph(parent)
	local g = CreateFrame("Frame", nil, parent)
	for k, v in pairs(GraphMixin) do g[k] = v end
	g.lines = {used = 0}
	g.plot = CreateFrame("Frame", nil, g)
	g.plot:SetClipsChildren(true)
	g.plotBg = g.plot:CreateTexture(nil, "BACKGROUND", nil, 0)
	g.plotBg:SetAllPoints(g.plot)

	g.ylabels = {}
	for i = 0, GRIDLINES do
		local grid = g.plot:CreateTexture(nil, "BACKGROUND", nil, 1)
		grid:SetHeight(1)
		g.ylabels[i] = Theme:Text(g, 10.5, "muted")
		g.ylabels[i]:SetJustifyH("RIGHT")
		g.ylabels[i].grid = grid
	end

	g.xlabels = {}
	for i = 1, XLABELS do
		g.xlabels[i] = Theme:Text(g, 10.5, "muted")
	end

	g.legend = {}
	g.legendSep = Theme:Line(g, "divider", "BORDER")
	g.legendSep:SetWidth(1)
	g.legendSep:SetPoint("TOPRIGHT", g, "TOPRIGHT", -(LEGEND_WIDTH + GRAPH_RIGHT + 4), -4)
	g.legendSep:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", -(LEGEND_WIDTH + GRAPH_RIGHT + 4), 4)

	g.legendHint = Theme:Text(g, 10.5, "muted")
	g.legendHint:SetWidth(LEGEND_WIDTH)
	g.legendHint:SetWordWrap(true)
	g.legendHint:SetJustifyH("LEFT")
	g.legendHint:SetJustifyV("TOP")

	g.empty = Theme:Text(g, 12, "muted")
	g.empty:SetPoint("CENTER", g.plot, "CENTER", 0, 0)
	g.empty:SetText("Collecting data...")

	g.cursor = g.plot:CreateTexture(nil, "OVERLAY", nil, 2)
	g.cursor:SetWidth(1)
	g.cursor:Hide()

	g:SetScript("OnSizeChanged", function(sel)
		local prevW, prevH = sel.layoutWidth, sel.layoutHeight
		sel:LayoutAxes()
		if sel.legendItems and sel.layoutHeight ~= prevH then
			sel:SetLegend(sel.legendItems, sel.legendHintText)
		end
		if sel.layoutWidth ~= prevW or sel.layoutHeight ~= prevH then
			CommDebug:RenderGraph()
		end
	end)

	g.plot:EnableMouse(true)
	g.plot:SetScript("OnEnter", function()
		g.hovering = true
		g.lastCursor = nil
		g.plot:SetScript("OnUpdate", function() g:UpdateHover(false) end)
	end)
	g.plot:SetScript("OnLeave", function()
		g.hovering = false
		g.plot:SetScript("OnUpdate", nil)
		g.cursor:Hide()
		if GameTooltip then GameTooltip:Hide() end
	end)
	g:SetScript("OnHide", function(sel)
		sel.hovering = false
		sel.plot:SetScript("OnUpdate", nil)
		sel.cursor:Hide()
		if GameTooltip then GameTooltip:Hide() end
	end)

	g:ApplyTheme()
	g:LayoutAxes()

	return g
end

function CommDebug:RenderGraph()
	if not self.graph or not self.frame or not self.frame:IsShown() then return end
	local h = self:EnsureHistory()
	local isBytes = self.unit == "BYTES"
	local dir = self.dir
	local splitNet = dir == "BOTH"
	local series = {}
	local legend = {}

	local function addEntry(key, label, off)
		local color = self:GetSeriesColor(key)
		local ser = h.series[key]
		local txVals = ser and (isBytes and ser.txB or ser.sent) or nil
		local rxVals = ser and (isBytes and ser.rxB or ser.recv) or nil
		local allVals = ser and (isBytes and ser.allB or ser.both) or nil
		local vals = (dir == "SENT" or splitNet) and txVals or (dir == "RECV" and rxVals or allVals)
		local item = {
			key = key,
			label = label,
			color = color,
			values = vals,
			txValues = txVals,
			rxValues = rxVals,
			sortValues = allVals,
			splitNet = splitNet,
			thickness = key == self.TOTAL_KEY and 1.8 or 1.6,
			alpha = 1,
			off = off == true,
		}
		tinsert(legend, item)
		if not off then
			tinsert(series, item)
			if splitNet then
				tinsert(series, {
					key = key,
					label = label,
					color = color,
					values = rxVals,
					dashed = true,
					alpha = 0.85,
					thickness = 1.35,
					skipTooltip = true,
				})
			end
		end
	end

	addEntry(self.TOTAL_KEY, "Total (MU)", not self.showTotal)
	for _, row in ipairs(self.ROWS) do
		local key = row[1]
		if self.graphed[key] then
			addEntry(key, row[2], false)
		end
	end

	local hint = self:CountGraphed() == 0 and "Click rows below to plot" or nil
	self.graph:SetLegend(legend, hint)
	self.graph:Render(series, isBytes, self.timeWindow)
end

function CommDebug:CreateRow(parent, y, row, isTotal)
	local line = {key = row[1], isTotal = isTotal == true}
	local rowFrame = CreateFrame("Frame", nil, parent)
	rowFrame:SetHeight(self.ROWHEIGHT)
	rowFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
	rowFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)

	local selBg = rowFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
	selBg:SetAllPoints(rowFrame)
	Theme:Fill(selBg, "rowSelected")
	selBg:SetAlpha(0.28)
	selBg:Hide()
	line.selBg = selBg

	local hoverBg = rowFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
	hoverBg:SetAllPoints(rowFrame)
	Theme:Fill(hoverBg, "rowHover")
	hoverBg:Hide()
	line.hoverBg = hoverBg

	local hit = CreateFrame("Button", nil, rowFrame)
	hit:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", isTotal and 2 or 28, 0)
	hit:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", -2, 0)
	hit:SetScript("OnEnter", function(sel)
		hoverBg:Show()
		if isTotal then
			if GameTooltip then
				GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
				GameTooltip:SetText("Total (all categories)", 1, 0.82, 0)
				GameTooltip:AddLine("Click to toggle Total (MU) line on graph.", 0.65, 0.65, 0.65)
				GameTooltip:Show()
			end
		else
			CommDebug:ShowRowTooltip(line, sel)
		end
	end)
	hit:SetScript("OnLeave", function()
		hoverBg:Hide()
		if GameTooltip then GameTooltip:Hide() end
	end)
	hit:SetScript("OnClick", function()
		CommDebug:ToggleGraphRow(isTotal and CommDebug.TOTAL_KEY or line.key)
	end)
	line.hit = hit

	if not row[3] and not isTotal then
		local check = self:CreateCheck(rowFrame, true)
		check:SetPoint("LEFT", rowFrame, "LEFT", 8, 0)
		check:SetFrameLevel(hit:GetFrameLevel() + 2)
		check:SetScript("OnClick", function(sel)
			if not Theme:IsNative() then sel:SetChecked(not sel:GetChecked()) end
			Comm.SetMuted(line.key, not sel:GetChecked())
			CommDebug:Update()
		end)
		line.check = check
	end

	local swatch = rowFrame:CreateTexture(nil, "ARTWORK")
	swatch:SetSize(10, 10)
	swatch:SetPoint("LEFT", rowFrame, "LEFT", 32, 0)
	SetSolidColor(swatch, 1, 1, 1, 0.12)
	line.swatch = swatch

	local label = Theme:Text(rowFrame, isTotal and 12 or 11.5, isTotal and "accent" or "text")
	label:SetPoint("LEFT", swatch, "RIGHT", 7, 0)
	label:SetPoint("RIGHT", rowFrame, "RIGHT", -338, 0)
	label:SetJustifyH("LEFT")
	label:SetText(row[2])
	line.label = label

	line.values = {}
	for _, column in ipairs(self.COLUMNS) do
		local text = Theme:Text(rowFrame, isTotal and 12 or 11.5, "text")
		text:SetPoint("RIGHT", rowFrame, "RIGHT", column[3], 0)
		text:SetJustifyH("RIGHT")
		line.values[column[1]] = text
	end
	line.frame = rowFrame

	return line
end

function CommDebug:SetAll(muted)
	for _, row in ipairs(self.ROWS) do
		if not row[3] then Comm.SetMuted(row[1], muted) end
	end
	self:Update()
end

function CommDebug:EnsureReportFrame()
	if self.reportFrame then return self.reportFrame end
	self.builtKind = self.builtKind or Theme:GetBuildKind()
	local popup = Theme:CreateStyledFrame(UIParent)
	popup:SetSize(720, 500)
	popup:SetPoint("CENTER")
	popup:SetFrameStrata("FULLSCREEN_DIALOG")
	popup:SetClampedToScreen(true)
	popup:SetMovable(true)
	popup:EnableMouse(true)
	popup:RegisterForDrag("LeftButton")
	popup:SetScript("OnDragStart", popup.StartMoving)
	popup:SetScript("OnDragStop", popup.StopMovingOrSizing)
	Theme:SetupMainFrame(popup)
	Theme:CreateCloseButton(popup, -14, -12)

	local title = Theme:Text(popup, 16, "text")
	title:SetPoint("TOPLEFT", popup, "TOPLEFT", 18, -16)
	title:SetText("MapUtils Addon Messages Report")

	local hint = Theme:Text(popup, 11.5, "muted")
	hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	hint:SetText("Press Ctrl+C to copy this report and share it for analysis")

	local card = CreateFrame("Frame", nil, popup)
	card:SetPoint("TOPLEFT", popup, "TOPLEFT", 16, -56)
	card:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -16, 48)
	Theme:Panel(card, "panel", "border", 8)

	local scroll = CreateFrame("ScrollFrame", nil, card)
	scroll:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -10)
	scroll:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -18, 10)

	local box = CreateFrame("EditBox", nil, scroll)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	box:SetFontObject("ChatFontNormal")
	box:SetWidth(650)
	box:SetScript("OnEscapePressed", function() popup:Hide() end)
	scroll:SetScrollChild(box)

	local thumb = CreateFrame("Button", nil, card)
	thumb:SetWidth(4)
	thumb:SetFrameLevel(scroll:GetFrameLevel() + 4)
	Theme:Round(thumb, "thumb", 2)
	thumb:Hide()
	local function setOffset(offset)
		scroll:SetVerticalScroll(min(max(0, offset), scroll:GetVerticalScrollRange()))
		CommDebug:UpdateThumb(scroll, thumb)
	end
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta) setOffset(scroll:GetVerticalScroll() - delta * 42) end)
	scroll:SetScript("OnVerticalScroll", function() CommDebug:UpdateThumb(scroll, thumb) end)
	scroll:SetScript("OnScrollRangeChanged", function() setOffset(scroll:GetVerticalScroll()) end)
	scroll:SetScript("OnSizeChanged", function(_, width)
		box:SetWidth(max(1, width - 6))
		CommDebug:UpdateThumb(scroll, thumb)
	end)
	Theme:BindScrollDrag(thumb, function()
		return scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange(), max(1, scroll:GetHeight() - 12 - thumb:GetHeight())
	end, setOffset)

	local refreshBtn = self:CreatePill(popup, "Refresh", function() CommDebug:ShowReport() end, 84, 24)
	refreshBtn:SetPoint("BOTTOMLEFT", popup, "BOTTOMLEFT", 16, 14)

	local selectBtn = self:CreatePill(popup, "Select all", function()
		box:SetFocus()
		box:HighlightText()
	end, 88, 24)
	selectBtn:SetPoint("LEFT", refreshBtn, "RIGHT", 8, 0)

	local closeBtn = self:CreatePill(popup, "Close", function() popup:Hide() end, 80, 24)
	closeBtn:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -16, 14)

	self.reportFrame = popup
	self.reportScroll = scroll
	self.reportThumb = thumb
	self.reportBox = box
	self.reportButtons = {refreshBtn, selectBtn, closeBtn}
	self:ApplyReportTheme()

	return popup
end

function CommDebug:ApplyReportTheme()
	if not self.reportBox then return end
	self.reportBox:SetTextColor(Theme:GetColor("text"))
	for _, btn in ipairs(self.reportButtons or {}) do
		self:StylePill(btn)
	end
end

function CommDebug:ShowReport()
	local popup = self:EnsureReportFrame()
	local text = self:BuildReport()
	self.reportBox:SetText(text)
	if self.reportScroll and self.reportScroll.UpdateScrollChildRect then
		self.reportScroll:UpdateScrollChildRect()
	end
	popup:Show()
	self:UpdateThumb(self.reportScroll, self.reportThumb)
	self.reportBox:SetFocus()
	self.reportBox:HighlightText()
end

function CommDebug:CreateResizeGrip(frame)
	local grip = CreateFrame("Button", nil, frame)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
	grip:SetFrameLevel(frame:GetFrameLevel() + 20)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	local function stop(sel)
		if not sel.resizing then return end
		sel.resizing = nil
		sel:SetScript("OnUpdate", nil)
		CommDebug.savedWidth = floor(frame:GetWidth() + 0.5)
		CommDebug.savedHeight = floor(frame:GetHeight() + 0.5)
	end
	grip:SetScript("OnMouseDown", function(sel, button)
		if button ~= "LeftButton" then return end
		local scale = frame:GetEffectiveScale()
		if not scale or scale <= 0 then return end
		local left, top = frame:GetLeft(), frame:GetTop()
		if left and top then
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		local startX, startY = GetCursorPosition()
		local startW, startH = frame:GetWidth(), frame:GetHeight()
		local maxW = max(CommDebug.MINWIDTH, (UIParent:GetRight() or 1600) * UIParent:GetEffectiveScale() / scale - (left or 0))
		local maxH = max(CommDebug.MINHEIGHT, top or 900)
		sel.resizing = true
		sel:SetScript("OnUpdate", function(btn)
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stop(btn) end
			local x, y = GetCursorPosition()
			local w = min(max(startW + (x - startX) / scale, CommDebug.MINWIDTH), maxW)
			local h = min(max(startH + (startY - y) / scale, CommDebug.MINHEIGHT), maxH)
			frame:SetSize(w, h)
		end)
	end)
	grip:SetScript("OnMouseUp", function(sel, button)
		if button == "LeftButton" then stop(sel) end
	end)
	grip:SetScript("OnHide", stop)

	return grip
end

function CommDebug:GetMaxGraphHeight()
	local h = self.frame and self.frame:GetHeight() or self.HEIGHT

	return max(self.MIN_GRAPH_HEIGHT, floor(h - 56 - 46 - self.SPLITTER_HEIGHT - self.MIN_TABLE_HEIGHT))
end

function CommDebug:CreateSplitter(frame, graphCard)
	local splitter = CreateFrame("Button", nil, frame)
	splitter:SetHeight(self.SPLITTER_HEIGHT)
	splitter:SetPoint("TOPLEFT", graphCard, "BOTTOMLEFT", 0, 0)
	splitter:SetPoint("TOPRIGHT", graphCard, "BOTTOMRIGHT", 0, 0)
	splitter:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	local handle = CreateFrame("Frame", nil, splitter)
	handle:SetSize(48, 3)
	handle:SetPoint("CENTER", splitter, "CENTER", 0, 0)
	handle.shape = Theme:Round(handle, "border", 1)
	splitter.handle = handle

	local function styleHandle(sel)
		local active = sel.dragging == true or sel:IsMouseOver()
		Theme:SetKey(handle.shape, active and "accent" or "border")
	end

	local function stop(sel)
		if not sel.dragging then return end
		sel.dragging = nil
		sel:SetScript("OnUpdate", nil)
		styleHandle(sel)
		if CommDebug.scroll and CommDebug.thumb then
			CommDebug:UpdateThumb(CommDebug.scroll, CommDebug.thumb)
		end
	end

	splitter:SetScript("OnEnter", function(sel)
		styleHandle(sel)
		if GameTooltip then
			GameTooltip:SetOwner(sel, "ANCHOR_CURSOR")
			GameTooltip:SetText("Resize graph height", 1, 0.82, 0)
			GameTooltip:AddLine("Drag up/down to adjust · Right-click or double-click to reset", 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end
	end)
	splitter:SetScript("OnLeave", function(sel)
		styleHandle(sel)
		if GameTooltip then GameTooltip:Hide() end
	end)
	splitter:SetScript("OnMouseDown", function(sel, button)
		if button ~= "LeftButton" then return end
		local scale = frame:GetEffectiveScale()
		if not scale or scale <= 0 then return end
		local _, startY = GetCursorPosition()
		local startH = graphCard:GetHeight() or 230
		local moved = false
		local dragElapsed = 0.025
		sel.dragging = true
		styleHandle(sel)
		if GameTooltip then GameTooltip:Hide() end
		sel:SetScript("OnUpdate", function(btn, delta)
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stop(btn) end
			local _, curY = GetCursorPosition()
			local dy = (startY - curY) / scale
			if not moved then
				if abs(dy) < 3 then return end
				moved = true
			end
			dragElapsed = dragElapsed + (delta or 0)
			if dragElapsed < 0.025 then return end
			dragElapsed = 0
			local maxH = CommDebug:GetMaxGraphHeight()
			local newH = floor(min(maxH, max(CommDebug.MIN_GRAPH_HEIGHT, startH + dy)) + 0.5)
			if abs((graphCard:GetHeight() or 0) - newH) >= 1 then
				CommDebug.graphHeight = newH
				graphCard:SetHeight(newH)
				if CommDebug.scroll and CommDebug.thumb then
					CommDebug:UpdateThumb(CommDebug.scroll, CommDebug.thumb)
				end
			end
		end)
	end)
	splitter:SetScript("OnMouseUp", function(sel, button)
		if button == "LeftButton" then stop(sel) end
	end)
	splitter:SetScript("OnClick", function(sel, button)
		if button == "RightButton" then
			stop(sel)
			CommDebug.graphHeight = nil
			CommDebug:LayoutFrame()
		end
	end)
	splitter:SetScript("OnDoubleClick", function(sel)
		stop(sel)
		CommDebug.graphHeight = nil
		CommDebug:LayoutFrame()
	end)
	splitter:SetScript("OnHide", stop)

	return splitter
end

function CommDebug:UpdateSplitHint()
	if not self.splitHint then return end
	if self.dir ~= "BOTH" then
		self.splitHint:Hide()

		return
	end
	local leftBtn = self.unitBtn
	local rightBtn = self.winBtns and self.winBtns[30]
	local leftX = leftBtn and leftBtn.GetRight and leftBtn:GetRight()
	local rightX = rightBtn and rightBtn.GetLeft and rightBtn:GetLeft()
	if leftX and rightX and rightX > leftX then
		local need = (self.splitHint:GetStringWidth() or 160) + 18
		self.splitHint:SetShown((rightX - leftX) >= need)
	else
		self.splitHint:SetShown((self.frame and self.frame:GetWidth() or self.WIDTH) >= 880)
	end
end

function CommDebug:LayoutFrame()
	if not self.frame or not self.graphCard then return end
	local h = self.frame:GetHeight() or self.HEIGHT
	local maxH = self:GetMaxGraphHeight()
	local graphH
	if self.graphHeight ~= nil then
		graphH = min(maxH, max(self.MIN_GRAPH_HEIGHT, self.graphHeight))
	else
		graphH = min(maxH, min(290, max(180, floor(h * 0.34))))
	end
	if abs((self.graphCard:GetHeight() or 0) - graphH) > 1 then
		self.graphCard:SetHeight(graphH)
	end
	self:UpdateSplitHint()
	if self.scroll and self.thumb then
		self:UpdateThumb(self.scroll, self.thumb)
	end
end

function CommDebug:UpdateControls()
	if not self.frame then return end
	for _, entry in ipairs(self.DIRS) do
		local btn = self.dirBtns and self.dirBtns[entry.key]
		self:SetPillState(btn, self.dir == entry.key, false)
	end
	if self.unitBtn then
		self:SetPillText(self.unitBtn, self.unit == "BYTES" and "B/s" or "msg/s", 52, 16)
		self:SetPillState(self.unitBtn, self.unit == "BYTES", false)
	end
	self:UpdateSplitHint()
	for _, entry in ipairs(self.TIMEWINDOWS) do
		local btn = self.winBtns and self.winBtns[entry.sec]
		self:SetPillState(btn, self.timeWindow == entry.sec, false)
	end
	self:SetPillState(self.totalBtn, self.showTotal, false)
	self:SetPillState(self.clearBtn, false, self:CountGraphed() == 0)
	if self.pauseBtn then
		self:SetPillText(self.pauseBtn, self.paused and "Resume" or "Pause", 64, 18)
		self:SetPillState(self.pauseBtn, self.paused, false)
	end
	for _, btn in ipairs(self.staticBtns or {}) do
		self:StylePill(btn)
	end
end

function CommDebug:Create()
	self:EnsureHistory()
	self.builtKind = Theme:GetBuildKind()
	local frame = Theme:CreateStyledFrame(UIParent)
	frame:SetSize(self.savedWidth or self.WIDTH, self.savedHeight or self.HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	Theme:SetupMainFrame(frame)
	Theme:CreateCloseButton(frame, -16, -12)

	local title = Theme:Text(frame, 17, "text")
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -14)
	title:SetText("MapUtils Addon Messages")

	local summary = Theme:Text(frame, 11.5, "muted")
	summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	self.summary = summary

	local reportBtn = self:CreatePill(frame, "Copy report", function() CommDebug:ShowReport() end, 90, 24)
	reportBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", Theme:IsNative() and -44 or -56, -16)

	local resetBtn = self:CreatePill(frame, "Reset", function()
		Comm.ResetStats()
		CommDebug:ResetHistory()
		CommDebug:Update()
		CommDebug:RenderGraph()
	end, 58, 24)
	resetBtn:SetPoint("RIGHT", reportBtn, "LEFT", -6, 0)

	local pauseBtn = self:CreatePill(frame, "Pause", function()
		CommDebug.paused = not CommDebug.paused
		if not CommDebug.paused then CommDebug:SyncBaseline() end
		CommDebug:UpdateControls()
	end, 64, 24)
	pauseBtn:SetPoint("RIGHT", resetBtn, "LEFT", -6, 0)
	self.pauseBtn = pauseBtn

	local graphCard = CreateFrame("Frame", nil, frame)
	graphCard:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -56)
	graphCard:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -56)
	graphCard:SetHeight(230)
	Theme:Panel(graphCard, "panel", "border", 9)
	self.graphCard = graphCard

	local graphBar = CreateFrame("Frame", nil, graphCard)
	graphBar:SetPoint("TOPLEFT", graphCard, "TOPLEFT", 8, -5)
	graphBar:SetPoint("TOPRIGHT", graphCard, "TOPRIGHT", -8, -5)
	graphBar:SetHeight(24)

	self.dirBtns = {}
	local prevDir = nil
	for _, entry in ipairs(self.DIRS) do
		local btn = self:CreatePill(graphBar, entry.label, function()
			CommDebug.dir = entry.key
			CommDebug:UpdateControls()
			CommDebug:RenderGraph()
		end, entry.key == "BOTH" and 80 or 48, 22)
		if prevDir then
			btn:SetPoint("LEFT", prevDir, "RIGHT", 4, 0)
		else
			btn:SetPoint("LEFT", graphBar, "LEFT", 0, 0)
		end
		self.dirBtns[entry.key] = btn
		prevDir = btn
	end

	local unitBtn = self:CreatePill(graphBar, "msg/s", function()
		CommDebug.unit = CommDebug.unit == "BYTES" and "MSG" or "BYTES"
		CommDebug:UpdateControls()
		CommDebug:RenderGraph()
	end, 52, 22)
	unitBtn:SetPoint("LEFT", prevDir, "RIGHT", 10, 0)
	self.unitBtn = unitBtn

	local splitHint = Theme:Text(graphBar, 10.5, "muted")
	splitHint:SetPoint("LEFT", unitBtn, "RIGHT", 10, 0)
	splitHint:SetText("Solid = Sent  ·  Dashed = Recv")
	self.splitHint = splitHint

	local clearBtn = self:CreatePill(graphBar, "Clear", function() CommDebug:ClearGraphed() end, 48, 22)
	clearBtn:SetPoint("RIGHT", graphBar, "RIGHT", 0, 0)
	self.clearBtn = clearBtn

	local totalBtn = self:CreatePill(graphBar, "Total", function()
		CommDebug.showTotal = not CommDebug.showTotal
		CommDebug:UpdateControls()
		CommDebug:Update()
		CommDebug:RenderGraph()
	end, 48, 22)
	totalBtn:SetPoint("RIGHT", clearBtn, "LEFT", -4, 0)
	self.totalBtn = totalBtn

	self.winBtns = {}
	local rightAnchor = totalBtn
	for i = #self.TIMEWINDOWS, 1, -1 do
		local entry = self.TIMEWINDOWS[i]
		local btn = self:CreatePill(graphBar, entry.label, function()
			CommDebug.timeWindow = entry.sec
			CommDebug:UpdateControls()
			CommDebug:RenderGraph()
		end, 34, 22)
		btn:SetPoint("RIGHT", rightAnchor, "LEFT", rightAnchor == totalBtn and -10 or -4, 0)
		self.winBtns[entry.sec] = btn
		rightAnchor = btn
	end

	local graphDiv = Theme:Line(graphCard, "divider")
	graphDiv:SetHeight(1)
	graphDiv:SetPoint("TOPLEFT", graphCard, "TOPLEFT", 1, -33)
	graphDiv:SetPoint("TOPRIGHT", graphCard, "TOPRIGHT", -1, -33)

	local graph = self:CreateGraph(graphCard)
	graph:SetPoint("TOPLEFT", graphCard, "TOPLEFT", 4, -35)
	graph:SetPoint("BOTTOMRIGHT", graphCard, "BOTTOMRIGHT", -4, 4)
	self.graph = graph

	local splitter = self:CreateSplitter(frame, graphCard)
	self.splitter = splitter

	local tableCard = CreateFrame("Frame", nil, frame)
	tableCard:SetPoint("TOPLEFT", splitter, "BOTTOMLEFT", 0, 0)
	tableCard:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 46)
	Theme:Panel(tableCard, "panel", "border", 9)
	self.tableCard = tableCard

	local headerBar = CreateFrame("Frame", nil, tableCard)
	headerBar:SetPoint("TOPLEFT", tableCard, "TOPLEFT", 2, -2)
	headerBar:SetPoint("TOPRIGHT", tableCard, "TOPRIGHT", -12, -2)
	headerBar:SetHeight(24)

	self.headerBtns = {}
	local function makeHeaderBtn(key, label, rightAlign)
		local btn = CreateFrame("Button", nil, headerBar)
		btn:SetHeight(24)
		local hl = btn:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(btn)
		Theme:Fill(hl, "rowHover")
		btn.text = Theme:Text(btn, 11, "muted")
		btn.arrow = Theme:Icon(btn, "arrowdown", 8, "accent")
		btn.arrow:Hide()
		if rightAlign then
			btn.text:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
			btn.text:SetJustifyH("RIGHT")
			btn.arrow:SetPoint("RIGHT", btn.text, "LEFT", -3, 0)
		else
			btn.text:SetPoint("LEFT", btn, "LEFT", 6, 0)
			btn.text:SetJustifyH("LEFT")
			btn.arrow:SetPoint("LEFT", btn.text, "RIGHT", 4, 0)
		end
		btn.text:SetText(label)
		btn:SetScript("OnClick", function() CommDebug:ToggleSort(key) end)
		btn:SetScript("OnEnter", function(sel)
			CommDebug:UpdateSortHeaders()
			if GameTooltip then
				GameTooltip:SetOwner(sel, "ANCHOR_TOP")
				GameTooltip:SetText("Sort by " .. label, 1, 0.82, 0)
				GameTooltip:AddLine(
					key == "name" and "Click to sort (asc -> desc -> default)" or "Click to sort (desc -> asc -> default)",
					0.7, 0.7, 0.7
				)
				GameTooltip:Show()
			end
		end)
		btn:SetScript("OnLeave", function()
			CommDebug:UpdateSortHeaders()
			if GameTooltip then GameTooltip:Hide() end
		end)
		CommDebug.headerBtns[key] = btn

		return btn
	end

	local nameHeader = makeHeaderBtn("name", "Category", false)
	nameHeader:SetPoint("LEFT", headerBar, "LEFT", 26, 0)
	nameHeader:SetWidth(80)

	local hint = Theme:Text(headerBar, 10.5, "muted")
	hint:SetPoint("LEFT", nameHeader, "RIGHT", 6, 0)
	hint:SetPoint("RIGHT", headerBar, "RIGHT", -346, 0)
	hint:SetText("Checkbox = send  ·  Click row = graph  ·  Hover = details")

	for _, column in ipairs(self.COLUMNS) do
		local colBtn = makeHeaderBtn(column[1], column[2], true)
		colBtn:SetWidth(column[4] or 52)
		colBtn:SetPoint("RIGHT", headerBar, "RIGHT", column[3] + 2, 0)
	end
	self:UpdateSortHeaders()

	local headDiv = Theme:Line(tableCard, "divider")
	headDiv:SetHeight(1)
	headDiv:SetPoint("TOPLEFT", tableCard, "TOPLEFT", 1, -27)
	headDiv:SetPoint("TOPRIGHT", tableCard, "TOPRIGHT", -1, -27)

	local totalDiv = Theme:Line(tableCard, "divider")
	totalDiv:SetHeight(1)
	totalDiv:SetPoint("BOTTOMLEFT", tableCard, "BOTTOMLEFT", 1, self.ROWHEIGHT + 4)
	totalDiv:SetPoint("BOTTOMRIGHT", tableCard, "BOTTOMRIGHT", -1, self.ROWHEIGHT + 4)

	local totalHolder = CreateFrame("Frame", nil, tableCard)
	totalHolder:SetPoint("BOTTOMLEFT", tableCard, "BOTTOMLEFT", 2, 2)
	totalHolder:SetPoint("BOTTOMRIGHT", tableCard, "BOTTOMRIGHT", -12, 2)
	totalHolder:SetHeight(self.ROWHEIGHT)
	self.total = self:CreateRow(totalHolder, 0, {"total", "Total", true}, true)

	local scroll = CreateFrame("ScrollFrame", nil, tableCard)
	scroll:SetPoint("TOPLEFT", tableCard, "TOPLEFT", 2, -28)
	scroll:SetPoint("BOTTOMRIGHT", tableCard, "BOTTOMRIGHT", -12, self.ROWHEIGHT + 6)
	local body = CreateFrame("Frame", nil, scroll)
	body:SetSize(max(1, (self.savedWidth or self.WIDTH) - 46), #self.ROWS * self.ROWHEIGHT)
	scroll:SetScrollChild(body)

	local thumb = CreateFrame("Button", nil, tableCard)
	thumb:SetWidth(4)
	thumb:SetFrameLevel(scroll:GetFrameLevel() + 5)
	Theme:Round(thumb, "thumb", 2)
	thumb:Hide()
	local function setOffset(offset)
		scroll:SetVerticalScroll(min(max(0, offset), scroll:GetVerticalScrollRange()))
		CommDebug:UpdateThumb(scroll, thumb)
	end
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta) setOffset(scroll:GetVerticalScroll() - delta * CommDebug.ROWHEIGHT * 3) end)
	scroll:SetScript("OnVerticalScroll", function() CommDebug:UpdateThumb(scroll, thumb) end)
	scroll:SetScript("OnScrollRangeChanged", function() setOffset(scroll:GetVerticalScroll()) end)
	scroll:SetScript("OnSizeChanged", function(_, width)
		body:SetWidth(max(1, width))
		CommDebug:UpdateThumb(scroll, thumb)
	end)
	Theme:BindScrollDrag(thumb, function()
		return scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange(), max(1, scroll:GetHeight() - 12 - thumb:GetHeight())
	end, setOffset)
	self.scroll = scroll
	self.scrollBody = body
	self.thumb = thumb

	self.lines = {}
	for index, row in ipairs(self.ROWS) do
		local line = self:CreateRow(body, -(index - 1) * self.ROWHEIGHT, row, false)
		line.defaultIndex = index
		line.displayIndex = index
		self.lines[index] = line
	end

	local allOn = self:CreatePill(frame, "All on", function() CommDebug:SetAll(false) end, 68, 24)
	allOn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 12)
	local allOff = self:CreatePill(frame, "All off", function() CommDebug:SetAll(true) end, 68, 24)
	allOff:SetPoint("LEFT", allOn, "RIGHT", 6, 0)

	local footerInfo = Theme:Text(frame, 11.5, "muted")
	footerInfo:SetPoint("LEFT", allOff, "RIGHT", 16, 0)
	footerInfo:SetPoint("RIGHT", frame, "RIGHT", -28, 0)
	footerInfo:SetJustifyH("LEFT")
	self.footerInfo = footerInfo

	self.staticBtns = {reportBtn, resetBtn, allOn, allOff}
	self.grip = self:CreateResizeGrip(frame)

	frame:SetScript("OnSizeChanged", function() CommDebug:LayoutFrame() end)

	local uiElapsed = 0
	local sampleElapsed = 0
	frame:SetScript("OnUpdate", function(_, delta)
		uiElapsed = uiElapsed + delta
		sampleElapsed = sampleElapsed + delta
		local sampled = false
		if sampleElapsed >= CommDebug.SAMPLE_INTERVAL then
			sampleElapsed = 0
			sampled = CommDebug:RecordSample(GetTime())
		end
		if uiElapsed >= CommDebug.REFRESH then
			uiElapsed = 0
			CommDebug:Update()
		end
		if sampled then
			CommDebug:RenderGraph()
		end
	end)

	frame:SetScript("OnShow", function()
		Comm.reportEmpty = true
		uiElapsed = 0
		sampleElapsed = 0
		CommDebug:SyncBaseline()
		CommDebug:LayoutFrame()
		CommDebug:UpdateControls()
		CommDebug:Update()
		CommDebug:RenderGraph()
	end)
	frame:SetScript("OnHide", function()
		Comm.reportEmpty = nil
		if GameTooltip then GameTooltip:Hide() end
	end)

	self.frame = frame
	Comm.reportEmpty = true
	self:SyncBaseline()
	self:LayoutFrame()
	self:UpdateControls()
end

function CommDebug:Update()
	if self.frame == nil then return end
	local elapsed = max(0, GetTime() - (Comm.statsStarted or GetTime()))
	local t = Comm.traffic
	self.summary:SetText(format(
		"Running: %s   |   MU Peak: %d/s   |   Bursts (>=10/s): %d   |   Queue: %d",
		self:FormatDuration(elapsed), t.muPeak or 0, #t.bursts, Comm.GetQueueCount()
	))
	if self.footerInfo then
		self.footerInfo:SetText(self:GetOwnerStatusText())
	end

	local tr, tg, tb = Theme:GetColor("text")
	local mr, mg, mb = Theme:GetColor("muted")
	local totals = {sent = 0, received = 0, dupes = 0, peak = t.muPeak or 0, bytes = 0, empty = 0}
	for _, line in ipairs(self.lines) do
		if line.check then line.check:SetChecked(not Comm.muted[line.key]) end
		local stats = Comm.stats[line.key]
		local sent = stats and stats.sent or 0
		local received = stats and stats.received or 0
		local dupes = stats and stats.dupes or 0
		local peak = stats and stats.peak or 0
		local bytes = stats and ((stats.txBytes or 0) + (stats.rxBytes or 0)) or 0
		local empty = stats and stats.empty or 0

		totals.sent = totals.sent + sent
		totals.received = totals.received + received
		totals.dupes = totals.dupes + dupes
		if peak > totals.peak then totals.peak = peak end
		totals.bytes = totals.bytes + bytes
		totals.empty = totals.empty + empty

		local active = self.graphed[line.key] ~= nil
		line.selBg:SetShown(active)
		if active then
			local c = self:GetSeriesColor(line.key)
			SetSolidColor(line.swatch, c[1], c[2], c[3], 1)
			line.label:SetTextColor(c[1], c[2], c[3], 1)
		else
			SetSolidColor(line.swatch, mr, mg, mb, 0.25)
			line.label:SetTextColor(tr, tg, tb, 1)
		end

		line.values.sent:SetText(sent)
		line.values.sent:SetTextColor(tr, tg, tb, sent > 0 and 1 or 0.55)
		line.values.received:SetText(received)
		line.values.received:SetTextColor(tr, tg, tb, received > 0 and 1 or 0.55)

		line.values.dupes:SetText(dupes)
		if dupes > 0 and received > 0 and dupes * 100 >= received * 30 then
			line.values.dupes:SetTextColor(1, 0.55, 0.2, 1)
		else
			line.values.dupes:SetTextColor(tr, tg, tb, dupes > 0 and 1 or 0.55)
		end

		line.values.peak:SetText(peak > 0 and format("%d/s", peak) or "0/s")
		if peak >= 20 then
			line.values.peak:SetTextColor(1, 0.35, 0.35, 1)
		elseif peak >= 10 then
			line.values.peak:SetTextColor(1, 0.6, 0.2, 1)
		else
			line.values.peak:SetTextColor(tr, tg, tb, peak > 0 and 1 or 0.55)
		end

		line.values.bytes:SetText(bytes >= 1024 and format("%.0f", bytes / 1024) or (bytes > 0 and "<1" or "0"))
		line.values.bytes:SetTextColor(tr, tg, tb, bytes > 0 and 1 or 0.55)

		line.values.empty:SetText(empty)
		if empty > 0 then
			line.values.empty:SetTextColor(1, 0.5, 0, 1)
		else
			line.values.empty:SetTextColor(tr, tg, tb, 0.55)
		end
	end

	if self.showTotal then
		local tc = self:GetSeriesColor(self.TOTAL_KEY)
		SetSolidColor(self.total.swatch, tc[1], tc[2], tc[3], 1)
		Theme:SetKey(self.total.label, "accent")
		self.total.selBg:Show()
	else
		SetSolidColor(self.total.swatch, mr, mg, mb, 0.25)
		Theme:SetKey(self.total.label, "text")
		self.total.selBg:Hide()
	end
	self.total.values.sent:SetText(totals.sent)
	self.total.values.sent:SetTextColor(tr, tg, tb, 1)
	self.total.values.received:SetText(totals.received)
	self.total.values.received:SetTextColor(tr, tg, tb, 1)
	self.total.values.dupes:SetText(totals.dupes)
	self.total.values.dupes:SetTextColor(tr, tg, tb, 1)
	self.total.values.peak:SetText(format("%d/s", totals.peak))
	self.total.values.peak:SetTextColor(tr, tg, tb, 1)
	self.total.values.bytes:SetText(totals.bytes >= 1024 and format("%.0f", totals.bytes / 1024) or (totals.bytes > 0 and "<1" or "0"))
	self.total.values.bytes:SetTextColor(tr, tg, tb, 1)
	self.total.values.empty:SetText(totals.empty)
	self.total.values.empty:SetTextColor(tr, tg, tb, 1)
	self:SortRows()
end

function CommDebug:Toggle()
	if self.frame == nil then
		self:Create()
		Comm.reportEmpty = true
		self:Update()
		self:RenderGraph()

		return
	elseif self.frame:IsShown() then
		self.frame:Hide()

		return
	else
		self.frame:Show()
	end
end

function CommDebug:OnDesignChanged()
	if not self.frame and not self.reportFrame then return end
	local newKind = Theme:GetBuildKind()
	if self.builtKind ~= nil and self.builtKind ~= newKind then
		local mainShown = self.frame and self.frame:IsShown()
		local reportShown = self.reportFrame and self.reportFrame:IsShown()
		if self.frame then
			self.frame:Hide()
			self.frame = nil
			self.graph = nil
			self.graphCard = nil
			self.splitter = nil
			self.tableCard = nil
			self.headerBtns = nil
			self.lines = nil
			self.sortedLines = nil
			self.total = nil
			self.dirBtns = nil
			self.winBtns = nil
			self.staticBtns = nil
			self.pauseBtn = nil
			self.unitBtn = nil
			self.clearBtn = nil
			self.totalBtn = nil
			self.splitHint = nil
			self.footerInfo = nil
			self.grip = nil
			self.summary = nil
			self.scroll = nil
			self.scrollBody = nil
			self.thumb = nil
		end
		if self.reportFrame then
			self.reportFrame:Hide()
			self.reportFrame = nil
			self.reportScroll = nil
			self.reportThumb = nil
			self.reportBox = nil
			self.reportButtons = nil
		end
		Theme:Reset()
		self.builtKind = nil
		if mainShown or reportShown then
			C_Timer.After(0, function()
				if mainShown and not CommDebug.frame then
					CommDebug:Create()
					CommDebug:Update()
					CommDebug:RenderGraph()
				end
				if reportShown then
					CommDebug:ShowReport()
				end
			end)
		end

		return
	end

	Theme:Refresh()
	if self.graph then self.graph:ApplyTheme() end
	if self.frame then
		self:UpdateControls()
		self:UpdateSortHeaders()
		self:Update()
		self:RenderGraph()
	end
	self:ApplyReportTheme()
end

if MapUtils.AddSlash ~= nil then
	MapUtils:AddSlash("mumute", function() CommDebug:Toggle() end, {dev = true})
	MapUtils:AddSlash("mureport", function() CommDebug:ShowReport() end, {dev = true})
end
