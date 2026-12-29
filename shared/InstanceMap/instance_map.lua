local _, D4 = ...
local DEFAULT_ART_WIDTH = 1024
local DEFAULT_ART_HEIGHT = 1024
local UPDATE_INTERVAL = 0.05
local OVERLAY_LEVEL = 9660
local OVERLAY_ARROW_OFFSET = 260
local OVERLAY_TOGGLES_OFFSET = 290
local OVERLAY_CONTROL_OFFSET = 295
local LEVEL_BUTTON_WIDTH = 260
local LEVEL_BUTTON_HEIGHT = 22
local LEVEL_BUTTON_OFFSET = 8
local LEVEL_STEPPER_PAD = 70
local NAV_BUTTON_EXTRA = 53
local NAV_BUTTON_PLAIN = 30
local NAV_BUTTON_MIN_TEXT = 60
local MAP_DOCK_ICON = 134269
local PIN_TOGGLE_OFFSET_X = 38
local PIN_TOGGLE_OFFSET_Y = 6
local FRAME_STRATA = {"BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP"}
local function GetNextFrameStrata(strata)
    for index, name in ipairs(FRAME_STRATA) do
        if name == strata then return FRAME_STRATA[index + 1] or name end
    end
    return "DIALOG"
end

local function PrepareHighLevelMenuOwner(owner, host)
    if owner == nil or UIParent == nil or CreateFrame == nil then return owner end
    local level = owner.GetFrameLevel ~= nil and owner:GetFrameLevel() or 0
    if level < 9000 then return owner end
    local menuOwner = host ~= nil and host.menuOwner or nil
    if menuOwner == nil then
        menuOwner = CreateFrame("Frame", nil, UIParent)
        menuOwner:EnableMouse(false)
        menuOwner:Hide()
        if host ~= nil then host.menuOwner = menuOwner end
    end
    local ownerStrata = owner.GetFrameStrata ~= nil and owner:GetFrameStrata() or nil
    menuOwner:SetFrameStrata(GetNextFrameStrata(ownerStrata))
    menuOwner:SetFrameLevel(50)
    menuOwner:ClearAllPoints()
    menuOwner:SetAllPoints(owner)
    menuOwner:Show()
    return menuOwner
end
local HUD_CHROME = {
    ["bg"] = {0.05, 0.05, 0.07, 0.86},
    ["border"] = {0.48, 0.41, 0.27, 0.88},
    ["shadow"] = {0, 0, 0, 0.62},
    ["sheen"] = {1, 0.94, 0.78, 0.07},
    ["divider"] = {0.48, 0.41, 0.27, 0.55},
    ["label"] = {0.96, 0.86, 0.55},
    ["credit"] = {0.78, 0.74, 0.64},
    ["pausedBorder"] = {0.85, 0.65, 0.22, 0.95},
    ["pausedText"] = {1.0, 0.86, 0.42},
}
local TOOLBAR = {
    ["height"] = 36,
    ["padX"] = 11,
    ["gap"] = 11,
    ["gripW"] = 14,
    ["margin"] = 6,
    ["dividerH"] = 22,
}
local BOSS_SCALE = {
    ["min"] = 0.5,
    ["max"] = 1.5,
    ["step"] = 0.05,
    ["width"] = 112,
}
local VIEW_MAX_ZOOM = 4
local VIEW_WHEEL_FACTOR = 1.25

