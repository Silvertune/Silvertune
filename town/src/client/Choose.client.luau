--!nonstrict
-- Két dolog a hatalomhoz: a holnapi szabály kiválasztása a szünetben, és piros körvonal
-- a szabályszegőkön annak, aki ma a Felügyelő.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local event = ReplicatedStorage:WaitForChild("TownEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local INK = Color3.fromRGB(24, 20, 34)
local GOLD = Color3.fromRGB(255, 206, 110)
local FONT = Enum.Font.FredokaOne

local gui = Instance.new("ScreenGui")
gui.Name = "ChooseGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = INK
panel.BackgroundTransparency = 0.1
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui

local function round(object: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end
round(panel, 18)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.new(0, 10, 0, 6)
title.Size = UDim2.new(1, -20, 0, 34)
title.BackgroundTransparency = 1
title.Font = FONT
title.TextSize = 22
title.TextColor3 = GOLD
title.Text = "YOU MAKE TOMORROW'S RULE"
title.Parent = panel

local buttons = {}
for index = 1, 3 do
	local button = Instance.new("TextButton")
	button.Name = "Choice" .. index
	button.Position = UDim2.new(0, 14, 0, 44 + (index - 1) * 54)
	button.Size = UDim2.new(1, -28, 0, 46)
	button.BackgroundColor3 = GOLD
	button.BorderSizePixel = 0
	button.Font = FONT
	button.TextSize = 19
	button.TextColor3 = INK
	button.TextWrapped = true
	button.Text = ""
	button.Parent = panel
	round(button, 14)
	button.Activated:Connect(function()
		event:FireServer("Pick", index)
		panel.Visible = false
	end)
	buttons[index] = button
end

local function layout()
	local view = camera.ViewportSize
	local top = GuiService:GetGuiInset().Y + 70
	panel.Size = UDim2.new(0, math.min(400, view.X - 20), 0, 212)
	panel.Position = UDim2.new(0.5, 0, 0, math.max(view.Y * 0.5, top + 106))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()

event.OnClientEvent:Connect(function(kind, titles)
	if kind == "Choose" then
		for index, button in buttons do
			button.Text = titles and titles[index] or ""
			button.Visible = button.Text ~= ""
		end
		panel.Visible = titles ~= nil and workspace:GetAttribute("FilmMode") ~= true
	end
end)

-- Csak a Felügyelő gépén jelenik meg, a többiek nem látják.
local marks = {}
while true do
	task.wait(0.15)
	local warden = player:GetAttribute("Role") == "Warden"
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local mark = marks[other]
		if warden and character and other:GetAttribute("Guilty") then
			if not mark or mark.Parent ~= character then
				mark = Instance.new("Highlight")
				mark.FillColor = Color3.fromRGB(255, 60, 70)
				mark.FillTransparency = 0.5
				mark.OutlineColor = Color3.fromRGB(255, 255, 255)
				mark.Parent = character
				marks[other] = mark
			end
		elseif mark then
			mark:Destroy()
			marks[other] = nil
		end
	end
	for other in marks do
		if not other.Parent then
			marks[other] = nil
		end
	end
end
