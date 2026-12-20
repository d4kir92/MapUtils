local _, Addon = ...
Addon.INSTANCEMAPPINS = {
    [2981] = {
        {"boss", 0.151, 0.869, 250074, minimap = {0.1950, 0.6026}},
        {"boss", 0.261, 0.934, 253861, minimap = {0.2713, 0.6314}},
        {"boss", 0.333, 0.703, 249787, minimap = {0.3219, 0.4920}},
        {"boss", 0.401, 0.503, 249790, minimap = {0.3740, 0.3679}},
        {"boss", 0.519, 0.272, 250070},
        {"boss", 0.586, 0.506, 250076},
        {"boss", 0.765, 0.503, 250081},
        {"boss", 0.909, 0.501, 257638, minimap = {0.7490, 0.3642}},
        {"entrance", 0.250, 0.498},
        {"level", 0.550, 0.295, 2981003},
    },
    [2981002] = {
        {"boss", 0.513, 0.535, 250079},
        {"level", 0.513, 0.862, 2981},
    },
    [2981003] = {
        {"boss", 0.410, 0.395, 250075},
        {"boss", 0.789, 0.760, 250077},
        {"level", 0.289, 0.425, 2981, true},
    },
    [2981004] = {
        {"boss", 0.579, 0.635, 250078},
        {"boss", 0.632, 0.640, 250082},
        {"level", 0.865, 0.655, 2981, true},
    },
    [3052] = {
        {"boss", 0.429, 0.294, 259866},
        {"boss", 0.598, 0.109, 259902},
        {"boss", 0.601, 0.497, 259867, minimap = {0.388, 0.510}},
        {"boss", 0.752, 0.478, 259907},
        {"boss", 0.763, 0.787, 259904},
        {"entrance", 0.326, 0.125, minimap = {0.137, 0.249}},
        {"entrance", 0.428, 0.631, minimap = {0.215, 0.706}},
        {"entrance", 0.679, 0.921, minimap = {0.424, 0.900}},
        {"level", 0.675, 0.480, 3052002},
    },
    [3052002] = {
        {"boss", 0.379, 0.270, 259911},
        {"boss", 0.398, 0.840, 259905},
        {"level", 0.158, 0.556, 3052, true},
        {"level", 0.705, 0.455, 3052003},
    },
    [3052003] = {
        {"boss", 0.491, 0.591, 259912},
        {"boss", 0.494, 0.215, 259913},
        {"level", 0.455, 0.935, 3052002, true},
    },
    [900003002] = {
        {"boss", 0.391, 0.716, 257016}, -- Katerina the Cleaner
        {"boss", 0.662, 0.715, 255702}, -- Blazeroar
        {"level", 0.248, 0.502, 900003, true},
        {"queststart", 0.675, 0.600, 96337},
    },
    [900003] = {
        {"boss", 0.245, 0.180, 256236}, -- The Questioner
        {"boss", 0.354, 0.711, 255997}, -- Tidemistress Ca'zass
        {"boss", 0.644, 0.337, 255391}, -- Overseer Wrex
        {"entrance", 0.354, 0.163},
        {"level", 0.250, 0.522, 900003002, true},
        {"marker", 0.670, 0.300, "Interface\\Icons\\INV_Misc_Key_03", hint = "Key for basement", tip = "Overseer's Keyring"},
        {"queststart", 0.050, 0.300, 95263},
        {"queststart", 0.125, 0.300, 95454},
        {"queststart", 0.200, 0.300, 96335},
        {"queststart", 0.350, 0.300, 96369},
    },
    [900004] = {
        {"boss", 0.424, 0.701, 247206}, -- Impaan the Imprisoner
        {"boss", 0.719, 0.854, 269104},
        {"boss", 0.702, 0.764, 247198},
        {"boss", 0.389, 0.649, 247412},
        {"entrance", 0.184, 0.741},
        {"level", 0.711, 0.328, 900004002},
        {"level", 0.493, 0.335, 900004002, true},
        {"level", 0.787, 0.513, 900004003},
    },
    [900004002] = {
        {"boss", 0.715, 0.269, 247195}, -- Withermaw
        {"boss", 0.650, 0.262, 250034},
        {"level", 0.792, 0.614, 900004, true},
        {"level", 0.579, 0.792, 900004, true},
    },
    [900004003] = {
        {"boss", 0.586, 0.351, 247231}, -- Unbound Spirit
        {"level", 0.321, 0.906, 900004, true},
        {"level", 0.313, 0.299, 900004004},
    },
    [900004004] = {
        {"boss", 0.448, 0.363, 247209}, -- Elder Shaman Bloodmane
        {"level", 0.850, 0.302, 900004003, true},
        {"level", 0.655, 0.675, 900004005},
        {"questend", 0.440, 0.430, 92066}, -- The Twin Bears
    },
    [900004005] = {
        {"boss", 0.559, 0.348, 247207}, -- Blackmaw Behemoth
        {"boss", 0.544, 0.550, 269111},
        {"level", 0.363, 0.765, 900004004, true},
        {"level", 0.652, 0.330, 900004006},
        {"queststart", 0.571, 0.724, 92067},
        {"questend", 0.480, 0.500, 92066}, -- The Twin Bears
    },
    [900004006] = {
        {"boss", 0.638, 0.587, 247234},
        {"level", 0.355, 0.310, 900004005, true},
    },
    [900001002] = {
        {"level", 0.300, 0.770, 900001, true},
        {"level", 0.680, 0.130, 900001, true},
        {"boss", 0.669, 0.553, 263886}, -- Primeval Elemental
    },
    [900005] = {
        {"boss", 0.084, 0.405, 253201}, -- Titanosaur
        {"boss", 0.139, 0.630, 261974}, -- Cinder
        {"boss", 0.511, 0.301, 272561}, -- Vitrix
        {"boss", 0.646, 0.387, 253218}, -- Izha'Rel / Tor'Rel
        {"boss", 0.846, 0.603, 262127}, -- Direhorn Matriarch
        {"boss", 0.629, 0.736, 261812}, -- Thunderhoof
        {"boss", 0.426, 0.703, 262081}, -- Bolt
        {"boss", 0.374, 0.625, 261813}, -- Venomridge
        {"boss", 0.108, 0.141, 262297}, -- Snowtalon
        {"boss", 0.734, 0.591, 261809}, -- Nanaya
        {"entrance", 0.239, 0.694},
    },
    [220005] = {
        {"marker", 0.400, 0.500, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "3", tip = "Southwest"},
        {"marker", 0.430, 0.300, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "5", tip = "Northwest"},
        {"marker", 0.491, 0.634, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "1", tip = "South"},
        {"marker", 0.555, 0.245, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "2", tip = "North"},
        {"marker", 0.622, 0.579, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "4", tip = "Southeast"},
        {"marker", 0.650, 0.380, "Interface\\AddOns\\AzerothCompendium\\media\\serpentstatue", label = "6", tip = "Northeast"},
    },
    [220004] = {
        {"boss", 0.609, 0.722, 8580}, -- Atal'alarion <Guardian of the Idol>
        {"questend", 0.610, 0.660, 3447}, -- Secret of the Circle
        {"questend", 0.500, 0.460, 3447}, -- Secret of the Circle
    },
    [220003] = {
        {"boss", 0.365, 0.532, 5715},
        {"boss", 0.431, 0.715, 5717},
        {"boss", 0.432, 0.354, 5712},
        {"boss", 0.571, 0.354, 5716},
        {"boss", 0.571, 0.721, 5714},
        {"boss", 0.645, 0.538, 5713},
    },
    [900001] = {
        {"boss", 0.211, 0.535, 260243}, -- Min'loth the Serpent
        {"boss", 0.349, 0.538, 260202}, -- Deathless Marrow
        {"boss", 0.516, 0.700, 258924}, -- Var'Taka
        {"boss", 0.528, 0.320, 260042, ["path"] = {{0.528, 0.320}, {0.548, 0.350}, {0.568, 0.350}}},
        {"boss", 0.700, 0.541, 258905}, -- Zul'Alai
        {"entrance", 0.845, 0.522},
        {"boss", 0.435, 0.530, 264177, ["path"] = {{0.435, 0.530}, {0.435, 0.430}, {0.575, 0.430}, {0.605, 0.500}, {0.605, 0.630}, {0.475, 0.630}, {0.435, 0.590}}, ["loop"] = true},
        {"boss", 0.544, 0.810, 264172}, -- Umbra
        {"level", 0.565, 0.580, 900001002},
        {"level", 0.580, 0.830, 900001002},
        {"item", 0.193, 0.541, 270311}, -- The Fourth Tablet of I'lalai
        {"item", 0.506, 0.683, 270309}, -- The Second Tablet of I'lalai
        {"item", 0.550, 0.383, 270310}, -- The Third Tablet of I'lalai
        {"item", 0.630, 0.630, 270308}, -- The First Tablet of I'lalai
    },
    [900002] = {
        {"entrance", 0.205, 0.807},
        {"boss", 0.330, 0.690, 258966}, -- Slavecrusher Grox
        {"boss", 0.407, 0.734, 258972}, -- Twilight Commander Zarmok
        {"boss", 0.380, 0.564, 258964}, -- Nar'gurk <The Corruptor>
        {"boss", 0.613, 0.440, 264773}, -- Bossman Toof
        {"boss", 0.641, 0.511, 259281}, -- War Handler Ashka
        {"boss", 0.689, 0.173, 258968}, -- Overlord Mugg
        {"boss", 0.513, 0.382, 262716}, -- Kroog
        {"item", 0.680, 0.484, 267137, hint = "Dropped by Tunk"}, -- Krol'dok Moulding
    },
    [3065] = { -- The Hall of Thanes
        {"entrance", 0.511, 0.948},
        {"boss", 0.509, 0.666, 261306}, -- Faldrim Anvilmar
        {"boss", 0.717, 0.465, 261316}, -- Magmatus
        {"boss", 0.509, 0.516, 261311}, -- Plunder
        {"boss", 0.510, 0.167, 261319}, -- Durgen Dirgehammer
        {"queststart", 0.428, 0.640, 96395},
    },
    [2999] = { -- Ruins of Lordaeron
        {"entrance", 0.612, 0.216},
        {"boss", 0.704, 0.499, 250483, ["path"] = {{0.704, 0.499}, {0.704, 0.309}}}, -- Witherfang
        {"boss", 0.606, 0.696, 250660}, -- The Baron
        {"boss", 0.382, 0.670, 256035, hint = "Click the fireplace to activate; waves of enemies spawn before the boss"},
        {"boss", 0.406, 0.534, 250631}, -- The Abandoned
        {"boss", 0.404, 0.425, 256097, ["path"] = {{0.404, 0.425}, {0.404, 0.285}, {0.374, 0.235}}}, -- Bjork
        {"boss", 0.463, 0.623, 250657}, -- Rath'mael
        {"boss", 0.344, 0.579, 255699, ["path"] = {{0.344, 0.579}, {0.344, 0.409}}}, -- Lordaeron Captain
        {"item", 0.347, 0.207, 275521}, -- Crest of Lordaeron
        {"item", 0.370, 0.493, 275521}, -- Crest of Lordaeron
        {"item", 0.433, 0.290, 275521}, -- Crest of Lordaeron
        {"item", 0.566, 0.596, 275521}, -- Crest of Lordaeron
        {"item", 0.591, 0.680, 280438}, -- Abominable Head
        {"item", 0.664, 0.495, 275521}, -- Crest of Lordaeron
    },
    [2998] = { -- Excavation Site: Wetlands
        {"entrance", 0.889, 0.258},
        {"boss", 0.550, 0.360, 260322}, -- Saltspine
        {"boss", 0.325, 0.700, 260326}, -- Relic Guardian
        {"boss", 0.285, 0.450, 260325, ["path"] = {{0.285, 0.450}, {0.315, 0.530}, {0.335, 0.490}, {0.365, 0.480}, {0.415, 0.490}}}, -- Shadetooth
        {"npc", 0.050, 0.300, 262465},
        {"npc", 0.125, 0.300, 262681},
    },
    [2959] = { -- City of Dalaran
        {"level", 0.616, 0.542, 2959002},
        {"level", 0.513, 0.684, 2959002},
        {"level", 0.531, 0.365, 2959002},
        {"boss", 0.524, 0.840, 245999}, -- Arcane Anomaly
        {"boss", 0.565, 0.230, 246020}, -- Shade of the Archmage
        {"boss", 0.517, 0.551, 246003}, -- Fel Ancient
        {"boss", 0.613, 0.424, 246017}, -- Unstable Sentinel
        {"boss", 0.668, 0.516, 246016, ["path"] = {{0.668, 0.516}, {0.658, 0.506}, {0.658, 0.486}, {0.672, 0.483}, {0.682, 0.493}, {0.690, 0.508}}}, -- Arcanic Enigma
        {"boss", 0.418, 0.729, 246008}, -- Mana Devourer
        {"npc", 0.050, 0.300, 252085},
    },
    [2959002] = { -- City of Dalaran - Dalaran Sewers
        {"entrance", 0.184, 0.840},
        {"level", 0.765, 0.570, 2959, true},
        {"boss", 0.545, 0.510, 247126}, -- Atrexis the Grave Knight
        {"boss", 0.680, 0.180, 247032}, -- Lyn the Ignored
        {"queststart", 0.377, 0.600, 96987}, -- Opportunistic Education
    },
    [213] = { -- Ragefire Chasm
        {"entrance", 0.611, 0.072},
        {"boss", 0.557, 0.380, 11517},
        {"boss", 0.406, 0.574, 11520},
        {"boss", 0.338, 0.840, 11518},
        {"boss", 0.422, 0.857, 11519},
        {"npc", 0.578, 0.378, 11834},
    },
    [291] = { -- The Deadmines
        {"entrance", 0.297, 0.133},
        {"level", 0.655, 0.667, 292},
        {"boss", 0.374, 0.610, 644},
        {"boss", 0.523, 0.510, 3586},
        {"boss", 0.493, 0.862, 642},
        {"boss", 0.607, 0.572, 1763},
        {"boss", 0.365, 0.612, 47162}, -- Glubtok
        {"boss", 0.502, 0.868, 47296}, -- Helix Gearbreaker
    },
    [292] = { -- The Deadmines - Ironclad Cove
        {"level", 0.123, 0.883, 291, true},
        {"boss", 0.531, 0.175, 646},
        {"boss", 0.604, 0.375, 647},
        {"boss", 0.604, 0.448, 639},
        {"boss", 0.668, 0.398, 645},
        {"boss", 0.125, 0.759, 43778}, -- Foe Reaper 5000
        {"boss", 0.605, 0.388, 47626}, -- Admiral Ripsnarl
        {"boss", 0.605, 0.455, 47739}, -- "Captain" Cookie
        {"boss", 0.655, 0.403, 49429}, -- Vanessa VanCleef
    },
    [279] = { -- Wailing Caverns
        {"entrance", 0.463, 0.590},
        {"boss", 0.400, 0.271, 3671},
        {"boss", 0.300, 0.300, 3671}, -- Lady Anacondra
        {"boss", 0.310, 0.430, 3671}, -- Lady Anacondra
        {"boss", 0.460, 0.440, 3671}, -- Lady Anacondra
        {"boss", 0.156, 0.585, 3669},
        {"boss", 0.298, 0.366, 3653, ["path"] = {{0.298, 0.366}, {0.338, 0.356}, {0.418, 0.356}, {0.468, 0.386}, {0.510, 0.415}}}, -- Kresh
        {"boss", 0.856, 0.299, 3670},
        {"boss", 0.924, 0.782, 3674},
        {"boss", 0.613, 0.537, 3673},
        {"boss", 0.555, 0.475, 5775},
        {"boss", 0.642, 0.410, 5912},
        {"boss", 0.338, 0.133, 3654},
        {"boss", 0.300, 0.300, 3671},
        {"boss", 0.310, 0.430, 3671},
        {"boss", 0.460, 0.440, 3671},
    },
    [310] = { -- Shadowfang Keep 1
        {"entrance", 0.705, 0.606},
        {"level", 0.367, 0.392, 311},
        {"level", 0.148, 0.866, 311},
        {"level", 0.355, 0.666, 316, true},
        {"boss", 0.650, 0.715, 3914}, -- Rethilgore
        {"boss", 0.278, 0.601, 4278}, -- Commander Springvale
        {"npc", 0.576, 0.573, 4444},
        {"boss", 0.665, 0.732, 46962}, -- Baron Ashbury
    },
    [311] = { -- Shadowfang Keep 2
        {"level", 0.593, 0.121, 310, true},
        {"level", 0.273, 0.881, 310, true},
        {"boss", 0.301, 0.762, 3887}, -- Baron Silverlaine
        {"boss", 0.472, 0.277, 3886}, -- Razorclaw the Butcher
    },
    [312] = { -- Shadowfang Keep 3
        {"level", 0.516, 0.904, 313, true, pair = "E"},
        {"level", 0.533, 0.600, 316, pair = "D"},
    },
    [313] = { -- Shadowfang Keep 4
        {"level", 0.442, 0.749, 314, true},
        {"level", 0.526, 0.872, 312, pair = "E"},
        {"boss", 0.544, 0.537, 4274}, -- Fenrus the Devourer
        {"questend", 0.624, 0.436, 1013}, -- The Book of Ur
        {"boss", 0.545, 0.537, 46963}, -- Lord Walden
    },
    [315] = { -- Shadowfang Keep 6
        {"level", 0.420, 0.842, 314},
        {"boss", 0.553, 0.627, 3927}, -- Wolf Master Nandos
        {"boss", 0.639, 0.200, 4275},
        {"boss", 0.685, 0.335, 46964}, -- Lord Godfrey
    },
    [316] = { -- Shadowfang Keep 7
        {"level", 0.239, 0.745, 310},
        {"level", 0.436, 0.331, 312, true, pair = "D"},
        {"boss", 0.595, 0.820, 4279}, -- Odo the Blindwatcher
        {"boss", 0.690, 0.770, 3872}, -- Deathsworn Captain
    },
    [225] = { -- The Stockade
        {"entrance", 0.500, 0.815},
        {"boss", 0.440, 0.446, 1696},
        {"boss", 0.691, 0.300, 1666},
        {"boss", 0.780, 0.454, 1717},
        {"boss", 0.845, 0.502, 1716}, -- Bazil Thredd
        {"boss", 0.173, 0.390, 1663}, -- Dextren Ward
        {"boss", 0.607, 0.472, 1720}, -- Bruegal Ironknuckle
    },
    [221] = { -- Blackfathom Deeps 1
        {"entrance", 0.453, 0.108},
        {"level", 0.621, 0.741, 222},
        {"boss", 0.328, 0.602, 4887}, -- Ghamoo-ra
        {"boss", 0.111, 0.400, 4831}, -- Lady Sarevess
        {"boss", 0.542, 0.568, 6243}, -- Gelihast
        {"boss", 0.615, 0.630, 12902},
        {"boss", 0.670, 0.660, 12902},
        {"npc", 0.210, 0.730, 4787},
    },
    [222] = { -- Blackfathom Deeps 2
        {"level", 0.477, 0.707, 223},
        {"level", 0.350, 0.290, 221},
        {"boss", 0.519, 0.816, 4832},
        {"boss", 0.856, 0.866, 4829},
        {"boss", 0.334, 0.695, 12902},
        {"boss", 0.390, 0.220, 12902},
        {"boss", 0.440, 0.240, 12902},
        {"boss", 0.437, 0.740, 12876},
        {"questend", 0.414, 0.753, 6921, hint = "Is underwater"}, -- Amongst the Ruins
    },
    [223] = { -- Blackfathom Deeps 3
        {"level", 0.300, 0.612, 222, true},
        {"boss", 0.606, 0.312, 4830},
    },
    [226] = { -- Gnomeregan - The Hall of Gears
        {"entrance", 0.644, 0.275},
        {"level", 0.345, 0.640, 227},
        {"level", 0.470, 0.870, 227},
        {"level", 0.551, 0.440, 227},
        {"boss", 0.770, 0.670, 7361},
    },
    [302] = { -- Scarlet Monastery - Graveyard
        {"entrance", 0.840, 0.830},
        {"boss", 0.721, 0.593, 3983},
        {"boss", 0.250, 0.560, 4543},
        {"boss", 0.325, 0.660, 6490},
        {"boss", 0.400, 0.460, 6488},
        {"boss", 0.400, 0.660, 6489},
        {"npc", 0.722, 0.570, 3981},
    },
    [303] = { -- Scarlet Monastery - Library
        {"entrance", 0.130, 0.248},
        {"boss", 0.300, 0.850, 3974},
        {"boss", 0.835, 0.740, 6487},
        {"item", 0.455, 0.317, 5861},
        {"item", 0.820, 0.150, 5535},
        {"item", 0.836, 0.810, 7146},
    },
    [304] = { -- Scarlet Monastery - Armory
        {"entrance", 0.610, 0.955},
        {"boss", 0.785, 0.103, 3975},
    },
    [305] = { -- Scarlet Monastery - Cathedral
        {"entrance", 0.623, 0.920},
        {"boss", 0.487, 0.280, 3976},
        {"boss", 0.493, 0.160, 3977},
        {"boss", 0.559, 0.243, 4542},
    },
    [301] = { -- Razorfen Kraul
        {"entrance", 0.715, 0.837},
        {"boss", 0.435, 0.560, 6168}, -- Roogug
        {"boss", 0.805, 0.510, 4424}, -- Aggem Thorncurse <Death's Head Prophet>
        {"boss", 0.870, 0.410, 4428}, -- Death Speaker Jargba <Death's Head Captain>
        {"boss", 0.576, 0.300, 4420}, -- Overlord Ramtusk
        {"boss", 0.082, 0.684, 4422}, -- Agathelos the Raging
        {"boss", 0.110, 0.303, 4425},
        {"boss", 0.230, 0.310, 4421}, -- Charlga Razorflank <The Crone>
        {"boss", 0.484, 0.451, 4842}, -- Earthcaller Halmgar
        {"npc", 0.370, 0.308, 4510},
        {"npc", 0.370, 0.332, 4508},
    },
    [300] = { -- Razorfen Downs
        {"entrance", 0.237, 0.190},
        {"boss", 0.470, 0.200, 7356}, -- Plaguemaw the Rotting
        {"boss", 0.857, 0.465, 7357},
        {"boss", 0.350, 0.670, 8567},
        {"boss", 0.529, 0.672, 7354},
        {"boss", 0.443, 0.596, 7358},
        {"boss", 0.590, 0.339, 7355},
        {"questend", 0.490, 0.210, 3525}, -- Extinguishing the Idol
        {"npc", 0.780, 0.170, 8516},
    },
    [280] = { -- Maraudon - Caverns of Maraudon
        {"entrance", 0.768, 0.657},
        {"level", 0.145, 0.570, 281},
        {"entrance", 0.622, 0.281},
        {"boss", 0.348, 0.107, 13282},
        {"boss", 0.162, 0.340, 12258},
        {"boss", 0.377, 0.694, 12236},
        {"boss", 0.246, 0.874, 12237},
        {"item", 0.500, 0.620, 17764, hint = "PAT"}, -- Gem of the Fourth Khan
        {"item", 0.450, 0.197, 17765, hint = "PAT"}, -- Gem of the Fifth Khan
        {"objective", 0.390, 0.411, "Interface\\Icons\\INV_Misc_Herb_01", quest = {7029, 7041}}, -- Vyletongue Corruption
        {"objective", 0.410, 0.350, "Interface\\Icons\\INV_Misc_Herb_01", quest = {7029, 7041}}, -- Vyletongue Corruption
        {"objective", 0.490, 0.233, "Interface\\Icons\\INV_Misc_Herb_01", quest = {7029, 7041}}, -- Vyletongue Corruption
        {"objective", 0.543, 0.200, "Interface\\Icons\\INV_Misc_Herb_01", quest = {7029, 7041}}, -- Vyletongue Corruption
        {"npc", 0.050, 0.300, 13716},
    },
    [230] = { -- Uldaman - Hall of the Keepers
        {"entrance", 0.285, 0.692},
        {"level", 0.485, 0.210, 231},
        {"entrance", 0.680, 0.725},
        {"boss", 0.541, 0.722, 6910},
        {"boss", 0.585, 0.910, 6906},
        {"boss", 0.474, 0.407, 7206},
        {"boss", 0.258, 0.360, 7291},
        {"boss", 0.212, 0.248, 4854},
        {"boss", 0.360, 0.730, 7228},
        {"npc", 0.533, 0.640, 6912},
        {"boss", 0.289, 0.597, 7023}, -- Obsidian Sentinel
        {"item", 0.220, 0.230, 7670}, -- Shattered Necklace Sapphire
        {"item", 0.258, 0.308, 7669}, -- Shattered Necklace Ruby
        {"item", 0.617, 0.935, 7671}, -- Shattered Necklace Topaz
    },
    [219] = { -- Zul'Farrak
        {"entrance", 0.566, 0.901},
        {"boss", 0.690, 0.256, 8127},
        {"boss", 0.554, 0.296, 7272},
        {"boss", 0.440, 0.160, 7271},
        {"boss", 0.255, 0.130, 7604},
        {"boss", 0.289, 0.373, 7795}, -- Hydromancer Velratha
        {"boss", 0.420, 0.360, 7797},
        {"boss", 0.440, 0.330, 7267},
        {"boss", 0.538, 0.373, 10082},
        {"boss", 0.463, 0.578, 10080},
        {"boss", 0.317, 0.460, 10081},
        {"boss", 0.235, 0.183, 7796},
        {"boss", 0.334, 0.170, 7275},
        {"boss", 0.305, 0.400, 7273},
        {"marker", 0.546, 0.270, "Interface\\Icons\\INV_Misc_StoneTablet_04", tip = "Tablet of Theka", quest = 2936}, -- The Spider God
    },
    [317] = { -- Stratholme - Crusader's Square
        {"entrance", 0.640, 0.880},
        {"boss", 0.392, 0.287, 10808},
        {"entrance", 0.686, 0.880},
        {"level", 0.900, 0.330, 318, true},
        {"boss", 0.815, 0.438, 10393},
        {"boss", 0.847, 0.454, 10558},
        {"boss", 0.729, 0.193, 10516},
        {"boss", 0.304, 0.400, 11032},
        {"boss", 0.036, 0.501, 10997},
        {"boss", 0.271, 0.751, 10811},
        {"boss", 0.188, 0.837, 10813},
        {"boss", 0.558, 0.684, 11143}, -- Postmaster Malown
        {"boss", 0.127, 0.483, 11120}, -- Crimson Hammersmith
        {"npc", 0.050, 0.300, 10917},
        {"npc", 0.125, 0.300, 228619},
        {"npc", 0.200, 0.300, 15607},
    },
    [220] = { -- The Temple of Atal'Hakkar
        {"entrance", 0.499, 0.107},
        {"boss", 0.525, 0.550, 5721}, -- Dreamscythe
        {"boss", 0.470, 0.550, 5720}, -- Weaver
        {"boss", 0.740, 0.370, 5710}, -- Jammal'an the Prophet
        {"boss", 0.784, 0.370, 5711}, -- Ogom the Wretched
        {"boss", 0.491, 0.845, 5719},
        {"boss", 0.448, 0.851, 5722},
        {"boss", 0.666, 0.874, 5709}, -- Shade of Eranikus
        {"boss", 0.240, 0.457, 8443},
        {"queststart", 0.050, 0.300, 3374},
        {"npc", 0.125, 0.300, 15362},
    },
    [242] = { -- Blackrock Depths - Detention Block
        {"entrance", 0.333, 0.791},
        {"level", 0.655, 0.294, 243, true},
        {"level", 0.479, 0.636, 243, true, pair = "B"},
        {"level", 0.406, 0.660, 243, true, pair = "C"},
        {"boss", 0.560, 0.667, 9025},
        {"boss", 0.475, 0.934, 9018},
        {"boss", 0.534, 0.606, 9319},
        {"boss", 0.240, 0.516, 9016},
        {"boss", 0.565, 0.310, 9017},
        {"boss", 0.613, 0.242, 9056},
        {"boss", 0.514, 0.635, 9031},
        {"npc", 0.499, 0.867, 9020},
        {"npc", 0.522, 0.816, 9021},
        {"npc", 0.533, 0.925, 9023},
    },
    [250] = { -- Blackrock Spire - Tazz'Alor
        {"entrance", 0.050, 0.080},
        {"level", 0.125, 0.080, 251},
        {"boss", 0.275, 0.190, 9219}, -- Spirestone Butcher
        {"boss", 0.500, 0.190, 9596}, -- Bannok Grimaxe
        {"boss", 0.050, 0.300, 9718}, -- Ghok Bashguud
        {"boss", 0.125, 0.300, 9816}, -- Pyroguard Emberseer
        {"boss", 0.200, 0.300, 10264}, -- Solakar Flamewreath
        {"boss", 0.275, 0.300, 10899}, -- Goraluk Anvilcrack
        {"boss", 0.350, 0.300, 10509}, -- Jed Runewatcher
        {"boss", 0.425, 0.300, 10429}, -- Warchief Rend Blackhand
        {"boss", 0.500, 0.300, 10339}, -- Gyth
        {"boss", 0.575, 0.300, 10430}, -- The Beast
        {"boss", 0.050, 0.410, 10363}, -- General Drakkisath
        {"boss", 0.525, 0.545, 9237}, -- War Master Voone
        {"npc", 0.125, 0.410, 10257},
        {"npc", 0.200, 0.410, 10299},
        {"npc", 0.275, 0.410, 10740},
        {"npc", 0.350, 0.410, 10776},
        {"npc", 0.425, 0.410, 10799},
        {"npc", 0.500, 0.410, 16073},
    },
    [306] = { -- Scholomance - The Reliquary
        {"entrance", 0.390, 0.652},
        {"level", 0.125, 0.080, 307},
        {"boss", 0.200, 0.080, 14861}, -- Blood Steward of Kirtonos
        {"boss", 0.500, 0.080, 14516}, -- Death Knight Darkreaver
        {"npc", 0.050, 0.300, 14568},
    },
    [232] = { -- Molten Core
        {"entrance", 0.264, 0.226},
        {"boss", 0.660, 0.370, 12118}, -- Lucifron
        {"boss", 0.695, 0.230, 11982}, -- Magmadar
        {"boss", 0.350, 0.490, 12259}, -- Gehennas
        {"boss", 0.315, 0.690, 12057}, -- Garr
        {"boss", 0.550, 0.850, 12264}, -- Shazzrah
        {"boss", 0.535, 0.750, 12056}, -- Baron Geddon
        {"boss", 0.810, 0.820, 12098}, -- Sulfuron Harbinger
        {"boss", 0.685, 0.570, 11988}, -- Golemagg the Incinerator
        {"boss", 0.840, 0.660, 12018}, -- Majordomo Executus
        {"boss", 0.548, 0.540, 11502}, -- Ragnaros
    },
    [248] = { -- Onyxia's Lair
        {"entrance", 0.341, 0.205},
        {"boss", 0.670, 0.310, 10184}, -- Onyxia
    },
    [287] = { -- Blackwing Lair - Dragonmaw Garrison
        {"entrance", 0.527, 0.836},
        {"level", 0.435, 0.300, 288, true},
        {"level", 0.360, 0.130, 288, true},
        {"boss", 0.419, 0.602, 12435}, -- Razorgore the Untamed
        {"boss", 0.333, 0.275, 13020}, -- Vaelastrasz the Corrupt
    },
    [233] = { -- Zul'Gurub
        {"entrance", 0.290, 0.490},
        {"boss", 0.390, 0.730, 14517}, -- High Priestess Jeklik
        {"boss", 0.515, 0.540, 14507}, -- High Priest Venoxis
        {"boss", 0.470, 0.770, 14510}, -- High Priestess Mar'li
        {"boss", 0.625, 0.680, 11382}, -- Bloodlord Mandokir
        {"boss", 0.600, 0.462, 15082}, -- Gri'lek / Hazza'rah / Renataki / Wushoolay
        {"boss", 0.535, 0.320, 15114}, -- Gahz'ranka
        {"boss", 0.620, 0.340, 14509}, -- High Priest Thekal
        {"boss", 0.475, 0.190, 14515}, -- High Priestess Arlokk
        {"boss", 0.310, 0.240, 11380}, -- Jin'do the Hexxer
        {"boss", 0.505, 0.390, 14834}, -- Hakkar
    },
    [247] = { -- Ruins of Ahn'Qiraj
        {"entrance", 0.050, 0.080},
        {"boss", 0.564, 0.357, 15348}, -- Kurinnaxx
        {"boss", 0.584, 0.491, 15341}, -- General Rajaxx
        {"boss", 0.329, 0.361, 15340}, -- Moam
        {"boss", 0.698, 0.621, 15370}, -- Buru the Gorger
        {"boss", 0.617, 0.905, 15369}, -- Ayamiss the Hunter
        {"boss", 0.429, 0.696, 15339}, -- Ossirian the Unscarred
    },
    [319] = { -- Temple of Ahn'Qiraj - The Hive Undergrounds
        {"entrance", 0.050, 0.080},
        {"level", 0.125, 0.080, 320},
        {"boss", 0.285, 0.497, 15544}, -- Vem / Lord Kri / Princess Yauj
        {"boss", 0.446, 0.336, 15516}, -- Battleguard Sartura
        {"boss", 0.623, 0.219, 15510}, -- Fankriss the Unyielding
        {"boss", 0.721, 0.179, 15299}, -- Viscidus
        {"boss", 0.435, 0.504, 15509}, -- Princess Huhuran
        {"boss", 0.607, 0.697, 15276}, -- Emperor Vek'lor / Emperor Vek'nilash
        {"boss", 0.302, 0.819, 15517}, -- Ouro
    },
    [162] = { -- Naxxramas - The Construct Quarter
        {"entrance", 0.050, 0.080},
        {"level", 0.125, 0.080, 163},
        {"boss", 0.541, 0.417, 16028}, -- Patchwerk
        {"boss", 0.616, 0.532, 15931}, -- Grobbulus
        {"boss", 0.463, 0.438, 15932}, -- Gluth
        {"boss", 0.266, 0.146, 15928}, -- Thaddius
    },
    [314] = { -- Shadowfang Keep - Upper Observatory
        {"level", 0.437, 0.743, 315, true},
        {"level", 0.490, 0.780, 313},
    },
    [227] = { -- Gnomeregan - The Dormitory
        {"level", 0.245, 0.580, 228},
        {"level", 0.430, 0.830, 228},
        {"level", 0.640, 0.580, 226, true},
        {"boss", 0.755, 0.450, 7079},
        {"boss", 0.242, 0.678, 6235},
        {"questend", 0.620, 0.630, 2945}, -- Grime-Encrusted Ring
        {"queststart", 0.660, 0.620, 2951}, -- The Sparklematic 5200!
        {"queststart", 0.670, 0.690, 2949}, -- Return of the Ring
        {"npc", 0.840, 0.790, 7850},
    },
    [228] = { -- Gnomeregan - Launch Bay
        {"entrance", 0.870, 0.480},
        {"level", 0.488, 0.710, 229},
        {"level", 0.273, 0.308, 229},
        {"level", 0.445, 0.430, 227, true},
        {"boss", 0.438, 0.865, 6229},
    },
    [229] = { -- Gnomeregan - Tinkers' Court
        {"level", 0.481, 0.540, 228, true},
        {"level", 0.710, 0.773, 228, true},
        {"boss", 0.285, 0.560, 6228, ["path"] = {{0.285, 0.560}, {0.285, 0.593}, {0.295, 0.621}, {0.413, 0.666}, {0.430, 0.653}}}, -- Dark Iron Ambassador
        {"boss", 0.313, 0.300, 7800},
        {"questend", 0.350, 0.180, 2841}, -- Rig Wars
    },
    [231] = { -- Uldaman - Khaz'Goroth's Seat
        {"level", 0.645, 0.410, 230, true},
        {"boss", 0.554, 0.506, 2748},
        {"questend", 0.500, 0.340, 2278}, -- The Platinum Discs
        {"queststart", 0.500, 0.340, 2278}, -- The Platinum Discs
        {"item", 0.554, 0.456, 7672}, -- Shattered Necklace Power Source
    },
    [281] = { -- Maraudon - Zaetar's Grave
        {"level", 0.295, 0.040, 280, true},
        {"boss", 0.245, 0.144, 12225},
        {"boss", 0.406, 0.482, 12203},
        {"boss", 0.484, 0.686, 13601},
        {"boss", 0.413, 0.811, 13596}, -- Rotgrip
        {"boss", 0.242, 0.784, 12201},
        {"item", 0.520, 0.830, 258296}, -- Vial of Earth Song Water
        {"npc", 0.050, 0.300, 12238},
    },
    [243] = { -- Blackrock Depths - Shadowforge City
        {"level", 0.595, 0.547, 242},
        {"level", 0.450, 0.920, 242, pair = "B"},
        {"level", 0.422, 0.940, 242, pair = "C"},
        {"boss", 0.607, 0.673, 9041},
        {"boss", 0.365, 0.650, 8983},
        {"boss", 0.366, 0.830, 9033},
        {"boss", 0.529, 0.646, 9502},
        {"boss", 0.487, 0.622, 9543},
        {"boss", 0.498, 0.609, 9499},
        {"boss", 0.538, 0.488, 9156},
        {"boss", 0.555, 0.945, 9024},
        {"boss", 0.815, 0.119, 9938},
        {"boss", 0.537, 0.248, 9039},
        {"boss", 0.931, 0.128, 9019},
        {"boss", 0.931, 0.103, 8929},
        {"boss", 0.468, 0.597, 9537},
        {"boss", 0.505, 0.354, 8923},
        {"item", 0.615, 0.690, 11309},
        {"questend", 0.546, 0.957, 3801},
        {"questend", 0.546, 0.957, 3802},
        {"npc", 0.495, 0.666, 9500},
        {"npc", 0.548, 0.770, 222530, hint = "It's lower than the bridge, you need to jump onto a platform"},
        {"npc", 0.515, 0.616, 9503},
        {"npc", 0.502, 0.580, 12944},
    },
    [251] = { -- Blackrock Spire - Skitterweb Tunnels
        {"boss", 0.544, 0.750, 10376}, -- Crystal Fang
        {"level", 0.125, 0.080, 252},
        {"boss", 0.553, 0.693, 9236}, -- Shadow Hunter Vosh'gajin
        {"boss", 0.621, 0.741, 10596}, -- Mother Smolderweb
    },
    [252] = { -- Blackrock Spire - Hordemar City
        {"boss", 0.392, 0.610, 9218}, -- Spirestone Battle Lord
        {"boss", 0.398, 0.618, 9217}, -- Spirestone Lord Magus
        {"level", 0.125, 0.080, 253},
        {"boss", 0.387, 0.590, 9196}, -- Highlord Omokk
    },
    [253] = { -- Blackrock Spire - Hall of Blackhand
        {"level", 0.125, 0.080, 254},
        {"boss", 0.455, 0.557, 10584}, -- Urok Doomhowl
    },
    [254] = { -- Blackrock Spire - Halycon's Lair
        {"level", 0.125, 0.080, 255},
        {"boss", 0.540, 0.844, 9736}, -- Quartermaster Zigris
        {"boss", 0.380, 0.840, 10220}, -- Halycon
        {"boss", 0.395, 0.793, 10268}, -- Gizrul the Slavener
    },
    [255] = { -- Blackrock Spire - Chamber of Battle
        {"level", 0.125, 0.080, 254},
        {"boss", 0.575, 0.600, 9568}, -- Overlord Wyrmthalak
    },
    [288] = { -- Blackwing Lair - Halls of Strife
        {"level", 0.525, 0.320, 287},
        {"level", 0.463, 0.198, 287},
    },
    [289] = { -- Blackwing Lair - Crimson Laboratories
        {"level", 0.125, 0.080, 290},
        {"boss", 0.506, 0.617, 12017}, -- Broodlord Lashlayer
        {"boss", 0.464, 0.430, 11983}, -- Firemaw
        {"boss", 0.349, 0.210, 14601}, -- Ebonroc
    },
    [290] = { -- Blackwing Lair - Nefarian's Lair
        {"level", 0.125, 0.080, 289},
        {"boss", 0.355, 0.371, 11981}, -- Flamegor
        {"boss", 0.394, 0.726, 14020}, -- Chromaggus
        {"boss", 0.704, 0.725, 11583}, -- Nefarian
    },
    [235] = { -- Dire Maul - Gordok Commons
        {"entrance", 0.718, 0.926},
        {"boss", 0.694, 0.752, 14326},
        {"boss", 0.609, 0.681, 14322},
        {"boss", 0.495, 0.780, 14321},
        {"boss", 0.265, 0.567, 14323},
        {"boss", 0.318, 0.498, 14325},
        {"boss", 0.304, 0.254, 14324},
        {"boss", 0.319, 0.259, 11501},
        {"queststart", 0.050, 0.300, 1193},
        {"npc", 0.125, 0.300, 14338},
        {"npc", 0.200, 0.300, 14322},
        {"npc", 0.275, 0.300, 14325},
    },
    [236] = { -- Dire Maul - Capital Gardens
        {"boss", 0.389, 0.809, 14308}, -- Ferra
        {"entrance", 0.935, 0.721},
        {"entrance", 0.936, 0.510},
        {"level", 0.270, 0.190, 237},
        {"level", 0.304, 0.430, 238},
        {"boss", 0.332, 0.530, 11489},
        {"boss", 0.212, 0.782, 11488},
        {"npc", 0.050, 0.300, 14358},
        {"npc", 0.125, 0.300, 14566},
        {"npc", 0.200, 0.300, 14504},
    },
    [237] = { -- Dire Maul - Court of the Highborne
        {"level", 0.415, 0.120, 236},
        {"boss", 0.335, 0.436, 11487},
        {"boss", 0.322, 0.143, 11467},
        {"npc", 0.050, 0.300, 14368},
        {"npc", 0.125, 0.300, 16032},
        {"npc", 0.200, 0.300, 14381},
        {"npc", 0.275, 0.300, 14382},
        {"npc", 0.350, 0.300, 14383},
    },
    [238] = { -- Dire Maul - Prison of Immol'Thar
        {"level", 0.745, 0.400, 236, true},
        {"boss", 0.350, 0.576, 11496},
        {"boss", 0.620, 0.230, 11486},
        {"npc", 0.050, 0.300, 11486},
    },
    [239] = { -- Dire Maul - Warpwood Quarter
        {"entrance", 0.070, 0.392},
        {"entrance", 0.164, 0.853},
        {"entrance", 0.954, 0.508},
        {"level", 0.505, 0.630, 240},
        {"boss", 0.762, 0.440, 14354}, -- Pusillin
        {"boss", 0.437, 0.477, 11490},
    },
    [240] = { -- Dire Maul - The Shrine of Eldretharr
        {"boss", 0.576, 0.699, 14349}, -- Pimgib
        {"entrance", 0.281, 0.555},
        {"level", 0.633, 0.844, 239, true},
        {"boss", 0.554, 0.269, 11492},
        {"boss", 0.533, 0.713, 13280},
        {"boss", 0.576, 0.732, 14327},
    },
    [307] = { -- Scholomance - Chamber of Summoning
        {"level", 0.125, 0.080, 308},
        {"boss", 0.445, 0.650, 10433}, -- Marduk Blackpool
        {"boss", 0.490, 0.650, 10432}, -- Vectus
        {"boss", 0.495, 0.100, 10506}, -- Kirtonos the Herald
    },
    [308] = { -- Scholomance - The Upper Study
        {"level", 0.125, 0.080, 309},
        {"boss", 0.315, 0.650, 11622}, -- Rattlegore
        {"boss", 0.543, 0.146, 10503}, -- Jandice Barov
        {"boss", 0.722, 0.220, 10901}, -- Lorekeeper Polkelt
        {"boss", 0.727, 0.700, 10505}, -- Instructor Malicia
        {"boss", 0.885, 0.460, 11261}, -- Doctor Theolen Krastinov <The Butcher>
    },
    [309] = { -- Scholomance - Headmaster's Study
        {"level", 0.125, 0.080, 308},
        {"boss", 0.406, 0.884, 10508},
        {"boss", 0.670, 0.300, 1853}, -- Darkmaster Gandling
        {"boss", 0.675, 0.140, 10502}, -- Lady Illucia Barov
        {"boss", 0.675, 0.480, 10507}, -- The Ravenian
        {"boss", 0.800, 0.294, 10504}, -- Lord Alexei Barov
    },
    [318] = { -- Stratholme - The Gauntlet
        {"level", 0.355, 0.390, 317},
        {"level", 0.570, 0.770, 317},
        {"boss", 0.649, 0.489, 10809},
        {"boss", 0.750, 0.468, 10436},
        {"boss", 0.564, 0.469, 10437},
        {"boss", 0.682, 0.199, 10438},
        {"boss", 0.644, 0.752, 10435},
        {"boss", 0.372, 0.199, 10440},
        {"boss", 0.455, 0.200, 10439},
        {"queststart", 0.050, 0.300, 5464},
        {"npc", 0.125, 0.300, 16031},
    },
    [320] = { -- Temple of Ahn'Qiraj - The Temple Gates
        {"level", 0.125, 0.080, 321},
        {"boss", 0.458, 0.522, 15263}, -- The Prophet Skeram
    },
    [321] = { -- Temple of Ahn'Qiraj - Vault of C'Thun
        {"level", 0.125, 0.080, 320},
        {"boss", 0.571, 0.625, 15727}, -- C'Thun
    },
    [163] = { -- Naxxramas - The Arachnid Quarter
        {"level", 0.125, 0.080, 164},
        {"boss", 0.307, 0.470, 15956}, -- Anub'Rekhan
        {"boss", 0.442, 0.361, 15953}, -- Grand Widow Faerlina
        {"boss", 0.686, 0.153, 15952}, -- Maexxna
    },
    [164] = { -- Naxxramas - The Military Quarter
        {"level", 0.125, 0.080, 165},
        {"boss", 0.427, 0.460, 16061}, -- Instructor Razuvious
        {"boss", 0.675, 0.596, 16060}, -- Gothik the Harvester
        {"boss", 0.301, 0.768, 16064}, -- Thane Korth'azz / Lady Blaumeux / Sir Zeliek / Highlord Mograine
    },
    [165] = { -- Naxxramas - The Plague Quarter
        {"level", 0.125, 0.080, 166},
        {"boss", 0.346, 0.565, 15954}, -- Noth the Plaguebringer
        {"boss", 0.498, 0.457, 15936}, -- Heigan the Unclean
        {"boss", 0.760, 0.284, 16011}, -- Loatheb
    },
    [166] = { -- Naxxramas - The Lower Necropolis
        {"level", 0.125, 0.080, 167},
    },
    [167] = { -- Naxxramas - The Upper Necropolis
        {"level", 0.125, 0.080, 166},
        {"boss", 0.565, 0.675, 15989}, -- Sapphiron
        {"boss", 0.365, 0.223, 15990}, -- Kel'Thuzad
    },
    [347] = { -- Hellfire Ramparts
        {"boss", 0.730, 0.314, 17306}, -- Watchkeeper Gargolmar
        {"boss", 0.391, 0.205, 17308}, -- Omor the Unscarred
        {"boss", 0.355, 0.828, 17537}, -- Nazan & Vazruden
    },
    [261] = { -- The Blood Furnace
        {"boss", 0.387, 0.418, 17381}, -- The Maker
        {"boss", 0.433, 0.219, 17380}, -- Broggok
        {"boss", 0.583, 0.412, 17377}, -- Keli'dan the Breaker
    },
    [246] = { -- The Shattered Halls
        {"boss", 0.333, 0.621, 16807}, -- Grand Warlock Nethekurse
        {"boss", 0.297, 0.147, 20923}, -- Blood Guard Porung
        {"boss", 0.542, 0.342, 16809}, -- Warbringer O'mrogg
        {"boss", 0.673, 0.545, 16808}, -- Warchief Kargath Bladefist
    },
    [272] = { -- Mana-Tombs
        {"boss", 0.480, 0.297, 18341}, -- Pandemonius
        {"boss", 0.609, 0.742, 18343}, -- Tavarok
        {"boss", 0.357, 0.609, 22930}, -- Yor
        {"boss", 0.324, 0.492, 18344}, -- Nexus-Prince Shaffar
    },
    [257] = { -- Auchenai Crypts - 257
        {"boss", 0.463, 0.680, 18371}, -- Shirrak the Dead Watcher
        {"boss", 0.739, 0.508, 18373}, -- Exarch Maladaar
    },
    [258] = { -- Sethekk Halls - 258
        {"boss", 0.488, 0.680, 18472}, -- Darkweaver Syth
    },
    [259] = { -- Sethekk Halls - 259
        {"boss", 0.327, 0.545, 23035}, -- Anzu
        {"boss", 0.327, 0.277, 18473}, -- Talon King Ikiss
    },
    [260] = { -- Shadow Labyrinth
        {"boss", 0.219, 0.395, 18731}, -- Ambassador Hellmaw
        {"boss", 0.268, 0.705, 18667}, -- Blackheart the Inciter
        {"boss", 0.531, 0.541, 18732}, -- Grandmaster Vorpil
        {"boss", 0.809, 0.391, 18708}, -- Murmur
    },
    [265] = { -- The Slave Pens
        {"boss", 0.490, 0.270, 17941}, -- Mennu the Betrayer
        {"boss", 0.581, 0.406, 17991}, -- Rokmar the Crackler
        {"boss", 0.821, 0.768, 17942}, -- Quagmirran
    },
    [262] = { -- The Underbog
        {"boss", 0.694, 0.900, 17770}, -- Hungarfen
        {"boss", 0.787, 0.289, 18105}, -- Ghaz'an
        {"boss", 0.415, 0.242, 17826}, -- Swamplord Musel'ek
        {"boss", 0.247, 0.457, 17882}, -- The Black Stalker
    },
    [263] = { -- The Steamvault - 263
        {"boss", 0.542, 0.137, 17797}, -- Hydromancer Thespia
        {"boss", 0.342, 0.820, 17796}, -- Mekgineer Steamrigger
        {"boss", 0.760, 0.436, 17798}, -- Warlord Kalithresh
    },
    [274] = { -- Old Hillsbrad Foothills
        {"boss", 0.754, 0.662, 17848}, -- Lieutenant Drake
        {"boss", 0.691, 0.697, 17862}, -- Captain Skarloc
        {"boss", 0.508, 0.320, 18096}, -- Epoch Hunter
    },
    [273] = { -- The Black Morass
        {"boss", 0.451, 0.621, 17879}, -- Chrono Lord Deja
        {"boss", 0.549, 0.619, 17880}, -- Temporus
        {"boss", 0.481, 0.746, 17881}, -- Aeonus
    },
    [269] = { -- The Arcatraz - 269
        {"boss", 0.593, 0.244, 20870}, -- Zereketh the Unbound
    },
    [270] = { -- The Arcatraz - 270
        {"boss", 0.363, 0.783, 20885}, -- Dalliah the Doomsayer
        {"boss", 0.199, 0.787, 20886}, -- Wrath-Scryer Soccothrates
    },
    [271] = { -- The Arcatraz - 271
        {"boss", 0.616, 0.307, 20912}, -- Harbinger Skyriss
    },
    [266] = { -- The Botanica
        {"boss", 0.443, 0.234, 17976}, -- Commander Sarannis
        {"boss", 0.242, 0.227, 17975}, -- High Botanist Freywinn
        {"boss", 0.074, 0.482, 17978}, -- Thorngrin the Tender
        {"boss", 0.340, 0.863, 17980}, -- Laj
        {"boss", 0.343, 0.369, 17977}, -- Warp Splinter
    },
    [267] = { -- The Mechanar - 267
        {"boss", 0.514, 0.316, 19219}, -- Mechano-Lord Capacitus
    },
    [268] = { -- The Mechanar - 268
        {"boss", 0.478, 0.203, 19221}, -- Nethermancer Sepethrea
        {"boss", 0.272, 0.611, 19220}, -- Pathaleon the Calculator
    },
    [348] = { -- Magisters' Terrace - 348
        {"boss", 0.398, 0.557, 24560}, -- Priestess Delrissa
        {"boss", 0.086, 0.502, 24664}, -- Kael'thas Sunstrider
    },
    [349] = { -- Magisters' Terrace - 349
        {"boss", 0.425, 0.223, 24723}, -- Selin Fireheart
        {"boss", 0.835, 0.264, 24744}, -- Vexallus
    },
    [350] = { -- Karazhan - 350
        {"boss", 0.453, 0.826, 16152}, -- Attumen the Huntsman
        {"boss", 0.551, 0.288, 16181}, -- Rokad the Ravager
        {"boss", 0.596, 0.238, 16180}, -- Shadikith the Glider
        {"boss", 0.641, 0.288, 16179}, -- Hyakiss the Lurker
    },
    [352] = { -- Karazhan - 352
        {"boss", 0.271, 0.635, 15687}, -- Moroes
    },
    [353] = { -- Karazhan - 353
        {"boss", 0.834, 0.500, 16457}, -- Maiden of Virtue
        {"boss", 0.181, 0.351, 17521}, -- The Big Bad Wolf
        {"boss", 0.231, 0.351, 18168}, -- The Wizard of Oz
        {"boss", 0.131, 0.351, 17533}, -- Romulo and Julianne
    },
    [358] = { -- Karazhan - 358
        {"boss", 0.495, 0.366, 15691}, -- The Curator
    },
    [359] = { -- Karazhan - 359
        {"boss", 0.716, 0.260, 16524}, -- Shade of Aran
    },
    [360] = { -- Karazhan - 360
        {"boss", 0.526, 0.697, 15688}, -- Terestian Illhoof
    },
    [362] = { -- Karazhan - 362
        {"boss", 0.359, 0.418, 15689}, -- Netherspite
    },
    [366] = { -- Karazhan - 366
        {"boss", 0.514, 0.309, 15690}, -- Prince Malchezaar
    },
    [333] = { -- Zul'Aman
        {"boss", 0.355, 0.231, 23574}, -- Akil'zon
        {"boss", 0.405, 0.774, 23576}, -- Nalorakk
        {"boss", 0.555, 0.710, 23578}, -- Jan'alai
        {"boss", 0.585, 0.238, 23577}, -- Halazzi
        {"boss", 0.715, 0.530, 24239}, -- Hex Lord Malacrass
        {"boss", 0.904, 0.530, 23863}, -- Zul'jin
    },
    [331] = { -- Magtheridon's Lair
        {"boss", 0.692, 0.743, 17257}, -- Magtheridon
    },
    [330] = { -- Gruul's Lair
        {"boss", 0.550, 0.571, 18831}, -- High King Maulgar
        {"boss", 0.199, 0.283, 19044}, -- Gruul the Dragonkiller
    },
    [332] = { -- Serpentshrine Cavern
        {"boss", 0.364, 0.848, 21216}, -- Hydross the Unstable
        {"boss", 0.403, 0.582, 21217}, -- The Lurker Below
        {"boss", 0.418, 0.255, 21215}, -- Leotheras the Blind
        {"boss", 0.504, 0.177, 21214}, -- Fathom-Lord Karathress
        {"boss", 0.596, 0.260, 21213}, -- Morogrim Tidewalker
        {"boss", 0.723, 0.589, 21212}, -- Lady Vashj
    },
    [334] = { -- Tempest Keep
        {"boss", 0.501, 0.588, 19514}, -- Al'ar
        {"boss", 0.264, 0.491, 19516}, -- Void Reaver
        {"boss", 0.740, 0.489, 18805}, -- High Astromancer Solarian
        {"boss", 0.501, 0.138, 19622}, -- Kael'thas Sunstrider
    },
    [329] = { -- Hyjal Summit
        {"boss", 0.128, 0.634, 17767}, -- Rage Winterchill
        {"boss", 0.086, 0.682, 17808}, -- Anetheron
        {"boss", 0.424, 0.358, 17888}, -- Kaz'rogal
        {"boss", 0.357, 0.378, 17842}, -- Azgalor
        {"boss", 0.773, 0.283, 17968}, -- Archimonde
    },
    [339] = { -- Black Temple - 339
        {"boss", 0.663, 0.474, 22898}, -- Supremus
    },
    [340] = { -- Black Temple - 340
        {"boss", 0.439, 0.188, 22887}, -- High Warlord Naj'entus
    },
    [341] = { -- Black Temple - 341
        {"boss", 0.410, 0.889, 22841}, -- Shade of Akama
    },
    [342] = { -- Black Temple - 342
        {"boss", 0.540, 0.477, 22948}, -- Gurtogg Bloodboil
        {"boss", 0.614, 0.851, 22856}, -- Reliquary of the Lost
    },
    [343] = { -- Black Temple - 343
        {"boss", 0.394, 0.118, 22871}, -- Teron Gorefiend
    },
    [344] = { -- Black Temple - 344
        {"boss", 0.675, 0.368, 22947}, -- Mother Shahraz
    },
    [345] = { -- Black Temple - 345
        {"boss", 0.473, 0.438, 23426}, -- The Illidari Council
    },
    [346] = { -- Black Temple - 346
        {"boss", 0.528, 0.705, 22917}, -- Illidan Stormrage
    },
    [335] = { -- Sunwell Plateau - 335
        {"boss", 0.306, 0.511, 24850}, -- Kalecgos
        {"boss", 0.659, 0.865, 24882}, -- Brutallus
        {"boss", 0.728, 0.826, 25038}, -- Felmyst
        {"boss", 0.642, 0.321, 25166}, -- Eredar Twins
    },
    [336] = { -- Sunwell Plateau - 336
        {"boss", 0.467, 0.238, 25741}, -- M'uru
        {"boss", 0.460, 0.617, 25315}, -- Kil'jaeden
    },
    [1413] = {
        {"objective", 0.491, 0.934, "Interface\\Icons\\INV_Potion_83", quest = 93604, tip = "Cauldron of Agamaggan's Blood", hint = "Outside Razorfen Downs, inside tent"},
    },
    [1443] = { -- Desolace
        {"item", 0.332, 0.657, 17696, hint = "Use: Vyletongue Corruption"}, -- Filled Cerulean Vial
        {"item", 0.305, 0.612, 17761, hint = "PAT"}, -- Gem of the First Khan
        {"item", 0.281, 0.560, 17762, hint = "PAT"}, -- Gem of the Second Khan
        {"item", 0.358, 0.604, 17763}, -- Gem of the Third Khan
    },
}

