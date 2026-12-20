--!strict
--[[
	FuseSelection — memilih titik spawn sekring (MURNI, bisa dites di luar Roblox).

	Aturan: ambil maksimal satu titik per zona supaya kelima sekring tersebar
	ke zona berbeda (docs/MAP_DESIGN.md). Kalau zona kurang dari jumlah sekring,
	sisa diambil acak dari titik yang belum dipakai.
]]

export type SpawnInfo = { id: string, zone: string }

local FuseSelection = {}

-- nextInt(min, max) -> bilangan bulat acak inklusif. Disuntikkan agar bisa dites.
local function shuffle<T>(list: { T }, nextInt: (number, number) -> number)
	for i = #list, 2, -1 do
		local j = nextInt(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

function FuseSelection.select<T>(spawns: { T & SpawnInfo }, required: number, nextInt: (number, number) -> number): ({ T & SpawnInfo }, string?)
	if required <= 0 then
		return {}, nil
	end
	if #spawns < required then
		return {}, ("Titik spawn sekring hanya %d, butuh %d"):format(#spawns, required)
	end

	local byZone: { [string]: { T & SpawnInfo } } = {}
	local zoneNames: { string } = {}
	for _, spawnInfo in ipairs(spawns) do
		local zone = spawnInfo.zone
		if not byZone[zone] then
			byZone[zone] = {}
			table.insert(zoneNames, zone)
		end
		table.insert(byZone[zone], spawnInfo)
	end
	table.sort(zoneNames) -- urutan stabil sebelum diacak (hasil bisa direproduksi di tes)
	shuffle(zoneNames, nextInt)

	local chosen: { T & SpawnInfo } = {}
	local used: { [string]: boolean } = {}
	for _, zone in ipairs(zoneNames) do
		if #chosen >= required then
			break
		end
		local list = byZone[zone]
		local pick = list[nextInt(1, #list)]
		table.insert(chosen, pick)
		used[pick.id] = true
	end

	if #chosen < required then
		local rest: { T & SpawnInfo } = {}
		for _, spawnInfo in ipairs(spawns) do
			if not used[spawnInfo.id] then
				table.insert(rest, spawnInfo)
			end
		end
		shuffle(rest, nextInt)
		for i = 1, required - #chosen do
			table.insert(chosen, rest[i])
		end
	end

	return chosen, nil
end

return FuseSelection
