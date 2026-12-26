--!strict
-- Wrongwick beállításai: itt lehet a legkönnyebben hangolni a játékot.

local Config = {}

Config.TownName = "Wrongwick"

Config.IntermissionTime = 8 -- ennyi másodperc szünet van két nap között
Config.FirstBreak = 4 -- új szerveren az első nap előtt: aki most jött, ne várjon
Config.CardTime = 5 -- ennyi ideig látszik a szabály, mielőtt élesedik
Config.ResultTime = 5

-- Új szerveren ez az első nap szabálya (1-10). Érdemes az éppen legnépszerűbb videó szabályára
-- állítani, mert aki a névre keres rá, az valószínűleg azt látta. Aki a videó linkjéről jön
-- (LaunchData = a szabály száma), annak a saját videója szabálya kerül sorra.
Config.FirstRule = 1

Config.JoinTime = 20 -- ennyi hátralévő időnél még be lehet szállni a folyó napba
Config.JoinGrace = 5 -- a késve érkezőt ennyi másodpercig nem bántja semmi

Config.SurviveCoins = 10
Config.StreakCoins = 2 -- ennyivel több minden egymás után túlélt nap után
Config.LetterCoins = 1
Config.LetterCount = 14

-- Játékos Felügyelő: legalább ennyi játékosnál, a Warden = true jelű szabályoknál
Config.Warden = { Players = 3, Reach = 9, Coins = 5, BaseCoins = 10, Speed = 17, StunTime = 3, StunSpeed = 5, GuiltyTime = 1.2, GuiltyFrom = 0.33 }
-- (GuiltyFrom: ennyire kell megtelnie a veszélyjelzőnek, hogy egy apró botlás még ne számítson)
-- Szabályválasztás a szünetben: ennyi szabályból választhat, aki a legtöbb napot élte túl
Config.Choices = 3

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
-- 6. szabály: senki sem néz fel (Grace: ennyi idő van lenézni)
Config.Sky = { Duration = 60, Patience = 1.2, Grace = 2, GraceTwist = 1.3, Call = 3.5, CallTwist = 5, Every = 6 }
-- 7. szabály: számold meg a szomszédokat
Config.Count = { Duration = 78, Time = 15, Rest = 3, Pool = 9, Fewest = 4 }
-- 8. szabály: mindig ints vissza
Config.Wave = { Duration = 65, Window = 3.6, WindowTwist = 3.2, Rest = 3, Misses = 3, Far = 28, WardenChance = 0.45 }
-- 9. szabály: minden hazugságtól kisebb leszel
Config.Lies = { Duration = 80, Time = 16, Rest = 3, Sizes = { 0.75, 0.5 }, Speeds = { 15, 14 }, WardenSpeed = 10, CatchDistance = 5 }
-- 10. szabály: soha a fekete ajtónál (Change: ennyivel a harang előtt cserélnek színt a csavar után)
Config.Doors = { Duration = 74, Time = 13, Rest = 3, Radius = 8, Change = 6.5, Black = 3, BlackMost = 6 }

return Config
