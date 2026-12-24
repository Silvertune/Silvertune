--!strict
-- Wrongwick beállításai: itt lehet a legkönnyebben hangolni a játékot.

local Config = {}

Config.TownName = "Wrongwick"

Config.IntermissionTime = 8 -- ennyi másodperc szünet van két nap között
Config.FirstBreak = 4 -- új szerveren az első nap előtt: aki most jött, ne várjon
Config.CardTime = 5 -- ennyi ideig látszik a szabály, mielőtt élesedik
Config.ResultTime = 5

-- Új szerveren ez az első nap szabálya (1-5). Érdemes az éppen legnépszerűbb videó szabályára
-- állítani, mert aki a névre keres rá, az valószínűleg azt látta. Aki a videó linkjéről jön
-- (LaunchData = a szabály száma), annak a saját videója szabálya kerül sorra.
Config.FirstRule = 1

Config.JoinTime = 20 -- ennyi hátralévő időnél még be lehet szállni a folyó napba
Config.JoinGrace = 5 -- a késve érkezőt ennyi másodpercig nem bántja semmi

Config.SurviveCoins = 10
Config.StreakCoins = 2 -- ennyivel több minden egymás után túlélt nap után
Config.LetterCoins = 1
Config.LetterCount = 14

-- 1. szabály: tilos megállni
Config.Stop = { Duration = 60, Patience = 1.6, SlowSpeed = 4, FreezeTime = 3.5, FreezeEvery = 9 }
-- 2. szabály: tilos árnyékot vetni
Config.Shadow = { Duration = 65, Patience = 1.5, LightRadius = 11, LampsOn = 5, LampsOnTwist = 9, Change = 7, ChangeTwist = 5, Warning = 2.5, WardenSpeed = 8, WardenSpeedTwist = 11 }
-- 3. szabály: mosolyogni kell
Config.Smile = { Duration = 65, Patience = 1.1, Radius = 15, Energy = 7, Recover = 4.5, Speed = 11 }
-- 4. szabály: tilos kétszer kopogni
Config.Knock = { Duration = 75, Needed = 8, TwistAt = 0.2, HoldTime = 0.8 }
-- 5. szabály: az egyik szomszéd nem ember
Config.Neighbour = { Duration = 80, JoinTime = 30, Count = 9, WalkSpeed = 7, HuntSpeed = 13.5, CatchDistance = 4.5, TwistAt = 0.28 }

return Config
