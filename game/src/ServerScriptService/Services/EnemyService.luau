--!strict
--[[
	EnemyService — AI server-authoritative Pak Darto (prototipe Fase C).
	Rig blocky dibuat saat runtime jika model PakDarto belum ditempatkan di Workspace.Enemy.
	State: IDLE, PATROL, INVESTIGATE, CHASE, SEARCH, RETURN, CAPTURE.
	Target hanya dipilih jika hidup, belum kabur/tertangkap/dilindungi, dalam FOV,
	jarak deteksi, dan lolos raycast line-of-sight.

	Stabilisasi (Claude, setelah playtest Richky 2026-12-21):
	  - Gerakan: waypoint berikutnya dipanggil langsung lewat MoveToFinished, kejar
	    lurus (tanpa pathfinding) saat target dekat & terlihat, repath chase lebih cepat,
	    dan state Humanoid yang tidak dipakai dimatikan.
	  - Capture: syarat tangkap memakai jarak + LOS (tanpa FOV), lalu Pak Darto
	    MENAHAN posisi di depan pemain (state CAPTURE) sampai pemain dipindah ke spawn.
	  - Zona aman spawn hanya sementara (atribut pemain SpawnSafeUntil).
	Aturan murni ada di Shared/Enemy/EnemyRules (diuji di game/tests).
]]

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.EnemyConfig)
local EnemyRules = require(ReplicatedStorage.Shared.Enemy.EnemyRules)

type AIState = "IDLE" | "PATROL" | "INVESTIGATE" | "CHASE" | "SEARCH" | "RETURN" | "CAPTURE"

local EnemyService = {}
local enemyModel: Model?
local humanoid: Humanoid?
local root: BasePart?
local patrolPoints: { BasePart } = {}
local state: AIState = "IDLE"
local target: Player? = nil
local lastKnownPosition: Vector3? = nil
local stateStartedAt = 0
local patrolIndex = 1
local nextRepathAt = 0
local pathWaypoints: { PathWaypoint } = {}
local pathIndex = 1
local captured: { [Player]: number } = {}
local registry: { [string]: any } = {}
local detectionEnabledAt = 0
local patrolTargetIndex = 0
local patrolLastProgressAt = 0
local patrolBestDistance = math.huge
local captureTarget: Player? = nil

local function setState(nextState: AIState)
	if state == nextState then return end
	state = nextState
	stateStartedAt = os.clock()
	if nextState == "PATROL" or nextState == "RETURN" then
		patrolTargetIndex = 0
		patrolLastProgressAt = stateStartedAt
		patrolBestDistance = math.huge
	end
	nextRepathAt = 0
	pathWaypoints = {}
	pathIndex = 1
	if enemyModel then enemyModel:SetAttribute("AIState", nextState) end
	print(("[EnemyService] Pak Darto: %s"):format(nextState))
end

local function makePart(model: Model, name: string, size: Vector3, color: Color3, offset: CFrame, transparency: number?): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = true
	part.Transparency = transparency or 0
	part.CFrame = offset
	part.Parent = model
	return part
end

local function weld(a: BasePart, b: BasePart)
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = a
	joint.Part1 = b
	joint.Parent = a
end

local function createPlaceholderRig(parent: Instance, spawnCFrame: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "PakDarto"
	local rootPart = makePart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), EnemyConfig.BodyColor, spawnCFrame, 1)
	rootPart.CanQuery = false
	local torso = makePart(model, "Torso", Vector3.new(2, 2.4, 1), EnemyConfig.ShirtColor, spawnCFrame)
	torso.CanCollide = true
	local head = makePart(model, "Head", Vector3.new(1.25, 1.25, 1.25), Color3.fromRGB(170, 145, 125), spawnCFrame * CFrame.new(0, 1.85, 0))
	local leftArm = makePart(model, "Left Arm", Vector3.new(0.7, 2.1, 0.7), EnemyConfig.BodyColor, spawnCFrame * CFrame.new(-1.35, 0, 0))
	local rightArm = makePart(model, "Right Arm", Vector3.new(0.7, 2.1, 0.7), EnemyConfig.BodyColor, spawnCFrame * CFrame.new(1.35, 0, 0))
	local leftLeg = makePart(model, "Left Leg", Vector3.new(0.8, 1.8, 0.8), EnemyConfig.PantsColor, spawnCFrame * CFrame.new(-0.5, -2, 0))
	local rightLeg = makePart(model, "Right Leg", Vector3.new(0.8, 1.8, 0.8), EnemyConfig.PantsColor, spawnCFrame * CFrame.new(0.5, -2, 0))
	weld(rootPart, torso)
	for _, part in ipairs({ head, leftArm, rightArm, leftLeg, rightLeg }) do weld(torso, part) end
	local hum = Instance.new("Humanoid")
	hum.Name = "Humanoid"
	hum.WalkSpeed = EnemyConfig.PatrolSpeed
	-- Tinggi root ke lantai disetel sesuai geometri kaki placeholder (±2,9 stud).
	-- C1 tetap wajib diverifikasi di Roblox Studio; rig ini belum memakai animasi.
	hum.HipHeight = 1.9
	hum.Parent = model
	model.PrimaryPart = rootPart
	model:PivotTo(spawnCFrame)
	model.Parent = parent
	return model
