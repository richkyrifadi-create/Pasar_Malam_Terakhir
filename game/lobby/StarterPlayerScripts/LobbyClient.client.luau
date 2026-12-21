--!strict
--[[
	LobbyClient — tampilan lobby antrean per level kesulitan (place Lobby, client).

	- Papan melayang di atas tiap zona: level, jumlah pemain, sisa hitung mundur.
	- Kartu status di bawah layar: zona yang sedang kamu antre + tombol "Keluar antrean"
	  (penting untuk HP; di PC cukup berjalan keluar zona).
	- Toast untuk pesan dari server (antrean penuh, teleport gagal, dll.).
	Client hanya MEMBACA atribut; semua keputusan antrean ada di server.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local noticeRemote = remotes:WaitForChild("LobbyNotice") :: RemoteEvent
local leaveRemote = remotes:WaitForChild("LeaveQueue") :: RemoteEvent

local LABELS: { [string]: { title: string, subtitle: string, color: Color3 } } = {
	Easy = { title = "EASY", subtitle = "Penjelajah", color = Color3.fromRGB(90, 200, 120) },
	Normal = { title = "NORMAL", subtitle = "Penyintas", color = Color3.fromRGB(240, 190, 60) },
	Hard = { title = "HARD", subtitle = "Malam Terakhir", color = Color3.fromRGB(220, 70, 60) },
}
local COLOR_BG = Color3.fromRGB(14, 13, 18)
local COLOR_TEXT = Color3.fromRGB(236, 230, 220)
local FONT_BOLD = Font.fromEnum(Enum.Font.GothamBold)
local FONT_REGULAR = Font.fromEnum(Enum.Font.GothamMedium)

local function make<T>(className: string, props: { [string]: any }, parent: Instance?): T
	local instance = Instance.new(className :: any)
	for key, value in pairs(props) do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance :: any
end

local function corner(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function remainingOf(zone: BasePart): number?
	local deadline = zone:GetAttribute("Deadline")
	if zone:GetAttribute("Phase") ~= "Counting" or typeof(deadline) ~= "number" or deadline <= 0 then
		return nil
	end
	return math.max(0, deadline - workspace:GetServerTimeNow())
end

-- Papan melayang per zona ----------------------------------------------------
type Board = { zone: BasePart, status: TextLabel }
local boards: { Board } = {}

local function addBoard(zone: Instance)
	if not zone:IsA("BasePart") then return end
	local difficulty = zone:GetAttribute("Difficulty")
	local label = if typeof(difficulty) == "string" then LABELS[difficulty] else nil
	if not label then return end
	local gui: BillboardGui = make("BillboardGui", {
		Name = "QueueBoard",
		Adornee = zone,
		Size = UDim2.fromOffset(220, 90),
		StudsOffset = Vector3.new(0, zone.Size.Y / 2 + 2, 0),
		AlwaysOnTop = true,
		MaxDistance = 140,
		LightInfluence = 0,
	}, player:WaitForChild("PlayerGui"))
	local frame: Frame = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = COLOR_BG,
		BackgroundTransparency = 0.25,
	}, gui)
	corner(frame, 10)
	make("UIStroke", { Color = label.color, Thickness = 2 }, frame)
	make("TextLabel", {
		Size = UDim2.new(1, -12, 0.5, 0),
		Position = UDim2.fromOffset(6, 2),
		BackgroundTransparency = 1,
		Text = label.title .. " · " .. label.subtitle,
		TextScaled = true,
		FontFace = FONT_BOLD,
		TextColor3 = label.color,
	}, frame)
	local status: TextLabel = make("TextLabel", {
		Size = UDim2.new(1, -12, 0.42, 0),
		Position = UDim2.new(0, 6, 0.52, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextScaled = true,
		FontFace = FONT_REGULAR,
		TextColor3 = COLOR_TEXT,
	}, frame)
	table.insert(boards, { zone = zone, status = status })
end

-- Kartu status + toast --------------------------------------------------------
local screenGui: ScreenGui = make("ScreenGui", {
	Name = "LobbyHUD",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
}, player:WaitForChild("PlayerGui"))

local card: Frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.new(0.9, 0, 0, 96),
	BackgroundColor3 = COLOR_BG,
	BackgroundTransparency = 0.15,
}, screenGui)
corner(card, 12)
make("UISizeConstraint", { MaxSize = Vector2.new(560, 120) }, card)

