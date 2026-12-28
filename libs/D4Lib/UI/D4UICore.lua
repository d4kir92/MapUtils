local _, D4 = ...
D4.UI = D4.UI or {}
local UI = D4.UI
UI.PADDING = 4
UI.SPACING = 5
UI.ROW = 24
UI.INDENT = 16
UI.WindowMixin = {}
UI.windows = setmetatable({}, {__mode = "k"})
UI.PALETTES = {
    ["forever"] = {
        native = true,
        light = false,
        windowBg = {0.06, 0.05, 0.04, 0.96},
        titleBg = {0.11, 0.09, 0.06, 0.98},
        windowBorder = {0.45, 0.36, 0.22, 0.9},
        navBg = {0.05, 0.04, 0.03, 0.45},
        accent = {0.92, 0.75, 0.28, 1},
        accentSoft = {0.85, 0.68, 0.22, 0.2},
        cardBg = {0.07, 0.06, 0.05, 0.8},
        cardBgOff = {0.05, 0.045, 0.04, 0.68},
        cardSelected = {0.22, 0.18, 0.06, 0.85},
        cardHead = {0.13, 0.1, 0.07, 0.92},
        cardSubHead = {0.09, 0.075, 0.055, 0.9},
        cardBorder = {0.44, 0.36, 0.22, 0.78},
        cardBorderOff = {0.26, 0.23, 0.18, 0.7},
        rowEven = {0.1, 0.085, 0.065, 0.45},
        rowOdd = {0.055, 0.045, 0.035, 0.35},
        rowHover = {1, 0.82, 0.3, 0.12},
        drawerBg = {0.045, 0.038, 0.03, 0.92},
        pillBg = {0.16, 0.125, 0.08, 0.94},
        pillBorder = {0.5, 0.4, 0.24, 0.85},
        pillText = {0.96, 0.9, 0.74},
        trackBg = {0.18, 0.14, 0.1, 1},
        trackFill = {0.86, 0.68, 0.24, 0.92},
        thumb = {0.96, 0.86, 0.56, 1},
        sectionText = {0.72, 0.62, 0.44},
        sectionLine = {0.55, 0.44, 0.24, 0.35},
        navLine = {1, 0.82, 0, 0.35},
        text = {0.95, 0.92, 0.85},
        textActive = {1, 0.86, 0.36},
        muted = {0.7, 0.65, 0.54},
        disabled = {0.5, 0.47, 0.42},
    },
    ["modern"] = {
        native = false,
        light = false,
        windowBg = {0.067, 0.071, 0.082, 0.98},
        titleBg = {0.094, 0.098, 0.114, 1},
        windowBorder = {0.16, 0.17, 0.19, 1},
        navBg = {0.094, 0.098, 0.114, 0.98},
        control = {0.125, 0.13, 0.15, 1},
        hover = {0.17, 0.18, 0.205, 1},
        selected = {0.2, 0.21, 0.245, 1},
        accent = {0.36, 0.78, 0.98, 1},
        accentDark = {0.13, 0.36, 0.48, 1},
        accentSoft = {0.2, 0.21, 0.245, 0.95},
        cardBg = {0.094, 0.098, 0.114, 0.96},
        cardBgOff = {0.078, 0.082, 0.096, 0.85},
        cardSelected = {0.13, 0.36, 0.48, 0.72},
        cardHead = {0.125, 0.13, 0.15, 0.98},
        cardSubHead = {0.105, 0.11, 0.128, 0.96},
        cardBorder = {0.22, 0.23, 0.26, 0.95},
        cardBorderOff = {0.16, 0.17, 0.19, 0.8},
        rowEven = {0.11, 0.115, 0.133, 0.75},
        rowOdd = {0.085, 0.09, 0.105, 0.65},
        rowHover = {0.17, 0.18, 0.205, 0.65},
        drawerBg = {0.075, 0.08, 0.095, 0.96},
        pillBg = {0.125, 0.13, 0.15, 0.98},
        pillBorder = {0.22, 0.23, 0.26, 0.95},
        pillText = {0.93, 0.94, 0.96},
        trackBg = {0.2, 0.21, 0.245, 1},
        trackFill = {0.13, 0.36, 0.48, 1},
        thumb = {0.36, 0.78, 0.98, 1},
        scrollThumb = {0.3, 0.31, 0.35, 1},
        sectionText = {0.55, 0.56, 0.6},
        sectionLine = {0.22, 0.23, 0.26, 0.6},
        navLine = {0.22, 0.23, 0.26, 0.9},
        text = {0.93, 0.94, 0.96},
        textActive = {1, 0.82, 0.2},
        muted = {0.55, 0.56, 0.6},
        disabled = {0.46, 0.47, 0.51},
    },
    ["materialdark"] = {
        native = false,
        light = false,
        windowBg = {0.071, 0.071, 0.071, 0.98},
        titleBg = {0.118, 0.118, 0.118, 1},
        windowBorder = {0.2, 0.2, 0.2, 1},
        navBg = {0.118, 0.118, 0.118, 0.98},
        control = {0.173, 0.173, 0.173, 1},
        hover = {0.208, 0.208, 0.208, 1},
        selected = {0.235, 0.235, 0.235, 1},
        accent = {0.733, 0.525, 0.988, 1},
        accentDark = {0.3, 0.2, 0.45, 1},
        accentSoft = {0.235, 0.235, 0.235, 0.95},
        cardBg = {0.118, 0.118, 0.118, 0.98},
        cardBgOff = {0.095, 0.095, 0.095, 0.88},
        cardSelected = {0.3, 0.2, 0.45, 0.72},
        cardHead = {0.173, 0.173, 0.173, 0.98},
        cardSubHead = {0.145, 0.145, 0.145, 0.96},
        cardBorder = {0.259, 0.259, 0.259, 0.95},
        cardBorderOff = {0.2, 0.2, 0.2, 0.8},
        rowEven = {0.145, 0.145, 0.145, 0.75},
        rowOdd = {0.11, 0.11, 0.11, 0.65},
        rowHover = {0.208, 0.208, 0.208, 0.65},
        drawerBg = {0.095, 0.095, 0.095, 0.96},
        pillBg = {0.173, 0.173, 0.173, 0.98},
        pillBorder = {0.259, 0.259, 0.259, 0.95},
        pillText = {0.92, 0.92, 0.92},
        trackBg = {0.235, 0.235, 0.235, 1},
        trackFill = {0.3, 0.2, 0.45, 1},
        thumb = {0.733, 0.525, 0.988, 1},
        scrollThumb = {0.38, 0.38, 0.38, 1},
        sectionText = {0.6, 0.6, 0.6},
        sectionLine = {0.259, 0.259, 0.259, 0.65},
        navLine = {0.259, 0.259, 0.259, 0.9},
        text = {0.92, 0.92, 0.92},
        textActive = {0.87, 0.87, 0.87},
        muted = {0.6, 0.6, 0.6},
        disabled = {0.48, 0.48, 0.48},
    },
    ["materiallight"] = {
        native = false,
        light = true,
        windowBg = {0.565, 0.643, 0.682, 0.98},
        titleBg = {0.471, 0.565, 0.612, 1},
        windowBorder = {0.271, 0.353, 0.392, 1},
        navBg = {0.471, 0.565, 0.612, 0.98},
        control = {0.376, 0.49, 0.545, 1},
        hover = {0.329, 0.431, 0.478, 1},
        selected = {0.271, 0.353, 0.392, 1},
        accent = {0.082, 0.396, 0.753, 1},
        accentDark = {0.733, 0.871, 0.984, 1},
        accentSoft = {0.271, 0.353, 0.392, 0.95},
        cardBg = {0.471, 0.565, 0.612, 0.98},
        cardBgOff = {0.51, 0.595, 0.638, 0.88},
        cardSelected = {0.271, 0.353, 0.392, 0.92},
        cardHead = {0.376, 0.49, 0.545, 0.98},
        cardSubHead = {0.42, 0.525, 0.575, 0.96},
        cardBorder = {0.271, 0.353, 0.392, 0.95},
        cardBorderOff = {0.36, 0.45, 0.495, 0.85},
        rowEven = {0.435, 0.535, 0.585, 0.85},
        rowOdd = {0.471, 0.565, 0.612, 0.85},
        rowHover = {0.329, 0.431, 0.478, 0.75},
        drawerBg = {0.42, 0.52, 0.57, 0.96},
        pillBg = {0.376, 0.49, 0.545, 0.98},
        pillBorder = {0.271, 0.353, 0.392, 0.95},
        pillText = {1, 1, 1},
        trackBg = {0.271, 0.353, 0.392, 1},
        trackFill = {0.733, 0.871, 0.984, 1},
        thumb = {0.082, 0.396, 0.753, 1},
        scrollThumb = {0.812, 0.847, 0.863, 1},
        sectionText = {0.925, 0.937, 0.945},
        sectionLine = {0.271, 0.353, 0.392, 0.65},
        navLine = {0.271, 0.353, 0.392, 0.9},
        text = {1, 1, 1},
        textActive = {1, 1, 1},
        muted = {0.925, 0.937, 0.945},
        disabled = {0.78, 0.82, 0.85},
    },
}

