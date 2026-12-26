--!nonstrict
-- Minden, amit a játékos a képernyőn lát: szabály és idő, veszélyjelző, kártyák, mosoly gomb.
-- Az állandó állapot attribútumokban érkezik, az egyszeri események a TownEvent csatornán.
-- A méreteket és a helyeket a layout() számolja ki, hogy fekvő és álló telefonon is elférjen minden.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("TownEvent")

local TITLE = Enum.Font.FredokaOne
local TEXT = Enum.Font.GothamMedium
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(24, 20, 34)
local STYLES = {
	rule = Color3.fromRGB(255, 206, 110),
	danger = Color3.fromRGB(255, 82, 88),
	good = Color3.fromRGB(130, 226, 150),
	talk = Color3.fromRGB(200, 186, 255),
}

local gui = Instance.new("ScreenGui")
gui.Name = "TownGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, radius: number)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, radius)
	round.Parent = parent
end

local function outline(parent: Instance, color: Color3, thickness: number, onText: boolean?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = if onText then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function place(object: GuiObject, name: string, ax: number, ay: number, position: UDim2, size: UDim2, parent: Instance)
	object.Name = name
	object.AnchorPoint = Vector2.new(ax, ay)
	object.Position = position
	object.Size = size
	object.BorderSizePixel = 0
	object.Parent = parent
end

local function newText(class: string, name: string, ax, ay, position, size, parent, textSize: number, font: Enum.Font, color: Color3)
	local text = Instance.new(class)
	place(text, name, ax, ay, position, size, parent)
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextSize = textSize
	text.TextColor3 = color
	text.TextWrapped = true
	text.Text = ""
	return text
end

local function newScale(parent: Instance): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	return scale
end

-- Piros képszélek: annál erősebb, minél nagyobb a veszély.
local edges = {}
for index, rotation in { 0, 180, 90, 270 } do
	local edge = Instance.new("Frame")
	local ax = if rotation == 180 then 1 else 0
	local ay = if rotation == 270 then 1 else 0
	place(edge, "Edge", ax, ay, UDim2.new(ax, 0, ay, 0), if index <= 2 then UDim2.new(0.25, 0, 1, 0) else UDim2.new(1, 0, 0.3, 0), gui)
	edge.BackgroundColor3 = Color3.fromRGB(200, 16, 30)
	edge.BackgroundTransparency = 1
	edge.ZIndex = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = rotation
	fade.Transparency = NumberSequence.new(0.1, 1)
	fade.Parent = edge
	edges[index] = edge
end

-- Felső sáv: a mai szabály és az idő
local bar = Instance.new("Frame")
place(bar, "Bar", 0.5, 0, UDim2.new(0.5, 0, 0, 14), UDim2.new(0, 430, 0, 58), gui)
local barScale = newScale(bar)
bar.BackgroundColor3 = INK
bar.BackgroundTransparency = 0.15
corner(bar, 16)
local barStroke = outline(bar, STYLES.rule, 2)
local ruleText = newText("TextLabel", "Rule", 0, 0, UDim2.new(0, 14, 0, 5), UDim2.new(1, -90, 0, 28), bar, 22, TITLE, WHITE)
ruleText.TextXAlignment = Enum.TextXAlignment.Left
local goalText = newText("TextLabel", "Goal", 0, 0, UDim2.new(0, 14, 0, 32), UDim2.new(1, -90, 0, 20), bar, 16, TEXT, Color3.fromRGB(210, 204, 224))
goalText.TextXAlignment = Enum.TextXAlignment.Left
local timeText = newText("TextLabel", "Time", 1, 0, UDim2.new(1, -12, 0, 0), UDim2.new(0, 64, 1, 0), bar, 34, TITLE, STYLES.rule)

-- Veszélyjelző a sáv alatt
local meter = Instance.new("Frame")
place(meter, "Meter", 0.5, 0, UDim2.new(0.5, 0, 0, 80), UDim2.new(0, 300, 0, 12), gui)
local meterScale = newScale(meter)
meter.BackgroundColor3 = INK
meter.BackgroundTransparency = 0.2
meter.Visible = false
corner(meter, 6)
local meterFill = Instance.new("Frame")
place(meterFill, "Fill", 0, 0, UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), meter)
meterFill.BackgroundColor3 = STYLES.danger
corner(meterFill, 6)

