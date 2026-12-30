local _, D4 = ...
local PIN_SIZE = 26
local BOSS_PIN_SIZE = 34
local BOSS_PIN_BASE_SCALE = 0.72
local PIN_REF_ART_SIZE = 620
local PIN_ART_SCALE_MIN = 0.35
local PIN_ART_SCALE_MAX = 4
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
    ["questobjective"] = {{}, "Interface\\GossipFrame\\GossipGossipIcon"},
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
    [13176] = {5213},
    [13448] = {5341, 5343},
    [13450] = {5341, 5343},
    [13451] = {5341, 5343},
    [13471] = {5341, 5343},
    [17696] = {7029, 7041},
    [17757] = {7067},
    [17761] = {7067},
    [17762] = {7067},
    [17763] = {7067},
    [17764] = {7067},
    [17765] = {7067},
    [249693] = {92066},
    [249694] = {92066},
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
    local objectives = D4.NPC_OBJECTIVE_QUESTS and type(D4.NPC_OBJECTIVE_QUESTS[npcID]) == "table" and D4.NPC_OBJECTIVE_QUESTS[npcID] or {}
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
                hasObjective = false,
                ready = false,
                priority = 9,
            }
            byQuest[qid] = item
            tinsert(order, item)
        end
        return item
    end

    local hasReadyEnd, hasAvailableStart, hasActiveObjective = false, false, false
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

    for _, qid in ipairs(objectives) do
        if type(qid) == "number" and not D4:IsInstanceQuestCompleted(qid) and D4:IsInstanceQuestActive(qid) and not D4:IsInstanceQuestReady(qid) then
            local fi = fullInfo and fullInfo[qid]
            if playerSide == 0 or fi == nil or fi[4] == nil or fi[4] == 0 or fi[4] == 3 or fi[4] == playerSide then
                hasActiveObjective = true
                local item = EnsureEntry(qid)
                item.hasObjective = true
                if item.priority > 3 then item.priority = 3 end
            end
        end
    end

    table.sort(order, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        if a.level ~= b.level then return a.level < b.level end
        return a.id < b.id
    end)

    if hasReadyEnd then return true, "questend", false, order end
    if hasAvailableStart then return true, "queststart", false, order end
    if hasActiveObjective then return true, "questobjective", false, order end
    if isDebug then
        local iconKind = (#starts > 0 and #ends == 0) and "queststart" or (#ends > 0 and "questend") or (#objectives > 0 and "questobjective") or "questend"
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

local FACTION_ICONS = {
    [1] = "Interface\\Timer\\Alliance-Logo",
    [2] = "Interface\\Timer\\Horde-Logo",
}

local function CombineStandaloneQuestSides(questIDs)
    local fullInfo = D4.QUESTINFO
    if type(fullInfo) ~= "table" then return nil end
    local result = nil
    for _, qid in ipairs(questIDs or {}) do
        local fi = type(qid) == "number" and fullInfo[qid] or nil
        local s = fi and fi[4] or nil
        if s ~= 1 and s ~= 2 then return nil end
        if result == nil then
            result = s
        elseif result ~= s then
            return nil
        end
    end
    return result
end

function D4:GetInstancePinFactionSide(row)
    if type(row) ~= "table" then return nil end
    if row.side == 1 or row.side == 2 then return row.side end
    if D4.GetMapPinFactionSide ~= nil then return D4:GetMapPinFactionSide(row[1], row[4], row.quest) end
    local kind, arg = row[1], row[4]
    if kind == "boss" and type(arg) == "number" then
        local bossSides = D4.INSTANCEPININFO and D4.INSTANCEPININFO.bossSides
        if bossSides ~= nil and (bossSides[arg] == 1 or bossSides[arg] == 2) then return bossSides[arg] end
        return nil
    end
    if (kind == "queststart" or kind == "questend") and type(arg) == "number" then
        return CombineStandaloneQuestSides({arg})
    end
    if kind == "npc" and type(arg) == "number" then
        local npcInfo = D4.INSTANCEPININFO and D4.INSTANCEPININFO.npcs and D4.INSTANCEPININFO.npcs[arg]
        local starts = type(row.starts) == "table" and row.starts or (npcInfo and type(npcInfo[2]) == "table" and npcInfo[2]) or {}
        local ends = type(row.ends) == "table" and row.ends or (npcInfo and type(npcInfo[3]) == "table" and npcInfo[3]) or {}
        local objectives = D4.NPC_OBJECTIVE_QUESTS and type(D4.NPC_OBJECTIVE_QUESTS[arg]) == "table" and D4.NPC_OBJECTIVE_QUESTS[arg] or {}
        local all = {}
        for _, qid in ipairs(starts) do tinsert(all, qid) end
        for _, qid in ipairs(ends) do tinsert(all, qid) end
        for _, qid in ipairs(objectives) do tinsert(all, qid) end
        return CombineStandaloneQuestSides(all)
    end
    if kind == "item" and type(arg) == "number" then
        local qid = ITEM_PIN_QUESTS[arg]
        if type(qid) == "number" then return CombineStandaloneQuestSides({qid}) end
        if type(qid) == "table" then return CombineStandaloneQuestSides(qid) end
        return nil
    end
    if (kind == "objective" or kind == "marker") and row.quest ~= nil then
        if type(row.quest) == "number" then return CombineStandaloneQuestSides({row.quest}) end
        if type(row.quest) == "table" then return CombineStandaloneQuestSides(row.quest) end
    end
    return nil
end

local PIN_CREATE_BATCH_MAX = 8
local PIN_CREATE_MIN_PER_FRAME = 2
local PIN_CREATE_BUDGET_MS = 10
local PinParts = {}

function PinParts.EnsurePortrait(pin)
    if pin.portrait ~= nil then return end
    pin.portrait = pin:CreateTexture(nil, "ARTWORK")
    pin.portrait:SetPoint("TOPLEFT", pin, "TOPLEFT", 2, -2)
    pin.portrait:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", -2, 2)
    pin.rankBorder = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
    pin.rankBorder:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    pin.rankBorder:SetPoint("CENTER", pin.portrait, "CENTER", 0, 0)
    pin.rankBorder:Hide()
    AddMask(pin, pin.portrait)
end

function PinParts.EnsureDragon(pin)
    if pin.dragon ~= nil then return end
    local scale = (BOSS_PIN_SIZE - 4) / 64
    pin.dragon = pin:CreateTexture(nil, "OVERLAY", nil, 2)
    pin.dragon:SetSize(256 * scale, 128 * scale)
    pin.dragon:SetPoint("CENTER", pin, "CENTER", -54 * scale, -20 * scale)
    pin.dragon:Hide()
end

function PinParts.EnsureDead(pin)
    if pin.dead ~= nil then return end
    if pin.portrait == nil then PinParts.EnsurePortrait(pin) end
    pin.dead = pin:CreateTexture(nil, "OVERLAY", nil, 3)
    pin.dead:SetTexture(DEAD_MARK)
    pin.dead:SetPoint("TOPLEFT", pin.portrait, "TOPLEFT", 1, -1)
    pin.dead:SetPoint("BOTTOMRIGHT", pin.portrait, "BOTTOMRIGHT", -1, 1)
    pin.dead:Hide()
end

function PinParts.EnsureOwned(pin)
    if pin.owned ~= nil then return end
    if pin.portrait == nil then PinParts.EnsurePortrait(pin) end
    pin.owned = pin:CreateTexture(nil, "OVERLAY", nil, 3)
    pin.owned:SetTexture(OWNED_MARK)
    pin.owned:SetPoint("TOPLEFT", pin.portrait, "TOPLEFT", 1, -1)
    pin.owned:SetPoint("BOTTOMRIGHT", pin.portrait, "BOTTOMRIGHT", -1, 1)
    pin.owned:Hide()
end

function PinParts.EnsureBadge(pin)
    if pin.badge ~= nil then return end
    local scale = (BOSS_PIN_SIZE - 4) / 64
    local badgeSize = BOSS_PIN_SIZE * 0.5
    pin.badge = CreateFrame("Frame", nil, pin)
    pin.badge:SetSize(badgeSize, badgeSize)
    pin.badge:SetPoint("CENTER", pin, "CENTER", 32 * scale, -30 * scale)
    if pin.GetFrameLevel ~= nil then pin.badge:SetFrameLevel((pin:GetFrameLevel() or 0) + 2) end
    pin.badgeRing = pin.badge:CreateTexture(nil, "BORDER")
    pin.badgeRing:SetAllPoints(pin.badge)
    pin.badgeFill = pin.badge:CreateTexture(nil, "ARTWORK")
    pin.badgeFill:SetPoint("TOPLEFT", pin.badge, "TOPLEFT", 1.5, -1.5)
    pin.badgeFill:SetPoint("BOTTOMRIGHT", pin.badge, "BOTTOMRIGHT", -1.5, 1.5)
    pin.badgeFill:SetColorTexture(0.05, 0.04, 0.03, 0.95)
    AddMask(pin.badge, pin.badgeRing)
    AddMask(pin.badge, pin.badgeFill)
    pin.badge:Hide()
end

function PinParts.EnsureBadgeText(pin)
    if pin.badge == nil then PinParts.EnsureBadge(pin) end
    if pin.badgeText ~= nil then return end
    pin.badgeText = pin.badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pin.badgeText:SetAllPoints(pin.badge)
    pin.badgeText:SetJustifyH("CENTER")
    pin.badgeText:SetJustifyV("MIDDLE")
    pin.badgeText:SetWordWrap(false)
    if PinParts.smallFont == nil then PinParts.smallFont = pin.badgeText:GetFont() or false end
    if PinParts.smallFont then pin.badgeText:SetFont(PinParts.smallFont, 10, "OUTLINE") end
end

function PinParts.EnsureBadgeSkull(pin)
    if pin.badge == nil then PinParts.EnsureBadge(pin) end
    if pin.badgeSkull ~= nil then return end
    local badgeSize = BOSS_PIN_SIZE * 0.5
    pin.badgeSkull = pin.badge:CreateTexture(nil, "OVERLAY")
    pin.badgeSkull:SetSize(badgeSize - 5, badgeSize - 5)
    pin.badgeSkull:SetPoint("CENTER", pin.badge, "CENTER", 0, 0)
    pin.badgeSkull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
end

function PinParts.EnsureRealBadge(pin)
    if pin.realBadge ~= nil then return end
    local scale = (BOSS_PIN_SIZE - 4) / 64
    local badgeSize = BOSS_PIN_SIZE * 0.5
    pin.realBadge = CreateFrame("Frame", nil, pin)
    pin.realBadge:SetSize(badgeSize, badgeSize)
    pin.realBadge:SetPoint("CENTER", pin, "CENTER", 32 * scale, 30 * scale)
    if pin.GetFrameLevel ~= nil then pin.realBadge:SetFrameLevel((pin:GetFrameLevel() or 0) + 2) end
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
    AddMask(pin.realBadge, pin.realRing)
    AddMask(pin.realBadge, pin.realFill)
    AddMask(pin.realBadge, pin.realIcon)
    pin.realBadge:Hide()
end

function PinParts.EnsureRealCount(pin)
    if pin.realBadge == nil then PinParts.EnsureRealBadge(pin) end
    if pin.realCount ~= nil then return end
    pin.realCount = pin.realBadge:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    pcall(pin.realCount.SetDrawLayer, pin.realCount, "ARTWORK", 3)
    pin.realCount:SetAllPoints(pin.realBadge)
    pin.realCount:SetJustifyH("CENTER")
    pin.realCount:SetJustifyV("MIDDLE")
    pin.realCount:SetWordWrap(false)
    if PinParts.smallFont == nil then PinParts.smallFont = pin.realCount:GetFont() or false end
    if PinParts.smallFont then pin.realCount:SetFont(PinParts.smallFont, 11, "THICKOUTLINE") end
    pin.realCount:SetTextColor(1, 0.96, 0.72)
    pin.realCount:Hide()
end

function PinParts.EnsureLabel(pin)
    if pin.label ~= nil then return end
    pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pin.label:SetPoint("BOTTOMRIGHT", pin, "BOTTOMRIGHT", 4, -2)
    if PinParts.labelFont == nil then
        local labelFont, labelSize = pin.label:GetFont()
        PinParts.labelFont = labelFont or false
        PinParts.labelSize = labelSize or 12
    end
    if PinParts.labelFont then pin.label:SetFont(PinParts.labelFont, PinParts.labelSize + 2, "THICKOUTLINE") end
    pin.label:Hide()
end

function PinParts.EnsureFactionBadge(pin)
    if pin.factionBadge ~= nil then return end
    pin.factionBadge = pin:CreateTexture(nil, "OVERLAY", nil, 6)
    pin.factionBadge:SetSize(14, 14)
    pin.factionBadge:SetPoint("TOPLEFT", pin, "TOPLEFT", -4, 4)
    pin.factionBadge:Hide()
end

local function CreatePin(parent, options)
    local pin = CreateFrame("Button", nil, parent)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints(pin)
    pin.highlight = pin:CreateTexture(nil, "HIGHLIGHT")
    pin.highlight:SetAllPoints(pin)
    pin.highlight:SetBlendMode("ADD")
    pin.highlight:SetAlpha(0.5)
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
    if usePortrait then
        PinParts.EnsurePortrait(pin)
        pin.portrait:Show()
        pin.portrait:SetDesaturated(false)
        pin.portrait:SetVertexColor(1, 1, 1)
        pin.rankBorder:SetSize(size - 1, size - 1)
        pin.rankBorder:Show()
        pin.rankBorder:SetVertexColor(1, 1, 1, 1)
        pin.rankBorder:SetDesaturated(false)
    else
        if pin.portrait ~= nil then pin.portrait:Hide() end
        if pin.rankBorder ~= nil then pin.rankBorder:Hide() end
    end
    pin.icon:SetShown(not usePortrait)
    pin.icon:SetDesaturated(false)
    pin.icon:SetAlpha(1)
    if pin.dragon ~= nil then pin.dragon:Hide() end
    if pin.dead ~= nil then pin.dead:Hide() end
    if pin.owned ~= nil then pin.owned:Hide() end
    if pin.badge ~= nil then pin.badge:Hide() end
    if pin.realBadge ~= nil then pin.realBadge:Hide() end
    if pin.realCount ~= nil then pin.realCount:Hide() end
    if pin.realCheck ~= nil then pin.realCheck:Hide() end
    if pin.label ~= nil then pin.label:Hide() end
    local showFaction = row.debugEntry ~= nil or (D4.InstanceRouteDebug ~= nil and D4.InstanceRouteDebug:IsEditing())
    local fSide = showFaction and D4:GetInstancePinFactionSide(row) or nil
    if fSide ~= nil and FACTION_ICONS[fSide] ~= nil then
        PinParts.EnsureFactionBadge(pin)
        local fSize = isBoss and 16 or 14
        pin.factionBadge:SetSize(fSize, fSize)
        pin.factionBadge:SetTexture(FACTION_ICONS[fSide])
        pin.factionBadge:Show()
    elseif pin.factionBadge ~= nil then
        pin.factionBadge:Hide()
    end
    pin.highlight:SetTexture(nil)
    if isBoss then
        pcall(pin.portrait.SetTexCoord, pin.portrait, 0, 1, 0, 1)
        if row[7] and SetPortraitTextureFromCreatureDisplayID ~= nil then
            if pin._d4PortraitKind ~= "display" or pin._d4PortraitValue ~= row[7] then
                if pcall(SetPortraitTextureFromCreatureDisplayID, pin.portrait, row[7]) then
                    pin._d4PortraitKind = "display"
                    pin._d4PortraitValue = row[7]
                else
                    pin.portrait:SetTexture(BOSS_PORTRAIT_FALLBACK)
                    pin._d4PortraitKind = "fallback"
                    pin._d4PortraitValue = nil
                end
            end
        elseif pin._d4PortraitKind ~= "fallback" then
            pin.portrait:SetTexture(BOSS_PORTRAIT_FALLBACK)
            pin._d4PortraitKind = "fallback"
            pin._d4PortraitValue = nil
        end
        if killed then
            pin.portrait:SetDesaturated(true)
            pin.portrait:SetVertexColor(0.6, 0.6, 0.6)
            PinParts.EnsureDead(pin)
            pin.dead:Show()
        end
        local style = BADGE_STYLES[row[8]] or BADGE_STYLES[0]
        pin.rankBorder:SetVertexColor(style.ring[1], style.ring[2], style.ring[3], 1)
        pin.rankBorder:SetDesaturated(killed == true)
        if style.dragon and media and D4.IsBossDragonShown ~= nil and D4:IsBossDragonShown(row[8]) then
            PinParts.EnsureDragon(pin)
            pin.dragon:SetTexture(media .. style.dragon)
            pin.dragon:Show()
        end

        if type(realInfo) == "table" then
            PinParts.EnsureRealBadge(pin)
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
                PinParts.EnsureRealCount(pin)
                pin.realCount:SetText(tostring(worth))
                pin.realCount:SetAlpha(collected and 0.65 or 1)
                pin.realCount:Show()
            elseif pin.realCount ~= nil then
                pin.realCount:Hide()
            end
            pin.realCheck:SetShown(collected)
            pin.realBadge:Show()
        end

        local level = row[6] or nil
        local isSkull = row[8] == 3 or (level ~= nil and level >= LEVEL_SKULL_MIN)
        if level == nil and not isSkull then return end
        PinParts.EnsureBadge(pin)
        pin.badgeRing:SetColorTexture(style.ring[1], style.ring[2], style.ring[3], 1)
        local badgeSize = BOSS_PIN_SIZE * 0.5
        if isSkull then
            PinParts.EnsureBadgeSkull(pin)
            pin.badgeSkull:Show()
            if pin.badgeText ~= nil then pin.badgeText:Hide() end
        else
            PinParts.EnsureBadgeText(pin)
            if pin.badgeSkull ~= nil then pin.badgeSkull:Hide() end
            local levelString = tostring(level)
            pin.badgeText:ClearAllPoints()
            pin.badgeText:SetPoint("TOPLEFT", pin.badge, "TOPLEFT", 1, 0)
            pin.badgeText:SetPoint("BOTTOMRIGHT", pin.badge, "BOTTOMRIGHT", 1, 0)
            pin.badgeText:SetText(levelString)
            pin.badgeText:SetTextColor(D4:GetLevelDifficultyColor(level))
            pin.badgeText:Show()
            badgeSize = math.max(badgeSize, math.ceil(pin.badgeText.GetUnboundedStringWidth and pin.badgeText:GetUnboundedStringWidth() or pin.badgeText:GetStringWidth()) + 5)
        end

        pin.badge:SetSize(badgeSize, badgeSize)

        pin.badge:Show()
    elseif isItem then
        local tex = GetItemTexture(row[4])
        pin.portrait:SetTexture(tex)
        pin._d4PortraitKind = "texture"
        pin._d4PortraitValue = tex
        pcall(pin.portrait.SetTexCoord, pin.portrait, 0.07, 0.93, 0.07, 0.93)
        if row.debugEntry == nil and D4:IsInstanceItemOwned(row[4]) then
            pin.portrait:SetVertexColor(0.65, 0.65, 0.65)
            PinParts.EnsureOwned(pin)
            pin.owned:Show()
        end
    elseif isMarker then
        local icon = row[4] or ITEM_ICON_FALLBACK
        if isRoundMarker then
            pin.portrait:SetTexture(icon)
            pin._d4PortraitKind = "texture"
            pin._d4PortraitValue = icon
            pcall(pin.portrait.SetTexCoord, pin.portrait, 0.07, 0.93, 0.07, 0.93)
            if row[1] == "objective" or row.quest ~= nil then pin.rankBorder:SetVertexColor(1, 0.82, 0.2, 1) end
        else
            D4:SetIconTexture(pin.icon, icon, true)
            D4:SetIconTexture(pin.highlight, icon, true)
        end
        if row.label ~= nil and row.label ~= "" then
            PinParts.EnsureLabel(pin)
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
        PinParts.EnsureBadgeText(pin)
        local badgeSize = BOSS_PIN_SIZE * 0.5
        pin.badgeRing:SetColorTexture(LEVEL_PAIR_RING[1], LEVEL_PAIR_RING[2], LEVEL_PAIR_RING[3], 1)
        if pin.badgeSkull ~= nil then pin.badgeSkull:Hide() end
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

function InstancePins:SchedulePendingUpdate()
    if self.pendingScheduled or C_Timer == nil or C_Timer.After == nil then return end
    self.pendingScheduled = true
    C_Timer.After(0, function()
        self.pendingScheduled = false
        local pending = self.pendingUpdate
        if pending == nil then return end
        self.pendingUpdate = nil
        if self.parent ~= nil and self.parent.IsShown ~= nil and not self.parent:IsShown() then
            self.hasPendingPins = false
            return
        end
        self:Update(pending[1], pending[2], pending[3], pending[4], pending[5], pending[6])
    end)
end

function InstancePins:Update(rows, art, scale, project, artScale, routeContext)
    scale = scale or 1
    artScale = artScale or 1
    self.hasPendingPins = false
    self.pendingUpdate = nil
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
    local canDefer = C_Timer ~= nil and C_Timer.After ~= nil
    local startMs = canDefer and debugprofilestop ~= nil and debugprofilestop() or nil
    local createdThisCall = 0
    local pendingMore = false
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
                local nextIndex = count + 1
                local pin = self.pins[nextIndex]
                if pin == nil then
                    if canDefer and (createdThisCall >= PIN_CREATE_BATCH_MAX or (createdThisCall >= PIN_CREATE_MIN_PER_FRAME and startMs ~= nil and (debugprofilestop() - startMs) >= PIN_CREATE_BUDGET_MS)) then
                        pendingMore = true
                        break
                    end
                    pin = CreatePin(self.parent, options)
                    self.pins[nextIndex] = pin
                    createdThisCall = createdThisCall + 1
                end

                count = nextIndex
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
                if pin.badge ~= nil then pin.badge:SetFrameLevel(frameLevel + 2) end
                if pin.realBadge ~= nil then pin.realBadge:SetFrameLevel(frameLevel + 2) end
            end
        end
    end

    for i = count + 1, #self.pins do
        self.pins[i]:Hide()
    end

    if pendingMore then
        if self.patrolLayer ~= nil then self.patrolLayer:Hide() end
        if self.routeLayer ~= nil then self.routeLayer:Hide() end
        if self.patrolTicker ~= nil then self.patrolTicker:Hide() end
        self.hasPendingPins = true
        self.pendingUpdate = {rows, art, scale, project, artScale, routeContext}
        self:SchedulePendingUpdate()
        return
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
    self.hasRoutes = (D4.InstanceRoute ~= nil and D4.InstanceRoute:HasDrawableRoute(routeInst, allRoutes)) or editingThis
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

function InstancePins:UpdateRouteProgress(u, v)
    if self.routeLayer ~= nil and self.routeLayer.UpdatePlayerProgress ~= nil then
        self.routeLayer:UpdatePlayerProgress(u, v)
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
    self.hasPendingPins = false
    self.pendingUpdate = nil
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
local ROUTE_LABELS = {
    full = {"LID_DT_ROUTE_FULL", "Full Run"},
    quest = {"LID_DT_ROUTE_QUEST", "Quest"},
    lava = {"LID_DT_ROUTE_LAVA", "Lava Run"},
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
    if type(pt.optional) == "boolean" then copy.optional = pt.optional end
    if pt.id ~= nil then copy.id = pt.id end
    if pt.label ~= nil then copy.label = pt.label end
    if pt.side == 1 or pt.side == 2 then copy.side = pt.side end
    if pt.to ~= nil then copy.to = pt.to end
    if pt.from ~= nil then copy.from = pt.from end
    return copy
end

function InstanceRoute:GetPlayerFactionSide()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if faction == "Alliance" then return 1 end
    if faction == "Horde" then return 2 end
    return nil
end

function InstanceRoute:FilterPointsForSide(points, side)
    if type(points) ~= "table" then return {} end
    local out = {}
    for _, pt in ipairs(points) do
        if pt.side == nil or side == nil or pt.side == side then tinsert(out, pt) end
    end
    return out
end

function InstanceRoute:ComputeStepLabels(points)
    local labels = {}
    local stepNum = 0
    local aCount = 0
    local bCount = 0
    for i, pt in ipairs(points or {}) do
        if pt.side == 1 then
            aCount = aCount + 1
            labels[i] = tostring(stepNum + aCount) .. "a"
        elseif pt.side == 2 then
            bCount = bCount + 1
            labels[i] = tostring(stepNum + bCount) .. "b"
        else
            if aCount > 0 or bCount > 0 then
                stepNum = stepNum + math.max(aCount, bCount)
                aCount = 0
                bCount = 0
            end
            stepNum = stepNum + 1
            labels[i] = tostring(stepNum)
        end
    end
    return labels
end

function InstanceRoute:CloneRoute(route)
    if type(route) ~= "table" then return nil end
    local copy = {
        key = route.key or "full",
        name = route.name or "Full Run",
        points = {},
    }
    if type(route.bosses) == "table" and #route.bosses > 0 then
        copy.bosses = {}
        for _, npcID in ipairs(route.bosses) do tinsert(copy.bosses, npcID) end
    end
    for _, pt in ipairs(route.points or {}) do
        local c = self:ClonePoint(pt)
        if c ~= nil then tinsert(copy.points, c) end
    end
    return copy
end

function InstanceRoute:GetDisplayLabel(route)
    if type(route) ~= "table" then return "LID_DT_ROUTE_FULL" end
    local info = ROUTE_LABELS[route.key]
    if info ~= nil then
        local name = route.name
        if name == nil or name == "" or strlower(name) == strlower(info[2]) then return info[1] end
    end
    return nil
end

function InstanceRoute:GetDisplayName(route)
    local lbl = self:GetDisplayLabel(route)
    if lbl ~= nil then
        local tr = D4.Trans ~= nil and D4:Trans(lbl) or nil
        if type(tr) == "string" and tr ~= "" and tr ~= lbl then return tr end
        local info = type(route) == "table" and ROUTE_LABELS[route.key] or ROUTE_LABELS.full
        return info ~= nil and info[2] or "Full Run"
    end
    return route.name ~= nil and route.name ~= "" and route.name or (route.key or "Full Run")
end

function InstanceRoute:HasDrawableRoute(instanceID, routes)
    local list = routes or self:GetRoutes(instanceID)
    for _, r in ipairs(list or {}) do
        if type(r) == "table" and type(r.points) == "table" and #r.points > 0 then return true end
    end
    return false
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
        local runInstID = run ~= nil and (tracker.GetRouteInstanceID ~= nil and tracker:GetRouteInstanceID(run) or tracker.GetRunInstanceID ~= nil and tracker:GetRunInstanceID(run) or run.instanceID) or nil
        if run ~= nil and (run.instanceID == instanceID or runInstID == instanceID) and run.active then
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

function InstanceRoute:IsBossOptional(npcID, ptOptional)
    if ptOptional == true then return true end
    if ptOptional == false then return false end
    if npcID == nil then return false end
    if D4.OPTIONALBOSSES ~= nil and D4.OPTIONALBOSSES[npcID] == true then return true end
    local rank = D4.BOSSRANKS and D4.BOSSRANKS[npcID]
    if rank == nil and D4.INSTANCEPININFO ~= nil and D4.INSTANCEPININFO.bosses ~= nil then
        local bInfo = D4.INSTANCEPININFO.bosses[npcID]
        rank = type(bInfo) == "table" and bInfo[4] or nil
    end
    return rank == 2 or rank == 4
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
                optional = self:IsBossOptional(pt.boss, pt.optional),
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

local function AddDebugRouteSegment(segments, artID, a, idxA, b, idxB, status, stepLabels)
    if a == nil or b == nil or a[1] ~= artID or b[1] ~= artID then return end
    tinsert(segments, {
        x1 = a[2],
        y1 = a[3],
        x2 = b[2],
        y2 = b[3],
        artID = artID,
        idxA = idxA,
        idxB = idxB,
        aSide = a.side,
        stepA = stepLabels and stepLabels[idxA] or tostring(idxA),
        stepB = stepLabels and stepLabels[idxB] or tostring(idxB),
        status = status,
    })
end

local function BuildDebugBranchSegments(points, artID, segments, stepLabels)
    local lastShared, lastSharedIdx = nil, nil
    local lastAlliance, lastAllianceIdx = nil, nil
    local lastHorde, lastHordeIdx = nil, nil
    for i, pt in ipairs(points) do
        if pt.side == 1 then
            local prevPt = lastAlliance or lastShared
            local prevIdx = lastAlliance ~= nil and lastAllianceIdx or lastSharedIdx
            AddDebugRouteSegment(segments, artID, prevPt, prevIdx, pt, i, "alliance", stepLabels)
            lastAlliance, lastAllianceIdx = pt, i
        elseif pt.side == 2 then
            local prevPt = lastHorde or lastShared
            local prevIdx = lastHorde ~= nil and lastHordeIdx or lastSharedIdx
            AddDebugRouteSegment(segments, artID, prevPt, prevIdx, pt, i, "horde", stepLabels)
            lastHorde, lastHordeIdx = pt, i
        else
            if lastAlliance ~= nil or lastHorde ~= nil then
                if lastAlliance ~= nil then
                    AddDebugRouteSegment(segments, artID, lastAlliance, lastAllianceIdx, pt, i, "alliance", stepLabels)
                else
                    AddDebugRouteSegment(segments, artID, lastShared, lastSharedIdx, pt, i, "alliance", stepLabels)
                end
                if lastHorde ~= nil then
                    AddDebugRouteSegment(segments, artID, lastHorde, lastHordeIdx, pt, i, "horde", stepLabels)
                else
                    AddDebugRouteSegment(segments, artID, lastShared, lastSharedIdx, pt, i, "horde", stepLabels)
                end
                lastAlliance, lastAllianceIdx = nil, nil
                lastHorde, lastHordeIdx = nil, nil
            else
                AddDebugRouteSegment(segments, artID, lastShared, lastSharedIdx, pt, i, "active", stepLabels)
            end
            lastShared, lastSharedIdx = pt, i
        end
    end
end

function InstanceRoute:BuildViewState(route, artID, isBossKilled, showFull, isDebug, playerSide)
    local state = {
        segments = {},
        dots = {},
        artID = artID,
        isDebug = isDebug == true,
        activeBoss = nil,
    }
    if type(route) ~= "table" or type(route.points) ~= "table" or #route.points == 0 then return state end
    local rawPoints = route.points
    if isDebug then
        local stepLabels = self:ComputeStepLabels(rawPoints)
        BuildDebugBranchSegments(rawPoints, artID, state.segments, stepLabels)
        local bossNum = 0
        local selPt = D4.InstanceRouteDebug ~= nil and D4.InstanceRouteDebug.selectedPoint or nil
        for i, pt in ipairs(rawPoints) do
            if pt.boss ~= nil then bossNum = bossNum + 1 end
            if pt[1] == artID then
                tinsert(state.dots, {
                    index = i,
                    stepLabel = stepLabels[i] or tostring(i),
                    x = pt[2],
                    y = pt[3],
                    kind = pt.kind,
                    boss = pt.boss,
                    bossNum = pt.boss ~= nil and bossNum or nil,
                    optional = pt.boss ~= nil and self:IsBossOptional(pt.boss, pt.optional) or nil,
                    id = pt.id,
                    label = pt.label,
                    side = pt.side,
                    to = pt.to,
                    from = pt.from,
                    selected = selPt == i,
                })
            end
        end
        return state
    end

    local side = playerSide ~= nil and playerSide or self:GetPlayerFactionSide()
    local points = self:FilterPointsForSide(rawPoints, side)
    if #points == 0 then return state end
    local legs = self:SplitLegs(points)
    local activeLegs = {}
    local activeLegSet = {}
    local hasBossLeg = false
    local lastKilledLegIdx = 0
    for idx, leg in ipairs(legs) do
        if leg.boss ~= nil then
            hasBossLeg = true
            if isBossKilled ~= nil and isBossKilled(leg.boss) == true then lastKilledLegIdx = idx end
        end
    end
    local hitRequired = false
    for idx = lastKilledLegIdx + 1, #legs do
        local leg = legs[idx]
        if leg.boss ~= nil and not (isBossKilled ~= nil and isBossKilled(leg.boss) == true) then
            tinsert(activeLegs, idx)
            activeLegSet[idx] = true
            if state.activeBoss == nil then state.activeBoss = leg.boss end
            if not leg.optional then
                state.activeBoss = leg.boss
                local nextLeg = legs[idx + 1]
                if nextLeg == nil or nextLeg.boss ~= leg.boss then
                    hitRequired = true
                    break
                end
            end
        end
    end
    if not hasBossLeg then
        tinsert(activeLegs, 1)
        activeLegSet[1] = true
    elseif not hitRequired and #legs > 0 and legs[#legs].boss == nil and legs[#legs].to > legs[#legs].from then
        tinsert(activeLegs, #legs)
        activeLegSet[#legs] = true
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
            if leg.boss ~= nil and isBossKilled ~= nil and isBossKilled(leg.boss) == true then
                status = "done"
            elseif activeLegSet[idx] then
                status = "active"
            end
            AppendLegSegments(leg, status)
        end
    elseif #activeLegs > 0 then
        for _, idx in ipairs(activeLegs) do
            AppendLegSegments(legs[idx], "active")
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

local function GetCursorArtUV(art)
    if art == nil or GetCursorPosition == nil then return nil, nil end
    local left, top = art:GetLeft(), art:GetTop()
    local w, h = art:GetWidth(), art:GetHeight()
    local scale = art:GetEffectiveScale()
    if left == nil or top == nil or w == nil or h == nil or w <= 0 or h <= 0 or scale == nil or scale <= 0 then return nil, nil end
    local cx, cy = GetCursorPosition()
    local u = (cx / scale - left) / w
    local v = (top - cy / scale) / h
    if u < 0 then u = 0 elseif u > 1 then u = 1 end
    if v < 0 then v = 0 elseif v > 1 then v = 1 end
    return u, v
end

local function StopRouteDotDrag(sel, commit)
    if not sel.dragging then return end
    sel.dragging = nil
    sel:SetScript("OnUpdate", nil)
    local idx = sel.pointIndex
    local dragArt = sel.dragArt
    local u, v = sel.dragU, sel.dragV
    sel.dragArt = nil
    sel.dragU = nil
    sel.dragV = nil
    sel.dragStopTime = GetTime ~= nil and GetTime() or 0
    if commit and idx ~= nil and D4.InstanceRouteDebug ~= nil then
        if (u == nil or v == nil) and dragArt ~= nil then u, v = GetCursorArtUV(dragArt) end
        if u ~= nil and v ~= nil then D4.InstanceRouteDebug:DragMovePoint(idx, u, v, true) end
    end
end

local function CreateRouteDot(parent, onPointClick)
    local dot = CreateFrame("Button", nil, parent)
    dot:SetSize(16, 16)
    dot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    dot:RegisterForDrag("LeftButton")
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
    dot:SetScript("OnDragStart", function(sel)
        if sel.pointIndex == nil or sel.routeArt == nil or sel.routeProjected or D4.InstanceRouteDebug == nil then return end
        sel.dragging = true
        sel.dragArt = sel.routeArt
        sel.dragU, sel.dragV = GetCursorArtUV(sel.routeArt)
        if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
        sel:SetScript("OnUpdate", function(selfDot)
            if not selfDot.dragging then
                selfDot:SetScript("OnUpdate", nil)
                return
            end
            if IsMouseButtonDown ~= nil and not IsMouseButtonDown("LeftButton") then
                StopRouteDotDrag(selfDot, true)
                return
            end
            local u, v = GetCursorArtUV(selfDot.dragArt)
            if u ~= nil and v ~= nil then
                selfDot.dragU, selfDot.dragV = u, v
                D4.InstanceRouteDebug:DragMovePoint(selfDot.pointIndex, u, v, false)
            end
        end)
    end)
    dot:SetScript("OnDragStop", function(sel)
        StopRouteDotDrag(sel, true)
    end)
    dot:SetScript("OnHide", function(sel)
        StopRouteDotDrag(sel, false)
    end)
    dot:SetScript("OnClick", function(sel, button)
        if sel.dragStopTime ~= nil and GetTime ~= nil and (GetTime() - sel.dragStopTime) < 0.08 then
            sel.dragStopTime = nil
            return
        end
        sel.dragStopTime = nil
        if sel.onPointClick ~= nil and sel.pointIndex ~= nil then sel.onPointClick(sel.pointIndex, button) end
    end)
    dot:SetScript("OnEnter", function(sel)
        if sel.dragging or GameTooltip == nil or sel.dotInfo == nil then return end
        local info = sel.dotInfo
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        local stepTag = info.stepLabel or tostring(info.index)
        local sideTag = info.side == 1 and " [Alliance]" or info.side == 2 and " [Horde]" or ""
        local title = format("Step %s%s", stepTag, sideTag)
        if info.kind == "entrance" then
            title = format("Step %s%s - Entrance", stepTag, sideTag)
        elseif info.boss ~= nil then
            local bName = sel.getBossName ~= nil and sel.getBossName(info.boss) or tostring(info.boss)
            local optTag = info.optional and " [Optional]" or ""
            title = format("Step %s%s - Boss %d: %s%s", stepTag, sideTag, info.bossNum or 1, bName, optTag)
        elseif info.to ~= nil then
            title = format("Step %s%s - Floor -> %s", stepTag, sideTag, tostring(info.to))
        elseif info.from ~= nil then
            title = format("Step %s%s - Floor <- %s", stepTag, sideTag, tostring(info.from))
        elseif info.kind ~= nil and ROUTE_PIN_KINDS[info.kind] then
            title = format("Step %s%s - %s", stepTag, sideTag, FormatRoutePinStopTitle(info.kind, info.id, info.label))
        end
        GameTooltip:SetText(title, 0.35, 0.92, 1)
        GameTooltip:AddLine(format("%.3f, %.3f", info.x or 0, info.y or 0), 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Drag: move point", 0.65, 1, 0.75)
        if info.selected then
            GameTooltip:AddLine("Selected: Shift+Click to move, Left-click to deselect", 1, 0.9, 0.4)
        else
            GameTooltip:AddLine("Left-click: select (insert after / tag)", 0.75, 0.9, 1)
        end
        GameTooltip:AddLine("Right-click: remove", 0.75, 0.75, 0.75)
        GameTooltip:Show()
    end)
    dot:SetScript("OnLeave", function(sel)
        if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
    end)
    dot:Hide()
    return dot
end

local function CreateRoutePlusDot(parent)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(13, 13)
    btn:RegisterForClicks("LeftButtonUp")
    btn:SetAlpha(0.72)
    btn.ring = btn:CreateTexture(nil, "BACKGROUND")
    btn.ring:SetAllPoints(btn)
    btn.ring:SetColorTexture(0.18, 0.88, 1, 1)
    btn.fill = btn:CreateTexture(nil, "ARTWORK")
    btn.fill:SetPoint("TOPLEFT", btn, "TOPLEFT", 1.2, -1.2)
    btn.fill:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1.2, 1.2)
    btn.fill:SetColorTexture(0.05, 0.1, 0.14, 0.95)
    AddMask(btn, btn.ring)
    AddMask(btn, btn.fill)
    btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.text:SetAllPoints(btn)
    btn.text:SetJustifyH("CENTER")
    btn.text:SetJustifyV("MIDDLE")
    local fontFile = btn.text:GetFont()
    if fontFile then btn.text:SetFont(fontFile, 9, "OUTLINE") end
    btn.text:SetText("+")
    btn:SetScript("OnClick", function(sel)
        if sel.segInfo ~= nil and D4.InstanceRouteDebug ~= nil then
            D4.InstanceRouteDebug:InsertPointBetween(sel.segInfo)
        end
    end)
    btn:SetScript("OnEnter", function(sel)
        sel:SetAlpha(1)
        if GameTooltip == nil or sel.segInfo == nil then return end
        local seg = sel.segInfo
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        GameTooltip:SetText(format("Insert between %s and %s", tostring(seg.stepA or "?"), tostring(seg.stepB or "?")), 0.4, 1, 0.6)
        GameTooltip:AddLine("Left-click: add waypoint here", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(sel)
        sel:SetAlpha(0.72)
        if GameTooltip ~= nil and GameTooltip:IsOwned(sel) then GameTooltip:Hide() end
    end)
    btn:Hide()
    return btn
end

local ROUTE_PROGRESS_MOVE_EPS = 0.004
local ROUTE_PROGRESS_SNAP_SQ = 0.065 * 0.065

local function PositionRouteArrow(wing1, wing2, art, px1, py1, px2, py2, ratio)
    if wing1 == nil or wing2 == nil then return end
    local dx, dy = px2 - px1, py2 - py1
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 22 then
        wing1:Hide()
        wing2:Hide()
        return
    end
    local ux, uy = dx / dist, dy / dist
    local pos = ratio or 0.56
    local mx, my = px1 + dx * pos, py1 + dy * pos
    local bx, by = mx - ux * 7, my - uy * 7
    local nx, ny = -uy * 4.5, ux * 4.5
    wing1:ClearAllPoints()
    wing1:SetStartPoint("TOPLEFT", art, mx, my)
    wing1:SetEndPoint("TOPLEFT", art, bx + nx, by + ny)
    wing1:Show()
    wing2:ClearAllPoints()
    wing2:SetStartPoint("TOPLEFT", art, mx, my)
    wing2:SetEndPoint("TOPLEFT", art, bx - nx, by - ny)
    wing2:Show()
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
        ["plusDots"] = {},
        ["activeSegs"] = {},
        ["activeCount"] = 0,
        ["isDebug"] = false,
    }
    function layer:Hide()
        for i = 1, #self.lines do self.lines[i]:Hide() end
        for i = 1, #self.dots do self.dots[i]:Hide() end
        for i = 1, #self.plusDots do self.plusDots[i]:Hide() end
        self.activeCount = 0
        self.art = nil
        self.project = nil
        self.lastU = nil
        self.lastV = nil
        self.trimmedIdx = nil
        self.frame:Hide()
    end

    local function SetSegVisible(rec, visible)
        if rec.hidden == (not visible) then return end
        rec.hidden = not visible
        if visible then
            rec.main:Show()
            if rec.wing1 ~= nil then
                if rec.hasArrow then
                    rec.wing1:Show()
                    rec.wing2:Show()
                else
                    rec.wing1:Hide()
                    rec.wing2:Hide()
                end
            end
        else
            rec.main:Hide()
            if rec.wing1 ~= nil then
                rec.wing1:Hide()
                rec.wing2:Hide()
            end
        end
    end

    local function RestoreSegGeometry(rec, art)
        if not rec.trimmed then return end
        rec.trimmed = false
        rec.main:SetStartPoint("TOPLEFT", art, rec.px1, rec.py1)
        if rec.wing1 ~= nil then PositionRouteArrow(rec.wing1, rec.wing2, art, rec.px1, rec.py1, rec.px2, rec.py2) end
    end

    function layer:RestoreAllActive()
        local art = self.art
        if art == nil then return end
        for i = 1, self.activeCount do
            local rec = self.activeSegs[i]
            RestoreSegGeometry(rec, art)
            SetSegVisible(rec, true)
        end
        self.trimmedIdx = nil
    end

    function layer:UpdatePlayerProgress(u, v, force)
        if self.isDebug or self.activeCount <= 0 or self.art == nil then return end
        if u == nil or v == nil then
            if self.lastU ~= nil then
                self.lastU = nil
                self.lastV = nil
                self:RestoreAllActive()
            end
            return
        end
        if not force and self.lastU ~= nil and math.abs(u - self.lastU) < ROUTE_PROGRESS_MOVE_EPS and math.abs(v - self.lastV) < ROUTE_PROGRESS_MOVE_EPS then return end
        self.lastU = u
        self.lastV = v

        local bestIdx, bestT, bestX, bestY, bestDistSq = nil, 0, u, v, ROUTE_PROGRESS_SNAP_SQ
        local segs = self.activeSegs
        local count = self.activeCount
        for i = 1, count do
            local rec = segs[i]
            local x1, y1, x2, y2 = rec.x1, rec.y1, rec.x2, rec.y2
            local dx, dy = x2 - x1, y2 - y1
            local lenSq = dx * dx + dy * dy
            local t = lenSq > 0 and ((u - x1) * dx + (v - y1) * dy) / lenSq or 0
            if t < 0 then
                t = 0
            elseif t > 1 then
                t = 1
            end
            local cx, cy = x1 + dx * t, y1 + dy * t
            local ex, ey = u - cx, v - cy
            local dSq = ex * ex + ey * ey
            if dSq <= bestDistSq then
                bestDistSq = dSq
                bestIdx = i
                bestT = t
                bestX = cx
                bestY = cy
            end
        end

        if bestIdx == nil then
            if self.trimmedIdx ~= nil then self:RestoreAllActive() end
            return
        end

        local art = self.art
        if self.trimmedIdx ~= nil and self.trimmedIdx ~= bestIdx and self.trimmedIdx <= count then
            RestoreSegGeometry(segs[self.trimmedIdx], art)
        end

        for i = 1, count do
            local rec = segs[i]
            if i < bestIdx then
                SetSegVisible(rec, false)
            elseif i > bestIdx then
                RestoreSegGeometry(rec, art)
                SetSegVisible(rec, true)
            elseif bestT >= 0.92 then
                SetSegVisible(rec, false)
            else
                SetSegVisible(rec, true)
                local sx, sy = bestX, bestY
                if self.project ~= nil then sx, sy = self.project(sx, sy) end
                if sx ~= nil and sy ~= nil then
                    local spx, spy = self.artW * sx, -self.artH * sy
                    rec.main:SetStartPoint("TOPLEFT", art, spx, spy)
                    rec.trimmed = true
                    if rec.wing1 ~= nil then PositionRouteArrow(rec.wing1, rec.wing2, art, spx, spy, rec.px2, rec.py2) end
                end
            end
        end
        self.trimmedIdx = bestIdx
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
        local savedU, savedV = self.lastU, self.lastV
        self.art = art
        self.artW = w
        self.artH = h
        self.project = project
        self.isDebug = state.isDebug == true
        self.trimmedIdx = nil
        self.frame:SetFrameLevel(baseLevel + 14)
        self.frame:Show()
        local lineCount = 0
        local segActiveCount = 0
        local plusCount = 0
        for _, seg in ipairs(state.segments or {}) do
            local x1, y1, x2, y2 = seg.x1, seg.y1, seg.x2, seg.y2
            if project ~= nil then
                x1, y1 = project(x1, y1)
                x2, y2 = project(x2, y2)
            end
            if x1 ~= nil and y1 ~= nil and x2 ~= nil and y2 ~= nil then
                local r, g, b, a, thick = 0.18, 0.88, 1.0, 0.92, 2.8
                if seg.status == "alliance" then
                    r, g, b, a, thick = 0.25, 0.62, 1.0, 0.95, 2.8
                elseif seg.status == "horde" then
                    r, g, b, a, thick = 1.0, 0.28, 0.28, 0.95, 2.8
                elseif seg.status == "done" then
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
                local showPlus = self.isDebug and seg.idxA ~= nil and seg.idxB ~= nil and dist >= 28
                local wing1, wing2 = nil, nil
                if dist >= 22 then
                    lineCount = lineCount + 1
                    wing1 = AcquireLine(lineCount, math.max(1.8, thick - 0.5), r, g, b, a)
                    lineCount = lineCount + 1
                    wing2 = AcquireLine(lineCount, math.max(1.8, thick - 0.5), r, g, b, a)
                    PositionRouteArrow(wing1, wing2, art, px1, py1, px2, py2, showPlus and 0.74 or 0.56)
                end
                if showPlus then
                    plusCount = plusCount + 1
                    local pBtn = self.plusDots[plusCount]
                    if pBtn == nil then
                        pBtn = CreateRoutePlusDot(self.parent)
                        self.plusDots[plusCount] = pBtn
                    end
                    pBtn.segInfo = seg
                    pBtn.ring:SetColorTexture(r, g, b, 1)
                    pBtn:SetFrameLevel(baseLevel + 240)
                    pBtn:ClearAllPoints()
                    pBtn:SetPoint("CENTER", art, "TOPLEFT", (px1 + px2) * 0.5, (py1 + py2) * 0.5)
                    pBtn:Show()
                end
                if seg.status == "active" and not self.isDebug then
                    segActiveCount = segActiveCount + 1
                    local rec = self.activeSegs[segActiveCount]
                    if rec == nil then
                        rec = {}
                        self.activeSegs[segActiveCount] = rec
                    end
                    rec.x1, rec.y1, rec.x2, rec.y2 = seg.x1, seg.y1, seg.x2, seg.y2
                    rec.px1, rec.py1, rec.px2, rec.py2 = px1, py1, px2, py2
                    rec.main = mainLine
                    rec.wing1 = wing1
                    rec.wing2 = wing2
                    rec.hasArrow = wing1 ~= nil
                    rec.hidden = false
                    rec.trimmed = false
                end
            end
        end
        self.activeCount = segActiveCount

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
                dot.routeArt = art
                dot.routeProjected = project ~= nil
                local label = info.stepLabel or tostring(info.index)
                local rr, rg, rb = 0.18, 0.88, 1.0
                if info.kind == "entrance" then
                    label = "E"
                    rr, rg, rb = 0.25, 0.95, 0.45
                elseif info.boss ~= nil then
                    label = "B" .. tostring(info.bossNum or 1)
                    if info.optional then
                        rr, rg, rb = 0.45, 0.78, 0.95
                    else
                        rr, rg, rb = 1.0, 0.82, 0.2
                    end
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
                if info.side == 1 then
                    rr, rg, rb = 0.25, 0.62, 1.0
                elseif info.side == 2 then
                    rr, rg, rb = 1.0, 0.28, 0.28
                end
                if info.selected then
                    rr, rg, rb = 1.0, 1.0, 1.0
                    dot:SetSize(20, 20)
                else
                    dot:SetSize(16, 16)
                end
                dot.ring:SetColorTexture(rr, rg, rb, 1)
                dot.text:SetText(label)
                dot:SetFrameLevel(baseLevel + (info.selected and 250 or 246))
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", art, "TOPLEFT", w * px, -h * py)
                dot:Show()
            end
        end

        for i = lineCount + 1, #self.lines do self.lines[i]:Hide() end
        for i = dotCount + 1, #self.dots do self.dots[i]:Hide() end
        for i = plusCount + 1, #self.plusDots do self.plusDots[i]:Hide() end
        if lineCount == 0 and dotCount == 0 then
            self.frame:Hide()
        elseif savedU ~= nil and savedV ~= nil and segActiveCount > 0 and not self.isDebug then
            self:UpdatePlayerProgress(savedU, savedV, true)
        end
    end
    return layer
end

local RouteDebug = {
    edits = {},
    dirty = {},
    drawing = false,
    drawSide = nil,
    selectedInst = nil,
    selectedRoute = nil,
    selectedPoint = nil,
    statusMsg = nil,
    host = nil,
}
D4.InstanceRouteDebug = RouteDebug

function RouteDebug:IsEditing()
    return self.host ~= nil and self.selectedRoute ~= nil and self.window ~= nil and self.window:IsShown()
end

function RouteDebug:IsEditingInstance(instanceID)
    return self:IsEditing() and instanceID ~= nil and self.selectedInst == instanceID
end

function RouteDebug:IsDrawing()
    return self.drawing == true and self.selectedRoute ~= nil and self.window ~= nil and self.window:IsShown()
end

function RouteDebug:CanHandleClick()
    if self.selectedRoute == nil or self.window == nil or not self.window:IsShown() then return false end
    if self.drawing == true then return true end
    return self.selectedPoint ~= nil and IsShiftKeyDown ~= nil and IsShiftKeyDown() == true
end

function RouteDebug:EnsureInstanceEdits(instanceID)
    if instanceID == nil then return nil end
    if self.edits[instanceID] == nil then
        local list = {}
        local hasFull = false
        for _, r in ipairs(D4.INSTANCEROUTES and D4.INSTANCEROUTES[instanceID] or {}) do
            local cloned = InstanceRoute:CloneRoute(r)
            if cloned ~= nil then
                if cloned.key == "full" then hasFull = true end
                tinsert(list, cloned)
            end
        end
        if not hasFull then tinsert(list, 1, {key = "full", name = "Full Run", points = {}}) end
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

function RouteDebug:Save(host)
    local h = host or self.host
    if h == nil or h.getSavedStore == nil then return end
    local store = h.getSavedStore()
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

local function DoesRoutePointMatchPin(pt, kind, arg, oldArt, oldX, oldY)
    if type(pt) ~= "table" or pt[1] ~= oldArt then return false end
    if math.abs((pt[2] or -1) - oldX) > 0.002 or math.abs((pt[3] or -1) - oldY) > 0.002 then return false end
    if kind == "boss" then return pt.boss ~= nil and pt.boss == arg end
    if kind == "entrance" then return pt.kind == "entrance" end
    if kind == "level" then return arg ~= nil and (pt.to == arg or pt.from == arg) end
    if kind == "item" or kind == "npc" or kind == "queststart" or kind == "questend" or kind == "objective" then
        return pt.kind == kind and (arg == nil or pt.id == arg)
    end
    if kind == "marker" then return pt.kind == "marker" end
    return false
end

local function RouteListMatchesPin(routes, kind, arg, oldArt, oldX, oldY)
    if type(routes) ~= "table" then return false end
    for _, route in ipairs(routes) do
        for _, pt in ipairs(route.points or {}) do
            if DoesRoutePointMatchPin(pt, kind, arg, oldArt, oldX, oldY) then return true end
        end
    end
    return false
end

function RouteDebug:SyncPinMove(kind, arg, oldArt, oldX, oldY, newArt, newX, newY, host)
    if oldArt == nil or oldX == nil or oldY == nil or newArt == nil or newX == nil or newY == nil then return false end
    if oldArt ~= newArt then return false end
    if math.abs(newX - oldX) <= 0.0005 and math.abs(newY - oldY) <= 0.0005 then return false end

    local candidateInsts = {}
    for instID in pairs(self.edits) do candidateInsts[instID] = true end
    for instID in pairs(D4.INSTANCEROUTES or {}) do candidateInsts[instID] = true end

    local changed = false
    for instID in pairs(candidateInsts) do
        local sourceRoutes = self.edits[instID] or (D4.INSTANCEROUTES and D4.INSTANCEROUTES[instID]) or nil
        if RouteListMatchesPin(sourceRoutes, kind, arg, oldArt, oldX, oldY) then
            local editRoutes = self:EnsureInstanceEdits(instID)
            for _, route in ipairs(editRoutes or {}) do
                for _, pt in ipairs(route.points or {}) do
                    if DoesRoutePointMatchPin(pt, kind, arg, oldArt, oldX, oldY) then
                        pt[2] = newX
                        pt[3] = newY
                        changed = true
                    end
                end
            end
            self.dirty[instID] = true
        end
    end

    if changed then
        self:Save(host)
        if self.window ~= nil and self.window:IsShown() then self:RefreshUI() end
    end
    return changed
end

function RouteDebug:ResetAll(host)
    wipe(self.edits)
    wipe(self.dirty)
    self.drawing = false
    self.drawSide = nil
    self.selectedRoute = nil
    self.selectedInst = nil
    self.selectedPoint = nil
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
    self.drawSide = nil
    self.selectedPoint = nil
    self.statusMsg = nil
    if self.window ~= nil then self.window:Hide() end
    if self.host ~= nil and self.host.onChanged ~= nil then self.host.onChanged() end
end

function RouteDebug:SetDrawSide(side)
    self.drawSide = (side == 1 or side == 2) and side or nil
    self.statusMsg = nil
    self:RefreshUI()
end

function RouteDebug:CycleSelectedPointSide()
    local route = self.selectedRoute
    if route == nil or self.selectedPoint == nil or route.points[self.selectedPoint] == nil then return end
    local pt = route.points[self.selectedPoint]
    if pt.side == nil then
        pt.side = 1
    elseif pt.side == 1 then
        pt.side = 2
    else
        pt.side = nil
    end
    self:Notify()
end

function RouteDebug:ToggleSelectedPointOptional()
    local route = self.selectedRoute
    if route == nil or self.selectedPoint == nil or route.points[self.selectedPoint] == nil then return end
    local pt = route.points[self.selectedPoint]
    if pt.boss == nil then return end
    local defaultOpt = InstanceRoute:IsBossOptional(pt.boss, nil)
    local curOpt = InstanceRoute:IsBossOptional(pt.boss, pt.optional)
    local nextOpt = not curOpt
    if nextOpt == defaultOpt then
        pt.optional = nil
    else
        pt.optional = nextOpt
    end
    self:Notify()
end

function RouteDebug:Notify()
    if self.selectedInst ~= nil then self.dirty[self.selectedInst] = true end
    self:Save()
    self:RefreshUI()
    if self.host ~= nil and self.host.onChanged ~= nil then self.host.onChanged() end
    if D4.DungeonTracker ~= nil and D4.DungeonTracker.Refresh ~= nil then D4.DungeonTracker:Refresh() end
end

function RouteDebug:MakeUniqueKey(list, name, ignoreRoute)
    local lower = strlower(strtrim(tostring(name or "")))
    local base = nil
    for k, info in pairs(ROUTE_LABELS) do
        local tr = D4.Trans ~= nil and D4:Trans(info[1]) or nil
        if lower == k or lower == strlower(info[2]) or (type(tr) == "string" and tr ~= "" and tr ~= info[1] and lower == strlower(tr)) then
            base = k
            break
        end
    end
    if base == nil then base = SlugifyRouteKey(name) end
    local used = {}
    for _, r in ipairs(list or {}) do
        if r ~= ignoreRoute and r.key ~= nil then used[r.key] = true end
    end
    if not used[base] then return base end
    local n = 2
    while used[base .. "_" .. tostring(n)] do n = n + 1 end
    return base .. "_" .. tostring(n)
end

function RouteDebug:PickDefaultNewName(existing)
    local usedKey = {}
    for _, r in ipairs(existing or {}) do usedKey[r.key] = true end
    if not usedKey["full"] then return "full", "Full Run" end
    local idx = #(existing or {}) + 1
    local name = "Route " .. tostring(idx)
    return self:MakeUniqueKey(existing, name), name
end

function RouteDebug:CreateNewRoute(instanceID)
    local list = self:EnsureInstanceEdits(instanceID)
    if list == nil then return nil end
    local key, name = self:PickDefaultNewName(list)
    local route = {key = key, name = name, points = {}}
    tinsert(list, route)
    self.selectedInst = instanceID
    self.selectedRoute = route
    self.selectedPoint = nil
    self.drawSide = nil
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
    self.selectedPoint = nil
    self.selectedRoute = list[1]
    self:Notify()
end

function RouteDebug:ClearSelectedRoute()
    if self.selectedRoute == nil then return end
    wipe(self.selectedRoute.points)
    self.selectedPoint = nil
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
    if self.selectedPoint ~= nil and self.selectedPoint > #route.points then self.selectedPoint = nil end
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
    if self.selectedPoint == index then
        self.selectedPoint = nil
    elseif self.selectedPoint ~= nil and self.selectedPoint > index then
        self.selectedPoint = self.selectedPoint - 1
    end
    self.statusMsg = nil
    self:Notify()
end

function RouteDebug:SelectPoint(index)
    local route = self.selectedRoute
    if route == nil or type(index) ~= "number" or index < 1 or index > #route.points then
        self.selectedPoint = nil
    elseif self.selectedPoint == index then
        self.selectedPoint = nil
    else
        self.selectedPoint = index
    end
    self.statusMsg = nil
    self:RefreshUI()
    if self.host ~= nil and self.host.onChanged ~= nil then self.host.onChanged() end
end

function RouteDebug:GetDotClickHandler()
    if self._dotClickHandler == nil then
        self._dotClickHandler = function(index, button)
            if button == "RightButton" then
                RouteDebug:RemovePoint(index)
            elseif button == "LeftButton" then
                RouteDebug:SelectPoint(index)
            end
        end
    end
    return self._dotClickHandler
end

function RouteDebug:InsertPoint(pt)
    local route = self.selectedRoute
    if route == nil or pt == nil then return end
    if pt.side == nil and (self.drawSide == 1 or self.drawSide == 2) then pt.side = self.drawSide end
    local idx = self.selectedPoint
    if idx ~= nil and idx >= 1 and idx <= #route.points then
        tinsert(route.points, idx + 1, pt)
        self.selectedPoint = idx + 1
    else
        tinsert(route.points, pt)
    end
end

function RouteDebug:DragMovePoint(index, u, v, commit)
    local route = self.selectedRoute
    if route == nil or type(index) ~= "number" or route.points[index] == nil then return end
    local pt = route.points[index]
    local rx, ry = Round3(u), Round3(v)
    local changed = pt[2] ~= rx or pt[3] ~= ry
    pt[2] = rx
    pt[3] = ry
    self.selectedPoint = index
    if commit then
        self.statusMsg = nil
        self:Notify()
    elseif changed and self.host ~= nil and self.host.onChanged ~= nil then
        self.host.onChanged()
    end
end

function RouteDebug:InsertPointBetween(seg)
    local route = self.selectedRoute
    if route == nil or type(seg) ~= "table" or seg.idxA == nil or seg.idxB == nil or seg.artID == nil then return nil end
    local side = seg.status == "alliance" and 1 or seg.status == "horde" and 2 or nil
    local insertPos = seg.aSide == side and (seg.idxA + 1) or seg.idxB
    if insertPos < 1 then insertPos = 1 end
    if insertPos > #route.points + 1 then insertPos = #route.points + 1 end
    local mx = Round3(((seg.x1 or 0) + (seg.x2 or 0)) * 0.5)
    local my = Round3(((seg.y1 or 0) + (seg.y2 or 0)) * 0.5)
    local pt = {seg.artID, mx, my}
    if side == 1 or side == 2 then pt.side = side end
    tinsert(route.points, insertPos, pt)
    self.selectedPoint = insertPos
    self.statusMsg = nil
    self:Notify()
    return insertPos
end

function RouteDebug:HandleCanvasClick(artID, u, v, button)
    if not self:CanHandleClick() or button ~= "LeftButton" or artID == nil then return false end
    local route = self.selectedRoute
    local shift = IsShiftKeyDown ~= nil and IsShiftKeyDown() == true
    if shift and self.selectedPoint ~= nil and route.points[self.selectedPoint] ~= nil then
        local pt = route.points[self.selectedPoint]
        pt[1] = artID
        pt[2] = Round3(u)
        pt[3] = Round3(v)
        self.statusMsg = nil
        self:Notify()
        return true
    end
    if not self:IsDrawing() then return false end
    if #route.points == 0 then
        self.statusMsg = "|cffffcc40Click an Entrance pin first to start!|r"
        self:RefreshUI()
        return true
    end
    self:InsertPoint({artID, Round3(u), Round3(v)})
    self.statusMsg = nil
    self:Notify()
    return true
end

function RouteDebug:HandlePinClick(kind, artID, x, y, arg, button, cursorU, cursorV, label)
    if not self:CanHandleClick() or button ~= "LeftButton" or artID == nil then return false end
    local route = self.selectedRoute
    local shift = IsShiftKeyDown ~= nil and IsShiftKeyDown() == true
    local function BuildPinPoint()
        if kind == "entrance" then return {artID, Round3(x), Round3(y), kind = "entrance"} end
        if kind == "boss" and arg ~= nil then return {artID, Round3(x), Round3(y), boss = arg} end
        if ROUTE_PIN_KINDS[kind] and x ~= nil and y ~= nil then
            local pt = {artID, Round3(x), Round3(y), kind = kind}
            if type(arg) == "number" and arg > 0 then pt.id = arg end
            if type(label) == "string" and label ~= "" then pt.label = label end
            return pt
        end
        local px, py = x or cursorU, y or cursorV
        if px ~= nil and py ~= nil then return {artID, Round3(px), Round3(py)} end
        return nil
    end

    if shift and self.selectedPoint ~= nil and route.points[self.selectedPoint] ~= nil then
        local pt = kind == "level" and arg ~= nil and {artID, Round3(x), Round3(y), to = arg} or BuildPinPoint()
        if pt ~= nil then
            local prevSide = route.points[self.selectedPoint].side
            if prevSide == 1 or prevSide == 2 then pt.side = prevSide end
            route.points[self.selectedPoint] = pt
            self.statusMsg = nil
            self:Notify()
            return true
        end
    end
    if not self:IsDrawing() then return false end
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

    if kind == "level" and arg ~= nil then
        local destArt = arg
        self:InsertPoint({artID, Round3(x), Round3(y), to = destArt})
        local rx, ry = D4:FindMatchingInstanceLevelPin(artID, destArt, x, y, label)
        if rx ~= nil and ry ~= nil then
            self:InsertPoint({destArt, Round3(rx), Round3(ry), from = artID})
        end
        self.statusMsg = nil
        if self.host ~= nil and self.host.switchFloor ~= nil then self.host.switchFloor(destArt) end
        self:Notify()
        return true
    end

    local pt = BuildPinPoint()
    if pt ~= nil then
        self:InsertPoint(pt)
        self.statusMsg = nil
        self:Notify()
    end
    return true
end

function RouteDebug:GetCursorHint(artID)
    if self.selectedRoute == nil or self.window == nil or not self.window:IsShown() then return nil end
    if self.selectedPoint ~= nil then
        if self.drawing then
            return format("\n|cff40ff70[ROUTE Pt #%d]|r Click: insert after | Shift+Click: move", self.selectedPoint)
        end
        return format("\n|cffffffff[ROUTE Pt #%d]|r Shift+Click map/pin: move", self.selectedPoint)
    end
    if not self:IsDrawing() then return nil end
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
            local bossesPart = ""
            if type(route.bosses) == "table" and #route.bosses > 0 and #(route.points or {}) == 0 then
                local bIds = {}
                for _, npcID in ipairs(route.bosses) do tinsert(bIds, tostring(npcID)) end
                bossesPart = format(", bosses = {%s}", table.concat(bIds, ", "))
            end
            tinsert(lines, format("        {key = \"%s\", name = \"%s\"%s, points = {", keyStr, nameStr, bossesPart))
            for _, pt in ipairs(route.points or {}) do
                local extra = ""
                local comment = ""
                if pt.kind == "entrance" then
                    extra = ", kind = \"entrance\""
                elseif pt.boss ~= nil then
                    extra = format(", boss = %d", pt.boss)
                    if pt.optional == true then
                        extra = extra .. ", optional = true"
                    elseif pt.optional == false then
                        extra = extra .. ", optional = false"
                    end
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
                if pt.side == 1 or pt.side == 2 then extra = extra .. format(", side = %d", pt.side) end
                tinsert(lines, format("            {%d, %.3f, %.3f%s},%s", pt[1], pt[2], pt[3], extra, comment))
            end
            tinsert(lines, "        }},")
        end
        tinsert(lines, "    },")
    end
    return lines
end

local function CreateRouteMenu(owner, items)
    local useCustom = (D4.ShouldUseCustomContextMenu ~= nil and D4:ShouldUseCustomContextMenu()) or (D4.IsGamepadUI ~= nil and D4:IsGamepadUI()) or (D4.IsForever ~= nil and D4:IsForever())
    if useCustom and D4.ShowCustomContextMenu ~= nil then
        local entries = {}
        for _, item in ipairs(items) do
            tinsert(entries, {
                ["text"] = item.text,
                ["radio"] = item.checked ~= nil,
                ["checked"] = item.checked,
                ["func"] = item.func,
            })
        end
        D4:ShowCustomContextMenu(owner, entries)
        return
    end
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
    win:SetSize(320, 294)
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
                    RouteDebug.selectedPoint = nil
                    RouteDebug.drawSide = nil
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

    win.nameLabel = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    win.nameLabel:SetSize(44, 18)
    win.nameLabel:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -55)
    win.nameLabel:SetJustifyH("LEFT")
    win.nameLabel:SetText("Name:")

    local function CommitRouteName(sel)
        local route = RouteDebug.selectedRoute
        if route == nil then return end
        local txt = strtrim(sel:GetText() or "")
        if txt == "" then
            RouteDebug:RefreshUI()
            return
        end
        if txt == route.name then return end
        local list = RouteDebug.selectedInst ~= nil and RouteDebug:EnsureInstanceEdits(RouteDebug.selectedInst) or nil
        route.name = txt
        route.key = RouteDebug:MakeUniqueKey(list, txt, route)
        InstanceRoute:SetSelectedKey(RouteDebug.selectedInst, route.key)
        RouteDebug:Notify()
    end

    win.nameBox = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    win.nameBox:SetSize(248, 18)
    win.nameBox:SetPoint("LEFT", win.nameLabel, "RIGHT", 6, 0)
    win.nameBox:SetAutoFocus(false)
    win.nameBox:SetScript("OnEnterPressed", function(sel)
        sel:ClearFocus()
        CommitRouteName(sel)
    end)
    win.nameBox:SetScript("OnEditFocusLost", function(sel)
        CommitRouteName(sel)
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

    win.sideBoth = MakeBtn("Both", 50, function() RouteDebug:SetDrawSide(nil) end)
    win.sideBoth:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -106)
    win.sideAlliance = MakeBtn("Alliance", 62, function() RouteDebug:SetDrawSide(1) end)
    win.sideAlliance:SetPoint("LEFT", win.sideBoth, "RIGHT", 5, 0)
    win.sideHorde = MakeBtn("Horde", 54, function() RouteDebug:SetDrawSide(2) end)
    win.sideHorde:SetPoint("LEFT", win.sideAlliance, "RIGHT", 5, 0)
    win.tagPtBtn = MakeBtn("Pt: Both", 60, function() RouteDebug:CycleSelectedPointSide() end)
    win.tagPtBtn:SetPoint("LEFT", win.sideHorde, "RIGHT", 5, 0)
    win.optPtBtn = MakeBtn("Opt", 54, function() RouteDebug:ToggleSelectedPointOptional() end)
    win.optPtBtn:SetPoint("LEFT", win.tagPtBtn, "RIGHT", 5, 0)

    win.status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    win.status:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -132)
    win.status:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -132)
    win.status:SetJustifyH("LEFT")
    win.status:SetWordWrap(true)

    win.stepsScroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    win.stepsScroll:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -160)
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
        if not win.nameBox:HasFocus() then win.nameBox:SetText(route.name or "") end
        if win.nameBox.SetEnabled ~= nil then win.nameBox:SetEnabled(true) end
        win.drawBtn:SetText(self.drawing and "|cff40ff70Finish Route|r" or "Draw Route")
        win.drawBtn:SetEnabled(true)
        win.undoBtn:SetEnabled(pts > 0)
        win.clearBtn:SetEnabled(pts > 0)
        win.delBtn:SetEnabled(true)
        win.sideBoth:SetText(self.drawSide == nil and "|cff40ff70[Both]|r" or "Both")
        win.sideAlliance:SetText(self.drawSide == 1 and "|cff4da6ff[Alliance]|r" or "|cff4da6ffAlliance|r")
        win.sideHorde:SetText(self.drawSide == 2 and "|cffff5050[Horde]|r" or "|cffff5050Horde|r")
        local selPtObj = self.selectedPoint ~= nil and route.points[self.selectedPoint] or nil
        win.tagPtBtn:SetEnabled(selPtObj ~= nil)
        win.tagPtBtn:SetText(selPtObj == nil and "Pt: -" or (selPtObj.side == 1 and "|cff4da6ffPt: A|r" or selPtObj.side == 2 and "|cffff5050Pt: H|r" or "Pt: Both"))
        local selIsBoss = selPtObj ~= nil and selPtObj.boss ~= nil
        local selOpt = selIsBoss and InstanceRoute:IsBossOptional(selPtObj.boss, selPtObj.optional)
        win.optPtBtn:SetEnabled(selIsBoss)
        win.optPtBtn:SetText(not selIsBoss and "Opt" or (selOpt and "|cff73c7f2[Opt]|r" or "Opt"))
        local stepLabels = InstanceRoute:ComputeStepLabels(route.points)
        local bossCount = 0
        local summary = {}
        local getBossName = self.host ~= nil and self.host.getBossName or nil
        local getLevelName = self.host ~= nil and self.host.getLevelName or nil
        for i, pt in ipairs(route.points or {}) do
            local sTag = stepLabels[i] or tostring(i)
            local sPrefix = pt.side == 1 and format("|cff4da6ff[%s A]|r ", sTag) or pt.side == 2 and format("|cffff5050[%s H]|r ", sTag) or ""
            if pt.kind == "entrance" then
                tinsert(summary, sPrefix .. "|cff40ff70Entrance|r")
            elseif pt.boss ~= nil then
                bossCount = bossCount + 1
                local bName = getBossName ~= nil and getBossName(pt.boss) or tostring(pt.boss)
                local optSuffix = InstanceRoute:IsBossOptional(pt.boss, pt.optional) and " |cff73c7f2(Optional)|r" or ""
                tinsert(summary, format("%s|cffffd100%d. %s|r%s", sPrefix, bossCount, bName, optSuffix))
            elseif pt.to ~= nil then
                local lName = getLevelName ~= nil and getLevelName(pt.to) or tostring(pt.to)
                tinsert(summary, format("%s|cffd870ff-> %s|r", sPrefix, lName))
            elseif pt.kind ~= nil and ROUTE_PIN_KINDS[pt.kind] then
                tinsert(summary, format("%s|cff80e5ff- %s|r", sPrefix, FormatRoutePinStopTitle(pt.kind, pt.id, pt.label)))
            end
        end
        if self.statusMsg ~= nil then
            win.status:SetText(self.statusMsg)
        elseif self.selectedPoint ~= nil then
            if self.drawing then
                win.status:SetText(format("|cffffffff[Pt #%d]|r Drag/Shift+Click: move | Click: insert", self.selectedPoint))
            else
                win.status:SetText(format("|cffffffff[Pt #%d]|r Drag/Shift+Click: move | +: insert | R-Click: del", self.selectedPoint))
            end
        elseif self.drawing and pts == 0 then
            win.status:SetText("|cff40ff70[DRAW]|r Click an Entrance pin to start the route")
        elseif self.drawing then
            win.status:SetText(format("|cff40ff70[DRAW]|r %d pts | %d bosses - Click map, Boss, Pin, or Floor", pts, bossCount))
        else
            win.status:SetText(format("%d pts | %d bosses - Drag dot: move | +: insert | R-Click: del", pts, bossCount))
        end
        win.stepsText:SetText(#summary > 0 and table.concat(summary, "\n") or "|cff888888No steps yet. Click an Entrance pin first.|r")
        win.stepsChild:SetHeight(math.max(10, win.stepsText:GetStringHeight() or 10))
    else
        win.routePick:SetText("No routes yet")
        if not win.nameBox:HasFocus() then win.nameBox:SetText("") end
        if win.nameBox.SetEnabled ~= nil then win.nameBox:SetEnabled(false) end
        win.drawBtn:SetText("Draw Route")
        win.drawBtn:SetEnabled(false)
        win.undoBtn:SetEnabled(false)
        win.clearBtn:SetEnabled(false)
        win.delBtn:SetEnabled(false)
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
    self.selectedPoint = nil
    self.drawSide = nil
    if addNew then
        if #list == 1 and list[1].key == "full" and #(list[1].points or {}) == 0 then
            self.selectedRoute = list[1]
            self.drawing = true
            self.statusMsg = nil
            InstanceRoute:SetSelectedKey(instID, list[1].key)
            self:RefreshUI()
            if host.onChanged ~= nil then host.onChanged() end
        else
            self:CreateNewRoute(instID)
        end
    else
        self.selectedRoute = InstanceRoute:GetActiveRoute(instID) or list[1]
        self.drawing = false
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