Addon.OPTIONALBOSSES = {
    [9502] = true,
}

Addon.NPC_OBJECTIVE_QUESTS = {
    [9021] = {4001},
}

Addon.INSTANCEROUTES = {
    [48] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {221, 0.453, 0.108, kind = "entrance"},
                {221, 0.480, 0.126},
                {221, 0.498, 0.152},
                {221, 0.513, 0.185},
                {221, 0.529, 0.227},
                {221, 0.537, 0.272},
                {221, 0.552, 0.315},
                {221, 0.569, 0.368},
                {221, 0.579, 0.405},
                {221, 0.583, 0.432},
                {221, 0.556, 0.436},
                {221, 0.549, 0.406},
                {221, 0.539, 0.369},
                {221, 0.487, 0.382},
                {221, 0.469, 0.354},
                {221, 0.442, 0.360},
                {221, 0.429, 0.387},
                {221, 0.426, 0.415},
                {221, 0.421, 0.452},
                {221, 0.401, 0.490},
                {221, 0.359, 0.550},
                {221, 0.328, 0.602, boss = 4887},
                {221, 0.300, 0.553},
                {221, 0.249, 0.478},
                {221, 0.209, 0.420},
                {221, 0.159, 0.433},
                {221, 0.111, 0.400, boss = 4831},
                {221, 0.169, 0.445},
                {221, 0.210, 0.449},
                {221, 0.240, 0.451},
                {221, 0.266, 0.521},
                {221, 0.300, 0.623},
                {221, 0.316, 0.692},
                {221, 0.326, 0.744},
                {221, 0.325, 0.782},
                {221, 0.320, 0.823},
                {221, 0.319, 0.859},
                {221, 0.312, 0.888},
                {221, 0.322, 0.905},
                {221, 0.351, 0.894},
                {221, 0.388, 0.925},
                {221, 0.424, 0.925},
                {221, 0.484, 0.913},
                {221, 0.519, 0.881},
                {221, 0.549, 0.839},
                {221, 0.564, 0.791},
                {221, 0.578, 0.736},
                {221, 0.576, 0.693},
                {221, 0.560, 0.631},
                {221, 0.542, 0.568, boss = 6243},
                {221, 0.558, 0.646},
                {221, 0.568, 0.712},
                {221, 0.618, 0.715},
                {221, 0.615, 0.630, boss = 12902},
                {221, 0.626, 0.709},
                {221, 0.670, 0.660, boss = 12902},
                {221, 0.622, 0.717},
                {221, 0.621, 0.741, to = 222},
                {222, 0.350, 0.290, from = 221},
                {222, 0.392, 0.314},
                {222, 0.393, 0.365},
                {222, 0.387, 0.409},
                {222, 0.378, 0.460},
                {222, 0.367, 0.504},
                {222, 0.349, 0.548},
                {222, 0.319, 0.575},
                {222, 0.303, 0.603},
                {222, 0.301, 0.647},
                {222, 0.334, 0.695, boss = 12902},
                {222, 0.337, 0.656},
                {222, 0.345, 0.649},
                {222, 0.376, 0.650},
                {222, 0.401, 0.649},
                {222, 0.410, 0.649},
                {222, 0.408, 0.715},
                {222, 0.426, 0.741},
                {222, 0.437, 0.740, boss = 12876},
                {222, 0.477, 0.707, to = 223},
                {223, 0.300, 0.612, from = 222},
                {223, 0.421, 0.637},
                {223, 0.547, 0.602},
                {223, 0.573, 0.510},
                {223, 0.606, 0.312, boss = 4830},
                {223, 0.545, 0.550},
                {223, 0.469, 0.603},
                {223, 0.359, 0.606},
                {223, 0.300, 0.612, to = 222},
                {222, 0.477, 0.707, from = 223},
                {222, 0.436, 0.757},
                {222, 0.389, 0.755},
                {222, 0.367, 0.725},
                {222, 0.341, 0.680},
                {222, 0.334, 0.646},
                {222, 0.413, 0.649},
                {222, 0.408, 0.707},
                {222, 0.408, 0.772},
                {222, 0.409, 0.813},
                {222, 0.465, 0.810},
                {222, 0.465, 0.820},
                {222, 0.465, 0.841},
                {222, 0.480, 0.841},
                {222, 0.484, 0.817},
                {222, 0.519, 0.816, boss = 4832},
                {222, 0.555, 0.813},
                {222, 0.589, 0.816},
                {222, 0.621, 0.823},
                {222, 0.647, 0.852},
                {222, 0.697, 0.859},
                {222, 0.728, 0.857},
                {222, 0.782, 0.855},
                {222, 0.830, 0.854},
                {222, 0.856, 0.866, boss = 4829},
            },
        },
        {
            key = "quest_run",
            name = "Quest Run",
            points = {
                {221, 0.453, 0.108, kind = "entrance"},
                {221, 0.479, 0.129},
                {221, 0.502, 0.146},
                {221, 0.510, 0.177},
                {221, 0.529, 0.229},
                {221, 0.533, 0.286},
                {221, 0.560, 0.336},
                {221, 0.571, 0.382},
                {221, 0.587, 0.427},
                {221, 0.547, 0.443},
                {221, 0.542, 0.399},
                {221, 0.490, 0.384},
                {221, 0.468, 0.355},
                {221, 0.438, 0.363},
                {221, 0.427, 0.397},
                {221, 0.426, 0.430},
                {221, 0.410, 0.469},
                {221, 0.395, 0.501},
                {221, 0.360, 0.557},
                {221, 0.328, 0.602, boss = 4887},
                {221, 0.264, 0.499},
                {221, 0.223, 0.426},
                {221, 0.187, 0.409},
                {221, 0.164, 0.431},
                {221, 0.147, 0.434},
                {221, 0.111, 0.400, boss = 4831},
                {221, 0.145, 0.443},
                {221, 0.180, 0.438},
                {221, 0.219, 0.447},
                {221, 0.241, 0.472},
                {221, 0.250, 0.527},
                {221, 0.245, 0.580},
                {221, 0.244, 0.632},
                {221, 0.222, 0.665},
                {221, 0.207, 0.701},
                {221, 0.210, 0.730, kind = "npc", id = 4787},
                {221, 0.232, 0.731},
                {221, 0.269, 0.727},
                {221, 0.293, 0.698},
                {221, 0.316, 0.722},
                {221, 0.317, 0.780},
                {221, 0.314, 0.828},
                {221, 0.314, 0.867},
                {221, 0.314, 0.895},
                {221, 0.329, 0.906},
                {221, 0.356, 0.902},
                {221, 0.369, 0.909},
                {221, 0.407, 0.934},
                {221, 0.483, 0.913},
                {221, 0.515, 0.884},
                {221, 0.561, 0.803},
                {221, 0.574, 0.735},
                {221, 0.569, 0.671},
                {221, 0.542, 0.568, boss = 6243},
                {221, 0.575, 0.678},
                {221, 0.579, 0.716},
                {221, 0.613, 0.719},
                {221, 0.615, 0.630, boss = 12902},
                {221, 0.620, 0.715},
                {221, 0.633, 0.718},
                {221, 0.670, 0.660, boss = 12902},
                {221, 0.620, 0.722},
                {221, 0.621, 0.741, to = 222},
                {222, 0.350, 0.290, from = 221},
                {222, 0.389, 0.294},
                {222, 0.393, 0.383},
                {222, 0.378, 0.454},
                {222, 0.360, 0.523},
                {222, 0.336, 0.563},
                {222, 0.309, 0.588},
                {222, 0.300, 0.635},
                {222, 0.313, 0.665},
                {222, 0.334, 0.695, boss = 12902},
                {222, 0.339, 0.652},
                {222, 0.369, 0.650},
                {222, 0.409, 0.648},
                {222, 0.408, 0.723},
                {222, 0.422, 0.754},
                {222, 0.414, 0.753, kind = "questend", id = 6921},
                {222, 0.437, 0.740, boss = 12876},
                {222, 0.477, 0.707, to = 223},
                {223, 0.300, 0.612, from = 222},
                {223, 0.428, 0.624},
                {223, 0.540, 0.596},
                {223, 0.593, 0.532},
                {223, 0.577, 0.439},
                {223, 0.606, 0.312, boss = 4830},
                {223, 0.573, 0.481},
                {223, 0.550, 0.547},
                {223, 0.388, 0.607},
                {223, 0.300, 0.612, to = 222},
                {222, 0.477, 0.707, from = 223},
                {222, 0.454, 0.736},
                {222, 0.453, 0.753},
                {222, 0.376, 0.750},
                {222, 0.365, 0.716},
                {222, 0.353, 0.693},
                {222, 0.339, 0.681},
                {222, 0.334, 0.647},
                {222, 0.413, 0.647},
                {222, 0.406, 0.742},
                {222, 0.409, 0.812},
                {222, 0.442, 0.812},
                {222, 0.463, 0.810},
                {222, 0.466, 0.825},
                {222, 0.466, 0.845},
                {222, 0.482, 0.843},
                {222, 0.482, 0.790},
                {222, 0.492, 0.791},
                {222, 0.492, 0.820},
                {222, 0.519, 0.816, boss = 4832},
                {222, 0.568, 0.815},
                {222, 0.603, 0.814},
                {222, 0.630, 0.831},
                {222, 0.655, 0.855},
                {222, 0.702, 0.857},
                {222, 0.755, 0.856},
                {222, 0.798, 0.856},
                {222, 0.856, 0.866, boss = 4829},
            },
        },
    },
    [230] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {242, 0.333, 0.791, kind = "entrance"},
                {242, 0.352, 0.775},
                {242, 0.374, 0.762},
                {242, 0.403, 0.752},
                {242, 0.450, 0.779},
                {242, 0.451, 0.800},
                {242, 0.461, 0.843},
                {242, 0.475, 0.934, boss = 9018},
                {242, 0.458, 0.837},
                {242, 0.447, 0.783},
                {242, 0.458, 0.674},
                {242, 0.466, 0.608},
                {242, 0.483, 0.569},
                {242, 0.504, 0.563},
                {242, 0.529, 0.562},
                {242, 0.534, 0.606, boss = 9319},
                {242, 0.563, 0.616},
                {242, 0.564, 0.640},
                {242, 0.560, 0.667, boss = 9025},
                {242, 0.541, 0.705},
                {242, 0.521, 0.712},
                {242, 0.514, 0.693},
                {242, 0.514, 0.635, boss = 9031},
                {242, 0.479, 0.636, to = 243},
                {243, 0.450, 0.920, from = 242},
                {243, 0.440, 0.916},
                {243, 0.444, 0.898},
                {243, 0.475, 0.901},
                {243, 0.484, 0.868},
                {243, 0.501, 0.855},
                {243, 0.513, 0.855},
                {243, 0.523, 0.860},
                {243, 0.530, 0.872},
                {243, 0.537, 0.891},
                {243, 0.544, 0.898},
                {243, 0.570, 0.897},
                {243, 0.569, 0.925},
                {243, 0.555, 0.945, boss = 9024},
                {243, 0.570, 0.932},
                {243, 0.566, 0.779},
                {243, 0.563, 0.734},
                {243, 0.528, 0.697},
                {243, 0.552, 0.644},
                {243, 0.581, 0.636},
                {243, 0.607, 0.673, boss = 9041},
                {243, 0.578, 0.630},
                {243, 0.555, 0.635},
                {243, 0.543, 0.628},
                {242, 0.545, 0.340},
                {242, 0.565, 0.310, boss = 9017},
                {242, 0.589, 0.273},
                {242, 0.613, 0.242, boss = 9056},
                {242, 0.512, 0.381},
                {242, 0.448, 0.495},
                {242, 0.446, 0.532},
                {242, 0.427, 0.567},
                {242, 0.394, 0.588},
                {242, 0.361, 0.612},
                {242, 0.326, 0.616},
                {242, 0.294, 0.601},
                {242, 0.266, 0.561},
                {242, 0.240, 0.516, boss = 9016},
                {242, 0.280, 0.591},
                {242, 0.333, 0.620},
                {242, 0.353, 0.634},
                {242, 0.374, 0.661},
                {242, 0.394, 0.668},
                {242, 0.406, 0.660, to = 243},
                {243, 0.422, 0.940, from = 242},
                {243, 0.421, 0.899},
                {243, 0.439, 0.900},
                {243, 0.440, 0.870},
                {243, 0.462, 0.866},
                {243, 0.476, 0.815},
                {243, 0.423, 0.734},
                {243, 0.387, 0.758},
                {243, 0.387, 0.791},
                {243, 0.366, 0.792},
                {243, 0.365, 0.809},
                {243, 0.351, 0.817},
                {243, 0.351, 0.827},
                {243, 0.366, 0.830, boss = 9033},
                {243, 0.355, 0.823},
                {243, 0.355, 0.819},
                {243, 0.366, 0.814},
                {243, 0.364, 0.716},
                {243, 0.365, 0.650, boss = 8983},
                {243, 0.365, 0.692},
                {243, 0.399, 0.691},
                {243, 0.406, 0.685},
                {243, 0.474, 0.645},
                {243, 0.482, 0.617},
                {243, 0.468, 0.597, boss = 9537},
                {243, 0.487, 0.622, boss = 9543},
                {243, 0.476, 0.601},
                {243, 0.503, 0.665},
                {243, 0.521, 0.651},
                {243, 0.523, 0.637},
                {243, 0.511, 0.627},
                {243, 0.498, 0.609, boss = 9499},
                {243, 0.529, 0.646, boss = 9502, optional = true},
                {243, 0.523, 0.631},
                {243, 0.534, 0.615},
                {243, 0.542, 0.567},
                {243, 0.512, 0.526},
                {243, 0.529, 0.501},
                {243, 0.538, 0.488, boss = 9156},
                {243, 0.489, 0.408},
                {243, 0.507, 0.379},
                {243, 0.505, 0.354, boss = 8923},
                {243, 0.507, 0.325},
                {243, 0.499, 0.319},
                {243, 0.490, 0.304},
                {243, 0.511, 0.276},
                {243, 0.526, 0.254},
                {243, 0.537, 0.248, boss = 9039},
                {243, 0.561, 0.238},
                {243, 0.568, 0.240},
                {243, 0.576, 0.235},
                {243, 0.610, 0.184},
                {243, 0.625, 0.165},
                {243, 0.712, 0.165},
                {243, 0.712, 0.073},
                {243, 0.736, 0.089},
                {243, 0.738, 0.109},
                {243, 0.774, 0.110},
                {243, 0.815, 0.119, boss = 9938},
                {243, 0.850, 0.117},
                {243, 0.890, 0.117},
                {243, 0.892, 0.143},
                {243, 0.892, 0.161},
                {243, 0.912, 0.161},
                {243, 0.912, 0.144},
                {243, 0.874, 0.144},
                {243, 0.890, 0.102},
                {243, 0.891, 0.074},
                {243, 0.874, 0.074},
                {243, 0.874, 0.090},
                {243, 0.910, 0.090},
                {243, 0.912, 0.113},
                {243, 0.931, 0.103, boss = 8929},
                {243, 0.931, 0.128, boss = 9019},
            },
        },
        {
            key = "quest",
            name = "Quest",
            points = {
                {242, 0.333, 0.791, kind = "entrance"},
                {242, 0.350, 0.776},
                {242, 0.374, 0.763},
                {242, 0.395, 0.754},
                {242, 0.432, 0.759},
                {242, 0.450, 0.781},
                {242, 0.453, 0.800},
                {242, 0.460, 0.838},
                {242, 0.464, 0.866},
                {242, 0.471, 0.905},
                {242, 0.475, 0.934, boss = 9018},
                {242, 0.484, 0.972},
                {242, 0.500, 0.955},
                {242, 0.512, 0.926},
                {242, 0.516, 0.914},
                {242, 0.533, 0.927, side = 1},
                {242, 0.517, 0.910, side = 1},
                {242, 0.519, 0.889},
                {242, 0.515, 0.861},
                {242, 0.499, 0.867, kind = "npc", id = 9020, side = 2},
                {242, 0.513, 0.860, side = 2},
                {242, 0.508, 0.834},
                {242, 0.522, 0.816, kind = "npc", id = 9021},
                {242, 0.508, 0.832},
                {242, 0.487, 0.809},
                {242, 0.471, 0.774},
                {242, 0.465, 0.734},
                {242, 0.459, 0.680},
                {242, 0.462, 0.633},
                {242, 0.467, 0.599},
                {242, 0.482, 0.570},
                {242, 0.504, 0.563},
                {242, 0.520, 0.562},
                {242, 0.534, 0.568},
                {242, 0.534, 0.606, boss = 9319},
                {242, 0.561, 0.607},
                {242, 0.565, 0.631},
                {242, 0.564, 0.652},
                {242, 0.560, 0.667, boss = 9025},
                {242, 0.544, 0.702},
                {242, 0.523, 0.711},
                {242, 0.515, 0.701},
                {242, 0.513, 0.675},
                {242, 0.514, 0.635, boss = 9031},
                {242, 0.479, 0.636, to = 243},
                {243, 0.450, 0.920, from = 242},
                {243, 0.442, 0.918},
                {243, 0.441, 0.901},
                {243, 0.475, 0.900},
                {243, 0.478, 0.878},
                {243, 0.488, 0.859},
                {243, 0.503, 0.852},
                {243, 0.518, 0.854},
                {243, 0.526, 0.865},
                {243, 0.535, 0.878},
                {243, 0.539, 0.895},
                {243, 0.548, 0.897},
                {243, 0.569, 0.896},
                {243, 0.568, 0.840},
                {243, 0.566, 0.785},
                {243, 0.548, 0.770, kind = "npc", id = 222530},
                {242, 0.581, 0.288},
                {242, 0.565, 0.310, boss = 9017},
                {242, 0.597, 0.266},
                {242, 0.613, 0.242, boss = 9056},
                {242, 0.634, 0.212},
                {242, 0.672, 0.263},
                {242, 0.657, 0.285},
                {242, 0.655, 0.294, to = 243},
                {243, 0.595, 0.547, from = 242},
                {243, 0.609, 0.533},
                {243, 0.626, 0.506},
                {243, 0.660, 0.559},
                {243, 0.639, 0.587},
                {243, 0.620, 0.601},
                {243, 0.607, 0.600},
                {243, 0.592, 0.599},
                {243, 0.581, 0.630},
                {243, 0.588, 0.646},
                {243, 0.607, 0.673, boss = 9041},
                {243, 0.615, 0.690, kind = "item", id = 11309},
                {243, 0.583, 0.637},
                {243, 0.552, 0.643},
                {243, 0.526, 0.697},
                {243, 0.562, 0.735},
                {243, 0.564, 0.753},
                {243, 0.570, 0.912},
                {243, 0.570, 0.933},
                {243, 0.561, 0.932},
                {243, 0.555, 0.945, boss = 9024},
                {243, 0.546, 0.957, kind = "questend", id = 3802},
                {243, 0.562, 0.938},
                {243, 0.571, 0.939},
                {243, 0.568, 0.902},
                {243, 0.536, 0.902},
                {243, 0.535, 0.914},
                {243, 0.527, 0.933},
                {243, 0.517, 0.942},
                {243, 0.503, 0.944},
                {243, 0.495, 0.936},
                {243, 0.482, 0.927},
                {243, 0.474, 0.908},
                {243, 0.470, 0.902},
                {243, 0.436, 0.901},
                {243, 0.423, 0.900},
                {243, 0.422, 0.923},
                {243, 0.422, 0.940, to = 242},
                {242, 0.406, 0.660, from = 243},
                {242, 0.392, 0.668},
                {242, 0.368, 0.657},
                {242, 0.341, 0.625},
                {242, 0.330, 0.615},
                {242, 0.307, 0.608},
                {242, 0.287, 0.592},
                {242, 0.272, 0.571},
                {242, 0.265, 0.552},
                {242, 0.240, 0.516, boss = 9016},
                {242, 0.261, 0.550},
                {242, 0.269, 0.571},
                {242, 0.290, 0.597},
                {242, 0.320, 0.613},
                {242, 0.343, 0.631},
                {242, 0.364, 0.659},
                {242, 0.389, 0.664},
                {242, 0.406, 0.660, to = 243},
                {243, 0.422, 0.940, from = 242},
                {243, 0.420, 0.902},
                {243, 0.439, 0.897},
                {243, 0.444, 0.879},
                {243, 0.447, 0.868},
                {243, 0.461, 0.868},
                {243, 0.476, 0.816},
                {243, 0.423, 0.732},
                {243, 0.387, 0.759},
                {243, 0.386, 0.784},
                {243, 0.366, 0.791},
                {243, 0.366, 0.806},
                {243, 0.350, 0.814},
                {243, 0.351, 0.828},
                {243, 0.366, 0.830, boss = 9033},
                {243, 0.353, 0.825},
                {243, 0.353, 0.817},
                {243, 0.365, 0.811},
                {243, 0.366, 0.744},
                {243, 0.365, 0.722},
                {243, 0.366, 0.698},
                {243, 0.365, 0.676},
                {243, 0.365, 0.650, boss = 8983},
                {243, 0.366, 0.691},
                {243, 0.404, 0.690},
                {243, 0.406, 0.684},
                {243, 0.467, 0.653},
                {243, 0.475, 0.644},
                {243, 0.482, 0.617},
                {243, 0.478, 0.603},
                {243, 0.468, 0.597, boss = 9537},
                {243, 0.487, 0.622, boss = 9543},
                {243, 0.478, 0.606},
                {243, 0.501, 0.667},
                {243, 0.513, 0.662},
                {243, 0.522, 0.650},
                {243, 0.521, 0.635},
                {243, 0.512, 0.629},
                {243, 0.498, 0.609, boss = 9499},
                {243, 0.495, 0.666, kind = "npc", id = 9500},
                {243, 0.529, 0.646, boss = 9502, optional = true},
                {243, 0.523, 0.628},
                {243, 0.532, 0.618},
                {243, 0.533, 0.598},
                {243, 0.537, 0.580},
                {243, 0.541, 0.568},
                {243, 0.512, 0.528},
                {243, 0.527, 0.502},
                {243, 0.538, 0.488, boss = 9156},
                {243, 0.532, 0.467},
                {243, 0.487, 0.404},
                {243, 0.496, 0.394},
                {243, 0.508, 0.377},
                {243, 0.505, 0.354, boss = 8923},
                {243, 0.514, 0.340},
                {243, 0.499, 0.316},
                {243, 0.492, 0.307},
                {243, 0.496, 0.295},
                {243, 0.512, 0.274},
                {243, 0.520, 0.262},
                {243, 0.537, 0.248, boss = 9039},
                {243, 0.554, 0.234},
                {243, 0.567, 0.242},
                {243, 0.576, 0.233},
                {243, 0.588, 0.220},
                {243, 0.610, 0.184},
                {243, 0.618, 0.169},
                {243, 0.717, 0.168},
                {243, 0.712, 0.065},
                {243, 0.730, 0.098},
                {243, 0.743, 0.109},
                {243, 0.756, 0.109},
                {243, 0.815, 0.119, boss = 9938},
                {243, 0.844, 0.118},
                {243, 0.859, 0.117},
                {243, 0.874, 0.124},
                {243, 0.887, 0.128},
                {243, 0.892, 0.143},
                {243, 0.892, 0.156},
                {243, 0.913, 0.157},
                {243, 0.914, 0.144},
                {243, 0.897, 0.143},
                {243, 0.888, 0.101},
                {243, 0.888, 0.076},
                {243, 0.875, 0.076},
                {243, 0.874, 0.089},
                {243, 0.900, 0.088},
                {243, 0.904, 0.108},
                {243, 0.931, 0.103, boss = 8929},
                {243, 0.931, 0.128, boss = 9019},
            },
        },
        {
            key = "lava",
            name = "Lava Run",
            points = {
                {242, 0.333, 0.791, kind = "entrance"},
                {242, 0.343, 0.776},
                {242, 0.359, 0.774},
                {242, 0.362, 0.755},
                {242, 0.359, 0.723},
                {242, 0.359, 0.698},
                {242, 0.364, 0.670},
                {242, 0.368, 0.662},
                {242, 0.385, 0.661},
                {242, 0.401, 0.670},
                {242, 0.406, 0.660, to = 243},
                {243, 0.422, 0.940, from = 242},
                {243, 0.423, 0.924},
                {243, 0.421, 0.900},
                {243, 0.436, 0.900},
                {243, 0.445, 0.889},
                {243, 0.445, 0.869},
                {243, 0.461, 0.867},
                {243, 0.476, 0.815},
                {243, 0.455, 0.781},
                {243, 0.459, 0.772},
                {242, 0.456, 0.486},
                {242, 0.485, 0.433},
                {242, 0.533, 0.360},
                {242, 0.565, 0.310, boss = 9017},
                {242, 0.546, 0.307},
                {242, 0.528, 0.291},
                {243, 0.549, 0.588},
                {243, 0.545, 0.569},
                {243, 0.574, 0.509},
                {243, 0.580, 0.468},
                {243, 0.543, 0.400},
                {243, 0.533, 0.372},
                {243, 0.533, 0.353},
                {243, 0.536, 0.338},
                {243, 0.553, 0.324},
                {243, 0.574, 0.321},
                {243, 0.606, 0.319},
                {243, 0.626, 0.309},
                {243, 0.640, 0.289},
                {243, 0.639, 0.269},
                {243, 0.631, 0.255},
                {243, 0.621, 0.258},
                {243, 0.611, 0.261},
                {243, 0.600, 0.250},
                {243, 0.583, 0.226},
                {243, 0.610, 0.181},
                {243, 0.624, 0.163},
                {243, 0.716, 0.163},
                {243, 0.712, 0.071},
                {243, 0.732, 0.083},
                {243, 0.739, 0.102},
                {243, 0.755, 0.107},
                {243, 0.815, 0.119, boss = 9938},
                {243, 0.852, 0.117},
                {243, 0.884, 0.118},
                {243, 0.892, 0.132},
                {243, 0.892, 0.159},
                {243, 0.910, 0.162},
                {243, 0.912, 0.146},
                {243, 0.876, 0.145},
                {243, 0.878, 0.126},
                {243, 0.892, 0.101},
                {243, 0.892, 0.076},
                {243, 0.876, 0.074},
                {243, 0.876, 0.088},
                {243, 0.908, 0.088},
                {243, 0.908, 0.111},
                {243, 0.931, 0.103, boss = 8929},
                {243, 0.931, 0.128, boss = 9019},
            },
        },
    },
    [389] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {213, 0.611, 0.072, kind = "entrance"},
                {213, 0.642, 0.072},
                {213, 0.671, 0.085},
                {213, 0.682, 0.110},
                {213, 0.662, 0.184},
                {213, 0.661, 0.242},
                {213, 0.662, 0.325},
                {213, 0.654, 0.419},
                {213, 0.662, 0.480},
                {213, 0.663, 0.565},
                {213, 0.665, 0.584},
                {213, 0.653, 0.601},
                {213, 0.654, 0.626},
                {213, 0.674, 0.650},
                {213, 0.676, 0.668},
                {213, 0.653, 0.665},
                {213, 0.634, 0.652},
                {213, 0.625, 0.625},
                {213, 0.623, 0.586},
                {213, 0.627, 0.541},
                {213, 0.619, 0.502},
                {213, 0.610, 0.450},
                {213, 0.605, 0.421},
                {213, 0.610, 0.386},
                {213, 0.588, 0.380},
                {213, 0.557, 0.380, boss = 11517},
                {213, 0.593, 0.380},
                {213, 0.612, 0.380},
                {213, 0.608, 0.414},
                {213, 0.614, 0.480},
                {213, 0.622, 0.529},
                {213, 0.627, 0.551},
                {213, 0.622, 0.616},
                {213, 0.628, 0.650},
                {213, 0.640, 0.661},
                {213, 0.664, 0.669},
                {213, 0.679, 0.669},
                {213, 0.679, 0.680},
                {213, 0.637, 0.698},
                {213, 0.610, 0.687},
                {213, 0.601, 0.652},
                {213, 0.600, 0.557},
                {213, 0.605, 0.508},
                {213, 0.594, 0.419},
                {213, 0.597, 0.392},
                {213, 0.604, 0.347},
                {213, 0.592, 0.313},
                {213, 0.562, 0.307},
                {213, 0.541, 0.313},
                {213, 0.526, 0.358},
                {213, 0.516, 0.403},
                {213, 0.506, 0.446},
                {213, 0.498, 0.473},
                {213, 0.469, 0.486},
                {213, 0.445, 0.479},
                {213, 0.408, 0.462},
                {213, 0.402, 0.481},
                {213, 0.410, 0.554},
                {213, 0.406, 0.574, boss = 11520},
                {213, 0.391, 0.571},
                {213, 0.359, 0.558},
                {213, 0.335, 0.547},
                {213, 0.327, 0.644},
                {213, 0.320, 0.684},
                {213, 0.311, 0.714},
                {213, 0.310, 0.745},
                {213, 0.318, 0.773},
                {213, 0.322, 0.798},
                {213, 0.338, 0.840, boss = 11518},
                {213, 0.309, 0.760},
                {213, 0.304, 0.715},
                {213, 0.298, 0.681},
                {213, 0.280, 0.661},
                {213, 0.274, 0.707},
                {213, 0.275, 0.735},
                {213, 0.270, 0.764},
                {213, 0.266, 0.809},
                {213, 0.271, 0.829},
                {213, 0.285, 0.862},
                {213, 0.302, 0.877},
                {213, 0.326, 0.902},
                {213, 0.345, 0.907},
                {213, 0.384, 0.907},
                {213, 0.403, 0.895},
                {213, 0.422, 0.857, boss = 11519},
            },
        },
        {
            key = "quest_run",
            name = "Quest Run",
            points = {
                {213, 0.611, 0.072, kind = "entrance"},
                {213, 0.632, 0.074},
                {213, 0.645, 0.077},
                {213, 0.666, 0.087},
                {213, 0.677, 0.101},
                {213, 0.692, 0.123},
                {213, 0.667, 0.147},
                {213, 0.657, 0.165},
                {213, 0.662, 0.186},
                {213, 0.659, 0.245},
                {213, 0.662, 0.306},
                {213, 0.660, 0.356},
                {213, 0.654, 0.409},
                {213, 0.657, 0.451},
                {213, 0.662, 0.496},
                {213, 0.663, 0.525},
                {213, 0.664, 0.568},
                {213, 0.664, 0.583},
                {213, 0.654, 0.600},
                {213, 0.653, 0.622},
                {213, 0.666, 0.634},
                {213, 0.696, 0.632},
                {213, 0.702, 0.659},
                {213, 0.723, 0.660},
                {213, 0.668, 0.669},
                {213, 0.638, 0.657},
                {213, 0.629, 0.633},
                {213, 0.622, 0.605},
                {213, 0.627, 0.570},
                {213, 0.626, 0.541},
                {213, 0.619, 0.503},
                {213, 0.610, 0.448},
                {213, 0.604, 0.420},
                {213, 0.608, 0.385},
                {213, 0.586, 0.378},
                {213, 0.578, 0.378, kind = "npc", id = 11834},
                {213, 0.557, 0.380, boss = 11517},
                {213, 0.587, 0.381},
                {213, 0.611, 0.388},
                {213, 0.606, 0.420},
                {213, 0.614, 0.482},
                {213, 0.620, 0.522},
                {213, 0.628, 0.542},
                {213, 0.624, 0.601},
                {213, 0.624, 0.637},
                {213, 0.633, 0.653},
                {213, 0.653, 0.668},
                {213, 0.679, 0.671},
                {213, 0.679, 0.680},
                {213, 0.652, 0.694},
                {213, 0.629, 0.700},
                {213, 0.608, 0.685},
                {213, 0.600, 0.646},
                {213, 0.600, 0.591},
                {213, 0.601, 0.547},
                {213, 0.599, 0.475},
                {213, 0.595, 0.422},
                {213, 0.594, 0.399},
                {213, 0.604, 0.352},
                {213, 0.596, 0.322},
                {213, 0.580, 0.308},
                {213, 0.549, 0.305},
                {213, 0.533, 0.318},
                {213, 0.522, 0.344},
                {213, 0.519, 0.382},
                {213, 0.512, 0.421},
                {213, 0.503, 0.457},
                {213, 0.489, 0.479},
                {213, 0.465, 0.487},
                {213, 0.414, 0.464},
                {213, 0.404, 0.470},
                {213, 0.402, 0.488},
                {213, 0.409, 0.553},
                {213, 0.406, 0.574, boss = 11520},
                {213, 0.392, 0.571},
                {213, 0.368, 0.561},
                {213, 0.349, 0.554},
                {213, 0.330, 0.539},
                {213, 0.322, 0.552},
                {213, 0.331, 0.565},
                {213, 0.328, 0.635},
                {213, 0.319, 0.644},
                {213, 0.314, 0.661},
                {213, 0.331, 0.684},
                {213, 0.317, 0.687},
                {213, 0.309, 0.713},
                {213, 0.310, 0.740},
                {213, 0.316, 0.774},
                {213, 0.319, 0.803},
                {213, 0.338, 0.840, boss = 11518},
                {213, 0.363, 0.831},
                {213, 0.337, 0.794},
                {213, 0.304, 0.716},
                {213, 0.296, 0.673},
                {213, 0.280, 0.660},
                {213, 0.268, 0.678},
                {213, 0.269, 0.709},
                {213, 0.277, 0.730},
                {213, 0.272, 0.763},
                {213, 0.265, 0.795},
                {213, 0.265, 0.825},
                {213, 0.256, 0.839},
                {213, 0.258, 0.859},
                {213, 0.270, 0.872},
                {213, 0.287, 0.864},
                {213, 0.303, 0.878},
                {213, 0.318, 0.894},
                {213, 0.336, 0.907},
                {213, 0.358, 0.908},
                {213, 0.381, 0.909},
                {213, 0.404, 0.898},
                {213, 0.422, 0.857, boss = 11519},
            },
        },
    },
    [16611] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {2999, 0.612, 0.216, kind = "entrance"},
                {2999, 0.629, 0.214},
                {2999, 0.628, 0.260},
                {2999, 0.642, 0.261},
                {2999, 0.643, 0.235},
                {2999, 0.670, 0.243},
                {2999, 0.695, 0.250},
                {2999, 0.704, 0.271},
                {2999, 0.704, 0.334},
                {2999, 0.697, 0.366},
                {2999, 0.695, 0.400},
                {2999, 0.696, 0.432},
                {2999, 0.704, 0.499, boss = 250483},
                {2999, 0.685, 0.468},
                {2999, 0.665, 0.464},
                {2999, 0.657, 0.473},
                {2999, 0.673, 0.494},
                {2999, 0.664, 0.495, kind = "item", id = 275521},
                {2999, 0.653, 0.511},
                {2999, 0.632, 0.517},
                {2999, 0.614, 0.551},
                {2999, 0.584, 0.584},
                {2999, 0.566, 0.596, kind = "item", id = 275521},
                {2999, 0.606, 0.572},
                {2999, 0.621, 0.566},
                {2999, 0.633, 0.583},
                {2999, 0.635, 0.629},
                {2999, 0.631, 0.664},
                {2999, 0.606, 0.696, boss = 250660},
                {2999, 0.632, 0.684},
                {2999, 0.670, 0.713},
                {2999, 0.679, 0.734},
                {2999, 0.664, 0.761},
                {2999, 0.649, 0.789},
                {2999, 0.629, 0.806},
                {2999, 0.613, 0.822},
                {2999, 0.560, 0.831},
                {2999, 0.539, 0.834},
                {2999, 0.523, 0.803},
                {2999, 0.518, 0.768},
                {2999, 0.510, 0.725},
                {2999, 0.492, 0.692},
                {2999, 0.468, 0.683},
                {2999, 0.444, 0.684},
                {2999, 0.417, 0.643},
                {2999, 0.382, 0.642},
                {2999, 0.362, 0.631},
                {2999, 0.367, 0.648},
                {2999, 0.382, 0.670, boss = 256035},
                {2999, 0.377, 0.628},
                {2999, 0.356, 0.620},
                {2999, 0.344, 0.579, boss = 255699},
                {2999, 0.360, 0.616},
                {2999, 0.380, 0.618},
                {2999, 0.393, 0.629},
                {2999, 0.419, 0.630},
                {2999, 0.422, 0.613},
                {2999, 0.422, 0.560},
                {2999, 0.419, 0.536},
                {2999, 0.406, 0.534, boss = 250631},
                {2999, 0.388, 0.514},
                {2999, 0.378, 0.496},
                {2999, 0.370, 0.493, kind = "item", id = 275521},
                {2999, 0.377, 0.482},
                {2999, 0.378, 0.385},
                {2999, 0.387, 0.379},
                {2999, 0.387, 0.329},
                {2999, 0.387, 0.308},
                {2999, 0.395, 0.293},
                {2999, 0.372, 0.232},
                {2999, 0.347, 0.207, kind = "item", id = 275521},
                {2999, 0.383, 0.241},
                {2999, 0.404, 0.425, boss = 256097},
                {2999, 0.412, 0.313},
                {2999, 0.431, 0.314},
                {2999, 0.433, 0.290, kind = "item", id = 275521},
                {2999, 0.417, 0.353},
                {2999, 0.415, 0.385},
                {2999, 0.414, 0.426},
                {2999, 0.433, 0.433},
                {2999, 0.452, 0.440},
                {2999, 0.454, 0.490},
                {2999, 0.453, 0.525},
                {2999, 0.455, 0.553},
                {2999, 0.460, 0.576},
                {2999, 0.463, 0.623, boss = 250657},
            },
        },
    },
    [16919] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {3065, 0.511, 0.948, kind = "entrance"},
                {3065, 0.511, 0.875},
                {3065, 0.510, 0.780},
                {3065, 0.594, 0.780},
                {3065, 0.591, 0.715},
                {3065, 0.532, 0.716},
                {3065, 0.509, 0.666, boss = 261306},
                {3065, 0.551, 0.626},
                {3065, 0.583, 0.622},
                {3065, 0.601, 0.669},
                {3065, 0.640, 0.669},
                {3065, 0.682, 0.664},
                {3065, 0.692, 0.641},
                {3065, 0.694, 0.589},
                {3065, 0.692, 0.544},
                {3065, 0.717, 0.465, boss = 261316},
                {3065, 0.668, 0.500},
                {3065, 0.607, 0.512},
                {3065, 0.567, 0.518},
                {3065, 0.509, 0.516, boss = 261311},
                {3065, 0.510, 0.437},
                {3065, 0.509, 0.230},
                {3065, 0.510, 0.167, boss = 261319},
            },
        },
        {
            key = "quest_run",
            name = "Quest Run",
            points = {
                {3065, 0.511, 0.948, kind = "entrance"},
                {3065, 0.511, 0.880},
                {3065, 0.492, 0.860},
                {3065, 0.494, 0.780},
                {3065, 0.428, 0.779},
                {3065, 0.427, 0.681},
                {3065, 0.428, 0.640, kind = "queststart", id = 96395},
                {3065, 0.436, 0.621},
                {3065, 0.468, 0.619},
                {3065, 0.484, 0.639},
                {3065, 0.509, 0.666, boss = 261306},
                {3065, 0.543, 0.648},
                {3065, 0.553, 0.623},
                {3065, 0.586, 0.622},
                {3065, 0.606, 0.667},
                {3065, 0.636, 0.667},
                {3065, 0.682, 0.664},
                {3065, 0.692, 0.634},
                {3065, 0.694, 0.571},
                {3065, 0.697, 0.520},
                {3065, 0.717, 0.465, boss = 261316},
                {3065, 0.685, 0.482},
                {3065, 0.647, 0.504},
                {3065, 0.588, 0.516},
                {3065, 0.544, 0.519},
                {3065, 0.509, 0.516, boss = 261311},
                {3065, 0.510, 0.473},
                {3065, 0.509, 0.402},
                {3065, 0.509, 0.304},
                {3065, 0.510, 0.167, boss = 261319},
            },
        },
    },
    [900004] = {
        {
            key = "full",
            name = "Full Run",
            points = {
                {900004, 0.184, 0.741, kind = "entrance"},
                {900004, 0.202, 0.656},
                {900004, 0.267, 0.583},
                {900004, 0.335, 0.544},
                {900004, 0.390, 0.542},
                {900004, 0.389, 0.649, boss = 247412},
                {900004, 0.424, 0.701, boss = 247206},
                {900004, 0.444, 0.631},
                {900004, 0.469, 0.573},
                {900004, 0.495, 0.551},
                {900004, 0.530, 0.555},
                {900004, 0.552, 0.587},
                {900004, 0.555, 0.632},
                {900004, 0.565, 0.681},
                {900004, 0.575, 0.727},
                {900004, 0.607, 0.772},
                {900004, 0.646, 0.815},
                {900004, 0.719, 0.854, boss = 269104},
                {900004, 0.702, 0.764, boss = 247198},
                {900004, 0.653, 0.640},
                {900004, 0.633, 0.581},
                {900004, 0.636, 0.480},
                {900004, 0.667, 0.405},
                {900004, 0.711, 0.328, to = 900004002},
                {900004002, 0.792, 0.614, from = 900004},
                {900004002, 0.766, 0.522},
                {900004002, 0.756, 0.426},
                {900004002, 0.754, 0.325},
                {900004002, 0.715, 0.269, boss = 247195},
                {900004002, 0.650, 0.262, boss = 250034},
                {900004002, 0.607, 0.342},
                {900004002, 0.612, 0.453},
                {900004002, 0.647, 0.555},
                {900004002, 0.683, 0.610},
                {900004002, 0.689, 0.689},
                {900004002, 0.658, 0.749},
                {900004002, 0.625, 0.780},
                {900004002, 0.579, 0.792, to = 900004},
                {900004, 0.493, 0.335, from = 900004002},
                {900004, 0.454, 0.374},
                {900004, 0.434, 0.464},
                {900004, 0.444, 0.526},
                {900004, 0.547, 0.542},
                {900004, 0.601, 0.546},
                {900004, 0.694, 0.545},
                {900004, 0.735, 0.545},
                {900004, 0.787, 0.513, to = 900004003},
                {900004003, 0.321, 0.906, from = 900004},
                {900004003, 0.320, 0.850},
                {900004003, 0.275, 0.861},
                {900004003, 0.251, 0.873},
                {900004003, 0.226, 0.875},
                {900004003, 0.190, 0.863},
                {900004003, 0.172, 0.815},
                {900004003, 0.165, 0.768},
                {900004003, 0.152, 0.701},
                {900004003, 0.106, 0.636},
                {900004003, 0.117, 0.587},
                {900004003, 0.154, 0.574},
                {900004003, 0.194, 0.602},
                {900004003, 0.224, 0.643},
                {900004003, 0.241, 0.661},
                {900004003, 0.265, 0.672},
                {900004003, 0.323, 0.669},
                {900004003, 0.357, 0.637},
                {900004003, 0.368, 0.602},
                {900004003, 0.364, 0.517},
                {900004003, 0.436, 0.471},
                {900004003, 0.484, 0.419},
                {900004003, 0.519, 0.378},
                {900004003, 0.586, 0.351, boss = 247231},
                {900004003, 0.515, 0.389},
                {900004003, 0.455, 0.457},
                {900004003, 0.384, 0.509},
                {900004003, 0.361, 0.510},
                {900004003, 0.354, 0.484},
                {900004003, 0.344, 0.441},
                {900004003, 0.350, 0.403},
                {900004003, 0.352, 0.335},
                {900004003, 0.338, 0.306},
                {900004003, 0.313, 0.299, to = 900004004},
                {900004004, 0.850, 0.302, from = 900004003},
                {900004004, 0.835, 0.309},
                {900004004, 0.823, 0.248},
                {900004004, 0.797, 0.248},
                {900004004, 0.766, 0.264},
                {900004004, 0.740, 0.291},
                {900004004, 0.720, 0.287},
                {900004004, 0.700, 0.252},
                {900004004, 0.682, 0.190},
                {900004004, 0.667, 0.156},
                {900004004, 0.645, 0.152},
                {900004004, 0.625, 0.166},
                {900004004, 0.609, 0.210},
                {900004004, 0.603, 0.265},
                {900004004, 0.603, 0.299},
                {900004004, 0.488, 0.316},
                {900004004, 0.448, 0.363, boss = 247209},
                {900004004, 0.415, 0.448},
                {900004004, 0.383, 0.571},
                {900004004, 0.379, 0.638},
                {900004004, 0.396, 0.675},
                {900004004, 0.424, 0.715},
                {900004004, 0.443, 0.736},
                {900004004, 0.439, 0.785},
                {900004004, 0.436, 0.842},
                {900004004, 0.461, 0.869},
                {900004004, 0.507, 0.881},
                {900004004, 0.524, 0.873},
                {900004004, 0.565, 0.776},
                {900004004, 0.587, 0.730},
                {900004004, 0.613, 0.702},
                {900004004, 0.655, 0.675, to = 900004005},
                {900004005, 0.363, 0.765, from = 900004004},
                {900004005, 0.398, 0.765},
                {900004005, 0.445, 0.720},
                {900004005, 0.487, 0.704},
                {900004005, 0.555, 0.691},
                {900004005, 0.580, 0.639},
                {900004005, 0.544, 0.550, boss = 269111},
                {900004005, 0.505, 0.509},
                {900004005, 0.491, 0.435},
                {900004005, 0.559, 0.348, boss = 247207},
                {900004005, 0.652, 0.330, to = 900004006},
                {900004006, 0.355, 0.310, from = 900004005},
                {900004006, 0.395, 0.354},
                {900004006, 0.536, 0.489},
                {900004006, 0.595, 0.553},
                {900004006, 0.638, 0.587, boss = 247234},
            },
        },
    },
}
