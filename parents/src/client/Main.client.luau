--!nonstrict
-- Minden, amit a játékos a képernyőn lát: cél és idő, nevelő gombok, GROUNDED!, bizonyítvány.
-- Az állandó állapot attribútumokban érkezik, az egyszeri események a HomeEvent csatornán.
-- A méreteket és a helyeket a layout() számolja ki, hogy fekvő és álló telefonon is elférjen minden.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local event = ReplicatedStorage:WaitForChild("HomeEvent")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local actors = workspace:WaitForChild("Map"):WaitForChild("Actors")

local TITLE = Enum.Font.FredokaOne
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(52, 44, 66)
local RED = Color3.fromRGB(236, 50, 62)
local STYLES = {
	gold = Color3.fromRGB(255, 214, 84),
	danger = Color3.fromRGB(255, 104, 104),
	good = Color3.fromRGB(140, 236, 150),
	talk = Color3.fromRGB(176, 206, 255),
}
local COLORS = { Color3.fromRGB(255, 204, 72), Color3.fromRGB(110, 206, 255), Color3.fromRGB(150, 228, 130) }

local gui = Instance.new("ScreenGui")
gui.Name = "HomeGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, name: string, ax: number, ay: number, position: UDim2, size: UDim2, color: Color3?, radius: number?, parent: Instance)
	local object = Instance.new(class)
	object.Name = name
	object.AnchorPoint = Vector2.new(ax, ay)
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