function UI:GetPalette(win)
    local key = type(win) == "table" and win.design or (type(win) == "string" and win or "forever")

    return UI.PALETTES[key] or UI.PALETTES.forever
end

function D4:GetUIPalette(design)
    return UI:GetPalette(design)
end

function D4:SetUIDesign(design)
    for win in pairs(UI.windows) do
        if win.SetDesign then win:SetDesign(design) end
    end
end
local NEW_DAYS = 5
local NEW_SECONDS = NEW_DAYS * 24 * 60 * 60

function UI:Text(key, ...)
    if key == nil then return "" end
    return D4:TryTrans(key, nil, ...)
end

local function DateToDays(year, month, day)
    if month <= 2 then
        year = year - 1
        month = month + 12
    end

    return 365 * year + math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400) + math.floor((153 * (month - 3) + 2) / 5) + day
end

local function DaysInMonth(year, month)
    if month == 2 then
        if year % 400 == 0 or year % 4 == 0 and year % 100 ~= 0 then return 29 end
        return 28
    end

    if month == 4 or month == 6 or month == 9 or month == 11 then return 30 end
    return 31
end

local function CurrentDate()
    local dateAndTime = _G["C_DateAndTime"]
    if type(dateAndTime) == "table" and type(dateAndTime.GetCurrentCalendarTime) == "function" then
        local ok, current = pcall(dateAndTime.GetCurrentCalendarTime)
        if ok and type(current) == "table" and current.year and current.month and current.monthDay then return current.year, current.month, current.monthDay end
    end

    local getDate = _G["date"]
    if type(getDate) ~= "function" then return nil end
    local ok, current = pcall(getDate, "*t")
    if not ok or type(current) ~= "table" then return nil end
    return current.year, current.month, current.day
end

