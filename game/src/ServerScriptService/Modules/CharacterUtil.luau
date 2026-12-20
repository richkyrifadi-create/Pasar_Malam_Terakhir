--!strict
-- CharacterUtil — helper kecil untuk membaca karakter pemain dengan aman di server.

local CharacterUtil = {}

-- Mengembalikan HumanoidRootPart & Humanoid jika pemain punya karakter yang hidup.
function CharacterUtil.getAliveRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character or not character.Parent then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return root, humanoid
end

-- Jarak dari root pemain ke sebuah posisi; math.huge jika karakter tidak valid.
function CharacterUtil.distanceTo(player: Player, position: Vector3): number
	local root = CharacterUtil.getAliveRoot(player)
	if not root then
		return math.huge
	end
	return (root.Position - position).Magnitude
end

return CharacterUtil
