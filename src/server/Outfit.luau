--!nonstrict
-- A szereplők kinézete. A gyári szögletes testrészek láthatatlanok, csak a mozgást adják;
-- rájuk hegesztjük a gömbölyű formákból épített fejet, hajat, ruhát és végtagokat,
-- így a járás-animáció ezeket is viszi. A karakter -Z irányba néz, a +Z a háta.

local Outfit = {}

local PLASTIC = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(52, 38, 58)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- Festő: egy adott modellre és méretarányra dolgozó építőfüggvények.
local function painter(model: Model, scale: number)
	local paint = {}

	local function attach(base: BasePart, name: string, size: Vector3, frame: CFrame, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size * scale
		part.Color = color
		part.Material = material or PLASTIC
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.CastShadow = math.max(size.X, size.Y, size.Z) > 0.6
		part.CFrame = base.CFrame * (CFrame.new(frame.Position * scale) * (frame - frame.Position))
		part.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = base
		weld.Part1 = part
		weld.Parent = part
		return part
	end

	local function shaped(part: Part, meshType: Enum.MeshType): Part
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = meshType
		mesh.Parent = part
		return part
	end

	-- A testrész, ha megvan és van alakja; a gyári kinézetét elrejti.
	function paint.limb(name: string): BasePart?
		local part = model:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then
			return nil
		end
		part.Transparency = 1
		for _, child in part:GetChildren() do
			if child:IsA("Decal") then
				child:Destroy()
			end
		end
		return part
	end

	function paint.block(base, name, size, frame, color, material)
		return attach(base, name, size, frame, color, material)
	end

	function paint.egg(base, name, size, frame, color, material)
		return shaped(attach(base, name, size, frame, color, material), Enum.MeshType.Sphere)
	end

	-- Álló, ovális henger: szélesség, magasság, mélység.
	function paint.tube(base, name, width, height, depth, x, y, z, color, material)
		return shaped(attach(base, name, Vector3.new(height, width, depth), CFrame.new(x, y, z) * UPRIGHT, color, material), Enum.MeshType.Cylinder)
	end

	return paint
end

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- Pont egy tojásforma fej elülső felszínén; a -Z iránya kifelé néz.
local function onFace(head: Vector3, x: number, y: number): CFrame
	local a, b, c = head.X / 2, head.Y / 2, head.Z / 2
	local z = -c * math.sqrt(math.max(0.02, 1 - (x / a) ^ 2 - (y / b) ^ 2))
	local point = Vector3.new(x, y, z)
	local normal = Vector3.new(x / a ^ 2, y / b ^ 2 * 0.6, z / c ^ 2)
	return CFrame.lookAt(point, point + normal)
end

-------------------------------------------------------------------------------
-- Lumi
-------------------------------------------------------------------------------

local function lumiFace(paint, head: BasePart, shape: Vector3, center: CFrame, settings)
	local eyeColor = settings.EyeColor
	local function on(name: string, x: number, y: number, size: Vector3, roll: number, color: Color3, lift: number?)
		return paint.egg(head, name, size, center * onFace(shape, x, y) * CFrame.new(0, 0, -(lift or 0)) * CFrame.Angles(0, 0, math.rad(roll)), color)
	end
	for _, side in { -1, 1 } do
		local x = side * 0.31
		on("FaceWhite", x, -0.08, Vector3.new(0.38, 0.46, 0.07), 0, WHITE)
		on("FaceEye", x, -0.09, Vector3.new(0.31, 0.42, 0.08), 0, eyeColor, 0.012)
		on("FaceIris", x, -0.17, Vector3.new(0.22, 0.2, 0.08), 0, eyeColor:Lerp(WHITE, 0.45), 0.02)
		on("FacePupil", x, -0.07, Vector3.new(0.14, 0.22, 0.08), 0, INK, 0.026)
		on("FaceShine", x - 0.07, 0.03, Vector3.new(0.12, 0.13, 0.08), 0, WHITE, 0.036)
		on("FaceShine", x + 0.07, -0.18, Vector3.new(0.06, 0.07, 0.08), 0, WHITE, 0.036)
		on("FaceLash", x, 0.16, Vector3.new(0.44, 0.07, 0.1), side * 1, INK, 0.035)
		on("FaceLash", x + side * 0.2, 0.15, Vector3.new(0.16, 0.05, 0.09), side * 30, INK, 0.035)
		on("FaceBrow", x, 0.29, Vector3.new(0.3, 0.045, 0.07), side * 10, settings.HairColor:Lerp(INK, 0.45))
		on("FaceBlush", side * 0.43, -0.3, Vector3.new(0.2, 0.1, 0.05), 0, Color3.fromRGB(255, 160, 172))
		-- Csukott szem: lefelé ívelő szempilla, csak alváskor látszik.
		for piece = -1, 1 do
			on("FaceClosed", x + piece * 0.12, -0.12 + math.abs(piece) * 0.035, Vector3.new(0.16, 0.05, 0.08), piece * -22 * -1, INK, 0.01).Transparency = 1
		end
		-- Vigyor: csak üldözéskor
		for tooth = 0, 2 do
			on("FaceGrin", side * (0.05 + tooth * 0.1), -0.42 + tooth * tooth * 0.022, Vector3.new(0.12, 0.1 - tooth * 0.018, 0.08), side * tooth * 14, Color3.fromRGB(255, 60, 80), 0.012).Transparency = 1
		end
		on("FaceMouth", side * 0.045, -0.41, Vector3.new(0.12, 0.032, 0.06), side * 22, Color3.fromRGB(190, 80, 100))
	end
	on("FaceNose", 0, -0.24, Vector3.new(0.05, 0.04, 0.05), 0, settings.SkinColor:Lerp(Color3.fromRGB(230, 130, 120), 0.5))
end

local function lumiHair(paint, head: BasePart, shape: Vector3, center: CFrame, settings)
	local hair, accent = settings.HairColor, settings.AccentColor
	local shade = hair:Lerp(Color3.fromRGB(150, 150, 200), 0.28)
	local function egg(name: string, size: Vector3, x: number, y: number, z: number, roll: number?, color: Color3?, pitch: number?)
		return paint.egg(head, name, size, center * at(x, y, z) * CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0)), color or hair)
	end
	egg("HairCap", Vector3.new(1.68, 1.5, 1.6), 0, 0.17, 0.17)
	egg("HairBack", Vector3.new(1.5, 2.1, 0.75), 0, -0.45, 0.5, 0, shade)
	-- Frufru: a homlokra simuló tincsek, középen rövidebbek
	local fringe = shape + Vector3.new(0.14, 0.1, 0.14)
	for index = -3, 3 do
		local x = index * 0.175
		local length = 0.4 + math.abs(index) * 0.09
		local lock = center * onFace(fringe, x, 0.49 - math.abs(index) * 0.05) * CFrame.Angles(0, 0, math.rad(index * -7))
		paint.egg(head, "HairBangs", Vector3.new(0.3, length, 0.14), lock, if index % 2 == 0 then hair else hair:Lerp(shade, 0.35))
	end
	for _, side in { -1, 1 } do
		egg("HairSide", Vector3.new(0.24, 1.35, 0.4), side * 0.72, -0.3, -0.18, side * 5)
		egg("HairSide", Vector3.new(0.2, 1, 0.34), side * 0.74, -0.35, 0.12, side * 8, shade)
		-- Copf: masni, majd lefelé vékonyodó, kifelé ívelő fürtök
		egg("HairTie", Vector3.new(0.34, 0.34, 0.34), side * 0.86, 0.42, 0.2, 0, accent)
		egg("BowLoop", Vector3.new(0.5, 0.36, 0.2), side * 0.98, 0.66, 0.16, side * 35, accent)
		egg("BowLoop", Vector3.new(0.5, 0.36, 0.2), side * 1.12, 0.36, 0.12, side * -30, accent)
		local curls = {
			{ 1.02, 0.1, 0.54, 1, 24 },
			{ 1.15, -0.3, 0.6, 1.2, 14 },
			{ 1.23, -0.78, 0.55, 1.25, 4 },
			{ 1.23, -1.24, 0.46, 1.2, -5 },
			{ 1.17, -1.64, 0.35, 1.05, -13 },
			{ 1.08, -1.98, 0.22, 0.8, -20 },
		}
		for index, curl in curls do
			egg("Ponytail", Vector3.new(curl[3], curl[4], curl[3]), side * curl[1], curl[2], 0.24, side * curl[5], hair:Lerp(shade, index * 0.09))
		end
	end
	-- Hajpánt és kis ezüst hangjegy
	egg("Headband", Vector3.new(1.74, 1.42, 0.16), 0, 0.24, 0.08, 0, accent)
	egg("HairPin", Vector3.new(0.2, 0.15, 0.1), 0.42, 0.52, -0.55, 20, Color3.fromRGB(240, 200, 100))
