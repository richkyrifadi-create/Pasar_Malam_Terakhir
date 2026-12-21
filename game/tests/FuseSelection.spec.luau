--!nocheck
local T = load_module("tests/TestKit.luau")
local S = load_module("src/ReplicatedStorage/Shared/Objective/FuseSelection.luau")

-- RNG deterministik (LCG) supaya tes bisa diulang
local function makeRng(seed)
	local state = seed
	return function(a, b)
		state = (state * 1103515245 + 12345) % 2147483648
		return a + (state % (b - a + 1))
	end
end

local MAP_SPAWNS = {
	{ id = "FS_ENT_1", zone = "Entrance" }, { id = "FS_ENT_2", zone = "Entrance" },
	{ id = "FS_FOOD_1", zone = "FoodStreet" }, { id = "FS_FOOD_2", zone = "FoodStreet" },
	{ id = "FS_CARN_1", zone = "Carnival" }, { id = "FS_CARN_2", zone = "Carnival" },
	{ id = "FS_FERRIS_1", zone = "FerrisWheel" }, { id = "FS_FERRIS_2", zone = "FerrisWheel" },
	{ id = "FS_YARD_1", zone = "CartYard" }, { id = "FS_YARD_2", zone = "CartYard" },
}

print("FuseSelection")
T.test("map Fase A: 5 sekring, 5 zona berbeda, ID unik (1000 seed)", function()
	for seed = 1, 1000 do
		local chosen, err = S.select(MAP_SPAWNS, 5, makeRng(seed))
		T.eq(err, nil)
		T.eq(#chosen, 5, "jumlah")
		local zones, ids = {}, {}
		for _, c in ipairs(chosen) do
			T.eq(zones[c.zone], nil, "zona ganda seed " .. seed)
			T.eq(ids[c.id], nil, "id ganda")
			zones[c.zone] = true; ids[c.id] = true
		end
	end
end)
T.test("setiap titik pernah terpilih (variasi antar ronde)", function()
	local seen, count = {}, 0
	for seed = 1, 300 do
		for _, c in ipairs((S.select(MAP_SPAWNS, 5, makeRng(seed)))) do
			if not seen[c.id] then seen[c.id] = true; count += 1 end
		end
	end
	T.eq(count, #MAP_SPAWNS)
end)
T.test("zona lebih sedikit dari sekring: sisa diisi tanpa duplikat", function()
	local spawns = {
		{ id = "A1", zone = "A" }, { id = "A2", zone = "A" }, { id = "A3", zone = "A" },
		{ id = "B1", zone = "B" }, { id = "B2", zone = "B" },
	}
	local chosen = S.select(spawns, 5, makeRng(7))
	T.eq(#chosen, 5)
	local ids = {}
	for _, c in ipairs(chosen) do T.eq(ids[c.id], nil); ids[c.id] = true end
end)
T.test("titik kurang dari kebutuhan -> error, bukan crash", function()
	local chosen, err = S.select({ { id = "A", zone = "Z" } }, 5, makeRng(1))
	T.eq(#chosen, 0); T.truthy(err)
end)
T.test("field tambahan (mis. part) ikut terbawa", function()
	local chosen = S.select({ { id = "A", zone = "Z", part = "PART_A" } }, 1, makeRng(1))
	T.eq(chosen[1].part, "PART_A")
end)

T.finish("FuseSelection")
