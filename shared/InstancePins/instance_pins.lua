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
local OWNED_MARK = "Interface\\RaidFrame\\ReadyCheck-Ready"
local QUEST_ITEM_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local ITEM_ICON_FALLBACK = 134400
local LEVEL_SKULL_MIN = 63
local PATROL_INTERVAL = 0.05
local PATROL_DEFAULT_SPEED = 0.015
local patrolCache = setmetatable({}, {__mode = "k"})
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

local PIN_TIER = {
    ["boss"] = 2,
    ["item"] = 3,
    ["marker"] = 3,
    ["objective"] = 3,
    ["queststart"] = 4,
    ["questend"] = 4,
}

local ITEM_PIN_QUESTS = {
    [5535] = {1049},
    [5861] = {1160},
    [7669] = {2201, 2339},
    [7670] = {2201, 2339},
    [7671] = {2201, 2339},
    [7672] = {2204, 2339},
    [11309] = {4123},
    [17696] = {7029, 7041},
    [17757] = {7067},
    [17761] = {7067},
    [17762] = {7067},
    [17763] = {7067},
    [17764] = {7067},
    [17765] = {7067},
    [258296] = {93404},
    [267137] = {-94973, -94980},
    [267138] = {-94973, -94980},
    [268579] = {-95189, -95204},
    [270308] = {95775, 95787},
    [270309] = {95775, 95787},
    [270310] = {95775, 95787},
    [270311] = {95775, 95787},
    [275521] = {-95189, -95204},
    [280438] = {-97288},
}

local ITEM_PIN_TWINS = {
    [267137] = 267138,
    [267138] = 267137,
    [268579] = 275521,
    [275521] = 268579,
}

local startItemQuestMap = nil
local function AddQuestCandidate(list, seen, questID)
    if type(questID) ~= "number" or questID == 0 then return end
    local id = math.abs(questID)
    if id > 0 and not seen[id] then
        seen[id] = true
        tinsert(list, id)
    end
end

local function GetQuestSideForItemPin(questID)
    local sides = D4.QUESTSIDES
    if type(sides) == "table" and sides[questID] ~= nil then return sides[questID] end
    local info = D4.QUESTINFO and D4.QUESTINFO[questID]
    if type(info) == "table" and info[4] ~= nil then return info[4] end

    return nil
end

