local rgb = Color3.fromRGB

-- Nguồn: Cost = giá vàng, bán ở khu chợ của vùng Zone (Markets.luau). Merchant = giá ở Travelling Market. Boss = id trùm, chỉ rơi từ trùm đó (tỉ lệ ở Drops.luau). Quest = thưởng nhiệm vụ cốt truyện (trường Weapon trong Quests.luau).
-- Craft = vùng có bàn chế ra nó từ quặng (Craft.luau), kèm Value = giá trị để tính tiền chế và nâng cấp.
-- Raid = id raid (tỉ lệ ở Spoils.luau). Floor = tầng tháp phải qua lần đầu thì được tặng.
-- OreZone = vùng có quặng nâng cấp món này, chỉ ghi khi khác với cách tính ở Craft.weaponZone.
-- Short: tên ngắn để ghép với loại vũ khí của từng kiểu đánh.
-- Range tính bằng stud, Speed = số đòn mỗi giây, Targets = số mục tiêu tối đa mỗi đòn.
local List = {
	{ Id = "wood", Name = "Wooden Sword", Short = "Wooden", Level = 1, Zone = "meadow", Cost = 0, Damage = 12, Speed = 2.0, Range = 11, Targets = 2, Type = "sword", A = rgb(176, 122, 70), B = rgb(110, 72, 40), Rarity = "Common" },
	{ Id = "iron", Name = "Iron Sword", Short = "Iron", Level = 5, Zone = "meadow", Cost = 900, Damage = 26, Speed = 2.0, Range = 11.5, Targets = 2, Type = "sword", A = rgb(206, 214, 226), B = rgb(86, 92, 110), Rarity = "Common" },
	{ Id = "copperfang", Name = "Copper Fang", Short = "Copper", Level = 7, Craft = "meadow", Value = 2200, Damage = 40, Speed = 2.1, Range = 11.5, Targets = 2, Type = "sword", A = rgb(240, 140, 84), B = rgb(120, 66, 44), Rarity = "Uncommon" },
	{ Id = "axe", Name = "Lumber Axe", Short = "Lumber", Level = 11, Zone = "meadow", Cost = 6500, Damage = 62, Speed = 1.7, Range = 12, Targets = 3, Type = "axe", A = rgb(190, 204, 214), B = rgb(128, 78, 44), Rarity = "Uncommon" },
	{ Id = "amberblade", Name = "Royal Amber Blade", Short = "Amber", Level = 12, Craft = "meadow", Value = 8500, Damage = 84, Speed = 2.1, Range = 12, Targets = 3, Type = "greatsword", A = rgb(255, 190, 60), B = rgb(150, 84, 34), Glow = true, Rarity = "Rare" },
	{ Id = "royaljelly", Name = "Royal Jelly Blade", Short = "Royal Jelly", Level = 13, Boss = "slimeking", Damage = 96, Speed = 2.1, Range = 12, Targets = 3, Type = "greatsword", A = rgb(96, 206, 255), B = rgb(232, 168, 40), Glow = true, Rarity = "Rare" },
	{ Id = "thorn", Name = "Thornblade", Short = "Thorn", Level = 16, Zone = "forest", Cost = 17000, Damage = 84, Speed = 2.1, Range = 12, Targets = 3, Type = "sword", A = rgb(126, 220, 110), B = rgb(96, 62, 40), Rarity = "Uncommon" },
	{ Id = "jadekatana", Name = "Jade Katana", Short = "Jade", Level = 18, Craft = "forest", Value = 23000, Damage = 102, Speed = 2.3, Range = 12.5, Targets = 3, Type = "katana", A = rgb(104, 232, 148), B = rgb(40, 78, 62), Glow = true, Rarity = "Rare" },
	{ Id = "katana", Name = "Gale Katana", Short = "Gale", Level = 19, Quest = true, Value = 26000, Damage = 96, Speed = 2.3, Range = 12.5, Targets = 3, Type = "katana", A = rgb(150, 255, 190), B = rgb(34, 60, 52), Glow = true, Rarity = "Uncommon" },
	{ Id = "corsair", Name = "Corsair Cutlass", Short = "Corsair", Level = 22, Merchant = 24000, Damage = 128, Speed = 2.3, Range = 12.5, Targets = 3, Type = "katana", A = rgb(230, 236, 244), B = rgb(170, 40, 56), Glow = true, Rarity = "Rare" },
	{ Id = "colossusmaul", Name = "Colossus Maul", Short = "Colossus", Level = 24, Raid = "colossus", Damage = 158, Speed = 1.9, Range = 13, Targets = 5, Type = "hammer", A = rgb(150, 156, 160), B = rgb(64, 190, 140), Glow = true, Rarity = "Epic" },
	{ Id = "warden", Name = "Warden Axe", Short = "Warden", Level = 24, Zone = "forest", Cost = 46000, Damage = 142, Speed = 1.8, Range = 12.5, Targets = 4, Type = "axe", A = rgb(160, 236, 200), B = rgb(50, 92, 66), Glow = true, Rarity = "Rare" },
	{ Id = "heartscythe", Name = "Heartwood Scythe", Short = "Heartwood", Level = 27, Craft = "forest", Value = 66000, Damage = 172, Speed = 2.1, Range = 13, Targets = 4, Type = "scythe", A = rgb(200, 255, 110), B = rgb(104, 70, 44), Glow = true, Rarity = "Rare" },
	{ Id = "scimitar", Name = "Sun Scimitar", Short = "Sun", Level = 29, Zone = "desert", Cost = 80000, Damage = 165, Speed = 2.2, Range = 12.5, Targets = 3, Type = "katana", A = rgb(255, 206, 84), B = rgb(140, 70, 30), Glow = true, Rarity = "Rare" },
	{ Id = "elderbranch", Name = "Elder Branch", Short = "Elder", Level = 30, Boss = "elder", Damage = 192, Speed = 2.2, Range = 13, Targets = 4, Type = "scythe", A = rgb(140, 255, 120), B = rgb(92, 62, 42), Glow = true, Rarity = "Rare" },
	{ Id = "sungold", Name = "Sungold Saber", Short = "Sungold", Level = 33, Craft = "desert", Value = 130000, Damage = 212, Speed = 2.2, Range = 13, Targets = 4, Type = "katana", A = rgb(255, 222, 96), B = rgb(150, 80, 36), Glow = true, Rarity = "Rare" },
	{ Id = "dunefang", Name = "Dune Fang", Short = "Dune", Level = 38, Zone = "desert", Cost = 190000, Damage = 236, Speed = 2.2, Range = 13, Targets = 4, Type = "katana", A = rgb(120, 230, 220), B = rgb(196, 140, 60), Glow = true, Rarity = "Rare" },
	{ Id = "hammer", Name = "Pharaoh Hammer", Short = "Pharaoh", Level = 40, Quest = true, Value = 210000, Damage = 330, Speed = 1.6, Range = 13, Targets = 5, Type = "hammer", A = rgb(255, 196, 60), B = rgb(52, 72, 150), Rarity = "Rare" },
	{ Id = "skysaber", Name = "Skysaber", Short = "Sky", Level = 43, Floor = 15, Damage = 360, Speed = 2.2, Range = 13, Targets = 4, Type = "sword", A = rgb(200, 236, 255), B = rgb(74, 128, 216), Glow = true, Rarity = "Epic" },
	{ Id = "mirage", Name = "Mirage Blade", Short = "Mirage", Level = 46, Merchant = 380000, Damage = 392, Speed = 2.3, Range = 13.5, Targets = 4, Type = "sword", A = rgb(255, 190, 230), B = rgb(120, 70, 160), Glow = true, Rarity = "Epic" },
	{ Id = "rubyfang", Name = "Pharaoh Ruby Blade", Short = "Ruby", Level = 47, Craft = "desert", Value = 400000, Damage = 408, Speed = 2.2, Range = 13.5, Targets = 5, Type = "greatsword", A = rgb(255, 84, 104), B = rgb(226, 172, 60), Glow = true, Rarity = "Epic" },
	{ Id = "sunkhopesh", Name = "Undying Khopesh", Short = "Undying", Level = 50, Boss = "pharaoh", Damage = 440, Speed = 2.1, Range = 14, Targets = 5, Type = "katana", A = rgb(96, 240, 255), B = rgb(236, 178, 52), Glow = true, Rarity = "Epic" },
	{ Id = "frost", Name = "Frost Blade", Short = "Frost", Level = 51, Zone = "snow", Cost = 520000, Damage = 380, Speed = 2.2, Range = 13, Targets = 4, Type = "sword", A = rgb(140, 226, 255), B = rgb(64, 96, 180), Glow = true, Rarity = "Epic" },
	{ Id = "froststeel", Name = "Froststeel Axe", Short = "Froststeel", Level = 56, Craft = "snow", Value = 780000, Damage = 505, Speed = 2.0, Range = 13.5, Targets = 5, Type = "axe", A = rgb(176, 230, 255), B = rgb(70, 96, 150), Glow = true, Rarity = "Epic" },
	{ Id = "glacial", Name = "Glacial Greatsword", Short = "Glacial", Level = 62, Zone = "snow", Cost = 1150000, Damage = 590, Speed = 2.0, Range = 14, Targets = 5, Type = "greatsword", A = rgb(196, 240, 255), B = rgb(50, 84, 160), Glow = true, Rarity = "Epic" },
	{ Id = "scythe", Name = "Frost Scythe", Short = "Glacier", Level = 65, Quest = true, Value = 1300000, Damage = 620, Speed = 2.0, Range = 15, Targets = 6, Type = "scythe", A = rgb(170, 220, 255), B = rgb(40, 48, 90), Glow = true, Rarity = "Epic" },
	{ Id = "tidebreaker", Name = "Tidebreaker", Short = "Tide", Level = 70, Merchant = 1900000, Damage = 800, Speed = 2.0, Range = 14.5, Targets = 6, Type = "hammer", A = rgb(80, 200, 230), B = rgb(36, 70, 130), Glow = true, Rarity = "Legendary" },
	{ Id = "stormfang", Name = "Stormfang", Short = "Storm", Level = 72, Raid = "leviathan", Damage = 840, Speed = 2.3, Range = 14.5, Targets = 6, Type = "katana", A = rgb(255, 240, 120), B = rgb(44, 78, 156), Glow = true, Rarity = "Legendary" },
	{ Id = "sapphire", Name = "Winter Sapphire Sword", Short = "Sapphire", Level = 74, Craft = "snow", Value = 2300000, Damage = 880, Speed = 2.2, Range = 14.5, Targets = 6, Type = "sword", A = rgb(96, 146, 255), B = rgb(214, 232, 255), Glow = true, Rarity = "Legendary" },
	{ Id = "queenicicle", Name = "Queen's Icicle", Short = "Ice Queen", Level = 78, Boss = "icequeen", Damage = 960, Speed = 2.1, Range = 15, Targets = 6, Type = "sword", A = rgb(170, 236, 255), B = rgb(74, 116, 220), Glow = true, Rarity = "Legendary" },
	{ Id = "magma", Name = "Magma Greatsword", Short = "Magma", Level = 80, Zone = "volcano", Cost = 3000000, Damage = 980, Speed = 1.9, Range = 15, Targets = 6, Type = "greatsword", A = rgb(255, 112, 40), B = rgb(52, 38, 44), Glow = true, Rarity = "Legendary" },
	{ Id = "magmite", Name = "Magmite Hammer", Short = "Magmite", Level = 86, Craft = "volcano", Value = 4200000, Damage = 1190, Speed = 1.8, Range = 15, Targets = 7, Type = "hammer", A = rgb(255, 122, 46), B = rgb(58, 42, 48), Glow = true, Rarity = "Legendary" },
	{ Id = "obsidian", Name = "Obsidian Hammer", Short = "Obsidian", Level = 94, Zone = "volcano", Cost = 5600000, Damage = 1390, Speed = 1.8, Range = 15, Targets = 7, Type = "hammer", A = rgb(96, 78, 120), B = rgb(255, 120, 50), Glow = true, Rarity = "Legendary" },
	{ Id = "demon", Name = "Demon King Axe", Short = "Demon King", Level = 97, Quest = true, Value = 6500000, Damage = 1450, Speed = 1.8, Range = 15, Targets = 7, Type = "axe", A = rgb(255, 60, 70), B = rgb(44, 20, 36), Glow = true, Rarity = "Legendary" },
	{ Id = "sunpiercer", Name = "Sunpiercer", Short = "Sunpiercer", Level = 103, Floor = 35, Damage = 1680, Speed = 2.1, Range = 15.5, Targets = 7, Type = "greatsword", A = rgb(255, 224, 110), B = rgb(236, 244, 255), Glow = true, Rarity = "Legendary" },
	{ Id = "garnet", Name = "Dragon Garnet Blade", Short = "Garnet", Level = 106, Craft = "volcano", Value = 9000000, Damage = 1790, Speed = 2.1, Range = 15.5, Targets = 7, Type = "greatsword", A = rgb(238, 44, 80), B = rgb(255, 176, 70), Glow = true, Rarity = "Legendary" },
	{ Id = "dragonfang", Name = "Dragonfang", Short = "Dragonfang", Level = 110, Boss = "dragon", Damage = 1880, Speed = 2.1, Range = 16, Targets = 7, Type = "greatsword", A = rgb(255, 150, 50), B = rgb(120, 24, 36), Glow = true, Rarity = "Legendary" },
	{ Id = "starfall", Name = "Starfall Scythe", Short = "Starfall", Level = 112, Merchant = 11000000, Damage = 1920, Speed = 2.2, Range = 16, Targets = 7, Type = "scythe", A = rgb(255, 236, 150), B = rgb(60, 70, 190), Glow = true, Rarity = "Mythic" },
	{ Id = "void", Name = "Void Katana", Short = "Void", Level = 118, Zone = "crystal", Cost = 15000000, Damage = 1900, Speed = 2.4, Range = 16, Targets = 7, Type = "katana", A = rgb(190, 100, 255), B = rgb(26, 18, 52), Glow = true, Rarity = "Mythic" },
	{ Id = "astral", Name = "Astral Katana", Short = "Astral", Level = 126, Craft = "crystal", Value = 21000000, Damage = 2230, Speed = 2.4, Range = 16.5, Targets = 8, Type = "katana", A = rgb(200, 138, 255), B = rgb(54, 40, 120), Glow = true, Rarity = "Mythic" },
	{ Id = "nebula", Name = "Nebula Edge", Short = "Nebula", Level = 134, Zone = "crystal", Cost = 28000000, Damage = 2520, Speed = 2.3, Range = 16.5, Targets = 8, Type = "sword", A = rgb(255, 150, 240), B = rgb(60, 60, 170), Glow = true, Rarity = "Mythic" },
	{ Id = "galaxy", Name = "Galaxy Blade", Short = "Galaxy", Level = 145, Quest = true, Value = 40000000, Damage = 3100, Speed = 2.2, Range = 17, Targets = 10, Type = "greatsword", A = rgb(120, 236, 255), B = rgb(86, 40, 170), Glow = true, Rarity = "Mythic" },
	{ Id = "voiddiamond", Name = "Void Diamond Scythe", Short = "Void Diamond", Level = 152, Craft = "crystal", Value = 48000000, Damage = 3650, Speed = 2.3, Range = 17.5, Targets = 10, Type = "scythe", A = rgb(132, 248, 255), B = rgb(40, 26, 84), Glow = true, Rarity = "Mythic" },
	{ Id = "eclipse", Name = "Eclipse", Short = "Eclipse", Level = 158, Boss = "voidlord", Damage = 3950, Speed = 2.3, Range = 18, Targets = 10, Type = "scythe", A = rgb(206, 110, 255), B = rgb(30, 20, 70), Glow = true, Rarity = "Mythic" },
	{ Id = "worldender", Name = "Worldender", Short = "Worldender", Level = 160, Raid = "worldeater", OreZone = "crystal", Damage = 4400, Speed = 2.1, Range = 18, Targets = 10, Type = "axe", A = rgb(255, 84, 190), B = rgb(44, 26, 84), Glow = true, Rarity = "Mythic" },

	-- Bốn vùng cuối (cấp 155 – 330)
	{ Id = "bogcleaver", Name = "Bog Cleaver", Short = "Bog", Level = 163, Zone = "swamp", Cost = 45000000, Damage = 4000, Speed = 2.1, Range = 17.5, Targets = 10, Type = "axe", A = rgb(146, 190, 104), B = rgb(58, 52, 60), Glow = true, Rarity = "Mythic" },
	{ Id = "gravesteel", Name = "Gravesteel Greatsword", Short = "Gravesteel", Level = 170, Craft = "swamp", Value = 52000000, Damage = 4300, Speed = 2.1, Range = 18, Targets = 10, Type = "greatsword", A = rgb(150, 176, 178), B = rgb(44, 60, 58), Glow = true, Rarity = "Mythic" },
	{ Id = "heavensedge", Name = "Heaven's Edge", Short = "Heaven", Level = 175, Floor = 60, Value = 98415000, OreZone = "crystal", Damage = 4700, Speed = 2.3, Range = 18, Targets = 10, Type = "sword", A = rgb(255, 250, 214), B = rgb(96, 150, 255), Glow = true, Rarity = "Mythic" },
	{ Id = "plaguescythe", Name = "Plague Scythe", Short = "Plague", Level = 182, Zone = "swamp", Cost = 58000000, Damage = 4650, Speed = 2.2, Range = 18, Targets = 10, Type = "scythe", A = rgb(190, 236, 90), B = rgb(84, 52, 110), Glow = true, Rarity = "Mythic" },
	{ Id = "gravewarden", Name = "Gravewarden Hammer", Short = "Gravewarden", Level = 190, Quest = true, Value = 62000000, Damage = 5000, Speed = 2.0, Range = 18, Targets = 10, Type = "hammer", A = rgb(120, 236, 190), B = rgb(56, 60, 76), Glow = true, Rarity = "Mythic" },
	{ Id = "emeraldcurse", Name = "Cursed Emerald Katana", Short = "Cursed Emerald", Level = 196, Craft = "swamp", Value = 68000000, Damage = 5250, Speed = 2.4, Range = 18, Targets = 10, Type = "katana", A = rgb(60, 226, 130), B = rgb(40, 30, 54), Glow = true, Rarity = "Mythic" },
	{ Id = "moonshadow", Name = "Moonshadow", Short = "Moonshadow", Level = 200, Merchant = 70000000, Damage = 5350, Speed = 2.3, Range = 18, Targets = 10, Type = "katana", A = rgb(206, 220, 255), B = rgb(44, 40, 92), Glow = true, Rarity = "Mythic" },
	{ Id = "witchsickle", Name = "Witch's Sickle", Short = "Witch", Level = 202, Boss = "mirewitch", Damage = 5500, Speed = 2.3, Range = 18, Targets = 10, Type = "scythe", A = rgb(170, 255, 90), B = rgb(74, 40, 100), Glow = true, Rarity = "Mythic" },
	{ Id = "sakurablade", Name = "Sakura Katana", Short = "Sakura", Level = 206, Zone = "sakura", Cost = 74000000, Damage = 5450, Speed = 2.4, Range = 18, Targets = 10, Type = "katana", A = rgb(255, 176, 210), B = rgb(92, 44, 62), Glow = true, Rarity = "Mythic" },
	{ Id = "petalsteel", Name = "Petalsteel Odachi", Short = "Petalsteel", Level = 214, Craft = "sakura", Value = 82000000, Damage = 5900, Speed = 2.2, Range = 18.5, Targets = 10, Type = "greatsword", A = rgb(255, 206, 222), B = rgb(136, 40, 66), Glow = true, Rarity = "Mythic" },
	{ Id = "lanternscythe", Name = "Lantern Scythe", Short = "Lantern", Level = 222, Zone = "sakura", Cost = 92000000, Damage = 6300, Speed = 2.2, Range = 18.5, Targets = 10, Type = "scythe", A = rgb(255, 120, 84), B = rgb(66, 40, 50), Glow = true, Rarity = "Mythic" },
	{ Id = "skyrender", Name = "Skyrender", Short = "Skyrender", Level = 230, Floor = 80, Damage = 7000, Speed = 2.3, Range = 18.5, Targets = 10, Type = "greatsword", A = rgb(190, 232, 255), B = rgb(60, 84, 190), Glow = true, Rarity = "Mythic" },
	{ Id = "onikanabo", Name = "Oni Kanabo", Short = "Oni", Level = 232, Quest = true, Value = 98000000, Damage = 6900, Speed = 2.0, Range = 18.5, Targets = 10, Type = "hammer", A = rgb(226, 62, 60), B = rgb(70, 46, 44), Glow = true, Rarity = "Mythic" },
	{ Id = "blossomruby", Name = "Blossom Ruby Blade", Short = "Blossom Ruby", Level = 237, Craft = "sakura", Value = 106000000, Damage = 7200, Speed = 2.3, Range = 18.5, Targets = 10, Type = "sword", A = rgb(255, 72, 124), B = rgb(255, 214, 226), Glow = true, Rarity = "Mythic" },
	{ Id = "shogunoath", Name = "Shogun's Oath", Short = "Shogun", Level = 243, Boss = "shogun", Damage = 7550, Speed = 2.4, Range = 18.5, Targets = 10, Type = "katana", A = rgb(222, 40, 62), B = rgb(40, 32, 50), Glow = true, Rarity = "Mythic" },
	{ Id = "voltaxe", Name = "Volt Axe", Short = "Volt", Level = 249, Zone = "thunder", Cost = 115000000, Damage = 8100, Speed = 2.1, Range = 18.5, Targets = 10, Type = "axe", A = rgb(255, 226, 92), B = rgb(66, 80, 130), Glow = true, Rarity = "Mythic" },
	{ Id = "voltaic", Name = "Voltaic Saber", Short = "Voltaic", Level = 257, Craft = "thunder", Value = 126000000, Damage = 8600, Speed = 2.4, Range = 19, Targets = 10, Type = "katana", A = rgb(130, 226, 255), B = rgb(62, 74, 128), Glow = true, Rarity = "Mythic" },
	{ Id = "tempesthammer", Name = "Tempest Hammer", Short = "Tempest", Level = 268, Zone = "thunder", Cost = 140000000, Damage = 9300, Speed = 2.0, Range = 19, Targets = 10, Type = "hammer", A = rgb(110, 150, 236), B = rgb(206, 146, 84), Glow = true, Rarity = "Mythic" },
	{ Id = "comet", Name = "Comet Edge", Short = "Comet", Level = 270, Merchant = 145000000, Damage = 9500, Speed = 2.3, Range = 19, Targets = 10, Type = "sword", A = rgb(150, 220, 255), B = rgb(70, 60, 160), Glow = true, Rarity = "Mythic" },
	{ Id = "djinnfang", Name = "Djinn's Scimitar", Short = "Djinn", Level = 276, Quest = true, Value = 150000000, Damage = 9600, Speed = 2.4, Range = 19, Targets = 10, Type = "katana", A = rgb(126, 170, 255), B = rgb(220, 160, 80), Glow = true, Rarity = "Mythic" },
	{ Id = "stormtopaz", Name = "Storm Topaz Greatsword", Short = "Storm Topaz", Level = 282, Craft = "thunder", Value = 160000000, Damage = 9950, Speed = 2.2, Range = 19, Targets = 10, Type = "greatsword", A = rgb(255, 206, 70), B = rgb(48, 62, 120), Glow = true, Rarity = "Mythic" },
	{ Id = "roctalon", Name = "Roc Talon", Short = "Roc", Level = 288, Boss = "thunderroc", Damage = 10350, Speed = 2.3, Range = 19, Targets = 10, Type = "scythe", A = rgb(150, 240, 255), B = rgb(52, 66, 122), Glow = true, Rarity = "Mythic" },
	{ Id = "halosword", Name = "Halo Sword", Short = "Halo", Level = 293, Zone = "sky", Cost = 170000000, Damage = 10100, Speed = 2.3, Range = 19, Targets = 10, Type = "sword", A = rgb(255, 246, 214), B = rgb(222, 172, 70), Glow = true, Rarity = "Mythic" },
	{ Id = "starward", Name = "Starward", Short = "Starward", Level = 295, Floor = 100, Damage = 10900, Speed = 2.3, Range = 19, Targets = 10, Type = "katana", A = rgb(186, 206, 255), B = rgb(250, 214, 120), Glow = true, Rarity = "Mythic" },
	{ Id = "halosteel", Name = "Halosteel Greatsword", Short = "Halosteel", Level = 300, Craft = "sky", Value = 185000000, Damage = 10650, Speed = 2.2, Range = 19.5, Targets = 10, Type = "greatsword", A = rgb(244, 236, 206), B = rgb(96, 140, 220), Glow = true, Rarity = "Mythic" },
	{ Id = "dawnkatana", Name = "Dawn Katana", Short = "Dawn", Level = 310, Zone = "sky", Cost = 200000000, Damage = 11100, Speed = 2.3, Range = 19.5, Targets = 10, Type = "katana", A = rgb(255, 206, 130), B = rgb(240, 240, 252), Glow = true, Rarity = "Mythic" },
	{ Id = "templarvow", Name = "Templar's Vow", Short = "Templar", Level = 318, Quest = true, Value = 212000000, Damage = 11900, Speed = 2.2, Range = 19.5, Targets = 10, Type = "hammer", A = rgb(255, 226, 120), B = rgb(82, 124, 206), Glow = true, Rarity = "Mythic" },
	{ Id = "seraphopal", Name = "Seraph Opal Scythe", Short = "Seraph Opal", Level = 324, Craft = "sky", Value = 225000000, Damage = 12500, Speed = 2.3, Range = 20, Targets = 10, Type = "scythe", A = rgb(206, 244, 255), B = rgb(236, 196, 110), Glow = true, Rarity = "Mythic" },
	{ Id = "archonedge", Name = "Archon's Judgement", Short = "Archon", Level = 330, Boss = "archon", Damage = 13200, Speed = 2.3, Range = 20, Targets = 10, Type = "greatsword", A = rgb(255, 244, 170), B = rgb(214, 164, 60), Glow = true, Rarity = "Mythic" },
}

