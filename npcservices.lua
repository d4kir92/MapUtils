local _, MapUtils = ...
local Services = {
	pinsKey = "NPCSERVICEWORLDMAPPINS",
	minimapKey = "NPCSERVICEMINIMAPPINS",
	allClassesKey = "NPCSERVICEALLCLASSES",
	patrolPathKey = "NPCSERVICEPATROLPATH",
	patrolMoveKey = "NPCSERVICEPATROLMOVE",
	version = 0,
	worldCache = {},
	minimapCache = {},
	patrolCache = {},
	mapEntriesWorld = {entries = {}},
	mapEntriesMinimap = {entries = {}},
	primaryByMask = {},
	availableBits = nil,
	availableBits2 = nil,
	localNames = {},
	missingNames = {},
	byKey = {},
	byBit = {{}, {}},
	leaves = {},
	eventsCacheSeconds = 60,
	eventsCheckedAt = nil,
	activeEvents = nil,
	activeEventsSig = nil,
	lastCalendarActive = nil,
	lastCalendarDay = nil,
	calendarReady = false,
	calendarRequested = false,
}

Services.holidayOrder = {
	"winterveil",
	"lunar",
	"love",
	"noblegarden",
	"childrensweek",
	"midsummer",
	"brewfest",
	"harvest",
	"hallows",
	"dayofthedead",
	"pilgrims",
	"fireworks",
	"dmf_elwynn",
	"dmf_mulgore",
	"dmf_terokkar",
}

Services.holidays = {
	winterveil = {
		ids = {[141] = true},
		fixed = {{12, 15, 1, 2}},
		titles = {"Winter Veil", "Winterhauch"},
	},
	lunar = {
		ids = {[327] = true},
		titles = {"Lunar Festival", "Mondfest"},
		years = {
			[2025] = {1, 28, 2, 11},
			[2026] = {2, 16, 3, 2},
			[2027] = {2, 5, 2, 19},
			[2028] = {1, 25, 2, 8},
			[2029] = {2, 12, 2, 26},
			[2030] = {2, 2, 2, 16},
			[2031] = {1, 22, 2, 5},
			[2032] = {2, 10, 2, 24},
		},
	},
	love = {
		ids = {[335] = true, [423] = true},
		fixed = {{2, 7, 2, 21}},
		titles = {"Love is in the Air", "Liebe liegt in der Luft"},
	},
	noblegarden = {
		ids = {[181] = true},
		easter = true,
		titles = {"Noblegarden", "Nobelgarten"},
	},
	childrensweek = {
		ids = {[201] = true},
		fixed = {{4, 28, 5, 8}},
		titles = {"Children's Week", "Kinderwoche"},
	},
	midsummer = {
		ids = {[341] = true},
		fixed = {{6, 21, 7, 5}},
		titles = {"Midsummer", "Sonnenwendfest"},
	},
	brewfest = {
		ids = {[372] = true},
		fixed = {{9, 20, 10, 6}},
		titles = {"Brewfest", "Braufest"},
	},
	harvest = {
		ids = {[321] = true},
		titles = {"Harvest Festival", "Erntedankfest"},
		years = {
			[2025] = {9, 29, 10, 6},
			[2026] = {9, 18, 9, 25},
			[2027] = {9, 8, 9, 15},
			[2028] = {9, 26, 10, 3},
			[2029] = {9, 15, 9, 22},
			[2030] = {9, 5, 9, 12},
			[2031] = {9, 24, 10, 1},
			[2032] = {9, 12, 9, 19},
		},
	},
	hallows = {
		ids = {[324] = true},
		fixed = {{10, 18, 11, 1}},
		titles = {"Hallow's End", "Schlotternächte"},
	},
	dayofthedead = {
		ids = {[409] = true},
		fixed = {{11, 1, 11, 3}},
		titles = {"Day of the Dead", "Tag der Toten"},
	},
	pilgrims = {
		ids = {[404] = true},
		thanksgiving = true,
		titles = {"Pilgrim's Bounty", "Pilgerfreudenfest"},
	},
	fireworks = {
		ids = {[62] = true},
		fixed = {{12, 31, 1, 1}, {7, 4, 7, 4}},
		titles = {"Fireworks Spectacular", "Feuerwerk"},
	},
	dmf_elwynn = {
		ids = {[374] = true},
		dmfSite = "elwynn",
	},
	dmf_mulgore = {
		ids = {[375] = true},
		dmfSite = "mulgore",
	},
	dmf_terokkar = {
		ids = {[376] = true},
		dmfSite = "terokkar",
	},
}

Services.holidayByID = {}
for _, key in ipairs(Services.holidayOrder) do
	local holiday = Services.holidays[key]
	if holiday ~= nil and holiday.ids ~= nil then
		for id in pairs(holiday.ids) do
			Services.holidayByID[id] = key
		end
	end