local cardText: TextLabel = make("TextLabel", {
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -180, 1, -16),
	BackgroundTransparency = 1,
	TextWrapped = true,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	FontFace = FONT_REGULAR,
	TextColor3 = COLOR_TEXT,
	Text = "",
}, card)
make("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 12 }, cardText)

-- Tombol keluar: tinggi 56 px supaya mudah disentuh di HP.
local leaveButton: TextButton = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.fromOffset(150, 56),
	BackgroundColor3 = Color3.fromRGB(150, 50, 45),
	Text = "Keluar antrean",
	TextScaled = true,
	FontFace = FONT_BOLD,
	TextColor3 = COLOR_TEXT,
	Visible = false,
}, card)
corner(leaveButton, 10)
leaveButton.Activated:Connect(function()
	leaveRemote:FireServer()
end)

local toast: TextLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0.8, 0, 0, 44),
	BackgroundColor3 = COLOR_BG,
	BackgroundTransparency = 0.1,
	TextScaled = true,
	FontFace = FONT_BOLD,
	TextColor3 = COLOR_TEXT,
	Visible = false,
	Text = "",
}, screenGui)
corner(toast, 10)
make("UISizeConstraint", { MaxSize = Vector2.new(620, 60) }, toast)
local toastToken = 0
noticeRemote.OnClientEvent:Connect(function(text: any)
	if typeof(text) ~= "string" then return end
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.Visible = true
	task.delay(4, function()
		if token == toastToken then
			toast.Visible = false
		end
	end)
end)

local function zoneFor(difficulty: string): BasePart?
	for _, board in ipairs(boards) do
		if board.zone:GetAttribute("Difficulty") == difficulty then return board.zone end
	end
	return nil
end

local function render()
	for _, board in ipairs(boards) do
		local count = board.zone:GetAttribute("Count") or 0
		local max = board.zone:GetAttribute("MaxPlayers") or 4
		local phase = board.zone:GetAttribute("Phase")
		local remaining = remainingOf(board.zone)
		if phase == "Launching" then
			board.status.Text = ("%d/%d · berangkat!"):format(count, max)
		elseif remaining then
			board.status.Text = ("%d/%d pemain · %d dtk"):format(count, max, math.ceil(remaining))
		else
			board.status.Text = ("%d/%d · masuk untuk antre"):format(count, max)
		end
	end

	local queued = player:GetAttribute("QueuedDifficulty")
	if typeof(queued) == "string" and queued ~= "" then
		local zone = zoneFor(queued)
		local label = LABELS[queued]
		local remaining = zone and remainingOf(zone)
		local count = if zone then zone:GetAttribute("Count") or 1 else 1
		local modeText = if count == 1 then "Solo" else ("Co-op %d pemain"):format(count)
		cardText.Text = ("Antre: %s (%s) · %s\nBerangkat dalam %s"):format(
			label and label.title or queued,
			label and label.subtitle or "",
			modeText,
			if remaining then ("%d detik"):format(math.ceil(remaining)) else "sebentar lagi"
		)
		leaveButton.Visible = true
	else
		cardText.Text = "Masuk ke zona level yang kamu mau: Easy, Normal, atau Hard.\n"
			.. "Hitung mundur mulai saat ada pemain di zona."
		leaveButton.Visible = false
	end
end

for _, zone in ipairs(CollectionService:GetTagged("QueueZone")) do
	addBoard(zone)
end
CollectionService:GetInstanceAddedSignal("QueueZone"):Connect(addBoard)

local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.2 then return end
	accumulator = 0
	render()
end)
render()
