local _, D4 = ...
local PIN_SIZE = 26
local BOSS_PIN_SIZE = 34
local BOSS_PIN_BASE_SCALE = 0.72
local PIN_REF_ART_SIZE = 620
local PIN_ART_SCALE_MIN = 0.35
local PIN_ART_SCALE_MAX = 4
local PIN_RING_SCALE = 1.55
local PIN_RING_TEXTURE = "Interface\\Minimap\\MiniMap-TrackingBorder"
local PIN_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local BOSS_PORTRAIT_FALLBACK = "Interface\\Icons\\INV_Misc_QuestionMark"
local DEAD_MARK = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local ITEM_ICON_FALLBACK = 134400
local LEVEL_SKULL_MIN = 63
local PIN_ICONS = {
    ["entrance"] = {{"Dungeon", "DungeonSkull", "Dungeon-Normal"}, "Interface\\Icons\\INV_Misc_Bone_Skull_02"},
    ["raid"] = {{"Raid", "Dungeon", "DungeonSkull", "Dungeon-Normal"}, "Interface\\Icons\\INV_Misc_Bone_Skull_02"},
    ["down"] = {{"CaveUnderground-Down", "CaveUnderground-Up"}, "Interface\\Icons\\INV_Misc_Map_01"},
    ["up"] = {{"CaveUnderground-Up", "CaveUnderground-Down"}, "Interface\\Icons\\INV_Misc_Map_01"},
    ["queststart"] = {{"QuestNormal", "Quest-Available"}, "Interface\\GossipFrame\\AvailableQuestIcon"},
    ["questend"] = {{"QuestTurnin", "Quest-Complete"}, "Interface\\GossipFrame\\ActiveQuestIcon"},
}

local QUEST_KINDS = {
    ["queststart"] = true,
    ["questend"] = true,
}

function D4:IsInstanceQuestCompleted(questID)
    if C_QuestLog ~= nil and C_QuestLog.IsQuestFlaggedCompleted ~= nil then return C_QuestLog.IsQuestFlaggedCompleted(questID) == true end
    if IsQuestFlaggedCompleted ~= nil then return IsQuestFlaggedCompleted(questID) == true end

    return false
end

function D4:IsInstanceQuestActive(questID)
    if C_QuestLog ~= nil and C_QuestLog.GetLogIndexForQuestID ~= nil then return C_QuestLog.GetLogIndexForQuestID(questID) ~= nil end
    if GetNumQuestLogEntries == nil or GetQuestLogTitle == nil then return false end
    for index = 1, GetNumQuestLogEntries() do
        local _, _, _, isHeader, _, _, _, id = GetQuestLogTitle(index)
        if not isHeader and id == questID then return true end
    end

    return false
end

function D4:IsInstanceQuestPinVisible(row)
    local questID = row[4]
    if type(questID) ~= "number" or D4:IsInstanceQuestCompleted(questID) then return false end
    local active = D4:IsInstanceQuestActive(questID)
    if row[1] == "questend" then return active end
    if active then return false end
    for _, prerequisiteID in ipairs(type(row[6]) == "table" and row[6] or {}) do
        if not D4:IsInstanceQuestCompleted(prerequisiteID) then return false end
    end

    return true
end

local BADGE_STYLES = {
    [0] = {
        ["ring"] = {0.55, 0.5, 0.4},
    },
    [1] = {
        ["ring"] = {0.95, 0.75, 0.25},
        ["dragon"] = "BossDragon-Elite",
    },
    [2] = {
        ["ring"] = {0.85, 0.87, 0.95},
        ["dragon"] = "BossDragon-Rare-Elite",
    },
    [3] = {
        ["ring"] = {0.95, 0.75, 0.25},
        ["dragon"] = "BossDragon-Elite",
    },
    [4] = {
        ["ring"] = {0.85, 0.87, 0.95},
        ["dragon"] = "BossDragon-Rare",
    },
}

