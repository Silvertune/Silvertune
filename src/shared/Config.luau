--!strict
-- Minden hangolható érték egy helyen. Ide nyúlj először, ha változtatnál valamin.

local Config = {}

-- A lány (NPC) kinézete. Az asset ID-k a Roblox katalógusból (Marketplace) jönnek:
-- a tárgy oldalának URL-jében lévő szám. 0 / "" = nincs beállítva (sima próbababa).
Config.Companion = {
	Name = "Lumi",
	SkinColor = Color3.fromRGB(255, 226, 210),
	DressColor = Color3.fromRGB(255, 170, 200),
	LegColor = Color3.fromRGB(250, 250, 250),
	HairColor = Color3.fromRGB(236, 240, 255), -- ezüst haj
	AccentColor = Color3.fromRGB(235, 110, 150), -- masni, hajgumi
	EyeColor = Color3.fromRGB(150, 110, 215),
	ShoeColor = Color3.fromRGB(150, 70, 95),
	BuiltInLook = true, -- az Outfit szkriptben felépített alak; false, ha katalógusból öltözteted
	HairAccessory = "", -- pl. "1234567,7654321" (vesszővel több is mehet)
	Face = 0,
	Shirt = 0,
	Pants = 0,
}

-- Theo (3. fejezet): magas, fekete sziluett izzó szemekkel
Config.Theo = {
	Name = "Theo",
	SkinColor = Color3.fromRGB(16, 14, 20),
	DressColor = Color3.fromRGB(24, 20, 30),
	LegColor = Color3.fromRGB(16, 14, 20),
	AccentColor = Color3.fromRGB(150, 185, 255), -- a szeme
	Scale = 1.15,
	HairAccessory = "",
	Face = 0,
	Shirt = 0,
	Pants = 0,
}
Config.TheoSpeed = 10.5 -- az elején ilyen gyors
Config.TheoSpeedPerCandle = 0.6 -- minden meggyújtott gyertyával ennyivel gyorsul
Config.CandleSafeRadius = 9 -- egy égő gyertyától ilyen messze még nem bánthat
Config.MenuVoteTime = 15 -- a fejezetválasztóban az első szavazat után ennyi ideig várunk a többiekre
Config.VoteTime = 20 -- több játékosnál ennyi ideig lehet szavazni a befejezésről

-- Mozgás
Config.PlayerWalkSpeed = 14
Config.FollowSpeed = 10 -- amikor kedvesen követ
Config.HuntSpeed = 13 -- amikor üldöz (legyen kicsit lassabb a játékosnál)
Config.FollowDistance = 7 -- ennyire közelít meg követés közben
Config.CatchDistance = 4 -- ennél közelebb elkap

-- Járőrözés (2. fejezet): ekkor csak akkor üldöz, ha meglát
Config.PatrolSpeed = 7
Config.SightDistance = 26 -- ilyen messziről lát meg
Config.LoseSightTime = 5 -- ennyi mp után adja fel, ha nem lát
Config.HideMinDistance = 12 -- üldözés közben ennél közelebb nem lehet elbújni előle

-- Üldözés
Config.HuntGraceTime = 6 -- ennyi mp előnyt kapsz, mielőtt elindul
Config.CalmDuration = 10 -- egy felhúzott zenedoboz ennyi időre megnyugtatja
Config.CalmCooldown = 25 -- ennyi idő múlva húzható fel újra ugyanaz a doboz
Config.CaughtSafeTime = 10 -- elkapás után ennyi ideig nem bánt

Config.FirstPerson = true -- belső nézet (horrorhoz jobb); false = szabad kamera
Config.EndingTime = 9 -- a zárókép hossza, utána jön a következő fejezet

-- Hangok: alapból a Roblox beépített hangjaiból áll össze minden (lásd src/client/Audio.client.luau).
-- Ha találsz jobbat a Studio Toolbox > Audio fülén, írd ide "rbxassetid://SZÁM" formában,
-- és azt fogja játszani helyette.
Config.Sounds = {
	MusicBox = "", -- a zenedoboz dallama (ismétlődik)
	LightsOut = "", -- amikor lekapcsolnak a fények
	Spotted = "", -- amikor meglát
	Caught = "", -- amikor elkap
	Pickup = "", -- tárgy felvétele
	Door = "", -- ajtó, szekrény
	Knock = "", -- kopogás a falban
}

return Config
