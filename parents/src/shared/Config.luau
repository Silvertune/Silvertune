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
	throw = { Icon = "🙅", Text = "No throwing!", Reply = { "But I was winning!", "I'm all wet..." } },
	close = { Icon = "🚪", Text = "Close the fridge!", Reply = { "But... the cheese!", "I was just looking!" } },
	helmet = { Icon = "⛑️", Text = "Wear a helmet!", Reply = { "It ruins my hair!", "Safety first. Ugh." } },
	slow = { Icon = "🐢", Text = "Slow down!", Reply = { "I'm only 82!", "Fine. Turtle mode." } },
	teeth = { Icon = "🦷", Text = "Teeth back in!", Reply = { "Ahh, that's better!", "They wanted a cookie!" } },
	outside = { Icon = "🏕️", Text = "Not inside!", Reply = { "But the ribs!", "The smoke is cozy!" } },
	pet = { Icon = "🐾", Text = "That's not a pet!", Reply = { "Bye, Kevin...", "He was family!" } },
	nocandy = { Icon = "🍬", Text = "No more candy!", Reply = { "It's just a snack, dear!", "I have more. Hehe." } },
	space = { Icon = "✋", Text = "Personal space!", Reply = { "One more pinch!", "So polite!" } },
	ground = { Icon = "⛔", Text = "GROUNDED!", Reply = { "Noooo!" } },
	back = { Icon = "🛏️", Text = "Back to bed!", Reply = { "Busted!", "I was sleepwalking!" } },
}