local function ApplyHudChrome(frame, bgAlpha, borderAlpha)
    frame.acoKeepLight = true
    frame.shadows = {}
    for edge = 1, 4 do
        local tex = frame:CreateTexture(nil, "BACKGROUND", nil, -2)
        tex:SetColorTexture(HUD_CHROME.shadow[1], HUD_CHROME.shadow[2], HUD_CHROME.shadow[3], HUD_CHROME.shadow[4])
        frame.shadows[edge] = tex
    end

    frame.shadows[1]:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -1, 0)
    frame.shadows[1]:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 1, 0)
    frame.shadows[1]:SetHeight(1)
    frame.shadows[2]:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -1, 0)
    frame.shadows[2]:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 1, 0)
    frame.shadows[2]:SetHeight(1)
    frame.shadows[3]:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0)
    frame.shadows[3]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 0, 0)
    frame.shadows[3]:SetWidth(1)
    frame.shadows[4]:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
    frame.shadows[4]:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 0)
    frame.shadows[4]:SetWidth(1)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    frame.bg:SetAllPoints(frame)
    frame.bg:SetColorTexture(HUD_CHROME.bg[1], HUD_CHROME.bg[2], HUD_CHROME.bg[3], bgAlpha or HUD_CHROME.bg[4])
    frame.sheen = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    frame.sheen:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    frame.sheen:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    frame.sheen:SetHeight(1)
    frame.sheen:SetColorTexture(HUD_CHROME.sheen[1], HUD_CHROME.sheen[2], HUD_CHROME.sheen[3], HUD_CHROME.sheen[4])
    frame.borders = {}
    for edge = 1, 4 do
        local tex = frame:CreateTexture(nil, "BORDER")
        tex:SetColorTexture(HUD_CHROME.border[1], HUD_CHROME.border[2], HUD_CHROME.border[3], borderAlpha or HUD_CHROME.border[4])
        frame.borders[edge] = tex
    end

    frame.borders[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.borders[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    frame.borders[1]:SetHeight(1)
    frame.borders[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.borders[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.borders[2]:SetHeight(1)
    frame.borders[3]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    frame.borders[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.borders[3]:SetWidth(1)
    frame.borders[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    frame.borders[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    frame.borders[4]:SetWidth(1)
end

local function CreateToolbarDivider(parent)
    local div = parent:CreateTexture(nil, "ARTWORK")
    div:SetSize(1, TOOLBAR.dividerH)
    div:SetColorTexture(HUD_CHROME.divider[1], HUD_CHROME.divider[2], HUD_CHROME.divider[3], HUD_CHROME.divider[4])

    return div
end

local function LayoutMinimapTileLayer(layer, overrideW)
    if layer == nil then return end
    local mm = layer.data
    if mm == nil or mm.w == nil or mm.w <= 0 then return end
    local w = overrideW or (layer:GetWidth() or 0)
    if w <= 0 and layer.artTex ~= nil then w = layer.artTex:GetWidth() or 0 end
    if w <= 0 then return end
    local tileScale = w / mm.w
    local isAdt = mm.kind == "adt" or mm.kind == "adt180"
    for i = 1, #layer.tiles do
        local t = layer.tiles[i]
        local tex = layer.textures[i]
        if tex ~= nil then
            if isAdt then
                tex:SetSize(t[4] * tileScale, t[5] * tileScale)
            else
                tex:SetSize(t[5] * tileScale, t[4] * tileScale)
            end
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", layer, "TOPLEFT", t[2] * tileScale, -t[3] * tileScale)
        end
    end
end

function D4:LayoutInstanceMapArt(artTex, width)
    if artTex == nil or artTex._d4TileLayer == nil or not artTex._d4TileLayer:IsShown() then return end
    LayoutMinimapTileLayer(artTex._d4TileLayer, width)
end

function D4:HideInstanceMapArt(artTex)
    if artTex == nil then return end
    if artTex._d4TileLayer ~= nil then artTex._d4TileLayer:Hide() end
    artTex:Hide()
end

function D4:ApplyInstanceMapArt(parent, artTex, info)
    if artTex == nil then return end
    local layer = artTex._d4TileLayer
    if info == nil or info.minimap == nil then
        if layer ~= nil then layer:Hide() end
        if info == nil then return end
        artTex:SetAlpha(1)
        artTex:SetTexture(info.file)
        artTex._muTexPath = info.file
        local width = info.width or DEFAULT_ART_WIDTH
        local height = info.height or DEFAULT_ART_HEIGHT
        artTex:SetTexCoord(0, width / (info.fileWidth or width), 0, height / (info.fileHeight or height))
        artTex:Show()
        return
    end

    local mm = info.minimap
    artTex:SetTexture(nil)
    artTex:SetAlpha(0)
    artTex._muTexPath = info.file
    artTex:Show()
    if layer == nil then
        layer = CreateFrame("Frame", nil, parent)
        layer:EnableMouse(false)
        layer:SetPoint("TOPLEFT", artTex, "TOPLEFT")
        layer:SetPoint("BOTTOMRIGHT", artTex, "BOTTOMRIGHT")
        layer.artTex = artTex
        layer.textures = {}
        layer.tiles = {}
        layer:SetScript("OnSizeChanged", function(sel) LayoutMinimapTileLayer(sel) end)
        artTex._d4TileLayer = layer
    end

    if parent ~= nil then layer:SetFrameLevel(parent:GetFrameLevel()) end
    if layer.data ~= mm then
        layer.data = mm
        wipe(layer.tiles)
        local isAdt = mm.kind == "adt" or mm.kind == "adt180"
        local idx = 0
        for item in string.gmatch(mm.tiles or "", "[^,]+") do
            local fid, col, row, tw, th = strsplit(":", item)
            fid = tonumber(fid)
            col = tonumber(col)
            row = tonumber(row)
            tw = tonumber(tw)
            th = tonumber(th)
            if fid ~= nil and col ~= nil and row ~= nil and tw ~= nil and th ~= nil then
                idx = idx + 1
                layer.tiles[idx] = {fid, col, row, tw, th}
                local tex = layer.textures[idx]
                if tex == nil then
                    tex = layer:CreateTexture(nil, "ARTWORK")
                    layer.textures[idx] = tex
                end
                tex:SetTexture(fid)
                if mm.kind == "adt180" then
                    tex:SetTexCoord(1, 0, 1, 0)
                elseif isAdt then
                    tex:SetTexCoord(0, 1, 0, 1)
                else
                    tex:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
                end
                tex:Show()
            end
        end
        for i = idx + 1, #layer.textures do
            layer.textures[i]:Hide()
        end
    end

    layer:Show()
    LayoutMinimapTileLayer(layer)
end
local function GetChild()
    if WorldMapFrame == nil or WorldMapFrame.ScrollContainer == nil then return nil end
    return WorldMapFrame.ScrollContainer.Child
end

local function GetContainer()
    if WorldMapFrame == nil then return nil end
    return WorldMapFrame.ScrollContainer
end

local function GetPlayerMapID()
    if MapUtil ~= nil and MapUtil.GetDisplayableMapForPlayer ~= nil then return MapUtil.GetDisplayableMapForPlayer() end
    if C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil then return C_Map.GetBestMapForUnit("player") end
    return nil
end

local function IsWorldMap(mapID)
    if mapID == nil or C_Map == nil or C_Map.GetMapInfo == nil or Enum == nil or Enum.UIMapType == nil then return false end
    local info = C_Map.GetMapInfo(mapID)
    return info ~= nil and info.mapType ~= nil and info.mapType <= Enum.UIMapType.World
end

local function GetNavBar()
    if WorldMapFrame == nil then return nil end
    local navBar = WorldMapFrame.NavBar
    if navBar == nil or type(navBar.navList) ~= "table" then return nil end
    if not D4:CheckTemplates("NavButtonTemplate") then return nil end
    return navBar
end

function D4:CreateInstanceLevelPanel(parent, options)
    options = options or {}
    local panel = CreateFrame("Frame", nil, parent)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    ApplyHudChrome(panel, 0.84, 0.85)
    panel.pad = 3
    panel.headerH = 13
    panel.btnH = 14
    panel.gap = 1
    panel.margin = 6
    local function ScalePanelFont(fs, factor)
        local font, size, flags = fs:GetFont()
        if font ~= nil and type(size) == "number" and size > 0 then fs:SetFont(font, max(8, math.floor(size * factor + 0.5)), flags) end
    end
    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
    header:SetHeight(panel.headerH)
    header:EnableMouse(true)
    header.bg = header:CreateTexture(nil, "BACKGROUND")
    header.bg:SetAllPoints(header)
    header.bg:SetColorTexture(0.1, 0.1, 0.13, 0.92)
    header.divider = header:CreateTexture(nil, "BORDER")
    header.divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    header.divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    header.divider:SetHeight(1)
    header.divider:SetColorTexture(0.45, 0.4, 0.28, 0.65)
    header.dots = {}
    for col = 0, 1 do
        for row = -1, 1 do
            local dot = header:CreateTexture(nil, "ARTWORK")
            dot:SetSize(1.5, 1.5)
            dot:SetPoint("LEFT", header, "LEFT", 4 + col * 3, row * 3)
            dot:SetColorTexture(0.72, 0.66, 0.52, 0.9)
            tinsert(header.dots, dot)
        end
    end

    local titleRight = options.onSwitchToNav ~= nil and -26 or -14
    header.title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ScalePanelFont(header.title, 0.72)
    header.title:SetPoint("LEFT", header, "LEFT", 11, 0)
    header.title:SetPoint("RIGHT", header, "RIGHT", titleRight, 0)
    header.title:SetJustifyH("LEFT")
    header.title:SetWordWrap(false)
    header.title:SetTextColor(1, 0.82, 0)
    local toggle = CreateFrame("Button", nil, header)
    toggle:SetSize(11, 11)
    toggle:SetPoint("RIGHT", header, "RIGHT", -2, 0)
    toggle.bg = toggle:CreateTexture(nil, "BACKGROUND")
    toggle.bg:SetAllPoints(toggle)
    toggle.bg:SetColorTexture(1, 1, 1, 0)
    toggle.hBar = toggle:CreateTexture(nil, "ARTWORK")
    toggle.hBar:SetSize(6, 1.5)
    toggle.hBar:SetPoint("CENTER", toggle, "CENTER", 0, 0)
    toggle.hBar:SetColorTexture(0.72, 0.66, 0.52, 0.95)
    toggle.vBar = toggle:CreateTexture(nil, "ARTWORK")
    toggle.vBar:SetSize(1.5, 6)
    toggle.vBar:SetPoint("CENTER", toggle, "CENTER", 0, 0)
    toggle.vBar:SetColorTexture(0.72, 0.66, 0.52, 0.95)
    toggle.vBar:Hide()
    toggle:SetScript("OnEnter", function(sel)
        sel.bg:SetColorTexture(1, 1, 1, 0.14)
        sel.hBar:SetColorTexture(1, 0.88, 0.35, 1)
        sel.vBar:SetColorTexture(1, 0.88, 0.35, 1)
        panel:ShowCollapsedTooltip(sel)
    end)

    toggle:SetScript("OnLeave", function(sel)
        sel.bg:SetColorTexture(1, 1, 1, 0)
        sel.hBar:SetColorTexture(0.72, 0.66, 0.52, 0.95)
        sel.vBar:SetColorTexture(0.72, 0.66, 0.52, 0.95)
        if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
    end)

    toggle:SetScript("OnClick", function() panel:ToggleCollapsed() end)
    header.toggle = toggle
    if options.onSwitchToNav ~= nil then
        local dock = CreateFrame("Button", nil, header)
        dock:SetSize(11, 11)
        dock:SetPoint("RIGHT", toggle, "LEFT", -1, 0)
        dock.bg = dock:CreateTexture(nil, "BACKGROUND")
        dock.bg:SetAllPoints(dock)
        dock.bg:SetColorTexture(1, 1, 1, 0)
        dock.icon = dock:CreateTexture(nil, "ARTWORK")
        dock.icon:SetSize(9, 9)
        dock.icon:SetPoint("CENTER", dock, "CENTER", 0, 0)
        dock.icon:SetTexture(MAP_DOCK_ICON)
        dock.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        dock.icon:SetVertexColor(0.84, 0.8, 0.68, 0.95)
        dock:SetScript("OnEnter", function(sel)
            sel.bg:SetColorTexture(1, 1, 1, 0.14)
            sel.icon:SetVertexColor(1, 1, 1, 1)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(options.getSwitchToNavTooltip and options.getSwitchToNavTooltip() or "Move to map navigation", 1, 0.82, 0)
            GameTooltip:Show()
        end)

        dock:SetScript("OnLeave", function(sel)
            sel.bg:SetColorTexture(1, 1, 1, 0)
            sel.icon:SetVertexColor(0.84, 0.8, 0.68, 0.95)
            if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
        end)

        dock:SetScript("OnClick", function() options.onSwitchToNav() end)
        header.dock = dock
    end
    header:SetScript("OnEnter", function(sel)
        sel.bg:SetColorTexture(0.16, 0.15, 0.18, 0.95)
        for _, dot in ipairs(sel.dots) do
            dot:SetColorTexture(1, 0.88, 0.35, 1)
        end

        panel:ShowCollapsedTooltip(sel)
    end)

    header:SetScript("OnLeave", function(sel)
        sel.bg:SetColorTexture(0.1, 0.1, 0.13, 0.92)
        for _, dot in ipairs(sel.dots) do
            dot:SetColorTexture(0.72, 0.66, 0.52, 0.9)
        end

        if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
    end)

    header:SetScript("OnMouseDown", function(_, button) panel:StartDrag(button) end)
    header:SetScript("OnMouseUp", function(_, button)
        local moved = panel.dragMoved
        panel:StopDrag()
        if button == "LeftButton" and not moved then panel:ToggleCollapsed() end
    end)

    panel.header = header
    local scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", panel.pad, -(panel.headerH + panel.pad))
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -panel.pad, panel.pad)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    panel.scroll = scroll
    panel.content = content
    panel.measure = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ScalePanelFont(panel.measure, 0.72)
    panel.measure:Hide()
    panel.buttons = {}
    local function ClampScroll(value)
        local maxScroll = max(0, (content:GetHeight() or 0) - (scroll:GetHeight() or 0))

        return max(0, min(maxScroll, value or 0))
    end

    function panel:GetBounds()
        local viewW = parent:GetWidth() or 0
        local viewH = parent:GetHeight() or 0
        local boxW = self:GetWidth() or 0
        local boxH = self:GetHeight() or 0
        local m = self.margin
        local maxX = max(m, viewW - boxW - m)
        local maxY = max(m, viewH - boxH - m)

        return m, maxX, m, maxY
    end

    function panel:LoadPosition()
        if self.posRX ~= nil and self.posRY ~= nil then return end
        local saved = options.getPos and options.getPos() or nil
        if type(saved) == "table" and type(saved.rx) == "number" and type(saved.ry) == "number" then
            self.posRX = max(0, min(1, saved.rx))
            self.posRY = max(0, min(1, saved.ry))
        else
            self.posRX = 0
            self.posRY = 0.5
        end
    end

    function panel:SavePosition()
        if self.posRX == nil or self.posRY == nil or options.setPos == nil then return end
        options.setPos({
            rx = self.posRX,
            ry = self.posRY,
        })
    end

    function panel:ApplyPixelPosition(x, y, updateRatios)
        local minX, maxX, minY, maxY = self:GetBounds()
        local cx = max(minX, min(maxX, x))
        local cy = max(minY, min(maxY, y))
        self.posX = cx
        self.posY = cy
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", parent, "TOPLEFT", cx, -cy)
        if updateRatios then
            if maxX > minX then self.posRX = (cx - minX) / (maxX - minX) end
            if maxY > minY then self.posRY = (cy - minY) / (maxY - minY) end
        end
    end

    function panel:ApplyRatioPosition()
        self:LoadPosition()
        local minX, maxX, minY, maxY = self:GetBounds()
        local x = minX + self.posRX * (maxX - minX)
        local y = minY + self.posRY * (maxY - minY)
        self:ApplyPixelPosition(x, y, false)
    end

    function panel:OnDragUpdate()
        if not self.dragging or not IsMouseButtonDown("LeftButton") then
            self:StopDrag()

            return
        end

        local cx, cy = GetCursorPosition()
        local scale = parent:GetEffectiveScale()
        if scale == nil or scale <= 0 then scale = 1 end
        local dx = (cx - self.dragStartX) / scale
        local dy = (cy - self.dragStartY) / scale
        if not self.dragMoved and abs(dx) < 4 and abs(dy) < 4 then return end
        self.dragMoved = true
        self:ApplyPixelPosition(self.dragOriginX + dx, self.dragOriginY - dy, true)
    end

    function panel:StartDrag(button)
        if button ~= "LeftButton" then return end
        self:LoadPosition()
        if self.posX == nil or self.posY == nil then self:ApplyRatioPosition() end
        local cx, cy = GetCursorPosition()
        self.dragging = true
        self.dragMoved = false
        self.dragStartX = cx
        self.dragStartY = cy
        self.dragOriginX = self.posX or self.margin
        self.dragOriginY = self.posY or self.margin
        self:SetScript("OnUpdate", self.OnDragUpdate)
    end

    function panel:StopDrag()
        if not self.dragging then return end
        self.dragging = false
        self:SetScript("OnUpdate", nil)
        if self.dragMoved then self:SavePosition() end
    end

    panel:SetScript("OnMouseDown", function(sel, button) sel:StartDrag(button) end)
    panel:SetScript("OnMouseUp", function(sel) sel:StopDrag() end)
    panel:SetScript("OnHide", function(sel) sel:StopDrag() end)
    panel:SetScript("OnMouseWheel", function(_, delta)
        local step = panel.btnH + panel.gap
        scroll:SetVerticalScroll(ClampScroll(scroll:GetVerticalScroll() - delta * step))
    end)

    function panel:GetButton(index)
        local btn = self.buttons[index]
        if btn ~= nil then return btn end
        btn = CreateFrame("Button", nil, self.content)
        btn:SetHeight(self.btnH)
        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints(btn)
        btn.accent = btn:CreateTexture(nil, "ARTWORK")
        btn.accent:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
        btn.accent:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
        btn.accent:SetWidth(2)
        btn.accent:SetColorTexture(1, 0.82, 0, 1)
        btn.accent:Hide()
        btn.highlight = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.highlight:SetAllPoints(btn)
        btn.highlight:SetColorTexture(1, 1, 1, 0.14)
        btn.highlight:SetBlendMode("ADD")
        btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ScalePanelFont(btn.label, 0.72)
        btn.label:SetPoint("LEFT", btn, "LEFT", 5, 0)
        btn.label:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        btn.label:SetJustifyH("LEFT")
        btn.label:SetWordWrap(false)
        btn:SetScript("OnClick", function(sel)
            if sel.levelIndex and options.onSelect then options.onSelect(sel.levelIndex) end
        end)

        btn:SetScript("OnEnter", function(sel)
            if sel.fullLabel and sel.label.IsTruncated and sel.label:IsTruncated() then
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(sel.fullLabel, 1, 0.82, 0)
                GameTooltip:Show()
            end
        end)

        btn:SetScript("OnLeave", function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
        self.buttons[index] = btn

        return btn
    end

    function panel:ShowCollapsedTooltip(owner)
        if not self.collapsed or not self.activeLabel or self.activeLabel == "" then return end
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.activeLabel, 1, 0.82, 0)
        GameTooltip:Show()
    end

    function panel:LoadCollapsed()
        if self.collapsed ~= nil then return end
        self.collapsed = options.getCollapsed and options.getCollapsed() == true or false
    end

    function panel:SaveCollapsed()
        if options.setCollapsed ~= nil then options.setCollapsed(self.collapsed == true) end
    end

    function panel:UpdateCollapsedVisuals()
        local collapsed = self.collapsed == true
        self.header.divider:SetShown(not collapsed)
        self.header.toggle.vBar:SetShown(collapsed)
        self.scroll:SetShown(not collapsed)
        self:EnableMouseWheel(not collapsed)
    end

    function panel:SetCollapsed(collapsed)
        self.collapsed = collapsed == true
        self:SaveCollapsed()
        self:UpdateCollapsedVisuals()
        if not self.collapsed and GameTooltip and (GameTooltip:IsOwned(self.header) or GameTooltip:IsOwned(self.header.toggle)) then GameTooltip:Hide() end
        self:Layout()
    end

    function panel:ToggleCollapsed()
        self:LoadCollapsed()
        self:SetCollapsed(not self.collapsed)
    end

    function panel:Layout()
        local count = self.count or 0
        if count <= 0 then return end
        self:LoadCollapsed()
        self:UpdateCollapsedVisuals()
        local viewW = parent:GetWidth() or 400
        local viewH = parent:GetHeight() or 300
        local maxInnerW = max(60, viewW - self.margin * 2 - self.pad * 2)
        if self.collapsed then
            local boxW = min(self.collapsedWidth or 96, maxInnerW + self.pad * 2)
            self:SetSize(boxW, self.headerH + 2)
            self:ApplyRatioPosition()
            if options.getFrameLevel ~= nil then self:SetFrameLevel(options.getFrameLevel()) end

            return
        end

        local step = self.btnH + self.gap
        local contentH = count * self.btnH + max(0, count - 1) * self.gap
        local maxScrollH = max(self.btnH, viewH - self.margin * 2 - self.pad * 2 - self.headerH)
        local visibleH = min(contentH, maxScrollH)
        local innerW = min(self.innerWidth or 140, maxInnerW)
        self:SetSize(innerW + self.pad * 2, visibleH + self.pad * 2 + self.headerH)
        self.content:SetSize(innerW, contentH)
        for i = 1, count do
            local btn = self.buttons[i]
            if btn then
                btn:SetWidth(innerW)
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(i - 1) * step)
            end
        end

        local active = self.activeIndex or 1
        local activeTop = (active - 1) * step
        local activeBottom = activeTop + self.btnH
        local cur = self.scroll:GetVerticalScroll() or 0
        if activeTop < cur then
            cur = activeTop
        elseif activeBottom > cur + visibleH then
            cur = activeBottom - visibleH
        end

        self.scroll:SetVerticalScroll(ClampScroll(cur))
        self:ApplyRatioPosition()
        if options.getFrameLevel ~= nil then self:SetFrameLevel(options.getFrameLevel()) end
    end

    function panel:Refresh(levels, activeIndex)
        local count = levels and #levels or 0
        self.count = count
        self.activeIndex = activeIndex or 1
        self.activeLabel = nil
        local title = options.getTitle and options.getTitle() or "Floors"
        self.header.title:SetText(title)
        local maxW = 0
        for i = 1, count do
            local btn = self:GetButton(i)
            local text = options.getLabel and options.getLabel(levels, levels[i], i) or levels[i].name or tostring(i)
            btn.levelIndex = i
            btn.fullLabel = text
            btn.label:SetText(text)
            self.measure:SetText(text)
            local textW = self.measure:GetStringWidth() or 0
            if textW > maxW then maxW = textW end
            local active = i == self.activeIndex
            if active then
                self.activeLabel = text
                btn.bg:SetColorTexture(0.85, 0.68, 0.2, 0.28)
                btn.accent:Show()
                btn.label:SetTextColor(1, 0.88, 0.35)
            else
                btn.bg:SetColorTexture(0.14, 0.14, 0.17, 0.65)
                btn.accent:Hide()
                btn.label:SetTextColor(0.88, 0.88, 0.9)
            end

            btn:Show()
        end

        for i = count + 1, #self.buttons do
            self.buttons[i]:Hide()
        end

        self.measure:SetText(title)
        local titleW = self.measure:GetStringWidth() or 0
        local extraHeader = options.onSwitchToNav ~= nil and 12 or 0
        local headerW = titleW + 22 + extraHeader
        if headerW > maxW then maxW = headerW end
        self.collapsedWidth = max(54 + extraHeader, min(130, ceil(titleW) + 30 + extraHeader))
        self.innerWidth = max(68, min(130, ceil(maxW) + 12))
        self:Layout()
    end

    panel:Hide()

    return panel
end

function D4:CreateInstanceMap(provider)
    local map = {}
    local overlay = nil
    local levelButton = nil
    local navButton = nil
    local useNavMode = nil
    local hiddenFor = nil
    local leftPlayerMap = false
    local forced = nil
    local forcedMapID = nil
    local forcedIndex = 1
    local selected = {}
    local shownLevels = nil
    local shownIndex = nil
    local shownInstance = nil
    local lastKey = nil
    local mapPinSet = nil
    local mapPinKey = nil
    local cache = {}
    local view = {
        ["zoom"] = 1,
        ["x"] = 0,
        ["y"] = 0,
        ["baseWidth"] = 0,
        ["baseHeight"] = 0,
    }

    local Refresh = nil
    local posArrow = nil
    local groupLayer = nil
    local group = {}
    local autoFloor = {}
    local function GetDefaultIndex(levels)
        if D4.GetDefaultInstanceFloorIndex ~= nil then return D4:GetDefaultInstanceFloorIndex(levels) end
        return 1
    end

    local function HidePosArrow()
        if D4.HideInstancePosArrow ~= nil then D4:HideInstancePosArrow(posArrow, "D4InstanceMap") end
        if D4.HideInstanceGroupPins ~= nil then D4:HideInstanceGroupPins(groupLayer) end
        if group.list ~= nil then group.list:Hide() end
    end

    local function UpdatePosArrow(info)
        if overlay == nil or info == nil or overlay._muPlanShown == true then
            HidePosArrow()
            return
        end

        if D4.UpdateInstancePosArrow ~= nil then
            local enabled = provider.isPlayerPosEnabled == nil or provider.isPlayerPosEnabled()
            if enabled then
                if posArrow == nil then posArrow = D4:CreateInstancePosArrow(overlay, overlay:GetFrameLevel() + OVERLAY_ARROW_OFFSET) end
                local shown, pu, pv = D4:UpdateInstancePosArrow(posArrow, overlay.art, info.file, "D4InstanceMap", true)
                if mapPinSet ~= nil and mapPinSet.UpdateRouteProgress ~= nil then mapPinSet:UpdateRouteProgress(shown and pu or nil, shown and pv or nil) end
            else
                D4:HideInstancePosArrow(posArrow, "D4InstanceMap")
                if mapPinSet ~= nil and mapPinSet.UpdateRouteProgress ~= nil then mapPinSet:UpdateRouteProgress(nil, nil) end
            end
        end

        if D4.UpdateInstanceGroupPins ~= nil then
            local groupEnabled = provider.isGroupPosEnabled == nil or provider.isGroupPosEnabled()
            if groupEnabled then
                if groupLayer == nil then groupLayer = D4:CreateInstanceGroupLayer(overlay, overlay:GetFrameLevel() + OVERLAY_ARROW_OFFSET - 1) end
                groupLayer.level = overlay:GetFrameLevel() + OVERLAY_ARROW_OFFSET - 1
                D4:UpdateInstanceGroupPins(groupLayer, overlay.art, info.file, true)
            else
                D4:HideInstanceGroupPins(groupLayer)
            end
        end

        if group.Tick ~= nil then group.Tick() end
    end

    local function ApplyView()
        if overlay == nil then return end
        local width = view.baseWidth * view.zoom
        local height = view.baseHeight * view.zoom
        local maxX = max(0, (width - (overlay:GetWidth() or 0)) / 2)
        local maxY = max(0, (height - (overlay:GetHeight() or 0)) / 2)
        view.x = min(maxX, max(-maxX, view.x))
        view.y = min(maxY, max(-maxY, view.y))
        overlay.art:SetSize(width, height)
        overlay.art:ClearAllPoints()
        overlay.art:SetPoint("CENTER", overlay, "CENTER", view.x, view.y)
        D4:LayoutInstanceMapArt(overlay.art, width)
        if shownLevels ~= nil and shownIndex ~= nil then UpdatePosArrow(shownLevels[shownIndex]) end
    end

    local function ResetView()
        view.zoom = 1
        view.x = 0
        view.y = 0
        view.drag = nil
        if group.follow ~= nil then group.wantZoom = true end
    end

    group.FindPoint = function(member)
        if D4.FindInstanceMemberPoint == nil then return nil end
        return D4:FindInstanceMemberPoint(posArrow, groupLayer, member)
    end

    group.IsFollowing = function(member)
        return group.follow ~= nil and D4:IsSameInstanceMember(group.follow, member)
    end

    group.CenterOnPoint = function(ax, ay)
        if overlay == nil or ax == nil or ay == nil then return end
        local width, height = overlay.art:GetWidth() or 0, overlay.art:GetHeight() or 0
        if width <= 0 or height <= 0 then return end
        local maxX = max(0, (width - (overlay:GetWidth() or 0)) / 2)
        local maxY = max(0, (height - (overlay:GetHeight() or 0)) / 2)
        local x = min(maxX, max(-maxX, width / 2 - ax))
        local y = min(maxY, max(-maxY, -height / 2 - ay))
        if math.abs(x - view.x) < 0.5 and math.abs(y - view.y) < 0.5 then return end
        view.x = x
        view.y = y
        group.centering = true
        ApplyView()
        group.centering = nil
    end

    group.ZoomIn = function()
        if view.zoom > 1 then return end
        view.zoom = min(VIEW_MAX_ZOOM, 2)
        group.centering = true
        ApplyView()
        group.centering = nil
    end

    group.SetFollowing = function(member)
        group.follow = member and {
            ["isPlayer"] = member.isPlayer,
            ["name"] = member.name,
        } or nil
        group.wantZoom = member ~= nil
        if member == nil then return end
        local ax = group.FindPoint(group.follow)
        if ax ~= nil then
            group.wantZoom = false
            group.ZoomIn()
            group.CenterOnPoint(group.FindPoint(group.follow))
        end
    end

    group.CenterOn = function(member)
        if member == nil then return end
        group.follow = nil
        group.wantZoom = false
        if group.FindPoint(member) == nil then return end
        group.ZoomIn()
        group.CenterOnPoint(group.FindPoint(member))
    end

    group.GetFollowOffset = function()
        if group.follow == nil or overlay == nil then return nil end
        local ax, ay = group.FindPoint(group.follow)
        if ax == nil then return nil end
        local width, height = overlay.art:GetWidth() or 0, overlay.art:GetHeight() or 0
        return view.x - width / 2 + ax, view.y + height / 2 + ay
    end

    local function IsGroupListEnabled()
        return provider.isGroupListEnabled == nil or provider.isGroupListEnabled() ~= false
    end

    group.Tick = function()
        if overlay == nil or group.centering then return end
        if group.follow ~= nil and view.drag == nil then
            local ax, ay = group.FindPoint(group.follow)
            if ax ~= nil then
                if group.wantZoom then
                    group.wantZoom = false
                    group.ZoomIn()
                    ax, ay = group.FindPoint(group.follow)
                end
                group.CenterOnPoint(ax, ay)
            end
        end
        if D4.CreateInstanceGroupList == nil or not IsGroupListEnabled() then
            if group.list ~= nil then
                group.list.updatedAt = nil
                group.list:Hide()
            end
            return
        end
        if group.list == nil then
            group.list = D4:CreateInstanceGroupList(overlay, overlay:GetFrameLevel() + OVERLAY_ARROW_OFFSET + 20, {
                ["findPoint"] = group.FindPoint,
                ["isFollowing"] = group.IsFollowing,
                ["setFollowing"] = group.SetFollowing,
                ["centerOn"] = group.CenterOn,
            })
        end
        group.list:Update(false)
    end

    local function GetCursorOffset()
        local scale = overlay:GetEffectiveScale()
        local centerX, centerY = overlay:GetCenter()
        if scale == nil or scale <= 0 or centerX == nil then return nil end
        local cursorX, cursorY = GetCursorPosition()
        return cursorX / scale - centerX, cursorY / scale - centerY
    end

    local function OnOverlayWheel(_, delta)
        if overlay ~= nil and overlay._muPlanShown == true and overlay._muOnWheel ~= nil then
            overlay._muOnWheel(delta)
            return
        end

        local zoom = min(VIEW_MAX_ZOOM, max(1, view.zoom * VIEW_WHEEL_FACTOR ^ delta))
        if zoom == view.zoom then return end
        local dx, dy = group.GetFollowOffset()
        if dx == nil then dx, dy = GetCursorOffset() end
        if dx ~= nil then
            local factor = zoom / view.zoom
            view.x = dx - (dx - view.x) * factor
            view.y = dy - (dy - view.y) * factor
        end

        view.zoom = zoom
        ApplyView()
    end

    local function OnOverlayMouseDown(_, button)
        if button ~= "LeftButton" or view.zoom <= 1 then return end
        local dx, dy = GetCursorOffset()
        if dx == nil then return end
        view.drag = {dx, dy, view.x, view.y}
    end

    local function OnOverlayUpdate()
        local drag = view.drag
        if drag == nil then return end
        if not IsMouseButtonDown("LeftButton") then
            view.drag = nil
            return
        end

        local dx, dy = GetCursorOffset()
        if dx == nil then return end
        local moved = math.abs(dx - drag[1]) > 3 or math.abs(dy - drag[2]) > 3
        if moved then drag[5] = true end
        if group.follow ~= nil then
            if not moved then return end
            group.follow = nil
            if group.list ~= nil and IsGroupListEnabled() then group.list:Update(true) end
        end

        view.x = drag[3] + dx - drag[1]
        view.y = drag[4] + dy - drag[2]
        ApplyView()
    end
    local function GetLevels(instanceMapID)
        if instanceMapID == nil then return nil end
        if cache[instanceMapID] == nil then cache[instanceMapID] = provider.getLevels(instanceMapID) or false end
        return cache[instanceMapID] or nil
    end

    local wingCache = {}
    local function LevelGroup(level)
        return level.inst or level.instance
    end

    local function FilterWing(levels, instanceMapID)
        if levels == nil or #levels < 2 then return levels end
        local first = LevelGroup(levels[1])
        local multi = false
        for i = 2, #levels do
            if LevelGroup(levels[i]) ~= first then
                multi = true
                break
            end
        end

        if not multi then return levels end
        local cached = wingCache[instanceMapID]
        local wing = nil
        local wingID = provider.getWing ~= nil and provider.getWing(instanceMapID) or nil
        if wingID ~= nil then
            for _, level in ipairs(levels) do
                if type(level.inst) == "table" and level.inst.id == wingID then
                    wing = LevelGroup(level)
                    break
                end
            end
        end

        if wing == nil and instanceMapID ~= 229 then
            local keyGroup = {}
            local keyShared = {}
            for _, level in ipairs(levels) do
                local k = tostring(level.key)
                local g = LevelGroup(level)
                if keyGroup[k] == nil then
                    keyGroup[k] = g
                elseif keyGroup[k] ~= g then
                    keyShared[k] = true
                end
            end

            local playerMapID = GetPlayerMapID()
            if playerMapID ~= nil then
                local target = tostring(playerMapID)
                if not keyShared[target] and keyGroup[target] ~= nil then
                    wing = keyGroup[target]
                end
            end

            if wing == nil and D4.FindBestInstanceLevelForPosition ~= nil then
                local bestLevel = D4:FindBestInstanceLevelForPosition(levels, 0.02)
                if bestLevel ~= nil and not keyShared[tostring(bestLevel.key)] then wing = LevelGroup(bestLevel) end
            elseif wing == nil and D4.IsInstancePositionInArt ~= nil then
                for _, level in ipairs(levels) do
                    if not keyShared[tostring(level.key)] and D4:IsInstancePositionInArt(level.file, 0.02) then
                        wing = LevelGroup(level)
                        break
                    end
                end
            end
        end

        if wing == nil then return cached ~= nil and cached.levels or levels end
        if cached ~= nil and cached.group == wing and cached.source == levels then return cached.levels end
        local out = {}
        for _, level in ipairs(levels) do
            if LevelGroup(level) == wing then tinsert(out, level) end
        end

        if cached ~= nil and cached.group ~= wing then
            selected[instanceMapID] = nil
            if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
        end
        wingCache[instanceMapID] = {
            ["group"] = wing,
            ["source"] = levels,
            ["levels"] = out,
        }

        return out
    end

    local function GetInstanceArt()
        if provider.isDisabled ~= nil and provider.isDisabled() then return nil end
        local _, _, _, _, _, _, _, instanceMapID = GetInstanceInfo()
        return FilterWing(GetLevels(instanceMapID), instanceMapID), instanceMapID
    end

    local function GetLabel(levels, level)
        return provider.getLabel(levels, level) or ""
    end

    local function ClearForced()
        forced = nil
        forcedMapID = nil
        forcedIndex = 1
    end

    local function SelectLevel(index, isAuto)
        if not isAuto and D4.MarkInstanceFloorManual ~= nil then D4:MarkInstanceFloorManual(autoFloor) end
        if forced ~= nil then
            forcedIndex = index
        elseif shownInstance ~= nil then
            selected[shownInstance] = index
        end

        Refresh()
    end

    local function StepLevel(delta)
        if shownLevels == nil or shownIndex == nil then return end
        local index = shownIndex + delta
        if index < 1 or index > #shownLevels then return end
        SelectLevel(index)
    end

    local function IsNavMode()
        if useNavMode == nil then
            useNavMode = provider.getLevelUseNav ~= nil and provider.getLevelUseNav() == true or false
        end
        return useNavMode == true
    end

    local function HideLevelControls()
        if levelButton ~= nil then levelButton:Hide() end
        if navButton ~= nil then navButton:Hide() end
    end

    local function SetNavMode(enabled)
        useNavMode = enabled == true
        if provider.setLevelUseNav ~= nil then provider.setLevelUseNav(useNavMode) end
        lastKey = nil
        HideLevelControls()
        Refresh()
    end

    local function GetSwitchToWidgetLabel()
        return provider.getLevelToWidgetLabel and provider.getLevelToWidgetLabel() or "Switch to Floors widget"
    end

    local confirmDialog = nil
    local function EnsureConfirmDialog()
        if confirmDialog ~= nil then return confirmDialog end
        local dialog = CreateFrame("Frame", nil, UIParent)
        dialog:SetFrameStrata("DIALOG")
        dialog:SetSize(340, 108)
        dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        dialog:SetClampedToScreen(true)
        dialog:EnableMouse(true)
        dialog:SetToplevel(true)
        ApplyHudChrome(dialog, 0.94)
        dialog.text = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        dialog.text:SetPoint("TOPLEFT", dialog, "TOPLEFT", 16, -18)
        dialog.text:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -16, -18)
        dialog.text:SetJustifyH("CENTER")
        dialog.text:SetWordWrap(true)
        dialog.yes = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
        dialog.yes:SetSize(104, 24)
        dialog.yes:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -6, 14)
        dialog.yes:SetText(YES or OKAY or "Yes")
        dialog.yes:SetScript("OnClick", function()
            local target = dialog.pendingToNav
            dialog:Hide()
            if target ~= nil then SetNavMode(target) end
        end)
        dialog.no = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
        dialog.no:SetSize(104, 24)
        dialog.no:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 6, 14)
        dialog.no:SetText(NO or CANCEL or "No")
        dialog.no:SetScript("OnClick", function() dialog:Hide() end)
        dialog:Hide()
        confirmDialog = dialog
        return dialog
    end

    local function RequestSwitchMode(toNav)
        local text = toNav and (provider.getLevelToNavConfirm and provider.getLevelToNavConfirm() or "Move the Floors selector to the map navigation bar?") or (provider.getLevelToWidgetConfirm and provider.getLevelToWidgetConfirm() or "Switch the floor selector to the floating Floors widget?")
        local dialog = EnsureConfirmDialog()
        dialog.pendingToNav = toNav == true
        dialog.text:SetText(text)
        local textHeight = dialog.text.GetStringHeight and dialog.text:GetStringHeight() or 14
        dialog:SetHeight(max(104, floor(textHeight + 0.5) + 74))
        dialog:ClearAllPoints()
        dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        dialog:Show()
        dialog:Raise()
    end

    local function SetupLevelMenu(dropdown)
        if dropdown == nil or dropdown.SetupMenu == nil then return end
        dropdown:SetupMenu(function(_, root)
            local levels = shownLevels
            if levels == nil then return end
            for i, level in ipairs(levels) do
                root:CreateRadio(GetLabel(levels, level), function() return shownIndex == i end, function() SelectLevel(i) end)
            end
            if #levels > 1 then
                root:CreateDivider()
                root:CreateButton(GetSwitchToWidgetLabel(), function() RequestSwitchMode(false) end)
            end
        end)
    end

    local function OpenLevelMenu(owner)
        local levels = shownLevels
        if levels == nil then return end
        local entries = {}
        for i, level in ipairs(levels) do
            tinsert(entries, {
                ["text"] = GetLabel(levels, level),
                ["checked"] = function() return shownIndex == i end,
                ["func"] = function() SelectLevel(i) end,
            })
        end
        if #levels > 1 then
            tinsert(entries, {
                ["divider"] = true,
            })
            tinsert(entries, {
                ["text"] = GetSwitchToWidgetLabel(),
                ["func"] = function() RequestSwitchMode(false) end,
            })
        end

        D4:ShowContextMenu(PrepareHighLevelMenuOwner(owner, overlay), entries)
    end

    local function CreateStepperControl(container)
        local control = CreateFrame("Frame", nil, container, "SettingsDropdownWithButtonsTemplate")
        control:SetWidth(LEVEL_BUTTON_WIDTH + LEVEL_STEPPER_PAD)
        if control.Dropdown then control.Dropdown:SetWidth(LEVEL_BUTTON_WIDTH) end
        local steppers = D4:SetupDropdownSteppers(control, function() StepLevel(-1) end, function() StepLevel(1) end, true)
        local function UpdateSteppers()
            local count = shownLevels and #shownLevels or 0
            local index = shownIndex or 1
            steppers:SetEnabled(index > 1, index < count)
        end

        SetupLevelMenu(control.Dropdown)
        function control:SetLabel(text)
            D4:SetDropdownText(self.Dropdown, text)
            UpdateSteppers()
            if C_Timer then C_Timer.After(0, UpdateSteppers) end
        end

        control:HookScript("OnShow", UpdateSteppers)
        return control
    end

    local function CreateNavButton(navBar)
        local button = CreateFrame("Button", nil, navBar, "NavButtonTemplate")
        button.listFunc = function() return nil end
        local arrow = button.MenuArrowButton
        button:RegisterForClicks("LeftButtonUp")
        button:SetScript("OnClick", function(sel)
            if arrow ~= nil and arrow.OpenMenu ~= nil then
                arrow:OpenMenu()
            else
                OpenLevelMenu(sel)
            end
        end)

        if arrow ~= nil and arrow.SetupMenu == nil then
            arrow:SetScript("OnClick", function() OpenLevelMenu(button) end)
        end
        if NavBar_ButtonOnEnter ~= nil then button:SetScript("OnEnter", NavBar_ButtonOnEnter) end
        if NavBar_ButtonOnLeave ~= nil then button:SetScript("OnLeave", NavBar_ButtonOnLeave) end
        button:HookScript("OnShow", function() SetupLevelMenu(arrow) end)
        SetupLevelMenu(arrow)
        if button.selected ~= nil then button.selected:Show() end
        function button:Reanchor()
            local list = navBar.navList
            local last = list[#list]
            if last == nil then return end
            local hasMenu = shownLevels ~= nil and #shownLevels > 1
            local extra = hasMenu and NAV_BUTTON_EXTRA or NAV_BUTTON_PLAIN
            if arrow ~= nil then arrow:SetShown(hasMenu) end
            if self:IsEnabled() ~= hasMenu then self:SetEnabled(hasMenu) end
            local space = (navBar:GetRight() or 0) - (last:GetRight() or 0) - extra
            local width = min(self.textWidth or 0, max(space, NAV_BUTTON_MIN_TEXT))
            self.text:SetWidth(width)
            self:SetWidth(width + extra)
            if self.anchor ~= last then
                self.anchor = last
                self:ClearAllPoints()
                self:SetPoint("LEFT", last, "RIGHT", 0, 0)
            end

            self:SetFrameLevel(max(navBar:GetFrameLevel(), last:GetFrameLevel() - 1))
        end

        function button:SetLabel(text)
            self.text:SetWidth(0)
            self:SetText(text)
            self.textWidth = self.text:GetStringWidth()
            self:Reanchor()
        end

        button:Hide()
        return button
    end

    local function ToggleOverlay()
        if overlay ~= nil and overlay:IsShown() and provider.getReturnMapID ~= nil then
            local info = shownLevels ~= nil and shownLevels[shownIndex] or nil
            local mapID = provider.getReturnMapID(info)
            if mapID ~= nil and (C_Map ~= nil and C_Map.OpenWorldMap ~= nil or WorldMapFrame.SetMapID ~= nil) then
                hiddenFor = shownInstance or select(2, GetInstanceArt())
                ClearForced()
                overlay:Hide()
                HideLevelControls()
                mapPinKey = nil
                if mapPinSet ~= nil then mapPinSet:Hide() end
                if overlay.toolbar ~= nil then overlay.toolbar:Hide() end
                if not (InCombatLockdown ~= nil and InCombatLockdown()) and (WorldMapFrame.GetMapID == nil or WorldMapFrame:GetMapID() ~= mapID) then
                    if C_Map ~= nil and C_Map.OpenWorldMap ~= nil then
                        C_Map.OpenWorldMap(mapID)
                    elseif WorldMapFrame.SetMapID ~= nil then
                        WorldMapFrame:SetMapID(mapID)
                    end
                end
                Refresh()
                if provider.onReturn ~= nil then provider.onReturn(info) end
                return
            end
        end

        if forced ~= nil then
            ClearForced()
            Refresh()
            return
        end

        local levels, instanceMapID = GetInstanceArt()
        if levels == nil then return end
        if hiddenFor == instanceMapID then
            if provider.keepShown ~= nil and provider.keepShown() then return end
            hiddenFor = nil
        else
            hiddenFor = instanceMapID
        end

        Refresh()
    end

    local function TryCalibrationClick(frame, button)
        if frame ~= overlay or button ~= "LeftButton" or not IsShiftKeyDown() or overlay._muPlanShown == true then return false end
        if D4.IsInstanceCalibrating == nil or not D4:IsInstanceCalibrating() then return false end
        local info = shownLevels ~= nil and shownIndex ~= nil and shownLevels[shownIndex] or nil
        local art = overlay.art
        local left, top = art:GetLeft(), art:GetTop()
        local width, height = art:GetWidth(), art:GetHeight()
        local scale = art:GetEffectiveScale()
        if info == nil or left == nil or top == nil or width == nil or width <= 0 or height == nil or height <= 0 or scale == nil or scale <= 0 then return false end
        local cx, cy = GetCursorPosition()
        D4:AddInstanceCalibrationPoint(info.file, (cx / scale - left) / width, (top - cy / scale) / height)
        UpdatePosArrow(info)
        return true
    end

    local function TryDebugCanvasClick(frame, button)
        if frame ~= overlay or provider.onCanvasClick == nil or overlay._muPlanShown == true then return false end
        local info = shownLevels ~= nil and shownIndex ~= nil and shownLevels[shownIndex] or nil
        local art = overlay.art
        local left, top = art:GetLeft(), art:GetTop()
        local width, height = art:GetWidth(), art:GetHeight()
        local scale = art:GetEffectiveScale()
        if info == nil or left == nil or top == nil or width == nil or width <= 0 or height == nil or height <= 0 or scale == nil or scale <= 0 then return false end
        local cx, cy = GetCursorPosition()
        local u = (cx / scale - left) / width
        local v = (top - cy / scale) / height
        if u < 0 or u > 1 or v < 0 or v > 1 then return false end
        return provider.onCanvasClick(info, u, v, button) == true
    end

    local function OnCanvasMouseUp(frame, button)
        local dragged = button == "LeftButton" and view.drag ~= nil and view.drag[5] == true
        if button == "LeftButton" then view.drag = nil end
        if TryCalibrationClick(frame, button) then return end
        if not dragged and TryDebugCanvasClick(frame, button) then return end
        if button ~= "RightButton" then return end
        ToggleOverlay()
    end

    local function FindLevelIndex(levels, key)
        if key == nil then return nil end
        local keyStr = tostring(key)
        for index, level in ipairs(levels or {}) do
            if level.key == key or tostring(level.key) == keyStr then return index end
            if type(level.file) == "string" then
                local stem = strmatch(level.file, "([^\\/]+)$")
                if stem ~= nil and gsub(stem, "%.[^%.]+$", "") == keyStr then return index end
            end
        end

        return nil
    end

    local function AddStandaloneNpcTooltip(tooltip, row)
        tooltip:SetText(row[5] or format("NPC %s", tostring(row[4] or "?")), 1, 0.82, 0)
        local _, _, _, entries = D4:GetInstanceNpcPinState(row)
        local turnInLabel = provider.getQuestTurnInLabel and provider.getQuestTurnInLabel() or (D4.Trans ~= nil and D4:Trans("LID_QUESTTURNIN")) or "Turn in"
        local objTrans = D4.Trans ~= nil and D4:Trans("LID_QUESTOBJECTIVE") or nil
        local objectiveLabel = (type(objTrans) == "string" and objTrans ~= "" and objTrans ~= "LID_QUESTOBJECTIVE") and objTrans or "Objective"
        local shown = 0
        for _, item in ipairs(entries or {}) do
            local title = C_QuestLog ~= nil and C_QuestLog.GetTitleForQuestID ~= nil and C_QuestLog.GetTitleForQuestID(item.id)
            if type(title) ~= "string" or title == "" then title = item.name or tostring(item.id) end
            local level = type(item.level) == "number" and item.level or 0
            local titleText = level > 0 and format("[%d] %s", level, title) or title
            if item.hasEnd then
                if shown > 0 then tooltip:AddLine(" ") end
                tooltip:AddLine(format("  %s: %s", turnInLabel, titleText), 0.25, 1, 0.25, true)
                shown = shown + 1
            end
            if item.hasStart then
                if shown > 0 then tooltip:AddLine(" ") end
                local color = level > 0 and GetQuestDifficultyColor and GetQuestDifficultyColor(level) or nil
                local r, g, b = color and color.r or 1, color and color.g or 0.82, color and color.b or 0
                tooltip:AddLine("  " .. titleText, r, g, b, true)
                shown = shown + 1
            end
            if item.hasObjective then
                if shown > 0 then tooltip:AddLine(" ") end
                tooltip:AddLine(format("  %s: %s", objectiveLabel, titleText), 0.6, 0.9, 1, true)
                shown = shown + 1
            end
            if C_QuestLog ~= nil and C_QuestLog.RequestLoadQuestByID ~= nil then pcall(C_QuestLog.RequestLoadQuestByID, item.id) end
        end
        if row.hint ~= nil and row.hint ~= "" then
            if shown > 0 then tooltip:AddLine(" ") end
            tooltip:AddLine(row.hint, 0.6, 0.9, 1, true)
        end
    end

    local function OnMapPinEnter(pin)
        local row = pin.row
        if row == nil then return end
        GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
        if row[1] == "boss" then
            GameTooltip:SetText(provider.getBossName and provider.getBossName(row) or row[5] or "")
            if type(row[6]) == "number" then
                GameTooltip:AddLine((row[6] >= 999 or row[6] <= 0) and format("%s ??", LEVEL or "Level") or format("%s %d", LEVEL or "Level", row[6]), 1, 1, 1)
            end
            if provider.addBossTooltipLines ~= nil then provider.addBossTooltipLines(GameTooltip, row) end
            if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
            local hint = provider.getBossHint and provider.getBossHint(row)
            if hint then GameTooltip:AddLine(hint, 0.6, 0.6, 0.6) end
        elseif row[1] == "item" then
            if GameTooltip.SetItemByID ~= nil then
                GameTooltip:SetItemByID(row[4])
            else
                GameTooltip:SetHyperlink("item:" .. row[4])
            end
            if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
        elseif row[1] == "npc" then
            if provider.showNpcTooltip ~= nil then
                provider.showNpcTooltip(GameTooltip, row)
            else
                AddStandaloneNpcTooltip(GameTooltip, row)
            end
        elseif row[1] == "queststart" or row[1] == "questend" then
            GameTooltip:SetText(provider.getQuestName and provider.getQuestName(row) or row[5] or "")
            local text = provider.getQuestKindText and provider.getQuestKindText(row)
            if text then GameTooltip:AddLine(text, 1, 0.82, 0) end
            if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
        elseif row[1] == "marker" or row[1] == "objective" then
            if row.label ~= nil and row.label ~= "" then
                GameTooltip:SetText(row.label)
                if row.tip ~= nil and row.tip ~= "" then GameTooltip:AddLine(row.tip, 1, 1, 1, true) end
            elseif row.tip ~= nil and row.tip ~= "" then
                GameTooltip:SetText(row.tip)
            else
                local fallbackTitle = row[1] == "objective" and (provider.getQuestName and provider.getQuestName(row) or row.questName) or " "
                GameTooltip:SetText(fallbackTitle ~= "" and fallbackTitle or " ")
            end
            if row.quest ~= nil then
                local qid = type(row.quest) == "number" and row.quest or (type(row.quest) == "table" and row.quest[1] or nil)
                local questName = provider.getQuestName and provider.getQuestName(row) or nil
                if (questName == nil or questName == "") and type(qid) == "number" and C_QuestLog ~= nil and C_QuestLog.GetTitleForQuestID ~= nil then
                    questName = C_QuestLog.GetTitleForQuestID(qid)
                end
                if questName == nil or questName == "" then questName = row.questName end
                if questName ~= nil and questName ~= "" then GameTooltip:AddLine(questName, 1, 0.82, 0, true) end
            end
            if row.hint ~= nil and row.hint ~= "" then GameTooltip:AddLine(row.hint, 0.6, 0.9, 1, true) end
        elseif row[1] == "level" then
            local levelLabel = GetLabel(shownLevels, shownLevels[pin.level]) or ""
            local pairLabel = D4.GetInstanceLevelPairLabel ~= nil and D4:GetInstanceLevelPairLabel(row[2], row[3], row.pair) or nil
            GameTooltip:SetText(pairLabel ~= nil and pairLabel .. ": " .. levelLabel or levelLabel)
            local hint = provider.getLevelHint and provider.getLevelHint()
            if hint then GameTooltip:AddLine(hint, 0.6, 0.6, 0.6) end
        else
            GameTooltip:SetText(provider.getEntranceText and provider.getEntranceText(row) or "")
            local hint = provider.getEntranceHint and provider.getEntranceHint(row)
            if hint then GameTooltip:AddLine(hint, 0.6, 0.6, 0.6) end
        end

        GameTooltip:Show()
    end

    local function OnMapPinLeave(pin)
        if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    end

    local function OnMapPinMouseUp(pin, button)
        if not pin:IsMouseOver() then return end
        if provider.onPinClick ~= nil and provider.onPinClick(pin, button) == true then return end
        if button == "RightButton" then
            ToggleOverlay()
            return
        end

        local row = pin.row
        if button ~= "LeftButton" or row == nil then return end
        if row[1] == "level" then
            OnMapPinLeave(pin)
            SelectLevel(pin.level)
        elseif row[1] == "boss" and provider.onBossClick ~= nil then
            local info = shownLevels ~= nil and shownLevels[shownIndex] or nil
            if info == nil then return end
            OnMapPinLeave(pin)
            provider.onBossClick(info, row)
        end
    end

    local function HideMapPins()
        if mapPinKey == nil then
            if overlay ~= nil and overlay.toolbar ~= nil then overlay.toolbar:Hide() end
            return
        end
        mapPinKey = nil
        if mapPinSet ~= nil then mapPinSet:Hide() end
        if overlay ~= nil and overlay.toolbar ~= nil then overlay.toolbar:Hide() end
    end

    local function UpdateCreditPill(text)
        if overlay == nil or overlay.creditPill == nil then return end
        local hasText = text ~= nil and text ~= ""
        overlay.creditText = hasText and text or nil
        if hasText then
            overlay.credit:SetText(text)
            local textW = ceil(overlay.credit:GetStringWidth() or 0)
            overlay.creditPill:SetSize(max(40, textW + 16), 20)
        else
            overlay.credit:SetText("")
        end

        overlay.creditPill:SetShown(hasText and overlay._muPlanShown ~= true)
    end

    local function TranslateText(key, fallback)
        if D4.Trans ~= nil then
            local text = D4:Trans(key)
            if type(text) == "string" and text ~= "" and text ~= key then return text end
        end
        return fallback
    end

    local function IsToolbarEnabled()
        return provider.isToolbarEnabled == nil or provider.isToolbarEnabled() ~= false
    end

    local function HasExternalMenuButton()
        return provider.hasExternalMenuButton ~= nil and provider.hasExternalMenuButton() == true
    end

    local function GetMenuIconMarkup(kind)
        if kind == "boss" then
            return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcons:14:14:0:0:64:64:48:64:16:32|t "
        elseif kind == "item" then
            return "|TInterface\\Icons\\INV_Misc_Bag_10:14:14:0:0:64:64:5:59:5:59|t "
        elseif kind == "quest" then
            return "|TInterface\\GossipFrame\\AvailableQuestIcon:14:14|t "
        elseif kind == "entrance" then
            if C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo("Dungeon") ~= nil then
                return "|A:Dungeon:14:14|a "
            end
            return "|TInterface\\Icons\\INV_Misc_Bone_Skull_02:14:14|t "
        elseif kind == "level" then
            if C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo("CaveUnderground-Up") ~= nil then
                return "|A:CaveUnderground-Up:14:14|a "
            end
            return "|TInterface\\Icons\\INV_Misc_Map_01:14:14|t "
        elseif kind == "minimap" then
            return "|TInterface\\Minimap\\Tracking\\None:14:14:0:0:64:64:5:59:5:59|t "
        end
        return ""
    end

    local function RefreshMenuResponse()
        return MenuResponse ~= nil and MenuResponse.Refresh or nil
    end

    local function AddRouteMenuEntry(entries)
        if provider.setRouteEnabled == nil then return end
        local curLevel = shownLevels ~= nil and shownIndex ~= nil and shownLevels[shownIndex] or nil
        local curInst = curLevel ~= nil and (type(curLevel.inst) == "table" and curLevel.inst.id or curLevel.instanceID) or shownInstance
        local instRoutes = curInst ~= nil and D4.InstanceRoute ~= nil and D4.InstanceRoute:GetRoutes(curInst) or {}
        if #instRoutes == 0 then return end
        tinsert(entries, {
            ["text"] = TranslateText("LID_SHOWINSTANCEROUTE", "Show dungeon route"),
            ["keepOpen"] = true,
            ["checked"] = function() return provider.isRouteEnabled == nil or provider.isRouteEnabled() ~= false end,
            ["func"] = function()
                provider.setRouteEnabled(not (provider.isRouteEnabled == nil or provider.isRouteEnabled() ~= false))
                mapPinKey = nil
                Refresh()
                return RefreshMenuResponse()
            end,
        })
    end

    local function BuildMenuEntries(includeSettings)
        local entries = {
            {
                ["title"] = true,
                ["text"] = TranslateText("LID_INSTANCEMAPS", "Dungeon & raid maps"),
            },
        }

        if provider.isToolbarEnabled ~= nil and provider.setToolbarEnabled ~= nil then
            tinsert(entries, {
                ["text"] = TranslateText("LID_INSTANCEMAPTOOLBAR", "Dungeon map toolbar"),
                ["keepOpen"] = true,
                ["checked"] = function() return IsToolbarEnabled() end,
                ["func"] = function()
                    provider.setToolbarEnabled(not IsToolbarEnabled())
                    mapPinKey = nil
                    Refresh()
                    return RefreshMenuResponse()
                end,
            })
        end

        if D4.CreateInstanceGroupList ~= nil and provider.isGroupListEnabled ~= nil and provider.setGroupListEnabled ~= nil then
            tinsert(entries, {
                ["text"] = TranslateText("LID_INSTANCEMAPGROUPLIST", "Party member list"),
                ["keepOpen"] = true,
                ["checked"] = function() return IsGroupListEnabled() end,
                ["func"] = function()
                    provider.setGroupListEnabled(not IsGroupListEnabled())
                    if group.list ~= nil then group.list.updatedAt = nil end
                    Refresh()
                    return RefreshMenuResponse()
                end,
            })
        end

        if overlay ~= nil and overlay._muMinimapToggle ~= nil and overlay._muIsMinimapOn ~= nil then
            local label = overlay._muMinimapLabel ~= nil and overlay._muMinimapLabel() or TranslateText("LID_MINIMAPVIEW", "Minimap view")
            tinsert(entries, {
                ["text"] = GetMenuIconMarkup("minimap") .. label,
                ["keepOpen"] = true,
                ["checked"] = function() return overlay ~= nil and overlay._muIsMinimapOn ~= nil and overlay._muIsMinimapOn() == true end,
                ["func"] = function()
                    if overlay ~= nil and overlay._muMinimapToggle ~= nil then overlay._muMinimapToggle() end
                    return RefreshMenuResponse()
                end,
            })
        end

        local pinDefs = {
            {"boss", "LID_SHOWBOSSPINS", "Show boss pins"},
            {"item", "LID_SHOWQUESTITEMPINS", "Show quest item pins"},
            {"quest", "LID_SHOWQUESTPINS", "Show quest pins"},
            {"entrance", "LID_SHOWENTRANCEPINS", "Show entrance pins"},
            {"level", "LID_SHOWLEVELPINS", "Show level transition pins"},
        }
        if provider.setPinEnabled ~= nil then
            tinsert(entries, {["divider"] = true})
            for _, def in ipairs(pinDefs) do
                local kind = def[1]
                tinsert(entries, {
                    ["text"] = GetMenuIconMarkup(kind) .. TranslateText(def[2], def[3]),
                    ["keepOpen"] = true,
                    ["checked"] = function() return provider.isPinEnabled == nil or provider.isPinEnabled(kind) ~= false end,
                    ["func"] = function()
                        local enabled = provider.isPinEnabled == nil or provider.isPinEnabled(kind) ~= false
                        provider.setPinEnabled(kind, not enabled)
                        mapPinKey = nil
                        Refresh()
                        return RefreshMenuResponse()
                    end,
                })
                if kind == "boss" and provider.setPatrolEnabled ~= nil then
                    tinsert(entries, {
                        ["text"] = TranslateText("LID_ANIMATEPATROLBOSSES", "Animate patrolling boss pins"),
                        ["keepOpen"] = true,
                        ["checked"] = function() return provider.isPatrolEnabled == nil or provider.isPatrolEnabled() ~= false end,
                        ["func"] = function()
                            local enabled = provider.isPatrolEnabled == nil or provider.isPatrolEnabled() ~= false
                            provider.setPatrolEnabled(not enabled)
                            mapPinKey = nil
                            Refresh()
                            return RefreshMenuResponse()
                        end,
                    })
                end
                if kind == "boss" then AddRouteMenuEntry(entries) end
            end
        end

        if provider.getBossScale ~= nil and provider.setBossScale ~= nil then
            local presets = {50, 60, 75, 100, 125, 150}
            local children = {}
            for _, pct in ipairs(presets) do
                local value = pct / 100
                tinsert(children, {
                    ["text"] = format("%d%%", pct),
                    ["radio"] = true,
                    ["keepOpen"] = true,
                    ["checked"] = function() return abs((provider.getBossScale() or 1) - value) < 0.02 end,
                    ["func"] = function()
                        provider.setBossScale(value)
                        if overlay ~= nil and overlay.toolbar ~= nil and overlay.toolbar.bossScale ~= nil then
                            overlay.toolbar.bossScale:SetValue(value)
                        end
                        mapPinKey = nil
                        Refresh()
                        return RefreshMenuResponse()
                    end,
                })
            end
            local curPct = floor((provider.getBossScale() or 1) * 100 + 0.5)
            tinsert(entries, {["divider"] = true})
            tinsert(entries, {
                ["text"] = provider.getBossScaleText ~= nil and provider.getBossScaleText(curPct) or format("Boss pins: %d%%", curPct),
                ["children"] = children,
            })
        end

        if includeSettings and provider.onOpenSettings ~= nil then
            tinsert(entries, {["divider"] = true})
            tinsert(entries, {
                ["text"] = TranslateText("LID_OPENSETTINGS", "Open settings"),
                ["func"] = function() provider.onOpenSettings() end,
            })
        end

        return entries
    end

    local overlayMenuDropdown = nil
    local function AddModernOverlayEntry(root, entry)
        if entry.divider then
            root:CreateDivider()
            return
        end
        if entry.title then
            root:CreateTitle(entry.text)
            return
        end
        local element
        if entry.checked ~= nil and entry.radio then
            element = root:CreateRadio(entry.text, entry.checked, entry.func)
        elseif entry.checked ~= nil then
            element = root:CreateCheckbox(entry.text, entry.checked, entry.func)
        else
            element = root:CreateButton(entry.text, entry.func)
        end
        if element ~= nil and entry.children ~= nil then
            for _, child in ipairs(entry.children) do
                AddModernOverlayEntry(element, child)
            end
        end
    end

    local function ShowOverlayMenu(owner, entries)
        if entries == nil or #entries == 0 then return end
        local useCustom = (D4.ShouldUseCustomContextMenu ~= nil and D4:ShouldUseCustomContextMenu()) or (D4.IsGamepadUI ~= nil and D4:IsGamepadUI()) or (D4.IsForever ~= nil and D4:IsForever())
        if useCustom and D4.ShowCustomContextMenu ~= nil then
            D4:ShowCustomContextMenu(owner, entries)
            return
        end
        if MenuUtil ~= nil and MenuUtil.CreateContextMenu ~= nil then
            MenuUtil.CreateContextMenu(PrepareHighLevelMenuOwner(owner, overlay), function(_, root)
                for _, entry in ipairs(entries) do
                    AddModernOverlayEntry(root, entry)
                end
            end)
            return
        end
        if UIDropDownMenu_Initialize == nil or ToggleDropDownMenu == nil then return end
        if overlayMenuDropdown == nil then overlayMenuDropdown = CreateFrame("Frame", nil, UIParent, "UIDropDownMenuTemplate") end
        UIDropDownMenu_Initialize(overlayMenuDropdown, function(_, level, children)
            for _, entry in ipairs(children or entries) do
                local info = UIDropDownMenu_CreateInfo()
                info.notCheckable = entry.checked == nil
                if entry.checked ~= nil then
                    info.checked = entry.checked()
                    info.isNotRadio = not entry.radio
                end
                if entry.divider then
                    info.text = ""
                    info.disabled = true
                elseif entry.title then
                    info.text = entry.text
                    info.isTitle = true
                    info.notCheckable = true
                else
                    info.text = entry.text
                    info.func = entry.func
                    info.keepShownOnClick = entry.keepOpen == true
                    info.hasArrow = entry.children ~= nil
                    info.menuList = entry.children
                end
                UIDropDownMenu_AddButton(info, level)
            end
        end, "MENU")
        ToggleDropDownMenu(1, nil, overlayMenuDropdown, owner, 0, 0)
    end

    local function UpdateMenuButton()
        if overlay == nil then return end
        if HasExternalMenuButton() then
            if overlay.menuButton ~= nil and overlay.menuButton:IsShown() then overlay.menuButton:Hide() end
            return
        end
        if overlay.menuButton == nil then
            local btn = CreateFrame("Button", nil, overlay)
            btn:SetSize(26, 26)
            btn:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -8, -8)
            btn:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_CONTROL_OFFSET + 5)
            ApplyHudChrome(btn, 0.88, 0.88)
            btn.icon = btn:CreateTexture(nil, "ARTWORK")
            btn.icon:SetSize(16, 16)
            btn.icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
            if C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo("QuestLog-icon-setting") ~= nil then
                btn.icon:SetAtlas("QuestLog-icon-setting")
            else
                btn.icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
            end
            btn.icon:SetVertexColor(0.88, 0.84, 0.72)
            btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
            btn:SetScript("OnMouseDown", function(sel) sel.icon:SetPoint("CENTER", sel, "CENTER", 1, -1) end)
            btn:SetScript("OnMouseUp", function(sel) sel.icon:SetPoint("CENTER", sel, "CENTER", 0, 0) end)
            btn:SetScript("OnEnter", function(sel)
                sel.icon:SetVertexColor(1, 0.94, 0.65)
                if GameTooltip ~= nil then
                    GameTooltip:SetOwner(sel, "ANCHOR_BOTTOMLEFT")
                    GameTooltip:SetText(TranslateText("LID_MAPMENU", "Map menu"))
                    GameTooltip:Show()
                end
            end)
            btn:SetScript("OnLeave", function(sel)
                sel.icon:SetVertexColor(0.88, 0.84, 0.72)
                if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
            end)
            btn:SetScript("OnClick", function(sel)
                if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
                ShowOverlayMenu(sel, BuildMenuEntries(true))
            end)
            overlay.menuButton = btn
        end
        overlay.menuButton:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_CONTROL_OFFSET + 5)
        if not overlay.menuButton:IsShown() then overlay.menuButton:Show() end
    end

    local function UpdatePausedPill()
        if overlay == nil or overlay.pausedPill == nil then return end
        local reason, pausedInst = nil, nil
        if forced == nil and D4.GetInstancePositionPauseReason ~= nil then
            reason, pausedInst = D4:GetInstancePositionPauseReason()
        end
        local show = reason ~= nil and shownInstance ~= nil and (pausedInst == nil or pausedInst == shownInstance)
        if not show then
            overlay.pausedKey = nil
            if overlay.pausedPill:IsShown() then overlay.pausedPill:Hide() end
            return
        end
        local text
        if reason == "questdetails" then
            text = TranslateText("LID_MAPPOSPAUSEDQUESTDETAILS", "Dungeon position paused - Quest details open")
        else
            text = TranslateText("LID_MAPPOSPAUSEDQUESTLOG", "Dungeon position paused - Mouse on QuestLog")
        end
        if overlay.pausedKey ~= text then
            overlay.pausedKey = text
            overlay.pausedText:SetText(text)
            local textW = ceil(overlay.pausedText:GetStringWidth() or 0)
            overlay.pausedPill:SetSize(max(80, textW + 32), 22)
        end
        if not overlay.pausedPill:IsShown() then overlay.pausedPill:Show() end
    end

    local function CreateToolbar(container)
        local toolbar = CreateFrame("Frame", nil, container)
        toolbar:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -PIN_TOGGLE_OFFSET_X, PIN_TOGGLE_OFFSET_Y)
        toolbar:SetHeight(TOOLBAR.height)
        toolbar:EnableMouse(true)
        toolbar:EnableMouseWheel(true)
        ApplyHudChrome(toolbar)
        local grip = CreateFrame("Frame", nil, toolbar)
        grip:SetPoint("TOPLEFT", toolbar, "TOPLEFT", 1, -1)
        grip:SetPoint("BOTTOMLEFT", toolbar, "BOTTOMLEFT", 1, 1)
        grip:SetWidth(TOOLBAR.gripW)
        grip:EnableMouse(true)
        grip.bg = grip:CreateTexture(nil, "BACKGROUND")
        grip.bg:SetAllPoints(grip)
        grip.bg:SetColorTexture(0.1, 0.1, 0.13, 0.72)
        grip.edge = grip:CreateTexture(nil, "BORDER")
        grip.edge:SetPoint("TOPRIGHT", grip, "TOPRIGHT", 0, 0)
        grip.edge:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", 0, 0)
        grip.edge:SetWidth(1)
        grip.edge:SetColorTexture(HUD_CHROME.divider[1], HUD_CHROME.divider[2], HUD_CHROME.divider[3], 0.45)
        grip.dots = {}
        for col = 0, 1 do
            for row = -1, 1 do
                local dot = grip:CreateTexture(nil, "ARTWORK")
                dot:SetSize(2, 2)
                dot:SetPoint("CENTER", grip, "CENTER", (col - 0.5) * 4, row * 4)
                dot:SetColorTexture(0.72, 0.66, 0.52, 0.9)
                tinsert(grip.dots, dot)
            end
        end

        toolbar.grip = grip
        local toggles = mapPinSet:CreateToggles(toolbar)
        toolbar.toggles = toggles
        toolbar.pinDivider = CreateToolbarDivider(toolbar)
        toolbar.extraDivider = CreateToolbarDivider(toolbar)
        toolbar.extraDivider:Hide()
        if provider.getBossScale ~= nil and provider.setBossScale ~= nil then
            local holder = CreateFrame("Frame", nil, toolbar)
            holder:SetSize(BOSS_SCALE.width, TOOLBAR.height - 4)
            holder:EnableMouse(true)
            holder:EnableMouseWheel(true)
            local template = DoesTemplateExist ~= nil and (DoesTemplateExist("MinimalSliderTemplate") and "MinimalSliderTemplate" or DoesTemplateExist("UISliderTemplate") and "UISliderTemplate") or "OptionsSliderTemplate"
            local slider = CreateFrame("Slider", nil, holder, template)
            slider:SetSize(BOSS_SCALE.width, 14)
            slider:SetPoint("BOTTOM", holder, "BOTTOM", 0, 2)
            slider:SetMinMaxValues(BOSS_SCALE.min, BOSS_SCALE.max)
            slider:SetValueStep(BOSS_SCALE.step)
            if slider.SetObeyStepOnDrag ~= nil then slider:SetObeyStepOnDrag(true) end
            slider:EnableMouseWheel(true)
            for _, region in ipairs({slider:GetRegions()}) do
                if region.GetObjectType ~= nil and region:GetObjectType() == "FontString" then region:SetText("") end
            end

            slider.label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            slider.label:SetPoint("TOP", holder, "TOP", 0, -2)
            slider.label:SetTextColor(HUD_CHROME.label[1], HUD_CHROME.label[2], HUD_CHROME.label[3])
            local function UpdateLabel(value)
                local percent = floor(value * 100 + 0.5)
                slider.label:SetText(provider.getBossScaleText ~= nil and provider.getBossScaleText(percent) or format("%d%%", percent))
            end

            local function StepSlider(_, delta)
                local nextVal = min(BOSS_SCALE.max, max(BOSS_SCALE.min, (slider:GetValue() or 1) + delta * BOSS_SCALE.step))
                slider:SetValue(nextVal)
            end

            local function ResetSlider(_, button)
                if button == "RightButton" then slider:SetValue(1) end
            end

            slider:SetValue(provider.getBossScale() or 1)
            UpdateLabel(slider:GetValue())
            slider:SetScript("OnValueChanged", function(_, value)
                value = floor(value / BOSS_SCALE.step + 0.5) * BOSS_SCALE.step
                UpdateLabel(value)
                if toolbar.Layout ~= nil then toolbar:Layout() end
                if abs(value - (provider.getBossScale() or 1)) < 0.001 then return end
                provider.setBossScale(value)
                mapPinKey = nil
                Refresh()
            end)

            slider:SetScript("OnMouseWheel", StepSlider)
            holder:SetScript("OnMouseWheel", StepSlider)
            slider:HookScript("OnMouseUp", ResetSlider)
            holder:SetScript("OnMouseUp", ResetSlider)
            toolbar.sliderHolder = holder
            toolbar.bossScale = slider
        else
            toolbar.pinDivider:Hide()
        end

        function toolbar:GetBounds()
            local viewW = container:GetWidth() or 0
            local viewH = container:GetHeight() or 0
            local boxW = self:GetWidth() or 0
            local boxH = self:GetHeight() or 0
            local m = TOOLBAR.margin
            local maxX = max(m, viewW - boxW - m)
            local maxY = max(m, viewH - boxH - m)

            return m, maxX, m, maxY
        end

        function toolbar:LoadPosition()
            if self.posLoaded then return end
            self.posLoaded = true
            local saved = provider.getToolbarPos and provider.getToolbarPos() or nil
            if type(saved) == "table" and type(saved.rx) == "number" and type(saved.ry) == "number" then
                self.posRX = max(0, min(1, saved.rx))
                self.posRY = max(0, min(1, saved.ry))
            else
                self.posRX = nil
                self.posRY = nil
            end
        end

        function toolbar:SavePosition()
            if provider.setToolbarPos == nil then return end
            if self.posRX == nil or self.posRY == nil then
                provider.setToolbarPos(false)
                return
            end

            provider.setToolbarPos({
                rx = self.posRX,
                ry = self.posRY,
            })
        end

        function toolbar:ApplyPixelPosition(x, y, updateRatios)
            local minX, maxX, minY, maxY = self:GetBounds()
            local cx = max(minX, min(maxX, x))
            local cy = max(minY, min(maxY, y))
            self.posX = cx
            self.posY = cy
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", container, "TOPLEFT", cx, -cy)
            if updateRatios then
                self.posRX = maxX > minX and (cx - minX) / (maxX - minX) or 0
                self.posRY = maxY > minY and (cy - minY) / (maxY - minY) or 0
            end
        end

        function toolbar:ApplyPosition()
            self:LoadPosition()
            if self.posRX == nil or self.posRY == nil then
                local minX, maxX, minY, maxY = self:GetBounds()
                local viewW = container:GetWidth() or 0
                local viewH = container:GetHeight() or 0
                local boxW = self:GetWidth() or 0
                local boxH = self:GetHeight() or 0
                self.posX = max(minX, min(maxX, viewW - boxW - PIN_TOGGLE_OFFSET_X))
                self.posY = max(minY, min(maxY, viewH - boxH - PIN_TOGGLE_OFFSET_Y))
                self:ClearAllPoints()
                self:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -PIN_TOGGLE_OFFSET_X, PIN_TOGGLE_OFFSET_Y)
                return
            end

            local minX, maxX, minY, maxY = self:GetBounds()
            local x = minX + self.posRX * (maxX - minX)
            local y = minY + self.posRY * (maxY - minY)
            self:ApplyPixelPosition(x, y, false)
        end

        function toolbar:ResetPosition()
            self.posLoaded = true
            self.posRX = nil
            self.posRY = nil
            self:SavePosition()
            self:ApplyPosition()
        end

        function toolbar:OnDragUpdate()
            if not self.dragging or not IsMouseButtonDown("LeftButton") then
                self:StopDrag()
                return
            end

            local cx, cy = GetCursorPosition()
            local scale = container:GetEffectiveScale()
            if scale == nil or scale <= 0 then scale = 1 end
            local dx = (cx - self.dragStartX) / scale
            local dy = (cy - self.dragStartY) / scale
            if not self.dragMoved and abs(dx) < 4 and abs(dy) < 4 then return end
            self.dragMoved = true
            self:ApplyPixelPosition(self.dragOriginX + dx, self.dragOriginY - dy, true)
        end

        function toolbar:StartDrag(button)
            if button ~= "LeftButton" then return end
            self:LoadPosition()
            if self.posX == nil or self.posY == nil then self:ApplyPosition() end
            local originX = self.posX
            local originY = self.posY
            if container.GetLeft ~= nil and self.GetLeft ~= nil then
                local cLeft, cTop = container:GetLeft(), container:GetTop()
                local sLeft, sTop = self:GetLeft(), self:GetTop()
                if cLeft ~= nil and cTop ~= nil and sLeft ~= nil and sTop ~= nil then
                    originX = sLeft - cLeft
                    originY = cTop - sTop
                end
            end

            local cx, cy = GetCursorPosition()
            self.dragging = true
            self.dragMoved = false
            self.dragStartX = cx
            self.dragStartY = cy
            self.dragOriginX = originX or TOOLBAR.margin
            self.dragOriginY = originY or TOOLBAR.margin
            self:SetScript("OnUpdate", self.OnDragUpdate)
        end

        function toolbar:StopDrag()
            if not self.dragging then return end
            self.dragging = false
            self:SetScript("OnUpdate", nil)
            if self.dragMoved then self:SavePosition() end
            self.dragMoved = false
        end

        grip:SetScript("OnEnter", function(sel)
            sel.bg:SetColorTexture(0.16, 0.15, 0.18, 0.9)
            for _, dot in ipairs(sel.dots) do
                dot:SetColorTexture(1, 0.88, 0.35, 1)
            end
        end)

        grip:SetScript("OnLeave", function(sel)
            sel.bg:SetColorTexture(0.1, 0.1, 0.13, 0.72)
            for _, dot in ipairs(sel.dots) do
                dot:SetColorTexture(0.72, 0.66, 0.52, 0.9)
            end
        end)

        grip:SetScript("OnMouseDown", function(_, button) toolbar:StartDrag(button) end)
        grip:SetScript("OnMouseUp", function(_, button)
            local moved = toolbar.dragMoved
            toolbar:StopDrag()
            if button == "RightButton" and not moved then toolbar:ResetPosition() end
        end)

        toolbar:SetScript("OnMouseDown", function(sel, button) sel:StartDrag(button) end)
        toolbar:SetScript("OnMouseUp", function(sel) sel:StopDrag() end)
        toolbar:SetScript("OnHide", function(sel) sel:StopDrag() end)

        function toolbar:Layout()
            if not IsToolbarEnabled() then
                self:Hide()
                return
            end
            local compact = self.compact == true or (overlay._muPlanShown == true and overlay._muPinProject == nil)
            local extra = self.extraButton
            local hasExtra = extra ~= nil and extra:IsShown()
            local padX = TOOLBAR.padX
            local gap = TOOLBAR.gap
            local gripW = TOOLBAR.gripW + 1
            if overlay ~= nil then
                self:SetFrameStrata(overlay:GetFrameStrata())
                self:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_TOGGLES_OFFSET)
            end
            if extra ~= nil then extra:SetFrameLevel(self:GetFrameLevel() + 2) end
            if compact then
                self.toggles:Hide()
                self.pinDivider:Hide()
                self.extraDivider:Hide()
                if self.sliderHolder ~= nil then self.sliderHolder:Hide() end
                if hasExtra then
                    extra:ClearAllPoints()
                    extra:SetPoint("RIGHT", self, "RIGHT", -padX, 0)
                    self:SetSize(gripW + padX + (extra:GetWidth() or 20) + padX, TOOLBAR.height)
                    self:ApplyPosition()
                    self:Show()
                else
                    self:Hide()
                end

                return
            end

            self.toggles:Show()
            self.toggles:ClearAllPoints()
            self.toggles:SetPoint("RIGHT", self, "RIGHT", -padX, 0)
            local cursor = self.toggles
            local totalW = padX + (self.toggles:GetWidth() or 0)
            if self.sliderHolder ~= nil then
                local labelW = self.bossScale ~= nil and self.bossScale.label ~= nil and (self.bossScale.label:GetStringWidth() or 0) or 0
                local holderW = max(BOSS_SCALE.width, ceil(labelW) + 4)
                self.sliderHolder:SetWidth(holderW)
                self.pinDivider:Show()
                self.pinDivider:ClearAllPoints()
                self.pinDivider:SetPoint("RIGHT", cursor, "LEFT", -gap, 0)
                self.sliderHolder:Show()
                self.sliderHolder:ClearAllPoints()
                self.sliderHolder:SetPoint("RIGHT", self.pinDivider, "LEFT", -gap, 0)
                cursor = self.sliderHolder
                totalW = totalW + gap + 1 + gap + holderW
            else
                self.pinDivider:Hide()
            end

            if hasExtra then
                self.extraDivider:Show()
                self.extraDivider:ClearAllPoints()
                self.extraDivider:SetPoint("RIGHT", cursor, "LEFT", -gap, 0)
                extra:ClearAllPoints()
                extra:SetPoint("RIGHT", self.extraDivider, "LEFT", -gap, 0)
                totalW = totalW + gap + 1 + gap + (extra:GetWidth() or 20)
            else
                self.extraDivider:Hide()
            end

            self:SetSize(gripW + padX + totalW, TOOLBAR.height)
            self:ApplyPosition()
        end

        function toolbar:SetExtraButton(btn)
            self.extraButton = btn
            if btn ~= nil then
                if btn:GetParent() ~= self then btn:SetParent(self) end
                btn:SetFrameLevel(self:GetFrameLevel() + 2)
            end

            self:Layout()
        end

        function toolbar:SetCompactMode(compact)
            local nextCompact = compact == true
            if overlay ~= nil and overlay.creditPill ~= nil then
                overlay.creditPill:SetShown(overlay.creditText ~= nil and overlay._muPlanShown ~= true)
            end
            if self.compact == nextCompact then
                self:Layout()
                return
            end

            self.compact = nextCompact
            self:Layout()
        end

        toolbar:Layout()
        overlay.toolbar = toolbar
        return toolbar
    end

    local function UpdateMapPins(info)
        local scale = 1
        local rows = provider.getPins and provider.getPins(info) or nil
        if rows == nil then
            HideMapPins()
            return
        end

        local useMinimap = overlay._muPlanShown == true
        local project = useMinimap and overlay._muPinProject or nil
        local pinArt = useMinimap and overlay._muPinCanvas or overlay.art
        local hidePins = useMinimap and (project == nil or pinArt == nil)
        local questKey = {}
        local killedKey = {}
        for _, row in ipairs(rows) do
            if row[1] == "queststart" or row[1] == "questend" then
                local visible = provider.isQuestPinVisible ~= nil and provider.isQuestPinVisible(row) or provider.isQuestPinVisible == nil and D4:IsInstanceQuestPinVisible(row)
                tinsert(questKey, visible and "1" or "0")
            elseif row[1] == "npc" then
                local visible, iconKind, desat = D4:GetInstanceNpcPinState(row)
                tinsert(questKey, (visible and "1" or "0") .. (iconKind == "questend" and "E" or "S") .. (desat and "D" or "F"))
            elseif row[1] == "item" then
                local visible = row.debugEntry ~= nil or (provider.isItemPinVisible ~= nil and provider.isItemPinVisible(row) or provider.isItemPinVisible == nil and (D4.IsInstanceItemPinVisible == nil or D4:IsInstanceItemPinVisible(row[4])))
                local done = D4.IsInstanceItemQuestCompleted ~= nil and D4:IsInstanceItemQuestCompleted(row[4])
                local owned = D4.IsInstanceItemOwned ~= nil and D4:IsInstanceItemOwned(row[4])
                tinsert(questKey, (visible and "1" or "0") .. (done and "1" or "0") .. (owned and "1" or "0"))
            elseif row[1] == "objective" or (row[1] == "marker" and row.quest ~= nil) then
                local visible = provider.isMarkerPinVisible ~= nil and provider.isMarkerPinVisible(row) or provider.isMarkerPinVisible == nil and (D4.IsInstanceMarkerPinVisible == nil or D4:IsInstanceMarkerPinVisible(row))
                tinsert(questKey, visible and "1" or "0")
            elseif row[1] == "boss" then
                if provider.isBossKilled ~= nil then tinsert(killedKey, provider.isBossKilled(row) and "1" or "0") end
                if provider.getBossReal ~= nil then
                    local realInfo = provider.getBossReal(row)
                    tinsert(killedKey, realInfo == nil and "-" or (realInfo.collected and "C" or "A"))
                end
            end
        end

        local artW = pinArt ~= nil and (pinArt:GetWidth() or 0) or 0
        local artH = pinArt ~= nil and (pinArt:GetHeight() or 0) or 0
        local baseW = view.baseWidth > 0 and view.baseWidth or (overlay:GetWidth() or 0)
        local baseH = view.baseHeight > 0 and view.baseHeight or (overlay:GetHeight() or 0)
        local artScale = D4.GetInstancePinArtScale ~= nil and D4:GetInstancePinArtScale(baseW, baseH) or 1
        local modeKey = hidePins and "H" or (useMinimap and "M" or "A")
        local patrolKey = (provider.isPatrolEnabled == nil or provider.isPatrolEnabled() ~= false) and "1" or "0"
        local routeInst = type(info.inst) == "table" and info.inst.id or info.instanceID or shownInstance
        local routeEnabled = provider.isRouteEnabled == nil or provider.isRouteEnabled() ~= false
        local routeFull = provider.isRouteFullEnabled ~= nil and provider.isRouteFullEnabled() == true
        local routeDbg = D4.InstanceRouteDebug
        local routeEditing = routeDbg ~= nil and routeDbg:IsEditingInstance(routeInst)
        local activeRouteObj = routeEditing and routeDbg.selectedRoute or (routeInst ~= nil and D4.InstanceRoute ~= nil and D4.InstanceRoute:GetActiveRoute(routeInst) or nil)
        local routeKey = format("%s:%s:%s:%s:%d", routeEnabled and "1" or "0", routeFull and "1" or "0", routeEditing and "1" or "0", activeRouteObj and tostring(activeRouteObj.key or "") or "", activeRouteObj and #(activeRouteObj.points or {}) or 0)
        local toolbarKey = IsToolbarEnabled() and "1" or "0"
        local key = format("%s|%s|%.4f|%.4f|%.1f|%.1f|%d|%s|%s|%s|%s|%s", info.key, modeKey, scale, artScale, artW, artH, #rows, table.concat(questKey), table.concat(killedKey), patrolKey, toolbarKey, routeKey)
        if key == mapPinKey then return end
        mapPinKey = key
        if mapPinSet == nil then
            mapPinSet = D4:CreateInstancePins(overlay, {
                ["media"] = provider.media,
                ["onEnter"] = OnMapPinEnter,
                ["onLeave"] = OnMapPinLeave,
                ["onMouseUp"] = OnMapPinMouseUp,
                ["getLevel"] = function(row) return FindLevelIndex(shownLevels, row[4]) end,
                ["isEnabled"] = provider.isPinEnabled,
                ["isPatrolEnabled"] = provider.isPatrolEnabled,
                ["isRouteEnabled"] = provider.isRouteEnabled,
                ["isRouteFullEnabled"] = provider.isRouteFullEnabled,
                ["getRouteBossName"] = provider.getRouteBossName,
                ["isQuestVisible"] = provider.isQuestPinVisible,
                ["isItemVisible"] = provider.isItemPinVisible,
                ["isMarkerVisible"] = provider.isMarkerPinVisible,
                ["isBossKilled"] = provider.isBossKilled,
                ["getBossReal"] = provider.getBossReal,
                ["getPatrolDebug"] = provider.getPatrolDebug,
                ["onPatrolPointClick"] = provider.onPatrolPointClick,
                ["setEnabled"] = function(kind, enabled)
                    if provider.setPinEnabled then provider.setPinEnabled(kind, enabled) end
                    mapPinKey = nil
                    Refresh()
                end,
                ["setPatrolEnabled"] = provider.setPatrolEnabled ~= nil and function(enabled)
                    provider.setPatrolEnabled(enabled)
                    mapPinKey = nil
                    Refresh()
                end or nil,
                ["setRouteEnabled"] = provider.setRouteEnabled ~= nil and function(enabled)
                    provider.setRouteEnabled(enabled)
                    mapPinKey = nil
                    Refresh()
                end or nil,
                ["openRouteMenu"] = provider.setRouteEnabled ~= nil and function(owner)
                    local cur = shownLevels ~= nil and shownIndex ~= nil and shownLevels[shownIndex] or nil
                    local rInst = cur ~= nil and (type(cur.inst) == "table" and cur.inst.id or cur.instanceID) or shownInstance
                    if rInst == nil or D4.InstanceRoute == nil then return end
                    local routes = D4.InstanceRoute:GetRoutes(rInst)
                    local active = D4.InstanceRoute:GetActiveRoute(rInst)
                    local menu = {}
                    for _, r in ipairs(routes) do
                        tinsert(menu, {
                            ["text"] = D4.InstanceRoute:GetDisplayName(r, rInst),
                            ["radio"] = true,
                            ["checked"] = function() return active ~= nil and active.key == r.key end,
                            ["func"] = function()
                                D4.InstanceRoute:SetSelectedKey(rInst, r.key)
                                mapPinKey = nil
                                Refresh()
                            end,
                        })
                    end
                    if provider.setRouteFullEnabled ~= nil then
                        if #menu > 0 then tinsert(menu, {["divider"] = true}) end
                        tinsert(menu, {
                            ["text"] = TranslateText("LID_ROUTENEXTBOSS", "Show next boss only"),
                            ["radio"] = true,
                            ["checked"] = function() return provider.isRouteFullEnabled == nil or provider.isRouteFullEnabled() ~= true end,
                            ["func"] = function()
                                provider.setRouteFullEnabled(false)
                                mapPinKey = nil
                                Refresh()
                            end,
                        })
                        tinsert(menu, {
                            ["text"] = TranslateText("LID_ROUTESHOWFULL", "Show full route"),
                            ["radio"] = true,
                            ["checked"] = function() return provider.isRouteFullEnabled ~= nil and provider.isRouteFullEnabled() == true end,
                            ["func"] = function()
                                provider.setRouteFullEnabled(true)
                                mapPinKey = nil
                                Refresh()
                            end,
                        })
                    end
                    ShowOverlayMenu(owner, menu)
                end or nil,
                ["getToggleText"] = provider.getToggleText,
                ["getPatrolToggleText"] = provider.getPatrolToggleText,
                ["getRouteToggleText"] = provider.getRouteToggleText,
                ["getBossScale"] = provider.getBossScale,
            })

            CreateToolbar(WorldMapFrame.ScrollContainer)
        end

        if hidePins then
            mapPinSet:Hide()
        else
            mapPinSet:Update(rows, pinArt, scale, project, artScale, {instanceID = routeInst, artID = info.key})
            if mapPinSet.hasPendingPins then mapPinKey = nil end
            if provider.getPinAlpha ~= nil then
                for _, pin in ipairs(mapPinSet.pins) do
                    local alpha = pin:IsShown() and pin.row ~= nil and provider.getPinAlpha(pin.row) or nil
                    if alpha ~= nil then pin:SetAlpha(alpha) end
                end
            end
        end

        mapPinSet:UpdateToggles()
        if overlay.toolbar ~= nil then
            overlay.toolbar:Layout()
            if IsToolbarEnabled() then
                local isCompact = overlay.toolbar.compact == true or hidePins
                if not isCompact or (overlay.toolbar.extraButton ~= nil and overlay.toolbar.extraButton:IsShown()) then
                    overlay.toolbar:Show()
                end
            else
                overlay.toolbar:Hide()
            end
        end
    end

    local function SyncMinimapPins()
        if overlay == nil or shownLevels == nil or shownIndex == nil then return end
        mapPinKey = nil
        if overlay.creditPill ~= nil then
            overlay.creditPill:SetShown(overlay.creditText ~= nil and overlay._muPlanShown ~= true)
        end
        UpdateMapPins(shownLevels[shownIndex])
    end

    local function CreateOverlay()
        if overlay ~= nil then return overlay end
        local child = GetChild()
        local container = GetContainer()
        if child == nil or container == nil then return nil end
        overlay = CreateFrame("FRAME", nil, container)
        overlay:SetFrameLevel(max(OVERLAY_LEVEL, child:GetFrameLevel() + 3000))
        overlay:EnableMouse(true)
        overlay:EnableMouseWheel(true)
        overlay:SetScript("OnMouseUp", OnCanvasMouseUp)
        overlay:SetScript("OnMouseDown", OnOverlayMouseDown)
        overlay:SetScript("OnMouseWheel", OnOverlayWheel)
        overlay:SetScript("OnUpdate", OnOverlayUpdate)
        local toggle = WorldMapFrame.SidePanelToggle
        if toggle ~= nil then
            local originalStrata, raisedStrata
            local function SyncSidePanelToggle()
                local overlayStrata = overlay:GetFrameStrata()
                local toggleStrata = toggle:GetFrameStrata()
                local overlayIndex, toggleIndex
                for index, strata in ipairs(FRAME_STRATA) do
                    if strata == overlayStrata then overlayIndex = index end
                    if strata == toggleStrata then toggleIndex = index end
                end

                if overlayIndex == nil or toggleIndex == nil or toggleIndex > overlayIndex then return end
                local nextStrata = FRAME_STRATA[overlayIndex + 1]
                if nextStrata == nil then return end
                if originalStrata == nil then originalStrata = toggleStrata end
                raisedStrata = nextStrata
                toggle:SetFrameStrata(raisedStrata)
            end

            overlay.SyncSidePanelToggle = SyncSidePanelToggle
            overlay:HookScript("OnHide", function()
                if originalStrata ~= nil and toggle:GetFrameStrata() == raisedStrata then toggle:SetFrameStrata(originalStrata) end
                originalStrata, raisedStrata = nil, nil
            end)
        end

        local navBar = GetNavBar()
        local function SyncOverlayStrata()
            local containerStrata = container:GetFrameStrata()
            local targetStrata = containerStrata
            local containerIndex, highIndex
            for index, strata in ipairs(FRAME_STRATA) do
                if strata == containerStrata then containerIndex = index end
                if strata == "HIGH" then highIndex = index end
            end

            if containerIndex ~= nil and highIndex ~= nil and containerIndex < highIndex then targetStrata = "HIGH" end
            if targetStrata ~= nil and overlay:GetFrameStrata() ~= targetStrata then overlay:SetFrameStrata(targetStrata) end
            if overlay.toolbar ~= nil and targetStrata ~= nil then
                if overlay.toolbar:GetFrameStrata() ~= targetStrata then overlay.toolbar:SetFrameStrata(targetStrata) end
                overlay.toolbar:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_TOGGLES_OFFSET)
                if overlay.toolbar.extraButton ~= nil then overlay.toolbar.extraButton:SetFrameLevel(overlay.toolbar:GetFrameLevel() + 2) end
            end
            if navBar == nil and navButton ~= nil and targetStrata ~= nil and navButton:GetFrameStrata() ~= targetStrata then
                navButton:SetFrameStrata(targetStrata)
            end
            if overlay.SyncSidePanelToggle ~= nil then overlay.SyncSidePanelToggle() end
        end

        overlay.SyncOverlayStrata = SyncOverlayStrata
        overlay.SyncMinimapPins = SyncMinimapPins
        overlay.IsToolbarEnabled = IsToolbarEnabled
        overlay:HookScript("OnShow", SyncOverlayStrata)
        overlay:HookScript("OnHide", function()
            if overlay.toolbar ~= nil then overlay.toolbar:Hide() end
            if overlay.menuOwner ~= nil and overlay.menuOwner:IsShown() then overlay.menuOwner:Hide() end
        end)
        overlay:SetAllPoints(container)
        if overlay.SetClipsChildren ~= nil then overlay:SetClipsChildren(true) end
        overlay.bg = overlay:CreateTexture(nil, "BACKGROUND")
        overlay.bg:SetAllPoints(overlay)
        overlay.bg:SetColorTexture(0, 0, 0, 1)
        overlay.art = overlay:CreateTexture(nil, "ARTWORK")
        overlay.art:SetPoint("CENTER", overlay, "CENTER", 0, 0)
        overlay.creditPill = CreateFrame("Frame", nil, overlay)
        overlay.creditPill:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 10, PIN_TOGGLE_OFFSET_Y)
        overlay.creditPill:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_TOGGLES_OFFSET)
        ApplyHudChrome(overlay.creditPill, 0.78, 0.72)
        overlay.credit = overlay.creditPill:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        overlay.credit:SetPoint("CENTER", overlay.creditPill, "CENTER", 0, 0)
        overlay.credit:SetTextColor(HUD_CHROME.credit[1], HUD_CHROME.credit[2], HUD_CHROME.credit[3])
        overlay.creditPill:Hide()
        overlay.pausedPill = CreateFrame("Frame", nil, overlay)
        overlay.pausedPill:SetPoint("TOP", overlay, "TOP", 0, -10)
        overlay.pausedPill:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_CONTROL_OFFSET + 5)
        overlay.pausedPill:EnableMouse(false)
        ApplyHudChrome(overlay.pausedPill, 0.90, 0.92)
        for edge = 1, 4 do
            overlay.pausedPill.borders[edge]:SetColorTexture(HUD_CHROME.pausedBorder[1], HUD_CHROME.pausedBorder[2], HUD_CHROME.pausedBorder[3], HUD_CHROME.pausedBorder[4])
        end
        overlay.pausedBar1 = overlay.pausedPill:CreateTexture(nil, "OVERLAY")
        overlay.pausedBar1:SetSize(3, 10)
        overlay.pausedBar1:SetPoint("LEFT", overlay.pausedPill, "LEFT", 9, 0)
        overlay.pausedBar1:SetColorTexture(HUD_CHROME.pausedText[1], HUD_CHROME.pausedText[2], HUD_CHROME.pausedText[3], 1)
        overlay.pausedBar2 = overlay.pausedPill:CreateTexture(nil, "OVERLAY")
        overlay.pausedBar2:SetSize(3, 10)
        overlay.pausedBar2:SetPoint("LEFT", overlay.pausedBar1, "RIGHT", 2, 0)
        overlay.pausedBar2:SetColorTexture(HUD_CHROME.pausedText[1], HUD_CHROME.pausedText[2], HUD_CHROME.pausedText[3], 1)
        overlay.pausedText = overlay.pausedPill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        overlay.pausedText:SetPoint("LEFT", overlay.pausedBar2, "RIGHT", 6, 0)
        overlay.pausedText:SetTextColor(HUD_CHROME.pausedText[1], HUD_CHROME.pausedText[2], HUD_CHROME.pausedText[3])
        overlay.pausedPill:Hide()
        overlay:Hide()
        levelButton = D4:CreateInstanceLevelPanel(overlay, {
            ["getTitle"] = provider.getLevelsTitle,
            ["getLabel"] = function(levels, level) return GetLabel(levels, level) end,
            ["onSelect"] = SelectLevel,
            ["getPos"] = provider.getLevelPanelPos,
            ["setPos"] = provider.setLevelPanelPos,
            ["getCollapsed"] = provider.getLevelPanelCollapsed,
            ["setCollapsed"] = provider.setLevelPanelCollapsed,
            ["onSwitchToNav"] = function() RequestSwitchMode(true) end,
            ["getSwitchToNavTooltip"] = provider.getLevelToNavTooltip,
            ["getFrameLevel"] = function() return overlay:GetFrameLevel() + OVERLAY_CONTROL_OFFSET end,
        })

        if navBar ~= nil then
            navButton = CreateNavButton(navBar)
        elseif D4:CheckTemplates("SettingsDropdownWithButtonsTemplate") then
            navButton = CreateStepperControl(container)
        else
            navButton = CreateFrame("Button", nil, container, "UIPanelButtonTemplate")
            navButton:SetSize(LEVEL_BUTTON_WIDTH, LEVEL_BUTTON_HEIGHT)
            navButton:SetScript("OnClick", OpenLevelMenu)
            navButton.SetLabel = navButton.SetText
        end

        if navBar == nil then
            navButton:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", LEVEL_BUTTON_OFFSET, LEVEL_BUTTON_OFFSET)
            navButton:SetFrameLevel(overlay:GetFrameLevel() + OVERLAY_CONTROL_OFFSET)
        end

        SyncOverlayStrata()

        overlay:HookScript("OnSizeChanged", function()
            if levelButton ~= nil and levelButton:IsShown() then levelButton:Layout() end
            if overlay.toolbar ~= nil and overlay.toolbar:IsShown() then overlay.toolbar:ApplyPosition() end
        end)

        HideLevelControls()
        container:HookScript("OnMouseUp", OnCanvasMouseUp)
        WorldMapFrame:HookScript("OnShow", function()
            hiddenFor = nil
            leftPlayerMap = false
            view.file = nil
            lastKey = nil
            ClearForced()
        end)

        return overlay
    end

    local function Layout(info)
        local w = overlay:GetWidth()
        local h = overlay:GetHeight()
        if w == nil or h == nil or w <= 0 or h <= 0 then return end
        local ratio = (info.height or DEFAULT_ART_HEIGHT) / (info.width or DEFAULT_ART_WIDTH)
        local width = w
        local height = w * ratio
        if height > h then
            height = h
            width = h / ratio
        end

        local zoom = info.zoom or 1
        view.baseWidth = width * zoom
        view.baseHeight = height * zoom
        ApplyView()
    end

    local function GetVisibleLevels()
        if WorldMapFrame == nil or WorldMapFrame.GetMapID == nil then return nil end
        if forced ~= nil then
            if WorldMapFrame:GetMapID() == forcedMapID or provider.keepShown ~= nil and provider.keepShown() then return forced, forcedIndex, nil end
            ClearForced()
        end

        local levels, instanceMapID = GetInstanceArt()
        if levels == nil then return nil end
        if hiddenFor == instanceMapID then return nil end
        if provider.keepShown ~= nil and provider.keepShown() then return levels, selected[instanceMapID] or GetDefaultIndex(levels), instanceMapID end
        local playerMapID = GetPlayerMapID()
        if playerMapID ~= nil and WorldMapFrame:GetMapID() ~= playerMapID then
            leftPlayerMap = true
            return nil
        end

        if leftPlayerMap and IsWorldMap(playerMapID) then return nil end
        return levels, selected[instanceMapID] or GetDefaultIndex(levels), instanceMapID
    end

    Refresh = function()
        local levels, index, instanceMapID = GetVisibleLevels()
        if levels == nil then
            lastKey = nil
            shownLevels = nil
            shownIndex = nil
            shownInstance = nil
            view.file = nil
            if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
            HideMapPins()
            HidePosArrow()
            if overlay ~= nil then
                if overlay.pausedPill ~= nil then overlay.pausedPill:Hide() end
                overlay.pausedKey = nil
                overlay:Hide()
                HideLevelControls()
            end

            return
        end

        if CreateOverlay() == nil then return end
        if levels[index] == nil then index = GetDefaultIndex(levels) end
        if forced == nil and D4.UpdateInstanceAutoFloor ~= nil then
            local enabled = provider.isPlayerPosEnabled == nil or provider.isPlayerPosEnabled()
            local nextIndex = D4:UpdateInstanceAutoFloor(autoFloor, levels, index, "D4InstanceMap", enabled)
            if nextIndex ~= nil and levels[nextIndex] ~= nil then
                index = nextIndex
                if instanceMapID ~= nil then selected[instanceMapID] = index end
            end
        end

        local info = levels[index]
        shownLevels = levels
        shownIndex = index
        shownInstance = instanceMapID
        local useNav = IsNavMode()
        local key = format("%s|%.1f|%.1f|%d", info.file, overlay:GetWidth() or 0, overlay:GetHeight() or 0, useNav and 1 or 0)
        if key ~= lastKey then
            lastKey = key
            if view.file ~= info.file then
                view.file = info.file
                ResetView()
            end

            D4:ApplyInstanceMapArt(overlay, overlay.art, info)
            Layout(info)
            local credit = provider.getCredit and provider.getCredit(info)
            UpdateCreditPill(credit)
            if useNav then
                navButton:SetLabel(GetLabel(levels, info))
            elseif #levels > 1 then
                levelButton:Refresh(levels, index)
            end
        end

        UpdateMapPins(info)
        if useNav then
            if levelButton:IsShown() then levelButton:Hide() end
            if navButton.Reanchor ~= nil then
                navButton:Reanchor()
                if not navButton:IsShown() then navButton:Show() end
            elseif #levels > 1 then
                if not navButton:IsShown() then navButton:Show() end
            elseif navButton:IsShown() then
                navButton:Hide()
            end
        else
            if navButton:IsShown() then navButton:Hide() end
            if #levels > 1 then
                if not levelButton:IsShown() then
                    levelButton:Refresh(levels, index)
                    levelButton:Show()
                end
            elseif levelButton:IsShown() then
                levelButton:Hide()
            end
        end

        if not overlay:IsShown() then
            overlay:Show()
        elseif overlay.SyncOverlayStrata ~= nil then
            overlay.SyncOverlayStrata()
        end
        UpdatePosArrow(info)
        UpdatePausedPill()
        UpdateMenuButton()
    end

    function map:Show(instances, level)
        if instances == nil then return false end
        if type(instances) ~= "table" then instances = {instances} end
        local levels = {}
        for _, instanceMapID in ipairs(instances) do
            for _, info in ipairs(GetLevels(instanceMapID) or {}) do
                tinsert(levels, info)
            end
        end

        if #levels == 0 then return false end
        if WorldMapFrame == nil or WorldMapFrame.GetMapID == nil then return false end
        if WorldMapFrame:IsShown() ~= true then return false end
        forced = levels
        forcedMapID = WorldMapFrame:GetMapID()
        forcedIndex = level or GetDefaultIndex(levels)
        hiddenFor = nil
        lastKey = nil
        view.file = nil
        Refresh()
        return true
    end

    function map:IsShown()
        return overlay ~= nil and overlay:IsShown()
    end

    function map:HasArt()
        return forced ~= nil or GetInstanceArt() ~= nil
    end

    function map:Toggle()
        if not map:HasArt() then return false end
        if leftPlayerMap and forced == nil and not map:IsShown() then
            leftPlayerMap = false
            hiddenFor = nil
            Refresh()
            return true
        end

        ToggleOverlay()
        return true
    end

    function map:Invalidate()
        mapPinKey = nil
        lastKey = nil
        if overlay ~= nil and overlay:IsShown() then Refresh() end
    end

    function map:GetCurrentLevel()
        if overlay == nil or not overlay:IsShown() or shownLevels == nil or shownIndex == nil then return nil, nil, nil end
        return shownLevels[shownIndex], overlay.art, shownLevels
    end

    function map:SelectLevelByKey(artKey)
        if shownLevels == nil or artKey == nil then return false end
        local idx = FindLevelIndex(shownLevels, artKey)
        if idx == nil and D4.ResolveInstanceArtKey ~= nil then
            idx = FindLevelIndex(shownLevels, D4:ResolveInstanceArtKey(artKey))
        end
        if idx == nil then return false end
        SelectLevel(idx)
        return true
    end

    function map:GetMenuEntries()
        return BuildMenuEntries(false)
    end

    if WorldMapFrame ~= nil then
        local updater = CreateFrame("FRAME", nil, WorldMapFrame)
        updater.elapsed = 0
        updater:SetScript("OnUpdate", function(sel, elapsed)
            sel.elapsed = sel.elapsed + elapsed
            if sel.elapsed < UPDATE_INTERVAL then return end
            sel.elapsed = 0
            Refresh()
        end)
        updater:SetScript("OnHide", function()
            if D4.ResetInstanceAutoFloor ~= nil then D4:ResetInstanceAutoFloor(autoFloor) end
            HidePosArrow()
        end)
    end

    return map
end
