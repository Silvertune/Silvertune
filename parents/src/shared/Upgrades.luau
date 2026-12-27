--!strict
-- A bolt: minden sor egy fejlesztés, a Prices annyi szintet ad, ahány ár van benne.

export type Upgrade = { Id: string, Icon: string, Name: string, Info: string, Prices: { number } }

local Upgrades: { Upgrade } = {
	{ Id = "chores", Icon = "🧹", Name = "Chore Chart", Info = "Your family does chores and earns coins", Prices = { 80, 260, 700, 1800, 4000 } },
	{ Id = "grandpa", Icon = "👴", Name = "Grandpa moves in", Info = "More chaos, 1.5x coins from him", Prices = { 180 } },
	{ Id = "house", Icon = "🏠", Name = "Better House", Info = "New look and +25% coins", Prices = { 120, 400, 1100, 2800, 6000 } },
	{ Id = "shoes", Icon = "👟", Name = "Fast Shoes", Info = "Run faster", Prices = { 70, 320, 1200 } },
	{ Id = "voice", Icon = "📣", Name = "Loud Voice", Info = "Boss them around from farther away", Prices = { 90, 380, 1400 } },
	{ Id = "bob", Icon = "😎", Name = "Uncle Bob moves in", Info = "Total chaos, 2.5x coins from him", Prices = { 1000 } },
	{ Id = "grandma", Icon = "👵", Name = "Grandma moves in", Info = "Secret candy: sugar rush gives 2x coins", Prices = { 2600 } },
}

return Upgrades