local LEVEL_PAIR_LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
local LEVEL_PAIR_RING = {0.95, 0.78, 0.3}
local LEVEL_PAIR_TEXT = {1, 0.92, 0.6}
local levelPairs = nil

local function LevelPairKey(x, y)
    return string.format("%.4f:%.4f", x, y)
end

local function LevelPairBounds(key)
    if D4.GetInstanceArtBounds == nil then return nil end
    local bounds = D4:GetInstanceArtBounds(tostring(key))
    if bounds == nil and key >= 100000 then bounds = D4:GetInstanceArtBounds(math.floor(key / 1000) .. "_" .. key % 1000) end

    return bounds
end

local function LevelPairPoint(bounds, entry)
    if bounds ~= nil and D4.InstanceArtWorld ~= nil then return D4:InstanceArtWorld(bounds, entry[2], entry[3]) end

    return entry[2], entry[3]
end

local function LevelPairRoot(parents, key)
    while parents[key] ~= key do
        key = parents[key]
    end

    return key
end

local function MatchLevelPairs(link, out)
    local boundsLo, boundsHi = LevelPairBounds(link.lo), LevelPairBounds(link.hi)
    if boundsLo == nil or boundsHi == nil then
        boundsLo = nil
        boundsHi = nil
    end

    local candidates = {}
    for _, a in ipairs(link.a) do
        local ax, ay = LevelPairPoint(boundsLo, a)
        for _, b in ipairs(link.b) do
            local bx, by = LevelPairPoint(boundsHi, b)
            local dx, dy = ax - bx, ay - by
            tinsert(candidates, {a, b, dx * dx + dy * dy})
        end
    end

    table.sort(candidates, function(l, r) return l[3] < r[3] end)
    local used = {}
    for _, candidate in ipairs(candidates) do
        local a, b = candidate[1], candidate[2]
        if not used[a] and not used[b] then
            used[a] = true
            used[b] = true
            tinsert(out, {a, b, link.lo})
        end
    end
end

local function SortLevelPairs(l, r)
    if l[3] ~= r[3] then return l[3] < r[3] end
    if l[1][3] ~= r[1][3] then return l[1][3] < r[1][3] end

    return l[1][2] < r[1][2]
end

function D4:BuildInstanceLevelPairs()
    levelPairs = {}
    local data = D4.INSTANCEMAPPINS
    if type(data) ~= "table" then return levelPairs end
    local links, parents, seen = {}, {}, {}
    for key, entries in pairs(data) do
        if type(key) == "number" and type(entries) == "table" then
            for _, entry in ipairs(entries) do
                local target = entry[1] == "level" and entry[4] or nil
                if type(target) == "number" and target ~= key and type(entry[2]) == "number" and type(entry[3]) == "number" then
                    local lo, hi = math.min(key, target), math.max(key, target)
                    local id = lo .. ":" .. hi
                    local link = links[id]
                    if link == nil then
                        link = {
                            ["lo"] = lo,
                            ["hi"] = hi,
                            ["a"] = {},
                            ["b"] = {},
                        }

                        links[id] = link
                    end

                    tinsert(key == lo and link.a or link.b, entry)
                    parents[lo] = parents[lo] or lo
                    parents[hi] = parents[hi] or hi
                    local rootLo, rootHi = LevelPairRoot(parents, lo), LevelPairRoot(parents, hi)
                    if rootLo ~= rootHi then parents[math.max(rootLo, rootHi)] = math.min(rootLo, rootHi) end
                    local pos = LevelPairKey(entry[2], entry[3])
                    seen[pos] = (seen[pos] or 0) + 1
                end
            end
        end
    end

    local groups = {}
    for _, link in pairs(links) do
        local root = LevelPairRoot(parents, link.lo)
        groups[root] = groups[root] or {}
        MatchLevelPairs(link, groups[root])
    end

    for _, list in pairs(groups) do
        table.sort(list, SortLevelPairs)
        for index, pair in ipairs(list) do
            local letter = index <= #LEVEL_PAIR_LETTERS and strsub(LEVEL_PAIR_LETTERS, index, index) or tostring(index)
            for side = 1, 2 do
                local pos = LevelPairKey(pair[side][2], pair[side][3])
                if seen[pos] == 1 then levelPairs[pos] = letter end
            end
        end
    end

    return levelPairs
