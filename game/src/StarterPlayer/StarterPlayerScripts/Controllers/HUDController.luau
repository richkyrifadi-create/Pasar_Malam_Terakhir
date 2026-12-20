--!strict
--[[
	HUDController — HUD objektif (Fase B).

	Menampilkan:
	  - progres sekring 0/5 – 5/5 (angka + 5 indikator)
	  - objektif saat ini (teks dari ObjectiveRules.objectiveFor)
	  - notifikasi singkat (toast)
	  - banner akhir saat berhasil kabur / match selesai

	Semua data dibaca dari atribut ReplicatedStorage.GameState dan atribut
	`Escaped` pemain lokal. HUD tidak pernah mengubah state game.
	Layout memakai skala + UIScale supaya pas di PC, tablet, dan HP.
	Status sembunyi & meter napas ditambahkan di Fase D.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ObjectiveRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Objective"):WaitForChild("ObjectiveRules"))

local HUDController = {}

local player = Players.LocalPlayer
local gameState: Folder

-- Tema
local COLOR_BG = Color3.fromRGB(14, 13, 18)
local COLOR_TEXT = Color3.fromRGB(236, 230, 220)
local COLOR_MUTED = Color3.fromRGB(170, 160, 150)
local COLOR_FUSE = Color3.fromRGB(255, 196, 40)
local COLOR_FUSE_EMPTY = Color3.fromRGB(60, 56, 52)
local COLOR_INSTALLED = Color3.fromRGB(90, 255, 120)
local FONT_BOLD = Font.fromEnum(Enum.Font.GothamBold)
local FONT_REGULAR = Font.fromEnum(Enum.Font.GothamMedium)

local screenGui: ScreenGui
local uiScale: UIScale
local counterLabel: TextLabel
local objectiveLabel: TextLabel
local pips: { Frame } = {}
local pipRow: Frame
local toastLabel: TextLabel
local bannerFrame: Frame
local bannerTitle: TextLabel
local bannerSubtitle: TextLabel
local toastToken = 0
local lastObjectiveKey = ""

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

local function buildGui()
	screenGui = make("ScreenGui", {
		Name = "HUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	uiScale = make("UIScale", {}, screenGui)

	-- Kartu objektif (kiri atas)
	local card: Frame = make("Frame", {
		Name = "ObjectiveCard",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 12, 0, 12),
		Size = UDim2.new(0, 300, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = COLOR_BG,
		BackgroundTransparency = 0.3,
	}, screenGui)
	corner(card, 10)
	make("UIStroke", { Color = Color3.fromRGB(80, 70, 60), Transparency = 0.5, Thickness = 1 }, card)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
	}, card)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, card)

	local header: Frame = make("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1 }, card)
	make("TextLabel", {
		Name = "Title", BackgroundTransparency = 1, Size = UDim2.new(0.6, 0, 1, 0),
		FontFace = FONT_BOLD, Text = "SEKRING", TextSize = 16, TextColor3 = COLOR_MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, header)
	counterLabel = make("TextLabel", {
		Name = "Counter", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.4, 0, 1, 0),
		FontFace = FONT_BOLD, Text = "0/5", TextSize = 24, TextColor3 = COLOR_FUSE,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, header)

	pipRow = make("Frame", { Name = "Pips", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), LayoutOrder = 2 }, card)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, pipRow)

	objectiveLabel = make("TextLabel", {
		Name = "Objective", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3,
		FontFace = FONT_REGULAR, Text = "", TextSize = 16, TextColor3 = COLOR_TEXT,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	-- Toast (tengah atas)
	toastLabel = make("TextLabel", {
		Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.new(0, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = COLOR_BG, BackgroundTransparency = 1,
		FontFace = FONT_BOLD, Text = "", TextSize = 18, TextColor3 = COLOR_TEXT, TextTransparency = 1,
	}, screenGui)
	corner(toastLabel, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, toastLabel)

	-- Banner akhir (tengah layar)
	bannerFrame = make("Frame", {
		Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0),
		Size = UDim2.new(0, 420, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = COLOR_BG, BackgroundTransparency = 0.2, Visible = false,
	}, screenGui)
	corner(bannerFrame, 12)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18),
		PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
	}, bannerFrame)
	make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bannerFrame)
	bannerTitle = make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1,
		FontFace = FONT_BOLD, Text = "", TextSize = 30, TextColor3 = COLOR_INSTALLED,
	}, bannerFrame)
	bannerSubtitle = make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
		FontFace = FONT_REGULAR, Text = "", TextSize = 17, TextColor3 = COLOR_TEXT, TextWrapped = true,
	}, bannerFrame)

	screenGui.Parent = player:WaitForChild("PlayerGui")