end

function Outfit.lumi(model: Model, settings)
	local paint = painter(model, settings.Scale or 1)
	local skin, dress, accent = settings.SkinColor, settings.DressColor, settings.AccentColor
	local deep = dress:Lerp(accent, 0.55)

	local head = paint.limb("Head")
	if head then
		local shape = Vector3.new(1.45, 1.36, 1.36)
		local center = at(0, 0.12, 0)
		paint.egg(head, "HeadShape", shape, center, skin)
		paint.egg(head, "Chin", Vector3.new(0.8, 0.6, 0.8), at(0, -0.36, -0.12), skin)
		paint.tube(head, "Neck", 0.34, 0.5, 0.34, 0, -0.7, 0, skin)
		lumiHair(paint, head, shape, center, settings)
		lumiFace(paint, head, shape, center, settings)
	end

	local chest = paint.limb("UpperTorso")
	if chest then
		paint.egg(chest, "Shoulders", Vector3.new(1.35, 0.6, 0.72), at(0, 0.52, 0), WHITE)
		paint.tube(chest, "Bodice", 1.02, 1.1, 0.66, 0, -0.1, 0, dress)
		paint.egg(chest, "Bust", Vector3.new(1.04, 0.72, 0.8), at(0, 0.18, -0.04), dress)
		paint.tube(chest, "Waist", 0.98, 0.24, 0.66, 0, -0.68, 0, accent)
		paint.tube(chest, "Collar", 0.78, 0.12, 0.62, 0, 0.73, 0, WHITE)
		for _, side in { -1, 1 } do
			paint.egg(chest, "CollarTip", Vector3.new(0.42, 0.28, 0.1), at(side * 0.2, 0.58, -0.33) * CFrame.Angles(math.rad(-15), 0, math.rad(side * 28)), WHITE)
			paint.egg(chest, "RibbonLoop", Vector3.new(0.4, 0.28, 0.16), at(side * 0.2, 0.36, -0.44) * CFrame.Angles(0, 0, math.rad(side * 14)), accent)
			paint.egg(chest, "RibbonTail", Vector3.new(0.15, 0.44, 0.08), at(side * 0.1, 0.1, -0.44) * CFrame.Angles(0, 0, math.rad(side * 16)), accent)
			-- Nagy masni hátul a derekán
			paint.egg(chest, "SashLoop", Vector3.new(0.72, 0.5, 0.24), at(side * 0.36, -0.58, 0.45) * CFrame.Angles(0, 0, math.rad(side * 18)), accent)
			paint.egg(chest, "SashTail", Vector3.new(0.24, 0.9, 0.1), at(side * 0.2, -1.05, 0.62) * CFrame.Angles(math.rad(-18), 0, math.rad(side * 12)), accent)
		end
		paint.egg(chest, "RibbonKnot", Vector3.new(0.17, 0.2, 0.18), at(0, 0.36, -0.46), deep)
		for index = 0, 1 do
			paint.egg(chest, "Button", Vector3.new(0.1, 0.1, 0.06), at(0, -0.12 - index * 0.24, -0.36), Color3.fromRGB(240, 200, 100))
		end
	end

	-- Szoknya: lefelé bővülő gyűrűk, alul fodor
	local hips = paint.limb("LowerTorso")
	if hips then
		for tier = 0, 6 do
			local width = 1.05 + tier * 0.19
			paint.tube(hips, "Skirt", width, 0.22, width * 0.86, 0, 0.12 - tier * 0.17, 0, if tier == 5 then deep else dress)
		end
		paint.tube(hips, "SkirtHem", 2.3, 0.12, 2, 0, -1.03, 0, WHITE)
		for index = 0, 13 do
			local angle = index / 14 * math.pi * 2
			paint.egg(hips, "Ruffle", Vector3.new(0.56, 0.3, 0.56), at(math.cos(angle) * 1.02, -1.08, math.sin(angle) * 0.88), WHITE)
		end
		paint.egg(hips, "Apron", Vector3.new(1, 1.3, 0.12), at(0, -0.38, -0.7) * CFrame.Angles(math.rad(27), 0, 0), WHITE)
	end

	for _, side in { "Left", "Right" } do
		local out = if side == "Left" then -1 else 1
		local inward = -out * 0.3 -- a karok közelebb kerülnek a karcsú törzshöz
		local upperArm = paint.limb(side .. "UpperArm")
		if upperArm then
			paint.egg(upperArm, "Sleeve", Vector3.new(0.66, 0.68, 0.66), at(inward, 0.28, 0), WHITE)
			paint.tube(upperArm, "Cuff", 0.44, 0.1, 0.44, inward, -0.05, 0, accent)
			paint.tube(upperArm, "ArmShape", 0.27, 0.75, 0.27, inward, -0.3, 0, skin)
		end
		local lowerArm = paint.limb(side .. "LowerArm")
		if lowerArm then
			paint.egg(lowerArm, "Elbow", Vector3.new(0.28, 0.28, 0.28), at(inward, 0.2, 0), skin)
			paint.tube(lowerArm, "ArmShape", 0.24, 0.9, 0.24, inward, -0.15, 0, skin)
			paint.tube(lowerArm, "Bracelet", 0.3, 0.09, 0.3, inward, -0.5, 0, accent)
		end
		local hand = paint.limb(side .. "Hand")
		if hand then
			paint.egg(hand, "HandShape", Vector3.new(0.25, 0.38, 0.3), at(inward, 0, 0), skin)
		end
		local upperLeg = paint.limb(side .. "UpperLeg")
		if upperLeg then
			paint.tube(upperLeg, "LegShape", 0.38, 1.2, 0.38, -out * 0.08, -0.05, 0, skin)
		end
		local lowerLeg = paint.limb(side .. "LowerLeg")
		if lowerLeg then
			paint.tube(lowerLeg, "Sock", 0.36, 1.1, 0.36, -out * 0.08, -0.05, 0, settings.LegColor)
			paint.tube(lowerLeg, "SockTop", 0.42, 0.12, 0.42, -out * 0.08, 0.5, 0, accent)
		end
		local foot = paint.limb(side .. "Foot")
		if foot then
			paint.egg(foot, "Shoe", Vector3.new(0.46, 0.4, 0.82), at(-out * 0.08, 0, -0.12), settings.ShoeColor)
			paint.block(foot, "Sole", Vector3.new(0.38, 0.08, 0.66), at(-out * 0.08, -0.13, -0.1), INK)
			paint.egg(foot, "ShoeBow", Vector3.new(0.26, 0.12, 0.12), at(-out * 0.08, 0.17, -0.3), accent)
		end
	end
