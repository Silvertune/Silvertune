--!nonstrict
-- Felöltözteti a játékosokat a boltban vett tárgyakba. Hogy ki mit visel, azt a "Head" és a "Trail"
-- attribútum mondja meg (a Save állítja), így változáskor és újraéledéskor is magától frissül.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))

local Wardrobe = {}

local rgb = Color3.fromRGB
local INK = rgb(24, 20, 32)
local UP = CFrame.Angles(0, 0, math.rad(90))
local FLAT = CFrame.Angles(0, math.rad(90), 0)

local byId = {}
for _, item in Items do
	byId[item.Id] = item
end

-- Egy darab a fejhez rögzítve; a méretek a fej magasságához képest értendők.
local function onHead(head: BasePart, name: string, size: Vector3, frame: CFrame, color: Color3, mesh: Enum.MeshType?, material: Enum.Material?)
	local unit = head.Size.Y
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size * unit
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part:SetAttribute("Outfit", true)
	if mesh then
		local shape = Instance.new("SpecialMesh")
		shape.MeshType = mesh
		shape.Parent = part
	end
	local offset = CFrame.new(frame.Position * unit) * (frame - frame.Position)
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = head.Parent
end

local BALL, TUBE = Enum.MeshType.Sphere, Enum.MeshType.Cylinder

local HEADWEAR = {
	hat = function(head)
		onHead(head, "HatBrim", Vector3.new(0.12, 1.95, 1.95), CFrame.new(0, 0.5, 0) * UP, INK, TUBE)
		onHead(head, "HatTop", Vector3.new(1, 1.2, 1.2), CFrame.new(0, 1.05, 0) * UP, INK, TUBE)
		onHead(head, "HatBand", Vector3.new(0.2, 1.24, 1.24), CFrame.new(0, 0.68, 0) * UP, rgb(120, 34, 52), TUBE)
	end,
	mask = function(head)
		onHead(head, "Mask", Vector3.new(0.14, 1.7, 1.7), CFrame.new(0, 0.05, -0.62) * FLAT, rgb(255, 214, 84), TUBE)
		for _, side in { -1, 1 } do
			onHead(head, "MaskEye", Vector3.new(0.2, 0.42, 0.1), CFrame.new(side * 0.28, 0.28, -0.71), INK, BALL)
		end
		for piece = -4, 4 do
			local frame = CFrame.new(piece * 0.127, -0.34 + piece * piece * 0.021, -0.71) * CFrame.Angles(0, 0, math.rad(piece * 11))
			onHead(head, "MaskSmile", Vector3.new(0.17, 0.1, 0.08), frame, INK, BALL)
		end
	end,
	-- Az óralap a fej mögött lebeg, és hátrafelé néz: így a játékos maga is látja.
	clock = function(head)
		onHead(head, "ClockRing", Vector3.new(0.1, 2.5, 2.5), CFrame.new(0, 0.25, 0.72) * FLAT, INK, TUBE)
		onHead(head, "ClockDial", Vector3.new(0.14, 2.2, 2.2), CFrame.new(0, 0.25, 0.72) * FLAT, rgb(255, 236, 190), TUBE, Enum.Material.Neon)
		for hour = 0, 11 do
			local turn = CFrame.Angles(0, 0, math.rad(hour * 30))
			onHead(head, "ClockMark", Vector3.new(0.06, if hour % 3 == 0 then 0.26 else 0.14, 0.05), CFrame.new(0, 0.25, 0.8) * turn * CFrame.new(0, 0.93, 0), INK)
		end
		onHead(head, "ClockHand", Vector3.new(0.09, 0.85, 0.05), CFrame.new(0, 0.25, 0.81) * CFrame.new(0, 0.36, 0), INK)
		onHead(head, "ClockHand", Vector3.new(0.12, 0.6, 0.05), CFrame.new(0, 0.25, 0.82) * CFrame.Angles(0, 0, math.rad(120)) * CFrame.new(0, 0.24, 0), INK)
	end,
}

local function addTrail(root: BasePart, item)
	local ends = {}
	for index, height in { 0.9, -1.1 } do
		local point = Instance.new("Attachment")
		point.Name = "OutfitEnd"
		point.Position = Vector3.new(0, height, 0.5)
		point:SetAttribute("Outfit", true)
		point.Parent = root
		ends[index] = point
	end
	local trail = Instance.new("Trail")
	trail.Name = "OutfitTrail"
	trail.Attachment0 = ends[1]
	trail.Attachment1 = ends[2]
	trail.Color = ColorSequence.new(item.Color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Lifetime = 0.7
	trail.LightEmission = if item.Id == "shadow" then 0 else 0.6
	trail:SetAttribute("Outfit", true)
	trail.Parent = root
end

function Wardrobe.dress(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not head or not root then
		return
	end
	for _, object in character:GetDescendants() do
		if object:GetAttribute("Outfit") then
			object:Destroy()
		end
	end
	local headwear = HEADWEAR[player:GetAttribute("Head")]
	if headwear then
		headwear(head)
	end
	local trail = byId[player:GetAttribute("Trail")]
	if trail and trail.Slot == "Trail" then
		addTrail(root, trail)
	end
end

function Wardrobe.watch(player: Player)
	local function dress()
		Wardrobe.dress(player)
	end
	player:GetAttributeChangedSignal("Head"):Connect(dress)
	player:GetAttributeChangedSignal("Trail"):Connect(dress)
	player.CharacterAdded:Connect(function(character)
		if character:WaitForChild("HumanoidRootPart", 10) and character:WaitForChild("Head", 10) then
			dress()
		end
	end)
	-- A saját kinézet betöltése lecserélheti a fejet, ezért utána újra felöltöztetjük.
	player.CharacterAppearanceLoaded:Connect(dress)
	dress()
end

return Wardrobe