function UI:IsNew(added)
    if type(added) == "number" then
        local getTime = _G["time"]
        if type(getTime) ~= "function" then return false end
        local ok, now = pcall(getTime)
        if not ok or type(now) ~= "number" then return false end
        local age = now - added
        return age >= 0 and age < NEW_SECONDS
    end

    if type(added) ~= "string" then return false end
    local year, month, day = string.match(added, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    year, month, day = tonumber(year), tonumber(month), tonumber(day)
    if not year or not month or not day or month < 1 or month > 12 or day < 1 or day > DaysInMonth(year, month) then return false end
    local currentYear, currentMonth, currentDay = CurrentDate()
    if not currentYear or not currentMonth or not currentDay then return false end
    local age = DateToDays(currentYear, currentMonth, currentDay) - DateToDays(year, month, day)
    return age >= -1 and age < NEW_DAYS
end

function UI:AddNewBadge(frame, added)
    if not UI:IsNew(added) then return nil end
    if frame == nil or frame.Label == nil or type(frame.CreateFontString) ~= "function" or type(frame.Label.GetPoint) ~= "function" then return nil end
    local point, relativeTo, relativePoint, xOffset, yOffset = frame.Label:GetPoint(1)
    if point == nil then return nil end
    local badge = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.Label:ClearAllPoints()
    badge:SetPoint(point, relativeTo, relativePoint, xOffset, yOffset)
    frame.Label:SetPoint("LEFT", badge, "RIGHT", 4, 0)
    badge:SetWordWrap(false)
    frame.NewBadge = badge
    UI:RefreshNewBadge(frame)
    return badge
end

function UI:RefreshNewBadge(frame)
    if frame == nil or frame.NewBadge == nil then return end
    frame.NewBadge:SetText("|cff66ccff[" .. tostring(UI:Text("LID_NEW")) .. "]|r")
end

function UI:NextName(win, kind)
    win.count = win.count + 1

    return D4:GetName(win, true) .. kind .. win.count
end

function UI:SetSolidColor(texture, r, g, b, a)
    if texture == nil then return end
    if texture.SetColorTexture then
        texture:SetColorTexture(r, g, b, a)
    else
        texture:SetTexture(r, g, b, a)
    end
end

function UI:ApplyWindow(win)
    for key, value in pairs(UI.WindowMixin) do
        win[key] = value
    end
end

function UI:Add(win, frame, height, label, stretch, search, added, setting)
    local element = {
        ["frame"] = frame,
        ["height"] = height or UI.ROW,
        ["label"] = string.lower(label or ""),
        ["keywords"] = string.lower(search or ""),
        ["filter"] = win.search ~= nil,
        ["stretch"] = stretch == true,
        ["category"] = win.category,
        ["depth"] = 0,
        ["isCategory"] = false,
        ["collapsed"] = false,
        ["match"] = true,
        ["selfMatch"] = true,
        ["added"] = added,
        ["settingLabel"] = setting and setting.label,
        ["whatsNew"] = setting and setting.whatsNew,
        ["setting"] = setting,
    }

    if win.category then element.depth = win.category.depth + 1 end

    tinsert(win.elements, element)
    frame.uiElement = element
    UI:AddNewBadge(frame, added)
    if win.design ~= nil and win.design ~= "forever" and not win.layoutSuspended then
        UI:ApplyElementTheme(element, UI:GetPalette(win))
    end
    win:Layout()

    return element
end

function UI:SetLabel(element, text)
    if element == nil then return end
    element.label = string.lower(text or "")
    UI:RefreshNewBadge(element.frame)
end

function UI:ChoicesFromMap(map, current)
    local values = {}
    local seen = {}
    for value in pairs(map or {}) do
        tinsert(values, value)
        seen[value] = true
    end

    if current ~= nil and not seen[current] then tinsert(values, current) end
    table.sort(
        values,
        function(a, b)
            if type(a) == type(b) then return a < b end

            return tostring(a) < tostring(b)
        end
    )

    local choices = {}
    for _, value in ipairs(values) do
        tinsert(
            choices,
            {
                ["value"] = value,
                ["label"] = (map and map[value]) or tostring(value)
            }
        )
    end

    return choices
end

local dropdownWatcher = nil
local dropdownOpenTime = 0

function UI:CloseDropdowns()
    if UI.openList then
        UI.openList:Hide()
        UI.openList = nil
    end

    UI.openListOwner = nil
    if dropdownWatcher ~= nil then dropdownWatcher:UnregisterAllEvents() end
end

function UI:OpenDropdown(list, owner)
    if list == nil then return end
    UI:CloseDropdowns()
    if dropdownWatcher == nil then
        dropdownWatcher = CreateFrame("Frame")
        dropdownWatcher:SetScript(
            "OnEvent",
            function()
                if UI.openList == nil or not UI.openList:IsShown() then
                    UI:CloseDropdowns()

                    return
                end

                local now = GetTime and GetTime() or 0
                if now <= dropdownOpenTime then return end
                if UI.openList:IsMouseOver() then return end
                if UI.openListOwner ~= nil and UI.openListOwner.IsMouseOver and UI.openListOwner:IsMouseOver() then return end
                UI:CloseDropdowns()
            end
        )
    end

    list:Show()
    UI.openList = list
    UI.openListOwner = owner
    dropdownOpenTime = (GetTime and GetTime() or 0) + 0.05
    pcall(dropdownWatcher.RegisterEvent, dropdownWatcher, "GLOBAL_MOUSE_DOWN")
end

function UI:HasAncestor(element, category)
    local parent = element.category
    while parent do
        if parent == category then return true end
        parent = parent.category
    end

    return false
end

function UI:GetRootCategory(element)
    if element == nil then return nil end
    local current = element.isCategory and element or element.category
    while current and current.category do
        current = current.category
    end

    if current and current.isCategory then return current end
    return nil
end

function UI:GetPageCategory(element)
    if element == nil then return nil end
    local current = element.isCategory and element or element.category
    local fallback = nil
    while current do
        if current.isCategory then
            if current.isPage then return current end
            fallback = current
        end

        current = current.category
    end

    return fallback
end

function UI.WindowMixin:IsElementVisible(element)
    if not element.match or element.hidden then return false end
    if self.pages and not self.searching and self.activePage ~= nil then
        local page = UI:GetPageCategory(element)
        if page ~= nil and page ~= self.activePage then return false end
    end

    local parent = element.category
    while parent do
        if parent.hidden then return false end
        if parent.collapsed and not self.searching then return false end
        if parent.hideChildrenWhenOff and parent.moduleEnabled == false and not self.searching then return false end
        parent = parent.category
    end

    return true
end

function UI.WindowMixin:SetElementShown(frame, shown)
    local element = frame and (frame.uiElement or frame.element)
    if element == nil then return end
    local hidden = not shown
    if (element.hidden == true) == hidden then return end
    element.hidden = hidden
    self:Layout()
end

function UI.WindowMixin:AddRequirement(frame, requiredFrame)
    local element = frame and (frame.uiElement or frame.element)
    local required = requiredFrame and (requiredFrame.uiElement or requiredFrame.element)
    if element == nil or required == nil or element == required then return end
    element.requires = element.requires or {}
    tinsert(element.requires, required)
end

function UI.WindowMixin:AddDependency(frame, isEnabled, depth)
    if frame == nil then return nil end
    local element = frame.uiElement or frame.element
    if element ~= nil then element.depth = (element.depth or 0) + (depth or 1) end
    self.dependencies = self.dependencies or {}
    tinsert(self.dependencies, {
        ["frame"] = frame,
        ["isEnabled"] = isEnabled,
    })

    return frame
end

function UI.WindowMixin:UpdateDependencies()
    for _, dependency in ipairs(self.dependencies or {}) do
        local frame = dependency.frame
        local enabled = dependency.isEnabled == nil or dependency.isEnabled() == true
        if frame.slider and enabled then
            frame.slider:Enable()
        elseif frame.slider then
            frame.slider:Disable()
        else
            frame:SetEnabled(enabled)
        end

        local holder = frame.holder or frame
        holder:SetAlpha(enabled and 1 or 0.5)
    end
end

function UI.WindowMixin:RefreshIconMatrices()
    for _, matrix in ipairs(self.iconMatrices or {}) do
        if matrix.Refresh then matrix:Refresh() end
    end
end

local Skin = {}
local SKIN_BTN_KEYS = {"Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled", "Center", "Background", "Arrow"}
local SKIN_TEX_GETTERS = {"GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture"}

function Skin.Child(frame, key)
    if frame == nil then return nil end
    local v = frame[key]
    if v == nil and frame.GetName then
        local nm = frame:GetName()
        if nm then v = _G[nm .. key] end
    end

    if type(v) == "table" and type(v.SetAlpha) == "function" then return v end

    return nil
end

function Skin.NewRecord(win, target)
    win.skinRecords = win.skinRecords or {}
    local rec = {target = target, hide = {}, alpha = {}, show = {}}
    tinsert(win.skinRecords, rec)

    return rec
end

function Skin.Hide(rec, reg)
    if reg == nil or rec.alpha[reg] ~= nil then return end
    rec.alpha[reg] = reg.GetAlpha and reg:GetAlpha() or 1
    tinsert(rec.hide, reg)
end

function Skin.HideKeys(rec, frame, keys)
    for _, key in ipairs(keys) do
        Skin.Hide(rec, Skin.Child(frame, key))
    end
end

function Skin.HideButtonTextures(rec, btn)
    for _, getter in ipairs(SKIN_TEX_GETTERS) do
        if type(btn[getter]) == "function" then Skin.Hide(rec, btn[getter](btn)) end
    end
end

function Skin.HideTextures(rec, frame)
    if frame == nil or frame.GetRegions == nil then return end
    for _, reg in ipairs({frame:GetRegions()}) do
        if reg.d4KeepTexture ~= true and reg.GetObjectType and reg:GetObjectType() == "Texture" then Skin.Hide(rec, reg) end
    end
end

function Skin.AddBox(rec, parent, layer, insetL, insetR, insetT, insetB)
    local l, r, t, b = insetL or 0, insetR or 0, insetT or 0, insetB or 0
    local bg = parent:CreateTexture(nil, layer or "BACKGROUND")
    bg:SetPoint("TOPLEFT", parent, "TOPLEFT", l, -t)
    bg:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -r, b)
    bg:Hide()
    tinsert(rec.show, bg)
    local edges = {}
    local function Edge(p1, p2, o1x, o1y, o2x, o2y, w, h)
        local e = parent:CreateTexture(nil, "BORDER")
        e:SetPoint(p1, parent, p1, o1x, o1y)
        e:SetPoint(p2, parent, p2, o2x, o2y)
        if w then e:SetWidth(w) end
        if h then e:SetHeight(h) end
        e:Hide()
        tinsert(rec.show, e)

        return e
    end

    edges[1] = Edge("TOPLEFT", "TOPRIGHT", l, -t, -r, -t, nil, 1)
    edges[2] = Edge("BOTTOMLEFT", "BOTTOMRIGHT", l, b, -r, b, nil, 1)
    edges[3] = Edge("TOPLEFT", "BOTTOMLEFT", l, -t, l, b, 1, nil)
    edges[4] = Edge("TOPRIGHT", "BOTTOMRIGHT", -r, -t, -r, b, 1, nil)

    return bg, edges