end

-- Melyik arcrész mikor látszik; ami nincs felsorolva, az mindig.
local VISIBLE = {
	FaceEye = { kind = true, hunt = true },
	FaceWhite = { kind = true, hunt = true },
	FaceIris = { kind = true },
	FacePupil = { kind = true, hunt = true },
	FaceShine = { kind = true },
	FaceLash = { kind = true, hunt = true },
	FaceBlush = { kind = true, sleep = true },
	FaceMouth = { kind = true, sleep = true },
	FaceClosed = { sleep = true },
	FaceGrin = { hunt = true },
}

function Outfit.setFace(model: Model, expression: string)
	local hunting = expression == "hunt"
	for _, part in model:GetChildren() do
		local rule = VISIBLE[part.Name]
		if rule and part:IsA("BasePart") then
			part.Transparency = if rule[expression] then 0 else 1
			if part.Name == "FaceEye" then
				if not part:GetAttribute("KindColor") then
					part:SetAttribute("KindColor", part.Color)
				end
				part.Color = if hunting then Color3.fromRGB(255, 30, 60) else part:GetAttribute("KindColor")
				part.Material = if hunting then NEON else PLASTIC
			elseif part.Name == "FaceGrin" then
				part.Material = NEON
			elseif part.Name == "FaceWhite" then
				part.Color = if hunting then Color3.fromRGB(30, 8, 16) else WHITE
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Theo: arctalan, cilinderes árny. Csak a szeme és a vigyora világít.
-------------------------------------------------------------------------------

