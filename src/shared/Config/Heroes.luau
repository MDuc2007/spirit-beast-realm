local rgb = Color3.fromRGB

--[[
	Ult.Pattern:
	  nova  = nổ quanh người (Range, Hits)      beam = luồng thẳng (Range, Width, Hits)
	  rain  = mưa đòn vào vùng trước mặt        buff = tăng sát thương (Bonus, Duration)
	  heal  = hồi máu bản thân và đồng đội quanh đó (Heal = % máu), có thể kèm Mult để gây sát thương
	Element: xem Elements.luau. Style: kiểu đánh thường, xem Styles.luau. 3 chiêu riêng: xem Skills.luau
	Path: lối đánh khởi đầu để người mới chọn. Bars: Damage, Range, Crowd (0-5) trên màn chọn.
	Look: hình dáng và màu trang phục, xem Models/HeroModels. Eyes / Brow / Mouth chọn nét mặt trong bảng EYES, BROWS, MOUTHS
]]
local List = {
	{
		Id = "novice", Name = "Rookie", Title = "Young swordsman", Path = "Sword", Bars = { 4, 1, 3 }, Rarity = "Common", Element = "Neutral", Style = "sword", Stats = { Xp = 5 },
		Ult = { Name = "Burst", Desc = "Release all your power at once.", Icon = "💫", Pattern = "nova", Mult = 5, Range = 18, Hits = 1, Cooldown = 18, Color = rgb(255, 230, 120) },
		Skin = rgb(255, 214, 176), Shirt = rgb(255, 214, 176), Pants = rgb(38, 42, 74), A = rgb(255, 214, 90),
		Look = { Eye = rgb(58, 132, 255), Eyes = "bright", Brow = "thick", Mouth = "open", HairColor = rgb(112, 68, 42), HairTip = rgb(176, 112, 62), Main = rgb(52, 118, 236), Sub = rgb(246, 240, 228), Trim = rgb(255, 214, 90), Scarf = rgb(222, 54, 52), Cloth = rgb(62, 74, 122), Leather = rgb(122, 76, 46) },
	},
	{
		Id = "archer", Name = "Robin", Title = "Young archer", Path = "Bow", Bars = { 4, 5, 1 }, Rarity = "Common", Element = "Wind", Style = "archer", Stats = { Xp = 5 },
		Ult = { Name = "Storm Arrow", Desc = "One giant arrow tears through everything.", Icon = "🏹", Pattern = "beam", Mult = 2.5, Range = 95, Width = 13, Hits = 2, Cooldown = 18, Ammo = "arrow", Color = rgb(130, 255, 190) },
		Skin = rgb(255, 216, 180), Shirt = rgb(238, 226, 200), Pants = rgb(54, 38, 44), A = rgb(255, 206, 92),
		Look = { Eye = rgb(52, 176, 92), Eyes = "bright", Brow = "high", Mouth = "fang", HairColor = rgb(226, 112, 44), HairTip = rgb(255, 176, 92), Main = rgb(66, 142, 70), Sub = rgb(244, 232, 206), Trim = rgb(222, 178, 104), Leather = rgb(124, 76, 48), Plume = rgb(232, 60, 56) },
	},
	{
		Id = "wizard", Name = "Nova", Title = "Young mage", Path = "Magic", Bars = { 3, 4, 4 }, Rarity = "Common", Element = "Light", Style = "caster", Stats = { Xp = 5 },
		Ult = { Name = "Falling Stars", Desc = "Stars crash down where you aim.", Icon = "🌠", Pattern = "rain", Mult = 1.3, Range = 28, Cast = 55, Hits = 5, Cooldown = 18, Color = rgb(170, 150, 255) },
		Skin = rgb(255, 224, 204), Shirt = rgb(104, 76, 214), Pants = rgb(38, 28, 78), A = rgb(255, 222, 110),
		Look = { Eye = rgb(136, 84, 255), Eyes = "round", Brow = "soft", Mouth = "small", HairColor = rgb(200, 176, 252), HairTip = rgb(238, 226, 255), HatColor = rgb(88, 58, 198), Main = rgb(104, 76, 214), Sub = rgb(48, 36, 112), Trim = rgb(255, 206, 84), Star = rgb(255, 232, 132), Book = rgb(196, 62, 104), Gem = rgb(255, 120, 214) },
	},
	{
		Id = "ronin", Name = "Gale", Title = "Wandering swordsman", Rarity = "Rare", Element = "Wind", Style = "samurai", Stats = { Damage = 12, Crit = 4 },
		Ult = { Name = "Wind Slash", Desc = "Two giant slashes of wind.", Icon = "🍃", Pattern = "beam", Mult = 3.2, Range = 60, Width = 11, Hits = 2, Cooldown = 18, Color = rgb(120, 255, 170) },
		Skin = rgb(244, 202, 164), Shirt = rgb(38, 110, 92), Pants = rgb(30, 34, 46), A = rgb(150, 255, 190),
		Look = { Eye = rgb(40, 190, 132), Eyes = "sharp", Brow = "stern", Mouth = "line", HairColor = rgb(40, 48, 62), HairTip = rgb(84, 128, 134), Main = rgb(38, 110, 92), Sub = rgb(34, 42, 54), Cloth = rgb(56, 66, 88), Wrap = rgb(238, 230, 208), Rope = rgb(226, 188, 112), Straw = rgb(226, 184, 104), Cord = rgb(214, 58, 52), Sheath = rgb(48, 30, 40) },
	},
	{
		Id = "thief", Name = "Dune", Title = "Desert bandit", Rarity = "Rare", Element = "Earth", Style = "dual", Stats = { Coins = 25, Speed = 8 },
		Ult = { Name = "Sandstorm", Desc = "A storm of sand grinds enemies.", Icon = "🌪️", Pattern = "nova", Mult = 1.7, Range = 22, Hits = 4, Cooldown = 19, Color = rgb(255, 206, 110) },
		Skin = rgb(210, 152, 108), Shirt = rgb(210, 152, 108), Pants = rgb(70, 46, 44), A = rgb(255, 206, 90),
		Look = { Eye = rgb(255, 170, 40), Eyes = "lazy", Brow = "high", Veiled = true, HairColor = rgb(58, 38, 44), Main = rgb(214, 156, 86), Sub = rgb(238, 212, 162), Trim = rgb(255, 206, 90), Leather = rgb(126, 74, 44), Scarf = rgb(214, 52, 56), Sash = rgb(42, 124, 128), Lens = rgb(110, 236, 236) },
	},
	{
		Id = "druid", Name = "Fern", Title = "Forest warden", Rarity = "Rare", Element = "Nature", Style = "caster", Stats = { Health = 20, Lifesteal = 0.8 },
		Ult = { Name = "Breath of the Forest", Desc = "The forest heals you and your friends.", Icon = "🌳", Pattern = "heal", Heal = 0.45, Mult = 4, Range = 28, Hits = 1, Cooldown = 20, Color = rgb(130, 255, 120) },
		Skin = rgb(248, 214, 178), Shirt = rgb(248, 214, 178), Pants = rgb(248, 214, 178), A = rgb(190, 255, 110),
		Look = { Eye = rgb(64, 184, 84), Eyes = "round", Brow = "soft", Mouth = "smile", HairColor = rgb(126, 200, 104), HairTip = rgb(210, 240, 132), Lash = rgb(60, 90, 50), Main = rgb(42, 122, 78), Sub = rgb(240, 228, 196), Bark = rgb(126, 86, 56), Horn = rgb(168, 118, 76), Petal = rgb(255, 170, 200), Marks = { { 1, 2, 1, 2, rgb(104, 184, 88) }, { 14, 2, 1, 2, rgb(104, 184, 88) } } },
	},
	{
		Id = "icemage", Name = "Snowy", Title = "Frost mage", Rarity = "Epic", Element = "Ice", Style = "caster", Stats = { Damage = 18, Haste = 12 },
		Ult = { Name = "Blizzard", Desc = "Ice rains down where you aim.", Icon = "❄️", Pattern = "rain", Mult = 2.1, Range = 28, Cast = 50, Hits = 6, Cooldown = 19, Color = rgb(150, 230, 255) },
		Skin = rgb(255, 228, 216), Shirt = rgb(104, 160, 238), Pants = rgb(48, 70, 150), A = rgb(150, 240, 255),
		Look = { Eye = rgb(64, 156, 255), Eyes = "lazy", Brow = "flat", Mouth = "small", HairColor = rgb(190, 214, 250), HairTip = rgb(240, 248, 255), Lash = rgb(70, 90, 160), Main = rgb(104, 160, 238), Sub = rgb(54, 80, 172), Fur = rgb(246, 250, 255), Crystal = rgb(150, 218, 255) },
	},
	{
		Id = "berserker", Name = "Blaze", Title = "Berserker", Rarity = "Epic", Element = "Fire", Style = "brawler", Stats = { Damage = 26, Health = 10, Lifesteal = 1.2 },
		Ult = { Name = "Blood Rage", Desc = "Deal far more damage for a while.", Icon = "🔥", Pattern = "buff", Bonus = 0.65, Duration = 11, Cooldown = 24, Color = rgb(255, 76, 60) },
		Skin = rgb(226, 152, 112), Shirt = rgb(226, 152, 112), Pants = rgb(52, 32, 38), A = rgb(255, 110, 60),
		Look = { Eye = rgb(255, 92, 30), Eyes = "mad", Brow = "stern", Mouth = "mad", HairColor = rgb(214, 42, 36), HairTip = rgb(255, 146, 52), Main = rgb(112, 36, 40), Fur = rgb(128, 88, 62), Horn = rgb(216, 190, 150), Leather = rgb(88, 54, 42), Iron = rgb(92, 88, 108), Wrap = rgb(236, 224, 200), Marks = { { 2, 3, 1, 1, rgb(176, 58, 58) }, { 3, 2, 1, 1, rgb(176, 58, 58) }, { 1, 9, 1, 2, rgb(176, 58, 58) } } },
	},
	{
		Id = "blossom", Name = "Sakura", Title = "Blossom blade", Rarity = "Epic", Element = "Nature", Style = "dancer", Stats = { Crit = 10, CritDmg = 25, Luck = 10 },
		Ult = { Name = "Dance of Petals", Desc = "Six spinning cuts around you.", Icon = "🌸", Pattern = "nova", Mult = 1.5, Range = 24, Hits = 6, Cooldown = 19, Color = rgb(255, 150, 200) },
		Skin = rgb(255, 226, 210), Shirt = rgb(255, 178, 208), Pants = rgb(255, 246, 248), A = rgb(255, 120, 180),
		Look = { Eye = rgb(236, 62, 140), Eyes = "round", Brow = "soft", Mouth = "open", Wink = true, HairColor = rgb(255, 128, 176), HairTip = rgb(255, 204, 222), Lash = rgb(170, 40, 96), Main = rgb(255, 188, 214), Sub = rgb(255, 250, 250), Obi = rgb(200, 38, 96), Trim = rgb(255, 208, 90), Petal = rgb(255, 236, 244) },
	},
	{
		Id = "dragoon", Name = "Drake", Title = "Dragon knight", Rarity = "Legendary", Element = "Fire", Style = "lancer", Stats = { Damage = 35, Health = 25, Defense = 30 },
		Ult = { Name = "Dragon Flame Cannon", Desc = "A huge stream of dragon fire.", Icon = "🐉", Pattern = "beam", Mult = 2.6, Range = 75, Width = 15, Hits = 5, Cooldown = 20, Color = rgb(255, 120, 50) },
		Skin = rgb(240, 194, 158), Shirt = rgb(66, 28, 46), Pants = rgb(44, 26, 40), A = rgb(255, 190, 70),
		Look = { Eye = rgb(255, 150, 30), Eyes = "sharp", Brow = "stern", Mouth = "line", HairColor = rgb(120, 40, 36), Main = rgb(178, 34, 46), Scale = rgb(78, 32, 52), Trim = rgb(255, 192, 72), Fire = rgb(255, 128, 40), Plume = rgb(255, 88, 40), Cape = rgb(104, 20, 40), WingKind = "demon", Wings = rgb(255, 120, 50) },
	},
	{
		Id = "saint", Name = "Seraphina", Title = "Saint of light", Rarity = "Legendary", Element = "Light", Style = "caster", Stats = { Health = 35, Xp = 30, Haste = 15 },
		Ult = { Name = "Holy Salvation", Desc = "Restore almost all health of nearby friends.", Icon = "✨", Pattern = "heal", Heal = 0.9, Mult = 5, Range = 38, Hits = 2, Cooldown = 20, Color = rgb(255, 244, 170) },
		Skin = rgb(255, 230, 214), Shirt = rgb(255, 250, 238), Pants = rgb(232, 218, 204), A = rgb(255, 232, 130),
		Look = { Eye = rgb(238, 170, 40), Eyes = "round", Brow = "soft", Mouth = "smile", HairColor = rgb(255, 210, 108), HairTip = rgb(255, 238, 172), Lash = rgb(140, 90, 40), Main = rgb(255, 250, 240), Shade = rgb(228, 214, 208), Trim = rgb(255, 200, 80), Stole = rgb(96, 158, 236), Gem = rgb(120, 220, 255), WingKind = "angel", Wings = rgb(255, 250, 220) },
	},
	{
		Id = "assassin", Name = "Nightshade", Title = "Shadow assassin", Rarity = "Legendary", Element = "Dark", Style = "dual", Stats = { Crit = 18, CritDmg = 60, Speed = 15 },
		Ult = { Name = "Thousand Shadows", Desc = "Seven shadow clones strike around you.", Icon = "🗡️", Pattern = "nova", Mult = 2.4, Range = 26, Hits = 7, Cooldown = 19, Color = rgb(170, 90, 255) },
		Skin = rgb(116, 94, 128), Shirt = rgb(34, 30, 50), Pants = rgb(24, 20, 38), A = rgb(190, 96, 255),
		Look = { Eye = rgb(206, 84, 255), Eyes = "glow", Brow = "flat", Veiled = true, HairColor = rgb(206, 190, 240), HairTip = rgb(150, 120, 220), Main = rgb(38, 33, 56), Sub = rgb(70, 56, 104), Steel = rgb(134, 134, 164), Scarf = rgb(146, 56, 226) },
	},
	{
		Id = "voidking", Name = "Dark King", Title = "Void overlord", Rarity = "Mythic", Element = "Dark", Style = "reaper", Stats = { Damage = 60, CritDmg = 60, Lifesteal = 2.5 },
		Ult = { Name = "Doomsday Black Hole", Desc = "A black hole crushes the spot you aim at.", Icon = "🕳️", Pattern = "rain", Mult = 3.4, Range = 36, Cast = 50, Hits = 8, Cooldown = 21, Color = rgb(190, 80, 255) },
		Skin = rgb(186, 168, 216), Shirt = rgb(38, 24, 70), Pants = rgb(20, 14, 40), A = rgb(206, 96, 255),
		Look = { Eye = rgb(226, 70, 255), Eyes = "sharp", Brow = "stern", Mouth = "smirk", Sclera = rgb(48, 26, 74), HairColor = rgb(236, 230, 255), HairTip = rgb(182, 152, 240), Main = rgb(40, 26, 76), Iron = rgb(82, 62, 130), Gold = rgb(222, 172, 92), Horn = rgb(48, 34, 72), Shard = rgb(168, 92, 246), Cape = rgb(88, 28, 156), Lining = rgb(150, 44, 170), WingKind = "demon", Wings = rgb(150, 60, 255), Marks = { { 2, 1, 1, 2, rgb(150, 50, 200) }, { 13, 1, 1, 2, rgb(150, 50, 200) } } },
	},
	{
		Id = "emperor", Name = "Sky Emperor", Title = "Ruler of the nine heavens", Rarity = "Mythic", Element = "Light", Style = "commander", Stats = { Damage = 50, Health = 40, Coins = 60, Luck = 40 },
		Ult = { Name = "Ten Thousand Swords", Desc = "Golden swords rain from the sky.", Icon = "⚜️", Pattern = "rain", Mult = 3.2, Range = 34, Cast = 65, Hits = 9, Cooldown = 21, Color = rgb(255, 214, 80) },
		Skin = rgb(255, 226, 196), Shirt = rgb(255, 248, 232), Pants = rgb(150, 28, 44), A = rgb(255, 210, 70),
		Look = { Eye = rgb(244, 158, 24), Eyes = "sharp", Brow = "thick", Mouth = "line", HairColor = rgb(244, 244, 255), HairTip = rgb(206, 210, 238), Lash = rgb(90, 60, 50), Main = rgb(255, 248, 232), Gold = rgb(255, 196, 64), Cape = rgb(202, 34, 50), Sun = rgb(255, 226, 120), Blade = rgb(255, 238, 190), Jade = rgb(70, 214, 172), Marks = { { 7, 9, 2, 3, rgb(230, 44, 54) } } },
	},
}

local ById, ByRarity = {}, {}
local Starters = {} -- ba nhân vật cho người mới chọn, không nằm trong gacha
for index, hero in List do
	hero.Index = index
	ById[hero.Id] = hero
	if hero.Path then
		table.insert(Starters, hero.Id)
	else
		ByRarity[hero.Rarity] = ByRarity[hero.Rarity] or {}
		table.insert(ByRarity[hero.Rarity], hero.Id)
	end
end

return {
	List = List,
	ById = ById,
	ByRarity = ByRarity,
	Starters = Starters,
	MaxStars = 5,
	StarBonus = 0.15, -- mỗi sao +15% chỉ số nhân vật
	-- Trùng nhân vật đã đủ sao thì đổi thành kim cương
	DupeGems = { Rare = 20, Epic = 60, Legendary = 250, Mythic = 1000 },
	UltLevel = 10,
}