end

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
			{
				id = "battlemaster",
				key = "NPCSERVICE_BATTLEMASTER",
				bit = 512,
				maskSlot = 2,
				priority = 11,
				default = false,
				added = "2026-12-30",
				label = "LID_NPCSERVICE_BATTLEMASTER",
				atlas = {"Battlemaster"},
				file = "Interface\\Minimap\\Tracking\\BattleMaster",
			},
			{
				id = "anvil",
				key = "NPCSERVICE_ANVIL",
				bit = 128,
				maskSlot = 2,
				priority = 23,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_ANVIL",
				file = "Interface\\Icons\\Trade_BlackSmithing",
				ringed = true,
				ringColor = {0.72, 0.78, 0.86},
			},
			{
				id = "forge",
				key = "NPCSERVICE_FORGE",
				bit = 256,
				maskSlot = 2,
				priority = 24,
				default = false,
				added = "2026-12-28",
				label = "LID_NPCSERVICE_FORGE",
				file = "Interface\\Icons\\Spell_Fire_Fire",
				ringed = true,
				ringColor = {1, 0.52, 0.16},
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
			node.minimapKey = node.key .. "_MINIMAP"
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

function Services.GetMinimapOption(key, default)
	if type(MAUTTAB) == "table" then
		local mmVal = MAUTTAB[key .. "_MINIMAP"]
		if mmVal ~= nil then return mmVal == true end
	end

	return Services.GetOption(key, default)
end

function Services.KeepMinimapState(key, default)
	MAUTTAB = MAUTTAB or {}
	local mmKey = key .. "_MINIMAP"
	if MAUTTAB[mmKey] == nil then MAUTTAB[mmKey] = Services.GetOption(key, default) end
end

function Services.GetActiveMask(minimap)
	local avail1, avail2 = Services.GetAvailableBits()
	local mask1, mask2 = 0, 0
	local getter = minimap and Services.GetMinimapOption or Services.GetOption
	for _, leaf in ipairs(Services.leaves) do
		if leaf.maskSlot == 2 then
			if HasBit(avail2, leaf.bit) and getter(leaf.key, leaf.default) then mask2 = BitOr(mask2, leaf.bit) end
		elseif HasBit(avail1, leaf.bit) and getter(leaf.key, leaf.default) then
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
				Services.KeepMinimapState(child.key, child.default)
				MapUtils:SV(MAUTTAB, child.key, target)
				if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(child.key, target) end
			end
		end
	end

	if node.children ~= nil then
		Walk(node.children)
	elseif node.key ~= nil then
		Services.KeepMinimapState(node.key, node.default)
		MapUtils:SV(MAUTTAB, node.key, target)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(node.key, target) end
	end

	if target then
		if MAUTTAB[Services.pinsKey .. "_ENABLED"] == false then
			MapUtils:SV(MAUTTAB, Services.pinsKey .. "_ENABLED", true)
			if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(Services.pinsKey .. "_ENABLED", true) end
		end

		if not MapUtils:GetPinScopeSetting(Services.pinsKey, true, false) then MapUtils:SV(MAUTTAB, Services.pinsKey, true) end
	end

	MapUtils:RefreshNpcServices()
end

function Services.SetNodeBoth(node, value)
	if node == nil then return end
	MAUTTAB = MAUTTAB or {}
	local target = value == true
	local function Walk(children)
		for _, child in ipairs(children or {}) do
			if child.children ~= nil then
				Walk(child.children)
			elseif Services.IsNodeAvailable(child) then
				MapUtils:SV(MAUTTAB, child.key, target)
				MapUtils:SV(MAUTTAB, child.minimapKey, target)
			end
		end
	end

	if node.children ~= nil then
		Walk(node.children)
	elseif node.key ~= nil then
		MapUtils:SV(MAUTTAB, node.key, target)
		MapUtils:SV(MAUTTAB, node.minimapKey or (node.key .. "_MINIMAP"), target)
	end

	if target then
		if MAUTTAB[Services.pinsKey .. "_ENABLED"] == false then
			MapUtils:SV(MAUTTAB, Services.pinsKey .. "_ENABLED", true)
			if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(Services.pinsKey .. "_ENABLED", true) end
		end

		if not MapUtils:GetPinScopeSetting(Services.pinsKey, true, false) then MapUtils:SV(MAUTTAB, Services.pinsKey, true) end
		if MapUtils:GetConfig(Services.minimapKey, true) ~= true then
			MapUtils:SV(MAUTTAB, Services.minimapKey, true)
			if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(Services.minimapKey, true) end
		end
	end

	MapUtils:RefreshNpcServices()
end

function Services.GetCreatureName(npcID, fallback)
	if type(npcID) ~= "number" or npcID <= 0 then return fallback end
	local cached = Services.localNames[npcID]
	if cached ~= nil then return cached end
	local retryAt = Services.missingNames[npcID]
	if retryAt ~= nil and GetTime() < retryAt then return fallback end
	if IsInInstance ~= nil and IsInInstance() then return fallback end
	if C_TooltipInfo ~= nil and C_TooltipInfo.GetHyperlink ~= nil then
		local ok, data = pcall(C_TooltipInfo.GetHyperlink, "unit:Creature-0-0-0-0-" .. npcID .. "-0000000000")
		if ok and type(data) == "table" and Services.CanRead(data) then
			local lines = data.lines
			if type(lines) == "table" and Services.CanRead(lines) then
				local line = lines[1]
				if type(line) == "table" and Services.CanRead(line) then
					local text = line.leftText
					if type(text) == "string" and (issecretvalue == nil or not issecretvalue(text)) and text ~= "" and text ~= RETRIEVING_DATA and text ~= RETRIEVING_ITEM_INFO then
						Services.localNames[npcID] = text
						Services.missingNames[npcID] = nil

						return text
					end
				end
			end
		end
	end

	Services.missingNames[npcID] = GetTime() + 5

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

function Services.CanRead(...)
	local isSecret = issecretvalue
	local canAccess = canaccessvalue
	local isSecretTable = issecrettable
	local canAccessTable = canaccesstable
	if isSecret == nil and isSecretTable == nil then return true end
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if value ~= nil then
			if type(value) == "table" and isSecretTable ~= nil then
				local ok, secret = pcall(isSecretTable, value)
				if not ok or secret == true then
					if canAccessTable == nil then return false end
					local okAccess, accessible = pcall(canAccessTable, value)
					if not okAccess or accessible ~= true then return false end
				end
			end

			if isSecret ~= nil then
				local ok, secret = pcall(isSecret, value)
				if not ok or secret == true then
					if canAccess == nil then return false end
					local okAccess, accessible = pcall(canAccess, value)
					if not okAccess or accessible ~= true then return false end
				end
			end
		end
	end

	return true
end

function Services.IsCalendarCVarDisabled(name)
	local ok, val
	if C_CVar ~= nil and C_CVar.GetCVarBool ~= nil then
		ok, val = pcall(C_CVar.GetCVarBool, name)
	elseif GetCVarBool ~= nil then
		ok, val = pcall(GetCVarBool, name)
	else
		return false
	end

	return ok and Services.CanRead(val) and val == false
end

function Services.EventDayKey(info)
	if type(info) ~= "table" or not Services.CanRead(info) then return nil end
	local rawYear, rawMonth, rawDay = info.year, info.month, info.monthDay
	if not Services.CanRead(rawYear, rawMonth, rawDay) then return nil end
	local year, month, day = tonumber(rawYear), tonumber(rawMonth), tonumber(rawDay)
	if year == nil or year <= 0 or month == nil or month <= 0 or day == nil or day <= 0 then return nil end

	return year * 10000 + month * 100 + day
end

function Services.EventTimeValue(info)
	if type(info) ~= "table" or not Services.CanRead(info) then return nil end
	local rawYear, rawMonth, rawDay, rawHour, rawMinute = info.year, info.month, info.monthDay, info.hour, info.minute
	if not Services.CanRead(rawYear, rawMonth, rawDay, rawHour, rawMinute) then return nil end
	local year, month, day = tonumber(rawYear), tonumber(rawMonth), tonumber(rawDay)
	if year == nil or year <= 0 or month == nil or month <= 0 or day == nil or day <= 0 then return nil end

	return ((year * 100 + month) * 100 + day) * 10000 + (tonumber(rawHour) or 0) * 100 + (tonumber(rawMinute) or 0)
end

function Services.GetEventNow()
	if C_DateAndTime ~= nil and C_DateAndTime.GetCurrentCalendarTime ~= nil then
		local ok, now = pcall(C_DateAndTime.GetCurrentCalendarTime)
		if ok and type(now) == "table" and Services.CanRead(now) and Services.CanRead(now.year, now.month, now.monthDay, now.hour, now.minute) and type(now.year) == "number" and type(now.month) == "number" and type(now.monthDay) == "number" then
			return {
				year = now.year,
				month = now.month,
				monthDay = now.monthDay,
				hour = tonumber(now.hour) or 0,
				minute = tonumber(now.minute) or 0,
			}
		end
	end

	if date ~= nil then
		local stamp = date("*t")
		if type(stamp) == "table" then
			return {
				year = stamp.year,
				month = stamp.month,
				monthDay = stamp.day,
				hour = stamp.hour or 0,
				minute = stamp.min or 0,
			}
		end
	end

	return nil
end

function Services.IsInMonthDayRange(month, day, startMonth, startDay, endMonth, endDay)
	local value = month * 100 + day
	local startValue = startMonth * 100 + startDay
	local endValue = endMonth * 100 + endDay
	if startValue <= endValue then return value >= startValue and value <= endValue end

	return value >= startValue or value <= endValue
end

function Services.IsInEasterWindow(now)
	if now == nil or time == nil then return false end
	local y = now.year
	local a = y % 19
	local b = math.floor(y / 100)
	local c = y % 100
	local d = math.floor(b / 4)
	local e = b % 4
	local f = math.floor((b + 8) / 25)
	local g = math.floor((b - f + 1) / 3)
	local h = (19 * a + b - d - g + 15) % 30
	local i = math.floor(c / 4)
	local k = c % 4
	local l = (32 + 2 * e + 2 * i - h - k) % 7
	local m = math.floor((a + 11 * h + 22 * l) / 451)
	local eMonth = math.floor((h + l - 7 * m + 114) / 31)
	local eDay = ((h + l - 7 * m + 114) % 31) + 1
	local easterNoon = time({year = y, month = eMonth, day = eDay, hour = 12, min = 0, sec = 0})
	local curNoon = time({year = y, month = now.month, day = now.monthDay, hour = 12, min = 0, sec = 0})
	if easterNoon == nil or curNoon == nil then return false end
	local deltaDays = math.floor((curNoon - easterNoon) / 86400 + 0.5)

	return deltaDays >= 1 and deltaDays <= 8
end

function Services.IsInThanksgivingWindow(now)
	if now == nil or (now.month ~= 11 and now.month ~= 12) or time == nil or date == nil then return false end
	local nov1Epoch = time({year = now.year, month = 11, day = 1, hour = 12, min = 0, sec = 0})
	if nov1Epoch == nil then return false end
	local nov1 = date("*t", nov1Epoch)
	if type(nov1) ~= "table" then return false end
	local firstThu = 1 + ((5 - nov1.wday + 7) % 7)
	local fourthThu = firstThu + 21
	local thuNoon = time({year = now.year, month = 11, day = fourthThu, hour = 12, min = 0, sec = 0})
	local curNoon = time({year = now.year, month = now.month, day = now.monthDay, hour = 12, min = 0, sec = 0})
	if thuNoon == nil or curNoon == nil then return false end
	local deltaDays = math.floor((curNoon - thuNoon) / 86400 + 0.5)

	return deltaDays >= -4 and deltaDays <= 3
end

function Services.IsHolidayFallbackActive(holiday, now)
	if holiday == nil then return false end
	if holiday.dmfSite ~= nil then
		if MapUtils.DarkmoonFaire ~= nil and MapUtils.DarkmoonFaire.GetStatus ~= nil then
			local status = MapUtils.DarkmoonFaire.GetStatus(holiday.dmfSite)
			if type(status) == "table" and status.state == "active" then return true end
		end

		return false
	end

	if now == nil then return false end
	if holiday.fixed ~= nil then
		for _, w in ipairs(holiday.fixed) do
			if Services.IsInMonthDayRange(now.month, now.monthDay, w[1], w[2], w[3], w[4]) then return true end
		end

		return false
	end

	if holiday.years ~= nil then
		local w = holiday.years[now.year]
		if w ~= nil then return Services.IsInMonthDayRange(now.month, now.monthDay, w[1], w[2], w[3], w[4]) end

		return false
	end

	if holiday.easter then return Services.IsInEasterWindow(now) end
	if holiday.thanksgiving then return Services.IsInThanksgivingWindow(now) end

	return false
end

function Services.MatchHolidayEvent(event)
	if type(event) ~= "table" or not Services.CanRead(event) then return nil end
	local rawID, rawTitle = event.eventID, event.title
	local eventID = Services.CanRead(rawID) and tonumber(rawID) or nil
	if eventID ~= nil then
		local byID = Services.holidayByID[eventID]
		if byID ~= nil then return byID end
	end

	local title = Services.CanRead(rawTitle) and type(rawTitle) == "string" and rawTitle or nil
	if title ~= nil then
		for _, key in ipairs(Services.holidayOrder) do
			local holiday = Services.holidays[key]
			if holiday ~= nil and holiday.titles ~= nil then
				for _, needle in ipairs(holiday.titles) do
					if string.find(title, needle, 1, true) ~= nil then return key end
				end
			end
		end
	end

	return nil
end

function Services.ReadCalendarHoliday(event, nowValue)
	if type(event) ~= "table" then return nil, nil end
	if not Services.CanRead(event) then return false, nil end
	local seqType, calType, evType = event.sequenceType, event.calendarType, event.eventType
	if not Services.CanRead(seqType, calType, evType) then return false, nil end
	if seqType == "INFO" then return true, nil end
	local isHoliday = calType == "HOLIDAY" or (Enum ~= nil and Enum.CalendarEventType ~= nil and evType == Enum.CalendarEventType.Holiday)
	if not isHoliday then return true, nil end
	if not Services.CanRead(event.eventID) and not Services.CanRead(event.title) then return false, nil end
	local key = Services.MatchHolidayEvent(event)
	if key == nil then return true, nil end
	local startValue = Services.EventTimeValue(event.startTime)
	local endValue = Services.EventTimeValue(event.endTime)
	if startValue ~= nil and endValue ~= nil and endValue < startValue then endValue = nil end
	if (startValue == nil or nowValue >= startValue) and (endValue == nil or nowValue <= endValue) then return true, key end

	return true, nil
end

function Services.ScanCalendarEvents(now)
	if Services.IsCalendarCVarDisabled("calendarShowHolidays") then return nil end
	if type(now) ~= "table" or not Services.CanRead(now) then return nil end
	local nowYear, nowMonth, nowDay = now.year, now.month, now.monthDay
	if not Services.CanRead(nowYear, nowMonth, nowDay) or nowYear == nil or nowMonth == nil or nowDay == nil then return nil end
	if C_Calendar == nil or C_Calendar.GetMonthInfo == nil or C_Calendar.GetNumDayEvents == nil or C_Calendar.GetDayEvent == nil then return nil end
	local okInfo, info = pcall(C_Calendar.GetMonthInfo, 0)
	if not okInfo or type(info) ~= "table" or not Services.CanRead(info) then return nil end
	local infoYear, infoMonth = info.year, info.month
	if not Services.CanRead(infoYear, infoMonth) or infoYear == nil or infoMonth == nil then return nil end
	local offset = (nowYear - infoYear) * 12 + (nowMonth - infoMonth)
	if offset < -1 or offset > 1 then return nil end
	local okCount, count = pcall(C_Calendar.GetNumDayEvents, offset, nowDay)
	if not okCount or not Services.CanRead(count) or type(count) ~= "number" then return nil end
	if count == 0 and not Services.calendarReady then return nil end

	local active = {}
	for _, key in ipairs(Services.holidayOrder) do
		active[key] = false
	end

	local nowValue = Services.EventTimeValue(now)
	if nowValue == nil then return nil end
	local sawSecret = false
	local readableCount = 0
	for idx = 1, count do
		local okEvent, event = pcall(C_Calendar.GetDayEvent, offset, nowDay, idx)
		if okEvent then
			local readable, key = Services.ReadCalendarHoliday(event, nowValue)
			if readable == false then
				sawSecret = true
			elseif readable == true then
				readableCount = readableCount + 1
				if key ~= nil then active[key] = true end
			end
		end
	end

	if sawSecret and readableCount == 0 then return nil end

	return active, sawSecret
end

function Services.BuildEventsSignature(active)
	local parts = {"m" .. tostring(active ~= nil and active.month or 0)}
	if active ~= nil then
		for _, key in ipairs(Services.holidayOrder) do
			if active[key] then tinsert(parts, key) end
		end
	end

	return table.concat(parts, ":")
end

function Services.EvaluateEvents()
	local now = Services.GetEventNow()
	local dayKey = Services.EventDayKey(now)
	local calActive, sawSecret = Services.ScanCalendarEvents(now)
	local active = {}
	local fromCalendar = false
	if calActive ~= nil then
		fromCalendar = true
		if not sawSecret and dayKey ~= nil then
			Services.lastCalendarActive = calActive
			Services.lastCalendarDay = dayKey
		end

		for _, key in ipairs(Services.holidayOrder) do
			active[key] = calActive[key] == true
		end
	elseif Services.lastCalendarActive ~= nil and dayKey ~= nil and Services.lastCalendarDay == dayKey then
		fromCalendar = true
		for _, key in ipairs(Services.holidayOrder) do
			active[key] = Services.lastCalendarActive[key] == true
		end
	else
		for _, key in ipairs(Services.holidayOrder) do
			active[key] = Services.IsHolidayFallbackActive(Services.holidays[key], now)
		end
	end

	if fromCalendar and not (active.dmf_elwynn or active.dmf_mulgore or active.dmf_terokkar) and Services.IsCalendarCVarDisabled("calendarShowDarkmoon") then
		for _, key in ipairs({"dmf_elwynn", "dmf_mulgore", "dmf_terokkar"}) do
			if Services.IsHolidayFallbackActive(Services.holidays[key], now) then active[key] = true end
		end
	end

	active.month = now ~= nil and now.month or 0

	return active, Services.BuildEventsSignature(active)
end

function Services.GetActiveEvents()
	local stamp = GetTime ~= nil and GetTime() or 0
	if Services.activeEvents == nil or Services.eventsCheckedAt == nil or stamp - Services.eventsCheckedAt >= Services.eventsCacheSeconds then
		local prevSig = Services.activeEventsSig
		Services.activeEvents, Services.activeEventsSig = Services.EvaluateEvents()
		Services.eventsCheckedAt = stamp
		if prevSig ~= nil and prevSig ~= Services.activeEventsSig then
			wipe(Services.worldCache)
			wipe(Services.minimapCache)
			wipe(Services.mapEntriesWorld.entries)
			wipe(Services.mapEntriesMinimap.entries)
		end
	end

	return Services.activeEvents, Services.activeEventsSig
end

function Services.GetEventsSignature()
	local _, sig = Services.GetActiveEvents()

	return sig or ""
end

function Services.IsEventActive(eventKey)
	if eventKey == nil then return true end
	local active = Services.GetActiveEvents()
	if type(eventKey) == "number" then return active.month == 0 or active.month == eventKey end
	if Services.holidays[eventKey] == nil then return true end

	return active[eventKey] == true
end

function Services.RequestCalendar()
	if Services.calendarRequested then return end
	if C_Calendar == nil or C_Calendar.OpenCalendar == nil then return end
	if CalendarFrame ~= nil and CalendarFrame.IsShown ~= nil then
		local ok, shown = pcall(CalendarFrame.IsShown, CalendarFrame)
		if not ok or not Services.CanRead(shown) or shown then return end
	end

	Services.calendarRequested = true
	pcall(C_Calendar.OpenCalendar)
end

function Services.RefreshEvents(calendarReady)
	if calendarReady then Services.calendarReady = true end
	local prevSig = Services.activeEventsSig
	Services.activeEvents, Services.activeEventsSig = Services.EvaluateEvents()
	Services.eventsCheckedAt = GetTime ~= nil and GetTime() or 0
	if prevSig ~= nil and prevSig ~= Services.activeEventsSig then MapUtils:RefreshNpcServices() end
end

function Services.BuildRowEntry(mapID, row, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	local eventKey = row[9]
	if eventKey ~= nil and not Services.IsEventActive(eventKey) then return nil end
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
	local isObject = npcID == 0
	local isMailbox = isObject and HasBit(matched1, 32)
	local name = isObject and MapUtils:Trans(primary.label) or row[2] or MapUtils:Trans(primary.label)

	return {
		kind = "npcservice",
		npcID = npcID,
		isObject = isObject,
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
		eventKey = eventKey,
		primary = primary,
		icon = icon,
		ringed = ringed,
		ringColor = ringed and primary.ringColor or nil,
		raw = row,
	}
end

function Services.BuildEntriesForMap(mapID, activeMask1, activeMask2, playerFaction, playerClass, allClasses, minimap)
	local data = MapUtils.NPCSERVICES
	if type(data) ~= "table" then return nil end
	local eventSig = Services.GetEventsSignature()
	local bucket = minimap and Services.mapEntriesMinimap or Services.mapEntriesWorld
	if bucket.data ~= data or bucket.mask ~= activeMask1 or bucket.mask2 ~= activeMask2 or bucket.faction ~= playerFaction or bucket.class ~= playerClass or bucket.allClasses ~= allClasses or bucket.eventSig ~= eventSig then
		wipe(bucket.entries)
		bucket.data = data
		bucket.mask = activeMask1
		bucket.mask2 = activeMask2
		bucket.faction = playerFaction
		bucket.class = playerClass
		bucket.allClasses = allClasses
		bucket.eventSig = eventSig
	end

	local cached = bucket.entries[mapID]
	if cached ~= nil then return cached or nil end
	local rows = data[mapID]
	if rows == nil or #rows == 0 then
		bucket.entries[mapID] = false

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

	bucket.entries[mapID] = list or false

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

function MapUtils:GetNpcServiceMinimapOption(key, default)
	return Services.GetMinimapOption(key, default)
end

function MapUtils:SetNpcServiceOption(key, value)
	local leaf = Services.byKey[key]
	if leaf ~= nil then
		Services.SetGroupState(leaf, value)

		return
	end

	MAUTTAB = MAUTTAB or {}
	Services.KeepMinimapState(key, false)
	MapUtils:SV(MAUTTAB, key, value == true)
	MapUtils:RefreshNpcServices()
end

function MapUtils:SetNpcServiceMinimapOption(key, value)
	MAUTTAB = MAUTTAB or {}
	local target = value == true
	local leaf = Services.byKey[key]
	local mmKey = leaf ~= nil and leaf.minimapKey or (key .. "_MINIMAP")
	MapUtils:SV(MAUTTAB, mmKey, target)
	if target and MapUtils:GetConfig(Services.minimapKey, true) ~= true then
		MapUtils:SV(MAUTTAB, Services.minimapKey, true)
		if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(Services.minimapKey, true) end
	end

	MapUtils:RefreshNpcServices()
end

function MapUtils:SetNpcServiceBothOptions(key, value)
	local leaf = Services.byKey[key]
	if leaf ~= nil then
		Services.SetNodeBoth(leaf, value)

		return
	end

	MAUTTAB = MAUTTAB or {}
	local target = value == true
	MapUtils:SV(MAUTTAB, key, target)
	MapUtils:SV(MAUTTAB, key .. "_MINIMAP", target)
	MapUtils:RefreshNpcServices()
end

function MapUtils:SetNpcServiceGroupBoth(node, value)
	Services.SetNodeBoth(node, value)
end

function MapUtils:SetAllNpcServices(value)
	Services.SetNodeBoth({children = Services.tree}, value)
end

function MapUtils:GetNpcServiceMenuNodes()
	return Services.BuildMenuNodes(Services.tree)
end

function MapUtils:ResetNpcServiceDefaults()
	MAUTTAB = MAUTTAB or {}
	for _, leaf in ipairs(Services.leaves) do
		MAUTTAB[leaf.key] = nil
		MAUTTAB[leaf.minimapKey] = nil
	end

	MapUtils:RefreshNpcServices()
	if MapUtils.SyncOptionCheckbox ~= nil then MapUtils:SyncOptionCheckbox(Services.pinsKey, MapUtils:GetPinScopeSetting(Services.pinsKey, true, false)) end
end

function MapUtils:NpcServicesPinsEnabled(minimap, mapID)
	if not MapUtils:HasNpcServicesData() then return false end
	if minimap then
		if MapUtils.IsModuleEnabled ~= nil and not MapUtils:IsModuleEnabled("NPCSERVICES") then return false end

		return MapUtils:GetConfig(Services.minimapKey, true) == true
	end

	return MapUtils:IsPinShownOnMap(Services.pinsKey, true, mapID)
end

function MapUtils:IsNpcServiceEventActive(eventKey)
	return Services.IsEventActive(eventKey)
end

function MapUtils:GetNpcServiceEventsSignature()
	return Services.GetEventsSignature()
end

function MapUtils:IsNpcServicePatrolPathEnabled()
	return MapUtils:GetConfig(Services.patrolPathKey, true) == true
end

function MapUtils:IsNpcServicePatrolMoveEnabled()
	return MapUtils:GetConfig(Services.patrolMoveKey, true) == true
end

function MapUtils:GetNpcServicePatrolPaths(mapID, npcID)
	if mapID == nil or npcID == nil or npcID <= 0 then return nil end
	local all = MapUtils.NPCSERVICEPATHS
	if type(all) ~= "table" then return nil end
	local mapPaths = all[mapID]
	if type(mapPaths) ~= "table" then return nil end
	local raw = mapPaths[npcID]
	if type(raw) ~= "table" or #raw == 0 then return nil end
	local cache = Services.patrolCache
	if cache.data ~= all then
		wipe(cache)
		cache.data = all
	end
	local mapCache = cache[mapID]
	if mapCache == nil then
		mapCache = {}
		cache[mapID] = mapCache
	end
	local decoded = mapCache[npcID]
	if decoded ~= nil then return decoded or nil end
	decoded = {}
	for _, poly in ipairs(raw) do
		local loopFlag = poly[1] == 1
		local packedPts = poly[2]
		if type(packedPts) == "table" and #packedPts >= 2 then
			local pts = {}
			for _, p in ipairs(packedPts) do
				tinsert(pts, {math.floor(p / 1000) / 1000, (p % 1000) / 1000})
			end
			local segs = {}
			local total = 0
			local n = #pts
			local count = loopFlag and n or (n - 1)
			for i = 1, count do
				local a = pts[i]
				local b = pts[(i % n) + 1]
				local dx, dy = b[1] - a[1], b[2] - a[2]
				local len = math.sqrt(dx * dx + dy * dy)
				segs[i] = len
				total = total + len
			end
			if total > 0 then
				tinsert(decoded, {
					loop = loopFlag,
					points = pts,
					segs = segs,
					total = total,
				})
			end
		end
	end
	mapCache[npcID] = #decoded > 0 and decoded or false

	return mapCache[npcID] or nil
end

function MapUtils:GetNpcServicesWorldState(mapID)
	if mapID == nil or not MapUtils:NpcServicesPinsEnabled(false, mapID) then return "" end
	local activeMask1, activeMask2 = Services.GetActiveMask(false)
	if activeMask1 == 0 and activeMask2 == 0 then return "" end
	local faction = Services.GetPlayerFaction() or ""
	local classFile = Services.GetPlayerClass() or ""
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) and "1" or "0"
	local patrolPath = MapUtils:IsNpcServicePatrolPathEnabled() and "1" or "0"
	local patrolMove = MapUtils:IsNpcServicePatrolMoveEnabled() and "1" or "0"
	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailArtFull ~= nil and MapUtils:IsZoneDetailArtFull()
	local space = oneMap and MapUtils.GetZoneDetailSpace ~= nil and (MapUtils:GetZoneDetailSpace(mapID) or 0) or 0
	local sources = oneMap and MapUtils.GetZoneDetailSources ~= nil and MapUtils:GetZoneDetailSources() or nil
	local sourceCount = type(sources) == "table" and #sources or 0
	local eventSig = Services.GetEventsSignature()

	return format("%d:%d:%s:%s:%s:%s:%s:%d:%d:%d:%s:%d", activeMask1, activeMask2, faction, classFile, allClasses, patrolPath, patrolMove, oneMap and 1 or 0, space, sourceCount, eventSig, Services.version)
end

function MapUtils:GetNpcServicesMinimapState()
	if not MapUtils:NpcServicesPinsEnabled(true) then return "" end
	local activeMask1, activeMask2 = Services.GetActiveMask(true)
	if activeMask1 == 0 and activeMask2 == 0 then return "" end
	local faction = Services.GetPlayerFaction() or ""
	local classFile = Services.GetPlayerClass() or ""
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) and "1" or "0"
	local eventSig = Services.GetEventsSignature()

	return format("%d:%d:%s:%s:%s:%s:%d", activeMask1, activeMask2, faction, classFile, allClasses, eventSig, Services.version)
