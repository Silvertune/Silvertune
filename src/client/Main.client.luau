--!strict
-- Kliens oldal: minden, amit a játékos a képernyőn lát.
-- Feliratok, aktuális cél, cetli, elsötétülés, záróképernyő.
-- A szervertől a "StoryEvent" csatornán kapja, hogy mit mutasson.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local storyEvent = ReplicatedStorage:WaitForChild("StoryEvent") :: RemoteEvent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- Belső nézet: a kliensen is beállítjuk, mert a szerverről nem mindig érvényesül.
if Config.FirstPerson then
	player.CameraMode = Enum.CameraMode.LockFirstPerson
end

local FONT = Enum.Font.GothamMedium
local PINK = Color3.fromRGB(255, 170, 200)
local SPEAKER_COLORS = {
	["???"] = Color3.fromRGB(150, 185, 255),
	["Theo"] = Color3.fromRGB(150, 185, 255),
}

-------------------------------------------------------------------------------
-- Felület felépítése
-------------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "StoryGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function label(parent: Instance, name: string, textSize: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = FONT
	text.TextSize = textSize
	text.TextColor3 = Color3.fromRGB(255, 255, 255)
	text.TextWrapped = true
	text.Text = ""
	text.Parent = parent
	return text
end

local function roundCorners(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

-- Aktuális cél (felül középen, hogy ne takarja a chat)
local objective = label(gui, "Objective", 22)
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0, 16)
objective.Size = UDim2.new(0, 0, 0, 34)
objective.AutomaticSize = Enum.AutomaticSize.X
objective.TextWrapped = false
objective.BackgroundColor3 = Color3.fromRGB(20, 16, 22)
objective.BackgroundTransparency = 0.35
objective.Visible = false
roundCorners(objective, 17)
local objectivePadding = Instance.new("UIPadding")
objectivePadding.PaddingLeft = UDim.new(0, 16)
objectivePadding.PaddingRight = UDim.new(0, 16)
objectivePadding.Parent = objective
objective.TextStrokeTransparency = 0.5

-- Párbeszéddoboz (alul középen)
local dialogue = Instance.new("Frame")
dialogue.Name = "Dialogue"
dialogue.AnchorPoint = Vector2.new(0.5, 1)
dialogue.Position = UDim2.new(0.5, 0, 1, -40)
dialogue.Size = UDim2.new(0.7, 0, 0, 110)
dialogue.BackgroundColor3 = Color3.fromRGB(20, 16, 22)
dialogue.BackgroundTransparency = 0.25
dialogue.Visible = false
dialogue.Parent = gui
roundCorners(dialogue, 14)
local dialogueStroke = Instance.new("UIStroke")
dialogueStroke.Color = PINK
dialogueStroke.Thickness = 2
dialogueStroke.Transparency = 0.3
dialogueStroke.Parent = dialogue

local speaker = label(dialogue, "Speaker", 20)
speaker.Position = UDim2.new(0, 18, 0, 10)
speaker.Size = UDim2.new(1, -36, 0, 24)
speaker.TextXAlignment = Enum.TextXAlignment.Left
speaker.TextColor3 = PINK
speaker.Font = Enum.Font.GothamBold

local line = label(dialogue, "Line", 22)
line.Position = UDim2.new(0, 18, 0, 38)
line.Size = UDim2.new(1, -36, 1, -48)
line.TextXAlignment = Enum.TextXAlignment.Left
line.TextYAlignment = Enum.TextYAlignment.Top

-- Cetli (középen, bezárható)
local note = Instance.new("Frame")
note.Name = "Note"
note.AnchorPoint = Vector2.new(0.5, 0.5)
note.Position = UDim2.new(0.5, 0, 0.5, 0)
note.Size = UDim2.new(0, 420, 0, 380)
note.BackgroundColor3 = Color3.fromRGB(240, 235, 210)
note.Visible = false
note.Parent = gui
roundCorners(note, 6)