-- Rövid üzenet
local toast = newText("TextLabel", "Toast", 0.5, 0, UDim2.new(0.5, 0, 0.2, 0), UDim2.new(0.8, 0, 0, 44), gui, 32, TITLE, WHITE)
toast.Visible = false
toast.TextYAlignment = Enum.TextYAlignment.Top
outline(toast, INK, 3, true)

-- Nagy kártya középen
local cardFrame = Instance.new("Frame")
place(cardFrame, "Card", 0.5, 0.5, UDim2.new(0.5, 0, 0.42, 0), UDim2.new(0.86, 0, 0, 210), gui)
cardFrame.BackgroundTransparency = 1
cardFrame.Visible = false
cardFrame.ZIndex = 5
local cardScale = newScale(cardFrame)
local cardSmall = newText("TextLabel", "Small", 0.5, 0, UDim2.new(0.5, 0, 0, 0), UDim2.new(1, 0, 0, 30), cardFrame, 24, TITLE, WHITE)
local cardTitle = newText("TextLabel", "Title", 0.5, 0, UDim2.new(0.5, 0, 0, 32), UDim2.new(1, 0, 0, 120), cardFrame, 54, TITLE, STYLES.rule)
local cardText = newText("TextLabel", "Text", 0.5, 0, UDim2.new(0.5, 0, 0, 156), UDim2.new(1, 0, 0, 50), cardFrame, 22, TEXT, WHITE)
cardText.TextYAlignment = Enum.TextYAlignment.Top -- a hosszabb szöveg lefelé nőjön
for _, text in { cardSmall, cardTitle, cardText } do
	outline(text, INK, 3, true)
end

-- Elkapás: elsötétül a kép
local dark = Instance.new("Frame")
place(dark, "Dark", 0, 0, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), gui)
dark.BackgroundColor3 = Color3.fromRGB(10, 4, 10)
dark.BackgroundTransparency = 1
dark.ZIndex = 4

-- Mosoly gomb
local smileButton = newText("TextButton", "Smile", 0.5, 1, UDim2.new(0.5, 0, 1, -34), UDim2.new(0, 190, 0, 64), gui, 30, TITLE, INK)
smileButton.BackgroundTransparency = 0
smileButton.BackgroundColor3 = STYLES.rule
smileButton.Visible = false
corner(smileButton, 32)
local smileScale = newScale(smileButton)
local smileStroke = outline(smileButton, INK, 3)
local energy = Instance.new("Frame")
place(energy, "Energy", 0, 1, UDim2.new(0, 24, 1, -7), UDim2.new(1, -48, 0, 6), smileButton)
energy.BackgroundColor3 = INK
corner(energy, 3)

-- Pénz és túlélt napok
local stats = newText("TextLabel", "Stats", 0, 1, UDim2.new(0, 16, 1, -14), UDim2.new(0, 240, 0, 48), gui, 20, TITLE, WHITE)
stats.TextXAlignment = Enum.TextXAlignment.Left
outline(stats, INK, 2, true)
local build = newText("TextLabel", "Build", 1, 1, UDim2.new(1, -12, 1, -8), UDim2.new(0, 260, 0, 18), gui, 14, TEXT, WHITE)
build.TextXAlignment = Enum.TextXAlignment.Right
build.TextTransparency = 0.6
local builtAt = ReplicatedStorage:GetAttribute("WrongwickBuild")
build.Text = if builtAt then "build " .. builtAt else ""

-------------------------------------------------------------------------------
-- Elrendezés
-------------------------------------------------------------------------------

local camera = workspace.CurrentCamera
local onTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local cardY, cardBottom, toastY = 0, 0, 0

