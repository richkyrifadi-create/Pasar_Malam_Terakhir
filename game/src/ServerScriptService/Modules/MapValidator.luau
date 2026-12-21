--!strict
--[[
	MapValidator — memeriksa bahwa map greybox lengkap & konsisten
	sebelum sistem lain (sekring, hantu, sembunyi) memakainya.

	Hasil: { ok, errors, warnings, summary }
	  - errors   : masalah yang PASTI merusak gameplay (mis. sekring < 5)
	  - warnings : hal yang sebaiknya dibenahi tapi game masih jalan
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

export type Report = {
	ok: boolean,
	errors: { string },
	warnings: { string },
	summary: { [string]: number },
}

local MapValidator = {}

local function tagged(tag: string): { Instance }
	-- Hanya hitung yang benar-benar ada di Workspace (bukan salinan di storage)
	local result = {}
	for _, instance in ipairs(CollectionService:GetTagged(tag)) do
		if instance:IsDescendantOf(workspace) then
			table.insert(result, instance)
		end
	end
	return result
end

function MapValidator.validate(): Report
	local errors: { string } = {}
	local warnings: { string } = {}
	local summary: { [string]: number } = {}
	local tags = GameConfig.Tags
	local mapCfg = GameConfig.Map

	-- 1. Folder wajib
	for _, folderName in pairs(mapCfg.Folders) do
		if not workspace:FindFirstChild(folderName) then
			table.insert(errors, ("Workspace.%s tidak ditemukan"):format(folderName))
		end
	end

	-- 2. Spawn pemain
	local spawnCount = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("SpawnLocation") and d.Enabled then
			spawnCount += 1
		end
	end
	summary.SpawnLocations = spawnCount
	if spawnCount == 0 then
		table.insert(errors, "Tidak ada SpawnLocation aktif")
	elseif spawnCount > 1 then
		table.insert(warnings, ("Ada %d SpawnLocation aktif; pemain bisa muncul di luar pintu masuk"):format(spawnCount))
	end

	-- 3. Titik sekring: jumlah, ID unik, jumlah zona
	local fuseSpawns = tagged(tags.FuseSpawn)
	local seenIds: { [string]: boolean } = {}
	local zones: { [string]: boolean } = {}
	local zoneCount = 0
	for _, spawnPart in ipairs(fuseSpawns) do
		local id = spawnPart:GetAttribute("SpawnId")
		local zone = spawnPart:GetAttribute("Zone")
		if type(id) ~= "string" or id == "" then
			table.insert(errors, ("%s tidak punya atribut SpawnId"):format(spawnPart:GetFullName()))
		elseif seenIds[id] then
			table.insert(errors, ("SpawnId ganda: %s"):format(id))
		else
			seenIds[id] = true
		end
		if type(zone) == "string" and not zones[zone] then
			zones[zone] = true
			zoneCount += 1
		end
	end
	summary.FuseSpawns = #fuseSpawns
	summary.FuseZones = zoneCount
	if #fuseSpawns < mapCfg.MinFuseSpawns then
		table.insert(errors, ("Titik sekring hanya %d (minimal %d)"):format(#fuseSpawns, mapCfg.MinFuseSpawns))
	end
	if zoneCount < mapCfg.MinFuseZones then
		table.insert(warnings, ("Sekring hanya tersebar di %d zona (disarankan %d)"):format(zoneCount, mapCfg.MinFuseZones))
	end

	-- 4. Titik patroli
	local patrolPoints = tagged(tags.PatrolPoint)
	summary.PatrolPoints = #patrolPoints
	if #patrolPoints < mapCfg.MinPatrolPoints then
		table.insert(errors, ("Titik patroli hanya %d (minimal %d)"):format(#patrolPoints, mapCfg.MinPatrolPoints))
	end

	-- 5. Tempat sembunyi: wajib punya HidePoint, ExitPoint, SpotId unik
	local hidingSpots = tagged(tags.HidingSpot)
	local seenSpotIds: { [string]: boolean } = {}
	local byType: { [string]: number } = {}
	for _, spot in ipairs(hidingSpots) do
		local spotId = spot:GetAttribute("SpotId")
		local spotType = spot:GetAttribute("SpotType")
		if not spot:FindFirstChild("HidePoint") or not spot:FindFirstChild("ExitPoint") then
			table.insert(errors, ("%s butuh part HidePoint & ExitPoint"):format(spot:GetFullName()))
		end
		if type(spotId) ~= "string" then
			table.insert(errors, ("%s tidak punya atribut SpotId"):format(spot:GetFullName()))
		elseif seenSpotIds[spotId] then
			table.insert(errors, ("SpotId ganda: %s"):format(spotId))
		else
			seenSpotIds[spotId] = true
		end
		if type(spotType) == "string" then
			byType[spotType] = (byType[spotType] or 0) + 1
		end
	end
	summary.HidingSpots = #hidingSpots
	for spotType, count in pairs(byType) do
		summary["Hiding_" .. spotType] = count
	end
	if #hidingSpots < mapCfg.MinHidingSpots then
		table.insert(errors, ("Tempat sembunyi hanya %d (minimal %d)"):format(#hidingSpots, mapCfg.MinHidingSpots))
	end

	-- 6. Panel listrik: 5 slot sekring + titik interaksi
	local panels = tagged(tags.ElectricalPanel)
	summary.ElectricalPanels = #panels
	if #panels ~= 1 then
		table.insert(errors, ("Harus ada tepat 1 panel listrik, ditemukan %d"):format(#panels))
	else
		local panel = panels[1]
		for i = 1, mapCfg.MinFuseSpawns do
			if not panel:FindFirstChild("FuseSlot" .. i) then
				table.insert(errors, ("Panel tidak punya FuseSlot%d"):format(i))
			end
		end
		if not panel:FindFirstChild("InteractPoint") then
			table.insert(errors, "Panel tidak punya InteractPoint")
		end
	end

	-- 7. Gerbang utama
	local gates = tagged(tags.MainGate)
	summary.MainGates = #gates
	if #gates ~= 1 then
		table.insert(errors, ("Harus ada tepat 1 MainGate, ditemukan %d"):format(#gates))
	end

	-- 8. Escape trigger, jalur gerbang, dan batas pasar (Fase B)
	for _, escapeTag in ipairs({ tags.EscapeZone, tags.EscapeGatePassage, tags.MarketBounds }) do
		local found = tagged(escapeTag)
		summary[escapeTag] = #found
		if #found ~= 1 then
			table.insert(errors, ("Harus ada tepat 1 %s, ditemukan %d"):format(escapeTag, #found))
		elseif not found[1]:IsA("BasePart") then
			table.insert(errors, ("%s harus berupa BasePart"):format(escapeTag))
		end
	end

	summary.FlickerLights = #tagged(tags.FlickerLight)

	return {
		ok = #errors == 0,
		errors = errors,
		warnings = warnings,
		summary = summary,
	}
end

-- Marker titik sekring & patroli terlihat di Studio supaya gampang diatur,
-- tapi harus tak terlihat saat dimainkan.
function MapValidator.hideMarkers()
	local markerTags = {
		GameConfig.Tags.FuseSpawn,
		GameConfig.Tags.PatrolPoint,
		GameConfig.Tags.EscapeZone,
		GameConfig.Tags.EscapeGatePassage,
		GameConfig.Tags.MarketBounds,
	}
	for _, tag in ipairs(markerTags) do
		for _, marker in ipairs(tagged(tag)) do
			if marker:IsA("BasePart") then
				marker.Transparency = 1
				marker.CanCollide = false
				marker.CanQuery = false
				marker.CanTouch = false
			end
		end
	end
end

function MapValidator.printReport(report: Report)
	local keys = {}
	for key in pairs(report.summary) do
		table.insert(keys, key)
	end
	table.sort(keys)
	local parts = {}
	for _, key in ipairs(keys) do
		table.insert(parts, ("%s=%d"):format(key, report.summary[key]))
	end
	print("[MapValidator] " .. table.concat(parts, ", "))
	for _, w in ipairs(report.warnings) do
		warn("[MapValidator] PERINGATAN: " .. w)
	end
	for _, e in ipairs(report.errors) do
		warn("[MapValidator] ERROR: " .. e)
	end
	if report.ok then
		print("[MapValidator] OK — map siap dipakai.")
	else
		warn(("[MapValidator] GAGAL — %d error harus diperbaiki."):format(#report.errors))
	end
end

return MapValidator
