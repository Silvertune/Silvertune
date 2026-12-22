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
	Ending = { Title = "To be continued", Subtitle = "End of Chapter 2 - Chapter 3 is coming" },
}

return Story