local function outline(parent: Instance, color: Color3, thickness: number, onText: boolean?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = if onText then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

-- Finom átmenet felülről lefelé, hogy a gombok domborúnak látsszanak
local function shade(parent: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(WHITE, Color3.fromRGB(206, 200, 222))
	gradient.Rotation = 90
	gradient.Parent = parent
end

-- Fényes csík a gomb tetején
local function shine(parent: Instance)
	local strip = make("Frame", "Shine", 0.5, 0, UDim2.new(0.5, 0, 0, 5), UDim2.new(1, -24, 0, 7), WHITE, 4, parent)
	strip.BackgroundTransparency = 0.5
end

local function newScale(parent: Instance): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	return scale
end

-- Felső sáv: napszak, cél, idő
local bar = make("Frame", "Bar", 0.5, 0, UDim2.new(0.5, 0, 0, 14), UDim2.new(0, 440, 0, 56), WHITE, 18, gui)
outline(bar, INK, 3)
shade(bar)
local barScale = newScale(bar)
local goalText = write(make("TextLabel", "Goal", 0, 0, UDim2.new(0, 14, 0, 0), UDim2.new(1, -92, 1, 0), nil, nil, bar), "", 18, INK)
goalText.TextXAlignment = Enum.TextXAlignment.Left
local timeText = write(make("TextLabel", "Time", 1, 0, UDim2.new(1, -8, 0, 0), UDim2.new(0, 72, 1, 0), nil, nil, bar), "", 22, INK)

-- Küldetés
local quest = make("Frame", "Quest", 0.5, 0, UDim2.new(0.5, 0, 0, 80), UDim2.new(0, 330, 0, 32), INK, 16, gui)
quest.BackgroundTransparency = 0.12
quest.Visible = false
local questScale = newScale(quest)
local questText = write(make("TextLabel", "Text", 0, 0, UDim2.new(0, 8, 0, 0), UDim2.new(1, -16, 1, 0), nil, nil, quest), "", 16, STYLES.gold)

-- Pénz és csillag
local wallet = make("Frame", "Wallet", 0, 1, UDim2.new(0, 16, 1, -16), UDim2.new(0, 190, 0, 40), INK, 20, gui)
local walletScale = newScale(wallet)
local walletText = write(make("TextLabel", "Text", 0, 0, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), nil, nil, wallet), "", 20, WHITE)

-- Felugró "+8" a jutalomhoz
local pay = write(make("TextLabel", "Pay", 0.5, 0, UDim2.new(0.5, 0, 0, 90), UDim2.new(0.9, 0, 0, 40), nil, nil, gui), "", 30, STYLES.gold)
outline(pay, INK, 3, true)
pay.Visible = false

-- Rövid üzenet
local toast = write(make("TextLabel", "Toast", 0.5, 0, UDim2.new(0.5, 0, 0, 130), UDim2.new(0.86, 0, 0, 40), nil, nil, gui), "", 26, WHITE)
toast.TextYAlignment = Enum.TextYAlignment.Top
outline(toast, INK, 3, true)
toast.Visible = false

-- Nagy kártya
local card = make("Frame", "Card", 0.5, 0.5, UDim2.new(0.5, 0, 0.36, 0), UDim2.new(0.92, 0, 0, 170), nil, nil, gui)
local cardScale = newScale(card)
card.Visible = false
local cardSmall = write(make("TextLabel", "Small", 0.5, 0, UDim2.new(0.5, 0, 0, 0), UDim2.new(1, 0, 0, 28), nil, nil, card), "", 24, WHITE)
local cardTitle = write(make("TextLabel", "Title", 0.5, 0, UDim2.new(0.5, 0, 0, 28), UDim2.new(1, 0, 0, 96), nil, nil, card), "", 50, STYLES.gold)
local cardText = write(make("TextLabel", "Text", 0.5, 0, UDim2.new(0.5, 0, 0, 126), UDim2.new(1, 0, 0, 44), nil, nil, card), "", 22, WHITE)
for _, text in { cardSmall, cardTitle, cardText } do
	outline(text, INK, 4, true)
end

-- Nevelő gombok
local onTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local choices = make("Frame", "Choices", 0.5, 1, UDim2.new(0.5, 0, 1, -30), UDim2.new(0, 460, 0, 104), nil, nil, gui)
local choicesScale = newScale(choices)
choices.Visible = false
local buttons = {}
for index = 1, 3 do
	local button = make("TextButton", "Choice" .. index, 0, 0, UDim2.new((index - 1) / 3, 5, 0, 0), UDim2.new(1 / 3, -10, 1, 0), COLORS[index], 20, choices)
	button.Text = ""
	outline(button, INK, 4)
	shade(button)
	shine(button)
	local icon = write(make("TextLabel", "Icon", 0.5, 0, UDim2.new(0.5, 0, 0, 6), UDim2.new(1, 0, 0, 52), nil, nil, button), "", 44, INK)
	local label = write(make("TextLabel", "Label", 0.5, 1, UDim2.new(0.5, 0, 1, -6), UDim2.new(1, -8, 0, 40), nil, nil, button), "", 19, INK)
	buttons[index] = { button = button, icon = icon, label = label }
	if not onTouch then
		local key = write(make("TextLabel", "Key", 0, 0, UDim2.new(0, -6, 0, -8), UDim2.new(0, 28, 0, 28), INK, 14, button), tostring(index), 17, WHITE)
		key.ZIndex = 3
	end
end
-- A nagy piros gomb: ugyanazon a helyen, egyedül
local big = make("TextButton", "Big", 0.5, 1, UDim2.new(0.5, 0, 1, -30), UDim2.new(0, 360, 0, 104), RED, 30, gui)
local bigScale = newScale(big)
write(big, "", 46, WHITE)
outline(big, WHITE, 6)
shade(big)
shine(big)
big.Visible = false

-- GROUNDED! pecsét
local stamp = write(make("TextLabel", "Stamp", 0.5, 0.5, UDim2.new(0.5, 0, 0.4, 0), UDim2.new(1, 0, 0, 160), nil, nil, gui), "GROUNDED!", 110, RED)
stamp.Rotation = -8
stamp.TextWrapped = false
stamp.ZIndex = 6
stamp.Visible = false
outline(stamp, WHITE, 8, true)
local stampScale = newScale(stamp)
local flash = make("Frame", "Flash", 0, 0, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), WHITE, nil, gui)
flash.BackgroundTransparency = 1
flash.ZIndex = 5

