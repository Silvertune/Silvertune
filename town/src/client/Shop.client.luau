--!nonstrict
-- A bolt: gomb és ablak. Csak két nap között és a toronyból nyitható, hogy játék közben ne zavarjon.
-- A szerver dönt mindenről; itt csak az attribútumok (Coins, Owned, Head, Trail) látszanak.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local event = ReplicatedStorage:WaitForChild("TownEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local TITLE = Enum.Font.FredokaOne
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(24, 20, 34)
local ROW = Color3.fromRGB(52, 44, 70)
local GOLD = Color3.fromRGB(255, 206, 110)
local GREEN = Color3.fromRGB(130, 226, 150)
local GREY = Color3.fromRGB(120, 112, 138)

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
		corner.CornerRadius = if radius <= 1 then UDim.new(radius, 0) else UDim.new(0, radius)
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
end

local open = make("TextButton", "Open", UDim2.new(0, 16, 1, -72), UDim2.new(0, 92, 0, 40), GOLD, 20, gui)
open.AnchorPoint = Vector2.new(0, 1)
write(open, "SHOP", 20, INK)

local panel = make("Frame", "Panel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 420, 0, 420), INK, 18, gui)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Visible = false
local title = make("TextLabel", "Title", UDim2.new(0, 18, 0, 0), UDim2.new(1, -80, 0, 52), nil, nil, panel)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = make("TextButton", "Close", UDim2.new(1, -48, 0, 8), UDim2.new(0, 38, 0, 38), ROW, 12, panel)
write(close, "X", 20, WHITE)

local rows = make("ScrollingFrame", "Rows", UDim2.new(0, 12, 0, 54), UDim2.new(1, -24, 1, -64), nil, nil, panel)
rows.CanvasSize = UDim2.new(0, 0, 0, #Items * 60)
rows.ScrollBarThickness = 5

local buttons = {}
for index, item in Items do
	local row = make("Frame", item.Id, UDim2.new(0, 0, 0, (index - 1) * 60), UDim2.new(1, -10, 0, 54), ROW, 12, rows)
	local icon = make("Frame", "Icon", UDim2.new(0, 6, 0, 6), UDim2.new(0, 42, 0, 42), Color3.fromRGB(150, 138, 176), 10, row)
	for _, shape in item.Icon do
		make("Frame", "Shape", UDim2.new(shape[1], 0, shape[2], 0), UDim2.new(shape[3], 0, shape[4], 0), shape[6], if shape[5] > 0 then shape[5] else nil, icon)
	end
	local name = make("TextLabel", "ItemName", UDim2.new(0, 60, 0, 0), UDim2.new(1, -170, 1, 0), nil, nil, row)
	write(name, item.Name, 19, WHITE)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local button = make("TextButton", "Pick", UDim2.new(1, -104, 0, 8), UDim2.new(0, 96, 0, 38), GOLD, 12, row)
	button.Activated:Connect(function()
		event:FireServer("Shop", item.Id)
	end)
	buttons[item.Id] = button
end

local function update()
	local coins = player:GetAttribute("Coins") or 0
	local owned = "," .. (player:GetAttribute("Owned") or "") .. ","
	write(title, "SHOP   " .. coins .. " coins", 24, GOLD)
	for _, item in Items do
		local button = buttons[item.Id]
		if player:GetAttribute(item.Slot) == item.Id then
			write(button, "TAKE OFF", 15, INK)
			button.BackgroundColor3 = GREEN
		elseif string.find(owned, "," .. item.Id .. ",", 1, true) then
			write(button, "WEAR", 17, INK)
			button.BackgroundColor3 = GREEN
		else
			write(button, tostring(item.Price), 19, INK)
			button.BackgroundColor3 = if coins >= item.Price then GOLD else GREY
		end
	end
	local phase = workspace:GetAttribute("Phase")
	local free = phase == "Break" or phase == "Result" or player:GetAttribute("Alive") ~= true and player:GetAttribute("Role") ~= "Warden"
	open.Visible = free
	if not free then
		panel.Visible = false
	end
	gui.Enabled = workspace:GetAttribute("FilmMode") ~= true
end

local function layout()
	local view = camera.ViewportSize
	local top = GuiService:GetGuiInset().Y
	local space = view.Y - top - 16
	panel.Size = UDim2.new(0, math.min(420, view.X - 20), 0, math.min(430, space))
	panel.Position = UDim2.new(0.5, 0, 0, top + 8 + space / 2)
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		-- Telefonon jobbra fent, ahol sem a mozgás, sem az ugrás nem zavarja.
		open.AnchorPoint = Vector2.new(1, 0)
		open.Position = UDim2.new(1, -14, 0, if view.X < view.Y then top + 74 else top + 6)
	end
end

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)
for _, name in { "Phase", "FilmMode" } do
	workspace:GetAttributeChangedSignal(name):Connect(update)
end
for _, name in { "Coins", "Owned", "Head", "Trail", "Alive", "Role" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()
update()