end

function Services.AppendProjectedSource(items, sourceID, space, hostLeft, hostTop, hostW, hostH, activeMask1, activeMask2, playerFaction, playerClass, allClasses)
	local entries = Services.BuildEntriesForMap(sourceID, activeMask1, activeMask2, playerFaction, playerClass, allClasses, false)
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
	local activeMask1, activeMask2 = Services.GetActiveMask(false)
	local playerFaction = Services.GetPlayerFaction()
	local playerClass = Services.GetPlayerClass()
	local allClasses = MapUtils:GetConfig(Services.allClassesKey, false) == true
	local items = {}
	local direct = Services.BuildEntriesForMap(mapID, activeMask1, activeMask2, playerFaction, playerClass, allClasses, false)
	if direct ~= nil then
		for _, entry in ipairs(direct) do
			tinsert(items, {entry = entry, mapID = mapID, x = entry.x, y = entry.y})
		end
	end

	local oneMap = MapUtils.IsOneMap ~= nil and MapUtils:IsOneMap() and MapUtils.IsZoneDetailMap ~= nil and MapUtils:IsZoneDetailMap(mapID) == true and (MapUtils.IsZoneDetailArtFull == nil or MapUtils:IsZoneDetailArtFull())
	if oneMap and C_Map ~= nil and C_Map.GetMapRectOnMap ~= nil then
		local space = MapUtils:GetZoneDetailSpace(mapID)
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
	local activeMask1, activeMask2 = Services.GetActiveMask(true)
	local list = Services.BuildEntriesForMap(
		mapID,
		activeMask1,
		activeMask2,
		Services.GetPlayerFaction(),
		Services.GetPlayerClass(),
		MapUtils:GetConfig(Services.allClassesKey, false) == true,
		true
	)
	if list == nil or #list == 0 then
		Services.minimapCache[cacheKey] = false

		return nil
	end

	Services.minimapCache[cacheKey] = list

	return list
