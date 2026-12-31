local rgb = Color3.fromRGB

return {
	Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" },
	Common = { Rank = 1, Name = "Common", Color = rgb(168, 180, 200), Dark = rgb(82, 92, 116) },
	Uncommon = { Rank = 2, Name = "Uncommon", Color = rgb(104, 222, 122), Dark = rgb(30, 112, 74) },
	Rare = { Rank = 3, Name = "Rare", Color = rgb(78, 168, 255), Dark = rgb(26, 72, 164) },
	Epic = { Rank = 4, Name = "Epic", Color = rgb(190, 108, 255), Dark = rgb(92, 38, 164) },
	Legendary = { Rank = 5, Name = "Legendary", Color = rgb(255, 186, 52), Dark = rgb(174, 84, 14) },
	Mythic = { Rank = 6, Name = "Mythic", Color = rgb(255, 84, 138), Dark = rgb(150, 20, 92) },
}
