--!strict
-- Minden hangolható szám és a játék szövegei egy helyen.

local Config = {}

Config.Homes = 6 -- ennyi ház van az utcában, ennyi játékos fér el

-- Egy nap részei, másodpercben
Config.DayTime = 85
Config.DuskTime = 7
Config.NightTime = 36
Config.ReportTime = 11

Config.Reach = 13 -- ilyen közelről lehet nevelni
Config.ReachPerLevel = 6
Config.WalkSpeed = 17
Config.SpeedPerLevel = 3

Config.Strikes = 3 -- ennyi rosszalkodás után jön a GROUNDED! gomb
Config.FirstStrikes = 2 -- a játékos legelső napján hamarabb, hogy gyorsan meglássa
Config.Patience = 16 -- ennyi ideig rosszalkodik, ha senki sem szól rá
Config.GroundedTime = 11

-- Pénz
Config.DeedCoins = 5
Config.ComboCoins = 1 -- ennyivel több minden egymás utáni jó döntésért
Config.ComboMost = 5
Config.GroundCoins = 20
Config.CatchCoins = 9
Config.HelpCoins = 4 -- ha egy szomszédnak segítesz
Config.ReportCoins = 2 -- csillagonként a bizonyítványnál
Config.ChoreCoins = 3 -- szintenként, minden elvégzett házimunkáért
Config.HouseBonus = 0.25 -- házszintenként ennyivel több minden pénz

-- Amit a szülőknek mondani lehet: kép és szöveg a gombon, válasz a szülőtől
Config.Fixes = {
	veg = { Icon = "🥦", Text = "Vegetables!", Reply = { "Eww... broccoli.", "Fine. ONE carrot." } },
	clean = { Icon = "🧽", Text = "Clean it up!", Reply = { "But it was ART!", "Scrub, scrub..." } },
	down = { Icon = "🪑", Text = "Sit nicely!", Reply = { "I was almost flying!", "Sorry, couch." } },
	tv = { Icon = "📺", Text = "TV off!", Reply = { "But my show!", "Just ONE more... ok." } },
	bed = { Icon = "😴", Text = "Go to sleep!", Reply = { "I'm not even tired!", "Zzz... I'm sleeping." } },
	bath = { Icon = "🛁", Text = "Take a bath!", Reply = { "Not the bubbles!", "Can I bring my duck?" } },
	quiet = { Icon = "🤫", Text = "Too loud!", Reply = { "(whispers) party...", "But I'm a DJ!" } },
	ground = { Icon = "⛔", Text = "GROUNDED!", Reply = { "Noooo!" } },
	back = { Icon = "🛏️", Text = "Back to bed!", Reply = { "Busted!", "I was sleepwalking!" } },
}

-- A rosszaságok. Spot: hol a házban; Act: hogyan mozog közben; Fix: a jó nevelés;
-- Skip: ezt nem kínáljuk rossz válasznak, mert az is érthető lenne
Config.Deeds = {
	{ Id = "couch", Icon = "🛋️", Spot = "couch", Act = "jump", Fix = "down", Line = "%s is jumping on the couch!", Say = { "BOING! BOING!", "I can FLY!" } },
	{ Id = "cookies", Icon = "🍪", Spot = "counter", Act = "munch", Fix = "veg", Hold = "cookie", Line = "%s is eating cookies before dinner!", Say = { "Om nom nom!", "What cookies?" } },
	{ Id = "draw", Icon = "🖍️", Spot = "wall", Act = "draw", Fix = "clean", Hold = "crayon", Line = "%s is drawing on the wall!", Say = { "It's a horse!", "I'm an artist!" } },
	{ Id = "tv", Icon = "📺", Spot = "beanbag", Act = "sit", Fix = "tv", Skip = "bed", Line = "%s is watching too much TV!", Say = { "Five more hours!", "Shhh! Cartoons!" } },
	{ Id = "phone", Icon = "📱", Spot = "bed", Act = "lie", Fix = "bed", Skip = "tv", Hold = "phone", Line = "%s is on the phone in bed!", Say = { "One more video!", "LOL! A cat!" } },
	{ Id = "mud", Icon = "👣", Spot = "hall", Act = "stomp", Fix = "bath", Skip = "clean", Line = "%s is stomping mud into the house!", Say = { "SPLISH! SPLASH!", "Mud is fashion!" } },
	{ Id = "music", Icon = "🎵", Spot = "boombox", Act = "dance", Fix = "quiet", Line = "%s is having a VERY loud party!", Say = { "WOOO! PARTY!", "TURN IT UP!" } },
}

Config.Chores = {
	{ Icon = "🧹", Spot = "hall", Say = "Sweep, sweep..." },
	{ Icon = "🌻", Spot = "garden", Say = "Drink up, flowers!" },
	{ Icon = "🧺", Spot = "lawn", Say = "So. Many. Socks." },
}

Config.Family = {
	{ Kind = "mom", Name = "Mom", Pay = 1 },
	{ Kind = "dad", Name = "Dad", Pay = 1 },
	{ Kind = "grandpa", Name = "Grandpa", Pay = 1.5, Needs = "grandpa" },
	{ Kind = "bob", Name = "Uncle Bob", Pay = 2.5, Needs = "bob" },
}

Config.Tantrum = { "WAAAAH!", "THAT'S NOT FAIR!", "You're so MEAN!" }
Config.NotYours = { "You're not MY kid!", "Go ground your own mom!" }
Config.GroundedSay = { "This is SO unfair!", "I'm telling Grandma!", "But I'm 42 years old!", "You're not the boss of me!" }
Config.Sulk = { "Hmph!", "I don't even care.", "Can I come out now?", "I miss the couch..." }
Config.Away = { "Hehe, nobody saw!", "Too slow!" }
Config.Bedtime = { "Five more minutes!", "But it's only 8!", "I need water!" }
Config.Sneak = { "Tip... toe...", "Shhh...", "Hehehe..." }
Config.Lamp = { "I am a lamp.", "Just a lamp here.", "Click. I'm off." }
Config.Party = { "Best kid ever!", "I was SO good!", "Do I get dessert?" }

return Config
