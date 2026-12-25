--!strict
-- A bolt tárgyai: mind csak kinézet, senkit nem tesz erősebbé.
--   Slot: "Head" (fejre való) vagy "Trail" (csík a játékos mögött); helyenként egy lehet rajta
--   Icon: a bolt kis képe, dobozokból: { x, y, szélesség, magasság (0-1), lekerekítés (0-0.5), szín }

local rgb = Color3.fromRGB
local INK = rgb(24, 20, 32)
local CREAM = rgb(255, 236, 190)

export type Item = { Id: string, Name: string, Slot: string, Price: number, Color: Color3, Icon: { { any } } }

local function stripes(color: Color3): { { any } }
	return { { 0.12, 0.2, 0.76, 0.14, 0.5, color }, { 0.24, 0.43, 0.64, 0.14, 0.5, color }, { 0.36, 0.66, 0.52, 0.14, 0.5, color } }
end

local Items: { Item } = {
	{ Id = "thread", Name = "Red Thread", Slot = "Trail", Price = 30, Color = rgb(226, 48, 62), Icon = stripes(rgb(226, 48, 62)) },
	{
		Id = "hat", Name = "Warden's Hat", Slot = "Head", Price = 90, Color = INK,
		Icon = { { 0.27, 0.14, 0.46, 0.56, 0.1, INK }, { 0.27, 0.54, 0.46, 0.1, 0, rgb(120, 34, 52) }, { 0.1, 0.66, 0.8, 0.12, 0.5, INK } },
	},
	{ Id = "lamplight", Name = "Lamplight", Slot = "Trail", Price = 150, Color = rgb(255, 206, 130), Icon = stripes(rgb(255, 206, 130)) },
	{
		Id = "mask", Name = "Smiler's Mask", Slot = "Head", Price = 250, Color = rgb(255, 214, 84),
		Icon = {
			{ 0.1, 0.1, 0.8, 0.8, 0.5, rgb(255, 214, 84) }, { 0.32, 0.28, 0.1, 0.2, 0.5, INK }, { 0.58, 0.28, 0.1, 0.2, 0.5, INK },
			{ 0.22, 0.54, 0.09, 0.16, 0.5, INK }, { 0.25, 0.65, 0.5, 0.09, 0.5, INK }, { 0.69, 0.54, 0.09, 0.16, 0.5, INK },
		},
	},
	{ Id = "shadow", Name = "Lost Shadow", Slot = "Trail", Price = 350, Color = rgb(16, 12, 26), Icon = stripes(rgb(16, 12, 26)) },
	{
		Id = "clock", Name = "Eight O'Clock", Slot = "Head", Price = 600, Color = CREAM,
		Icon = { { 0.08, 0.08, 0.84, 0.84, 0.5, INK }, { 0.14, 0.14, 0.72, 0.72, 0.5, CREAM }, { 0.47, 0.22, 0.06, 0.3, 0.5, INK }, { 0.3, 0.47, 0.22, 0.06, 0.5, INK } },
	},
}

return Items
