--!nonstrict
-- Közös segédfüggvények a szabályokhoz (Rules, MoreRules).

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function pick(list)
	return list[math.random(#list)]
end

local function shuffled(count: number): { number }
	local order = {}
	for index = 1, count do
		order[index] = index
	end
	for index = count, 2, -1 do
		local other = math.random(index)
		order[index], order[other] = order[other], order[index]
	end
	return order
end

-- A legközelebbi élő játékos, akire a feltétel igaz.
local function nearest(ctx, position: Vector3, accept)
	local best, distance = nil, math.huge
	for _, person in ctx.living() do
		local far = flatDistance(person.root.Position, position)
		if far < distance and (not accept or accept(person)) then
			best, distance = person, far
		end
	end
	return best, distance
end

-- Messze kezd mindenkitől, hogy ne a játékosok nyakába érkezzen.
local function farPoint(ctx): Vector3
	local best, bestDistance = ctx.map.walkPoints[1], -1
	for _ = 1, 8 do
		local point = pick(ctx.map.walkPoints)
		local _, distance = nearest(ctx, point)
		if distance > bestDistance and distance < math.huge then
			best, bestDistance = point, distance
		end
	end
	return best
end

return { flatDistance = flatDistance, pick = pick, shuffled = shuffled, nearest = nearest, farPoint = farPoint }