end

function MapUtils:AddNpcServiceTooltip(entry, mapID)
	local isObject = entry.isObject == true or entry.isMailbox == true
	local title = isObject and (entry.primary ~= nil and MapUtils:Trans(entry.primary.label) or entry.name) or Services.GetCreatureName(entry.npcID, entry.name)
	GameTooltip:AddLine(title or "", 1, 1, 1)
	local roles = {}
	local vendorMask = entry.vendorMask or 0
	if isObject then
		for _, leaf in ipairs(Services.byPriority) do
			if HasBit(leaf.maskSlot == 2 and vendorMask or entry.mask, leaf.bit) then tinsert(roles, MapUtils:Trans(leaf.label)) end
		end

		if #roles > 1 then GameTooltip:AddLine(table.concat(roles, ", "), 1, 0.82, 0, true) end
	else
		local hasSpecificVendor = BitAnd(vendorMask, 127) ~= 0 or HasBit(entry.mask, 2) or HasBit(entry.mask, 4)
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
	wipe(Services.mapEntriesWorld.entries)
	wipe(Services.mapEntriesMinimap.entries)
	if MapUtils.RefreshPins ~= nil then MapUtils:RefreshPins() end
	if MapUtils.RefreshPinToggleIcons ~= nil then MapUtils:RefreshPinToggleIcons() end
end

function Services.OnEvent(_, event)
	if not MapUtils:HasNpcServicesData() then return end
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
		Services.RequestCalendar()
		Services.RefreshEvents(false)
	elseif event == "CALENDAR_UPDATE_EVENT_LIST" then
		Services.RefreshEvents(true)
	end
end

Services.eventFrame = CreateFrame("Frame")
Services.eventFrame:RegisterEvent("PLAYER_LOGIN")
Services.eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(Services.eventFrame.RegisterEvent, Services.eventFrame, "CALENDAR_UPDATE_EVENT_LIST")
Services.eventFrame:SetScript("OnEvent", MapUtils.ProfileEvent("npcservices OnEvent", Services.OnEvent))
MapUtils.ProfileTable("NpcServices", Services)
