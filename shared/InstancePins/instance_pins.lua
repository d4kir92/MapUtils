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
    ["npc"] = true,
}

local PIN_TIER = {
    ["boss"] = 2,
    ["item"] = 3,
    ["marker"] = 3,
    ["objective"] = 3,
    ["queststart"] = 4,
    ["questend"] = 4,
    ["npc"] = 4,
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

function D4:GetInstanceNpcPinState(row)
    if row == nil or row[1] ~= "npc" then return false, "queststart", false, {} end
    local npcID = row[4]
    local isDebug = row.debugEntry ~= nil
    if D4.EvaluateQuestNpcPin ~= nil then
        return D4:EvaluateQuestNpcPin(npcID, isDebug, row.starts, row.ends)
    end

    local npcInfo = D4.INSTANCEPININFO and D4.INSTANCEPININFO.npcs and D4.INSTANCEPININFO.npcs[npcID]
    local starts = type(row.starts) == "table" and row.starts or (npcInfo and type(npcInfo[2]) == "table" and npcInfo[2]) or {}
    local ends = type(row.ends) == "table" and row.ends or (npcInfo and type(npcInfo[3]) == "table" and npcInfo[3]) or {}
    local questsInfo = D4.INSTANCEPININFO and D4.INSTANCEPININFO.quests or {}
    local fullInfo = D4.QUESTINFO
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
    local playerSide = playerFaction == "Alliance" and 1 or playerFaction == "Horde" and 2 or 0
    local playerRace = UnitRace and select(3, UnitRace("player")) or nil
    local playerClass = UnitClass and select(3, UnitClass("player")) or nil
    local function HasBit(mask, bitIndex)
        return math.floor(mask / 2 ^ (bitIndex - 1)) % 2 == 1
    end

    local function GetQuestLevel(qid)
        if D4.GetQuestLevel ~= nil then
            local lvl = D4:GetQuestLevel(qid)
            if type(lvl) == "number" and lvl > 0 then return lvl end
        end
        local fi = fullInfo and fullInfo[qid]
        if fi and type(fi[1]) == "number" and fi[1] > 0 then return fi[1] end
        if C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
            local ok, lvl = pcall(C_QuestLog.GetQuestDifficultyLevel, qid)
            if ok and type(lvl) == "number" and lvl > 0 then return lvl end
        end
        return 0
    end

    local function IsStartAcceptable(qid)
        if type(qid) ~= "number" or qid <= 0 then return false end
        if D4:IsInstanceQuestCompleted(qid) or D4:IsInstanceQuestActive(qid) then return false end
        local fi = fullInfo and fullInfo[qid]
        if fi ~= nil then
            if type(fi[2]) == "number" and fi[2] > 0 and type(playerLevel) == "number" and playerLevel > 0 and playerLevel < fi[2] then return false end
            if playerSide ~= 0 and fi[4] and fi[4] ~= playerSide then return false end
            if fi[7] and playerRace and not HasBit(fi[7], playerRace) then return false end
            if fi[8] and playerClass and not HasBit(fi[8], playerClass) then return false end
            if type(fi[9]) == "table" then
                for _, prereqID in ipairs(fi[9]) do
                    if not D4:IsInstanceQuestCompleted(prereqID) then return false end
                end
            end
            if type(fi[10]) == "table" and #fi[10] > 0 then
                local anyDone = false
                for _, prereqID in ipairs(fi[10]) do
                    if D4:IsInstanceQuestCompleted(prereqID) then
                        anyDone = true
                        break
                    end
                end
                if not anyDone then return false end
            end
            if type(fi[11]) == "table" then
                for _, exclID in ipairs(fi[11]) do
                    if exclID ~= qid and (D4:IsInstanceQuestCompleted(exclID) or D4:IsInstanceQuestActive(exclID)) then return false end
                end
            end
        end
        local qinfo = questsInfo[qid]
        for _, prereqID in ipairs(qinfo and type(qinfo[2]) == "table" and qinfo[2] or {}) do
            if not D4:IsInstanceQuestCompleted(prereqID) then return false end
        end
        return true
    end

    local byQuest = {}
    local order = {}
    local function EnsureEntry(qid)
        local item = byQuest[qid]
        if item == nil then
            local qinfo = questsInfo[qid]
            local fi = fullInfo and fullInfo[qid]
            item = {
                id = qid,
                name = (qinfo and qinfo[1]) or (fi and fi[3]) or tostring(qid),
                level = GetQuestLevel(qid),
                hasStart = false,
                hasEnd = false,
                ready = false,
                priority = 9,
            }
            byQuest[qid] = item
            tinsert(order, item)
        end
        return item
    end

    local hasReadyEnd, hasAvailableStart = false, false
    for _, qid in ipairs(ends) do
        if type(qid) == "number" and not D4:IsInstanceQuestCompleted(qid) and D4:IsInstanceQuestActive(qid) and D4:IsInstanceQuestReady(qid) then
            local item = EnsureEntry(qid)
            item.hasEnd = true
            item.ready = true
            hasReadyEnd = true
            item.priority = 1
        end
    end

    for _, qid in ipairs(starts) do
        if IsStartAcceptable(qid) then
            hasAvailableStart = true
            local item = EnsureEntry(qid)
            item.hasStart = true
            if item.priority > 2 then item.priority = 2 end
        end
    end

    table.sort(order, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        if a.level ~= b.level then return a.level < b.level end
        return a.id < b.id
    end)

    if hasReadyEnd then return true, "questend", false, order end
    if hasAvailableStart then return true, "queststart", false, order end
    if isDebug then
        local iconKind = (#starts > 0 and #ends == 0) and "queststart" or "questend"
        return true, iconKind, true, order
    end
    return false, "queststart", false, order
end

function D4:IsInstanceQuestPinVisible(row)
    if row ~= nil and row[1] == "npc" then
        local visible = D4:GetInstanceNpcPinState(row)
        return visible
    end
    local questID = row[4]
    if type(questID) ~= "number" or D4:IsInstanceQuestCompleted(questID) then return false end
    local active = D4:IsInstanceQuestActive(questID)
    if row[1] == "questend" then return active and D4:IsInstanceQuestReady(questID) end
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

local function AddAutoLevelLink(links, key, lo, hi, entry)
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
end

function D4:InvalidateInstanceLevelPairs()
    levelPairs = nil
end

function D4:BuildInstanceLevelPairs()
    levelPairs = {}
    local data = D4.INSTANCEMAPPINS
    if type(data) ~= "table" then return levelPairs end
    local links, parents, seen = {}, {}, {}
    local explicitEntries = {}
    for key, entries in pairs(data) do
        if type(key) == "number" and type(entries) == "table" then
            for _, entry in ipairs(entries) do
                local target = entry[1] == "level" and not entry.deleted and entry[4] or nil
                if type(target) == "number" and target ~= key and type(entry[2]) == "number" and type(entry[3]) == "number" then
                    local lo, hi = math.min(key, target), math.max(key, target)
                    parents[lo] = parents[lo] or lo
                    parents[hi] = parents[hi] or hi
                    local rootLo, rootHi = LevelPairRoot(parents, lo), LevelPairRoot(parents, hi)
                    if rootLo ~= rootHi then parents[math.max(rootLo, rootHi)] = math.min(rootLo, rootHi) end
                    local pos = LevelPairKey(entry[2], entry[3])
                    seen[pos] = (seen[pos] or 0) + 1
                    if type(entry.pair) == "string" and entry.pair ~= "" then
                        tinsert(explicitEntries, {lo, pos, entry.pair})
                    else
                        AddAutoLevelLink(links, key, lo, hi, entry)
                    end
                end
            end
        end
    end

    local reserved = {}
    for _, item in ipairs(explicitEntries) do
        local root = LevelPairRoot(parents, item[1])
        reserved[root] = reserved[root] or {}
        reserved[root][item[3]] = true
        if seen[item[2]] == 1 then levelPairs[item[2]] = item[3] end
    end

    local groups = {}
    for _, link in pairs(links) do
        local root = LevelPairRoot(parents, link.lo)
        groups[root] = groups[root] or {}
        MatchLevelPairs(link, groups[root])
    end

    for root, list in pairs(groups) do
        table.sort(list, SortLevelPairs)
        local usedLetters = reserved[root] or {}
        local letterIdx = 0
        for _, pair in ipairs(list) do
            local letter
            repeat
                letterIdx = letterIdx + 1
                letter = letterIdx <= #LEVEL_PAIR_LETTERS and strsub(LEVEL_PAIR_LETTERS, letterIdx, letterIdx) or tostring(letterIdx)
            until not usedLetters[letter]
            usedLetters[letter] = true
            for side = 1, 2 do
                local pos = LevelPairKey(pair[side][2], pair[side][3])
                if seen[pos] == 1 then levelPairs[pos] = letter end
            end
        end
    end

    return levelPairs
end

function D4:GetInstanceLevelPairLabel(x, y, explicitPair)
    if type(explicitPair) == "string" and explicitPair ~= "" then return explicitPair end
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    if levelPairs == nil then D4:BuildInstanceLevelPairs() end

    return levelPairs[LevelPairKey(x, y)]
end

local artByKey = nil
function D4:ResolveInstanceArtID(key)
    if type(key) == "number" then return key end
    if type(key) ~= "string" then return nil end
    if artByKey == nil then
        artByKey = {}
        local keys = D4.INSTANCEPININFO and D4.INSTANCEPININFO.keys
        if type(keys) == "table" then
            for id, k in pairs(keys) do
                artByKey[tostring(k)] = id
            end
        end
    end
    return artByKey[key] or tonumber(key)
end

function D4:ResolveInstanceArtKey(artID)
    if artID == nil then return nil end
    local keys = D4.INSTANCEPININFO and D4.INSTANCEPININFO.keys
    if type(keys) == "table" and keys[artID] ~= nil then return tostring(keys[artID]) end
    return tostring(artID)
end

function D4:FindMatchingInstanceLevelPin(srcArt, destArt, x, y, explicitPair)
    local pins = D4.INSTANCEMAPPINS and D4.INSTANCEMAPPINS[destArt]
    if type(pins) ~= "table" then return nil, nil end
    local wantLabel = D4:GetInstanceLevelPairLabel(x, y, explicitPair)
    local bestEntry, bestDist = nil, nil
    for _, entry in ipairs(pins) do
        if entry[1] == "level" and not entry.deleted and entry[4] == srcArt then
            if wantLabel ~= nil and D4:GetInstanceLevelPairLabel(entry[2], entry[3], entry.pair) == wantLabel then
                return entry[2], entry[3]
            end
            local dx = (entry[2] or 0) - (x or 0)
            local dy = (entry[3] or 0) - (y or 0)
            local dist = dx * dx + dy * dy
            if bestDist == nil or dist < bestDist then
                bestDist = dist
                bestEntry = entry
            end
        end
    end
    if bestEntry ~= nil then return bestEntry[2], bestEntry[3] end
    return nil, nil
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
    pin.realCount = pin.realBadge:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    pcall(pin.realCount.SetDrawLayer, pin.realCount, "ARTWORK", 3)
    pin.realCount:SetAllPoints(pin.realBadge)
    pin.realCount:SetJustifyH("CENTER")
    pin.realCount:SetJustifyV("MIDDLE")
    pin.realCount:SetWordWrap(false)
    if fontFile then pin.realCount:SetFont(fontFile, 11, "THICKOUTLINE") end
    pin.realCount:SetTextColor(1, 0.96, 0.72)
    pin.realCount:Hide()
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
    pin.icon:SetDesaturated(false)
    pin.icon:SetAlpha(1)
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
    pin.realCount:Hide()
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
            local worth = tonumber(realInfo.worth) or 1
            if worth > 1 then
                pin.realCount:SetText(tostring(worth))
                pin.realCount:SetAlpha(collected and 0.65 or 1)
                pin.realCount:Show()
            else
                pin.realCount:Hide()
            end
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
    elseif row[1] == "npc" then
        local _, iconKind, desat = D4:GetInstanceNpcPinState(row)
        local def = PIN_ICONS[iconKind] or PIN_ICONS["queststart"]
        ApplyIcon(pin.icon, def)
        ApplyIcon(pin.highlight, def)
        pin.icon:SetDesaturated(desat == true)
        pin.icon:SetAlpha(desat == true and 0.85 or 1)
    else
        local def = QUEST_KINDS[row[1]] and PIN_ICONS[row[1]] or row[1] == "entrance" and PIN_ICONS[row[4] == "raid" and "raid" or "entrance"] or row[5] and PIN_ICONS["up"] or PIN_ICONS["down"]
        ApplyIcon(pin.icon, def)
        ApplyIcon(pin.highlight, def)
        local pairLabel = row[1] == "level" and D4:GetInstanceLevelPairLabel(row[2], row[3], row.pair) or nil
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

function D4:CreateInstanceRouteToggle(parent, options)
    options = options or {}
    local opts = {}
    for k, v in pairs(options) do opts[k] = v end
    opts.icon = "Interface\\Icons\\Ability_Hunter_Pathfinding"
    opts.texCoord = {0.08, 0.92, 0.08, 0.92}
    local button = D4:CreateInstanceRoundButton(parent, opts)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(sel, mouse)
        if mouse == "RightButton" then
            if options.onRightClick ~= nil then options.onRightClick(sel) end
            return
        end
        if options.onClick ~= nil then options.onClick(sel) end
    end)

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

function InstancePins:IsRouteEnabled()
    return self.options.isRouteEnabled == nil or self.options.isRouteEnabled() ~= false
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
    local extraCount = 0
    local patrolBtn = self.toggles.patrolButton
    local showPatrol = patrolBtn ~= nil and self.hasPatrols == true
    if patrolBtn ~= nil then
        patrolBtn:SetShown(showPatrol)
        if showPatrol then
            patrolBtn:ClearAllPoints()
            patrolBtn:SetPoint("RIGHT", self.toggles, "RIGHT", -(#TOGGLES + extraCount) * TOGGLE_STYLE.step, 0)
            patrolBtn:SetPlaying(self:IsPatrolEnabled())
            extraCount = extraCount + 1
        end
    end
    local routeBtn = self.toggles.routeButton
    local showRoute = routeBtn ~= nil and self.hasRoutes == true
    if routeBtn ~= nil then
        routeBtn:SetShown(showRoute)
        if showRoute then
            routeBtn:ClearAllPoints()
            routeBtn:SetPoint("RIGHT", self.toggles, "RIGHT", -(#TOGGLES + extraCount) * TOGGLE_STYLE.step, 0)
            routeBtn:SetRingState(self:IsRouteEnabled() and "on" or "off")
            extraCount = extraCount + 1
        end
    end
    local count = #TOGGLES + extraCount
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

    if options.setRouteEnabled ~= nil then
        local function ShowRouteTooltip(sel)
            if options.getRouteToggleText == nil then return end
            GameTooltip:SetOwner(sel, "ANCHOR_TOP", 0, 6)
            local title, hint = options.getRouteToggleText(set:IsRouteEnabled())
            if title ~= nil then GameTooltip:SetText(title) end
            if hint ~= nil and hint ~= "" then GameTooltip:AddLine(hint, 0.75, 0.75, 0.75, true) end
            GameTooltip:Show()
        end

        local routeBtn = D4:CreateInstanceRouteToggle(bar, {
            ["onEnter"] = ShowRouteTooltip,
            ["onLeave"] = function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end,
            ["onClick"] = function(sel)
                options.setRouteEnabled(not set:IsRouteEnabled())
                set:UpdateToggles()
                if GameTooltip:IsOwned(sel) then ShowRouteTooltip(sel) end
            end,
            ["onRightClick"] = function(sel)
                if options.openRouteMenu ~= nil then options.openRouteMenu(sel) end
            end,
        })
        routeBtn:SetPoint("RIGHT", bar, "RIGHT", -(#TOGGLES + 1) * TOGGLE_STYLE.step, 0)
        routeBtn:Hide()
        bar.routeButton = routeBtn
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
    dot:SetScript("OnEnter", function(sel)
        if GameTooltip == nil or sel.pointIndex == nil then return end
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        if sel.closeLoopHint then
            GameTooltip:SetText("Point 1 - Close Loop", 0.35, 0.9, 1)
            GameTooltip:AddLine("Left-click: close loop | Right-click: remove", 0.85, 0.85, 0.85)
        else
            GameTooltip:SetText(format("Point %d", sel.pointIndex), 1, 0.82, 0)
            GameTooltip:AddLine("Left-click: select | Right-click: remove", 0.85, 0.85, 0.85)
        end
        GameTooltip:Show()
    end)
    dot:SetScript("OnLeave", function(sel)
        if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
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
            local closeLoop = item.drawing == true and i == 1 and n >= 3 and item.loop ~= true
            dot.closeLoopHint = closeLoop
            local active = item.selectedPoint == i
            if closeLoop then
                dot.ring:SetColorTexture(0.35, 0.9, 1, 1)
                dot.fill:SetColorTexture(0.08, 0.24, 0.3, 0.96)
                dot.text:SetTextColor(0.85, 1, 1)
            else
                dot.ring:SetColorTexture(active and 0.25 or 1, active and 1 or 0.82, active and 0.45 or 0.2, 1)
                dot.fill:SetColorTexture(active and 0.12 or 0.1, active and 0.32 or 0.12, active and 0.16 or 0.16, 0.96)
                dot.text:SetTextColor(active and 0.9 or 1, 1, active and 0.9 or 0.85)
            end
            dot.text:SetText(tostring(i))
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

function InstancePins:Update(rows, art, scale, project, artScale, routeContext)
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
    local selEntry, selPoint, patrolPaused, patrolDrawing
    if options.getPatrolDebug ~= nil then
        selEntry, selPoint, patrolPaused, patrolDrawing = options.getPatrolDebug()
        if type(selEntry) == "table" and selEntry.selected ~= nil and selPoint == nil then
            local tbl = selEntry
            selEntry = tbl.selected
            selPoint = tbl.point
            patrolPaused = tbl.preview ~= true
            patrolDrawing = tbl.drawing == true
        end
    end
    local count = 0
    for _, row in ipairs(rows or {}) do
        local level = nil
        if row[1] == "level" and options.getLevel then level = options.getLevel(row) end
        if self:IsRowKindEnabled(row) and (row[1] ~= "level" or level ~= nil) and self:IsQuestRowVisible(row) and self:IsItemRowVisible(row) and self:IsMarkerRowVisible(row) then
            local killed = row[1] == "boss" and options.isBossKilled ~= nil and options.isBossKilled(row) == true
            local hasPath = (row[1] == "boss" or row[1] == "npc") and type(row.path) == "table" and #row.path >= 2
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
                    ["drawing"] = isSel and patrolDrawing == true,
                    ["entry"] = row.debugEntry or row,
                })
            elseif isSel and type(row.path) == "table" and #row.path == 1 then
                tinsert(patrolItems, {
                    ["path"] = row.path,
                    ["loop"] = false,
                    ["selected"] = true,
                    ["selectedPoint"] = selPoint,
                    ["drawing"] = patrolDrawing == true,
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

    local routeInst = routeContext ~= nil and routeContext.instanceID or nil
    local routeArt = routeContext ~= nil and D4:ResolveInstanceArtID(routeContext.artID) or nil
    local routeDebug = D4.InstanceRouteDebug
    local editingThis = routeDebug ~= nil and routeDebug:IsEditingInstance(routeInst)
    local allRoutes = routeInst ~= nil and D4.InstanceRoute ~= nil and D4.InstanceRoute:GetRoutes(routeInst) or {}
    self.hasRoutes = #allRoutes > 0 or editingThis
    local activeRoute = nil
    if editingThis then
        activeRoute = routeDebug.selectedRoute
    elseif self.hasRoutes and self:IsRouteEnabled() and D4.InstanceRoute ~= nil then
        local prefKey = options.getSelectedRouteKey ~= nil and options.getSelectedRouteKey(routeInst) or nil
        activeRoute = D4.InstanceRoute:GetActiveRoute(routeInst, prefKey)
    end
    if activeRoute ~= nil and routeArt ~= nil and D4.InstanceRoute ~= nil then
        if self.routeLayer == nil then self.routeLayer = D4:CreateInstanceRouteLayer(self.parent) end
        local showFull = editingThis or (options.isRouteFullEnabled ~= nil and options.isRouteFullEnabled() == true)
        local isKilled = options.isRouteBossKilled or (options.isBossKilled ~= nil and function(npcID) return options.isBossKilled({"boss", 0, 0, npcID}) == true end or nil)
        local state = D4.InstanceRoute:BuildViewState(activeRoute, routeArt, isKilled, showFull, editingThis)
        self.routeLayer:Update(state, art, project, baseLevel, editingThis and routeDebug:GetDotClickHandler() or nil, options.getRouteBossName)
    elseif self.routeLayer ~= nil then
        self.routeLayer:Hide()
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
    self.hasRoutes = false
    if self.patrolLayer ~= nil then self.patrolLayer:Hide() end
    if self.routeLayer ~= nil then self.routeLayer:Hide() end
    if self.patrolTicker ~= nil then self.patrolTicker:Hide() end
    if self.toggles ~= nil then self.toggles:Hide() end
end

local InstanceRoute = {}
D4.InstanceRoute = InstanceRoute
InstanceRoute.defaultPresets = {
    [230] = {
        {key = "full", name = "Full Run", label = "LID_DT_ROUTE_FULL"},
        {key = "quest", name = "Quest", label = "LID_DT_ROUTE_QUEST"},
        {key = "lava", name = "Lava Run", label = "LID_DT_ROUTE_LAVA"},
    },
}
InstanceRoute.selectedByInstance = {}

local function Round3(v)
    return math.floor((tonumber(v) or 0) * 1000 + 0.5) / 1000
end

local function SlugifyRouteKey(name)
    local s = strlower(tostring(name or "")):gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
    return s ~= "" and s or "custom"
end

function InstanceRoute:ClonePoint(pt)
    if type(pt) ~= "table" then return nil end
    local copy = {pt[1], Round3(pt[2]), Round3(pt[3])}
    if pt.kind ~= nil then copy.kind = pt.kind end
    if pt.boss ~= nil then copy.boss = pt.boss end
    if pt.id ~= nil then copy.id = pt.id end
    if pt.label ~= nil then copy.label = pt.label end
    if pt.to ~= nil then copy.to = pt.to end
    if pt.from ~= nil then copy.from = pt.from end
    return copy
end

function InstanceRoute:CloneRoute(route)
    if type(route) ~= "table" then return nil end
    local copy = {
        key = route.key or "full",
        name = route.name or "Full Run",
        points = {},
    }
    for _, pt in ipairs(route.points or {}) do
        local c = self:ClonePoint(pt)
        if c ~= nil then tinsert(copy.points, c) end
    end
    return copy
end

function InstanceRoute:GetRunPresets(instanceID)
    local presets = {}
    local seen = {}
    local function Add(key, name, label)
        if key == nil or seen[key] then return end
        seen[key] = true
        local text = name
        if label ~= nil and D4.Trans ~= nil then
            local tr = D4:Trans(label)
            if type(tr) == "string" and tr ~= "" and tr ~= label then text = tr end
        end
        tinsert(presets, {key = key, name = text or key, label = label})
    end

    Add("full", "Full Run", "LID_DT_ROUTE_FULL")
    local trackerRoutes = D4.DungeonTracker ~= nil and D4.DungeonTracker.routes ~= nil and D4.DungeonTracker.routes[instanceID]
    if type(trackerRoutes) == "table" and type(trackerRoutes.list) == "table" then
        for _, entry in ipairs(trackerRoutes.list) do
            Add(entry.key, entry.name or entry.key, entry.label)
        end
    end
    for _, entry in ipairs(self.defaultPresets[instanceID] or {}) do
        Add(entry.key, entry.name, entry.label)
    end
    return presets
end

function InstanceRoute:GetDisplayName(route, instanceID)
    if type(route) ~= "table" then return "Full Run" end
    for _, preset in ipairs(self:GetRunPresets(instanceID)) do
        if preset.key == route.key and (route.name == nil or route.name == "" or route.name == preset.name or route.name == "Full Run" and preset.key == "full") then
            return preset.name
        end
    end
    return route.name ~= nil and route.name ~= "" and route.name or (route.key or "Full Run")
end

function InstanceRoute:GetRoutes(instanceID)
    if instanceID == nil then return {} end
    local debug = D4.InstanceRouteDebug
    if debug ~= nil and debug.edits ~= nil and debug.edits[instanceID] ~= nil then
        return debug.edits[instanceID]
    end
    local shipped = D4.INSTANCEROUTES and D4.INSTANCEROUTES[instanceID]
    return type(shipped) == "table" and shipped or {}
end

function InstanceRoute:GetSelectedKey(instanceID)
    if instanceID == nil then return "full" end
    local manual = self.selectedByInstance[instanceID]
    if manual ~= nil then return manual end
    local tracker = D4.DungeonTracker
    if tracker ~= nil and tracker.GetRun ~= nil and tracker.GetRunRoute ~= nil then
        local run = tracker:GetRun()
        if run ~= nil and run.instanceID == instanceID and run.active then
            local r = tracker:GetRunRoute(run)
            if r ~= nil and r.key ~= nil then return r.key end
        end
    end
    return "full"
end

function InstanceRoute:SetSelectedKey(instanceID, key)
    if instanceID == nil then return end
    self.selectedByInstance[instanceID] = key
end

function InstanceRoute:GetActiveRoute(instanceID, preferredKey)
    local routes = self:GetRoutes(instanceID)
    if #routes == 0 then return nil end
    local want = preferredKey or self:GetSelectedKey(instanceID) or "full"
    local fullRoute = nil
    for _, route in ipairs(routes) do
        if route.key == want then return route end
        if route.key == "full" then fullRoute = route end
    end
    return fullRoute or routes[1]
end

function InstanceRoute:SplitLegs(points)
    local legs = {}
    if type(points) ~= "table" or #points == 0 then return legs end
    local legStart = 1
    local bossOrder = 0
    for i = 1, #points do
        local pt = points[i]
        if pt.boss ~= nil then
            bossOrder = bossOrder + 1
            tinsert(legs, {
                from = legStart,
                to = i,
                boss = pt.boss,
                bossOrder = bossOrder,
            })
            legStart = i
        end
    end
    if #legs == 0 or legStart < #points then
        tinsert(legs, {
            from = legStart,
            to = #points,
            boss = nil,
            bossOrder = bossOrder + 1,
        })
    end
    return legs
end

function InstanceRoute:BuildViewState(route, artID, isBossKilled, showFull, isDebug)
    local state = {
        segments = {},
        dots = {},
        artID = artID,
        isDebug = isDebug == true,
        activeBoss = nil,
    }
    if type(route) ~= "table" or type(route.points) ~= "table" or #route.points == 0 then return state end
    local points = route.points
    local legs = self:SplitLegs(points)
    local activeLegIdx = nil
    local hasBossLeg = false
    local lastKilledLegIdx = 0
    for idx, leg in ipairs(legs) do
        if leg.boss ~= nil then
            hasBossLeg = true
            if isBossKilled ~= nil and isBossKilled(leg.boss) == true then lastKilledLegIdx = idx end
        end
    end
    for idx = lastKilledLegIdx + 1, #legs do
        local leg = legs[idx]
        if leg.boss ~= nil and not (isBossKilled ~= nil and isBossKilled(leg.boss) == true) then
            activeLegIdx = idx
            state.activeBoss = leg.boss
            break
        end
    end
    if not hasBossLeg then
        activeLegIdx = 1
    elseif activeLegIdx == nil and #legs > 0 and legs[#legs].boss == nil and legs[#legs].to > legs[#legs].from then
        activeLegIdx = #legs
    end

    local function AppendLegSegments(leg, status)
        for i = leg.from, leg.to - 1 do
            local a, b = points[i], points[i + 1]
            if a ~= nil and b ~= nil and a[1] == artID and b[1] == artID then
                tinsert(state.segments, {
                    x1 = a[2],
                    y1 = a[3],
                    x2 = b[2],
                    y2 = b[3],
                    status = status,
                })
            end
        end
    end

    if showFull then
        for idx, leg in ipairs(legs) do
            local status = "future"
            if isDebug then
                status = "active"
            elseif leg.boss ~= nil and isBossKilled ~= nil and isBossKilled(leg.boss) == true then
                status = "done"
            elseif idx == activeLegIdx then
                status = "active"
            end
            AppendLegSegments(leg, status)
        end
    elseif activeLegIdx ~= nil then
        AppendLegSegments(legs[activeLegIdx], "active")
    end

    if isDebug then
        local bossNum = 0
        for i, pt in ipairs(points) do
            if pt.boss ~= nil then bossNum = bossNum + 1 end
            if pt[1] == artID then
                tinsert(state.dots, {
                    index = i,
                    x = pt[2],
                    y = pt[3],
                    kind = pt.kind,
                    boss = pt.boss,
                    bossNum = pt.boss ~= nil and bossNum or nil,
                    id = pt.id,
                    label = pt.label,
                    to = pt.to,
                    from = pt.from,
                })
            end
        end
    end

    return state
end

local ROUTE_PIN_KINDS = {
    item = true,
    npc = true,
    queststart = true,
    questend = true,
    objective = true,
    marker = true,
}

local function ResolveRoutePinStopName(kind, id, label)
    if type(label) == "string" and label ~= "" then return label end
    if kind == "item" and type(id) == "number" then
        local name = C_Item ~= nil and C_Item.GetItemNameByID ~= nil and C_Item.GetItemNameByID(id)
        if (type(name) ~= "string" or name == "") and GetItemInfo ~= nil then name = GetItemInfo(id) end
        return type(name) == "string" and name ~= "" and name or format("Item %d", id)
    end
    if kind == "npc" and type(id) == "number" then
        local info = D4.GetQuestNpcInfo ~= nil and D4:GetQuestNpcInfo(id) or nil
        if info ~= nil and info.name ~= nil and info.name ~= "" then return info.name end
        local pinNpc = D4.INSTANCEPININFO and D4.INSTANCEPININFO.npcs and D4.INSTANCEPININFO.npcs[id]
        if type(pinNpc) == "table" and pinNpc[1] ~= nil and pinNpc[1] ~= "" then return pinNpc[1] end
        return format("NPC %d", id)
    end
    if (kind == "queststart" or kind == "questend") and type(id) == "number" then
        local name = D4.GetQuestNameByID ~= nil and D4:GetQuestNameByID(id) or nil
        if (type(name) ~= "string" or name == "") and C_QuestLog ~= nil and C_QuestLog.GetTitleForQuestID ~= nil then name = C_QuestLog.GetTitleForQuestID(id) end
        if type(name) ~= "string" or name == "" then
            local q = D4.INSTANCEPININFO and D4.INSTANCEPININFO.quests and D4.INSTANCEPININFO.quests[id]
            name = type(q) == "table" and q[1] or nil
        end
        return type(name) == "string" and name ~= "" and name or format("Quest %d", id)
    end
    if type(id) == "number" then return tostring(id) end
    return nil
end

local function FormatRoutePinStopTitle(kind, id, label)
    local stopName = ResolveRoutePinStopName(kind, id, label)
    local tag = kind == "item" and "Item" or kind == "npc" and "NPC" or kind == "queststart" and "Quest pickup" or kind == "questend" and "Quest turn-in" or kind == "objective" and "Objective" or kind == "marker" and "Marker" or tostring(kind)
    return stopName ~= nil and format("%s: %s", tag, stopName) or tag
end

local function CreateRouteDot(parent, onPointClick)
    local dot = CreateFrame("Button", nil, parent)
    dot:SetSize(16, 16)
    dot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    dot.ring = dot:CreateTexture(nil, "BACKGROUND")
    dot.ring:SetAllPoints(dot)
    dot.ring:SetColorTexture(0.18, 0.88, 1, 1)
    dot.fill = dot:CreateTexture(nil, "ARTWORK")
    dot.fill:SetPoint("TOPLEFT", dot, "TOPLEFT", 1.5, -1.5)
    dot.fill:SetPoint("BOTTOMRIGHT", dot, "BOTTOMRIGHT", -1.5, 1.5)
    dot.fill:SetColorTexture(0.06, 0.14, 0.2, 0.95)
    AddMask(dot, dot.ring)
    AddMask(dot, dot.fill)
    dot.text = dot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dot.text:SetAllPoints(dot)
    dot.text:SetJustifyH("CENTER")
    dot.text:SetJustifyV("MIDDLE")
    local fontFile = dot.text:GetFont()
    if fontFile then dot.text:SetFont(fontFile, 8, "OUTLINE") end
    dot.onPointClick = onPointClick
    dot:SetScript("OnClick", function(sel, button)
        if sel.onPointClick ~= nil and sel.pointIndex ~= nil then sel.onPointClick(sel.pointIndex, button) end
    end)
    dot:SetScript("OnEnter", function(sel)
        if GameTooltip == nil or sel.dotInfo == nil then return end
        local info = sel.dotInfo
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        local title = format("Step %d", info.index)
        if info.kind == "entrance" then
            title = format("Step %d - Entrance", info.index)
        elseif info.boss ~= nil then
            local bName = sel.getBossName ~= nil and sel.getBossName(info.boss) or tostring(info.boss)
            title = format("Step %d - Boss %d: %s", info.index, info.bossNum or 1, bName)
        elseif info.to ~= nil then
            title = format("Step %d - Floor -> %s", info.index, tostring(info.to))
        elseif info.from ~= nil then
            title = format("Step %d - Floor <- %s", info.index, tostring(info.from))
        elseif info.kind ~= nil and ROUTE_PIN_KINDS[info.kind] then
            title = format("Step %d - %s", info.index, FormatRoutePinStopTitle(info.kind, info.id, info.label))
        end
        GameTooltip:SetText(title, 0.35, 0.92, 1)
        GameTooltip:AddLine(format("%.3f, %.3f", info.x or 0, info.y or 0), 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Right-click: remove", 0.75, 0.75, 0.75)
        GameTooltip:Show()
    end)
    dot:SetScript("OnLeave", function(sel)
        if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
    end)
    dot:Hide()
    return dot
end

function D4:CreateInstanceRouteLayer(parent)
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

    local function AcquireLine(idx, thickness, r, g, b, a)
        local line = layer.lines[idx]
        if line == nil then
            line = layer.frame:CreateLine(nil, "ARTWORK")
            layer.lines[idx] = line
        end
        line:SetThickness(thickness)
        line:SetColorTexture(r, g, b, a)
        return line
    end

    function layer:Update(state, art, project, baseLevel, onPointClick, getBossName)
        if state == nil or art == nil then
            self:Hide()
            return
        end
        local w = art:GetWidth() or 0
        local h = art:GetHeight() or 0
        if w <= 0 or h <= 0 or self.frame.CreateLine == nil then
            self:Hide()
            return
        end
        self.frame:SetFrameLevel(baseLevel + 14)
        self.frame:Show()
        local lineCount = 0
        for _, seg in ipairs(state.segments or {}) do
            local x1, y1, x2, y2 = seg.x1, seg.y1, seg.x2, seg.y2
            if project ~= nil then
                x1, y1 = project(x1, y1)
                x2, y2 = project(x2, y2)
            end
            if x1 ~= nil and y1 ~= nil and x2 ~= nil and y2 ~= nil then
                local r, g, b, a, thick = 0.18, 0.88, 1.0, 0.92, 2.8
                if seg.status == "done" then
                    r, g, b, a, thick = 0.30, 0.85, 0.45, 0.45, 2.0
                elseif seg.status == "future" then
                    r, g, b, a, thick = 0.45, 0.72, 0.95, 0.48, 2.0
                end
                local px1, py1 = w * x1, -h * y1
                local px2, py2 = w * x2, -h * y2
                lineCount = lineCount + 1
                local mainLine = AcquireLine(lineCount, thick, r, g, b, a)
                mainLine:ClearAllPoints()
                mainLine:SetStartPoint("TOPLEFT", art, px1, py1)
                mainLine:SetEndPoint("TOPLEFT", art, px2, py2)
                mainLine:Show()
                local dx, dy = px2 - px1, py2 - py1
                local dist = math.sqrt(dx * dx + dy * dy)
                if dist >= 22 then
                    local ux, uy = dx / dist, dy / dist
                    local mx, my = px1 + dx * 0.56, py1 + dy * 0.56
                    local alen = 7
                    local awid = 4.5
                    local bx, by = mx - ux * alen, my - uy * alen
                    local nx, ny = -uy * awid, ux * awid
                    lineCount = lineCount + 1
                    local wing1 = AcquireLine(lineCount, math.max(1.8, thick - 0.5), r, g, b, a)
                    wing1:ClearAllPoints()
                    wing1:SetStartPoint("TOPLEFT", art, mx, my)
                    wing1:SetEndPoint("TOPLEFT", art, bx + nx, by + ny)
                    wing1:Show()
                    lineCount = lineCount + 1
                    local wing2 = AcquireLine(lineCount, math.max(1.8, thick - 0.5), r, g, b, a)
                    wing2:ClearAllPoints()
                    wing2:SetStartPoint("TOPLEFT", art, mx, my)
                    wing2:SetEndPoint("TOPLEFT", art, bx - nx, by - ny)
                    wing2:Show()
                end
            end
        end

        local dotCount = 0
        for _, info in ipairs(state.dots or {}) do
            local px, py = info.x, info.y
            if project ~= nil then px, py = project(px, py) end
            if px ~= nil and py ~= nil then
                dotCount = dotCount + 1
                local dot = self.dots[dotCount]
                if dot == nil then
                    dot = CreateRouteDot(self.parent, onPointClick)
                    self.dots[dotCount] = dot
                end
                dot.onPointClick = onPointClick
                dot.pointIndex = info.index
                dot.dotInfo = info
                dot.getBossName = getBossName
                local label = tostring(info.index)
                local rr, rg, rb = 0.18, 0.88, 1.0
                if info.kind == "entrance" then
                    label = "E"
                    rr, rg, rb = 0.25, 0.95, 0.45
                elseif info.boss ~= nil then
                    label = "B" .. tostring(info.bossNum or 1)
                    rr, rg, rb = 1.0, 0.82, 0.2
                elseif info.to ~= nil then
                    label = ">"
                    rr, rg, rb = 0.85, 0.45, 1.0
                elseif info.from ~= nil then
                    label = "<"
                    rr, rg, rb = 0.85, 0.45, 1.0
                elseif info.kind == "item" then
                    label = "I"
                    rr, rg, rb = 1.0, 0.65, 0.25
                elseif info.kind == "npc" then
                    label = "N"
                    rr, rg, rb = 1.0, 0.88, 0.3
                elseif info.kind == "queststart" then
                    label = "!"
                    rr, rg, rb = 1.0, 0.9, 0.2
                elseif info.kind == "questend" then
                    label = "?"
                    rr, rg, rb = 0.45, 1.0, 0.45
                elseif info.kind == "objective" or info.kind == "marker" then
                    label = "M"
                    rr, rg, rb = 0.3, 0.95, 0.85
                end
                dot.ring:SetColorTexture(rr, rg, rb, 1)
                dot.text:SetText(label)
                dot:SetFrameLevel(baseLevel + 246)
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", art, "TOPLEFT", w * px, -h * py)
                dot:Show()
            end
        end

        for i = lineCount + 1, #self.lines do self.lines[i]:Hide() end
        for i = dotCount + 1, #self.dots do self.dots[i]:Hide() end
        if lineCount == 0 and dotCount == 0 then self.frame:Hide() end
    end
    return layer
end

local RouteDebug = {
    edits = {},
    dirty = {},
    drawing = false,
    selectedInst = nil,
    selectedRoute = nil,
    statusMsg = nil,
    host = nil,
}
D4.InstanceRouteDebug = RouteDebug

function RouteDebug:IsEditingInstance(instanceID)
    return self.host ~= nil and self.selectedRoute ~= nil and instanceID ~= nil and self.selectedInst == instanceID and self.window ~= nil and self.window:IsShown()
end

function RouteDebug:IsDrawing()
    return self.drawing == true and self.selectedRoute ~= nil and self.window ~= nil and self.window:IsShown()
end

function RouteDebug:EnsureInstanceEdits(instanceID)
    if instanceID == nil then return nil end
    if self.edits[instanceID] == nil then
        local list = {}
        for _, r in ipairs(D4.INSTANCEROUTES and D4.INSTANCEROUTES[instanceID] or {}) do
            tinsert(list, InstanceRoute:CloneRoute(r))
        end
        self.edits[instanceID] = list
    end
    return self.edits[instanceID]
end

function RouteDebug:LoadSaved(host)
    if host == nil or host.getSavedStore == nil then return end
    local store = host.getSavedStore()
    if type(store) ~= "table" or type(store.INSTANCEROUTEEDITS) ~= "table" then return end
    for instID, routes in pairs(store.INSTANCEROUTEEDITS) do
        local numID = tonumber(instID)
        if numID ~= nil and type(routes) == "table" then
            local list = {}
            for _, r in ipairs(routes) do
                local c = InstanceRoute:CloneRoute(r)
                if c ~= nil then tinsert(list, c) end
            end
            self.edits[numID] = list
            self.dirty[numID] = true
        end
    end
end

function RouteDebug:Save()
    local host = self.host
    if host == nil or host.getSavedStore == nil then return end
    local store = host.getSavedStore()
    if type(store) ~= "table" then return end
    store.INSTANCEROUTEEDITS = store.INSTANCEROUTEEDITS or {}
    for instID, isDirty in pairs(self.dirty) do
        if isDirty and self.edits[instID] ~= nil then
            local saved = {}
            for _, r in ipairs(self.edits[instID]) do
                tinsert(saved, InstanceRoute:CloneRoute(r))
            end
            store.INSTANCEROUTEEDITS[instID] = saved
        end
    end
end

function RouteDebug:ResetAll(host)
    wipe(self.edits)
    wipe(self.dirty)
    self.drawing = false
    self.selectedRoute = nil
    self.selectedInst = nil
    self.statusMsg = nil
    if self.window ~= nil then self.window:Hide() end
    local h = host or self.host
    if h ~= nil and h.getSavedStore ~= nil then
        local store = h.getSavedStore()
        if type(store) == "table" then store.INSTANCEROUTEEDITS = {} end
    end
end

function RouteDebug:Close()
    self.drawing = false
    self.statusMsg = nil
    if self.window ~= nil then self.window:Hide() end
    if self.host ~= nil and self.host.onChanged ~= nil then self.host.onChanged() end
end

function RouteDebug:Notify()
    if self.selectedInst ~= nil then self.dirty[self.selectedInst] = true end
    self:Save()
    self:RefreshUI()
    if self.host ~= nil and self.host.onChanged ~= nil then self.host.onChanged() end
    if D4.DungeonTracker ~= nil and D4.DungeonTracker.Refresh ~= nil then D4.DungeonTracker:Refresh() end
end

function RouteDebug:PickDefaultNewPreset(instanceID, existing)
    local used = {}
    for _, r in ipairs(existing or {}) do used[r.key] = true end
    for _, p in ipairs(InstanceRoute:GetRunPresets(instanceID)) do
        if not used[p.key] then return p.key, p.name end
    end
    local idx = #(existing or {}) + 1
    return "route_" .. tostring(idx), "Route " .. tostring(idx)
end

function RouteDebug:CreateNewRoute(instanceID)
    local list = self:EnsureInstanceEdits(instanceID)
    if list == nil then return nil end
    local key, name = self:PickDefaultNewPreset(instanceID, list)
    local route = {key = key, name = name, points = {}}
    tinsert(list, route)
    self.selectedInst = instanceID
    self.selectedRoute = route
    self.drawing = true
    self.statusMsg = nil
    InstanceRoute:SetSelectedKey(instanceID, route.key)
    self:Notify()
    return route
end

function RouteDebug:DeleteSelectedRoute()
    if self.selectedInst == nil or self.selectedRoute == nil then return end
    local list = self.edits[self.selectedInst]
    if type(list) ~= "table" then return end
    for i = #list, 1, -1 do
        if list[i] == self.selectedRoute then
            tremove(list, i)
            break
        end
    end
    self.drawing = false
    self.selectedRoute = list[1]
    self:Notify()
end

function RouteDebug:ClearSelectedRoute()
    if self.selectedRoute == nil then return end
    wipe(self.selectedRoute.points)
    self.statusMsg = nil
    self:Notify()
end

function RouteDebug:UndoPoint()
    local route = self.selectedRoute
    if route == nil or #route.points == 0 then return end
    local removed = tremove(route.points)
    local prev = route.points[#route.points]
    if removed ~= nil and removed.from ~= nil and prev ~= nil and prev.to == removed[1] then
        tremove(route.points)
        if self.host ~= nil and self.host.switchFloor ~= nil then self.host.switchFloor(prev[1]) end
    end
    self.statusMsg = nil
    self:Notify()
end

function RouteDebug:RemovePoint(index)
    local route = self.selectedRoute
    if route == nil or type(index) ~= "number" or index < 1 or index > #route.points then return end
    if index == #route.points then
        self:UndoPoint()
        return
    end
    tremove(route.points, index)
    self.statusMsg = nil
    self:Notify()
end

function RouteDebug:GetDotClickHandler()
    if self._dotClickHandler == nil then
        self._dotClickHandler = function(index, button)
            if button == "RightButton" then RouteDebug:RemovePoint(index) end
        end
    end
    return self._dotClickHandler
end

function RouteDebug:HandleCanvasClick(artID, u, v, button)
    if not self:IsDrawing() or button ~= "LeftButton" or artID == nil then return false end
    local route = self.selectedRoute
    if #route.points == 0 then
        self.statusMsg = "|cffffcc40Click an Entrance pin first to start!|r"
        self:RefreshUI()
        return true
    end
    tinsert(route.points, {artID, Round3(u), Round3(v)})
    self.statusMsg = nil
    self:Notify()
    return true
end

function RouteDebug:HandlePinClick(kind, artID, x, y, arg, button, cursorU, cursorV, label)
    if not self:IsDrawing() or button ~= "LeftButton" or artID == nil then return false end
    local route = self.selectedRoute
    if #route.points == 0 then
        if kind ~= "entrance" then
            self.statusMsg = "|cffffcc40Click an Entrance pin first to start!|r"
            self:RefreshUI()
            return true
        end
        tinsert(route.points, {artID, Round3(x), Round3(y), kind = "entrance"})
        self.statusMsg = nil
        self:Notify()
        return true
    end

    if kind == "entrance" then
        tinsert(route.points, {artID, Round3(x), Round3(y), kind = "entrance"})
        self.statusMsg = nil
        self:Notify()
        return true
    end

    if kind == "boss" and arg ~= nil then
        tinsert(route.points, {artID, Round3(x), Round3(y), boss = arg})
        self.statusMsg = nil
        self:Notify()
        return true
    end

    if kind == "level" and arg ~= nil then
        local destArt = arg
        tinsert(route.points, {artID, Round3(x), Round3(y), to = destArt})
        local rx, ry = D4:FindMatchingInstanceLevelPin(artID, destArt, x, y, label)
        if rx ~= nil and ry ~= nil then
            tinsert(route.points, {destArt, Round3(rx), Round3(ry), from = artID})
        end
        self.statusMsg = nil
        if self.host ~= nil and self.host.switchFloor ~= nil then self.host.switchFloor(destArt) end
        self:Notify()
        return true
    end

    if ROUTE_PIN_KINDS[kind] and x ~= nil and y ~= nil then
        local pt = {artID, Round3(x), Round3(y), kind = kind}
        if type(arg) == "number" and arg > 0 then pt.id = arg end
        if type(label) == "string" and label ~= "" then pt.label = label end
        tinsert(route.points, pt)
        self.statusMsg = nil
        self:Notify()
        return true
    end

    local px, py = x or cursorU, y or cursorV
    if px ~= nil and py ~= nil then
        tinsert(route.points, {artID, Round3(px), Round3(py)})
        self.statusMsg = nil
        self:Notify()
    end
    return true
end

function RouteDebug:GetCursorHint(artID)
    if not self:IsDrawing() or self.selectedRoute == nil then return nil end
    if #self.selectedRoute.points == 0 then
        return "\n|cff40ff70[ROUTE]|r Click an Entrance pin to start"
    end
    return "\n|cff40ff70[ROUTE]|r Click map / Boss / Pin / Floor"
end

function RouteDebug:FormatExportLines(getBossName)
    local lines = {}
    local instIDs = {}
    for instID, isDirty in pairs(self.dirty) do
        if isDirty and type(self.edits[instID]) == "table" then tinsert(instIDs, instID) end
    end
    table.sort(instIDs)
    for _, instID in ipairs(instIDs) do
        local routes = self.edits[instID]
        tinsert(lines, format("    [%d] = {", instID))
        for _, route in ipairs(routes) do
            local keyStr = tostring(route.key or "full"):gsub("\\", "\\\\"):gsub("\"", "\\\"")
            local nameStr = tostring(route.name or "Full Run"):gsub("\\", "\\\\"):gsub("\"", "\\\"")
            tinsert(lines, format("        {key = \"%s\", name = \"%s\", points = {", keyStr, nameStr))
            for _, pt in ipairs(route.points or {}) do
                local extra = ""
                local comment = ""
                if pt.kind == "entrance" then
                    extra = ", kind = \"entrance\""
                elseif pt.boss ~= nil then
                    extra = format(", boss = %d", pt.boss)
                    local bName = getBossName ~= nil and getBossName(pt.boss) or nil
                    if bName ~= nil and bName ~= "" then comment = " -- " .. bName end
                elseif pt.to ~= nil then
                    extra = format(", to = %d", pt.to)
                elseif pt.from ~= nil then
                    extra = format(", from = %d", pt.from)
                elseif pt.kind ~= nil and ROUTE_PIN_KINDS[pt.kind] then
                    extra = format(", kind = \"%s\"", pt.kind)
                    if type(pt.id) == "number" then extra = extra .. format(", id = %d", pt.id) end
                    if type(pt.label) == "string" and pt.label ~= "" then
                        local lblStr = pt.label:gsub("\\", "\\\\"):gsub("\"", "\\\"")
                        extra = extra .. format(", label = \"%s\"", lblStr)
                    end
                    local sName = ResolveRoutePinStopName(pt.kind, pt.id, pt.label)
                    if sName ~= nil and sName ~= "" then comment = " -- " .. sName end
                end
                tinsert(lines, format("            {%d, %.3f, %.3f%s},%s", pt[1], pt[2], pt[3], extra, comment))
            end
            tinsert(lines, "        }},")
        end
        tinsert(lines, "    },")
    end
    return lines
end

local function CreateRouteMenu(owner, items)
    if MenuUtil ~= nil and MenuUtil.CreateContextMenu ~= nil then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            for _, item in ipairs(items) do
                if item.checked ~= nil then
                    root:CreateRadio(item.text, item.checked, item.func)
                else
                    root:CreateButton(item.text, item.func)
                end
            end
        end)
        return
    end
    if UIDropDownMenu_Initialize == nil or ToggleDropDownMenu == nil then return end
    if RouteDebug.dropdown == nil then RouteDebug.dropdown = CreateFrame("Frame", nil, UIParent, "UIDropDownMenuTemplate") end
    UIDropDownMenu_Initialize(RouteDebug.dropdown, function(_, level)
        for _, item in ipairs(items) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = item.text
            info.func = item.func
            info.notCheckable = item.checked == nil
            if item.checked ~= nil then info.checked = item.checked() end
            UIDropDownMenu_AddButton(info, level)
        end
    end, "MENU")
    ToggleDropDownMenu(1, nil, RouteDebug.dropdown, owner, 0, 0)
end

function RouteDebug:EnsureWindow()
    if self.window ~= nil then return self.window end
    local win = CreateFrame("Frame", "D4InstanceRouteEditor", UIParent)
    win:SetSize(320, 266)
    win:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -140)
    win:SetFrameStrata("DIALOG")
    win:SetFrameLevel(125)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win.bg = win:CreateTexture(nil, "BACKGROUND")
    win.bg:SetAllPoints(win)
    win.bg:SetColorTexture(0.06, 0.06, 0.08, 0.95)
    for _, edge in ipairs({{"TOPLEFT", "TOPRIGHT", 1, false}, {"BOTTOMLEFT", "BOTTOMRIGHT", 1, false}, {"TOPLEFT", "BOTTOMLEFT", 1, true}, {"TOPRIGHT", "BOTTOMRIGHT", 1, true}}) do
        local tex = win:CreateTexture(nil, "BORDER")
        tex:SetPoint(edge[1], win, edge[1], 0, 0)
        tex:SetPoint(edge[2], win, edge[2], 0, 0)
        if edge[4] then tex:SetWidth(edge[3]) else tex:SetHeight(edge[3]) end
        tex:SetColorTexture(0.48, 0.41, 0.27, 0.9)
    end
    win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    win.title:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -7)
    win.title:SetPoint("RIGHT", win, "RIGHT", -28, 0)
    win.title:SetJustifyH("LEFT")
    win.title:SetWordWrap(false)
    win.title:SetTextColor(0.35, 0.92, 1)

    local function MakeBtn(label, w, onClick)
        local btn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        btn:SetSize(w, 20)
        btn:SetText(label)
        btn:SetScript("OnClick", onClick)
        return btn
    end

    win.close = MakeBtn("x", 20, function() RouteDebug:Close() end)
    win.close:SetSize(20, 18)
    win.close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -3)

    win.routePick = MakeBtn("Route", 224, function(sel)
        local list = RouteDebug.selectedInst ~= nil and RouteDebug:EnsureInstanceEdits(RouteDebug.selectedInst) or {}
        if #list == 0 then return end
        local items = {}
        for _, r in ipairs(list) do
            tinsert(items, {
                text = format("%s (%d pts)", InstanceRoute:GetDisplayName(r, RouteDebug.selectedInst), #(r.points or {})),
                checked = function() return RouteDebug.selectedRoute == r end,
                func = function()
                    RouteDebug.selectedRoute = r
                    InstanceRoute:SetSelectedKey(RouteDebug.selectedInst, r.key)
                    RouteDebug:RefreshUI()
                    if RouteDebug.host ~= nil and RouteDebug.host.onChanged ~= nil then RouteDebug.host.onChanged() end
                end,
            })
        end
        CreateRouteMenu(sel, items)
    end)
    win.routePick:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -28)

    win.newBtn = MakeBtn("+ New", 70, function()
        if RouteDebug.selectedInst ~= nil then RouteDebug:CreateNewRoute(RouteDebug.selectedInst) end
    end)
    win.newBtn:SetPoint("LEFT", win.routePick, "RIGHT", 6, 0)

    win.runPick = MakeBtn("Run: Full Run", 146, function(sel)
        if RouteDebug.selectedInst == nil or RouteDebug.selectedRoute == nil then return end
        local items = {}
        for _, preset in ipairs(InstanceRoute:GetRunPresets(RouteDebug.selectedInst)) do
            tinsert(items, {
                text = preset.name,
                checked = function() return RouteDebug.selectedRoute ~= nil and RouteDebug.selectedRoute.key == preset.key end,
                func = function()
                    RouteDebug.selectedRoute.key = preset.key
                    RouteDebug.selectedRoute.name = preset.name
                    InstanceRoute:SetSelectedKey(RouteDebug.selectedInst, preset.key)
                    RouteDebug:Notify()
                end,
            })
        end
        CreateRouteMenu(sel, items)
    end)
    win.runPick:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -54)

    win.nameBox = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    win.nameBox:SetSize(142, 18)
    win.nameBox:SetPoint("LEFT", win.runPick, "RIGHT", 10, 0)
    win.nameBox:SetAutoFocus(false)
    win.nameBox:SetScript("OnEnterPressed", function(sel)
        sel:ClearFocus()
        local route = RouteDebug.selectedRoute
        if route == nil then return end
        local txt = strtrim(sel:GetText() or "")
        if txt == "" then
            RouteDebug:RefreshUI()
            return
        end
        route.name = txt
        local matched = nil
        for _, p in ipairs(InstanceRoute:GetRunPresets(RouteDebug.selectedInst)) do
            if strlower(p.name) == strlower(txt) or strlower(p.key) == strlower(txt) then
                matched = p.key
                break
            end
        end
        route.key = matched or SlugifyRouteKey(txt)
        InstanceRoute:SetSelectedKey(RouteDebug.selectedInst, route.key)
        RouteDebug:Notify()
    end)
    win.nameBox:SetScript("OnEscapePressed", function(sel)
        sel:ClearFocus()
        RouteDebug:RefreshUI()
    end)

    win.drawBtn = MakeBtn("Draw Route", 104, function()
        if RouteDebug.selectedRoute == nil then return end
        RouteDebug.drawing = not RouteDebug.drawing
        RouteDebug.statusMsg = nil
        RouteDebug:RefreshUI()
        if RouteDebug.host ~= nil and RouteDebug.host.onChanged ~= nil then RouteDebug.host.onChanged() end
    end)
    win.drawBtn:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -80)

    win.undoBtn = MakeBtn("Undo", 60, function() RouteDebug:UndoPoint() end)
    win.undoBtn:SetPoint("LEFT", win.drawBtn, "RIGHT", 6, 0)

    win.clearBtn = MakeBtn("Clear", 60, function() RouteDebug:ClearSelectedRoute() end)
    win.clearBtn:SetPoint("LEFT", win.undoBtn, "RIGHT", 6, 0)

    win.delBtn = MakeBtn("Delete", 60, function() RouteDebug:DeleteSelectedRoute() end)
    win.delBtn:SetPoint("LEFT", win.clearBtn, "RIGHT", 6, 0)

    win.status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.status:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -106)
    win.status:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -106)
    win.status:SetJustifyH("LEFT")
    win.status:SetWordWrap(true)

    win.stepsScroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    win.stepsScroll:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -134)
    win.stepsScroll:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -28, 10)
    win.stepsChild = CreateFrame("Frame", nil, win.stepsScroll)
    win.stepsChild:SetSize(270, 10)
    win.stepsText = win.stepsChild:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    win.stepsText:SetPoint("TOPLEFT", win.stepsChild, "TOPLEFT", 0, 0)
    win.stepsText:SetWidth(270)
    win.stepsText:SetJustifyH("LEFT")
    win.stepsText:SetWordWrap(true)
    win.stepsScroll:SetScrollChild(win.stepsChild)
    win:Hide()
    self.window = win
    return win
