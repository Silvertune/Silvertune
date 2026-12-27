--!strict
-- A játék minden hangolható száma egy helyen: ételek, méretek, fejlesztések, hörcsögfajták.

local rgb = Color3.fromRGB

local Config = {}

-- Ételek. Coins: ennyi pénz, Grow: ennyitől nő; Stage: ekkora hörcsögnél nyílik meg a környéke.
Config.Foods = {
	{ Id = "seed", Name = "SEEDS", Place = "Seed Meadow", Stage = 1, Coins = 1, Grow = 1, Base = 26, PerPlayer = 5 },
	{ Id = "carrot", Name = "CARROTS", Place = "Carrot Farm", Stage = 2, Coins = 3, Grow = 3, Base = 20, PerPlayer = 5 },
	{ Id = "cheese", Name = "CHEESE", Place = "Cheese Corner", Stage = 3, Coins = 8, Grow = 7, Base = 20, PerPlayer = 5 },
	{ Id = "pizza", Name = "PIZZA", Place = "Pizza Place", Stage = 5, Coins = 20, Grow = 16, Base = 20, PerPlayer = 5 },
	{ Id = "donut", Name = "DONUTS", Place = "Donut Hill", Stage = 7, Coins = 48, Grow = 36, Base = 20, PerPlayer = 5 },
}
Config.GoldenNut = 5 -- az arany mogyoró ennyiszer annyit ér, mint a legjobb megnyílt étel

-- A hörcsög méretei. Height: magasság stud-ban (kb. láb); Need: ennyi étel kell a KÖVETKEZŐ mérethez.
-- Bites: legalább ennyi falat kell hozzá, hogy a fejlett játékosok se ugorják át a kicsi hörcsögöt.
Config.Stages = {
	{ Name = "KITTEN", Height = 2.4, Need = 24, Bites = 20 },
	{ Name = "DOG", Height = 4.5, Need = 150, Bites = 35 },
	{ Name = "COW", Height = 7.5, Need = 700, Bites = 60 },
	{ Name = "ELEPHANT", Height = 11.5, Need = 2400, Bites = 90 },
	{ Name = "DINOSAUR", Height = 16.5, Need = 7500, Bites = 120 },
	{ Name = "HOUSE", Height = 23, Need = 17000, Bites = 150 },
	{ Name = "CASTLE", Height = 31, Need = 42000, Bites = 180 },
	{ Name = "MOUNTAIN", Height = 41, Need = 70000, Bites = 220 },
}
Config.FinalHeight = 52

-- Hörcsögfajták: minden kilövés után a következő jön. Az utolsó után az elölről kezdődő fajták egyre éhesebbek.
Config.Species = {
	{ Id = "classic", Name = "Hammy", Need = 1, Coins = 1 },
	{ Id = "golden", Name = "Golden Hammy", Need = 1.5, Coins = 1.5 },
	{ Id = "berry", Name = "Strawberry Hammy", Need = 2, Coins = 2 },
	{ Id = "rainbow", Name = "Rainbow Hammy", Need = 2.6, Coins = 2.5 },
	{ Id = "robot", Name = "Robo Hammy", Need = 3.2, Coins = 3 },
	{ Id = "galaxy", Name = "Galaxy Hammy", Need = 4, Coins = 4 },
}

-- Fejlesztések. Price * Rise^szint az ára; a hatást az effect() mondja meg.
Config.Upgrades = {
	{ Id = "bag", Name = "Bigger Backpack", Price = 8, Rise = 1.75, Max = 15 },
	{ Id = "speed", Name = "Faster Feet", Price = 15, Rise = 2.15, Max = 10 },
	{ Id = "sauce", Name = "Yummy Sauce", Price = 25, Rise = 1.85, Max = 30 },
	{ Id = "magnet", Name = "Snack Magnet", Price = 40, Rise = 2.4, Max = 8 },
	{ Id = "helper", Name = "Hamster Helper", Price = 150, Rise = 2.7, Max = 8 },
}

Config.StarBonus = 0.5 -- minden csillag +50% pénz, örökre
Config.HelperPause = 5 -- egy segítő ennyi másodpercenként hoz egy falatot
Config.HungryAfter = 30 -- ennyi etetés nélküli másodperc után éhes: ekkor minden falat duplán ér
Config.LaunchBites = 10 -- ennyi falat kell ahhoz, hogy a kilövésért csillag járjon
Config.DayLength = 8 -- egy játékbeli "nap" másodpercben
Config.EventPause = { 22, 34 } -- két esemény közt ennyi idő telik el
Config.CravingTime = 25
Config.CravingBonus = 3
Config.MouthReach = 11 -- ilyen közelről repül a szájába az étel

-- A pálya méretei
Config.Plaza = 28
Config.Meadow = 50
Config.Edge = 108

function Config.effect(id: string, level: number): number
	if id == "bag" then
		return 5 + 3 * level
	elseif id == "speed" then
		return 18 + 1.6 * level
	elseif id == "sauce" then
		return 1 + 0.25 * level
	elseif id == "magnet" then
		return 5 + 1.2 * level
	end
	return level
end

-- A bolt felirata: mennyi most, és mennyi lesz ("14 > 17 snacks"). Az utolsó szinten csak a mostani.
function Config.effectText(id: string, level: number, last: boolean): string
	local function amount(at: number): string
		if id == "sauce" then
			return "+" .. 25 * at .. "%"
		end
		return tostring(math.floor(Config.effect(id, at) + 0.5))
	end
	local change = if last then amount(level) else amount(level) .. " > " .. amount(level + 1)
	if id == "bag" then
		return change .. " snacks"
	elseif id == "speed" then
		return "speed " .. change
	elseif id == "sauce" then
		return change .. " coins"
	elseif id == "magnet" then
		return "reach " .. change
	end
	return change .. " helpers"
end

function Config.price(id: string, level: number): number
	for _, upgrade in Config.Upgrades do
		if upgrade.Id == id then
			local price = upgrade.Price * upgrade.Rise ^ level
			return if price < 100 then math.floor(price + 0.5) else math.floor(price / 10 + 0.5) * 10
		end
	end
	return 0
end

function Config.food(id: string): any
	for _, food in Config.Foods do
		if food.Id == id then
			return food
		end
	end
	return nil
end

-- A legjobb étel, ami ekkora hörcsögnél már elérhető.
function Config.bestFood(stage: number): any
	local best = Config.Foods[1]
	for _, food in Config.Foods do
		if food.Stage <= stage then
			best = food
		end
	end
	return best
end

-- A hányadik hörcsög (1, 2, 3...) adatai; az összes fajta után újra kezdődik, de egyre éhesebben.
function Config.species(index: number)
	local count = #Config.Species
	local base = Config.Species[(index - 1) % count + 1]
	local lap = math.floor((index - 1) / count)
	return { Id = base.Id, Name = base.Name, Need = base.Need + 4 * lap, Coins = base.Coins + 4 * lap }
end

-- Rövid szám: 950, 1.2K, 34K, 5.6M
function Config.short(value: number): string
	for _, unit in { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		local size = unit[1] :: number
		if value >= size then
			local scaled = value / size
			return (if scaled < 10 then math.floor(scaled * 10) / 10 else math.floor(scaled)) .. unit[2] :: string
		end
	end
	return tostring(math.floor(value))
end

Config.Colors = {
	ink = rgb(62, 44, 84),
	sun = rgb(255, 209, 82),
	leaf = rgb(122, 214, 116),
	berry = rgb(255, 112, 138),
	sky = rgb(98, 190, 255),
	cream = rgb(255, 248, 232),
}

return Config
