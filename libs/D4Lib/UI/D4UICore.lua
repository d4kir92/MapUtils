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
        windowBorder = {0.22, 0.25, 0.31, 1},
        navBg = {0.055, 0.06, 0.072, 0.96},
        accent = {0.36, 0.78, 0.98, 1},
        accentSoft = {0.24, 0.56, 0.92, 0.22},
        cardBg = {0.085, 0.095, 0.125, 0.92},
        cardBgOff = {0.06, 0.065, 0.085, 0.78},
        cardSelected = {0.11, 0.22, 0.32, 0.9},
        cardHead = {0.11, 0.14, 0.2, 0.96},
        cardSubHead = {0.09, 0.11, 0.16, 0.95},
        cardBorder = {0.22, 0.28, 0.38, 0.85},
        cardBorderOff = {0.16, 0.19, 0.25, 0.75},
        rowEven = {0.095, 0.11, 0.145, 0.65},
        rowOdd = {0.068, 0.078, 0.105, 0.5},
        rowHover = {0.32, 0.68, 1, 0.14},
        drawerBg = {0.05, 0.06, 0.09, 0.95},
        pillBg = {0.12, 0.15, 0.21, 0.96},
        pillBorder = {0.28, 0.36, 0.5, 0.88},
        pillText = {0.9, 0.94, 1},
        trackBg = {0.16, 0.19, 0.26, 1},
        trackFill = {0.34, 0.72, 0.98, 0.92},
        thumb = {0.88, 0.94, 1, 1},
        sectionText = {0.56, 0.68, 0.82},
        sectionLine = {0.42, 0.54, 0.7, 0.28},
        navLine = {0.24, 0.3, 0.4, 0.8},
        text = {0.93, 0.94, 0.96},
        textActive = {0.95, 0.98, 1},
        muted = {0.6, 0.66, 0.76},
        disabled = {0.48, 0.52, 0.58},
    },
    ["materialdark"] = {
        native = false,
        light = false,
        windowBg = {0.078, 0.071, 0.094, 0.98},
        titleBg = {0.114, 0.106, 0.125, 1},
        windowBorder = {0.286, 0.271, 0.31, 1},
        navBg = {0.095, 0.088, 0.108, 0.97},
        accent = {0.816, 0.737, 1, 1},
        accentSoft = {0.31, 0.216, 0.545, 0.42},
        cardBg = {0.114, 0.106, 0.125, 0.95},
        cardBgOff = {0.085, 0.08, 0.096, 0.8},
        cardSelected = {0.24, 0.18, 0.38, 0.92},
        cardHead = {0.169, 0.161, 0.188, 0.98},
        cardSubHead = {0.135, 0.128, 0.15, 0.96},
        cardBorder = {0.286, 0.271, 0.31, 0.9},
        cardBorderOff = {0.2, 0.19, 0.22, 0.75},
        rowEven = {0.14, 0.132, 0.156, 0.75},
        rowOdd = {0.105, 0.098, 0.118, 0.6},
        rowHover = {0.9, 0.88, 0.92, 0.09},
        drawerBg = {0.09, 0.084, 0.102, 0.96},
        pillBg = {0.18, 0.17, 0.21, 0.96},
        pillBorder = {0.36, 0.33, 0.42, 0.9},
        pillText = {0.9, 0.88, 0.92},
        trackBg = {0.22, 0.21, 0.25, 1},
        trackFill = {0.816, 0.737, 1, 0.92},
        thumb = {0.94, 0.9, 1, 1},
        sectionText = {0.68, 0.65, 0.74},
        sectionLine = {0.42, 0.39, 0.48, 0.35},
        navLine = {0.286, 0.271, 0.31, 0.85},
        text = {0.902, 0.878, 0.914},
        textActive = {0.96, 0.94, 1},
        muted = {0.62, 0.6, 0.66},
        disabled = {0.46, 0.44, 0.48},
    },
    ["materiallight"] = {
        native = false,
        light = true,
        windowBg = {0.95, 0.93, 0.97, 0.98},
        titleBg = {0.91, 0.88, 0.94, 1},
        windowBorder = {0.72, 0.68, 0.76, 1},
        navBg = {0.92, 0.9, 0.95, 0.98},
        accent = {0.404, 0.314, 0.643, 1},
        accentSoft = {0.404, 0.314, 0.643, 0.18},
        cardBg = {0.985, 0.975, 0.995, 0.98},
        cardBgOff = {0.94, 0.925, 0.96, 0.92},
        cardSelected = {0.88, 0.83, 0.95, 0.96},
        cardHead = {0.915, 0.89, 0.945, 0.98},
        cardSubHead = {0.945, 0.93, 0.965, 0.98},
        cardBorder = {0.76, 0.73, 0.8, 0.95},
        cardBorderOff = {0.82, 0.79, 0.85, 0.85},
        rowEven = {0.955, 0.94, 0.97, 0.9},
        rowOdd = {0.985, 0.978, 0.995, 0.9},
        rowHover = {0.114, 0.106, 0.125, 0.08},
        drawerBg = {0.93, 0.915, 0.955, 0.98},
        pillBg = {0.9, 0.87, 0.94, 0.98},
        pillBorder = {0.66, 0.62, 0.74, 0.95},
        pillText = {0.12, 0.11, 0.15},
        trackBg = {0.82, 0.79, 0.86, 1},
        trackFill = {0.404, 0.314, 0.643, 0.92},
        thumb = {0.32, 0.24, 0.54, 1},
        sectionText = {0.42, 0.38, 0.48},
        sectionLine = {0.7, 0.66, 0.76, 0.65},
        navLine = {0.76, 0.73, 0.8, 0.9},
        text = {0.114, 0.106, 0.125},
        textActive = {0.24, 0.16, 0.46},
        muted = {0.42, 0.39, 0.46},
        disabled = {0.58, 0.56, 0.62},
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

function UI.WindowMixin:ApplyThemeToElements()
    local p = UI:GetPalette(self)
    for _, element in ipairs(self.elements or {}) do
        local f = element.frame
        if f ~= nil then
            if f.ApplyTheme ~= nil then
                f:ApplyTheme(p)
            elseif element.isCategory then
                if f.Label then f.Label:SetTextColor(unpack(p.textActive)) end
                if f.Desc then f.Desc:SetTextColor(unpack(p.muted)) end
                if f.Line then UI:SetSolidColor(f.Line, unpack(p.navLine)) end
            else
                if f.Label then f.Label:SetTextColor(unpack(p.text)) end
                if f.Low then f.Low:SetTextColor(unpack(p.muted)) end
                if f.High then f.High:SetTextColor(unpack(p.muted)) end
                if f.Text then f.Text:SetTextColor(unpack(p.text)) end
            end
        end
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