local noteText = label(note, "Text", 20)
noteText.Position = UDim2.new(0, 24, 0, 24)
noteText.Size = UDim2.new(1, -48, 1, -90)
noteText.TextColor3 = Color3.fromRGB(50, 40, 40)
noteText.Font = Enum.Font.IndieFlower
noteText.TextSize = 24
noteText.TextXAlignment = Enum.TextXAlignment.Left
noteText.TextYAlignment = Enum.TextYAlignment.Top

local closeNote = Instance.new("TextButton")
closeNote.Name = "Close"
closeNote.AnchorPoint = Vector2.new(0.5, 1)
closeNote.Position = UDim2.new(0.5, 0, 1, -16)
closeNote.Size = UDim2.new(0, 140, 0, 40)
closeNote.BackgroundColor3 = Color3.fromRGB(60, 50, 50)
closeNote.TextColor3 = Color3.fromRGB(255, 255, 255)
closeNote.Font = FONT
closeNote.TextSize = 20
closeNote.Text = "Close [X]"
-- Belső nézetben az egér zárolva van; a Modal gomb felszabadítja, amíg a cetli látszik.
closeNote.Modal = true
closeNote.Parent = note
roundCorners(closeNote, 8)
closeNote.Activated:Connect(function()
	note.Visible = false
end)
-- Billentyűvel is bezárható: X vagy Backspace, kontrolleren a B gomb.
UserInputService.InputBegan:Connect(function(input)
	if not note.Visible then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.X or key == Enum.KeyCode.Backspace or key == Enum.KeyCode.ButtonB then
		note.Visible = false
	end
end)

-- Változatjelző (jobb alul, halványan): ebből látszik, hogy a frissítés megérkezett-e.
local build = label(gui, "Build", 14)
build.AnchorPoint = Vector2.new(1, 1)
build.Position = UDim2.new(1, -12, 1, -8)
build.Size = UDim2.new(0, 260, 0, 18)
build.TextXAlignment = Enum.TextXAlignment.Right
build.TextTransparency = 0.6
local buildTime = ReplicatedStorage:GetAttribute("SilvertuneBuild")
build.Text = if buildTime then "build " .. tostring(buildTime) else ""

-- Közelségjelző: üldözés közben vörösen lüktet a kép, ha az üldöző a közelben van
local danger = Instance.new("Frame")
danger.Name = "Danger"
danger.Size = UDim2.new(1, 0, 1, 0)
danger.BackgroundColor3 = Color3.fromRGB(120, 0, 25)
danger.BackgroundTransparency = 1
danger.ZIndex = 0
danger.Parent = gui

-- Búvóhely: a szekrény lécei közül leskelődsz ki
local hiding = Instance.new("Frame")
hiding.Name = "Hiding"
hiding.Size = UDim2.new(1, 0, 1, 0)
hiding.BackgroundTransparency = 1
hiding.ZIndex = 0
hiding.Visible = false
hiding.Parent = gui
for index = 0, 6 do
	local slat = Instance.new("Frame")
	slat.Size = UDim2.new(1, 0, 0.09, 0)
	slat.Position = UDim2.new(0, 0, index * 0.15, 0)
	slat.BackgroundColor3 = Color3.fromRGB(18, 12, 10)
	slat.BorderSizePixel = 0
	slat.Parent = hiding
end

local leaveButton = Instance.new("TextButton")
leaveButton.Name = "Leave"
leaveButton.AnchorPoint = Vector2.new(0.5, 0.5)
leaveButton.Position = UDim2.new(0.5, 0, 0.6, 0)
leaveButton.Size = UDim2.new(0, 200, 0, 44)
leaveButton.BackgroundColor3 = Color3.fromRGB(20, 16, 22)
leaveButton.BackgroundTransparency = 0.2
leaveButton.TextColor3 = Color3.fromRGB(255, 255, 255)
leaveButton.Font = FONT
leaveButton.TextSize = 20
leaveButton.Text = "Come out [E]"
leaveButton.ZIndex = 2
leaveButton.Parent = hiding
roundCorners(leaveButton, 10)

-- Teljes képernyős réteg: elsötétüléshez, villanáshoz, fejezetcímhez, záróképhez
local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 1
overlay.ZIndex = 10
overlay.Parent = gui