-- Bizonyítvány
local paper = make("Frame", "Report", 0.5, 0.5, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 400, 0, 420), Color3.fromRGB(255, 252, 240), 18, gui)
paper.ZIndex = 4
paper.Visible = false
outline(paper, INK, 4)
local paperScale = newScale(paper)
local paperTitle = write(make("TextLabel", "Title", 0.5, 0, UDim2.new(0.5, 0, 0, 10), UDim2.new(1, -20, 0, 40), nil, nil, paper), "", 30, RED)
local rows = {}
for index = 1, 5 do
	local row = make("Frame", "Row" .. index, 0, 0, UDim2.new(0, 14, 0, 58 + (index - 1) * 66), UDim2.new(1, -28, 0, 60), Color3.fromRGB(240, 232, 214), 12, paper)
	local name = write(make("TextLabel", "Who", 0, 0, UDim2.new(0, 14, 0, 5), UDim2.new(1, -90, 0, 26), nil, nil, row), "", 22, INK)
	local note = write(make("TextLabel", "Note", 0, 0, UDim2.new(0, 14, 0, 31), UDim2.new(1, -84, 0, 22), nil, nil, row), "", 15, Color3.fromRGB(120, 104, 130))
	name.TextXAlignment = Enum.TextXAlignment.Left
	note.TextXAlignment = Enum.TextXAlignment.Left
	local grade = write(make("TextLabel", "Grade", 1, 0, UDim2.new(1, -8, 0, 0), UDim2.new(0, 64, 1, 0), nil, nil, row), "", 38, RED)
	rows[index] = { row = row, name = name, note = note, grade = grade }
end
local paperTotal = write(make("TextLabel", "Total", 0.5, 1, UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -20, 0, 34), nil, nil, paper), "", 24, INK)

local build = write(make("TextLabel", "Build", 1, 1, UDim2.new(1, -8, 1, -2), UDim2.new(0, 240, 0, 14), nil, nil, gui), "", 11, WHITE)
build.TextXAlignment = Enum.TextXAlignment.Right
build.TextTransparency = 0.6
local builtAt = ReplicatedStorage:GetAttribute("GroundYourParentsBuild")
build.Text = if builtAt then "build " .. builtAt else ""

-------------------------------------------------------------------------------
-- Elrendezés
-------------------------------------------------------------------------------

local stampRest = 1
local toastY, cardBottom = 0, 0

