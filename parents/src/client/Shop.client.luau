--!nonstrict
-- A bolt gombja és ablaka. A szerver dönt mindenről; itt csak az attribútumok látszanak.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Upgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Upgrades"))
local event = ReplicatedStorage:WaitForChild("HomeEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local TITLE = Enum.Font.FredokaOne
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(52, 44, 66)
local ROW = Color3.fromRGB(255, 240, 214)
local GOLD = Color3.fromRGB(255, 206, 72)
local GREEN = Color3.fromRGB(120, 216, 124)
local GREY = Color3.fromRGB(196, 190, 200)
local ROW_HEIGHT = 74

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, name: string, position: UDim2, size: UDim2, color: Color3?, radius: number?, parent: Instance)
	local object = Instance.new(class)
	object.Name = name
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

local function write(object, text: string, size: number, color: Color3)
	object.Font = TITLE
	object.Text = text
	object.TextSize = size
	object.TextColor3 = color
	object.TextWrapped = true
	return object
end

local function shade(parent: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(WHITE, Color3.fromRGB(210, 204, 224))
	gradient.Rotation = 90
	gradient.Parent = parent
end

local function border(parent: Instance, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

local open = make("TextButton", "Open", UDim2.new(0, 16, 1, -72), UDim2.new(0, 118, 0, 46), GOLD, 22, gui)
open.AnchorPoint = Vector2.new(0, 1)
write(open, "🛒 SHOP", 20, INK)
border(open, 3)
shade(open)

local panel = make("Frame", "Panel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 440, 0, 440), WHITE, 20, gui)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Visible = false
border(panel, 4)
local title = make("TextLabel", "Title", UDim2.new(0, 18, 0, 0), UDim2.new(1, -80, 0, 54), nil, nil, panel)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = make("TextButton", "Close", UDim2.new(1, -52, 0, 8), UDim2.new(0, 40, 0, 40), Color3.fromRGB(255, 104, 104), 14, panel)
write(close, "X", 20, WHITE)
local rows = make("ScrollingFrame", "Rows", UDim2.new(0, 12, 0, 56), UDim2.new(1, -24, 1, -68), nil, nil, panel)
rows.CanvasSize = UDim2.new(0, 0, 0, #Upgrades * ROW_HEIGHT)
rows.ScrollBarThickness = 6

local buttons = {}
for index, item in Upgrades do
	local row = make("Frame", item.Id, UDim2.new(0, 0, 0, (index - 1) * ROW_HEIGHT), UDim2.new(1, -10, 0, ROW_HEIGHT - 8), ROW, 14, rows)
	write(make("TextLabel", "Icon", UDim2.new(0, 4, 0, 0), UDim2.new(0, 50, 1, 0), nil, nil, row), item.Icon, 34, INK)
	local name = write(make("TextLabel", "ItemName", UDim2.new(0, 58, 0, 5), UDim2.new(1, -162, 0, 24), nil, nil, row), item.Name, 18, INK)
	local info = write(make("TextLabel", "Info", UDim2.new(0, 58, 0, 28), UDim2.new(1, -162, 0, 34), nil, nil, row), item.Info, 13, Color3.fromRGB(128, 112, 134))
	name.TextXAlignment = Enum.TextXAlignment.Left
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextYAlignment = Enum.TextYAlignment.Top
	local button = make("TextButton", "Pick", UDim2.new(1, -100, 0, 12), UDim2.new(0, 92, 0, 42), GOLD, 14, row)
	shade(button)
	button.Activated:Connect(function()
		event:FireServer("Buy", item.Id)
	end)
	buttons[item.Id] = { button = button, name = name }
end

local function update()
	local coins = player:GetAttribute("Coins") or 0
	local canBuy = false
	write(title, "SHOP   💰 " .. coins, 24, INK)
	for _, item in Upgrades do
		local look = buttons[item.Id]
		local level = player:GetAttribute("Up_" .. item.Id) or 0
		local price = item.Prices[level + 1]
		if #item.Prices > 1 then
			look.name.Text = item.Name .. "  " .. level .. "/" .. #item.Prices
		end
		if price then
			write(look.button, "💰 " .. price, 18, INK)
			look.button.BackgroundColor3 = if coins >= price then GREEN else GREY
			canBuy = canBuy or coins >= price
		else
			write(look.button, "DONE!", 18, INK)
			look.button.BackgroundColor3 = GOLD
		end
	end
	open.BackgroundColor3 = if canBuy then GREEN else GOLD -- zöld: van mire költeni
	gui.Enabled = workspace:GetAttribute("FilmMode") ~= true
end

local function layout()
	local view = camera.ViewportSize
	local top = GuiService:GetGuiInset().Y
	local space = view.Y - top - 16
	panel.Size = UDim2.new(0, math.min(440, view.X - 20), 0, math.min(56 + #Upgrades * ROW_HEIGHT + 12, space))
	panel.Position = UDim2.new(0.5, 0, 0, top + 8 + space / 2)
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		-- Telefonon jobbra fent, ahol sem a mozgás, sem az ugrás nem zavarja.
		open.AnchorPoint = Vector2.new(1, 0)
		open.Size = UDim2.new(0, 108, 0, 42)
		open.Position = UDim2.new(1, -12, 0, if view.X < view.Y then top + 60 else top + 4)
	end
end

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)
workspace:GetAttributeChangedSignal("FilmMode"):Connect(update)
player:GetAttributeChangedSignal("Coins"):Connect(update)
for _, item in Upgrades do
	player:GetAttributeChangedSignal("Up_" .. item.Id):Connect(update)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()
update()