local endingTitle = label(overlay, "Title", 48)
endingTitle.AnchorPoint = Vector2.new(0.5, 0.5)
endingTitle.Position = UDim2.new(0.5, 0, 0.45, 0)
endingTitle.Size = UDim2.new(0.8, 0, 0, 60)
endingTitle.Font = Enum.Font.GothamBold
endingTitle.TextTransparency = 1
endingTitle.ZIndex = 11

local endingSubtitle = label(overlay, "Subtitle", 24)
endingSubtitle.AnchorPoint = Vector2.new(0.5, 0.5)
endingSubtitle.Position = UDim2.new(0.5, 0, 0.55, 0)
endingSubtitle.Size = UDim2.new(0.8, 0, 0, 40)
endingSubtitle.TextColor3 = PINK
endingSubtitle.TextTransparency = 1
endingSubtitle.ZIndex = 11

-- Vissza a menübe (bal alul). Kétszer kell megnyomni, hogy véletlenül ne lépj ki.
local menuButton = Instance.new("TextButton")
menuButton.Name = "MenuButton"
menuButton.AnchorPoint = Vector2.new(0, 1)
menuButton.Position = UDim2.new(0, 12, 1, -8)
menuButton.Size = UDim2.new(0, 150, 0, 28)
menuButton.BackgroundColor3 = Color3.fromRGB(20, 16, 22)
menuButton.BackgroundTransparency = 0.5
menuButton.TextColor3 = Color3.fromRGB(220, 215, 225)
menuButton.Font = FONT
menuButton.TextSize = 14
menuButton.Text = "Chapters [M]"
menuButton.Parent = gui
roundCorners(menuButton, 8)

-- Fejezetválasztó
local menu = Instance.new("Frame")
menu.Name = "Menu"
menu.Size = UDim2.new(1, 0, 1, 0)
menu.BackgroundColor3 = Color3.fromRGB(16, 12, 20)
menu.BackgroundTransparency = 0.15
menu.ZIndex = 20
menu.Visible = false
menu.Parent = gui

local menuTitle = label(menu, "Title", 56)
menuTitle.AnchorPoint = Vector2.new(0.5, 0)
menuTitle.Position = UDim2.new(0.5, 0, 0.1, 0)
menuTitle.Size = UDim2.new(0.9, 0, 0, 64)
menuTitle.Font = Enum.Font.GothamBold
menuTitle.TextColor3 = PINK
menuTitle.Text = "Silvertune"
menuTitle.ZIndex = 21

local menuHint = label(menu, "Hint", 18)
menuHint.AnchorPoint = Vector2.new(0.5, 1)
menuHint.Position = UDim2.new(0.5, 0, 0.92, 0)
menuHint.Size = UDim2.new(0.9, 0, 0, 50)
menuHint.TextColor3 = Color3.fromRGB(200, 195, 210)
menuHint.ZIndex = 21

local cards: { TextButton } = {}

-------------------------------------------------------------------------------
-- Működés
-------------------------------------------------------------------------------

local function tween(instance: Instance, seconds: number, goal: { [string]: any })
	local animation = TweenService:Create(instance, TweenInfo.new(seconds), goal)
	animation:Play()
	return animation
end

-- Minden új sor megszakítja az előzőt: ezzel a számlálóval tudjuk, melyik az aktuális.
local dialogueToken = 0

local function showDialogue(payload: { speaker: string, text: string, duration: number })
	dialogueToken += 1
	local token = dialogueToken

	speaker.Text = payload.speaker
	speaker.TextColor3 = SPEAKER_COLORS[payload.speaker] or PINK
	line.Text = payload.text
	line.Font = if payload.speaker == "" then Enum.Font.GothamMedium else FONT
	line.TextColor3 = if payload.speaker == "" then Color3.fromRGB(200, 200, 210) else Color3.fromRGB(255, 255, 255)
	dialogue.Visible = true

	-- Írógép-effekt: betűnként jelenik meg.
	local length = utf8.len(payload.text) or #payload.text
	line.MaxVisibleGraphemes = 0
	for shown = 1, length do
		if dialogueToken ~= token then
			return
		end
		line.MaxVisibleGraphemes = shown
		task.wait(0.025)
	end
	line.MaxVisibleGraphemes = -1

	task.wait(math.max(payload.duration - length * 0.025, 1))
	if dialogueToken == token then
		dialogue.Visible = false
	end
