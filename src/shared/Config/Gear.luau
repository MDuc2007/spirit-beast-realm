local rgb = Color3.fromRGB

-- Ring / Neck / Back là PHỤ KIỆN; Head / Body / Boots là TRANG BỊ.
local Slots = {
	{ Id = "Head", Name = "Helmet", Icon = "🪖", Main = "Health", Base = 6, Step = 4 },
	{ Id = "Body", Name = "Armor", Icon = "🛡️", Main = "Defense", Base = 8, Step = 7 },
	{ Id = "Boots", Name = "Boots", Icon = "🥾", Main = "Speed", Base = 3, Step = 1.2 },
	{ Id = "Ring", Name = "Ring", Icon = "💍", Main = "Crit", Base = 2, Step = 0.8, Accessory = true },
	{ Id = "Neck", Name = "Necklace", Icon = "📿", Main = "Damage", Base = 6, Step = 5, Accessory = true },
	{ Id = "Back", Name = "Wings", Icon = "🪽", Main = "Coins", Base = 8, Step = 5, Accessory = true },
}

-- Mỗi vùng rơi một bộ. Bonus3 / Bonus6: hiệu ứng khi mặc đủ 3 / 6 món cùng bộ.
local Sets = {
	{ Id = "traveler", Name = "Traveler", Zone = "meadow", A = rgb(120, 200, 110), B = rgb(150, 104, 62), C = rgb(255, 230, 120), Bonus3 = { Coins = 10 }, Bonus6 = { Damage = 12, Xp = 10 } },
	{ Id = "warden", Name = "Forest Guard", Zone = "forest", A = rgb(52, 128, 84), B = rgb(96, 66, 44), C = rgb(160, 255, 120), Bonus3 = { Health = 12 }, Bonus6 = { Damage = 18, Lifesteal = 1 } },
	{ Id = "sunking", Name = "Golden Sands", Zone = "desert", A = rgb(255, 200, 70), B = rgb(60, 84, 170), C = rgb(90, 240, 255), Bonus3 = { Coins = 20 }, Bonus6 = { Damage = 22, Luck = 20 } },
	{ Id = "frostlord", Name = "Frost King", Zone = "snow", A = rgb(180, 228, 255), B = rgb(66, 104, 190), C = rgb(130, 240, 255), Bonus3 = { Defense = 25 }, Bonus6 = { Damage = 28, Haste = 12 } },
	{ Id = "inferno", Name = "Inferno", Zone = "volcano", A = rgb(176, 40, 44), B = rgb(50, 32, 42), C = rgb(255, 150, 40), Bonus3 = { Damage = 15 }, Bonus6 = { Damage = 35, CritDmg = 40 } },
	{ Id = "galaxy", Name = "Galaxy", Zone = "crystal", A = rgb(104, 66, 210), B = rgb(34, 24, 74), C = rgb(120, 244, 255), Bonus3 = { Damage = 20, Crit = 5 }, Bonus6 = { Damage = 50, Lifesteal = 2, Haste = 15 } },
	{ Id = "plague", Name = "Plague", Zone = "swamp", A = rgb(98, 124, 84), B = rgb(58, 40, 74), C = rgb(176, 255, 96), Bonus3 = { Damage = 22, Health = 10 }, Bonus6 = { Damage = 55, Lifesteal = 3, CritDmg = 25 } },
	{ Id = "samurai", Name = "Samurai", Zone = "sakura", A = rgb(190, 44, 64), B = rgb(44, 38, 56), C = rgb(255, 178, 212), Bonus3 = { Damage = 24, Crit = 6 }, Bonus6 = { Damage = 60, CritDmg = 50, Haste = 10 } },
	{ Id = "tempest", Name = "Tempest", Zone = "thunder", A = rgb(70, 96, 176), B = rgb(200, 140, 82), C = rgb(255, 234, 96), Bonus3 = { Damage = 26, Haste = 10 }, Bonus6 = { Damage = 66, Haste = 15, Speed = 10 } },
	{ Id = "seraph", Name = "Seraph", Zone = "sky", A = rgb(246, 244, 252), B = rgb(222, 172, 72), C = rgb(130, 220, 255), Bonus3 = { Damage = 28, Defense = 30 }, Bonus6 = { Damage = 75, Lifesteal = 3, Crit = 8, Luck = 30 } },
}

-- Bộ riêng của các chế độ, không rơi ngoài thế giới. Mỗi món tự ghi Tier (bậc sức mạnh, tính như số thứ tự vùng).
local ModeSets = {
	{ Id = "delver", Name = "Delver", Mode = "dungeon", A = rgb(122, 92, 200), B = rgb(66, 58, 84), C = rgb(255, 196, 84), Bonus3 = { Coins = 25, Xp = 15 }, Bonus6 = { Damage = 26, Luck = 30, Speed = 8 } },
	{ Id = "titan", Name = "Titan", Mode = "raid", A = rgb(150, 156, 170), B = rgb(150, 44, 72), C = rgb(255, 92, 132), Bonus3 = { Health = 20, Defense = 25 }, Bonus6 = { Damage = 36, CritDmg = 30, Lifesteal = 1 } },
	{ Id = "skybound", Name = "Skybound", Mode = "tower", A = rgb(236, 244, 255), B = rgb(76, 132, 220), C = rgb(255, 224, 110), Bonus3 = { Haste = 10, Speed = 8 }, Bonus6 = { Damage = 32, Crit = 8, Haste = 10 } },
}

local Gear = {
	Slots = Slots,
	Sets = Sets,
	ModeSets = ModeSets,
	SlotById = {},
	SetById = {},
	RarityMult = { Common = 0.7, Uncommon = 0.85, Rare = 1, Epic = 1.25, Legendary = 1.6, Mythic = 2.1 },
	Subs = { Common = 0, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 4 },
	SubPool = { "Damage", "Health", "Defense", "Crit", "CritDmg", "Speed", "Haste", "Lifesteal", "Coins", "Xp", "Luck" },
	MaxLevel = 15,
	LevelBonus = 0.06,
	MaxStorage = 120,
	-- Đá nhận được khi phân giải
	Salvage = { Common = 1, Uncommon = 2, Rare = 5, Epic = 14, Legendary = 40, Mythic = 120 },
	-- Trọng số độ hiếm theo nguồn rơi
	Drop = {
		Normal = { Common = 60, Uncommon = 28, Rare = 10, Epic = 1.8, Legendary = 0.2 },
		Elite = { Uncommon = 50, Rare = 36, Epic = 12, Legendary = 1.9, Mythic = 0.1 },
		Boss = { Rare = 60, Epic = 32, Legendary = 7.3, Mythic = 0.7 },
	},
	DropChance = { Normal = 0.05, Elite = 0.5, Boss = 1 },
}

for i, slot in Slots do
	slot.Index = i
	Gear.SlotById[slot.Id] = slot
end
for i, set in Sets do
	set.Index = i
	Gear.SetById[set.Id] = set
end
for _, set: any in ModeSets do
	set.Index = 1
	Gear.SetById[set.Id] = set
end

return Gear