function Outfit.theo(model: Model, settings)
	local paint = painter(model, settings.Scale or 1)
	local skin, coat, glow = settings.SkinColor, settings.DressColor, settings.AccentColor
	local trim = coat:Lerp(glow, 0.22)

	local head = paint.limb("Head")
	if head then
		local shape = Vector3.new(1.05, 1.4, 1.05)
		paint.egg(head, "HeadShape", shape, at(0, 0.05, 0), skin)
		local center = at(0, 0.05, 0)
		for _, side in { -1, 1 } do
			local eye = paint.egg(head, "TheoEye", Vector3.new(0.25, 0.17, 0.08), center * onFace(shape, side * 0.21, 0.12) * CFrame.Angles(0, 0, math.rad(side * 16)), glow, NEON)
			eye.CastShadow = false
			-- Túl széles vigyor, külön fogakból
			for tooth = 0, 4 do
				local x = side * (0.035 + tooth * 0.075)
				paint.block(head, "TheoTooth", Vector3.new(0.055, 0.13 - tooth * 0.017, 0.05), center * onFace(shape, x, -0.33 + tooth * tooth * 0.013), glow:Lerp(WHITE, 0.35), NEON)
			end
			paint.egg(head, "Collar", Vector3.new(0.2, 0.95, 0.85), at(side * 0.55, -0.6, 0.12) * CFrame.Angles(0, 0, math.rad(side * -14)), coat)
		end
		-- Cilinder, kissé félrebillentve
		local tilt = at(0, 0.58, 0.02) * CFrame.Angles(math.rad(-4), 0, math.rad(7))
		local function hat(name: string, width: number, height: number, y: number, color: Color3)
			local frame = tilt * at(0, y, 0)
			local part = paint.tube(head, name, width, height, width, 0, 0, 0, color)
			part.CFrame = head.CFrame * CFrame.new(frame.Position * (settings.Scale or 1)) * (frame - frame.Position) * UPRIGHT
		end
		hat("HatBrim", 1.85, 0.08, 0, coat)
		hat("HatTop", 1.02, 0.5, 0.26, coat)
		hat("HatBand", 1.06, 0.16, 0.14, trim)
		hat("HatTop", 1.12, 0.5, 0.7, coat)
		local shine = Instance.new("PointLight")
		shine.Name = "EyeGlow"
		shine.Color = glow
		shine.Range = 9
		shine.Brightness = 0.5
		shine.Parent = head
	end

	local chest = paint.limb("UpperTorso")
	if chest then
		paint.egg(chest, "Shoulders", Vector3.new(1.9, 0.62, 0.85), at(0, 0.6, 0), coat)
		paint.tube(chest, "Coat", 1.05, 1.5, 0.68, 0, -0.05, 0, coat)
		paint.egg(chest, "CoatChest", Vector3.new(1.3, 1.3, 0.82), at(0, 0.2, 0), coat)
		for _, side in { -1, 1 } do
			paint.egg(chest, "Lapel", Vector3.new(0.26, 1, 0.1), at(side * 0.2, 0.24, -0.4) * CFrame.Angles(0, 0, math.rad(side * -16)), trim)
			paint.egg(chest, "BowTie", Vector3.new(0.3, 0.22, 0.12), at(side * 0.15, 0.7, -0.42), glow:Lerp(coat, 0.45))
		end
		for index = 0, 2 do
			paint.egg(chest, "CoatButton", Vector3.new(0.1, 0.1, 0.06), at(0, -0.1 - index * 0.25, -0.38), glow:Lerp(coat, 0.35))
		end
		-- Köd szivárog belőle
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Smoke"
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(22, 18, 30))
		smoke.Size = NumberSequence.new(1.2, 3.4)
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke.Lifetime = NumberRange.new(1.2, 2)
		smoke.Rate = 9
		smoke.Speed = NumberRange.new(0.3, 0.9)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.Parent = chest
	end

	-- Földig érő, alul foszlott kabát
	local hips = paint.limb("LowerTorso")
	if hips then
		for tier = 0, 7 do
			local width = 1.05 + tier * 0.1
			paint.tube(hips, "CoatSkirt", width, 0.26, width * 0.75, 0, 0.1 - tier * 0.22, 0, coat)
		end
		for index = 0, 11 do
			local angle = index / 12 * math.pi * 2
			paint.egg(hips, "CoatRag", Vector3.new(0.42, 0.8 + index % 3 * 0.2, 0.22), at(math.cos(angle) * 0.8, -1.6, math.sin(angle) * 0.6) * CFrame.Angles(0, -angle + math.rad(90), 0), coat)
		end
	end

	for _, side in { "Left", "Right" } do
		local out = if side == "Left" then -1 else 1
		local inward = -out * 0.16
		local upperArm = paint.limb(side .. "UpperArm")
		if upperArm then
			paint.egg(upperArm, "ShoulderPad", Vector3.new(0.6, 0.6, 0.62), at(inward, 0.36, 0), coat)
			paint.tube(upperArm, "ArmShape", 0.3, 1.2, 0.3, inward, -0.1, 0, coat)
		end
		local lowerArm = paint.limb(side .. "LowerArm")
		if lowerArm then
			paint.tube(lowerArm, "ArmShape", 0.26, 1.1, 0.26, inward, -0.1, 0, coat)
			paint.tube(lowerArm, "Cuff", 0.42, 0.2, 0.42, inward, -0.5, 0, trim)
		end
		local hand = paint.limb(side .. "Hand")
		if hand then
			paint.egg(hand, "HandShape", Vector3.new(0.26, 0.4, 0.36), at(inward, 0, 0), skin)
			for finger = -1, 2 do
				paint.egg(hand, "Finger", Vector3.new(0.08, 0.95 - math.abs(finger) * 0.12, 0.09), at(inward - out * 0.02, -0.5, finger * 0.11 - 0.05) * CFrame.Angles(math.rad(finger * -9), 0, 0), skin:Lerp(glow, 0.12))
			end
		end
		for _, name in { "UpperLeg", "LowerLeg" } do
			local leg = paint.limb(side .. name)
			if leg then
				paint.tube(leg, "LegShape", 0.36, 1.2, 0.36, 0, 0, 0, skin)
			end
		end
		local foot = paint.limb(side .. "Foot")
		if foot then
			paint.egg(foot, "Shoe", Vector3.new(0.42, 0.36, 1), at(0, 0, -0.2), skin)
		end
	end
end

return Outfit