end

function Skin.PaintEdges(edges, color)
    for _, e in ipairs(edges) do
        UI:SetSolidColor(e, unpack(color))
    end
end

function Skin.ApplyRecord(rec, p)
    local modern = p.native ~= true
    for _, reg in ipairs(rec.hide) do
        if reg.SetAlpha then reg:SetAlpha(modern and 0 or (rec.alpha[reg] or 1)) end
    end

    for _, reg in ipairs(rec.show) do
        if reg.SetShown then reg:SetShown(modern) end
    end

    if rec.update then rec.update(p, modern) end
end

function UI.WindowMixin:SkinButton(btn, glyph)
    if btn == nil or btn.d4Skinned then return end
    btn.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, btn)
    Skin.HideKeys(rec, btn, SKIN_BTN_KEYS)
    Skin.HideButtonTextures(rec, btn)
    Skin.HideTextures(rec, btn)
    local bg, edges = Skin.AddBox(rec, btn, "BACKGROUND")
    local label = glyph ~= nil and btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") or nil
    if label ~= nil then
        label:SetPoint("CENTER", btn, "CENTER", 0, 0)
        label:SetText(glyph)
        label:Hide()
        tinsert(rec.show, label)
    end

    local origColor = nil
    local hovered = false
    local function RefreshBtn()
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end

    rec.update = function(p, modern)
        local fs = btn.Text or (btn.GetFontString and btn:GetFontString())
        if fs ~= nil and origColor == nil then
            origColor = fs.GetTextColor and {fs:GetTextColor()} or {1, 0.82, 0}
        end

        if not modern then
            if fs and origColor then fs:SetTextColor(unpack(origColor)) end

            return
        end

        local enabled = btn.IsEnabled == nil or btn:IsEnabled()
        local bgColor = (hovered and enabled) and (p.hover or p.control) or (p.control or p.pillBg)
        UI:SetSolidColor(bg, unpack(bgColor))
        Skin.PaintEdges(edges, enabled and (p.cardBorder or p.windowBorder) or (p.cardBorderOff or p.windowBorder))
        if fs then fs:SetTextColor(unpack(enabled and p.text or p.disabled)) end
        if label then label:SetTextColor(unpack(not enabled and p.disabled or (hovered and p.text or p.muted))) end
    end

    btn.d4RefreshSkin = RefreshBtn
    btn:HookScript("OnEnter", function()
        hovered = true
        RefreshBtn()
    end)
    btn:HookScript("OnLeave", function()
        hovered = false
        RefreshBtn()
    end)
    btn:HookScript("OnEnable", RefreshBtn)
    btn:HookScript("OnDisable", RefreshBtn)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI.WindowMixin:SkinCloseButton(close)
    if close == nil or close.d4Skinned then return end
    close.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, close)
    Skin.HideButtonTextures(rec, close)
    local bg = close:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", close, "TOPLEFT", 3, -3)
    bg:SetPoint("BOTTOMRIGHT", close, "BOTTOMRIGHT", -3, 3)
    bg:Hide()
    local xText = close:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    xText:SetPoint("CENTER", close, "CENTER", 0, 0)
    xText:SetText("X")
    xText:Hide()
    tinsert(rec.show, xText)
    local hovered = false
    rec.update = function(p, modern)
        if not modern then
            bg:Hide()

            return
        end

        bg:SetShown(hovered)
        if hovered then UI:SetSolidColor(bg, unpack(p.hover or p.control)) end
        if hovered then
            xText:SetTextColor(1, 0.4, 0.4)
        else
            xText:SetTextColor(unpack(p.muted))
        end
    end

    close:HookScript("OnEnter", function()
        hovered = true
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)
    close:HookScript("OnLeave", function()
        hovered = false
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI.WindowMixin:SkinNavToggle(toggle)
    if toggle == nil or toggle.d4Skinned then return end
    toggle.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, toggle)
    local bg, edges = Skin.AddBox(rec, toggle, "BACKGROUND", 2, 2, 2, 2)
    local glyph = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    glyph:SetPoint("CENTER", toggle, "CENTER", 0, 0)
    glyph:Hide()
    tinsert(rec.show, glyph)
    local hovered = false
    local function CaptureTex()
        for _, getter in ipairs(SKIN_TEX_GETTERS) do
            if type(toggle[getter]) == "function" then
                local tex = toggle[getter](toggle)
                if tex ~= nil then
                    if rec.alpha[tex] == nil then Skin.Hide(rec, tex) end
                    if UI:GetPalette(win).native ~= true then tex:SetAlpha(0) end
                end
            end
        end
    end

    rec.update = function(p, modern)
        if not modern then return end
        CaptureTex()
        UI:SetSolidColor(bg, unpack(hovered and (p.hover or p.control) or (p.control or p.pillBg)))
        Skin.PaintEdges(edges, p.cardBorder or p.windowBorder)
        glyph:SetText(win.navCollapsed and ">" or "<")
        glyph:SetTextColor(unpack(hovered and p.text or p.muted))
    end

    if hooksecurefunc ~= nil then
        if toggle.SetNormalTexture ~= nil then
            hooksecurefunc(toggle, "SetNormalTexture", function()
                local p = UI:GetPalette(win)
                if p.native ~= true then rec.update(p, true) end
            end)
        end

        if toggle.SetPushedTexture ~= nil then
            hooksecurefunc(toggle, "SetPushedTexture", function()
                local p = UI:GetPalette(win)
                if p.native ~= true then rec.update(p, true) end
            end)
        end
    end

    toggle:HookScript("OnEnter", function()
        hovered = true
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)
    toggle:HookScript("OnLeave", function()
        hovered = false
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI.WindowMixin:SkinEditBox(box, isSearch)
    if box == nil or box.d4Skinned then return end
    box.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, box)
    Skin.HideKeys(rec, box, {"Left", "Middle", "Right"})
    Skin.HideTextures(rec, box)
    local bg, edges = Skin.AddBox(rec, box, "BACKGROUND", isSearch and -2 or -4, 0, 0, 0)
    local focused = false
    local origColor = box.GetTextColor and {box:GetTextColor()} or {1, 1, 1}
    rec.update = function(p, modern)
        if not modern then
            if box.SetTextColor then box:SetTextColor(unpack(origColor)) end
            if box.Hint then box.Hint:SetTextColor(0.5, 0.5, 0.5) end

            return
        end

        UI:SetSolidColor(bg, unpack(p.control or p.pillBg))
        Skin.PaintEdges(edges, focused and p.accent or (p.cardBorder or p.windowBorder))
        if box.SetTextColor then box:SetTextColor(unpack(p.text)) end
        if box.Hint then box.Hint:SetTextColor(unpack(p.muted)) end
    end

    box:HookScript("OnEditFocusGained", function()
        focused = true
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)
    box:HookScript("OnEditFocusLost", function()
        focused = false
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI.WindowMixin:SkinCheckButton(cb)
    if cb == nil or cb.d4Skinned then return end
    cb.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, cb)
    Skin.HideButtonTextures(rec, cb)
    if cb.GetCheckedTexture then Skin.Hide(rec, cb:GetCheckedTexture()) end
    if cb.GetDisabledCheckedTexture then Skin.Hide(rec, cb:GetDisabledCheckedTexture()) end
    local inset = math.max(2, math.floor((cb:GetWidth() or 20) * 0.16 + 0.5))
    local bg, edges = Skin.AddBox(rec, cb, "BACKGROUND", inset, inset, inset, inset)
    local mark = cb:CreateTexture(nil, "OVERLAY")
    mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    mark:SetPoint("TOPLEFT", cb, "TOPLEFT", inset + 1, -(inset + 1))
    mark:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", -(inset + 1), inset + 1)
    mark:Hide()
    cb.d4CheckMark = mark
    local function RefreshCB()
        local p = UI:GetPalette(win)
        if p.native ~= true then rec.update(p, true) end
    end

    rec.update = function(p, modern)
        if not modern then
            mark:Hide()

            return
        end

        local checked = cb:GetChecked() == true
        local enabled = cb.IsEnabled == nil or cb:IsEnabled()
        UI:SetSolidColor(bg, unpack(checked and (p.accentDark or p.selected) or (p.control or p.pillBg)))
        Skin.PaintEdges(edges, checked and p.accent or (p.cardBorder or p.windowBorder))
        mark:SetShown(checked)
        if checked then
            if mark.SetDesaturated then mark:SetDesaturated(true) end
            local alpha = (enabled and cb.d4Partial ~= true) and 1 or 0.45
            mark:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], alpha)
        end
    end

    cb.d4RefreshSkin = RefreshCB
    if hooksecurefunc ~= nil and cb.SetChecked ~= nil then
        hooksecurefunc(cb, "SetChecked", RefreshCB)
    end

    cb:HookScript("OnClick", RefreshCB)
    cb:HookScript("OnEnable", RefreshCB)
    cb:HookScript("OnDisable", RefreshCB)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI.WindowMixin:SkinSlider(slider, box)
    if slider == nil or slider.d4Skinned then return end
    slider.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, slider)
    Skin.HideTextures(rec, slider)
    Skin.HideKeys(rec, slider, {"Left", "Middle", "Right", "Back", "NineSlice", "Thumb"})
    if slider.Back ~= nil and slider.Back.GetRegions ~= nil then Skin.HideTextures(rec, slider.Back) end
    if slider.NineSlice ~= nil and slider.NineSlice.GetRegions ~= nil then Skin.HideTextures(rec, slider.NineSlice) end
    local thumb = slider.GetThumbTexture and slider:GetThumbTexture()
    if thumb then Skin.Hide(rec, thumb) end
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetHeight(4)
    track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    track:Hide()
    tinsert(rec.show, track)
    local fill = slider:CreateTexture(nil, "BORDER")
    fill:SetHeight(4)
    fill:SetPoint("LEFT", track, "LEFT", 0, 0)
    fill:Hide()
    tinsert(rec.show, fill)
    local handle = slider:CreateTexture(nil, "OVERLAY")
    handle:SetSize(12, 12)
    handle:Hide()
    tinsert(rec.show, handle)
    local function SyncPos()
        local vmin, vmax = slider:GetMinMaxValues()
        local span = math.max(0.0001, (vmax or 100) - (vmin or 0))
        local pct = math.max(0, math.min(1, ((slider:GetValue() or 0) - (vmin or 0)) / span))
        local w = math.max(1, slider:GetWidth() or 100)
        local px = pct * w
        fill:SetWidth(math.max(1, px))
        handle:ClearAllPoints()
        handle:SetPoint("CENTER", track, "LEFT", px, 0)
    end

    rec.update = function(p, modern)
        if not modern then return end
        UI:SetSolidColor(track, unpack(p.trackBg or p.selected))
        UI:SetSolidColor(fill, unpack(p.trackFill or p.accentDark))
        UI:SetSolidColor(handle, unpack(p.thumb or p.accent))
        SyncPos()
    end

    slider:HookScript("OnValueChanged", function()
        if UI:GetPalette(win).native ~= true then SyncPos() end
    end)
    slider:HookScript("OnSizeChanged", function()
        if UI:GetPalette(win).native ~= true then SyncPos() end
    end)

    Skin.ApplyRecord(rec, UI:GetPalette(win))
    if box ~= nil then self:SkinEditBox(box, false) end