local function GetItemPinQuests(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return nil, false end
    local list, seen = {}, {}
    local isStart = false
    local known = ITEM_PIN_QUESTS[itemID]
    if known ~= nil then
        for _, qid in ipairs(known) do
            if type(qid) == "number" and qid < 0 then isStart = true end
            AddQuestCandidate(list, seen, qid)
        end
    end

    if D4.QUESTSTARTITEMS ~= nil then
        if startItemQuestMap == nil then
            startItemQuestMap = {}
            for qid, entry in pairs(D4.QUESTSTARTITEMS) do
                local id = type(entry) == "table" and entry[1] or nil
                if type(id) == "number" and id > 0 then
                    local bucket = startItemQuestMap[id]
                    if bucket == nil then
                        bucket = {}
                        startItemQuestMap[id] = bucket
                    end

                    tinsert(bucket, qid)
                end
            end
        end

        local fromStart = startItemQuestMap[itemID]
        if fromStart ~= nil then
            isStart = true
            for _, qid in ipairs(fromStart) do
                AddQuestCandidate(list, seen, qid)
            end
        end
    end

    local fromMapUtils = D4.QUESTITEMS and D4.QUESTITEMS[itemID]
    if type(fromMapUtils) == "number" then
        if fromMapUtils < 0 then isStart = true end
        AddQuestCandidate(list, seen, fromMapUtils)
    elseif type(fromMapUtils) == "table" then
        for _, qid in ipairs(fromMapUtils) do
            if type(qid) == "number" and qid < 0 then isStart = true end
            AddQuestCandidate(list, seen, qid)
        end
    end

    if #list == 0 then return nil, false end

    return list, isStart
end

function D4:IsInstanceItemQuestCompleted(itemID)
    local quests = GetItemPinQuests(itemID)
    if quests == nil then return false end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local playerSide = faction == "Alliance" and 1 or faction == "Horde" and 2 or nil
    local hasSideInfo = false
    local matching = {}
    for _, qid in ipairs(quests) do
        local side = GetQuestSideForItemPin(qid)
        if side == 1 or side == 2 then hasSideInfo = true end
        if playerSide == nil or side == nil or side == 0 or side == 3 or side == playerSide then tinsert(matching, qid) end
    end

    if hasSideInfo and playerSide ~= nil then
        if #matching == 0 then return false end
        for _, qid in ipairs(matching) do
            if not D4:IsInstanceQuestCompleted(qid) then return false end
        end

        return true
    end

    for _, qid in ipairs(quests) do
        if D4:IsInstanceQuestCompleted(qid) then return true end
    end

    return false
end

local function IsInstanceQuestItem(itemID)
    if GetItemPinQuests(itemID) ~= nil then return true end
    local getInstant = C_Item ~= nil and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if getInstant ~= nil then
        local ok, _, _, _, _, _, classID = pcall(getInstant, itemID)
        if ok and classID == QUEST_ITEM_CLASS then return true end
    end

    return false
end

local function GetInventoryItemCount(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return 0 end
    local getCount = C_Item ~= nil and C_Item.GetItemCount or GetItemCount
    if getCount == nil then return 0 end
    local ok, count = pcall(getCount, itemID)

    return ok and type(count) == "number" and count or 0
end

function D4:IsInstanceItemOwned(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    if not IsInstanceQuestItem(itemID) then return false end
    if GetInventoryItemCount(itemID) > 0 then return true end
    local twin = ITEM_PIN_TWINS[itemID]

    return twin ~= nil and GetInventoryItemCount(twin) > 0
end

function D4:IsInstanceItemPinVisible(itemID)
    if type(itemID) ~= "number" or itemID <= 0 then return false end
    local quests, isStart = GetItemPinQuests(itemID)
    if quests == nil or isStart then return true end
    for _, qid in ipairs(quests) do
        if D4:IsInstanceQuestActive(qid) then return true end
    end

    return false
end

function D4:GetInstanceItemPinAlpha(row)
    return row ~= nil and row[1] == "item" and D4:IsInstanceItemQuestCompleted(row[4]) and 0.5 or 1
end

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

function D4:IsInstanceQuestReady(questID)
    if not D4:IsInstanceQuestActive(questID) then return false end
    if C_QuestLog ~= nil then
        for _, name in ipairs({"ReadyForTurnIn", "IsComplete"}) do
            local fn = C_QuestLog[name]
            if type(fn) == "function" then
                local ok, done = pcall(fn, questID)
                if ok and done ~= nil then return done == true end
            end
        end
    end
    if GetQuestLogIndexByID ~= nil and GetQuestLogTitle ~= nil then
        local ok, index = pcall(GetQuestLogIndexByID, questID)
        if ok and type(index) == "number" and index > 0 then
            local isComplete = select(6, GetQuestLogTitle(index))
            return isComplete == 1 or isComplete == true
        end
    end
    if GetNumQuestLogEntries ~= nil and GetQuestLogTitle ~= nil then
        for index = 1, GetNumQuestLogEntries() do
            local _, _, _, isHeader, _, isComplete, _, id = GetQuestLogTitle(index)
            if not isHeader and id == questID then return isComplete == 1 or isComplete == true end
        end
    end

    return false
end

function D4:IsInstanceMarkerPinVisible(row)
    if row == nil then return false end
    local quest = row.quest
    if quest == nil then return row[1] ~= "objective" end
    if type(quest) == "number" then
        if quest <= 0 then return row[1] ~= "objective" end
        return D4:IsInstanceQuestActive(quest) and not D4:IsInstanceQuestReady(quest)
    end
    if type(quest) == "table" then
        if #quest == 0 then return row[1] ~= "objective" end
        for _, qid in ipairs(quest) do
            if type(qid) == "number" and qid > 0 and D4:IsInstanceQuestActive(qid) and not D4:IsInstanceQuestReady(qid) then return true end
        end

        return false
    end

    return row[1] ~= "objective"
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

local function IsSquareIcon(icon)
    if type(icon) == "number" then return true end
    if type(icon) ~= "string" then return false end

    return strfind(strlower(icon), "^interface\\icons\\") ~= nil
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
    pin.owned = pin:CreateTexture(nil, "OVERLAY", nil, 3)
    pin.owned:SetTexture(OWNED_MARK)
    pin.owned:SetPoint("TOPLEFT", pin.portrait, "TOPLEFT", 1, -1)
    pin.owned:SetPoint("BOTTOMRIGHT", pin.portrait, "BOTTOMRIGHT", -1, 1)
    pin.owned:Hide()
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
    pin.realBadge = CreateFrame("Frame", nil, pin)
    pin.realBadge:SetSize(badgeSize, badgeSize)
    pin.realBadge:SetPoint("CENTER", pin, "CENTER", 32 * scale, 30 * scale)
    pin.realRing = pin.realBadge:CreateTexture(nil, "BORDER")
    pin.realRing:SetAllPoints(pin.realBadge)
    pin.realFill = pin.realBadge:CreateTexture(nil, "ARTWORK", nil, 0)
    pin.realFill:SetPoint("TOPLEFT", pin.realBadge, "TOPLEFT", 1.5, -1.5)
    pin.realFill:SetPoint("BOTTOMRIGHT", pin.realBadge, "BOTTOMRIGHT", -1.5, 1.5)
    pin.realFill:SetColorTexture(0.05, 0.04, 0.03, 0.95)
    pin.realIcon = pin.realBadge:CreateTexture(nil, "ARTWORK", nil, 1)
    pin.realIcon:SetPoint("TOPLEFT", pin.realBadge, "TOPLEFT", 2, -2)
    pin.realIcon:SetPoint("BOTTOMRIGHT", pin.realBadge, "BOTTOMRIGHT", -2, 2)
    pcall(pin.realIcon.SetTexCoord, pin.realIcon, 0.08, 0.92, 0.08, 0.92)
    pin.realCheck = pin.realBadge:CreateTexture(nil, "OVERLAY", nil, 2)
    pin.realCheck:SetSize(badgeSize - 2, badgeSize - 2)
    pin.realCheck:SetPoint("CENTER", pin.realBadge, "CENTER", 0, 0)
    pin.realCheck:SetTexture(OWNED_MARK)
    pin.realCheck:Hide()
    pin.realBadge:Hide()
    pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pin.label:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", 4, -2)
    local labelFont, labelSize = pin.label:GetFont()
    if labelFont then pin.label:SetFont(labelFont, labelSize + 2, "THICKOUTLINE") end
    pin.label:Hide()
    AddMask(pin, pin.portrait)
    AddMask(pin.badge, pin.badgeRing)
    AddMask(pin.badge, pin.badgeFill)
    AddMask(pin.realBadge, pin.realRing)
    AddMask(pin.realBadge, pin.realFill)
    AddMask(pin.realBadge, pin.realIcon)
    if options.onEnter then pin:SetScript("OnEnter", options.onEnter) end
    if options.onLeave then pin:SetScript("OnLeave", options.onLeave) end
    if options.onMouseUp then pin:SetScript("OnMouseUp", options.onMouseUp) end

    return pin
end

local function StylePin(pin, row, media, killed, realInfo)
    local isBoss = row[1] == "boss"
    local isItem = row[1] == "item"
    local isMarker = row[1] == "marker" or row[1] == "objective"
    local isRoundMarker = isMarker and IsSquareIcon(row[4])
    local usePortrait = isBoss or isItem or isRoundMarker
    local size = isBoss and BOSS_PIN_SIZE or PIN_SIZE
    pin:SetSize(size, size)
    pin.portrait:SetShown(usePortrait)
    pin.portrait:SetDesaturated(false)
    pin.portrait:SetVertexColor(1, 1, 1)
    pin.icon:SetShown(not usePortrait)
    pin.ring:SetSize((size - 4) * PIN_RING_SCALE, (size - 4) * PIN_RING_SCALE)
    pin.ring:Hide()
    pin.rankBorder:SetSize(size - 1, size - 1)
    pin.rankBorder:SetShown(usePortrait)
    pin.rankBorder:SetVertexColor(1, 1, 1, 1)
    pin.rankBorder:SetDesaturated(false)
    pin.dragon:Hide()
    pin.dead:Hide()
    pin.owned:Hide()
    pin.badge:Hide()
    pin.realBadge:Hide()
    pin.realCheck:Hide()
    pin.label:Hide()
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

        if type(realInfo) == "table" then
            local collected = realInfo.collected == true
            if collected then
                pin.realRing:SetColorTexture(0.28, 0.85, 0.38, 1)
            else
                pin.realRing:SetColorTexture(0.95, 0.78, 0.28, 1)
            end
            pin.realIcon:SetTexture(realInfo.icon or "Interface\\Icons\\INV_Misc_Coin_16")
            pin.realIcon:SetDesaturated(collected)
            pin.realIcon:SetAlpha(collected and 0.55 or 1)
            pin.realCheck:SetShown(collected)
            pin.realBadge:Show()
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
        if row.debugEntry == nil and D4:IsInstanceItemOwned(row[4]) then
            pin.portrait:SetVertexColor(0.65, 0.65, 0.65)
            pin.owned:Show()
        end
    elseif isMarker then
        local icon = row[4] or ITEM_ICON_FALLBACK
        if isRoundMarker then
            pin.portrait:SetTexture(icon)
            pcall(pin.portrait.SetTexCoord, pin.portrait, 0.07, 0.93, 0.07, 0.93)
            if row[1] == "objective" or row.quest ~= nil then pin.rankBorder:SetVertexColor(1, 0.82, 0.2, 1) end
        else
            D4:SetIconTexture(pin.icon, icon, true)
            D4:SetIconTexture(pin.highlight, icon, true)
        end
        if row.label ~= nil and row.label ~= "" then
            pin.label:SetText(row.label)
            pin.label:Show()
        end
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

function D4:CreateInstancePatrolToggle(parent, options)
    options = options or {}
    local button = D4:CreateInstanceRoundButton(parent, {
        ["size"] = options.size,
        ["onEnter"] = options.onEnter,
        ["onLeave"] = options.onLeave,
        ["onClick"] = options.onClick,
    })
    button.icon:Hide()
    button.highlight:Hide()

    local function MakeBar(w, h, x)
        local tex = button:CreateTexture(nil, "ARTWORK")
        tex:SetSize(w, h)
        tex:SetPoint("CENTER", button, "CENTER", x, 0)
        tex:SetColorTexture(1, 1, 1, 1)

        return tex
    end

    button.pauseBars = {MakeBar(2.5, 9, -2.5), MakeBar(2.5, 9, 2.5)}
    button.playBars = {
        MakeBar(1.6, 9, -2.4),
        MakeBar(1.6, 7, -1.0),
        MakeBar(1.6, 5, 0.4),
        MakeBar(1.6, 3, 1.8),
        MakeBar(1.4, 1.4, 3.0),
    }

    local baseApply = button.ApplyRingVisual
    function button:ApplyRingVisual()
        baseApply(self)
        local playing = self._ringState == "on"
        local r, g, b, a = 0.95, 0.92, 0.82, 1
        if not playing then
            r, g, b, a = 0.78, 0.78, 0.78, 0.85
        end
        if self._hovered then
            r, g, b, a = 1, 1, 1, 1
        end
        for i = 1, #self.pauseBars do
            local bar = self.pauseBars[i]
            bar:SetShown(playing)
            bar:SetColorTexture(r, g, b, a)
        end
        for i = 1, #self.playBars do
            local bar = self.playBars[i]
            bar:SetShown(not playing)
            bar:SetColorTexture(r, g, b, a)
        end
    end

    function button:SetPlaying(playing)
        self:SetRingState(playing and "on" or "off")
    end

    button:SetPlaying(true)

    return button
end

local InstancePins = {}
InstancePins.__index = InstancePins
function InstancePins:IsKindEnabled(kind)
    if QUEST_KINDS[kind] then kind = "quest" end
    return self.options.isEnabled == nil or self.options.isEnabled(kind) ~= false
end

function InstancePins:IsPatrolEnabled()
    return self.options.isPatrolEnabled == nil or self.options.isPatrolEnabled() ~= false
end

function InstancePins:IsRowKindEnabled(row)
    local kind = row[1]
    if kind == "objective" or kind == "marker" and row.quest ~= nil then kind = "quest" end
    return self:IsKindEnabled(kind)
end

function InstancePins:UpdateToggles()
    if self.toggles == nil then return end
    for _, button in ipairs(self.toggles.buttons) do
        local enabled = self:IsKindEnabled(button.kind)
        button:SetRingState(enabled and "on" or "off")
    end
    local patrolBtn = self.toggles.patrolButton
    local showPatrol = patrolBtn ~= nil and self.hasPatrols == true
    if patrolBtn ~= nil then
        patrolBtn:SetShown(showPatrol)
        if showPatrol then patrolBtn:SetPlaying(self:IsPatrolEnabled()) end
    end
    local count = #TOGGLES + (showPatrol and 1 or 0)
    self.toggles:SetWidth((count - 1) * TOGGLE_STYLE.step + TOGGLE_STYLE.size)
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

    if options.setPatrolEnabled ~= nil then
        local function ShowPatrolTooltip(sel)
            if options.getPatrolToggleText == nil then return end
            GameTooltip:SetOwner(sel, "ANCHOR_TOP", 0, 6)
            GameTooltip:SetText(options.getPatrolToggleText(set:IsPatrolEnabled()))
            GameTooltip:Show()
        end

        local patrolBtn = D4:CreateInstancePatrolToggle(bar, {
            ["onEnter"] = ShowPatrolTooltip,
            ["onLeave"] = function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end,
            ["onClick"] = function(sel)
                options.setPatrolEnabled(not set:IsPatrolEnabled())
                set:UpdateToggles()
                if GameTooltip:IsOwned(sel) then ShowPatrolTooltip(sel) end
            end,
        })
        patrolBtn:SetPoint("RIGHT", bar, "RIGHT", -(#TOGGLES) * TOGGLE_STYLE.step, 0)
        patrolBtn:Hide()
        bar.patrolButton = patrolBtn
    end

    self.toggles = bar
    self:UpdateToggles()

    return bar
end

function D4:InvalidateInstancePatrol(path)
    if path ~= nil then patrolCache[path] = nil end
end

local function GetPatrolMetrics(path, loop)
    local n = type(path) == "table" and #path or 0
    if n < 2 then return nil end
    local closed = loop == true and n >= 3
    local p1, pn = path[1], path[n]
    if type(p1) ~= "table" or type(pn) ~= "table" then return nil end
    local cached = patrolCache[path]
    if cached ~= nil and cached.n == n and cached.closed == closed and cached.x1 == p1[1] and cached.y1 == p1[2] and cached.xn == pn[1] and cached.yn == pn[2] then
        return cached
    end
    local segCount = closed and n or (n - 1)
    local lens = {}
    local total = 0
    for i = 1, segCount do
        local a = path[i]
        local b = path[i < n and (i + 1) or 1]
        if type(a) ~= "table" or type(b) ~= "table" or type(a[1]) ~= "number" or type(a[2]) ~= "number" or type(b[1]) ~= "number" or type(b[2]) ~= "number" then
            return nil
        end
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local len = math.sqrt(dx * dx + dy * dy)
        lens[i] = len
        total = total + len
    end
    if total <= 1e-6 then return nil end
    cached = {
        ["n"] = n,
        ["closed"] = closed,
        ["segCount"] = segCount,
        ["lens"] = lens,
        ["total"] = total,
        ["x1"] = p1[1],
        ["y1"] = p1[2],
        ["xn"] = pn[1],
        ["yn"] = pn[2],
    }
    patrolCache[path] = cached
    return cached
end

function D4:EvalInstancePatrol(path, loop, speed, now)
    local m = GetPatrolMetrics(path, loop)
    if m == nil then return nil end
    local spd = tonumber(speed) or PATROL_DEFAULT_SPEED
    if spd < 0.002 then spd = 0.002 elseif spd > 0.5 then spd = 0.5 end
    local t = now or (GetTime ~= nil and GetTime() or 0)
    local total = m.total
    local dist
    if m.closed then
        dist = (t * spd) % total
    else
        local cycle = total * 2
        dist = (t * spd) % cycle
        if dist > total then dist = cycle - dist end
    end
    local acc = 0
    local n = m.n
    local lens = m.lens
    for i = 1, m.segCount do
        local len = lens[i]
        if dist <= acc + len or i == m.segCount then
            local a = path[i]
            local b = path[i < n and (i + 1) or 1]
            local f = len > 1e-6 and ((dist - acc) / len) or 0
            if f < 0 then f = 0 elseif f > 1 then f = 1 end
            return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
        end
        acc = acc + len
    end
    return path[1][1], path[1][2]
end

local function CreatePatrolDot(parent, onPointClick)
    local dot = CreateFrame("Button", nil, parent)
    dot:SetSize(16, 16)
    dot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    dot.ring = dot:CreateTexture(nil, "BACKGROUND")
    dot.ring:SetAllPoints(dot)
    dot.ring:SetColorTexture(1, 0.82, 0.2, 1)
    dot.fill = dot:CreateTexture(nil, "ARTWORK")
    dot.fill:SetPoint("TOPLEFT", dot, "TOPLEFT", 1.5, -1.5)
    dot.fill:SetPoint("BOTTOMRIGHT", dot, "BOTTOMRIGHT", -1.5, 1.5)
    dot.fill:SetColorTexture(0.1, 0.12, 0.16, 0.95)
    AddMask(dot, dot.ring)
    AddMask(dot, dot.fill)
    dot.text = dot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dot.text:SetAllPoints(dot)
    dot.text:SetJustifyH("CENTER")
    dot.text:SetJustifyV("MIDDLE")
    local fontFile = dot.text:GetFont()
    if fontFile then dot.text:SetFont(fontFile, 9, "OUTLINE") end
    dot.onPointClick = onPointClick
    dot:SetScript("OnClick", function(sel, button)
        if sel.onPointClick ~= nil and sel.pointIndex ~= nil then sel.onPointClick(sel.pointIndex, button, sel.ownerEntry) end
    end)
    dot:Hide()
    return dot
end

local function DrawPatrolSegments(layer, item, art, w, h, project, lineCount)
    local path = item.path
    local n = type(path) == "table" and #path or 0
    if layer.frame.CreateLine == nil or n < 2 then return lineCount end
    local sel = item.selected == true
    local segCount = (item.loop == true and n >= 3) and n or (n - 1)
    local thickness = sel and 2.5 or 1.8
    local r, g, b, a = 1, sel and 0.9 or 0.78, sel and 0.3 or 0.25, sel and 0.85 or 0.42
    for i = 1, segCount do
        local p1 = path[i]
        local p2 = path[i < n and (i + 1) or 1]
        local x1, y1 = p1[1], p1[2]
        local x2, y2 = p2[1], p2[2]
        if project ~= nil then
            x1, y1 = project(x1, y1)
            x2, y2 = project(x2, y2)
        end
        if x1 ~= nil and y1 ~= nil and x2 ~= nil and y2 ~= nil then
            lineCount = lineCount + 1
            local line = layer.lines[lineCount]
            if line == nil then
                line = layer.frame:CreateLine(nil, "ARTWORK")
                layer.lines[lineCount] = line
            end
            line:SetThickness(thickness)
            line:SetColorTexture(r, g, b, a)
            line:ClearAllPoints()
            line:SetStartPoint("TOPLEFT", art, w * x1, -h * y1)
            line:SetEndPoint("TOPLEFT", art, w * x2, -h * y2)
            line:Show()
        end
    end
    return lineCount
end

local function DrawPatrolDots(layer, item, art, w, h, project, baseLevel, onPointClick, dotCount)
    local path = item.path
    local n = type(path) == "table" and #path or 0
    if item.selected ~= true or n < 1 then return dotCount end
    for i = 1, n do
        local pt = path[i]
        local px, py = pt[1], pt[2]
        if project ~= nil then px, py = project(px, py) end
        if px ~= nil and py ~= nil then
            dotCount = dotCount + 1
            local dot = layer.dots[dotCount]
            if dot == nil then
                dot = CreatePatrolDot(layer.parent, onPointClick)
                layer.dots[dotCount] = dot
            end
            dot.onPointClick = onPointClick
            dot.pointIndex = i
            dot.ownerEntry = item.entry
            local active = item.selectedPoint == i
            dot.ring:SetColorTexture(active and 0.25 or 1, active and 1 or 0.82, active and 0.45 or 0.2, 1)
            dot.fill:SetColorTexture(active and 0.12 or 0.1, active and 0.32 or 0.12, active and 0.16 or 0.16, 0.96)
            dot.text:SetText(tostring(i))
            dot.text:SetTextColor(active and 0.9 or 1, 1, active and 0.9 or 0.85)
            dot:SetFrameLevel(baseLevel + 245)
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", art, "TOPLEFT", w * px, -h * py)
            dot:Show()
        end
    end
    return dotCount
end

function D4:CreateInstancePatrolLayer(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame:EnableMouse(false)
    frame:Hide()
    local layer = {
        ["parent"] = parent,
        ["frame"] = frame,
        ["lines"] = {},
        ["dots"] = {},
    }
    function layer:Hide()
        for i = 1, #self.lines do self.lines[i]:Hide() end
        for i = 1, #self.dots do self.dots[i]:Hide() end
        self.frame:Hide()
    end
    function layer:Update(items, art, project, baseLevel, onPointClick)
        if items == nil or #items == 0 or art == nil then
            self:Hide()
            return
        end
        local w = art:GetWidth() or 0
        local h = art:GetHeight() or 0
        if w <= 0 or h <= 0 then
            self:Hide()
            return
        end
        self.frame:SetFrameLevel(baseLevel + 12)
        self.frame:Show()
        local lineCount = 0
        local dotCount = 0
        for _, item in ipairs(items) do
            lineCount = DrawPatrolSegments(self, item, art, w, h, project, lineCount)
            dotCount = DrawPatrolDots(self, item, art, w, h, project, baseLevel, onPointClick, dotCount)
        end
        for i = lineCount + 1, #self.lines do self.lines[i]:Hide() end
        for i = dotCount + 1, #self.dots do self.dots[i]:Hide() end
        if lineCount == 0 and dotCount == 0 then self.frame:Hide() end
    end
    return layer
end

function D4:GetInstancePinArtScale(baseW, baseH)
    if type(baseW) ~= "number" or type(baseH) ~= "number" or baseW <= 0 or baseH <= 0 then return 1 end
    local factor = math.sqrt(baseW * baseH) / PIN_REF_ART_SIZE
    if factor < PIN_ART_SCALE_MIN then return PIN_ART_SCALE_MIN end
    if factor > PIN_ART_SCALE_MAX then return PIN_ART_SCALE_MAX end

    return factor
end

function InstancePins:StepPatrols(now)
    local list = self.patrolPins
    local art = self.patrolArt
    if list == nil or #list == 0 or art == nil or not art:IsVisible() then
        if self.patrolTicker ~= nil then self.patrolTicker:Hide() end
        return
    end
    local w = art:GetWidth() or 0
    local h = art:GetHeight() or 0
    if w <= 0 or h <= 0 then return end
    local project = self.patrolProject
    local t = now or GetTime()
    for i = 1, #list do
        local pin = list[i]
        local row = pin.row
        if pin:IsShown() and row ~= nil and type(row.path) == "table" and not pin:IsMouseOver() then
            local px, py = D4:EvalInstancePatrol(row.path, row.loop, row.speed, t)
            if px ~= nil then
                if project ~= nil then px, py = project(px, py) end
                if px ~= nil and py ~= nil then
                    local pinScale = pin._d4PinScale or 1
                    local ax = w * px / pinScale
                    local ay = -h * py / pinScale
                    if pin._d4Ax == nil or math.abs(ax - pin._d4Ax) > 0.15 or math.abs(ay - pin._d4Ay) > 0.15 then
                        pin._d4Ax = ax
                        pin._d4Ay = ay
                        pin:ClearAllPoints()
                        pin:SetPoint("CENTER", art, "TOPLEFT", ax, ay)
                    end
                end
            end
        end
    end
end

function InstancePins:Update(rows, art, scale, project, artScale)
    scale = scale or 1
    artScale = artScale or 1
    local options = self.options
    local w = art:GetWidth()
    local h = art:GetHeight()
    local baseLevel = self.parent:GetFrameLevel()
    local bossScale = BOSS_PIN_BASE_SCALE * (options.getBossScale ~= nil and options.getBossScale() or 1)
    local patrolPins = self.patrolPins
    local patrolItems = self.patrolItems
    wipe(patrolPins)
    wipe(patrolItems)
    local now = GetTime ~= nil and GetTime() or 0
    local patrolEnabled = self:IsPatrolEnabled()
    local selEntry, selPoint, patrolPaused
    if options.getPatrolDebug ~= nil then
        selEntry, selPoint, patrolPaused = options.getPatrolDebug()
    end
    local count = 0
    for _, row in ipairs(rows or {}) do
        local level = nil
        if row[1] == "level" and options.getLevel then level = options.getLevel(row) end
        if self:IsRowKindEnabled(row) and (row[1] ~= "level" or level ~= nil) and self:IsQuestRowVisible(row) and self:IsItemRowVisible(row) and self:IsMarkerRowVisible(row) then
            local killed = row[1] == "boss" and options.isBossKilled ~= nil and options.isBossKilled(row) == true
            local hasPath = row[1] == "boss" and type(row.path) == "table" and #row.path >= 2
            local isSel = selEntry ~= nil and (row.debugEntry == selEntry or row == selEntry)
            local animate = hasPath and not killed and ((isSel and not patrolPaused) or (not isSel and patrolEnabled))
            local px, py = row[2], row[3]
            if animate then
                local ex, ey = D4:EvalInstancePatrol(row.path, row.loop, row.speed, now)
                if ex ~= nil then px, py = ex, ey end
            end
            if project ~= nil then
                local debugMoved = row.debugEntry ~= nil and (row.debugEntry.x ~= row.debugEntry.origX or row.debugEntry.y ~= row.debugEntry.origY)
                if not animate and not debugMoved and type(row.minimap) == "table" and row.minimap[1] ~= nil and row.minimap[2] ~= nil then
                    px, py = row.minimap[1], row.minimap[2]
                else
                    px, py = project(px, py)
                end
            end
            if px ~= nil and py ~= nil and px >= -0.15 and px <= 1.15 and py >= -0.15 and py <= 1.15 then
                count = count + 1
                local pin = self.pins[count]
                if pin == nil then
                    pin = CreatePin(self.parent, options)
                    self.pins[count] = pin
                end

                pin.row = row
                pin.level = level
                local pinScale = (row[1] == "boss" and bossScale or 1) * artScale / scale
                if pinScale <= 0 then pinScale = 1 end
                pin._d4PinScale = pinScale
                pin:SetScale(pinScale)
                local realInfo = row[1] == "boss" and options.getBossReal ~= nil and options.getBossReal(row) or nil
                StylePin(pin, row, options.media, killed, realInfo)
                pin:SetAlpha(D4:GetInstanceItemPinAlpha(row))
                local ax = w * px / pinScale
                local ay = -h * py / pinScale
                pin._d4Ax = ax
                pin._d4Ay = ay
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", art, "TOPLEFT", ax, ay)
                pin:Show()
                if animate then tinsert(patrolPins, pin) end
            end
            if hasPath and (not killed or isSel) then
                tinsert(patrolItems, {
                    ["path"] = row.path,
                    ["loop"] = row.loop == true,
                    ["selected"] = isSel,
                    ["selectedPoint"] = isSel and selPoint or nil,
                    ["entry"] = row.debugEntry or row,
                })
            elseif isSel and type(row.path) == "table" and #row.path == 1 then
                tinsert(patrolItems, {
                    ["path"] = row.path,
                    ["loop"] = false,
                    ["selected"] = true,
                    ["selectedPoint"] = selPoint,
                    ["entry"] = row.debugEntry or row,
                })
            end
        end
    end

    local order = 0
    for tier = 1, 4 do
        for i = 1, count do
            local pin = self.pins[i]
            if (PIN_TIER[pin.row[1]] or 1) == tier then
                order = order + 1
                local frameLevel = baseLevel + 20 + order * 3
                if frameLevel > baseLevel + 240 then frameLevel = baseLevel + 240 end
                pin:SetFrameLevel(frameLevel)
                pin.badge:SetFrameLevel(frameLevel + 2)
                pin.realBadge:SetFrameLevel(frameLevel + 2)
            end
        end
    end

    for i = count + 1, #self.pins do
        self.pins[i]:Hide()
    end

    self.hasPatrols = #patrolItems > 0
    if #patrolItems > 0 then
        if self.patrolLayer == nil then self.patrolLayer = D4:CreateInstancePatrolLayer(self.parent) end
        self.patrolLayer:Update(patrolItems, art, project, baseLevel, options.onPatrolPointClick)
    elseif self.patrolLayer ~= nil then
        self.patrolLayer:Hide()
    end

    self.patrolArt = art
    self.patrolProject = project
    if #patrolPins > 0 then
        if self.patrolTicker == nil then
            local ticker = CreateFrame("Frame", nil, self.parent)
            ticker.elapsed = 0
            ticker:SetScript("OnUpdate", function(sel, elapsed)
                sel.elapsed = sel.elapsed + elapsed
                if sel.elapsed < PATROL_INTERVAL then return end
                sel.elapsed = 0
                self:StepPatrols()
            end)
            self.patrolTicker = ticker
        end
        self.patrolTicker:Show()
    elseif self.patrolTicker ~= nil then
        self.patrolTicker:Hide()
    end
end

function InstancePins:IsQuestRowVisible(row)
    if not QUEST_KINDS[row[1]] then return true end
    if self.options.isQuestVisible ~= nil then return self.options.isQuestVisible(row) ~= false end

    return D4:IsInstanceQuestPinVisible(row)
end

function InstancePins:IsItemRowVisible(row)
    if row[1] ~= "item" then return true end
    if row.debugEntry ~= nil then return true end
    if self.options.isItemVisible ~= nil then return self.options.isItemVisible(row) ~= false end

    return D4:IsInstanceItemPinVisible(row[4])
end

function InstancePins:IsMarkerRowVisible(row)
    if row[1] ~= "marker" and row[1] ~= "objective" then return true end
    if row.debugEntry ~= nil then return true end
    if self.options.isMarkerVisible ~= nil then return self.options.isMarkerVisible(row) ~= false end

    return D4:IsInstanceMarkerPinVisible(row)
end

function InstancePins:Hide()
    for _, pin in ipairs(self.pins) do
        pin:Hide()
    end

    self.hasPatrols = false
    if self.patrolLayer ~= nil then self.patrolLayer:Hide() end
    if self.patrolTicker ~= nil then self.patrolTicker:Hide() end
    if self.toggles ~= nil then self.toggles:Hide() end
end

function D4:CreateInstancePins(parent, options)
    local set = setmetatable({}, InstancePins)
    set.parent = parent
    set.options = options or {}
    set.pins = {}
    set.patrolPins = {}
    set.patrolItems = {}

    return set
end