end

local function rebuildPips(required: number)
	for _, pip in ipairs(pips) do
		pip:Destroy()
	end
	table.clear(pips)
	for i = 1, required do
		local pip: Frame = make("Frame", {
			Name = "Pip" .. i, LayoutOrder = i, Size = UDim2.new(1 / required, -6, 1, 0),
			BackgroundColor3 = COLOR_FUSE_EMPTY, BorderSizePixel = 0,
		}, pipRow)
		corner(pip, 3)
		pips[i] = pip
	end
end

-- Skala HUD mengikuti sisi pendek layar (HP kecil -> HUD lebih kecil, tapi tetap terbaca)
local function updateScale()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local shortSide = math.min(viewport.X, viewport.Y)
	uiScale.Scale = math.clamp(shortSide / 720, 0.7, 1.2)
end

local function num(name: string, default: number): number
	local value = gameState:GetAttribute(name)
	return if type(value) == "number" then value else default
end

local function refresh()
	local required = num("FusesRequired", 5)
	if #pips ~= required then
		rebuildPips(required)
	end
	local collected = num("FusesCollected", 0)
	local installed = num("FusesInstalled", 0)
	local state = {
		phase = (gameState:GetAttribute("Phase") :: string?) or "Loading",
		collected = collected,
		installed = installed,
		required = required,
		powered = gameState:GetAttribute("PanelPowered") == true,
		gateOpen = gameState:GetAttribute("GateOpen") == true,
		localEscaped = player:GetAttribute("Escaped") == true,
		escapedCount = num("EscapedCount", 0),
		playerCount = num("PlayerCount", 1),
	}

	counterLabel.Text = ("%d/%d"):format(collected, required)
	for i, pip in ipairs(pips) do
		pip.BackgroundColor3 = if i <= installed then COLOR_INSTALLED elseif i <= collected then COLOR_FUSE else COLOR_FUSE_EMPTY
	end

	local key, text = ObjectiveRules.objectiveFor(state)
	objectiveLabel.Text = text
	if key ~= lastObjectiveKey then
		lastObjectiveKey = key
		-- kedip kecil supaya perubahan objektif terlihat
		objectiveLabel.TextTransparency = 0.6
		TweenService:Create(objectiveLabel, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	end

	if key == "Completed" then
		bannerTitle.Text = "KALIAN SELAMAT"
		bannerSubtitle.Text = "Kalian berhasil kabur dari pasar malam sebelum subuh."
		bannerFrame.Visible = true
	elseif key == "WaitingForTeam" then
		bannerTitle.Text = "KAMU SELAMAT"
		bannerSubtitle.Text = text
		bannerFrame.Visible = true
	else
		bannerFrame.Visible = false
	end
end

function HUDController:ShowToast(text: string, duration: number?)
	toastToken += 1
	local token = toastToken
	toastLabel.Text = text
	toastLabel.TextTransparency = 0
	toastLabel.BackgroundTransparency = 0.25
	task.delay(duration or 3, function()
		if token ~= toastToken then
			return
		end
		local info = TweenInfo.new(0.6)
		TweenService:Create(toastLabel, info, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
	end)
end

function HUDController:Init(_registry: { [string]: any })
	gameState = ReplicatedStorage:WaitForChild("GameState") :: Folder
	buildGui()
end

function HUDController:Start()
	for _, name in ipairs({ "Phase", "FusesCollected", "FusesInstalled", "FusesRequired", "PanelPowered", "GateOpen", "EscapedCount", "PlayerCount" }) do
		gameState:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal("Escaped"):Connect(refresh)

	local function watchCamera()
		local camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
		end
		updateScale()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()

	refresh()
end

return HUDController
