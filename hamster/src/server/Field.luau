--!nonstrict
-- Az ételek a pályán: hol van mennyi, mikor terem új. A felszedést a Main dönti el.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FoodLook = require(Shared:WaitForChild("FoodLook"))
local Map = require(script.Parent:WaitForChild("Map"))

local Field = {}
Field.items = {}

local map
local counts = {}

function Field.start(built)
	map = built
end

local function add(kind: string, spot: Vector3)
	local frame = CFrame.new(spot + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	local food = FoodLook.build(kind, frame, 1, map.foods)
	food.model:SetAttribute("Kind", kind)
	food.model:SetAttribute("At", frame.Position) -- a kliens e körül lebegteti
	table.insert(Field.items, { kind = kind, x = spot.X, z = spot.Z, model = food.model })
	counts[kind] = (counts[kind] or 0) + 1
end

-- A megadott sorszámú ételt leveszi a pályáról.
function Field.take(index: number)
	local items = Field.items
	local item = items[index]
	local last = #items
	items[index] = items[last]
	items[last] = nil
	counts[item.kind] -= 1
	item.model:Destroy()
	return item.kind
end

-- Pótolja az elfogyott ételt; minél többen vannak, annál több és annál gyorsabban terem.
function Field.grow(stage: number, radius: number, crowd: number, full: boolean?)
	for _, food in Config.Foods do
		if food.Stage <= stage then
			local missing = food.Base + food.PerPlayer * crowd - (counts[food.Id] or 0)
			for _ = 1, math.min(missing, if full then missing else 1 + math.floor(crowd / 2)) do
				add(food.Id, Map.point(map, food.Id, radius))
			end
		end
	end
end

-- Arany mogyorók szóródnak szét a hörcsög körül.
function Field.nuts(count: number, radius: number)
	for _ = 1, count do
		if (counts.nut or 0) < 24 then
			add("nut", Map.point(map, "nut", radius))
		end
	end
end

-- A nagyra nőtt hörcsög alól és a bezárt környékekről eltűnik az étel.
function Field.clean(stage: number, radius: number)
	for index = #Field.items, 1, -1 do
		local item = Field.items[index]
		local food = Config.food(item.kind)
		local covered = item.x * item.x + item.z * item.z < (radius + 2) ^ 2
		if covered or food and food.Stage > stage then
			Field.take(index)
		end
	end
end

return Field