end

function UI.WindowMixin:SkinDropdown(control, dec, inc)
    if control == nil or control.d4Skinned then return end
    control.d4Skinned = true
    local mainBtn = control.Dropdown or control
    if mainBtn ~= nil and not mainBtn.d4Skinned then
        self:SkinButton(mainBtn)
        local rec = Skin.NewRecord(self, mainBtn)
        local arrow = mainBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        arrow:SetPoint("RIGHT", mainBtn, "RIGHT", -8, 0)
        arrow:SetText("v")
        arrow:Hide()
        tinsert(rec.show, arrow)
        rec.update = function(p, modern)
            if modern then arrow:SetTextColor(unpack(p.muted)) end
        end

        if hooksecurefunc ~= nil and mainBtn.d4RefreshSkin ~= nil then
            if mainBtn.SetText ~= nil then hooksecurefunc(mainBtn, "SetText", mainBtn.d4RefreshSkin) end
            if mainBtn.SetDefaultText ~= nil then hooksecurefunc(mainBtn, "SetDefaultText", mainBtn.d4RefreshSkin) end
            if mainBtn.Update ~= nil then hooksecurefunc(mainBtn, "Update", mainBtn.d4RefreshSkin) end
        end

        Skin.ApplyRecord(rec, UI:GetPalette(self))
    end

    if dec ~= nil then self:SkinButton(dec, "<") end
    if inc ~= nil then self:SkinButton(inc, ">") end