end

local function getSpawnCFrame(): CFrame
	local spawnRoot = workspace:FindFirstChild("PlayerSpawn")
	if spawnRoot then
		if spawnRoot:IsA("BasePart") then return spawnRoot.CFrame end
		local part = spawnRoot:FindFirstChildWhichIsA("BasePart", true)
		if part then return part.CFrame end
	end
	if patrolPoints[1] then return patrolPoints[1].CFrame end
	return CFrame.new(0, 5, 0)
end

local function getFarthestPatrolIndex(): number
	local spawnPosition = getSpawnCFrame().Position
	local bestIndex = 1
	local bestDistance = -1
	for index, point in ipairs(patrolPoints) do
		local distance = (point.Position - spawnPosition).Magnitude
		if distance > bestDistance then
			bestDistance = distance
			bestIndex = index
		end
	end
	return bestIndex
end

local function aliveCharacter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then return nil, nil, nil end
	local hum = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not hrp or not hrp:IsA("BasePart") then return nil, nil, nil end
	return character, hum, hrp
end

local function isProtected(player: Player): boolean
	return player:GetAttribute("Captured") == true or player:GetAttribute("CaptureProtected") == true
		or player:GetAttribute("Escaped") == true
end

local function isSpawnSafe(player: Player, targetRoot: BasePart): boolean
	local safeUntil = player:GetAttribute("SpawnSafeUntil")
	local distanceToSpawn = (targetRoot.Position - getSpawnCFrame().Position).Magnitude
	return EnemyRules.isSpawnSafe(
		distanceToSpawn,
		workspace:GetServerTimeNow(),
		if typeof(safeUntil) == "number" then safeUntil else nil,
		EnemyConfig.SpawnSafeRadius
	)
end

local function grantSpawnSafety(player: Player)
	player:SetAttribute("SpawnSafeUntil", workspace:GetServerTimeNow() + EnemyConfig.SpawnSafeDuration)
end

