--[[
	Gacha chỉ dùng kim cương / vé kiếm được trong game.
	Nếu sau này bán kim cương bằng Robux: phải tuân thủ chính sách "paid random items" của Roblox
	(công bố tỉ lệ trước khi mua + kiểm tra PolicyService:GetPolicyInfoForPlayerAsync).
]]
return {
	Order = { "hero", "gear" },
	hero = {
		Id = "hero", Name = "Hero Summon", Icon = "🌟", Desc = "Summon new heroes. Duplicates raise their stars.",
		Cost = 100, Ticket = "heroticket",
		Rates = { { "Rare", 74 }, { "Epic", 20.5 }, { "Legendary", 5 }, { "Mythic", 0.5 } },
		SoftPity = { Every = 10, Rarity = "Epic" },
		HardPity = { Every = 60, Rarity = "Legendary" },
	},
	gear = {
		Id = "gear", Name = "Divine Forge", Icon = "🛡️", Desc = "Each island's market has its own forge. Pull there to get that island's gear set.",
		Cost = 60, Ticket = "gearticket",
		Rates = { { "Uncommon", 55 }, { "Rare", 32 }, { "Epic", 11 }, { "Legendary", 1.8 }, { "Mythic", 0.2 } },
		SoftPity = { Every = 10, Rarity = "Epic" },
		HardPity = { Every = 50, Rarity = "Legendary" },
	},
	MultiCount = 10,
	MultiDiscount = 0.9,
}