end

local function resetScreen()
	dialogueToken += 1
	dialogue.Visible = false
	note.Visible = false
	objective.Text = ""
	objective.Visible = false
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 1
	endingTitle.TextTransparency = 1
	endingSubtitle.TextTransparency = 1
end

local function pickChapter(number: number)
	if menu.Visible then
		storyEvent:FireServer("PickChapter", number)
	end
end

-- A kártyák első megnyitáskor készülnek el; utána csak a szövegük frissül.
local function showMenu(payload)
	local count = #payload.chapters
	for number, chapter in payload.chapters do
		local card = cards[number]
		if not card then
			card = Instance.new("TextButton")
			card.Name = "Chapter" .. number
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.Position = UDim2.new(0.5 + (number - (count + 1) / 2) * 0.29, 0, 0.5, 0)
			card.Size = UDim2.new(0.27, 0, 0.36, 0)
			card.Font = FONT
			card.TextSize = 22
			card.TextWrapped = true
			card.ZIndex = 21
			card.Modal = true -- belső nézetben ez szabadítja fel az egeret
			card.Parent = menu
			roundCorners(card, 14)
			card.Activated:Connect(function()
				pickChapter(number)
			end)
			cards[number] = card
		end
		local open = number <= payload.unlocked
		local status = if open then "" else "\n\nLocked - finish chapter " .. (number - 1)
		if open and payload.players > 1 then
			status = "\n\nVotes: " .. chapter.votes .. " / " .. payload.players
		end
		card.Text = "Chapter " .. number .. "\n" .. chapter.title .. status
		card.BackgroundColor3 = if open then Color3.fromRGB(70, 45, 65) else Color3.fromRGB(32, 28, 36)
		card.TextColor3 = if open then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(120, 115, 128)
	end
	menuHint.Text = "Click a chapter or press its number.\nEndings found: " .. payload.endings .. " / 3"
	if not menu.Visible then
		menu.Visible = true
		menuButton.Visible = false
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = cards[1]
		end
	end
end

local function hideMenu()
	menu.Visible = false
	menuButton.Visible = true
	GuiService.SelectedObject = nil
end

local confirmUntil = 0

local function askForMenu()
	if menu.Visible then
		return
	end
	if os.clock() < confirmUntil then
		confirmUntil = 0
		menuButton.Text = "Chapters [M]"
		storyEvent:FireServer("ReturnToMenu")
		return
	end
	confirmUntil = os.clock() + 3
	menuButton.Text = "Leave? Press again"
	task.delay(3, function()
		if os.clock() >= confirmUntil then
			menuButton.Text = "Chapters [M]"
		end
	end)
end

local NUMBER_KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
}

menuButton.Activated:Connect(askForMenu)
UserInputService.InputBegan:Connect(function(input, typing)
	if typing then
		return -- a chatbe ír
	end
	if input.KeyCode == Enum.KeyCode.M then
		askForMenu()
	elseif NUMBER_KEYS[input.KeyCode] then
		pickChapter(NUMBER_KEYS[input.KeyCode])
	end
end)

local effects = {}

-- Elkapott: gyors elsötétülés, majd lassan visszajön a kép.
function effects.Caught()
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	tween(overlay, 0.3, { BackgroundTransparency = 0 })
	task.wait(1.6)
	tween(overlay, 1.2, { BackgroundTransparency = 1 })
end

-- Hosszú elsötétülés: közben a szerver visszarendezi a házat.
function effects.Blackout()
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	tween(overlay, 1, { BackgroundTransparency = 0 })
	task.wait(4.2)
	tween(overlay, 1.5, { BackgroundTransparency = 1 })
end

-- Rövid piros villanás a furcsa pillanatoknál.
function effects.Glitch()
	overlay.BackgroundColor3 = Color3.fromRGB(120, 0, 30)
	overlay.BackgroundTransparency = 0.5
	task.wait(0.08)
	overlay.BackgroundTransparency = 1
	task.wait(0.06)
	overlay.BackgroundTransparency = 0.7
	task.wait(0.05)
	overlay.BackgroundTransparency = 1
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
end

