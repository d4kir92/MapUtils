local _, MapUtils = ...
local Services = {
	pinsKey = "NPCSERVICEWORLDMAPPINS",
	minimapKey = "NPCSERVICEMINIMAPPINS",
	allClassesKey = "NPCSERVICEALLCLASSES",
	version = 0,
	worldCache = {},
	minimapCache = {},
	mapEntriesCache = {},
	primaryByMask = {},
	availableBits = nil,
	availableBits2 = nil,
	localNames = {},
	missingNames = {},
	byKey = {},
	byBit = {{}, {}},
	leaves = {},
}

MapUtils.NpcServices = Services
local function HasBit(mask, bitVal)
	if mask == nil or mask == 0 or bitVal == nil or bitVal == 0 then return false end
	if bit ~= nil and bit.band ~= nil then return bit.band(mask, bitVal) ~= 0 end

	return math.floor(mask / bitVal) % 2 == 1
end

local function BitAnd(a, b)
	if a == nil or b == nil or a == 0 or b == 0 then return 0 end
	if bit ~= nil and bit.band ~= nil then return bit.band(a, b) end
	local result, p = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then result = result + p end
		a = math.floor(a / 2)
		b = math.floor(b / 2)
		p = p * 2
	end

	return result
end

local function BitOr(a, b)
	if a == nil or a == 0 then return b or 0 end
	if b == nil or b == 0 then return a end
	if bit ~= nil and bit.bor ~= nil then return bit.bor(a, b) end
	local result, p = 0, 1
	while a > 0 or b > 0 do
		if a % 2 == 1 or b % 2 == 1 then result = result + p end
		a = math.floor(a / 2)
		b = math.floor(b / 2)
		p = p * 2
	end

	return result
end

