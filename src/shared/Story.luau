--!strict
-- A játék összes szövege, fejezetenként. Angol, mert a Roblox közönsége nemzetközi,
-- de itt bármit átírhatsz anélkül, hogy a logikához hozzányúlnál.
-- Minden sor: { beszélő, szöveg }. Üres beszélő = narráció / gondolat.

local Story = {}

-------------------------------------------------------------------------------
-- Közös: minden fejezet üldözésénél használt mondatok
-------------------------------------------------------------------------------

Story.Common = {
	Calmed = { "Lumi", "Oh... that tune..." },
	TooCloseToHide = { "", "She's right behind you. She would see you hide." },
	Caught = {
		{ "Lumi", "You dozed off, silly. You're not leaving already, are you?" },
		{ "Lumi", "There you are. Let's sit down again." },
	},
	Spotted = {
		{ "Lumi", "Oh! You're awake." },
		{ "Lumi", "I see you~" },
	},
	Taunts = {
		{ "Lumi", "Where are you going? The tea is getting cold." },
		{ "Lumi", "I can hear you, you know." },
		{ "Lumi", "Don't hide. Hiding is rude." },
		{ "Lumi", "Everyone leaves. You won't. Right?" },
		{ "Lumi", "Come back. Please." },
	},
}

-------------------------------------------------------------------------------
-- 1. fejezet
-------------------------------------------------------------------------------

Story.Chapter1 = {
	Title = "The Guest",

	Objectives = {
		Welcome = "Listen to Lumi",
		Cups = "Find the teacups (%d/%d)",
		Table = "Put the cups on the kitchen table",
		Plushies = "Find Lumi's plushies (%d/%d)",
		MusicBox = "Wind up the music box in the music room",
		Note = "Read the note",
		StorageKey = "Find the storage key",
		Storage = "Unlock the storage room",
		FrontKey = "Find the front door key",
		Escape = "Escape through the front door",
	},

	Intro = {
		{ "Lumi", "Oh! You're finally here! I've been waiting all day." },
		{ "Lumi", "Come in, come in. Make yourself at home, okay?" },
		{ "Lumi", "I was just about to make tea. Could you find the teacups for me?" },
	},
	TeaReady = {
		{ "Lumi", "Three cups! Perfect. Put them on the kitchen table, please." },
	},
	TeaDone = {
		{ "Lumi", "It's so nice to have a guest again." },
		{ "Lumi", "The last one left without even saying goodbye. So rude." },
		{ "Lumi", "Oh no... my plushies are all over the house. Help me find them?" },
	},
	PlushiesDone = {
		{ "Lumi", "You found them all! They really like you, I can tell." },
		{ "Lumi", "You're staying for dinner, right?" },
		{ "Lumi", "Everyone stays for dinner." },
		{ "Lumi", "...Anyway! My music box is in the music room. Would you wind it up for me?" },
	},
	MusicBoxWound = {
		{ "Lumi", "Ahh, I love this tune. Don't let it stop, okay?" },
		{ "", "Something is lying on the floor next to the pedestal." },
	},
	Note = "Day 12.\n\nShe is kind as long as the tune plays.\nWhen it stops - run. Or hide in a closet.\n\nThe front door key is in the room she never lets you enter.\nThe storage key is under her pillow.\n\nThe small music boxes calm her. Not for long.\n\n- T.",
	HuntStart = {
		{ "", "The music box winds down." },
		{ "Lumi", "...It stopped." },
		{ "Lumi", "You let it stop." },
	},

	StorageLocked = { "Lumi", "Not that room! It's just storage. Nothing to see~" },
	StorageLockedHunt = { "", "Locked. The note said the key is under her pillow." },
	FrontDoorLocked = { "", "The front door is locked from the inside." },
	GotStorageKey = { "", "A small key. This must open the storage room." },
	StorageOpened = { "", "Rows of plushies. Each one has a name tag." },
	GotFrontKey = { "", "The front door key. Go!" },

	Escape = {
		{ "", "The lock clicks. The door swings open into cold night air." },
	},
	-- Az ajtó mögött újra az előszoba van.
	Cliffhanger = {
		{ "", "...You are standing in the hallway. The front door is closed." },
		{ "", "A new plushie sits on the doormat. The name tag has your name on it." },
		{ "Lumi", "Welcome back! You're just in time for tea." },
	},
	Ending = { Title = "To be continued", Subtitle = "Next: Chapter 2 - The Voice in the Wall" },
}

