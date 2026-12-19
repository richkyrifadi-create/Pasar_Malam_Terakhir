--!strict
-- DeepFreeze: membekukan tabel konfigurasi (dan semua tabel di dalamnya)
-- supaya tidak bisa diubah tanpa sengaja saat game berjalan.
-- Mengubah nilai config yang sudah dibekukan akan memunculkan error yang jelas.

local function deepFreeze<T>(value: T): T
	if type(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in pairs(value :: any) do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

return deepFreeze