local ById, ByBoss, ByRaid, ByFloor = {}, {}, {}, {}
local ByZone, ByCraft = {} :: { [string]: { any } }, {} :: { [string]: { any } }
local value = 0
for index, def in List do
	def.Index = index
	-- giá trị dùng để tính tiền nâng cấp; vũ khí trùm lấy theo món đứng trước nó
	if def.Craft then
		-- chế từ quặng: Value ghi sẵn
	elseif def.Merchant then
		def.Value = def.Merchant
	else
		value = math.max(300, def.Cost or def.Value or value * 1.35)
		def.Value = value
	end
	ById[def.Id] = def
	if def.Zone then
		ByZone[def.Zone] = ByZone[def.Zone] or {}
		table.insert(ByZone[def.Zone], def)
	end
	if def.Craft then
		ByCraft[def.Craft] = ByCraft[def.Craft] or {}
		table.insert(ByCraft[def.Craft], def)
	end
	if def.Boss then
		ByBoss[def.Boss] = def
	elseif def.Raid then
		ByRaid[def.Raid] = def
	elseif def.Floor then
		ByFloor[def.Floor] = def
	end
end

return {
	List = List,
	ById = ById,
	ByBoss = ByBoss,
	ByRaid = ByRaid,
	ByFloor = ByFloor,
	ByZone = ByZone, -- vũ khí bán ở khu chợ của từng vùng
	ByCraft = ByCraft, -- vũ khí chế từ quặng của từng vùng (Config/Craft)
	-- Nâng cấp
	MaxLevel = 15,
	LevelBonus = 0.05, -- mỗi cấp +5% sát thương của vũ khí
	CoinRate = 0.012, -- cấp n tốn CoinRate * giá trị * n^1.3 vàng
	CoreFrom = 6, -- từ cấp này trở đi cần thêm Boss Core (rơi từ trùm, thưởng săn quái)
	-- Mốc đổi hào quang trên vũ khí
	Glow = { 5, 10, 15 },
}