local function hasLineOfSight(character: Model, fromPosition: Vector3, targetPosition: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { enemyModel :: Model }
	params.IgnoreWater = true
	local direction = targetPosition - fromPosition
	local hit = workspace:Raycast(fromPosition, direction, params)
	return hit == nil or hit.Instance:IsDescendantOf(character)
end

local function canSee(player: Player): (boolean, BasePart?)
	if isProtected(player) then return false, nil end
	local character, _, targetRoot = aliveCharacter(player)
	local enemyRoot = root
	if not character or not targetRoot or not enemyRoot then return false, nil end
	local offset = targetRoot.Position - enemyRoot.Position
	local distance = offset.Magnitude
	if distance > EnemyConfig.DetectionRange or distance < 0.01 then return false, nil end
	-- Zona aman spawn hanya berlaku sebentar setelah respawn/capture (keputusan Richky).
	if isSpawnSafe(player, targetRoot) then
		return false, nil
	end
	local forward = enemyRoot.CFrame.LookVector
	local dot = math.clamp(forward:Dot(offset.Unit), -1, 1)
	local angle = math.deg(math.acos(dot))
	if angle > EnemyConfig.FieldOfView * 0.5 then return false, nil end
	local eye = enemyRoot.Position + Vector3.new(0, 2.2, 0)
	local visible = hasLineOfSight(character, eye, targetRoot.Position + Vector3.new(0, 1, 0))
	return visible, targetRoot
end

-- LOS dari mata belum menjamin jalur fisik bebas (pagar rendah, gerobak). Spherecast
-- setinggi lutut-dada selebar badan Pak Darto ke arah target; kalau menabrak sesuatu
-- selain karakter target, kejar lewat pathfinding saja.
-- Invariant map: prop yang CanCollide=true harus CanQuery=true (default) supaya terdeteksi di sini.
local function hasClearDirectPath(character: Model, targetPosition: Vector3): boolean
	local npcRoot = root
	if not npcRoot then return false end
	local origin = npcRoot.Position + Vector3.new(0, EnemyConfig.DirectChaseProbeHeightOffset, 0)
	local goal = Vector3.new(targetPosition.X, origin.Y, targetPosition.Z)
	local direction = goal - origin
	if direction.Magnitude < 0.05 then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { enemyModel :: Model, character }
	params.IgnoreWater = true
	local hit = workspace:Spherecast(origin, EnemyConfig.DirectChaseProbeRadius, direction, params)
	return hit == nil
end

local function chooseVisibleTarget(): (Player?, Vector3?)
	if os.clock() < detectionEnabledAt then
		return nil, nil
	end
	local bestPlayer: Player? = nil
	local bestPosition: Vector3? = nil
	local bestDistance = math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local visible, targetRoot = canSee(player)
		if visible and targetRoot then
			local distance = (targetRoot.Position - (root :: BasePart).Position).Magnitude
			if distance < bestDistance then
				bestDistance = distance
				bestPlayer = player
				bestPosition = targetRoot.Position
			end
		end
	end
	return bestPlayer, bestPosition
end

local function setDestination(destination: Vector3, repathInterval: number?)
	local hum = humanoid
	local npcRoot = root
	if not hum or not npcRoot then return end
	local now = os.clock()
	if now < nextRepathAt then return end
	nextRepathAt = now + (repathInterval or EnemyConfig.RepathInterval)
	local path = PathfindingService:CreatePath({
		AgentRadius = EnemyConfig.AgentRadius,
		AgentHeight = EnemyConfig.AgentHeight,
		AgentCanJump = true,
		WaypointSpacing = 5,
	})
	local ok = pcall(function() path:ComputeAsync(npcRoot.Position, destination) end)
	if ok and path.Status == Enum.PathStatus.Success then
		pathWaypoints = path:GetWaypoints()
		pathIndex = if #pathWaypoints > 1 then 2 else 1
		local waypoint = pathWaypoints[pathIndex]
		if waypoint then
			if waypoint.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(waypoint.Position)
		end
	else
		-- Fallback: coba MoveTo tujuan terakhir; repath akan dicoba lagi pada interval berikutnya.
		pathWaypoints = {}
		pathIndex = 1
		hum:MoveTo(destination)
	end
end

local function advancePath(reached: boolean?)
	local hum = humanoid
	local npcRoot = root
	if not hum or not npcRoot or #pathWaypoints == 0 then return end
	local waypoint = pathWaypoints[pathIndex]
	-- reached = true dari MoveToFinished: lanjut tanpa menunggu tick AI berikutnya
	-- (sebelumnya NPC bisa berhenti sesaat di tiap waypoint = gerakan patah-patah).
	if not waypoint then return end
	local distance = (npcRoot.Position - waypoint.Position).Magnitude
	-- Guard: sinyal MoveToFinished bisa berasal dari MoveTo lama (sebelum repath / ganti state).
	-- Hanya dipercaya kalau NPC memang dekat dengan waypoint yang sedang dituju.
	local closeEnough = distance <= EnemyConfig.WaypointReachDistance
		or (reached == true and distance <= EnemyConfig.WaypointReachDistance * 2)
	if closeEnough then
		pathIndex += 1
		local nextWaypoint = pathWaypoints[pathIndex]
		if nextWaypoint then
			if nextWaypoint.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(nextWaypoint.Position)
		end
	end
end

local function trackPatrolProgress(npcRoot: BasePart): boolean
	local point = patrolPoints[patrolIndex]
	if not point then return false end
	local now = os.clock()
	if patrolTargetIndex ~= patrolIndex then
		patrolTargetIndex = patrolIndex
		patrolLastProgressAt = now
		patrolBestDistance = (npcRoot.Position - point.Position).Magnitude
	end
	local currentDistance = (npcRoot.Position - point.Position).Magnitude
	if currentDistance <= patrolBestDistance - EnemyConfig.PatrolProgressDistance then
		patrolLastProgressAt = now
		patrolBestDistance = currentDistance
	end
	if now - patrolLastProgressAt >= EnemyConfig.PatrolStuckTimeout then
		warn(("[EnemyService] Patrol point %s tidak tercapai; lanjut ke titik berikutnya"):format(point.Name))
		patrolIndex = patrolIndex % #patrolPoints + 1
		patrolTargetIndex = 0
		patrolBestDistance = math.huge
		pathWaypoints = {}
		pathIndex = 1
		nextRepathAt = 0
		return false
	end
	return true
end

local function capturePlayer(player: Player)
	if captured[player] or isProtected(player) then return end
	local character, hum, playerRoot = aliveCharacter(player)
	if not character or not hum or not playerRoot then return end
	local token = (captured[player] or 0) + 1
	captured[player] = token
	player:SetAttribute("Captured", true)
	player:SetAttribute("CaptureProtected", false)
	local oldWalkSpeed = hum.WalkSpeed
	local oldJumpHeight = hum.JumpHeight
	local oldAutoRotate = hum.AutoRotate
	hum.WalkSpeed = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	hum.PlatformStand = true
	playerRoot.Anchored = true
	task.delay(EnemyConfig.CaptureDuration, function()
		if captured[player] ~= token or player.Parent ~= Players then return end
		local currentCharacter, currentHumanoid, currentRoot = aliveCharacter(player)
		if currentCharacter and currentHumanoid and currentRoot then
			currentRoot.Anchored = false
			currentCharacter:PivotTo(getSpawnCFrame() + EnemyConfig.CaptureSpawnOffset)
			-- Teleport capture adalah perpindahan server yang sah, bukan progres escape.
			if registry.MatchService then
				registry.MatchService:ResetEscapeTracker(player)
			end
			grantSpawnSafety(player)
			currentHumanoid.PlatformStand = false
			currentHumanoid.WalkSpeed = oldWalkSpeed
			currentHumanoid.JumpHeight = oldJumpHeight
			currentHumanoid.AutoRotate = oldAutoRotate
			player:SetAttribute("Captured", false)
			player:SetAttribute("CaptureProtected", true)
			task.delay(EnemyConfig.CaptureProtectionDuration, function()
				if captured[player] == token and player.Parent == Players then
					player:SetAttribute("CaptureProtected", false)
					captured[player] = nil
				end
			end)
		else
			player:SetAttribute("Captured", false)
			player:SetAttribute("CaptureProtected", false)
			captured[player] = nil
		end
	end)
	print(("[EnemyService] %s tertangkap; knockout %ds, sekring tim tetap aman"):format(player.Name, EnemyConfig.CaptureDuration))
end

local function stopMoving()
	local hum = humanoid
	local npcRoot = root
	pathWaypoints = {}
	pathIndex = 1
	if hum and npcRoot then
		hum:MoveTo(npcRoot.Position)
	end
end

local function beginCaptureHold(player: Player)
	local npcRoot = root
	captureTarget = player
	target = nil
	lastKnownPosition = nil
	setState("CAPTURE")
	stopMoving()
	local _, _, playerRoot = aliveCharacter(player)
	if npcRoot and playerRoot then
		-- Hadapkan Pak Darto ke pemain yang ditangkap (hanya rotasi horizontal).
		local lookTarget = Vector3.new(playerRoot.Position.X, npcRoot.Position.Y, playerRoot.Position.Z)
		if (lookTarget - npcRoot.Position).Magnitude > 0.05 then
			npcRoot.CFrame = CFrame.lookAt(npcRoot.Position, lookTarget)
		end
	end
	if enemyModel then
		enemyModel:SetAttribute("CaptureTargetUserId", player.UserId)
	end
end

-- Cek tangkap untuk SEMUA pemain di dekat Pak Darto, lepas dari FOV.
-- Sebelumnya tangkap hanya dicek di CHASE lewat canSee (FOV 110°), jadi kalau
-- NPC sedikit kelewatan, pemain di belakangnya tidak pernah tertangkap.
local function tryCaptureNearby(): boolean
	local npcRoot = root
	if not npcRoot then return false end
	for _, player in ipairs(Players:GetPlayers()) do
		local character, _, playerRoot = aliveCharacter(player)
		if character and playerRoot then
			local distance = (playerRoot.Position - npcRoot.Position).Magnitude
			if distance <= EnemyConfig.CaptureRange then
				local ok = EnemyRules.canCapture({
					distance = distance,
					captureRange = EnemyConfig.CaptureRange,
					protected = isProtected(player),
					spawnSafe = isSpawnSafe(player, playerRoot),
					hasLineOfSight = hasLineOfSight(character, npcRoot.Position, playerRoot.Position),
				})
				if ok then
					capturePlayer(player)
					if player:GetAttribute("Captured") == true then
						beginCaptureHold(player)
						return true
					end
				end
			end
		end
	end
	return false
end

local function clearCaptureHold()
	captureTarget = nil
	if enemyModel then
		enemyModel:SetAttribute("CaptureTargetUserId", nil)
	end
end

local function updateCaptureHold()
	local player = captureTarget
	local done = EnemyRules.isCaptureHoldDone({
		elapsed = os.clock() - stateStartedAt,
		holdDuration = EnemyConfig.CaptureHoldMaxDuration,
		targetPresent = player ~= nil and player.Parent == Players,
		targetStillCaptured = player ~= nil and player:GetAttribute("Captured") == true,
	})
	if done then
		clearCaptureHold()
		setState("RETURN")
	end
end

local function updateAI()
	local hum = humanoid
	local npcRoot = root
	if not hum or hum.Health <= 0 or not npcRoot then return end

	-- Selama menahan tangkapan, Pak Darto diam di tempat dan tidak mencari target baru.
	if state == "CAPTURE" then
		updateCaptureHold()
		return
	end
	if tryCaptureNearby() then return end

	local visiblePlayer, visiblePosition = chooseVisibleTarget()
	if visiblePlayer and visiblePosition then
		target = visiblePlayer
		lastKnownPosition = visiblePosition
		setState("CHASE")
	end

	if state == "IDLE" then
		hum.WalkSpeed = EnemyConfig.PatrolSpeed
		if os.clock() - stateStartedAt >= EnemyConfig.IdleDuration then setState("PATROL") end
	elseif state == "PATROL" then
		hum.WalkSpeed = EnemyConfig.PatrolSpeed
		local point = patrolPoints[patrolIndex]
		if point then
			if (npcRoot.Position - point.Position).Magnitude <= EnemyConfig.WaypointReachDistance then
				patrolIndex = patrolIndex % #patrolPoints + 1
				patrolTargetIndex = 0
				patrolBestDistance = math.huge
				nextRepathAt = 0
			else
				if trackPatrolProgress(npcRoot) then
					setDestination(point.Position)
					advancePath()
				end
			end
		end
	elseif state == "INVESTIGATE" then
		hum.WalkSpeed = EnemyConfig.PatrolSpeed
		if lastKnownPosition then
			setDestination(lastKnownPosition)
			advancePath()
			if (npcRoot.Position - lastKnownPosition).Magnitude <= EnemyConfig.WaypointReachDistance
				or os.clock() - stateStartedAt >= EnemyConfig.InvestigateTimeout then
					setState("SEARCH")
			end
		end
	elseif state == "CHASE" then
		hum.WalkSpeed = EnemyConfig.ChaseSpeed
		if visiblePlayer and visiblePosition then
			lastKnownPosition = visiblePosition
			local distance = (visiblePosition - npcRoot.Position).Magnitude
			local targetCharacter = visiblePlayer.Character
			local pathClear = distance <= EnemyConfig.DirectChaseRange
				and targetCharacter ~= nil
				and hasClearDirectPath(targetCharacter, visiblePosition)
			if EnemyRules.shouldDirectChase(distance, EnemyConfig.DirectChaseRange, pathClear) then
				pathWaypoints = {}
				pathIndex = 1
				nextRepathAt = 0
				hum:MoveTo(visiblePosition)
			else
				setDestination(visiblePosition, EnemyConfig.ChaseRepathInterval)
				advancePath()
			end
		elseif lastKnownPosition then
			setState("INVESTIGATE")
		end
	elseif state == "SEARCH" then
		hum.WalkSpeed = EnemyConfig.PatrolSpeed
		if lastKnownPosition then
			setDestination(lastKnownPosition)
			advancePath()
		end
		if os.clock() - stateStartedAt >= EnemyConfig.SearchDuration then
			target = nil
			setState("RETURN")
		end
	elseif state == "RETURN" then
		hum.WalkSpeed = EnemyConfig.PatrolSpeed
		local point = patrolPoints[patrolIndex]
		if point then
			if (npcRoot.Position - point.Position).Magnitude <= EnemyConfig.WaypointReachDistance then
				patrolTargetIndex = 0
				patrolBestDistance = math.huge
				setState("PATROL")
			elseif trackPatrolProgress(npcRoot) then
				setDestination(point.Position)
				advancePath()
			end
		else
			setState("IDLE")
		end
	end
end

function EnemyService:Init(reg: { [string]: any })
	registry = reg
	local folder = workspace:FindFirstChild(GameConfig.Map.Folders.Enemy)
	if not folder then
		warn("[EnemyService] Folder Workspace.Enemy tidak ditemukan")
		return
	end
	for _, instance in ipairs(CollectionService:GetTagged(GameConfig.Tags.PatrolPoint)) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(folder) then
			table.insert(patrolPoints, instance)
		end
	end
	table.sort(patrolPoints, function(a, b) return a.Name < b.Name end)
	if #patrolPoints == 0 then
		warn("[EnemyService] Tidak ada PatrolPoint; AI Pak Darto tidak dimulai")
		return
	end

	-- Hindari waypoint di sekitar spawn agar patroli tidak berkemah di titik respawn.
	local spawnPosition = getSpawnCFrame().Position
	local safePoints: { BasePart } = {}
	for _, point in ipairs(patrolPoints) do
		if (point.Position - spawnPosition).Magnitude > EnemyConfig.SpawnSafeRadius then
			table.insert(safePoints, point)
		end
	end
	if #safePoints > 0 then
		patrolPoints = safePoints
	else
		warn("[EnemyService] Semua patrol point berada di radius aman spawn; memakai daftar asli")
	end

	patrolIndex = getFarthestPatrolIndex()
	local existing = folder:FindFirstChild("PakDarto")
	if existing and existing:IsA("Model") then
		enemyModel = existing
	else
		enemyModel = createPlaceholderRig(folder, patrolPoints[patrolIndex].CFrame + Vector3.new(0, 3.2, 0))
	end
	humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
	root = enemyModel:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		warn("[EnemyService] Rig PakDarto wajib memiliki Humanoid dan HumanoidRootPart")
		enemyModel = nil
		return
	end
	enemyModel.PrimaryPart = root
	enemyModel:SetAttribute("AIState", "IDLE")
	root:SetNetworkOwner(nil)
	-- State yang tidak dipakai NPC bisa membuat rig tersandung/jatuh lalu bangun lagi
	-- (terlihat tersendat). Dimatikan agar Humanoid tetap di Running/Walking.
	local hum = humanoid :: Humanoid
	for _, stateType in ipairs({
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Ragdoll,
		Enum.HumanoidStateType.Climbing,
		Enum.HumanoidStateType.Swimming,
		Enum.HumanoidStateType.Seated,
	}) do
		hum:SetStateEnabled(stateType, false)
	end
	hum.BreakJointsOnDeath = false
	hum.MoveToFinished:Connect(function(reached: boolean)
		if reached and state ~= "CAPTURE" then
			advancePath(true)
		end
	end)
end

function EnemyService:Start()
	if not enemyModel or not humanoid or not root then
		warn("[EnemyService] Start dibatalkan: rig tidak siap")
		return
	end
	setState("IDLE")
	detectionEnabledAt = os.clock() + EnemyConfig.InitialDetectionDelay
	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			grantSpawnSafety(player)
		end)
		if player.Character then
			grantSpawnSafety(player)
		end
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		captured[player] = nil
		if target == player then target = nil; setState("RETURN") end
		if captureTarget == player then
			clearCaptureHold()
			setState("RETURN")
		end
	end)
	task.spawn(function()
		while enemyModel and enemyModel.Parent and humanoid and humanoid.Health > 0 do
			local phase = registry.MatchService:GetPhase()
			if phase == GameConfig.Phases.Completed then break end
			local ok, err = pcall(updateAI)
			if not ok then warn("[EnemyService] updateAI error: " .. tostring(err)) end
			task.wait(EnemyConfig.ThinkInterval)
		end
		-- Loop berhenti (match selesai / rig mati): jangan tinggalkan atribut tangkapan menggantung.
		clearCaptureHold()
	end)
end

return EnemyService