end

function D4:GetInstanceLevelPairLabel(x, y)
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    if levelPairs == nil then D4:BuildInstanceLevelPairs() end

    return levelPairs[LevelPairKey(x, y)]
end

local function ApplyIcon(texture, def)
    if def.resolved == nil then def.resolved = D4:FindAtlas(def[1]) or def[2] end
    D4:SetIconTexture(texture, def.resolved)
end

local function GetItemTexture(itemID)
    if C_Item ~= nil and C_Item.GetItemIconByID ~= nil then return C_Item.GetItemIconByID(itemID) or ITEM_ICON_FALLBACK end
    if GetItemIcon ~= nil then return GetItemIcon(itemID) or ITEM_ICON_FALLBACK end

    return ITEM_ICON_FALLBACK
end

local function AddMask(owner, texture)
    if owner.CreateMaskTexture == nil or texture.AddMaskTexture == nil then return end
    local mask = owner:CreateMaskTexture()
    mask:SetAllPoints(texture)
    mask:SetTexture(PIN_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    texture:AddMaskTexture(mask)
end

local function CreatePin(parent, options)
    local pin = CreateFrame("Button", nil, parent)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints(pin)
    pin.highlight = pin:CreateTexture(nil, "HIGHLIGHT")
    pin.highlight:SetAllPoints(pin)
    pin.highlight:SetBlendMode("ADD")
    pin.highlight:SetAlpha(0.5)
    pin.portrait = pin:CreateTexture(nil, "ARTWORK")
    pin.portrait:SetPoint("TOPLEFT", pin, "TOPLEFT", 2, -2)
    pin.portrait:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", -2, 2)
    pin.ring = pin:CreateTexture(nil, "OVERLAY", nil, 1)
    pin.ring:SetTexture(PIN_RING_TEXTURE)
    pin.ring:SetTexCoord(0, 0.6, 0, 0.6)
    pin.ring:SetPoint("CENTER", pin.portrait, "CENTER", 0, 0)
    pin.rankBorder = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
    pin.rankBorder:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    pin.rankBorder:SetPoint("CENTER", pin.portrait, "CENTER", 0, 0)
    pin.rankBorder:Hide()
    local scale = (BOSS_PIN_SIZE - 4) / 64
    local badgeSize = BOSS_PIN_SIZE * 0.5
    pin.dragon = pin:CreateTexture(nil, "OVERLAY", nil, 2)
    pin.dragon:SetSize(256 * scale, 128 * scale)
    pin.dragon:SetPoint("CENTER", pin, "CENTER", -54 * scale, -20 * scale)
    pin.dead = pin:CreateTexture(nil, "OVERLAY", nil, 3)
    pin.dead:SetTexture(DEAD_MARK)
    pin.dead:SetPoint("TOPLEFT", pin.portrait, "TOPLEFT", 1, -1)
    pin.dead:SetPoint("BOTTOMRIGHT", pin.portrait, "BOTTOMRIGHT", -1, 1)
    pin.dead:Hide()
    pin.badge = CreateFrame("Frame", nil, pin)
    pin.badge:SetSize(badgeSize, badgeSize)
    pin.badge:SetPoint("CENTER", pin, "CENTER", 32 * scale, -30 * scale)
    pin.badgeRing = pin.badge:CreateTexture(nil, "BORDER")
    pin.badgeRing:SetAllPoints(pin.badge)
    pin.badgeFill = pin.badge:CreateTexture(nil, "ARTWORK")
    pin.badgeFill:SetPoint("TOPLEFT", pin.badge, "TOPLEFT", 1.5, -1.5)
    pin.badgeFill:SetPoint("BOTTOMRIGHT", pin.badge, "BOTTOMRIGHT", -1.5, 1.5)
    pin.badgeFill:SetColorTexture(0.05, 0.04, 0.03, 0.95)
    pin.badgeText = pin.badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pin.badgeText:SetAllPoints(pin.badge)
    pin.badgeText:SetJustifyH("CENTER")
    pin.badgeText:SetJustifyV("MIDDLE")
    pin.badgeText:SetWordWrap(false)
    local fontFile = pin.badgeText:GetFont()
    if fontFile then pin.badgeText:SetFont(fontFile, 10, "OUTLINE") end
    pin.badgeSkull = pin.badge:CreateTexture(nil, "OVERLAY")
    pin.badgeSkull:SetSize(badgeSize - 5, badgeSize - 5)
    pin.badgeSkull:SetPoint("CENTER", pin.badge, "CENTER", 0, 0)
    pin.badgeSkull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    AddMask(pin, pin.portrait)
    AddMask(pin.badge, pin.badgeRing)
    AddMask(pin.badge, pin.badgeFill)
    if options.onEnter then pin:SetScript("OnEnter", options.onEnter) end
    if options.onLeave then pin:SetScript("OnLeave", options.onLeave) end
    if options.onMouseUp then pin:SetScript("OnMouseUp", options.onMouseUp) end

    return pin
end

local function StylePin(pin, row, media, killed)
    local isBoss = row[1] == "boss"
    local isItem = row[1] == "item"
    local size = isBoss and BOSS_PIN_SIZE or PIN_SIZE
    pin:SetSize(size, size)
    pin.portrait:SetShown(isBoss or isItem)
    pin.portrait:SetDesaturated(false)
    pin.portrait:SetVertexColor(1, 1, 1)
    pin.icon:SetShown(not isBoss and not isItem)
    pin.ring:SetSize((size - 4) * PIN_RING_SCALE, (size - 4) * PIN_RING_SCALE)
    pin.ring:Hide()
    pin.rankBorder:SetSize(size - 1, size - 1)
    pin.rankBorder:SetShown(isBoss or isItem)
    pin.rankBorder:SetVertexColor(1, 1, 1, 1)
    pin.rankBorder:SetDesaturated(false)
    pin.dragon:Hide()
    pin.dead:Hide()
    pin.badge:Hide()
    pin.highlight:SetTexture(nil)
    if isBoss then
        pcall(pin.portrait.SetTexCoord, pin.portrait, 0, 1, 0, 1)
        if not row[7] or SetPortraitTextureFromCreatureDisplayID == nil or not pcall(SetPortraitTextureFromCreatureDisplayID, pin.portrait, row[7]) then pin.portrait:SetTexture(BOSS_PORTRAIT_FALLBACK) end
        if killed then
            pin.portrait:SetDesaturated(true)
            pin.portrait:SetVertexColor(0.6, 0.6, 0.6)
            pin.dead:Show()
        end
        local style = BADGE_STYLES[row[8]] or BADGE_STYLES[0]
        pin.rankBorder:SetVertexColor(style.ring[1], style.ring[2], style.ring[3], 1)
        pin.rankBorder:SetDesaturated(killed == true)
        if style.dragon and media and D4.IsBossDragonShown ~= nil and D4:IsBossDragonShown(row[8]) then
            pin.dragon:SetTexture(media .. style.dragon)
            pin.dragon:Show()
        end

        local level = row[6] or nil
        local isSkull = row[8] == 3 or (level ~= nil and level >= LEVEL_SKULL_MIN)
        if level == nil and not isSkull then return end
        pin.badgeRing:SetColorTexture(style.ring[1], style.ring[2], style.ring[3], 1)
        pin.badgeText:SetShown(not isSkull)
        pin.badgeSkull:SetShown(isSkull)
        local badgeSize = BOSS_PIN_SIZE * 0.5
        if not isSkull then
            local levelString = tostring(level)
            pin.badgeText:ClearAllPoints()
            pin.badgeText:SetPoint("TOPLEFT", pin.badge, "TOPLEFT", 1, 0)
            pin.badgeText:SetPoint("BOTTOMRIGHT", pin.badge, "BOTTOMRIGHT", 1, 0)
            pin.badgeText:SetText(levelString)
            pin.badgeText:SetTextColor(D4:GetLevelDifficultyColor(level))
            badgeSize = math.max(badgeSize, math.ceil(pin.badgeText.GetUnboundedStringWidth and pin.badgeText:GetUnboundedStringWidth() or pin.badgeText:GetStringWidth()) + 5)
        end

        pin.badge:SetSize(badgeSize, badgeSize)

        pin.badge:Show()
    elseif isItem then
        pin.portrait:SetTexture(GetItemTexture(row[4]))
        pcall(pin.portrait.SetTexCoord, pin.portrait, 0.07, 0.93, 0.07, 0.93)
    else
        local def = QUEST_KINDS[row[1]] and PIN_ICONS[row[1]] or row[1] == "entrance" and PIN_ICONS[row[4] == "raid" and "raid" or "entrance"] or row[5] and PIN_ICONS["up"] or PIN_ICONS["down"]
        ApplyIcon(pin.icon, def)
        ApplyIcon(pin.highlight, def)
        local pairLabel = row[1] == "level" and D4:GetInstanceLevelPairLabel(row[2], row[3]) or nil
        if pairLabel == nil then return end
        local badgeSize = BOSS_PIN_SIZE * 0.5
        pin.badgeRing:SetColorTexture(LEVEL_PAIR_RING[1], LEVEL_PAIR_RING[2], LEVEL_PAIR_RING[3], 1)
        pin.badgeSkull:Hide()
        pin.badgeText:ClearAllPoints()
        pin.badgeText:SetPoint("TOPLEFT", pin.badge, "TOPLEFT", 1, 0)
        pin.badgeText:SetPoint("BOTTOMRIGHT", pin.badge, "BOTTOMRIGHT", 1, 0)
        pin.badgeText:SetText(pairLabel)
        pin.badgeText:SetTextColor(LEVEL_PAIR_TEXT[1], LEVEL_PAIR_TEXT[2], LEVEL_PAIR_TEXT[3])
        pin.badgeText:Show()
        pin.badge:SetSize(badgeSize, badgeSize)
        pin.badge:Show()
    end
end

local TOGGLE_STYLE = {
    ["size"] = 20,
    ["step"] = 28,
    ["ringScale"] = 1.55,
    ["bg"] = {0.07, 0.07, 0.09, 0.92},
    ["on"] = {0.26, 0.86, 0.36},
    ["off"] = {0.78, 0.26, 0.26},
    ["neutral"] = {0.72, 0.62, 0.4},
    ["onHover"] = {0.42, 0.98, 0.5},
    ["offHover"] = {0.95, 0.38, 0.38},
    ["neutralHover"] = {0.95, 0.84, 0.54},
}

local TOGGLES = {
    {"boss", {{}, "Interface\\TargetingFrame\\UI-RaidTargetingIcons"}, {0.75, 1, 0.25, 0.5}},
    {"item", {{}, "Interface\\Icons\\INV_Misc_Bag_10"}, {0.08, 0.92, 0.08, 0.92}},
    {"quest", {{}, "Interface\\GossipFrame\\AvailableQuestIcon"}},
    {"entrance", PIN_ICONS["entrance"]},
    {"level", PIN_ICONS["up"]},
}

function D4:CreateInstanceRoundButton(parent, options)
    options = options or {}
    local size = options.size or TOGGLE_STYLE.size
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button:SetHitRectInsets(-3, -3, -3, -3)
    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints(button)
    button.bg:SetColorTexture(TOGGLE_STYLE.bg[1], TOGGLE_STYLE.bg[2], TOGGLE_STYLE.bg[3], TOGGLE_STYLE.bg[4])
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    button.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
    button.highlight:SetAllPoints(button.icon)
    if type(options.icon) == "table" then
        ApplyIcon(button.icon, options.icon)
        ApplyIcon(button.highlight, options.icon)
    elseif options.icon ~= nil then
        D4:SetIconTexture(button.icon, options.icon)
        D4:SetIconTexture(button.highlight, options.icon)
    end
    if options.texCoord ~= nil then
        button.icon:SetTexCoord(unpack(options.texCoord))
        button.highlight:SetTexCoord(unpack(options.texCoord))
    end

    button.highlight:SetBlendMode("ADD")
    button.highlight:SetAlpha(0.35)
    button.ring = button:CreateTexture(nil, "OVERLAY", nil, 1)
    button.ring:SetTexture(PIN_RING_TEXTURE)
    button.ring:SetTexCoord(0, 0.6, 0, 0.6)
    button.ring:SetSize(size * TOGGLE_STYLE.ringScale, size * TOGGLE_STYLE.ringScale)
    button.ring:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.ring:SetDesaturated(true)
    if button.CreateMaskTexture ~= nil and button.icon.AddMaskTexture ~= nil then
        local mask = button:CreateMaskTexture()
        mask:SetAllPoints(button)
        mask:SetTexture(PIN_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        button.bg:AddMaskTexture(mask)
        button.icon:AddMaskTexture(mask)
        button.highlight:AddMaskTexture(mask)
    end

    button._ringState = "neutral"
    button._hovered = false
    function button:ApplyRingVisual()
        local state = self._ringState or "neutral"
        local color = self._hovered and TOGGLE_STYLE[state .. "Hover"] or TOGGLE_STYLE[state] or TOGGLE_STYLE.neutral
        self.ring:SetVertexColor(color[1], color[2], color[3])
        self.icon:SetDesaturated(state == "off")
        self.icon:SetAlpha(state == "on" and 1 or (state == "neutral" and 0.78 or 0.45))
    end

    function button:SetRingState(state)
        self._ringState = state or "neutral"
        self:ApplyRingVisual()
    end

    button:SetScript("OnEnter", function(sel)
        sel._hovered = true
        sel:ApplyRingVisual()
        if options.onEnter ~= nil then options.onEnter(sel) end
    end)

    button:SetScript("OnLeave", function(sel)
        sel._hovered = false
        sel:ApplyRingVisual()
        if options.onLeave ~= nil then options.onLeave(sel) end
    end)

    if options.onClick ~= nil then button:SetScript("OnClick", options.onClick) end
    button:ApplyRingVisual()

    return button
end

local InstancePins = {}
InstancePins.__index = InstancePins
function InstancePins:IsKindEnabled(kind)
    if QUEST_KINDS[kind] then kind = "quest" end
    return self.options.isEnabled == nil or self.options.isEnabled(kind) ~= false
end

function InstancePins:UpdateToggles()
    if self.toggles == nil then return end
    for _, button in ipairs(self.toggles.buttons) do
        local enabled = self:IsKindEnabled(button.kind)
        button:SetRingState(enabled and "on" or "off")
    end
end

function InstancePins:CreateToggles(parent)
    if self.toggles ~= nil then return self.toggles end
    local set = self
    local options = self.options
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize((#TOGGLES - 1) * TOGGLE_STYLE.step + TOGGLE_STYLE.size, TOGGLE_STYLE.size)
    bar.buttons = {}
    local function ShowTooltip(sel)
        if options.getToggleText == nil then return end
        GameTooltip:SetOwner(sel, "ANCHOR_TOP", 0, 6)
        GameTooltip:SetText(options.getToggleText(sel.kind, set:IsKindEnabled(sel.kind)))
        GameTooltip:Show()
    end

    for index, def in ipairs(TOGGLES) do
        local button = D4:CreateInstanceRoundButton(bar, {
            ["icon"] = def[2],
            ["texCoord"] = def[3],
            ["onEnter"] = ShowTooltip,
            ["onLeave"] = function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end,
            ["onClick"] = function(sel)
                if options.setEnabled == nil then return end
                options.setEnabled(sel.kind, not set:IsKindEnabled(sel.kind))
                set:UpdateToggles()
                if GameTooltip:IsOwned(sel) then ShowTooltip(sel) end
            end,
        })

        button.kind = def[1]
        button:SetPoint("RIGHT", bar, "RIGHT", -(index - 1) * TOGGLE_STYLE.step, 0)
        bar.buttons[index] = button
    end

    self.toggles = bar
    self:UpdateToggles()

    return bar
end

function D4:GetInstancePinArtScale(baseW, baseH)
    if type(baseW) ~= "number" or type(baseH) ~= "number" or baseW <= 0 or baseH <= 0 then return 1 end
    local factor = math.sqrt(baseW * baseH) / PIN_REF_ART_SIZE
    if factor < PIN_ART_SCALE_MIN then return PIN_ART_SCALE_MIN end
    if factor > PIN_ART_SCALE_MAX then return PIN_ART_SCALE_MAX end

    return factor
end

function InstancePins:Update(rows, art, scale, project, artScale)
    scale = scale or 1
    artScale = artScale or 1
    local options = self.options
    local w = art:GetWidth()
    local h = art:GetHeight()
    local baseLevel = self.parent:GetFrameLevel()
    local bossScale = BOSS_PIN_BASE_SCALE * (options.getBossScale ~= nil and options.getBossScale() or 1)
    local count = 0
    for _, row in ipairs(rows or {}) do
        local level = nil
        if row[1] == "level" and options.getLevel then level = options.getLevel(row) end
        if self:IsKindEnabled(row[1]) and (row[1] ~= "level" or level ~= nil) and self:IsQuestRowVisible(row) then
            local px, py = row[2], row[3]
            if project ~= nil then px, py = project(px, py) end
            if px ~= nil and py ~= nil and px >= -0.15 and px <= 1.15 and py >= -0.15 and py <= 1.15 then
                count = count + 1
                local pin = self.pins[count]
                if pin == nil then
                    pin = CreatePin(self.parent, options)
                    self.pins[count] = pin
                end

                local frameLevel = baseLevel + 20 + count * 3
                if row[1] == "boss" then
                    frameLevel = frameLevel + #rows * 3
                elseif QUEST_KINDS[row[1]] then
                    frameLevel = frameLevel + #rows * 6
                end
                if frameLevel > baseLevel + 240 then frameLevel = baseLevel + 240 end
                pin:SetFrameLevel(frameLevel)
                pin.badge:SetFrameLevel(frameLevel + 2)
                pin.row = row
                pin.level = level
                local pinScale = (row[1] == "boss" and bossScale or 1) * artScale / scale
                if pinScale <= 0 then pinScale = 1 end
                pin:SetScale(pinScale)
                local killed = row[1] == "boss" and options.isBossKilled ~= nil and options.isBossKilled(row) == true
                StylePin(pin, row, options.media, killed)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", art, "TOPLEFT", w * px / pinScale, -h * py / pinScale)
                pin:Show()
            end
        end
    end

    for i = count + 1, #self.pins do
        self.pins[i]:Hide()
    end
end

function InstancePins:IsQuestRowVisible(row)
    if not QUEST_KINDS[row[1]] then return true end
    if self.options.isQuestVisible ~= nil then return self.options.isQuestVisible(row) ~= false end

    return D4:IsInstanceQuestPinVisible(row)
end

function InstancePins:Hide()
    for _, pin in ipairs(self.pins) do
        pin:Hide()
    end

    if self.toggles ~= nil then self.toggles:Hide() end
end

function D4:CreateInstancePins(parent, options)
    local set = setmetatable({}, InstancePins)
    set.parent = parent
    set.options = options or {}
    set.pins = {}

    return set
end