local function layout()
	local view = camera.ViewportSize
	local portrait = view.X < view.Y
	local scale = math.clamp(math.min(view.X / 460, view.Y / 620), 0.78, 1.2)
	local inset = GuiService:GetGuiInset()

	-- Keskeny képernyőn a sáv a Roblox saját gombjai alá kerül, különben melléjük.
	local top = if view.X < 760 then inset.Y + 4 else 14
	barScale.Scale = scale
	bar.Position = UDim2.new(0.5, 0, 0, top)
	bar.Size = UDim2.new(0, math.min(440, (view.X - 20) / scale), 0, 56)
	local under = top + 56 * scale + 8

	walletScale.Scale = scale
	if onTouch then
		-- Bal lent a mozgás van, ezért fent, a sáv alatt vagy mellett.
		wallet.AnchorPoint = Vector2.new(0, 0)
		wallet.Position = if portrait then UDim2.new(0, 10, 0, under) else UDim2.new(0, 14, 0, inset.Y + 4)
		if portrait then
			under = math.max(under + 40 * scale + 6, inset.Y + 110) -- a bolt gombja alá is
		end
	end
	questScale.Scale = scale
	quest.Position = UDim2.new(0.5, 0, 0, under)
	quest.Size = UDim2.new(0, math.min(330, (view.X - 20) / scale), 0, 32)
	under += 32 * scale + 6
	pay.Position = UDim2.new(0.5, 0, 0, under)
	pay.TextSize = (if portrait then 27 else 32) * scale
	toastY = under + 48 * scale
	toast.Position = UDim2.new(0.5, 0, 0, toastY)
	toast.TextSize = 26 * scale
	cardScale.Scale = scale
	card.Size = UDim2.new(0.94 / scale, 0, 0, 170)
	local cardY = math.max(view.Y * 0.36, under + 85 * scale)
	cardBottom = cardY + 90 * scale
	card.Position = UDim2.new(0.5, 0, 0, cardY)
	cardTitle.TextSize = if portrait then 38 else 48

	-- Telefonon a gombok középen, a mozgás és az ugrás helye között vannak.
	local small = math.min(view.X, view.Y) <= 500
	local center, bottom, width = view.X * 0.5, view.Y - 26, 480
	if onTouch and portrait then
		bottom = view.Y - (if small then 124 else 230)
		width = (view.X - 16) / scale
	elseif onTouch then
		local left = view.X * 0.4
		local right = view.X - (if small then 105 else 190)
		center = (left + right) / 2
		width = math.min(480, (right - left) / scale)
	end
	choicesScale.Scale = scale
	choices.Position = UDim2.new(0, center, 0, bottom)
	choices.Size = UDim2.new(0, width, 0, 104)
	bigScale.Scale = scale
	big.Position = UDim2.new(0, center, 0, bottom)
	big.Size = UDim2.new(0, math.min(400, width), 0, 104)
	for _, item in buttons do
		item.label.TextSize = if width < 440 then 16 else 19
	end

	stamp.TextSize = math.min(130, view.X / 7)
	paperScale.Scale = math.min(scale, (view.Y - inset.Y - 16) / 446, (view.X - 20) / 400)
	paper.Position = UDim2.new(0.5, 0, 0, inset.Y + (view.Y - inset.Y) / 2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
layout()

-------------------------------------------------------------------------------
-- Állapot
-------------------------------------------------------------------------------

local ICONS = { Day = "☀️ ", Dusk = "🌇 ", Night = "🌙 ", Report = "⭐ " }

local function update()
	local phase = workspace:GetAttribute("Phase") or "Day"
	goalText.Text = player:GetAttribute("Goal") or ""
	timeText.Text = ICONS[phase] .. (workspace:GetAttribute("TimeLeft") or 0)
	questText.Text = player:GetAttribute("Quest") or ""
	quest.Visible = questText.Text ~= ""
	bar.BackgroundColor3 = if phase == "Night" then STYLES.talk else WHITE
	walletText.Text = "💰 " .. (player:GetAttribute("Coins") or 0) .. "   ⭐ " .. (player:GetAttribute("Stars") or 0)
	gui.Enabled = workspace:GetAttribute("FilmMode") ~= true
end
for _, name in { "Phase", "TimeLeft", "FilmMode" } do
	workspace:GetAttributeChangedSignal(name):Connect(update)
end
for _, name in { "Goal", "Quest", "Coins", "Stars" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()

-------------------------------------------------------------------------------
-- Nevelés: a legközelebbi rosszalkodó gombjai
-------------------------------------------------------------------------------

local target = nil -- a szülő modellje
local options = {}
local waitUntil = 0

local function findTarget()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local best, bestScore = nil, math.huge
	local reach = player:GetAttribute("Reach") or Config.Reach
	for _, model in actors:GetChildren() do
		local body = model:FindFirstChild("HumanoidRootPart")
		local offer = model:GetAttribute("Options")
		if body and offer then
			local mine = model:GetAttribute("House") == player:GetAttribute("Home")
			local offset = body.Position - root.Position
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			-- A szobafogságot csak a saját gyereke adhatja ki; a saját család előnyben van.
			if distance < reach and (mine or offer ~= "ground") then
				local score = distance + (if mine then 0 else 100) + (if model == target then -3 else 0)
				if score < bestScore then
					best, bestScore = model, score
				end
			end
		end
	end
	return best
end

local function splitOptions(text: string): { string }
	local list = {}
	local from = 1
	while true do
		local comma = string.find(text, ",", from, true)
		table.insert(list, string.sub(text, from, if comma then comma - 1 else #text))
		if not comma then
			return list
		end
		from = comma + 1
	end
end

local shown = nil

local function showChoices()
	target = if os.clock() < waitUntil or paper.Visible then nil else findTarget()
	local offer = if target then target:GetAttribute("Options") else nil
	local key = if target and offer then target.Name .. ":" .. offer else nil
	if key == shown then
		return
	end
	shown = key
	options = if offer then splitOptions(offer) else {}
	choices.Visible = #options == 3
	big.Visible = #options == 1
	if #options == 1 then
		local fix = Config.Fixes[options[1]]
		big.Text = fix.Icon .. " " .. fix.Text
		big.BackgroundColor3 = if options[1] == "ground" then RED else Color3.fromRGB(92, 110, 220)
		big.TextSize = if options[1] == "ground" then 44 else 36
	elseif #options == 3 then
		for index, id in options do
			local fix = Config.Fixes[id]
			buttons[index].icon.Text = fix.Icon
			buttons[index].label.Text = fix.Text
		end
	end
end

local function choose(index: number)
	local option = options[index]
	if target and option and os.clock() >= waitUntil then
		event:FireServer("Choose", target.Name, option)
		-- Rövid szünet, hogy a dupla kattintás ne a következő kérdésre válaszoljon.
		waitUntil = os.clock() + 0.5
		showChoices()
	end
end

for index, item in buttons do
	item.button.Activated:Connect(function()
		choose(index)
	end)
end
big.Activated:Connect(function()
	choose(1)
end)

local KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.ButtonX] = 1, [Enum.KeyCode.ButtonY] = 2, [Enum.KeyCode.ButtonB] = 3,
	[Enum.KeyCode.E] = 1,
}
UserInputService.InputBegan:Connect(function(input, handled)
	local index = KEYS[input.KeyCode]
	if handled or not index then
		return
	end
	if input.KeyCode ~= Enum.KeyCode.E or #options == 1 then
		choose(if #options == 1 then 1 else index)
	end
end)

task.spawn(function()
	while true do
		showChoices()
		if big.Visible then
			bigScale.Scale = barScale.Scale * (1 + math.abs(math.sin(os.clock() * 5)) * 0.08)
		end
		task.wait(0.05)
	end
end)

-------------------------------------------------------------------------------
-- Események
-------------------------------------------------------------------------------

local ids = { toast = 0, pay = 0, card = 0, paper = 0, stamp = 0 }

local function newest(kind: string): () -> boolean
	ids[kind] += 1
	local id = ids[kind]
	return function()
		return ids[kind] == id
	end
end

local function showToast(data)
	local mine = newest("toast")
	toast.Text = data.text
	toast.TextColor3 = STYLES[data.style] or WHITE
	toast.Position = UDim2.new(0.5, 0, 0, if card.Visible then cardBottom else toastY) -- ne takarják egymást
	toast.Visible = true
	task.wait(2.4)
	if mine() then
		toast.Visible = false
	end
end

local WHY = { help = "Good neighbor!", helped = "A friend helped!", catch = "Caught!", chore = "Chores done!", report = "Report card bonus!", quest = "Mission complete!" }

local function showPay(data)
	local mine = newest("pay")
	local text = "+" .. data.coins .. " 💰"
	if data.stars > 0 then
		text = text .. "  +" .. data.stars .. " ⭐"
	end
	if data.why == "good" and data.combo > 1 then
		text = text .. "  COMBO x" .. data.combo .. "!"
	elseif WHY[data.why] then
		text = text .. "  " .. WHY[data.why]
	end
	pay.Text = text
	pay.Visible = true
	task.wait(1.6)
	if mine() then
		pay.Visible = false
	end
end

local function showCard(data)
	local mine = newest("card")
	cardSmall.Text = data.small
	cardTitle.Text = data.title
	cardTitle.TextColor3 = STYLES[data.style] or WHITE
	cardText.Text = data.text
	card.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, cardBottom)
	task.wait(data.time)
	if mine() then
		card.Visible = false
	end
end

local function showStamp()
	local mine = newest("stamp")
	card.Visible = false
	stamp.Visible = true
	stampScale.Scale = 3.4
	flash.BackgroundTransparency = 0.25
	TweenService:Create(stampScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = stampRest }):Play()
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	camera.FieldOfView = 56
	TweenService:Create(camera, TweenInfo.new(0.7), { FieldOfView = 70 }):Play()
	task.wait(1.7)
	if mine() then
		stamp.Visible = false
	end
end

local GRADES = { ["A+"] = Color3.fromRGB(46, 170, 84), A = Color3.fromRGB(46, 170, 84), B = Color3.fromRGB(70, 130, 230), C = Color3.fromRGB(236, 140, 40) }

local function showReport(data)
	local mine = newest("paper")
	card.Visible = false
	paperTitle.Text = "PARENT REPORT CARD"
	for index, item in rows do
		local row = data.rows[index]
		item.row.Visible = row ~= nil
		if row then
			item.name.Text = row.name
			item.note.Text = row.note
			item.grade.Text = row.grade
			item.grade.TextColor3 = GRADES[row.grade] or RED
		end
	end
	paper.Size = UDim2.new(0, 400, 0, 112 + math.max(#data.rows, 1) * 66)
	paperTotal.Text = "Day " .. data.day .. "    +" .. data.stars .. " ⭐    +" .. data.coins .. " 💰"
	paper.Visible = true
	task.wait(data.time)
	if mine() then
		paper.Visible = false
	end
end

event.OnClientEvent:Connect(function(kind, data)
	if kind == "Toast" then
		showToast(data)
	elseif kind == "Pay" then
		showPay(data)
	elseif kind == "Card" then
		showCard(data)
	elseif kind == "Grounded" then
		showStamp()
	elseif kind == "Report" then
		showReport(data)
	end
end)