Services.tree = {
	{
		id = "vendors",
		label = "LID_NPCSERVICES_VENDORS",
		file = "Interface\\GossipFrame\\VendorGossipIcon",
		children = {
			{
				id = "repair",
				key = "NPCSERVICE_REPAIR",
				bit = 4,
				priority = 13,
				default = true,
				label = "LID_NPCSERVICE_REPAIR",
				atlas = {"Repair"},
				file = "Interface\\Minimap\\Tracking\\Repair",
			},
			{
				id = "ammo",
				key = "NPCSERVICE_AMMO",
				bit = 2,
				priority = 18,
				default = false,
				label = "LID_NPCSERVICE_AMMO",
				atlas = {"Ammunition"},
				file = "Interface\\Icons\\INV_Ammo_Arrow_02",
				ringedIfFile = true,
				ringColor = {0.85, 0.72, 0.4},
			},
			{
				id = "tradegoods",
				key = "NPCSERVICE_TRADEGOODS",
				bit = 1,
				maskSlot = 2,
				priority = 21,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_TRADEGOODS",
				file = "Interface\\Icons\\INV_Crate_01",
				ringed = true,
				ringColor = {0.86, 0.68, 0.38},
			},
			{
				id = "reagents",
				key = "NPCSERVICE_REAGENTS",
				bit = 2,
				maskSlot = 2,
				priority = 15,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_REAGENTS",
				atlas = {"Reagents"},
				file = "Interface\\Minimap\\Tracking\\Reagents",
			},
			{
				id = "poisons",
				key = "NPCSERVICE_POISONS",
				bit = 4,
				maskSlot = 2,
				priority = 14,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_POISONS",
				atlas = {"Poisons"},
				file = "Interface\\Minimap\\Tracking\\Poisons",
			},
			{
				id = "bags",
				key = "NPCSERVICE_BAGS",
				bit = 8,
				maskSlot = 2,
				priority = 17,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_BAGS",
				file = "Interface\\Icons\\INV_Misc_Bag_08",
				ringed = true,
				ringColor = {0.78, 0.56, 0.34},
			},
			{
				id = "potions",
				key = "NPCSERVICE_POTIONS",
				bit = 16,
				maskSlot = 2,
				priority = 16,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_POTIONS",
				file = "Interface\\Icons\\INV_Potion_51",
				ringed = true,
				ringColor = {0.9, 0.32, 0.32},
			},
			{
				id = "food",
				key = "NPCSERVICE_FOOD",
				bit = 32,
				maskSlot = 2,
				priority = 19,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_FOOD",
				atlas = {"Food"},
				file = "Interface\\Minimap\\Tracking\\Food",
			},
			{
				id = "drinks",
				key = "NPCSERVICE_DRINKS",
				bit = 64,
				maskSlot = 2,
				priority = 20,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_DRINKS",
				file = "Interface\\Icons\\INV_Drink_07",
				ringed = true,
				ringColor = {0.35, 0.72, 1},
			},
			{
				id = "vendor",
				key = "NPCSERVICE_VENDOR",
				bit = 1,
				priority = 22,
				default = false,
				label = "LID_NPCSERVICE_VENDOR",
				file = "Interface\\GossipFrame\\VendorGossipIcon",
			},
		},
	},
	{
		id = "facilities",
		label = "LID_NPCSERVICES_FACILITIES",
		atlas = {"Innkeeper"},
		file = "Interface\\Minimap\\Tracking\\Innkeeper",
		children = {
			{
				id = "innkeeper",
				key = "NPCSERVICE_INNKEEPER",
				bit = 8,
				priority = 4,
				default = true,
				label = "LID_NPCSERVICE_INNKEEPER",
				atlas = {"Innkeeper"},
				file = "Interface\\Minimap\\Tracking\\Innkeeper",
			},
			{
				id = "banker",
				key = "NPCSERVICE_BANKER",
				bit = 16,
				priority = 2,
				default = true,
				label = "LID_NPCSERVICE_BANKER",
				atlas = {"Banker"},
				file = "Interface\\Minimap\\Tracking\\Banker",
			},
			{
				id = "mailbox",
				key = "NPCSERVICE_MAILBOX",
				bit = 32,
				priority = 3,
				default = true,
				label = "LID_NPCSERVICE_MAILBOX",
				atlas = {"Mailbox"},
				file = "Interface\\Minimap\\Tracking\\Mailbox",
			},
			{
				id = "auctioneer",
				key = "NPCSERVICE_AUCTIONEER",
				bit = 64,
				priority = 1,
				default = true,
				label = "LID_NPCSERVICE_AUCTIONEER",
				atlas = {"Auctioneer"},
				file = "Interface\\Minimap\\Tracking\\Auctioneer",
			},
			{
				id = "stable",
				key = "NPCSERVICE_STABLE",
				bit = 128,
				priority = 12,
				default = false,
				label = "LID_NPCSERVICE_STABLE",
				atlas = {"StableMaster"},
				file = "Interface\\Minimap\\Tracking\\StableMaster",
			},
			{
				id = "barber",
				key = "NPCSERVICE_BARBER",
				bit = 256,
				priority = 5,
				default = true,
				label = "LID_NPCSERVICE_BARBER",
				atlas = {"Barbershop-32x32", "Barber-Minimap-Icon"},
				file = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
				ringedIfFile = true,
				ringColor = {0.9, 0.78, 0.35},
			},
			{
				id = "transmog",
				key = "NPCSERVICE_TRANSMOG",
				bit = 512,
				priority = 6,
				default = true,
				label = "LID_NPCSERVICE_TRANSMOG",
				atlas = {"Transmogrify"},
				file = "Interface\\Icons\\INV_Chest_Cloth_17",
				ringedIfFile = true,
				ringColor = {0.75, 0.42, 1},
			},
		},
	},
	{
		id = "trainers",
		label = "LID_NPCSERVICES_TRAINERS",
		atlas = {"Class"},
		file = "Interface\\Minimap\\Tracking\\Class",
		children = {
			{
				id = "classtrainer",
				key = "NPCSERVICE_CLASSTRAINER",
				bit = 1024,
				priority = 9,
				default = true,
				label = "LID_NPCSERVICE_CLASSTRAINER",
				atlas = {"Class"},
				file = "Interface\\Minimap\\Tracking\\Class",
			},
			{
				id = "pettrainer",
				key = "NPCSERVICE_PETTRAINER",
				bit = 2048,
				priority = 10,
				default = false,
				label = "LID_NPCSERVICE_PETTRAINER",
				file = "Interface\\Icons\\Ability_Hunter_BeastCall",
				ringed = true,
				ringColor = {0.45, 0.85, 0.45},
			},
			{
				id = "riding",
				key = "NPCSERVICE_RIDING",
				bit = 4096,
				priority = 7,
				default = true,
				label = "LID_NPCSERVICE_RIDING",
				file = "Interface\\Icons\\Ability_Mount_RidingHorse",
				ringed = true,
				ringColor = {1, 0.82, 0.2},
			},
			{
				id = "weapon",
				key = "NPCSERVICE_WEAPON",
				bit = 8192,
				priority = 8,
				default = true,
				label = "LID_NPCSERVICE_WEAPON",
				file = "Interface\\Icons\\INV_Sword_04",
				ringed = true,
				ringColor = {0.82, 0.85, 0.92},
			},
			{
				id = "professions",
				label = "LID_NPCSERVICES_PROFESSIONS",
				atlas = {"Profession"},
				file = "Interface\\Minimap\\Tracking\\Profession",
				children = {
					{
						id = "alchemy",
						key = "NPCSERVICE_ALCHEMY",
						bit = 16384,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_ALCHEMY",
						file = "Interface\\Icons\\Trade_Alchemy",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "blacksmithing",
						key = "NPCSERVICE_BLACKSMITHING",
						bit = 32768,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_BLACKSMITHING",
						file = "Interface\\Icons\\Trade_BlackSmithing",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "enchanting",
						key = "NPCSERVICE_ENCHANTING",
						bit = 65536,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_ENCHANTING",
						file = "Interface\\Icons\\Trade_Engraving",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "engineering",
						key = "NPCSERVICE_ENGINEERING",
						bit = 131072,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_ENGINEERING",
						file = "Interface\\Icons\\Trade_Engineering",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "herbalism",
						key = "NPCSERVICE_HERBALISM",
						bit = 262144,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_HERBALISM",
						file = "Interface\\Icons\\Trade_Herbalism",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "leatherworking",
						key = "NPCSERVICE_LEATHERWORKING",
						bit = 524288,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_LEATHERWORKING",
						file = "Interface\\Icons\\Trade_LeatherWorking",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "mining",
						key = "NPCSERVICE_MINING",
						bit = 1048576,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_MINING",
						file = "Interface\\Icons\\Trade_Mining",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "skinning",
						key = "NPCSERVICE_SKINNING",
						bit = 2097152,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_SKINNING",
						file = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "tailoring",
						key = "NPCSERVICE_TAILORING",
						bit = 4194304,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_TAILORING",
						file = "Interface\\Icons\\Trade_Tailoring",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "cooking",
						key = "NPCSERVICE_COOKING",
						bit = 8388608,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_COOKING",
						file = "Interface\\Icons\\INV_Misc_Food_15",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "fishing",
						key = "NPCSERVICE_FISHING",
						bit = 16777216,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_FISHING",
						file = "Interface\\Icons\\Trade_Fishing",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "firstaid",
						key = "NPCSERVICE_FIRSTAID",
						bit = 33554432,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_FIRSTAID",
						file = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "jewelcrafting",
						key = "NPCSERVICE_JEWELCRAFTING",
						bit = 67108864,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_JEWELCRAFTING",
						file = "Interface\\Icons\\INV_Misc_Gem_01",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "inscription",
						key = "NPCSERVICE_INSCRIPTION",
						bit = 134217728,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_INSCRIPTION",
						file = "Interface\\Icons\\INV_Inscription_Tradeskill01",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
					{
						id = "archaeology",
						key = "NPCSERVICE_ARCHAEOLOGY",
						bit = 268435456,
						priority = 11,
						default = false,
						label = "LID_NPCSERVICE_ARCHAEOLOGY",
						file = "Interface\\Icons\\Trade_Archaeology",
						ringed = true,
						ringColor = {0.45, 0.82, 1},
					},
				},
			},
		},
	},
}

local function IndexTree(nodes)
	for _, node in ipairs(nodes) do
		if node.children ~= nil then
			IndexTree(node.children)
		elseif node.key ~= nil then
			node.maskSlot = node.maskSlot or 1
			Services.byKey[node.key] = node
			Services.byBit[node.maskSlot][node.bit] = node
			tinsert(Services.leaves, node)
		end
	end
end

IndexTree(Services.tree)
Services.byPriority = {}
for _, leaf in ipairs(Services.leaves) do
	tinsert(Services.byPriority, leaf)
end

table.sort(Services.byPriority, function(a, b)
	if a.priority ~= b.priority then return a.priority < b.priority end
	if a.maskSlot ~= b.maskSlot then return a.maskSlot < b.maskSlot end

	return a.bit < b.bit
end)

function Services.GetAvailableBits()
	if Services.availableBits ~= nil then return Services.availableBits, Services.availableBits2 end
	local bits1, bits2 = 0, 0
	local data = MapUtils.NPCSERVICES
	if type(data) == "table" then
		for _, rows in pairs(data) do
			for _, row in ipairs(rows) do
				bits1 = BitOr(bits1, row[6] or 0)
				local vm = row[8]
				if vm ~= nil and vm ~= 0 then bits2 = BitOr(bits2, vm) end
			end
		end
	end

	Services.availableBits = bits1
	Services.availableBits2 = bits2

	return bits1, bits2
end

function Services.IsNodeAvailable(node)
	if node == nil then return false end
	if node.bit ~= nil then
		local avail1, avail2 = Services.GetAvailableBits()

		return HasBit(node.maskSlot == 2 and avail2 or avail1, node.bit)
	end

	if node.children ~= nil then
		for _, child in ipairs(node.children) do
			if Services.IsNodeAvailable(child) then return true end
		end
	end

	return false
end

function Services.GetPlayerFaction()
	if UnitFactionGroup == nil then return nil end
	local faction = UnitFactionGroup("player")
	if issecretvalue ~= nil and issecretvalue(faction) then return nil end
	if faction == "Alliance" then return "A" end
	if faction == "Horde" then return "H" end

	return nil
end

function Services.GetPlayerClass()
	if UnitClass == nil then return nil end
	local _, classFile = UnitClass("player")
	if issecretvalue ~= nil and issecretvalue(classFile) then return nil end

	return classFile
end

function Services.ResolveIcon(node)
	if node == nil then return "Interface\\Icons\\INV_Misc_QuestionMark", false end
	if node.atlas ~= nil and MapUtils.FindAtlas ~= nil then
		local atlas = MapUtils:FindAtlas(node.atlas)
		if atlas ~= nil then return atlas, false end
	end

	local ringed = node.ringed == true or node.ringedIfFile == true

	return node.file or "Interface\\Icons\\INV_Misc_QuestionMark", ringed
end

function Services.GetOption(key, default)
	if type(MAUTTAB) ~= "table" or MAUTTAB[key] == nil then return default == true end

	return MAUTTAB[key] == true
end

function Services.GetActiveMask()
	local avail1, avail2 = Services.GetAvailableBits()
	local mask1, mask2 = 0, 0
	for _, leaf in ipairs(Services.leaves) do
		if leaf.maskSlot == 2 then
			if HasBit(avail2, leaf.bit) and Services.GetOption(leaf.key, leaf.default) then mask2 = BitOr(mask2, leaf.bit) end
		elseif HasBit(avail1, leaf.bit) and Services.GetOption(leaf.key, leaf.default) then
			mask1 = BitOr(mask1, leaf.bit)
		end
	end

	return mask1, mask2
end

function Services.GetGroupState(node)
	if node == nil then return "none" end
	if node.bit ~= nil then return Services.GetOption(node.key, node.default) and "all" or "none" end
	local total, on = 0, 0
	local function Walk(children)
		for _, child in ipairs(children or {}) do
			if child.children ~= nil then
				Walk(child.children)
			elseif Services.IsNodeAvailable(child) then
				total = total + 1
				if Services.GetOption(child.key, child.default) then on = on + 1 end
			end
		end
	end

	Walk(node.children)
	if total == 0 or on == 0 then return "none" end
	if on == total then return "all" end

	return "some"
end

function Services.SetGroupState(node, value)
	if node == nil then return end
	MAUTTAB = MAUTTAB or {}
	local target = value == true
	local function Walk(children)
		for _, child in ipairs(children or {}) do
			if child.children ~= nil then
				Walk(child.children)
			elseif Services.IsNodeAvailable(child) then
				MapUtils:SV(MAUTTAB, child.key, target)
				if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(child.key, target) end
			end
		end
	end

	if node.children ~= nil then
		Walk(node.children)
	elseif node.key ~= nil then
		MapUtils:SV(MAUTTAB, node.key, target)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(node.key, target) end
	end

	if target and not MapUtils:GetPinScopeSetting(Services.pinsKey, true, false) then MapUtils:SV(MAUTTAB, Services.pinsKey, true) end
	MapUtils:RefreshNpcServices()
end

function Services.GetCreatureName(npcID, fallback)
	if type(npcID) ~= "number" or npcID <= 0 then return fallback end
	local cached = Services.localNames[npcID]
	if cached ~= nil then return cached end
	if Services.missingNames[npcID] then return fallback end
	if IsInInstance ~= nil and IsInInstance() then return fallback end
	if C_TooltipInfo ~= nil and C_TooltipInfo.GetHyperlink ~= nil then
		local ok, data = pcall(C_TooltipInfo.GetHyperlink, "unit:Creature-0-0-0-0-" .. npcID .. "-0000000000")
		local line = ok and type(data) == "table" and data.lines and data.lines[1] or nil
		local text = line and line.leftText
		if type(text) == "string" and text ~= "" and (issecretvalue == nil or not issecretvalue(text)) and text ~= RETRIEVING_DATA and text ~= RETRIEVING_ITEM_INFO then
			Services.localNames[npcID] = text

			return text
		end
	end

	Services.missingNames[npcID] = true

	return fallback
end

function Services.FindPrimaryLeaf(matched1, matched2)
	local key = matched1 + matched2 * 536870912
	local cached = Services.primaryByMask[key]
	if cached ~= nil then return cached or nil end
	for _, leaf in ipairs(Services.byPriority) do
		if HasBit(leaf.maskSlot == 2 and matched2 or matched1, leaf.bit) then
			Services.primaryByMask[key] = leaf

			return leaf
		end
	end

	Services.primaryByMask[key] = false

	return nil
end

function Services.BuildRowEntry(mapID, row, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	local faction = row[5]
	if faction ~= nil and faction ~= playerFaction then return nil end
	local rowMask = row[6] or 0
	local rowVendorMask = row[8] or 0
	local matched1 = BitAnd(rowMask, activeMask1)
	local matched2 = BitAnd(rowVendorMask, activeMask2)
	if matched1 == 0 and matched2 == 0 then return nil end
	if HasBit(matched1, 1024) and not allClasses and playerClass ~= nil and row[7] ~= nil and row[7] ~= playerClass then matched1 = matched1 - 1024 end
	if matched1 == 0 and matched2 == 0 then return nil end
	local primary = Services.FindPrimaryLeaf(matched1, matched2)
	if primary == nil then return nil end
	local icon, ringed = Services.ResolveIcon(primary)
	local packed = row[4] or 0
	local x = math.floor(packed / 1000) / 1000
	local y = (packed % 1000) / 1000
	local npcID = row[1] or 0
	local isMailbox = npcID == 0 and HasBit(matched1, 32)
	local name = isMailbox and MapUtils:Trans("LID_NPCSERVICE_MAILBOX") or row[2] or MapUtils:Trans(primary.label)

	return {
		kind = "npcservice",
		npcID = npcID,
		isMailbox = isMailbox,
		name = name,
		subName = row[3],
		x = x,
		y = y,
		sourceMapID = mapID,
		pinMapID = mapID,
		faction = faction,
		mask = rowMask,
		vendorMask = rowVendorMask,
		matchedMask = matched1,
		matchedVendorMask = matched2,
		classFile = row[7],
		primary = primary,
		icon = icon,
		ringed = ringed,
		ringColor = ringed and primary.ringColor or nil,
		raw = row,
	}
end

function Services.BuildEntriesForMap(mapID, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	local data = MapUtils.NPCSERVICES
	if type(data) ~= "table" then return nil end
	if Services.mapEntriesData ~= data or Services.mapEntriesMask ~= activeMask1 or Services.mapEntriesMask2 ~= activeMask2 or Services.mapEntriesFaction ~= playerFaction or Services.mapEntriesClass ~= playerClass or Services.mapEntriesAllClasses ~= allClasses then
		wipe(Services.mapEntriesCache)
		Services.mapEntriesData = data
		Services.mapEntriesMask = activeMask1
		Services.mapEntriesMask2 = activeMask2
		Services.mapEntriesFaction = playerFaction
		Services.mapEntriesClass = playerClass
		Services.mapEntriesAllClasses = allClasses
	end

	local cached = Services.mapEntriesCache[mapID]
	if cached ~= nil then return cached or nil end
	local rows = data[mapID]
	if rows == nil or #rows == 0 then
		Services.mapEntriesCache[mapID] = false

		return nil
	end

	local list = nil
	for _, row in ipairs(rows) do
		local entry = Services.BuildRowEntry(mapID, row, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
		if entry ~= nil then
			list = list or {}
			tinsert(list, entry)
		end
	end

	Services.mapEntriesCache[mapID] = list or false

	return list
end

function Services.BuildMenuNodes(nodes)
	local out = {}
	for _, node in ipairs(nodes) do
		if Services.IsNodeAvailable(node) then
			if node.children ~= nil then
				local sub = Services.BuildMenuNodes(node.children)
				if #sub > 0 then
					local cur = node
					tinsert(out, {
						id = cur.id,
						label = cur.label,
						atlas = cur.atlas,
						file = cur.file,
						isGroup = true,
						getState = function() return Services.GetGroupState(cur) end,
						toggle = function()
							local state = Services.GetGroupState(cur)
							Services.SetGroupState(cur, state ~= "all")
						end,
						children = sub,
					})
				end
			else
				local leaf = node
				tinsert(out, {
					id = leaf.id,
					key = leaf.key,
					label = leaf.label,
					atlas = leaf.atlas,
					file = leaf.file,
					getChecked = function() return Services.GetOption(leaf.key, leaf.default) end,
					toggle = function() Services.SetGroupState(leaf, not Services.GetOption(leaf.key, leaf.default)) end,
				})
			end
		end
	end

	return out
end

function MapUtils:HasNpcServicesData()
	local bits1, bits2 = Services.GetAvailableBits()

	return bits1 ~= 0 or bits2 ~= 0
end

function MapUtils:GetNpcServiceTree()
	return Services.tree
end

function MapUtils:IsNpcServiceNodeAvailable(node)
	return Services.IsNodeAvailable(node)
end

function MapUtils:GetNpcServiceOption(key, default)
	return Services.GetOption(key, default)
end

function MapUtils:SetNpcServiceOption(key, value)
	local leaf = Services.byKey[key]
	if leaf ~= nil then
		Services.SetGroupState(leaf, value)

		return
	end

	MAUTTAB = MAUTTAB or {}
	MapUtils:SV(MAUTTAB, key, value == true)
	MapUtils:RefreshNpcServices()
end

function MapUtils:GetNpcServiceMenuNodes()
	return Services.BuildMenuNodes(Services.tree)
end

function MapUtils:ResetNpcServiceDefaults()
	MAUTTAB = MAUTTAB or {}
	for _, leaf in ipairs(Services.leaves) do
		MAUTTAB[leaf.key] = nil
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(leaf.key, leaf.default) end
	end

	MapUtils:RefreshNpcServices()
end

function MapUtils:NpcServicesPinsEnabled(minimap, mapID)
	if not MapUtils:HasNpcServicesData() then return false end
	if minimap then
		if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("NPCSERVICES") then return false end
		if MapUtils.ArePinsHidden ~= nil and MapUtils:ArePinsHidden() then return false end
		if not MapUtils:GetPinScopeSetting(Services.pinsKey, true, false) then return false end

		return MapUtils:GetConfig(Services.minimapKey, true) == true
	end

	return MapUtils:IsPinShownOnMap(Services.pinsKey, true, mapID)
end

function MapUtils:GetNpcServicesWorldState(mapID)
	if mapID == nil or not MapUtils:NpcServicesPinsEnabled(false, mapID) then return "" end
	local activeMask1, activeMask2 = Services.GetActiveMask()
	if activeMask1 == 0 and activeMask2 == 0 then return "" end
	local faction = Services.GetPlayerFaction() or ""
	local classFile = Services.GetPlayerClass() or ""
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) and "1" or "0"
	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailArtFull ~= nil and MapUtils:IsZoneDetailArtFull() and "1" or "0"

	return format("%d:%d:%s:%s:%s:%s:%d", activeMask1, activeMask2, faction, classFile, allClasses, oneMap, Services.version)
end

function MapUtils:GetNpcServicesMinimapState()
	if not MapUtils:NpcServicesPinsEnabled(true) then return "" end
	local activeMask1, activeMask2 = Services.GetActiveMask()
	if activeMask1 == 0 and activeMask2 == 0 then return "" end
	local faction = Services.GetPlayerFaction() or ""
	local classFile = Services.GetPlayerClass() or ""
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) and "1" or "0"

	return format("%d:%d:%s:%s:%s:%d", activeMask1, activeMask2, faction, classFile, allClasses, Services.version)
end

function Services.AppendProjectedSource(items, sourceID, space, hostLeft, hostTop, hostW, hostH, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	local entries = Services.BuildEntriesForMap(sourceID, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	if entries == nil then return end
	local left, right, top, bottom = C_Map.GetMapRectOnMap(sourceID, space)
	if left == nil or right <= left or bottom <= top then return end
	local w, h = right - left, bottom - top
	for _, entry in ipairs(entries) do
		local u = left + entry.x * w
		local v = top + entry.y * h
		tinsert(items, {
			entry = entry,
			mapID = sourceID,
			x = (u - hostLeft) / hostW,
			y = (v - hostTop) / hostH,
		})
	end
end

function MapUtils:GetNpcServiceWorldItems(mapID)
	local state = MapUtils:GetNpcServicesWorldState(mapID)
	if state == "" then return nil end
	local cacheKey = format("%d:%s", mapID, state)
	local cached = Services.worldCache[cacheKey]
	if cached ~= nil then return cached or nil end
	local activeMask1, activeMask2 = Services.GetActiveMask()
	local playerFaction = Services.GetPlayerFaction()
	local playerClass = Services.GetPlayerClass()
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) == true
	local items = {}
	local direct = Services.BuildEntriesForMap(mapID, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	if direct ~= nil then
		for _, entry in ipairs(direct) do
			tinsert(items, {entry = entry, mapID = mapID, x = entry.x, y = entry.y})
		end
	end

	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(mapID) == true and (MapUtils.IsZoneDetailArtFull == nil or MapUtils:IsZoneDetailArtFull())
	if oneMap and C_Map ~= nil and C_Map.GetMapRectOnMap ~= nil then
		local space = MapUtils:GetZoneDetailSpace()
		local hostLeft, hostRight, hostTop, hostBottom = 0, 1, 0, 1
		if mapID ~= space then hostLeft, hostRight, hostTop, hostBottom = C_Map.GetMapRectOnMap(mapID, space) end
		if hostLeft ~= nil and hostRight > hostLeft and hostBottom > hostTop then
			local hostW, hostH = hostRight - hostLeft, hostBottom - hostTop
			for _, sourceID in ipairs(MapUtils:GetZoneDetailSources() or {}) do
				if sourceID ~= mapID then Services.AppendProjectedSource(items, sourceID, space, hostLeft, hostTop, hostW, hostH, activeMask1, activeMask2, playerFaction, playerClass, allClasses) end
			end
		end
	end

	if #items == 0 then
		Services.worldCache[cacheKey] = false

		return nil
	end

	Services.worldCache[cacheKey] = items

	return items
end

function MapUtils:GetNpcServiceMinimapPins(mapID)
	if mapID == nil then return nil end
	local state = MapUtils:GetNpcServicesMinimapState()
	if state == "" then return nil end
	local cacheKey = format("%d:%s", mapID, state)
	local cached = Services.minimapCache[cacheKey]
	if cached ~= nil then return cached or nil end
	local activeMask1, activeMask2 = Services.GetActiveMask()
	local list = Services.BuildEntriesForMap(
		mapID,
		activeMask1,
		activeMask2,
		Services.GetPlayerFaction(),
		Services.GetPlayerClass(),
		MapUtils:GetConfig(Services.allClassesKey, false) == true
	)
	if list == nil or #list == 0 then
		Services.minimapCache[cacheKey] = false

		return nil
	end

	Services.minimapCache[cacheKey] = list

	return list
end

function MapUtils:AddNpcServiceTooltip(entry, mapID)
	local title = entry.isMailbox and MapUtils:Trans("LID_NPCSERVICE_MAILBOX") or Services.GetCreatureName(entry.npcID, entry.name)
	GameTooltip:AddLine(title or "", 1, 1, 1)
	if not entry.isMailbox then
		local roles = {}
		local vendorMask = entry.vendorMask or 0
		local hasSpecificVendor = vendorMask ~= 0 or HasBit(entry.mask, 2) or HasBit(entry.mask, 4)
		for _, leaf in ipairs(Services.byPriority) do
			local hasRole = HasBit(leaf.maskSlot == 2 and vendorMask or entry.mask, leaf.bit)
			if hasRole and not (hasSpecificVendor and leaf.maskSlot == 1 and leaf.bit == 1) then
				local label = MapUtils:Trans(leaf.label)
				if leaf.maskSlot == 1 and leaf.bit == 1024 and entry.classFile ~= nil and LOCALIZED_CLASS_NAMES_MALE ~= nil and LOCALIZED_CLASS_NAMES_MALE[entry.classFile] ~= nil then
					label = label .. " (" .. LOCALIZED_CLASS_NAMES_MALE[entry.classFile] .. ")"
				end
				tinsert(roles, label)
			end
		end

		if #roles > 0 then GameTooltip:AddLine(table.concat(roles, ", "), 1, 0.82, 0, true) end
		if entry.subName ~= nil and entry.subName ~= "" then GameTooltip:AddLine("<" .. entry.subName .. ">", 0.65, 0.65, 0.65) end
	end

	if entry.sourceMapID ~= nil and entry.sourceMapID ~= mapID and C_Map ~= nil and C_Map.GetMapInfo ~= nil then
		local info = C_Map.GetMapInfo(entry.sourceMapID)
		if info ~= nil and info.name ~= nil and info.name ~= "" then GameTooltip:AddLine(info.name, 0.6, 0.6, 0.6) end
	end
end

function MapUtils:RefreshNpcServices()
	Services.version = Services.version + 1
	wipe(Services.worldCache)
	wipe(Services.minimapCache)
	wipe(Services.mapEntriesCache)
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
end

MapUtils.ProfileTable("NpcServices", Services)