storyEvent.OnClientEvent:Connect(function(kind: string, payload: any)
	if kind == "Dialogue" then
		showDialogue(payload)
	elseif kind == "Objective" then
		objective.Text = payload
		objective.Visible = payload ~= ""
	elseif kind == "Note" then
		noteText.Text = payload
		note.Visible = true
	elseif kind == "Effect" then
		local effect = effects[payload]
		if effect then
			effect()
		end
	elseif kind == "Ending" then
		dialogueToken += 1
		dialogue.Visible = false
		note.Visible = false
		endingTitle.Text = payload.Title
		endingSubtitle.Text = payload.Subtitle
		overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		tween(overlay, 1.5, { BackgroundTransparency = 0 })
		task.wait(1.5)
		tween(endingTitle, 1, { TextTransparency = 0 })
		task.wait(1)
		tween(endingSubtitle, 1, { TextTransparency = 0 })
	elseif kind == "Title" then
		-- Fejezetcím: fekete képernyőn indul, aztán feltűnik mögötte a ház.
		endingTitle.Text = payload.Title
		endingSubtitle.Text = payload.Subtitle
		overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		overlay.BackgroundTransparency = 0
		tween(endingTitle, 0.8, { TextTransparency = 0 })
		tween(endingSubtitle, 0.8, { TextTransparency = 0 })
		task.wait(2.6)
		tween(endingTitle, 1.2, { TextTransparency = 1 })
		tween(endingSubtitle, 1.2, { TextTransparency = 1 })
		tween(overlay, 1.2, { BackgroundTransparency = 1 })
	elseif kind == "Menu" then
		showMenu(payload)
	elseif kind == "MenuClosed" then
		hideMenu()
	elseif kind == "Reset" then
		resetScreen()
	end
end)

-- Elbújás: a szerver a HiddenIn attribútumban írja meg, melyik szekrényben vagy ("" = sehol).
local seeThrough: { BasePart } = {}

local function updateHiding()
	for _, part in seeThrough do
		part.LocalTransparencyModifier = 0
	end
	seeThrough = {}

	local name = player:GetAttribute("HiddenIn")
	hiding.Visible = type(name) == "string" and name ~= ""
	if not hiding.Visible then
		return
	end
	-- Csak a saját képernyőnkön átlátszó a szekrény, a többiek továbbra is csukva látják.
	local map = workspace:FindFirstChild("Map")
	local closet = map and map:FindFirstChild(name, true)
	if closet and closet:IsA("BasePart") then
		table.insert(seeThrough, closet)
		for _, child in closet:GetDescendants() do
			if child:IsA("BasePart") then
				table.insert(seeThrough, child)
			end
		end
	end
	for _, part in seeThrough do
		part.LocalTransparencyModifier = 1
	end
end

local function leaveHiding()
	if hiding.Visible then
		storyEvent:FireServer("LeaveHide")
	end
end

player:GetAttributeChangedSignal("HiddenIn"):Connect(updateHiding)
updateHiding()
leaveButton.Activated:Connect(leaveHiding)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		leaveHiding()
	end
end)

-- Közelségjelző frissítése: 30 studnál kezd halványan látszani, 6 studnál a legerősebb.
task.spawn(function()
	while true do
		task.wait(0.1)
		local target = 1
		if workspace:GetAttribute("Hunting") then
			local map = workspace:FindFirstChild("Map")
			local hunter = map and map:FindFirstChild(workspace:GetAttribute("Hunter") or Config.Companion.Name)
			local hunterRoot = hunter and hunter:FindFirstChild("HumanoidRootPart")
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if hunterRoot and hunterRoot:IsA("BasePart") and root and root:IsA("BasePart") then
				local distance = (hunterRoot.Position - root.Position).Magnitude
				local closeness = math.clamp(1 - (distance - 6) / 24, 0, 1)
				local pulse = 0.75 + 0.25 * math.sin(os.clock() * 7)
				target = 1 - closeness * pulse * 0.45
			end
		end
		danger.BackgroundTransparency += (target - danger.BackgroundTransparency) * 0.35
	end
end)
