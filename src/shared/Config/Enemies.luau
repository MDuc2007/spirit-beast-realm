local BossSkills = require(script.Parent.BossSkills)
local Raids = require(script.Parent.Raids)

local rgb = Color3.fromRGB

-- Shape: kiểu dựng model (xem Models/EnemyModels). A/B/C: màu chính / phụ / phát sáng.
local List = {
	-- Đồng Cỏ Xanh
	{ Id = "slime", Zone = "meadow", Name = "Green Slime", Level = 1, Shape = "slime", Scale = 1, A = rgb(96, 220, 120), B = rgb(60, 170, 92), C = rgb(210, 255, 220), Count = 9 },
	{ Id = "mushroom", Zone = "meadow", Name = "Hopping Mushroom", Level = 4, Shape = "mushroom", Scale = 1, A = rgb(232, 72, 72), B = rgb(255, 236, 208), C = rgb(255, 255, 255), Count = 8 },
	{ Id = "bee", Zone = "meadow", Name = "Angry Bee", Level = 8, Shape = "flyer", Scale = 0.9, A = rgb(255, 200, 46), B = rgb(52, 42, 40), C = rgb(220, 240, 255), Count = 7 },
	{ Id = "beetle", Zone = "meadow", Name = "Grass Beetle", Level = 11, Shape = "crab", Scale = 0.9, A = rgb(70, 150, 90), B = rgb(44, 92, 66), C = rgb(255, 230, 90), Count = 6 },
	{ Id = "slimeking", Zone = "meadow", Name = "King Slime", Level = 13, Shape = "slime", Scale = 3.4, A = rgb(72, 190, 255), B = rgb(40, 120, 220), C = rgb(255, 214, 72), Boss = true, Crown = true, Pet = "b_slime" },
	-- Rừng Cổ Thụ
	{ Id = "wolf", Zone = "forest", Name = "Forest Wolf", Level = 13, Shape = "beast", Scale = 1.1, A = rgb(112, 116, 132), B = rgb(72, 74, 90), C = rgb(255, 220, 90), Count = 9 },
	{ Id = "goblin", Zone = "forest", Name = "Goblin", Level = 18, Shape = "humanoid", Scale = 1, A = rgb(106, 176, 76), B = rgb(122, 78, 48), C = rgb(255, 90, 70), Count = 8 },
	{ Id = "treant", Zone = "forest", Name = "Treant", Level = 24, Shape = "golem", Scale = 1.15, A = rgb(116, 82, 52), B = rgb(66, 140, 64), C = rgb(170, 255, 110), Count = 6 },
	{ Id = "spider", Zone = "forest", Name = "Venom Spider", Level = 27, Shape = "crab", Scale = 1.15, A = rgb(74, 52, 92), B = rgb(44, 32, 58), C = rgb(150, 255, 80), Count = 6 },
	{ Id = "elder", Zone = "forest", Name = "Elder Treant", Level = 30, Shape = "golem", Scale = 3.1, A = rgb(122, 86, 58), B = rgb(44, 118, 70), C = rgb(140, 255, 120), Boss = true, Horns = true, Pet = "b_elder" },
	-- Sa Mạc Vàng
	{ Id = "scorpion", Zone = "desert", Name = "Sand Scorpion", Level = 30, Shape = "crab", Scale = 1.1, A = rgb(206, 134, 56), B = rgb(150, 84, 40), C = rgb(255, 80, 60), Count = 9 },
	{ Id = "mummy", Zone = "desert", Name = "Mummy", Level = 36, Shape = "humanoid", Scale = 1.1, A = rgb(226, 212, 172), B = rgb(188, 168, 120), C = rgb(90, 255, 220), Count = 8 },
	{ Id = "sandgolem", Zone = "desert", Name = "Sand Golem", Level = 43, Shape = "golem", Scale = 1.3, A = rgb(218, 176, 104), B = rgb(170, 124, 68), C = rgb(255, 190, 60), Count = 6 },
	{ Id = "vulture", Zone = "desert", Name = "Vulture", Level = 47, Shape = "flyer", Scale = 1.2, A = rgb(110, 78, 62), B = rgb(232, 206, 170), C = rgb(255, 150, 60), Count = 6 },
	{ Id = "pharaoh", Zone = "desert", Name = "Undying Pharaoh", Level = 50, Shape = "humanoid", Scale = 3.2, A = rgb(66, 86, 170), B = rgb(255, 200, 62), C = rgb(90, 240, 255), Boss = true, Crown = true, Pet = "b_pharaoh" },
	-- Băng Nguyên
	{ Id = "icewolf", Zone = "snow", Name = "Snow Wolf", Level = 50, Shape = "beast", Scale = 1.25, A = rgb(232, 242, 255), B = rgb(150, 186, 226), C = rgb(80, 200, 255), Count = 9 },
	{ Id = "yeti", Zone = "snow", Name = "Yeti", Level = 58, Shape = "golem", Scale = 1.4, A = rgb(240, 246, 255), B = rgb(120, 160, 210), C = rgb(90, 210, 255), Count = 7 },
	{ Id = "icespirit", Zone = "snow", Name = "Ice Spirit", Level = 67, Shape = "spirit", Scale = 1.2, A = rgb(150, 220, 255), B = rgb(90, 160, 240), C = rgb(220, 250, 255), Count = 6 },
	{ Id = "frostslime", Zone = "snow", Name = "Frost Slime", Level = 73, Shape = "slime", Scale = 1.5, A = rgb(130, 220, 255), B = rgb(70, 150, 230), C = rgb(255, 255, 255), Count = 6 },
	{ Id = "icequeen", Zone = "snow", Name = "Ice Queen", Level = 78, Shape = "spirit", Scale = 3.2, A = rgb(190, 232, 255), B = rgb(70, 130, 230), C = rgb(150, 240, 255), Boss = true, Crown = true, Pet = "b_queen" },
	-- Hỏa Diệm Sơn
	{ Id = "firebat", Zone = "volcano", Name = "Fire Bat", Level = 78, Shape = "flyer", Scale = 1.2, A = rgb(96, 34, 44), B = rgb(255, 110, 40), C = rgb(255, 196, 60), Count = 9 },
	{ Id = "magmagolem", Zone = "volcano", Name = "Magma Golem", Level = 88, Shape = "golem", Scale = 1.45, A = rgb(58, 46, 52), B = rgb(255, 92, 30), C = rgb(255, 180, 50), Count = 7 },
	{ Id = "demon", Zone = "volcano", Name = "Fire Demon", Level = 98, Shape = "humanoid", Scale = 1.35, A = rgb(190, 44, 44), B = rgb(60, 26, 38), C = rgb(255, 200, 60), Horns = true, Count = 6 },
	{ Id = "hellhound", Zone = "volcano", Name = "Cerberus", Level = 105, Shape = "beast", Scale = 1.7, A = rgb(66, 34, 44), B = rgb(255, 96, 36), C = rgb(255, 210, 70), Horns = true, Count = 5 },
	{ Id = "dragon", Zone = "volcano", Name = "Demon Dragon", Level = 110, Shape = "dragon", Scale = 2.7, A = rgb(140, 28, 40), B = rgb(255, 122, 40), C = rgb(255, 220, 80), Boss = true, Horns = true, Pet = "b_dragon" },
	-- Vực Pha Lê
	{ Id = "shade", Zone = "crystal", Name = "Shade", Level = 110, Shape = "spirit", Scale = 1.3, A = rgb(92, 62, 160), B = rgb(50, 32, 96), C = rgb(220, 130, 255), Count = 9 },
	{ Id = "voidknight", Zone = "crystal", Name = "Void Knight", Level = 125, Shape = "humanoid", Scale = 1.4, A = rgb(66, 52, 116), B = rgb(30, 24, 60), C = rgb(120, 230, 255), Horns = true, Count = 7 },
	{ Id = "crystalgolem", Zone = "crystal", Name = "Crystal Golem", Level = 140, Shape = "golem", Scale = 1.6, A = rgb(130, 90, 200), B = rgb(232, 140, 255), C = rgb(130, 240, 255), Count = 6 },
	{ Id = "voideye", Zone = "crystal", Name = "Void Eye", Level = 152, Shape = "eye", Scale = 1.5, A = rgb(240, 230, 255), B = rgb(120, 60, 200), C = rgb(120, 240, 255), Count = 6 },
	{ Id = "voidlord", Zone = "crystal", Name = "Void Lord", Level = 158, Shape = "dragon", Scale = 3.1, A = rgb(62, 38, 128), B = rgb(200, 90, 255), C = rgb(110, 240, 255), Boss = true, Crown = true, Horns = true, Pet = "b_void" },
	-- Đầm Lầy Ma Ám
	{ Id = "bogzombie", Zone = "swamp", Name = "Bog Zombie", Level = 158, Shape = "humanoid", Scale = 1.35, A = rgb(112, 142, 92), B = rgb(74, 62, 70), C = rgb(176, 255, 96), Count = 9 },
	{ Id = "willowisp", Zone = "swamp", Name = "Will-o'-Wisp", Level = 170, Shape = "spirit", Scale = 1.3, A = rgb(96, 226, 190), B = rgb(30, 70, 78), C = rgb(200, 255, 170), Count = 7 },
	{ Id = "plaguetoad", Zone = "swamp", Name = "Plague Toad", Level = 182, Shape = "beast", Scale = 1.6, A = rgb(110, 128, 66), B = rgb(196, 186, 120), C = rgb(206, 96, 255), Count = 6 },
	{ Id = "graveknight", Zone = "swamp", Name = "Grave Knight", Level = 194, Shape = "humanoid", Scale = 1.5, A = rgb(82, 96, 104), B = rgb(44, 48, 60), C = rgb(120, 255, 190), Count = 6 },
	{ Id = "mirewitch", Zone = "swamp", Name = "Mire Witch", Level = 202, Shape = "spirit", Scale = 3.2, A = rgb(62, 92, 80), B = rgb(92, 52, 120), C = rgb(170, 255, 90), Boss = true, Pet = "b_witch" },
	-- Đế Quốc Anh Đào
	{ Id = "ashigaru", Zone = "sakura", Name = "Lost Ashigaru", Level = 204, Shape = "humanoid", Scale = 1.4, A = rgb(176, 52, 60), B = rgb(52, 46, 66), C = rgb(255, 206, 120), Count = 9 },
	{ Id = "kitsune", Zone = "sakura", Name = "Kitsune", Level = 214, Shape = "beast", Scale = 1.45, A = rgb(250, 244, 248), B = rgb(232, 96, 124), C = rgb(255, 166, 220), Count = 7 },
	{ Id = "lanternyokai", Zone = "sakura", Name = "Lantern Yokai", Level = 226, Shape = "spirit", Scale = 1.4, A = rgb(238, 86, 70), B = rgb(62, 40, 52), C = rgb(255, 216, 110), Count = 6 },
	{ Id = "oni", Zone = "sakura", Name = "Red Oni", Level = 237, Shape = "golem", Scale = 1.65, A = rgb(214, 58, 58), B = rgb(92, 58, 44), C = rgb(255, 214, 84), Horns = true, Count = 6 },
	{ Id = "shogun", Zone = "sakura", Name = "Crimson Shogun", Level = 243, Shape = "humanoid", Scale = 3.4, A = rgb(168, 30, 50), B = rgb(38, 32, 48), C = rgb(255, 190, 214), Boss = true, Horns = true, Pet = "b_shogun" },
	-- Cao Nguyên Sấm Sét
	{ Id = "stormhawk", Zone = "thunder", Name = "Storm Hawk", Level = 246, Shape = "flyer", Scale = 1.5, A = rgb(74, 96, 150), B = rgb(222, 232, 250), C = rgb(255, 232, 96), Count = 9 },
	{ Id = "voltram", Zone = "thunder", Name = "Volt Ram", Level = 257, Shape = "beast", Scale = 1.7, A = rgb(206, 212, 228), B = rgb(74, 84, 112), C = rgb(255, 226, 80), Horns = true, Count = 7 },
	{ Id = "stormdjinn", Zone = "thunder", Name = "Storm Djinn", Level = 269, Shape = "spirit", Scale = 1.5, A = rgb(92, 128, 214), B = rgb(206, 146, 84), C = rgb(150, 236, 255), Count = 6 },
	{ Id = "runegolem", Zone = "thunder", Name = "Rune Golem", Level = 281, Shape = "golem", Scale = 1.75, A = rgb(96, 106, 130), B = rgb(184, 122, 76), C = rgb(255, 236, 110), Count = 6 },
	{ Id = "thunderroc", Zone = "thunder", Name = "Thunder Roc", Level = 288, Shape = "flyer", Scale = 3.6, A = rgb(52, 66, 122), B = rgb(238, 192, 84), C = rgb(150, 240, 255), Boss = true, Crown = true, Pet = "b_roc" },
	-- Thánh Địa Trên Mây
	{ Id = "skysentry", Zone = "sky", Name = "Sky Sentry", Level = 290, Shape = "flyer", Scale = 1.5, A = rgb(246, 244, 250), B = rgb(236, 190, 84), C = rgb(130, 220, 255), Count = 9 },
	{ Id = "templar", Zone = "sky", Name = "Sky Templar", Level = 302, Shape = "humanoid", Scale = 1.5, A = rgb(238, 240, 250), B = rgb(82, 124, 206), C = rgb(255, 226, 120), Count = 7 },
	{ Id = "sunlion", Zone = "sky", Name = "Sun Lion", Level = 314, Shape = "beast", Scale = 1.85, A = rgb(255, 236, 196), B = rgb(240, 170, 60), C = rgb(255, 250, 170), Count = 6 },
	{ Id = "seraphorb", Zone = "sky", Name = "Seraph Orb", Level = 325, Shape = "eye", Scale = 1.6, A = rgb(255, 250, 240), B = rgb(240, 196, 92), C = rgb(120, 210, 255), Count = 6 },
	{ Id = "archon", Zone = "sky", Name = "Fallen Archon", Level = 330, Shape = "spirit", Scale = 3.4, A = rgb(244, 240, 252), B = rgb(216, 164, 60), C = rgb(255, 240, 150), Boss = true, Crown = true, Pet = "b_archon" },
}