end

function UI.WindowMixin:SkinScrollBar(bar)
    if bar == nil or bar.d4Skinned then return end
    bar.d4Skinned = true
    local win = self
    local rec = Skin.NewRecord(win, bar)
    local track = bar.Track
    local thumb = (track and track.Thumb) or bar.Thumb or (bar.GetThumbTexture and bar:GetThumbTexture())
    if track then Skin.HideTextures(rec, track) end
    Skin.HideTextures(rec, bar)
    local fill = nil
    if thumb then
        if thumb.GetRegions then Skin.HideTextures(rec, thumb) end
        if thumb.GetObjectType and thumb:GetObjectType() == "Texture" then Skin.Hide(rec, thumb) end
        local parent = (thumb.CreateTexture ~= nil) and thumb or bar
        fill = parent:CreateTexture(nil, "ARTWORK")
        fill:SetWidth(6)
        fill:SetPoint("TOP", thumb, "TOP", 0, -1)
        fill:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 1)
        fill:Hide()
        tinsert(rec.show, fill)
    end

    rec.update = function(p, modern)
        if not modern or fill == nil then return end
        UI:SetSolidColor(fill, unpack(p.scrollThumb or p.thumb))
    end

    if bar.Back then self:SkinButton(bar.Back, "^") end
    if bar.Forward then self:SkinButton(bar.Forward, "v") end
    local up = Skin.Child(bar, "ScrollUpButton")
    local down = Skin.Child(bar, "ScrollDownButton")
    if up then self:SkinButton(up, "^") end
    if down then self:SkinButton(down, "v") end

    Skin.ApplyRecord(rec, UI:GetPalette(win))