local function layout()
	local view = camera.ViewportSize
	local scale = math.clamp(math.min(view.X / 460, view.Y / 620), 0.8, 1.2)
	local portrait = view.X < view.Y

	-- Keskeny képernyőn a sáv a Roblox saját gombjai alá kerül, különben melléjük.
	local inset = GuiService:GetGuiInset()
	local top = if view.X < 900 then inset.Y + 4 else 14
	barScale.Scale = scale
	bar.Position = UDim2.new(0.5, 0, 0, top)
	bar.Size = UDim2.new(0, math.min(430, (view.X - 16) / scale), 0, 58)
	local under = top + 58 * scale
	meterScale.Scale = scale
	meter.Position = UDim2.new(0.5, 0, 0, under + 6)
	under += 6 + 12 * scale

	toast.TextSize = 32 * scale * (if portrait then 0.8 else 1)
	toastY = math.max(view.Y * 0.2, under + (if onTouch and portrait then 48 else 8)) -- álló telefonon a pénz alá
	toast.Position = UDim2.new(0.5, 0, 0, toastY)

	cardScale.Scale = scale
	cardFrame.Size = UDim2.new(0.9 / scale, 0, 0, 210)
	cardTitle.TextSize = if portrait then 40 elseif view.Y < 500 then 44 else 54
	cardY = math.max(view.Y * 0.42, under + 105 * scale)
	cardBottom = cardY + 105 * scale
	cardFrame.Position = UDim2.new(0.5, 0, 0, cardY)

	smileScale.Scale = scale
	if onTouch then
		-- Az ugrás gomb mellé, hogy a jobb hüvelykujj elérje; a bal alsó sarok a mozgásé.
		local small = math.min(view.X, view.Y) <= 500
		smileButton.AnchorPoint = Vector2.new(1, 1)
		smileButton.Position = if small then UDim2.new(1, -110, 1, -28) else UDim2.new(1, -190, 1, -110)
		stats.AnchorPoint = Vector2.new(0, 0)
		stats.Position = UDim2.new(0, 14, 0, if portrait then under + 6 else inset.Y + 4) -- fekve a sáv mellett is elfér
		stats.TextSize = 16
		build.AnchorPoint = Vector2.new(0.5, 1)
		build.Position = UDim2.new(0.5, 0, 1, -2)
		build.TextXAlignment = Enum.TextXAlignment.Center
		build.TextSize = 11
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()

-------------------------------------------------------------------------------
-- Állapot
-------------------------------------------------------------------------------

local function update()
	local phase = workspace:GetAttribute("Phase") or "Break"
	local alive = player:GetAttribute("Alive") == true
	local title = workspace:GetAttribute("RuleTitle") or ""
	ruleText.Text = if title ~= "" then title else "A new rule is coming"
	local goal = player:GetAttribute("Goal") or ""
	if phase == "Card" and player:GetAttribute("Role") == "Warden" then
		goal = "You are the Warden"
	elseif phase == "Round" and not alive and goal == "" then
		goal = "You were taken. Watch from the clock tower."
	elseif phase == "Result" then
		goal = "Get ready for tomorrow"
	elseif phase == "Break" then
		goal = "Meet everyone on the square"
	elseif goal == "" then
		goal = "Survive until the time runs out"
	end
	goalText.Text = goal
	timeText.Text = tostring(workspace:GetAttribute("TimeLeft") or 0)
	timeText.Visible = phase ~= "Result"

	local danger = if alive then player:GetAttribute("Danger") or 0 else 0
	meter.Visible = danger > 0
	meterFill.Size = UDim2.new(danger, 0, 1, 0)
	for _, edge in edges do
		edge.BackgroundTransparency = 1 - danger * 0.75
	end
	local freeze = workspace:GetAttribute("Freeze") == true
	barStroke.Color = if danger > 0 or freeze then STYLES.danger else STYLES.rule

	local smiling = player:GetAttribute("Smile") == true
	-- Ugyanaz a gomb mosolyog és integet; egyszerre csak az egyikre van szükség.
	local waves = workspace:GetAttribute("CanWave") == true
	local warden = player:GetAttribute("Role") == "Warden"
	local verb = if warden then "CATCH" elseif waves then "WAVE" else "SMILE"
	smileButton.Visible = warden and phase == "Round" or alive and phase == "Round" and (waves or workspace:GetAttribute("CanSmile") == true)
	smileButton.Text = if smiling then ":D" elseif onTouch then verb elseif UserInputService.KeyboardEnabled then verb .. " [F]" else verb .. " [Y]"
	smileButton.BackgroundColor3 = if smiling then STYLES.good elseif player:GetAttribute("Watched") or player:GetAttribute("Waving") then STYLES.danger else STYLES.rule
	energy.Visible = not waves and not warden
	smileStroke.Thickness = if smiling then 5 else 3
	energy.Size = UDim2.new(player:GetAttribute("SmileEnergy") or 1, -48, 0, 6)

	stats.Text = "Day " .. (player:GetAttribute("Streak") or 0) .. "   Best " .. (player:GetAttribute("Best") or 0) .. "\nCoins " .. (player:GetAttribute("Coins") or 0)
	gui.Enabled = workspace:GetAttribute("FilmMode") ~= true
