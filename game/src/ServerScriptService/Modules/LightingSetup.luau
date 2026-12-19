--!strict
--[[
	LightingSetup — menerapkan pencahayaan malam dari GameConfig.
	Dipanggil sekali oleh MatchService saat server mulai.
	Perubahan Lighting di server otomatis tersalin ke semua client.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local LightingSetup = {}

-- Ambil instance efek yang sudah ada, atau buat baru kalau belum ada.
local function getOrCreate<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChildOfClass(className :: any)
	if existing then
		return existing :: any
	end
	local created = Instance.new(className :: any)
	created.Name = name
	created.Parent = Lighting
	return created :: any
end

-- Terapkan semua properti dari tabel config ke instance.
-- Nama properti yang salah ketik dilaporkan, bukan bikin script crash.
local function applyProperties(instance: Instance, properties: { [string]: any })
	for propertyName, value in pairs(properties) do
		local ok, err = pcall(function()
			(instance :: any)[propertyName] = value
		end)
		if not ok then
			warn(("[LightingSetup] Gagal set %s.%s: %s"):format(instance.ClassName, propertyName, tostring(err)))
		end
	end
end

function LightingSetup.apply()
	applyProperties(Lighting, GameConfig.Lighting)

	local atmosphere = getOrCreate("Atmosphere", "NightFog") :: Atmosphere
	applyProperties(atmosphere, GameConfig.Atmosphere)

	local colorCorrection = getOrCreate("ColorCorrectionEffect", "MutedColors") :: ColorCorrectionEffect
	applyProperties(colorCorrection, GameConfig.ColorCorrection)

	-- Matikan efek "cerah" yang sering ada di template baru (bloom & sun rays berlebihan)
	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sunRays then
		sunRays.Enabled = false
	end
end

return LightingSetup