end

function UI:ApplyElementTheme(element, p)
    local f = element and element.frame
    if f == nil then return end
    if f.ApplyTheme ~= nil then
        f:ApplyTheme(p)
    elseif element.isCategory then
        if f.Label then f.Label:SetTextColor(unpack(p.textActive)) end
        if f.Desc then f.Desc:SetTextColor(unpack(p.muted)) end
        if f.Line then UI:SetSolidColor(f.Line, unpack(p.navLine)) end
    else
        if f.Label then f.Label:SetTextColor(unpack(p.native and {1, 0.82, 0} or p.text)) end
        if f.Low then f.Low:SetTextColor(unpack(p.muted)) end
        if f.High then f.High:SetTextColor(unpack(p.muted)) end
        if f.Text then f.Text:SetTextColor(unpack(p.text)) end
    end
end

function UI.WindowMixin:ApplyThemeToElements()
    local p = UI:GetPalette(self)
    for _, rec in ipairs(self.skinRecords or {}) do
        Skin.ApplyRecord(rec, p)
    end

    for _, element in ipairs(self.elements or {}) do
        UI:ApplyElementTheme(element, p)
    end

    if self.RefreshNav then self:RefreshNav() end
end

function UI.WindowMixin:RefreshModuleGrids()
    for _, grid in ipairs(self.moduleGrids or {}) do
        if grid.Refresh then grid:Refresh() end
    end

    self:RefreshIconMatrices()
end

function UI.WindowMixin:SyncModuleToggle(key, enabled)
    local header = self.moduleCategories and self.moduleCategories[key]
    if header ~= nil and header.SetModuleEnabled ~= nil then
        header:SetModuleEnabled(enabled, true)
    end

    if enabled == false and self.pages and self.activePage ~= nil and header ~= nil and header.element ~= nil and UI:HasAncestor(self.activePage, header.element) then
        self.activePage = header.element
        self.navSelected = header.element
    end

    self:RefreshModuleGrids()
    self:UpdateDependencies()
    self:Layout()
end