-- A rosszaságok. Spot: hol a házban; Act: hogyan mozog közben; Fix: a jó nevelés; Hold: mi van nála;
-- Skip: ezeket nem kínáljuk rossz válasznak, mert azok is érthetőek lennének;
-- Who: csak ez a családtag csinálja; Quest: így hívja a küldetés
Config.Deeds = {
	{ Id = "couch", Icon = "🛋️", Spot = "couch", Act = "jump", Fix = "down", Line = "%s is jumping on the couch!", Quest = "Stop couch jumping", Say = { "BOING! BOING!", "I can FLY!" } },
	{ Id = "cookies", Icon = "🍪", Spot = "counter", Act = "munch", Fix = "veg", Skip = "close,nocandy", Hold = "cookie", Line = "%s is eating cookies before dinner!", Quest = "Stop cookie thieves", Say = { "Om nom nom!", "What cookies?" } },
	{ Id = "draw", Icon = "🖍️", Spot = "wall", Act = "draw", Fix = "clean", Hold = "crayon", Line = "%s is drawing on the wall!", Quest = "Stop wall artists", Say = { "It's a horse!", "I'm an artist!" } },
	{ Id = "tv", Icon = "📺", Spot = "beanbag", Act = "sit", Fix = "tv", Skip = "bed", Line = "%s is watching too much TV!", Quest = "Turn off the TV", Say = { "Five more hours!", "Shhh! Cartoons!" } },
	{ Id = "phone", Icon = "📱", Spot = "bed", Act = "lie", Fix = "bed", Skip = "tv", Hold = "phone", Line = "%s is on the phone in bed!", Quest = "Stop phones in bed", Say = { "One more video!", "LOL! A cat!" } },
	{ Id = "mud", Icon = "👣", Spot = "hall", Act = "stomp", Fix = "bath", Skip = "clean,outside", Line = "%s is stomping mud into the house!", Quest = "Stop muddy feet", Say = { "SPLISH! SPLASH!", "Mud is fashion!" } },
	{ Id = "music", Icon = "🎵", Spot = "boombox", Act = "dance", Fix = "quiet", Skip = "outside,bed", Line = "%s is having a VERY loud party!", Quest = "Stop loud parties", Say = { "WOOO! PARTY!", "TURN IT UP!" } },
	{ Id = "balloon", Icon = "🎈", Spot = "yard", Act = "throw", Fix = "throw", Skip = "bath,clean", Hold = "balloon", Line = "%s is throwing water balloons!", Quest = "Stop water balloons", Say = { "SPLAT!", "Water fight!" } },
	{ Id = "fridge", Icon = "🧀", Spot = "fridge", Act = "munch", Fix = "close", Skip = "veg,nocandy", Hold = "cheese", Line = "%s is raiding the fridge!", Quest = "Protect the fridge", Say = { "All the cheese!", "Mine! ALL mine!" } },
	{ Id = "karaoke", Icon = "🎤", Spot = "stage", Act = "sing", Fix = "quiet", Skip = "bed,outside", Hold = "mic", Line = "%s is singing. VERY badly!", Quest = "Stop bad singing", Say = { "LA LA LAAAAA!", "This one's for YOU!" } },
	{ Id = "paper", Icon = "🧻", Spot = "hall", Act = "dance", Fix = "clean", Skip = "bath,teeth", Hold = "roll", Line = "%s is wrapping the house in toilet paper!", Quest = "Stop the paper mess", Say = { "I'm a mummy!", "WHEEEE!" } },
	{ Id = "skate", Icon = "🛹", Spot = "hall", Act = "skate", Fix = "helmet", Skip = "slow,down,outside", Hold = "board", Line = "%s is skateboarding in the house!", Quest = "Stop the skaters", Say = { "Watch THIS trick!", "No hands!" } },
	-- Grandpa
	{ Id = "scooter", Who = "grandpa", Icon = "🛵", Spot = "track", Act = "race", Fix = "slow", Skip = "helmet", Hold = "scooter", Line = "%s is racing his scooter!", Quest = "Slow Grandpa down", Say = { "VROOOOM!", "Eat my dust!" } },
	{ Id = "teeth", Who = "grandpa", Icon = "🦷", Spot = "counter", Act = "munch", Fix = "teeth", Skip = "clean,veg", Hold = "teeth", Line = "%s put his teeth in the cookie jar!", Quest = "Find Grandpa's teeth", Say = { "Wheh ah mah teef?", "Mmf mmf mmf!" } },
	-- Uncle Bob
	{ Id = "grill", Who = "bob", Icon = "🍖", Spot = "stage", Act = "nod", Fix = "outside", Skip = "veg", Hold = "grill", Line = "%s is having a barbecue in the living room!", Quest = "Stop indoor barbecues", Say = { "Who wants ribs?", "It's just a LITTLE fire!" } },
	{ Id = "raccoon", Who = "bob", Icon = "🦝", Spot = "hall", Act = "hug", Fix = "pet", Skip = "outside", Hold = "raccoon", Line = "%s brought home a raccoon!", Quest = "Send the raccoon home", Say = { "His name is Kevin!", "Can we keep him?" } },
	-- Grandma: amíg cukorkát osztogat, a többiek bepörögnek, és minden pénz duplán számít
	{ Id = "candy", Who = "grandma", Icon = "🍬", Spot = "stage", Act = "hug", Fix = "nocandy", Skip = "veg,close", Hold = "candy", Line = "%s is sneaking candy to everyone!", Quest = "Stop Grandma's candy", Say = { "Psst! Candy, dear?", "Don't tell anyone!" } },
	{ Id = "cheeks", Who = "grandma", Icon = "😚", Spot = "hall", Act = "hug", Fix = "space", Line = "%s is pinching everyone's cheeks!", Quest = "Save your cheeks", Say = { "Look at those CHEEKS!", "Come here, sweetie!" } },
}
Config.OwnDeedChance = 0.45 -- akinek saját csínye van, ilyen gyakran azt választja

Config.RushTime = 14 -- cukorroham hossza
Config.RushPay = 2
Config.RushSay = { "SUGAR RUSH!", "ZOOOOOM!", "I CAN SEE SOUNDS!" }

-- Napi ajándék: egymás utáni napokon egyre több, a hetediktől marad a legnagyobb
Config.Gifts = { 50, 75, 100, 150, 200, 275, 400 }

-- Küldetések: ennyit érnek, és minden teljesített után egy kicsit többet (legfeljebb a duplájáig)
Config.QuestCoins = 45
Config.QuestGrowth = 0.1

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
	{ Kind = "grandma", Name = "Grandma", Pay = 2, Needs = "grandma" },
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