-------------------------------------------------------------------------------
-- 2. fejezet
-------------------------------------------------------------------------------

Story.Chapter2 = {
	Title = "The Voice in the Wall",

	Objectives = {
		Listen = "Listen to Lumi",
		Tea = "Drink the tea in the kitchen",
		Voice = "Find the voice in the living room",
		Gears = "Find the silver gears - don't let her see you (%d/%d)",
		Repair = "Repair the music box in the music room",
		Shelf = "Push the bookshelf aside in the living room",
		BlackBox = "Pick up the black box",
	},

	Intro = {
		{ "Lumi", "You went outside, didn't you? It's all right. Everyone tries once." },
		{ "Lumi", "I'm not angry. Look, I even made you a plushie." },
		{ "Lumi", "The tea is on the kitchen table. Drink it while it's warm." },
	},
	TeaDrunk = {
		{ "", "It tastes like honey. And something else." },
		{ "Lumi", "You look tired. You can sleep here. You can always sleep here." },
	},
	Waking = {
		{ "", "You wake up in the living room. The house is dark." },
		{ "", "Somewhere in the dark, Lumi is walking in her sleep." },
	},
	Knocking = {
		{ "", "Knock. Knock. Knock. It comes from behind the big bookshelf." },
		{ "???", "Psst. Over here. Keep your voice down." },
	},
	TheoIntro = {
		{ "???", "You found my note, didn't you? I'm Theo. I was a guest, too." },
		{ "Theo", "She walks in her sleep. If she sees you, she wakes up. So don't let her see you." },
		{ "Theo", "Her music box is broken. Three silver gears are missing. That's why the tune always stops." },
		{ "Theo", "Fix it, and she'll be calm for good. Then you can let me out of here." },
		{ "Theo", "If she comes too close, hide in a closet." },
	},
	GearsDone = { "Theo", "That's all three! Now take them to the music box. Quietly." },
	Repaired = {
		{ "", "The gears click into place. The tune goes on, past the point where it always stopped." },
		{ "Lumi", "...I forgot it had an ending." },
		{ "Lumi", "Someone made it for me, a long time ago. So I wouldn't be alone when they left." },
		{ "Lumi", "They said: as long as it plays, nothing can get in." },
		{ "Lumi", "I took the gears out myself. I didn't want the song to be over." },
	},
	TheoCalls = {
		{ "Theo", "You did it! Now come back to the bookshelf and let me out. Hurry." },
		{ "Lumi", "...Who are you talking to?" },
	},
	Alcove = {
		{ "", "A tiny room. No window. No bed. Nobody has ever lived here." },
		{ "", "There is only a plushie, and a small black music box." },
	},
	Cliffhanger = {
		{ "", "The plushie's name tag says: THEO." },
		{ "Theo", "Thank you. I could never have opened it from this side." },
		{ "Lumi", "No. No, no, no. The silver one wasn't there to keep you in." },
		{ "Lumi", "It was there to keep him out." },
	},
	Ending = { Title = "To be continued", Subtitle = "Next: Chapter 3 - The Last Note" },
}

-------------------------------------------------------------------------------
-- 3. fejezet
-------------------------------------------------------------------------------