end

function RouteDebug:RefreshUI()
    local win = self.window
    if win == nil or not win:IsShown() then return end
    local target = self.host ~= nil and self.host.getTarget ~= nil and self.host.getTarget() or nil
    local instID = self.selectedInst
    local instName = target ~= nil and target.instanceID == instID and target.instanceName or (instID ~= nil and ("Instance " .. tostring(instID)) or "Route Editor")
    win.title:SetText("Route Editor: " .. tostring(instName))
    local list = instID ~= nil and self:EnsureInstanceEdits(instID) or {}
    local route = self.selectedRoute
    if route ~= nil then
        local pts = #(route.points or {})
        win.routePick:SetText(format("Route (%d/%d): %s", self:GetRouteIndex(list, route), #list, InstanceRoute:GetDisplayName(route, instID)))
        win.runPick:SetText("Run: " .. InstanceRoute:GetDisplayName(route, instID))
        if not win.nameBox:HasFocus() then win.nameBox:SetText(route.name or "") end
        win.drawBtn:SetText(self.drawing and "|cff40ff70Finish Route|r" or "Draw Route")
        win.drawBtn:SetEnabled(true)
        win.undoBtn:SetEnabled(pts > 0)
        win.clearBtn:SetEnabled(pts > 0)
        win.delBtn:SetEnabled(true)
        win.runPick:SetEnabled(true)
        local bossCount = 0
        local summary = {}
        local getBossName = self.host ~= nil and self.host.getBossName or nil
        local getLevelName = self.host ~= nil and self.host.getLevelName or nil
        for _, pt in ipairs(route.points or {}) do
            if pt.kind == "entrance" then
                tinsert(summary, "|cff40ff70Entrance|r")
            elseif pt.boss ~= nil then
                bossCount = bossCount + 1
                local bName = getBossName ~= nil and getBossName(pt.boss) or tostring(pt.boss)
                tinsert(summary, format("|cffffd100%d. %s|r", bossCount, bName))
            elseif pt.to ~= nil then
                local lName = getLevelName ~= nil and getLevelName(pt.to) or tostring(pt.to)
                tinsert(summary, format("|cffd870ff-> %s|r", lName))
            elseif pt.kind ~= nil and ROUTE_PIN_KINDS[pt.kind] then
                tinsert(summary, format("|cff80e5ff- %s|r", FormatRoutePinStopTitle(pt.kind, pt.id, pt.label)))
            end
        end
        if self.statusMsg ~= nil then
            win.status:SetText(self.statusMsg)
        elseif self.drawing and pts == 0 then
            win.status:SetText("|cff40ff70[DRAW]|r Click an Entrance pin to start the route")
        elseif self.drawing then
            win.status:SetText(format("|cff40ff70[DRAW]|r %d pts | %d bosses - Click map, Boss, Pin, or Floor", pts, bossCount))
        else
            win.status:SetText(format("%d pts | %d bosses - Right-click dot to remove", pts, bossCount))
        end
        win.stepsText:SetText(#summary > 0 and table.concat(summary, "\n") or "|cff888888No steps yet. Click an Entrance pin first.|r")
        win.stepsChild:SetHeight(math.max(10, win.stepsText:GetStringHeight() or 10))
    else
        win.routePick:SetText("No routes yet")
        win.runPick:SetText("Run: Full Run")
        if not win.nameBox:HasFocus() then win.nameBox:SetText("") end
        win.drawBtn:SetText("Draw Route")
        win.drawBtn:SetEnabled(false)
        win.undoBtn:SetEnabled(false)
        win.clearBtn:SetEnabled(false)
        win.delBtn:SetEnabled(false)
        win.runPick:SetEnabled(false)
        win.status:SetText("Click '+ New' to add a route")
        win.stepsText:SetText("")
    end
end

function RouteDebug:GetRouteIndex(list, route)
    for i, r in ipairs(list or {}) do
        if r == route then return i end
    end
    return 1
end

function RouteDebug:Open(host, addNew)
    if host == nil or host.getTarget == nil then return end
    self.host = host
    self:LoadSaved(host)
    local target = host.getTarget()
    if target == nil or target.instanceID == nil then return end
    local instID = target.instanceID
    local win = self:EnsureWindow()
    win:Show()
    local list = self:EnsureInstanceEdits(instID)
    self.selectedInst = instID
    if addNew or #list == 0 then
        self:CreateNewRoute(instID)
    else
        self.selectedRoute = InstanceRoute:GetActiveRoute(instID) or list[1]
        self.drawing = true
        self.statusMsg = nil
        self:RefreshUI()
        if host.onChanged ~= nil then host.onChanged() end
    end
end

function RouteDebug:IsMouseOver()
    return self.window ~= nil and self.window:IsShown() and self.window:IsMouseOver()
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
