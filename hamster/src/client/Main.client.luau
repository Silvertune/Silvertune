--!nonstrict
-- Minden, amit a játékos a képernyőn lát: a hörcsög állapota, pénz, hátizsák, bolt, üzenetek,
-- és az első percben egy nyíl, ami mutatja, mit kell csinálni.
-- A méreteket és a helyeket a layout() számolja ki, hogy fekvő és álló telefonon is elférjen minden.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Shapes = require(Shared:WaitForChild("Shapes"))
local event = ReplicatedStorage:WaitForChild("HamsterEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local FONT = Enum.Font.FredokaOne
local WHITE = Color3.fromRGB(255, 255, 255)
local C = Config.Colors
local GREY = Color3.fromRGB(186, 178, 200)

local gui = Instance.new("ScreenGui")
gui.Name = "HamsterGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, name: string, parent: Instance, anchor: Vector2, position: UDim2, size: UDim2, color: Color3?, radius: number?)
	local object = Instance.new(class)
	object.Name = name
	object.AnchorPoint = anchor
	object.Position = position
	object.Size = size
	object.BorderSizePixel = 0
	object.BackgroundTransparency = if color then 0 else 1
	if color then
		object.BackgroundColor3 = color
	end
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = object
	end
	object.Parent = parent
	return object
end

local function outline(parent: Instance, color: Color3, thickness: number, onText: boolean?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = if onText then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function write(object, text: string, size: number, color: Color3, align: Enum.TextXAlignment?)
	object.Font = FONT
	object.Text = text
	object.TextSize = size
	object.TextColor3 = color
	object.TextWrapped = true
	if align then
		object.TextXAlignment = align
	end
	return object
end

local function scaler(parent: Instance): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	return scale
end

-- Színátmenet felülről lefelé, hogy a gombok domborúnak látsszanak.
local function shine(parent: Instance, amount: number)
	local gradient = Instance.new("UIGradient")
	local dark = math.floor(255 * (1 - amount))
	gradient.Color = ColorSequence.new(WHITE, Color3.fromRGB(dark, dark, dark))
	gradient.Rotation = 90
	gradient.Parent = parent
end

-- Rajzolt ikonok: lekerekített téglalapok { x, y, szélesség, magasság, sarok, szín } egy 40-es négyzetben.
local INK, CREAM = C.ink, Color3.fromRGB(255, 244, 220)
local FUR, PINK = Color3.fromRGB(255, 178, 84), Color3.fromRGB(255, 156, 170)
local RED, BRONZE = Color3.fromRGB(232, 66, 56), Color3.fromRGB(222, 146, 28)
local ICONS = {
	hamster = {
		{ 2, 3, 12, 12, 6, FUR }, { 26, 3, 12, 12, 6, FUR }, { 5, 6, 6, 6, 3, PINK }, { 29, 6, 6, 6, 3, PINK },
		{ 3, 6, 34, 31, 15, FUR }, { 7, 20, 14, 13, 6, CREAM }, { 19, 20, 14, 13, 6, CREAM },
		{ 9, 13, 6, 8, 3, INK }, { 25, 13, 6, 8, 3, INK }, { 10, 14, 2, 3, 1, WHITE }, { 26, 14, 2, 3, 1, WHITE },
		{ 17, 20, 6, 4, 2, PINK }, { 17, 26, 3, 4, 1, WHITE }, { 20, 26, 3, 4, 1, WHITE },
	},
	coin = {
		{ 2, 2, 36, 36, 18, BRONZE }, { 4, 3, 32, 32, 16, Color3.fromRGB(255, 226, 92) }, { 15, 18, 10, 9, 5, BRONZE },
		{ 10, 12, 5, 6, 2, BRONZE }, { 17, 9, 6, 7, 3, BRONZE }, { 25, 12, 5, 6, 2, BRONZE },
	},
	bag = { { 13, 2, 14, 12, 6, INK }, { 16, 5, 8, 8, 4, WHITE }, { 6, 8, 28, 29, 9, C.berry }, { 6, 8, 28, 9, 5, C.sky }, { 11, 23, 18, 11, 4, C.sun }, { 18, 21, 4, 6, 2, INK } },
	speed = { { 3, 10, 12, 4, 2, WHITE }, { 1, 18, 11, 4, 2, WHITE }, { 14, 6, 13, 22, 5, C.berry }, { 14, 18, 23, 12, 6, C.berry }, { 13, 29, 25, 5, 2, WHITE }, { 21, 14, 7, 3, 1, WHITE }, { 24, 19, 7, 3, 1, WHITE } },
	sauce = { { 16, 1, 8, 8, 3, C.leaf }, { 13, 8, 14, 7, 3, WHITE }, { 9, 12, 22, 27, 7, RED }, { 11, 20, 18, 11, 3, CREAM }, { 17, 22, 6, 7, 3, RED } },
	magnet = { { 5, 4, 30, 34, 15, RED }, { 14, 0, 12, 27, 6, Color3.fromRGB(176, 140, 255) }, { 5, 3, 9, 9, 1, WHITE }, { 26, 3, 9, 9, 1, WHITE } },
}
ICONS.helper = ICONS.hamster

local function icon(id: string, parent: Instance, x: number, y: number, size: number)
	local holder = make("Frame", "Picture", parent, Vector2.new(0, 0), UDim2.new(0, x, 0, y), UDim2.new(0, size, 0, size))
	local k = size / 40
	for index, piece in ICONS[id] do
		local part = make("Frame", "Bit", holder, Vector2.new(0, 0), UDim2.new(0, piece[1] * k, 0, piece[2] * k), UDim2.new(0, piece[3] * k, 0, piece[4] * k), piece[6], math.max(1, piece[5] * k))
		part.ZIndex = 1 + index
	end
	return holder
end

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local at, zero = UDim2.new, Vector2.new(0, 0)

-- Felső sáv: méret, nap, haladás a következő méretig, és hogy mi a teendő
local bar = make("Frame", "Bar", gui, Vector2.new(0.5, 0), at(0.5, 0, 0, 14), at(0, 400, 0, 78), WHITE, 18)
outline(bar, C.ink, 3)
local barScale = scaler(bar)
local sizeText = write(make("TextLabel", "Size", bar, zero, at(0, 74, 0, 4), at(0.65, -30, 0, 26)), "", 21, C.ink, LEFT)
local dayText = write(make("TextLabel", "Day", bar, Vector2.new(1, 0), at(1, -16, 0, 4), at(0.4, 0, 0, 26)), "", 21, C.berry, RIGHT)
local track = make("Frame", "Track", bar, zero, at(0, 74, 0, 31), at(1, -88, 0, 17), Color3.fromRGB(226, 214, 238), 8)
outline(track, C.ink, 2)
local fill = make("Frame", "Fill", track, zero, at(0, 0, 0, 0), at(0, 0, 1, 0), C.leaf, 8)
shine(fill, 0.2)
icon("hamster", bar, 8, 8, 60)
local goalText = write(make("TextLabel", "Goal", bar, zero, at(0, 70, 0, 51), at(1, -78, 0, 24)), "", 17, C.ink)

-- Pénz, hátizsák, bolt gomb
local coinPill = make("Frame", "Coins", gui, zero, at(0, 14, 0, 14), at(0, 128, 0, 40), C.sun, 20)
outline(coinPill, C.ink, 3)
shine(coinPill, 0.12)
local coinScale = scaler(coinPill)
icon("coin", coinPill, 4, 4, 32)
local coinText = write(make("TextLabel", "Amount", coinPill, zero, at(0, 42, 0, 0), at(1, -50, 1, 0)), "0", 22, C.ink, LEFT)

local bagPill = make("Frame", "Bag", gui, zero, at(0, 14, 0, 62), at(0, 128, 0, 40), WHITE, 20)
outline(bagPill, C.ink, 3)
local bagScale = scaler(bagPill)
local bagFill = make("Frame", "Fill", bagPill, zero, at(0, 0, 0, 0), at(0, 0, 1, 0), C.sky, 20)
bagFill.BackgroundTransparency = 0.35
icon("bag", bagPill, 5, 4, 31).ZIndex = 2
local bagText = write(make("TextLabel", "Amount", bagPill, zero, at(0, 42, 0, 0), at(1, -48, 1, 0)), "", 21, C.ink, LEFT)
bagText.ZIndex = 2

local starText = write(make("TextLabel", "Stars", gui, zero, at(0, 18, 0, 108), at(0, 200, 0, 24)), "", 18, WHITE, LEFT)
outline(starText, C.ink, 2.5, true)

local shopButton = write(make("TextButton", "Shop", gui, Vector2.new(1, 0), at(1, -14, 0, 14), at(0, 112, 0, 48), C.leaf, 24), "SHOP", 24, WHITE)
outline(shopButton, C.ink, 3)
shine(shopButton, 0.2)
outline(shopButton, Color3.fromRGB(44, 120, 60), 2, true)
local shopScale = scaler(shopButton)
local shopLabel = make("Frame", "Badge", shopButton, Vector2.new(0.5, 0.5), at(1, -8, 0, 6), at(0, 26, 0, 26), C.berry, 13)
outline(shopLabel, C.ink, 2)
write(make("TextLabel", "Mark", shopLabel, zero, at(0, 0, 0, 0), at(1, 0, 1, 0)), "!", 20, WHITE)

-- Nagy "+pénz" etetéskor
local gain = write(make("TextLabel", "Gain", gui, Vector2.new(0.5, 0.5), at(0.5, 0, 0.66, 0), at(0, 300, 0, 60)), "", 44, C.sun)
outline(gain, C.ink, 3.5, true)
gain.Visible = false
local gainScale = scaler(gain)

-- Rövid üzenet és nagy kártya
local toast = write(make("TextLabel", "Toast", gui, Vector2.new(0.5, 0), at(0.5, 0, 0.25, 0), at(0.86, 0, 0, 40)), "", 30, WHITE)
toast.TextYAlignment = Enum.TextYAlignment.Top
outline(toast, C.ink, 3, true)
toast.Visible = false
local card = make("Frame", "Card", gui, Vector2.new(0.5, 0), at(0.5, 0, 0.3, 0), at(0.9, 0, 0, 170))
local cardScale = scaler(card)
card.Visible = false
card.ZIndex = 4
local cardSmall = write(make("TextLabel", "Small", card, zero, at(0, 0, 0, 0), at(1, 0, 0, 28)), "", 24, WHITE)
local cardTitle = write(make("TextLabel", "Title", card, zero, at(0, 0, 0, 28), at(1, 0, 0, 84)), "", 56, C.sun)
local cardText = write(make("TextLabel", "Text", card, zero, at(0, 0, 0, 114), at(1, 0, 0, 56)), "", 22, WHITE)
cardText.TextYAlignment = Enum.TextYAlignment.Top
for _, text in { cardSmall, cardTitle, cardText } do
	outline(text, C.ink, 3, true)
end

local build = write(make("TextLabel", "Build", gui, Vector2.new(0.5, 1), at(0.5, 0, 1, -2), at(0, 260, 0, 14)), "", 11, WHITE)
build.TextTransparency = 0.5
local builtAt = ReplicatedStorage:GetAttribute("GiantHamsterBuild")
build.Text = if builtAt then "build " .. builtAt else ""

-------------------------------------------------------------------------------
-- Bolt
-------------------------------------------------------------------------------

local ROW = 62
local panel = make("Frame", "Panel", gui, Vector2.new(0.5, 0.5), at(0.5, 0, 0.5, 0), at(0, 420, 0, 400), C.cream, 20)
outline(panel, C.ink, 4)
panel.Visible = false
panel.ZIndex = 6
local header = make("Frame", "Header", panel, zero, at(0, 0, 0, 0), at(1, 0, 0, 54), C.leaf, 20)
shine(header, 0.15)
make("Frame", "HeaderFoot", panel, zero, at(0, 0, 0, 51), at(1, 0, 0, 3), C.ink)
local panelTitle = write(make("TextLabel", "Title", panel, zero, at(0, 18, 0, 0), at(1, -80, 0, 52)), "", 25, WHITE, LEFT)
outline(panelTitle, C.ink, 2.5, true)
local close = write(make("TextButton", "Close", panel, Vector2.new(1, 0), at(1, -10, 0, 8), at(0, 36, 0, 36), C.berry, 12), "X", 22, WHITE)
outline(close, C.ink, 2)
local rows = make("ScrollingFrame", "Rows", panel, zero, at(0, 12, 0, 62), at(1, -24, 1, -72))
rows.CanvasSize = at(0, 0, 0, #Config.Upgrades * ROW)
rows.ScrollBarThickness = 5
local ROW_COLORS = { C.berry, C.sky, Color3.fromRGB(255, 160, 80), Color3.fromRGB(176, 140, 255), C.leaf }
local lines = {}
for index, upgrade in Config.Upgrades do
	local row = make("Frame", upgrade.Id, rows, zero, at(0, 0, 0, (index - 1) * ROW), at(1, -10, 0, ROW - 6), WHITE, 14)
	local badge = make("Frame", "Badge", row, Vector2.new(0, 0.5), at(0, 7, 0.5, 0), at(0, 44, 0, 44), ROW_COLORS[index], 12)
	shine(badge, 0.15)
	icon(upgrade.Id, badge, 6, 5, 32)
	local level = write(make("TextLabel", "Level", badge, Vector2.new(1, 1), at(1, 5, 1, 5), at(0, 24, 0, 18), C.ink, 9), "", 14, WHITE)
	level.ZIndex = 20
	write(make("TextLabel", "ItemName", row, zero, at(0, 58, 0, 5), at(1, -164, 0, 24)), upgrade.Name, 18, C.ink, LEFT)
	local effect = write(make("TextLabel", "Effect", row, zero, at(0, 58, 0, 29), at(1, -164, 0, 20)), "", 14, Color3.fromRGB(128, 108, 150), LEFT)
	local button = write(make("TextButton", "Buy", row, Vector2.new(1, 0.5), at(1, -8, 0.5, 0), at(0, 92, 0, 40), C.leaf, 14), "", 19, WHITE)
	outline(button, C.ink, 2)
	outline(button, Color3.fromRGB(70, 60, 90), 1.5, true)
	shine(button, 0.18)
	button.Activated:Connect(function()
		event:FireServer("Buy", upgrade.Id)
	end)
	lines[upgrade.Id] = { level = level, effect = effect, button = button }
end
shopButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)

-------------------------------------------------------------------------------
-- Elrendezés
-------------------------------------------------------------------------------

local toastY, cardY = 0, 0

local function layout()
	local screen = camera.ViewportSize
	local inset = GuiService:GetGuiInset().Y
	local portrait = screen.X < screen.Y
	local scale = math.clamp(math.min(screen.X / 420, screen.Y / 560), 0.72, 1.15)
	for _, item in { barScale, coinScale, bagScale, shopScale } do
		item.Scale = scale
	end
	local top = if screen.X < 760 then inset + 4 else 12
	bar.Position = at(0.5, 0, 0, top)
	bar.Size = at(0, math.min(400, (screen.X - 20) / scale), 0, 78)
	local under = top + 78 * scale
	shopButton.AnchorPoint = Vector2.new(1, 0)
	if portrait then
		-- Álló telefon: egy sorban a sáv alatt.
		coinPill.Position = at(0, 10, 0, under + 10)
		bagPill.Position = at(0, 10 + 138 * scale, 0, under + 10)
		shopButton.Position = at(1, -10, 0, under + 7)
		starText.Position = at(0, 14, 0, under + 14 + 42 * scale)
		under += 24 + 58 * scale
	else
		coinPill.Position = at(0, 14, 0, inset + 6)
		bagPill.Position = at(0, 14, 0, inset + 14 + 40 * scale)
		-- A jobb felső sarokban gépen a Roblox névlistája van, ezért a bolt is balra kerül.
		shopButton.AnchorPoint = zero
		shopButton.Position = at(0, 14, 0, inset + 22 + 80 * scale)
		starText.Position = at(0, 18, 0, inset + 28 + 128 * scale)
	end
	toast.TextSize = math.floor(30 * scale * (if portrait then 0.85 else 1))
	toastY = under + 10
	toast.Position = at(0.5, 0, 0, toastY)
	cardScale.Scale = scale
	card.Size = at(0.92 / scale, 0, 0, 170)
	cardTitle.TextSize = if portrait then 38 else 50
	cardY = math.max(under + 48 * scale, screen.Y * 0.24)
	card.Position = at(0.5, 0, 0, cardY)
	gain.TextSize = math.floor(44 * scale)
	local space = screen.Y - inset - 16
	panel.Size = at(0, math.min(430, screen.X - 20), 0, math.min(72 + #Config.Upgrades * ROW, space))
	panel.Position = at(0.5, 0, 0, inset + 8 + space / 2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()

-------------------------------------------------------------------------------
-- Állapot
-------------------------------------------------------------------------------

local function get(name: string, default)
	local value = player:GetAttribute(name)
	return if value == nil then default else value
end

local function levelOf(id: string): number
	return get("Level_" .. id, 0)
end

local function canBuy(): boolean
	local coins = get("Coins", 0)
	for _, upgrade in Config.Upgrades do
		local level = levelOf(upgrade.Id)
		if level < upgrade.Max and coins >= Config.price(upgrade.Id, level) then
			return true
		end
	end
	return false
end

local function update()
	local stage = workspace:GetAttribute("Stage") or 1
	local size, next_ = Config.Stages[stage], Config.Stages[stage + 1]
	local coins, bag = get("Coins", 0), get("Bag", 0)
	local capacity = Config.effect("bag", levelOf("bag"))
	local mode = workspace:GetAttribute("Mode") or "Idle"
	sizeText.Text = size.Name .. " SIZE"
	dayText.Text = "DAY " .. (workspace:GetAttribute("Day") or 1)
	fill.Size = at(math.max(0.04, workspace:GetAttribute("Progress") or 0), 0, 1, 0)

	local craving = Config.food(workspace:GetAttribute("Craving") or "")
	local goal, color = "", C.ink
	if mode == "Launch" then
		goal, color = "TO SPACE!", C.berry
	elseif mode == "Roll" then
		goal, color = "He is rolling! Dodge him!", C.berry
	elseif bag >= capacity then
		goal, color = "Bag full! Run to the hamster!", C.berry
	elseif get("Bites", 0) < 3 then
		goal = if bag == 0 then "Walk over snacks to pick them up" else "Now bring them to the hamster!"
	elseif levelOf("bag") == 0 and coins >= Config.price("bag", 0) then
		goal, color = "Open the SHOP for a bigger bag!", C.berry
	elseif craving then
		local left = math.max(0, math.ceil((workspace:GetAttribute("CravingEnd") or 0) - workspace:GetServerTimeNow()))
		goal, color = "He wants " .. craving.Name .. "! x" .. Config.CravingBonus .. " coins (" .. left .. ")", C.berry
	elseif workspace:GetAttribute("Hungry") then
		goal, color = "He is hungry! Snacks count x2", C.berry
	elseif next_ then
		goal = "Next: " .. next_.Name .. " size"
		for _, food in Config.Foods do
			if food.Stage == stage + 1 then
				goal = "Next: " .. next_.Name .. " size + " .. food.Place
			end
		end
	else
		goal = "Fill the bar to send him to space!"
	end
	goalText.Text = goal
	goalText.TextColor3 = color

	coinText.Text = Config.short(coins)
	bagText.Text = bag .. "/" .. capacity
	bagFill.Size = at(math.min(1, bag / capacity), 0, 1, 0)
	bagFill.BackgroundColor3 = if bag >= capacity then C.berry else C.sky
	local stars = get("Stars", 0)
	starText.Text = if stars > 0 then stars .. (if stars == 1 then " STAR" else " STARS") .. "  +" .. stars * Config.StarBonus * 100 .. "%" else ""
	starText.Visible = stars > 0
	shopLabel.Visible = canBuy() and not panel.Visible

	panelTitle.Text = "SHOP    " .. Config.short(coins) .. " coins"
	for _, upgrade in Config.Upgrades do
		local line, level = lines[upgrade.Id], levelOf(upgrade.Id)
		line.level.Text = tostring(level)
		if level >= upgrade.Max then
			line.effect.Text = Config.effectText(upgrade.Id, level, true)
			line.button.Text = "MAX"
			line.button.BackgroundColor3 = C.sun
		else
			local price = Config.price(upgrade.Id, level)
			line.effect.Text = Config.effectText(upgrade.Id, level, false)
			line.button.Text = Config.short(price)
			line.button.BackgroundColor3 = if coins >= price then C.leaf else GREY
		end
	end
	gui.Enabled = workspace:GetAttribute("FilmMode") ~= true
end

for _, name in { "Stage", "Progress", "Day", "Mode", "Craving", "Hungry", "FilmMode" } do
	workspace:GetAttributeChangedSignal(name):Connect(update)
end
for _, name in { "Coins", "Bag", "Stars", "Bites" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
for _, upgrade in Config.Upgrades do
	player:GetAttributeChangedSignal("Level_" .. upgrade.Id):Connect(update)
end
panel:GetPropertyChangedSignal("Visible"):Connect(update)
update()

-------------------------------------------------------------------------------
-- Események
-------------------------------------------------------------------------------

local toastId, cardId, gainId, gainSum = 0, 0, 0, 0

local function showToast(data)
	toastId += 1
	local id = toastId
	toast.Text = data.text
	toast.TextColor3 = if data.style == "sun" then C.sun elseif data.style == "leaf" then C.leaf elseif data.style == "berry" then C.berry else WHITE
	toast.Visible = true
	task.wait(2.6)
	if id == toastId then
		toast.Visible = false
	end
end

local function showCard(data)
	cardId += 1
	local id = cardId
	toast.Visible = false
	cardSmall.Text, cardTitle.Text, cardText.Text = data.small, data.title, data.text
	cardTitle.TextColor3 = if data.style == "berry" then C.berry else C.sun
	card.Visible = true
	card.Position = at(0.5, 0, 0, cardY - 30)
	TweenService:Create(card, TweenInfo.new(0.25), { Position = at(0.5, 0, 0, cardY) }):Play()
	task.wait(data.time)
	if id == cardId then
		card.Visible = false
	end
end

local function showGain(data)
	gainId += 1
	local id = gainId
	gainSum += data.amount
	gain.Text = "+" .. Config.short(gainSum)
	gain.Visible = true
	gainScale.Scale = 1.25
	TweenService:Create(gainScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	task.wait(1.1)
	if id == gainId then
		gainSum = 0
		gain.Visible = false
	end
end

event.OnClientEvent:Connect(function(kind, data)
	if kind == "Toast" then
		showToast(data)
	elseif kind == "Card" then
		showCard(data)
	elseif kind == "Gain" then
		showGain(data)
	elseif kind == "Push" then
		-- A saját karakterét mindenki maga mozgatja, ezért a lökés itt történik.
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			humanoid.PlatformStand = true -- egy pillanatra elengedi magát, különben a futás lefékezné
			root.AssemblyLinearVelocity = data.velocity
			task.wait(0.7)
			humanoid.PlatformStand = false
		end
	end
end)

-------------------------------------------------------------------------------
-- Nyíl a kezdőknek: a legközelebbi ételre, tele zsáknál a hörcsögre mutat
-------------------------------------------------------------------------------

local map = workspace:WaitForChild("Map", 60)
local foods = map:WaitForChild("Foods", 60)
local arrow = Instance.new("Folder")
arrow.Name = "Arrow"
arrow.Parent = map
local yellow = Color3.fromRGB(255, 226, 60)
local shaft = Shapes.deco(arrow, "Shaft", Vector3.new(0.9, 2.2, 0.5), Vector3.new(0, -50, 0), yellow, Enum.Material.Neon)
local tips = {}
for index = 1, 2 do
	tips[index] = Shapes.wedge(arrow, "Tip", Vector3.new(0.5, 1.6, 1.3), CFrame.new(0, -50, 0), yellow, Enum.Material.Neon)
end
local target = nil

RunService.Heartbeat:Connect(function()
	local spot = target or Vector3.new(0, -60, 0)
	local now = os.clock()
	local frame = CFrame.new(spot + Vector3.new(0, 1 + math.abs(math.sin(now * 4)) * 1.2, 0)) * CFrame.Angles(0, now * 2, 0)
	shaft.CFrame = frame * CFrame.new(0, 2.6, 0)
	tips[1].CFrame = frame * CFrame.new(-0.65, 0.8, 0) * CFrame.Angles(math.pi, math.pi / 2, 0)
	tips[2].CFrame = frame * CFrame.new(0.65, 0.8, 0) * CFrame.Angles(math.pi, -math.pi / 2, 0)
end)

-- Köszöntés az új játékosnak
task.delay(2, function()
	if get("Bites", 0) == 0 and workspace:GetAttribute("FilmMode") ~= true then
		showCard({ small = "WELCOME!", title = "FEED THE HAMSTER", text = "He never stops growing.", style = "sun", time = 3 })
	end
end)

while true do
	task.wait(0.3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local bag = get("Bag", 0)
	target = nil
	if root and workspace:GetAttribute("FilmMode") ~= true then
		local capacity = Config.effect("bag", levelOf("bag"))
		if bag >= capacity and get("Bites", 0) < 60 then
			target = Vector3.new(0, (workspace:GetAttribute("Height") or 2) * 1.12 + 5, 0)
		elseif get("Bites", 0) < 12 then
			local best = math.huge
			for _, food in foods:GetChildren() do
				local part = food:FindFirstChild("Piece")
				local far = part and (part.Position - root.Position).Magnitude or math.huge
				if far < best then
					best, target = far, part.Position + Vector3.new(0, 1.2, 0)
				end
			end
		end
	end
	if workspace:GetAttribute("Craving") then
		update() -- a visszaszámlálás miatt
	end
end