end

for _, name in { "Phase", "RuleTitle", "TimeLeft", "Freeze", "CanSmile", "CanWave", "FilmMode" } do
	workspace:GetAttributeChangedSignal(name):Connect(update)
end
for _, name in { "Alive", "Danger", "Goal", "Smile", "SmileEnergy", "Watched", "Waving", "Role", "Streak", "Best", "Coins" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()

local function toggleSmile()
	if smileButton.Visible and (workspace:GetAttribute("CanWave") or player:GetAttribute("Role") == "Warden") then
		event:FireServer("Act")
	elseif smileButton.Visible then
		event:FireServer("Smile", player:GetAttribute("Smile") ~= true)
	end
end
smileButton.Activated:Connect(toggleSmile)
UserInputService.InputBegan:Connect(function(input, handled)
	if not handled and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY) then
		toggleSmile()
	end
end)

-- "Senki sem néz fel": a szerver csak innen tudhatja, merre néz a kamera.
task.spawn(function()
	local sent = nil
	while true do
		task.wait(0.1)
		if workspace:GetAttribute("Sky") then
			local tilt = workspace.CurrentCamera.CFrame.LookVector.Y
			local look = "level"
			if tilt < (if sent == "down" then -0.42 else -0.5) then -- kis ráhagyás, hogy ne villogjon
				look = "down"
			elseif tilt > (if sent == "up" then 0.08 else 0.15) then
				look = "up"
			end
			if look ~= sent then
				sent = look
				event:FireServer("Look", look)
			end
		else
			sent = nil
		end
	end
end)

-------------------------------------------------------------------------------
-- Események
-------------------------------------------------------------------------------

local cardId, toastId = 0, 0

local function showCard(data)
	cardId += 1
	local id = cardId
	toast.Visible = false
	cardSmall.Text = data.small
	cardTitle.Text = data.title
	cardTitle.TextColor3 = STYLES[data.style] or WHITE
	cardText.Text = data.text
	cardFrame.Visible = true
	cardFrame.Position = UDim2.new(0.5, 0, 0, cardY - 40)
	TweenService:Create(cardFrame, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, cardY) }):Play()
	task.wait(data.time)
	if id == cardId then
		cardFrame.Visible = false
	end
end

local function showToast(data)
	toastId += 1
	local id = toastId
	toast.Text = data.text
	toast.TextColor3 = STYLES[data.style] or WHITE
	toast.Position = UDim2.new(0.5, 0, 0, if cardFrame.Visible then cardBottom else toastY) -- ne takarják egymást
	toast.Visible = true
	task.wait(2.4)
	if id == toastId then
		toast.Visible = false
	end
end

local function showCaught(data)
	TweenService:Create(dark, TweenInfo.new(1.4), { BackgroundTransparency = 0.05 }):Play()
	task.wait(1.6)
	task.spawn(showCard, { small = "YOU BROKE THE RULE", title = "IT TOOK YOU", text = data.reason, style = "danger", time = 3.4 })
	task.wait(1.4)
	TweenService:Create(dark, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
end

event.OnClientEvent:Connect(function(kind, data)
	if kind == "Card" then
		showCard(data)
	elseif kind == "Toast" then
		showToast(data)
	elseif kind == "Caught" then
		showCaught(data)
	end
end)
