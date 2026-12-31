local _, MapUtils = ...
if MapUtils.AddMap3DBlock == nil then return end

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "teld_nw",
	["tx0"] = 25,
	["ty0"] = 9,
	["span"] = 4,
	["grid"] = 4,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[6] = "t4nw_b_2_1", [7] = "t4nw_b_3_1", [9] = "t4nw_b_1_2", [10] = "t4nw_b_2_2", [11] = "t4nw_b_3_2", [13] = "t4nw_b_1_3", [14] = "t4nw_b_2_3", [15] = "t4nw_b_3_3"},
	["roofs"] = {[9] = "t4nw_r_1_2", [10] = "t4nw_r_2_2", [11] = "t4nw_r_3_2", [13] = "t4nw_r_1_3", [14] = "t4nw_r_2_3", [15] = "t4nw_r_3_3"},
	["trees"] = {[9] = "t4nw_t_1_2", [10] = "t4nw_t_2_2", [11] = "t4nw_t_3_2", [13] = "t4nw_t_1_3", [14] = "t4nw_t_2_3", [15] = "t4nw_t_3_3"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "teld_ne",
	["tx0"] = 29,
	["ty0"] = 9,
	["span"] = 4,
	["grid"] = 4,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[3] = "t4ne_b_3_0", [4] = "t4ne_b_0_1", [5] = "t4ne_b_1_1", [6] = "t4ne_b_2_1", [7] = "t4ne_b_3_1", [8] = "t4ne_b_0_2", [9] = "t4ne_b_1_2", [10] = "t4ne_b_2_2", [11] = "t4ne_b_3_2", [12] = "t4ne_b_0_3", [13] = "t4ne_b_1_3", [14] = "t4ne_b_2_3", [15] = "t4ne_b_3_3"},
	["roofs"] = {[6] = "t4ne_r_2_1", [7] = "t4ne_r_3_1", [8] = "t4ne_r_0_2", [9] = "t4ne_r_1_2", [11] = "t4ne_r_3_2", [12] = "t4ne_r_0_3", [13] = "t4ne_r_1_3"},
	["trees"] = {[4] = "t4ne_t_0_1", [5] = "t4ne_t_1_1", [6] = "t4ne_t_2_1", [7] = "t4ne_t_3_1", [8] = "t4ne_t_0_2", [9] = "t4ne_t_1_2", [11] = "t4ne_t_3_2", [12] = "t4ne_t_0_3", [13] = "t4ne_t_1_3", [14] = "t4ne_t_2_3", [15] = "t4ne_t_3_3"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "teld_sw",
	["tx0"] = 25,
	["ty0"] = 13,
	["span"] = 4,
	["grid"] = 4,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "t4sw_b_0_0", [1] = "t4sw_b_1_0", [2] = "t4sw_b_2_0", [3] = "t4sw_b_3_0", [5] = "t4sw_b_1_1", [6] = "t4sw_b_2_1", [7] = "t4sw_b_3_1", [8] = "t4sw_b_0_2", [9] = "t4sw_b_1_2", [10] = "t4sw_b_2_2", [11] = "t4sw_b_3_2", [12] = "t4sw_b_0_3", [13] = "t4sw_b_1_3", [14] = "t4sw_b_2_3", [15] = "t4sw_b_3_3"},
	["roofs"] = {[1] = "t4sw_r_1_0", [2] = "t4sw_r_2_0", [3] = "t4sw_r_3_0", [5] = "t4sw_r_1_1", [6] = "t4sw_r_2_1", [7] = "t4sw_r_3_1", [11] = "t4sw_r_3_2", [14] = "t4sw_r_2_3", [15] = "t4sw_r_3_3"},
	["trees"] = {[1] = "t4sw_t_1_0", [2] = "t4sw_t_2_0", [3] = "t4sw_t_3_0", [5] = "t4sw_t_1_1", [6] = "t4sw_t_2_1", [7] = "t4sw_t_3_1", [10] = "t4sw_t_2_2", [11] = "t4sw_t_3_2", [14] = "t4sw_t_2_3", [15] = "t4sw_t_3_3"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "teld_se",
	["tx0"] = 29,
	["ty0"] = 13,
	["span"] = 4,
	["grid"] = 4,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "t4se_b_0_0", [1] = "t4se_b_1_0", [2] = "t4se_b_2_0", [3] = "t4se_b_3_0", [4] = "t4se_b_0_1", [5] = "t4se_b_1_1", [6] = "t4se_b_2_1", [7] = "t4se_b_3_1", [8] = "t4se_b_0_2", [9] = "t4se_b_1_2", [10] = "t4se_b_2_2", [11] = "t4se_b_3_2", [12] = "t4se_b_0_3", [13] = "t4se_b_1_3", [14] = "t4se_b_2_3", [15] = "t4se_b_3_3"},
	["roofs"] = {[0] = "t4se_r_0_0", [1] = "t4se_r_1_0", [2] = "t4se_r_2_0", [3] = "t4se_r_3_0", [4] = "t4se_r_0_1", [5] = "t4se_r_1_1", [7] = "t4se_r_3_1", [10] = "t4se_r_2_2", [11] = "t4se_r_3_2", [12] = "t4se_r_0_3", [13] = "t4se_r_1_3"},
	["trees"] = {[0] = "t4se_t_0_0", [1] = "t4se_t_1_0", [2] = "t4se_t_2_0", [3] = "t4se_t_3_0", [4] = "t4se_t_0_1", [5] = "t4se_t_1_1", [6] = "t4se_t_2_1", [7] = "t4se_t_3_1", [8] = "t4se_t_0_2", [9] = "t4se_t_1_2", [10] = "t4se_t_2_2", [11] = "t4se_t_3_2", [12] = "t4se_t_0_3", [13] = "t4se_t_1_3"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_24_24",
	["tx0"] = 24,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_24_24_b_0_0", [1] = "ek_24_24_b_1_0", [2] = "ek_24_24_b_0_1", [3] = "ek_24_24_b_1_1"},
	["roofs"] = {[0] = "ek_24_24_r_0_0", [1] = "ek_24_24_r_1_0", [2] = "ek_24_24_r_0_1", [3] = "ek_24_24_r_1_1"},
	["trees"] = {[0] = "ek_24_24_t_0_0", [1] = "ek_24_24_t_1_0", [2] = "ek_24_24_t_0_1", [3] = "ek_24_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_24_32",
	["tx0"] = 24,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_24_32_b_0_0", [1] = "ek_24_32_b_1_0", [2] = "ek_24_32_b_0_1", [3] = "ek_24_32_b_1_1"},
	["roofs"] = {[0] = "ek_24_32_r_0_0", [1] = "ek_24_32_r_1_0", [2] = "ek_24_32_r_0_1", [3] = "ek_24_32_r_1_1"},
	["trees"] = {[0] = "ek_24_32_t_0_0", [1] = "ek_24_32_t_1_0", [2] = "ek_24_32_t_0_1", [3] = "ek_24_32_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_24_40",
	["tx0"] = 24,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[1] = "ek_24_40_b_1_0", [3] = "ek_24_40_b_1_1"},
	["roofs"] = {[1] = "ek_24_40_r_1_0", [3] = "ek_24_40_r_1_1"},
	["trees"] = {[1] = "ek_24_40_t_1_0", [3] = "ek_24_40_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_24_48",
	["tx0"] = 24,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_24_48_b_0_0", [1] = "ek_24_48_b_1_0", [2] = "ek_24_48_b_0_1", [3] = "ek_24_48_b_1_1"},
	["roofs"] = {[0] = "ek_24_48_r_0_0", [1] = "ek_24_48_r_1_0", [3] = "ek_24_48_r_1_1"},
	["trees"] = {[0] = "ek_24_48_t_0_0", [1] = "ek_24_48_t_1_0", [2] = "ek_24_48_t_0_1", [3] = "ek_24_48_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_24_56",
	["tx0"] = 24,
	["ty0"] = 56,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_24_56_b_0_0", [1] = "ek_24_56_b_1_0", [3] = "ek_24_56_b_1_1"},
	["roofs"] = {[0] = "ek_24_56_r_0_0", [1] = "ek_24_56_r_1_0", [3] = "ek_24_56_r_1_1"},
	["trees"] = {[0] = "ek_24_56_t_0_0", [1] = "ek_24_56_t_1_0", [3] = "ek_24_56_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_16",
	["tx0"] = 32,
	["ty0"] = 16,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[3] = "ek_32_16_b_1_1"},
	["trees"] = {[3] = "ek_32_16_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_24",
	["tx0"] = 32,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_32_24_b_0_0", [1] = "ek_32_24_b_1_0", [2] = "ek_32_24_b_0_1", [3] = "ek_32_24_b_1_1"},
	["roofs"] = {[0] = "ek_32_24_r_0_0", [1] = "ek_32_24_r_1_0", [2] = "ek_32_24_r_0_1", [3] = "ek_32_24_r_1_1"},
	["trees"] = {[0] = "ek_32_24_t_0_0", [1] = "ek_32_24_t_1_0", [2] = "ek_32_24_t_0_1", [3] = "ek_32_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_32",
	["tx0"] = 32,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_32_32_b_0_0", [1] = "ek_32_32_b_1_0", [2] = "ek_32_32_b_0_1", [3] = "ek_32_32_b_1_1"},
	["roofs"] = {[0] = "ek_32_32_r_0_0", [1] = "ek_32_32_r_1_0", [2] = "ek_32_32_r_0_1", [3] = "ek_32_32_r_1_1"},
	["trees"] = {[0] = "ek_32_32_t_0_0", [1] = "ek_32_32_t_1_0", [2] = "ek_32_32_t_0_1", [3] = "ek_32_32_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_40",
	["tx0"] = 32,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_32_40_b_0_0", [1] = "ek_32_40_b_1_0", [2] = "ek_32_40_b_0_1", [3] = "ek_32_40_b_1_1"},
	["roofs"] = {[0] = "ek_32_40_r_0_0", [1] = "ek_32_40_r_1_0", [2] = "ek_32_40_r_0_1", [3] = "ek_32_40_r_1_1"},
	["trees"] = {[0] = "ek_32_40_t_0_0", [1] = "ek_32_40_t_1_0", [2] = "ek_32_40_t_0_1", [3] = "ek_32_40_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_48",
	["tx0"] = 32,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_32_48_b_0_0", [1] = "ek_32_48_b_1_0", [2] = "ek_32_48_b_0_1", [3] = "ek_32_48_b_1_1"},
	["roofs"] = {[0] = "ek_32_48_r_0_0", [1] = "ek_32_48_r_1_0", [2] = "ek_32_48_r_0_1", [3] = "ek_32_48_r_1_1"},
	["trees"] = {[0] = "ek_32_48_t_0_0", [1] = "ek_32_48_t_1_0", [2] = "ek_32_48_t_0_1", [3] = "ek_32_48_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_32_56",
	["tx0"] = 32,
	["ty0"] = 56,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_32_56_b_0_0", [1] = "ek_32_56_b_1_0", [2] = "ek_32_56_b_0_1"},
	["roofs"] = {[0] = "ek_32_56_r_0_0", [1] = "ek_32_56_r_1_0"},
	["trees"] = {[0] = "ek_32_56_t_0_0", [1] = "ek_32_56_t_1_0", [2] = "ek_32_56_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_40_16",
	["tx0"] = 40,
	["ty0"] = 16,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[2] = "ek_40_16_b_0_1"},
	["trees"] = {[2] = "ek_40_16_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_40_24",
	["tx0"] = 40,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_40_24_b_0_0", [1] = "ek_40_24_b_1_0", [2] = "ek_40_24_b_0_1", [3] = "ek_40_24_b_1_1"},
	["roofs"] = {[0] = "ek_40_24_r_0_0", [1] = "ek_40_24_r_1_0", [2] = "ek_40_24_r_0_1", [3] = "ek_40_24_r_1_1"},
	["trees"] = {[0] = "ek_40_24_t_0_0", [1] = "ek_40_24_t_1_0", [2] = "ek_40_24_t_0_1", [3] = "ek_40_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_40_32",
	["tx0"] = 40,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_40_32_b_0_0", [2] = "ek_40_32_b_0_1"},
	["roofs"] = {[0] = "ek_40_32_r_0_0", [2] = "ek_40_32_r_0_1"},
	["trees"] = {[0] = "ek_40_32_t_0_0", [2] = "ek_40_32_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_40_40",
	["tx0"] = 40,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_40_40_b_0_0", [2] = "ek_40_40_b_0_1", [3] = "ek_40_40_b_1_1"},
	["roofs"] = {[0] = "ek_40_40_r_0_0", [2] = "ek_40_40_r_0_1"},
	["trees"] = {[0] = "ek_40_40_t_0_0", [2] = "ek_40_40_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "ek_40_48",
	["tx0"] = 40,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "ek_40_48_b_0_0", [2] = "ek_40_48_b_0_1"},
	["roofs"] = {[0] = "ek_40_48_r_0_0", [2] = "ek_40_48_r_0_1"},
	["trees"] = {[0] = "ek_40_48_t_0_0", [2] = "ek_40_48_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_24_16",
	["tx0"] = 24,
	["ty0"] = 16,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[1] = "kal_24_16_b_1_0", [3] = "kal_24_16_b_1_1"},
	["roofs"] = {[1] = "kal_24_16_r_1_0", [3] = "kal_24_16_r_1_1"},
	["trees"] = {[1] = "kal_24_16_t_1_0", [3] = "kal_24_16_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_24_24",
	["tx0"] = 24,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_24_24_b_0_0", [1] = "kal_24_24_b_1_0", [2] = "kal_24_24_b_0_1", [3] = "kal_24_24_b_1_1"},
	["roofs"] = {[0] = "kal_24_24_r_0_0", [1] = "kal_24_24_r_1_0", [2] = "kal_24_24_r_0_1", [3] = "kal_24_24_r_1_1"},
	["trees"] = {[0] = "kal_24_24_t_0_0", [1] = "kal_24_24_t_1_0", [2] = "kal_24_24_t_0_1", [3] = "kal_24_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_24_32",
	["tx0"] = 24,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_24_32_b_0_0", [1] = "kal_24_32_b_1_0", [2] = "kal_24_32_b_0_1", [3] = "kal_24_32_b_1_1"},
	["roofs"] = {[0] = "kal_24_32_r_0_0", [1] = "kal_24_32_r_1_0", [2] = "kal_24_32_r_0_1", [3] = "kal_24_32_r_1_1"},
	["trees"] = {[0] = "kal_24_32_t_0_0", [1] = "kal_24_32_t_1_0", [2] = "kal_24_32_t_0_1", [3] = "kal_24_32_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_24_40",
	["tx0"] = 24,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_24_40_b_0_0", [1] = "kal_24_40_b_1_0", [2] = "kal_24_40_b_0_1", [3] = "kal_24_40_b_1_1"},
	["roofs"] = {[0] = "kal_24_40_r_0_0", [1] = "kal_24_40_r_1_0", [2] = "kal_24_40_r_0_1", [3] = "kal_24_40_r_1_1"},
	["trees"] = {[0] = "kal_24_40_t_0_0", [1] = "kal_24_40_t_1_0", [2] = "kal_24_40_t_0_1", [3] = "kal_24_40_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_24_48",
	["tx0"] = 24,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_24_48_b_0_0", [1] = "kal_24_48_b_1_0", [2] = "kal_24_48_b_0_1", [3] = "kal_24_48_b_1_1"},
	["roofs"] = {[0] = "kal_24_48_r_0_0", [1] = "kal_24_48_r_1_0", [2] = "kal_24_48_r_0_1", [3] = "kal_24_48_r_1_1"},
	["trees"] = {[0] = "kal_24_48_t_0_0", [1] = "kal_24_48_t_1_0", [2] = "kal_24_48_t_0_1", [3] = "kal_24_48_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_32_16",
	["tx0"] = 32,
	["ty0"] = 16,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_32_16_b_0_0", [1] = "kal_32_16_b_1_0", [2] = "kal_32_16_b_0_1", [3] = "kal_32_16_b_1_1"},
	["roofs"] = {[0] = "kal_32_16_r_0_0", [1] = "kal_32_16_r_1_0", [2] = "kal_32_16_r_0_1", [3] = "kal_32_16_r_1_1"},
	["trees"] = {[0] = "kal_32_16_t_0_0", [1] = "kal_32_16_t_1_0", [2] = "kal_32_16_t_0_1", [3] = "kal_32_16_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_32_24",
	["tx0"] = 32,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_32_24_b_0_0", [1] = "kal_32_24_b_1_0", [2] = "kal_32_24_b_0_1", [3] = "kal_32_24_b_1_1"},
	["roofs"] = {[0] = "kal_32_24_r_0_0", [1] = "kal_32_24_r_1_0", [2] = "kal_32_24_r_0_1", [3] = "kal_32_24_r_1_1"},
	["trees"] = {[0] = "kal_32_24_t_0_0", [1] = "kal_32_24_t_1_0", [2] = "kal_32_24_t_0_1", [3] = "kal_32_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_32_32",
	["tx0"] = 32,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_32_32_b_0_0", [1] = "kal_32_32_b_1_0", [2] = "kal_32_32_b_0_1", [3] = "kal_32_32_b_1_1"},
	["roofs"] = {[0] = "kal_32_32_r_0_0", [1] = "kal_32_32_r_1_0", [2] = "kal_32_32_r_0_1", [3] = "kal_32_32_r_1_1"},
	["trees"] = {[0] = "kal_32_32_t_0_0", [1] = "kal_32_32_t_1_0", [2] = "kal_32_32_t_0_1", [3] = "kal_32_32_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_32_40",
	["tx0"] = 32,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_32_40_b_0_0", [1] = "kal_32_40_b_1_0", [2] = "kal_32_40_b_0_1", [3] = "kal_32_40_b_1_1"},
	["roofs"] = {[0] = "kal_32_40_r_0_0", [1] = "kal_32_40_r_1_0", [2] = "kal_32_40_r_0_1", [3] = "kal_32_40_r_1_1"},
	["trees"] = {[0] = "kal_32_40_t_0_0", [1] = "kal_32_40_t_1_0", [2] = "kal_32_40_t_0_1", [3] = "kal_32_40_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_32_48",
	["tx0"] = 32,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_32_48_b_0_0", [1] = "kal_32_48_b_1_0", [2] = "kal_32_48_b_0_1"},
	["roofs"] = {[1] = "kal_32_48_r_1_0"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_8",
	["tx0"] = 40,
	["ty0"] = 8,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[2] = "kal_40_8_b_0_1"},
	["trees"] = {[2] = "kal_40_8_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_16",
	["tx0"] = 40,
	["ty0"] = 16,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_40_16_b_0_0", [2] = "kal_40_16_b_0_1", [3] = "kal_40_16_b_1_1"},
	["roofs"] = {[0] = "kal_40_16_r_0_0", [2] = "kal_40_16_r_0_1", [3] = "kal_40_16_r_1_1"},
	["trees"] = {[0] = "kal_40_16_t_0_0", [2] = "kal_40_16_t_0_1", [3] = "kal_40_16_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_24",
	["tx0"] = 40,
	["ty0"] = 24,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_40_24_b_0_0", [1] = "kal_40_24_b_1_0", [2] = "kal_40_24_b_0_1", [3] = "kal_40_24_b_1_1"},
	["roofs"] = {[0] = "kal_40_24_r_0_0", [1] = "kal_40_24_r_1_0", [2] = "kal_40_24_r_0_1"},
	["trees"] = {[0] = "kal_40_24_t_0_0", [1] = "kal_40_24_t_1_0", [2] = "kal_40_24_t_0_1", [3] = "kal_40_24_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_32",
	["tx0"] = 40,
	["ty0"] = 32,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_40_32_b_0_0", [2] = "kal_40_32_b_0_1"},
	["roofs"] = {[0] = "kal_40_32_r_0_0", [2] = "kal_40_32_r_0_1"},
	["trees"] = {[0] = "kal_40_32_t_0_0", [2] = "kal_40_32_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_40",
	["tx0"] = 40,
	["ty0"] = 40,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_40_40_b_0_0", [2] = "kal_40_40_b_0_1"},
	["roofs"] = {[0] = "kal_40_40_r_0_0", [2] = "kal_40_40_r_0_1"},
	["trees"] = {[0] = "kal_40_40_t_0_0", [2] = "kal_40_40_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "kal_40_48",
	["tx0"] = 40,
	["ty0"] = 48,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "kal_40_48_b_0_0", [2] = "kal_40_48_b_0_1"},
	["roofs"] = {[2] = "kal_40_48_r_0_1"},
	["trees"] = {[0] = "kal_40_48_t_0_0", [2] = "kal_40_48_t_0_1"},
})

MapUtils:AddMap3DBlock("forever", 2991, {
	["id"] = "zeph_24_22",
	["tx0"] = 24,
	["ty0"] = 22,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "zeph_24_22_b_0_0", [1] = "zeph_24_22_b_1_0", [2] = "zeph_24_22_b_0_1", [3] = "zeph_24_22_b_1_1"},
	["roofs"] = {[0] = "zeph_24_22_r_0_0", [1] = "zeph_24_22_r_1_0", [2] = "zeph_24_22_r_0_1", [3] = "zeph_24_22_r_1_1"},
	["trees"] = {[0] = "zeph_24_22_t_0_0", [1] = "zeph_24_22_t_1_0", [2] = "zeph_24_22_t_0_1", [3] = "zeph_24_22_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 2991, {
	["id"] = "zeph_32_22",
	["tx0"] = 32,
	["ty0"] = 22,
	["span"] = 8,
	["grid"] = 2,
	["minPixels"] = 0,
	["priority"] = 1,
	["base"] = {[0] = "zeph_32_22_b_0_0"},
	["trees"] = {[0] = "zeph_32_22_t_0_0"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "cap_stormwind",
	["tx0"] = 29.75,
	["ty0"] = 47.5,
	["span"] = 2,
	["grid"] = 2,
	["minPixels"] = 120,
	["fadePixels"] = 190,
	["priority"] = 2,
	["base"] = {[0] = "cap_stormwind_b_0_0", [1] = "cap_stormwind_b_1_0", [2] = "cap_stormwind_b_0_1", [3] = "cap_stormwind_b_1_1"},
	["roofs"] = {[0] = "cap_stormwind_r_0_0", [1] = "cap_stormwind_r_1_0", [2] = "cap_stormwind_r_0_1", [3] = "cap_stormwind_r_1_1"},
	["trees"] = {[0] = "cap_stormwind_t_0_0", [1] = "cap_stormwind_t_1_0", [2] = "cap_stormwind_t_0_1", [3] = "cap_stormwind_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "cap_ironforge",
	["tx0"] = 32.75,
	["ty0"] = 40.25,
	["span"] = 2,
	["grid"] = 2,
	["minPixels"] = 120,
	["fadePixels"] = 190,
	["priority"] = 2,
	["base"] = {[0] = "cap_ironforge_b_0_0", [1] = "cap_ironforge_b_1_0", [2] = "cap_ironforge_b_0_1", [3] = "cap_ironforge_b_1_1"},
	["roofs"] = {[0] = "cap_ironforge_r_0_0", [2] = "cap_ironforge_r_0_1", [3] = "cap_ironforge_r_1_1"},
	["trees"] = {[0] = "cap_ironforge_t_0_0", [1] = "cap_ironforge_t_1_0", [2] = "cap_ironforge_t_0_1", [3] = "cap_ironforge_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 0, {
	["id"] = "cap_undercity",
	["tx0"] = 30.5,
	["ty0"] = 28,
	["span"] = 2,
	["grid"] = 2,
	["minPixels"] = 120,
	["fadePixels"] = 190,
	["priority"] = 2,
	["base"] = {[0] = "cap_undercity_b_0_0", [1] = "cap_undercity_b_1_0", [2] = "cap_undercity_b_0_1", [3] = "cap_undercity_b_1_1"},
	["roofs"] = {[0] = "cap_undercity_r_0_0", [1] = "cap_undercity_r_1_0", [2] = "cap_undercity_r_0_1", [3] = "cap_undercity_r_1_1"},
	["trees"] = {[0] = "cap_undercity_t_0_0", [1] = "cap_undercity_t_1_0", [2] = "cap_undercity_t_0_1", [3] = "cap_undercity_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "cap_orgrimmar",
	["tx0"] = 39.25,
	["ty0"] = 28,
	["span"] = 2,
	["grid"] = 2,
	["minPixels"] = 120,
	["fadePixels"] = 190,
	["priority"] = 2,
	["base"] = {[0] = "cap_orgrimmar_b_0_0", [1] = "cap_orgrimmar_b_1_0", [2] = "cap_orgrimmar_b_0_1", [3] = "cap_orgrimmar_b_1_1"},
	["roofs"] = {[0] = "cap_orgrimmar_r_0_0", [1] = "cap_orgrimmar_r_1_0", [2] = "cap_orgrimmar_r_0_1", [3] = "cap_orgrimmar_r_1_1"},
	["trees"] = {[0] = "cap_orgrimmar_t_0_0", [1] = "cap_orgrimmar_t_1_0", [2] = "cap_orgrimmar_t_0_1", [3] = "cap_orgrimmar_t_1_1"},
})

MapUtils:AddMap3DBlock("forever", 1, {
	["id"] = "cap_thunderbluff",
	["tx0"] = 30.75,
	["ty0"] = 33.5,
	["span"] = 2,
	["grid"] = 2,
	["minPixels"] = 120,
	["fadePixels"] = 190,
	["priority"] = 2,
	["base"] = {[0] = "cap_thunderbluff_b_0_0", [1] = "cap_thunderbluff_b_1_0", [2] = "cap_thunderbluff_b_0_1", [3] = "cap_thunderbluff_b_1_1"},
	["roofs"] = {[0] = "cap_thunderbluff_r_0_0", [1] = "cap_thunderbluff_r_1_0", [2] = "cap_thunderbluff_r_0_1", [3] = "cap_thunderbluff_r_1_1"},
	["trees"] = {[0] = "cap_thunderbluff_t_0_0", [1] = "cap_thunderbluff_t_1_0", [2] = "cap_thunderbluff_t_0_1", [3] = "cap_thunderbluff_t_1_1"},
})
