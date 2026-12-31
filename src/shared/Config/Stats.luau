-- Mọi chỉ số cộng thêm (từ nhân vật, trang bị, phụ kiện, pet...) đều dùng chung các khoá này. Đơn vị: %.
return {
	Order = { "Damage", "Health", "Defense", "Crit", "CritDmg", "Speed", "Haste", "Lifesteal", "Coins", "Xp", "Luck" },
	Damage = { Name = "Damage", Icon = "⚔️", Base = 4 },
	Health = { Name = "HP", Icon = "❤️", Base = 5 },
	Defense = { Name = "Armor", Icon = "🛡️", Base = 6 }, -- điểm giáp, giảm = giáp / (giáp + 100)
	Crit = { Name = "Crit Rate", Icon = "🎯", Base = 1.5 },
	CritDmg = { Name = "Crit Damage", Icon = "💢", Base = 6 },
	Speed = { Name = "Speed", Icon = "👟", Base = 1.5 },
	Haste = { Name = "Cooldown", Icon = "⏱️", Base = 2 },
	Lifesteal = { Name = "Lifesteal", Icon = "🩸", Base = 0.4 },
	Coins = { Name = "Coins", Icon = "💰", Base = 4 },
	Xp = { Name = "XP", Icon = "📘", Base = 3 },
	Luck = { Name = "Luck", Icon = "🍀", Base = 3 },

	-- 4 chỉ số người chơi tự cộng điểm
	Player = {
		{ Id = "Power", Name = "Power", Icon = "⚔️", Desc = "+3.5% base damage per point", Color = Color3.fromRGB(255, 92, 92) },
		{ Id = "Vitality", Name = "Vitality", Icon = "❤️", Desc = "+16 HP per point", Color = Color3.fromRGB(96, 220, 120) },
		{ Id = "Agility", Name = "Agility", Icon = "⚡", Desc = "+0.2% crit rate, +speed", Color = Color3.fromRGB(90, 190, 255) },
		{ Id = "Luck", Name = "Fortune", Icon = "🍀", Desc = "+0.5% coins, +0.4% luck", Color = Color3.fromRGB(255, 200, 70) },
	},
}