Story.Chapter3 = {
	Title = "The Last Note",

	-- Ugyanaz a szerkezet, mint a Story.Common, csak itt Theo üldöz.
	Hunter = {
		Calmed = { "Theo", "Turn that off. TURN IT OFF." },
		TooCloseToHide = { "", "He's right behind you. There's no time to hide." },
		Caught = {
			{ "Lumi", "I've got you! Stay close to the light." },
			{ "Lumi", "Breathe. He almost had you. Try again." },
		},
		Spotted = {
			{ "Theo", "There you are." },
		},
		Taunts = {
			{ "Theo", "I only want to hear you sing." },
			{ "Theo", "You opened the door for me. We're friends, aren't we?" },
			{ "Theo", "She'll sew you a lovely plushie." },
			{ "Theo", "Candles burn down. I have all night." },
			{ "Theo", "There's room for one more in my box." },
		},
	},

	Objectives = {
		Listen = "Listen to Lumi",
		Candles = "Light the candles - Theo can't touch you near them (%d/%d)",
		TakeBox = "Take the black box from the secret room",
		PlaceBox = "Run! Put the black box next to the silver one",
		Choose = "Choose: tea in the kitchen, the front door, or Lumi",
	},

	Intro = {
		{ "Lumi", "Don't let go of my hand. Is everyone here? Good." },
		{ "Lumi", "Theo made my music box. It was a present. I thought he was kind." },
		{ "Lumi", "Then he made the black one. It doesn't play songs. It keeps people." },
		{ "Lumi", "The plushies in the storage room... I sew one for everybody he took. So someone remembers their names." },
		{ "", "You think of the plushie with your own name on it." },
		{ "Lumi", "I'm sorry. I always make them early. I never thought anyone would stay long enough to help." },
	},
	TheoArrives = {
		{ "Theo", "Lumi, Lumi. Telling stories again?" },
		{ "Lumi", "He hates the light! There are five candles in the house. Light them all, I'll guard the silver box!" },
	},
	CandlesDone = {
		{ "Lumi", "That's all of them! Now his box. It's still in the room behind the bookshelf." },
		{ "Lumi", "If both boxes play together, he has to go back inside." },
	},
	BoxTaken = {
		{ "", "The box is ice cold. All over the house, the candles go out." },
		{ "Theo", "Put. That. Down." },
	},
	Duel = {
		{ "", "Two melodies, one bright and one dark. For a moment they fit together perfectly." },
		{ "Theo", "No... wait. I wrote that part. That's MY part..." },
		{ "Lumi", "I know. Thank you for the song, Theo. Goodbye." },
	},
	Aftermath = {
		{ "", "The black box snaps shut. Behind the windows, the sky turns pink." },
		{ "Lumi", "It's morning. I can't remember the last time it was morning." },
		{ "Lumi", "The front door is open now. Really open. You can go." },
		{ "Lumi", "Or stay for tea. Just tea, I promise. It's up to you." },
	},
	Voted = { "", "You made your choice. Waiting for the others..." },

	-- A három befejezés
	Stay = {
		Lines = {
			{ "", "You sit down at the kitchen table. This time, the tea tastes only like honey." },
			{ "Lumi", "You're still here." },
			{ "", "You take the needle and thread, and help her open the name tags, one by one." },
			{ "Lumi", "We'll find out who they were. All of them. There's time now." },
		},
		Ending = { Title = "The Keeper", Subtitle = "Ending 1 of 3 - Thank you for playing" },
	},
	Leave = {
		Lines = {
			{ "", "Cold grass. Real air. You turn around one last time." },
			{ "", "Lumi stands in the window and waves. She doesn't ask you to stay." },
			{ "", "In your pocket you find a small plushie. The name tag says: COME BACK SOMETIME." },
		},
		Ending = { Title = "The Guest Who Said Goodbye", Subtitle = "Ending 2 of 3 - Thank you for playing" },
	},
	Together = {
		Lines = {
			{ "Lumi", "Me? Outside? I... I don't know how." },
			{ "", "She stops at the doorstep for a long time. Then she takes one step." },
			{ "Lumi", "The grass is wet! Nobody told me grass is wet!" },
			{ "", "Behind you, in the empty house, something very quietly begins to hum." },
		},
		Ending = { Title = "Two Sets of Footprints", Subtitle = "Ending 3 of 3 - Thank you for playing" },
	},
}

return Story