function UI:MatchRequirements(element)
    if element.requires == nil then return end
    for _, required in ipairs(element.requires) do
        if not required.match then
            required.match = true
            UI:MatchRequirements(required)
        end
    end
end

function UI.WindowMixin:SetCategoryOrder(keys)
    local elements = {}
    local blocks = {}
    local blocksByKey = {}
    local block = nil
    for _, element in ipairs(self.elements) do
        if element.isCategory and element.level == 1 then
            block = {element}
            tinsert(blocks, block)
            if blocksByKey[element.key] == nil then blocksByKey[element.key] = block end
        elseif block then
            tinsert(block, element)
        else
            tinsert(elements, element)
        end
    end

    local used = {}
    local ordered = {}
    for _, key in ipairs(keys or {}) do
        local found = blocksByKey[key]
        if found and not used[found] then
            used[found] = true
            tinsert(ordered, found)
        end
    end

    for _, remaining in ipairs(blocks) do
        if not used[remaining] then tinsert(ordered, remaining) end
    end

    for _, entry in ipairs(ordered) do
        for _, element in ipairs(entry) do
            tinsert(elements, element)
        end
    end

    self.elements = elements
    self:Layout()
end

function UI.WindowMixin:SuspendLayout()
    self.layoutSuspended = true
end

function UI.WindowMixin:ResumeLayout()
    self.layoutSuspended = false
    if self.design ~= nil and self.design ~= "forever" then self:ApplyThemeToElements() end
    self:Layout()
    if self.LayoutSideTabs then self:LayoutSideTabs() end
end

function UI.WindowMixin:RefreshLanguage()
    for _, element in ipairs(self.elements) do
        local frame = element.frame
        local setting = element.setting
        if element.checkbox and element.checkbox.UpdateLabel then
            element.checkbox:UpdateLabel()
        elseif frame and frame.UpdateLabel then
            frame:UpdateLabel()
        elseif frame and frame.Label and setting and setting.label then
            local text = UI:Text(setting.label)
            frame.Label:SetText(text)
            UI:SetLabel(element, text)
        else
            UI:RefreshNewBadge(frame)
        end
    end

    if self.search and self.search.Hint then self.search.Hint:SetText(UI:Text(self.search.hintLabel or "LID_SEARCH")) end
    if self.RefreshNav then self:RefreshNav() end
    if self.RefreshSideTabs then self:RefreshSideTabs() end
    self:Layout()
end

function UI.WindowMixin:Layout()
    if self.layoutSuspended then return end
    if self.pages and not self.searching and self.activePage == nil then
        for _, element in ipairs(self.elements) do
            if element.isCategory and element.level == 1 and not element.hidden then
                self.activePage = element
                break
            end
        end
    end

    local y = -UI.PADDING
    local pageBase = (self.activePage and self.activePage.depth or 0) + 1
    for _, element in ipairs(self.elements) do
        if self:IsElementVisible(element) then
            local depth = element.depth
            if self.pages and not self.searching then
                if element == self.activePage then
                    depth = 0
                elseif depth > 0 then
                    depth = math.max(0, depth - pageBase)
                end
            end
            local x = UI.PADDING + depth * UI.INDENT
            local width = math.max(1, self.contentWidth - x - UI.PADDING)
            if element.stretch then element.frame:SetWidth(width) end
            if element.frame.OnLayout ~= nil then
                local newHeight = element.frame:OnLayout(width)
                if type(newHeight) == "number" and newHeight > 0 then element.height = newHeight end
            end

            element.frame:ClearAllPoints()
            element.frame:SetPoint("TOPLEFT", self.content, "TOPLEFT", x, y)
            element.frame:Show()
            element.offsetY = -y
            y = y - element.height - UI.SPACING
        else
            element.offsetY = nil
            element.frame:Hide()
        end
    end

    if self.scroll then self.content:SetWidth(self.contentWidth) end
    self.content:SetHeight(math.max(1, -y + UI.PADDING))
    self:UpdateScroll()
    if self.nav then self:RefreshNav() end
end

function UI.WindowMixin:UpdateScroll()
    if self.scrollBox == nil then return end
    if self.scrollBox.FullUpdate == nil then return end
    if ScrollBoxConstants == nil then return end
    self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
end

function UI.WindowMixin:Filter(text)
    text = string.lower(strtrim(text or ""))
    self.searching = text ~= ""
    for _, element in ipairs(self.elements) do
        if element.frame and element.frame.OnFilter ~= nil then element.frame:OnFilter(text) end
        if element.filter and self.searching then
            element.selfMatch = string.find(element.label, text, 1, true) ~= nil
            if not element.selfMatch and element.keywords ~= "" then element.selfMatch = string.find(element.keywords, text, 1, true) ~= nil end
            if not element.selfMatch and element.frame and element.frame.HasFilterMatch ~= nil then element.selfMatch = element.frame:HasFilterMatch() == true end
        else
            element.selfMatch = true
        end

        element.match = element.selfMatch
    end

    if self.searching then
        for _, category in ipairs(self.elements) do
            if category.isCategory and category.selfMatch then
                for _, child in ipairs(self.elements) do
                    if UI:HasAncestor(child, category) then child.match = true end
                end
            end
        end

        for _, element in ipairs(self.elements) do
            if element.match and not element.hidden then UI:MatchRequirements(element) end
        end

        for _, category in ipairs(self.elements) do
            if category.isCategory and not category.match then
                for _, child in ipairs(self.elements) do
                    if child.match and not child.hidden and UI:HasAncestor(child, category) then
                        category.match = true
                        break
                    end
                end
            end
        end
    end

    self:Layout()
end