local ById, ByZone = {}, {}
for _, def in List do
	ById[def.Id] = def
	ByZone[def.Zone] = ByZone[def.Zone] or {}
	table.insert(ByZone[def.Zone], def)
end

-- Quái tinh anh: xuất hiện ngẫu nhiên khi hồi sinh
-- Quái chỉ xuất hiện trong sự kiện: không nằm trong List/ByZone, cấp và vùng gán lúc sinh
local Golden: any = {
	Id = "goldslime", Zone = "meadow", Name = "Golden Slime", Level = 1, Shape = "slime", Scale = 1.3, Crown = true, Element = "Neutral",
	A = rgb(255, 206, 52), B = rgb(226, 150, 24), C = rgb(255, 250, 190), Count = 0,
}
ById[Golden.Id] = Golden
-- Trùm raid và pha lê khiên: chỉ có trong phòng raid
for _, raid in Raids.List do
	ById[raid.Boss.Id] = raid.Boss
end
ById[Raids.Crystal.Id] = Raids.Crystal
-- Tay sai do chiêu của trùm gọi ra
for _, def in BossSkills.Minions do
	ById[def.Id] = def
end

local Elite = { Chance = 0.07, Scale = 1.45, Hp = 4, Damage = 1.5, Reward = 5 }

return { List = List, ById = ById, ByZone = ByZone, Elite = Elite, Golden = Golden }
