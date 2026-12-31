-- Các loài cá: mỗi đảo bốn loài, biển khơi bốn loài. Mỗi loài là một vật phẩm trong túi (Config/Items). Luật câu ở Config/Gather.
local Zones = require(script.Parent.Zones)

local rgb = Color3.fromRGB

-- Shape: dáng vẽ (UI/Icons, Models/ItemModels). Size: cm nhỏ nhất, lớn nhất. Meal: ăn được, thêm Duration giây cho hiệu ứng đó
local function fish(id: string, name: string, zone: string, rarity: string, shape: string, a: Color3, b: Color3, min: number, max: number, meal: string?)
	return { Id = id, Name = name, Zone = zone, Rarity = rarity, Shape = shape, A = a, B = b, Size = { min, max }, Meal = meal }
end
local List = {
	fish("fish_minnow", "Meadow Minnow", "meadow", "Common", "slim", rgb(150, 206, 120), rgb(250, 240, 180), 8, 20),
	fish("fish_carp", "Golden Carp", "meadow", "Rare", "round", rgb(255, 178, 54), rgb(255, 236, 170), 25, 60, "coin"),
	fish("fish_clover", "Clover Koi", "meadow", "Epic", "fancy", rgb(74, 200, 112), rgb(255, 255, 240), 30, 75, "luck"),
	fish("fish_sunray", "Sunray King", "meadow", "Legendary", "long", rgb(255, 206, 60), rgb(255, 120, 70), 90, 180),
	fish("fish_moss", "Moss Perch", "forest", "Common", "round", rgb(104, 150, 84), rgb(214, 222, 150), 12, 30),
	fish("fish_leaf", "Leaf Trout", "forest", "Rare", "slim", rgb(66, 176, 112), rgb(226, 250, 190), 25, 65, "xp"),
	fish("fish_spirit", "Spirit Betta", "forest", "Epic", "fancy", rgb(120, 226, 200), rgb(240, 255, 250), 15, 40, "xp"),
	fish("fish_elder", "Elder Catfish", "forest", "Legendary", "long", rgb(92, 118, 96), rgb(196, 255, 96), 110, 230),
	fish("fish_sand", "Sand Goby", "desert", "Common", "slim", rgb(222, 184, 116), rgb(255, 240, 206), 8, 22),
	fish("fish_scarab", "Scarab Snapper", "desert", "Rare", "round", rgb(52, 154, 168), rgb(255, 206, 90), 25, 60, "damage"),
	fish("fish_mirage", "Mirage Angel", "desert", "Epic", "fancy", rgb(255, 150, 90), rgb(255, 236, 160), 20, 50, "coin"),
	fish("fish_pharaoh", "Pharaoh Eel", "desert", "Legendary", "long", rgb(60, 96, 190), rgb(255, 204, 64), 120, 260),
	fish("fish_ice", "Ice Smelt", "snow", "Common", "slim", rgb(170, 214, 240), rgb(250, 254, 255), 10, 24),
	fish("fish_frost", "Frostfin Char", "snow", "Rare", "slim", rgb(88, 158, 236), rgb(236, 250, 255), 30, 80, "xp"),
	fish("fish_aurora", "Aurora Discus", "snow", "Epic", "fancy", rgb(126, 236, 206), rgb(196, 150, 255), 18, 45, "luck"),
	fish("fish_glacier", "Glacier Pike", "snow", "Legendary", "long", rgb(76, 120, 214), rgb(210, 244, 255), 100, 220),
	fish("fish_ash", "Ash Loach", "volcano", "Common", "slim", rgb(112, 98, 110), rgb(222, 206, 200), 10, 26),
	fish("fish_ember", "Ember Piranha", "volcano", "Rare", "round", rgb(236, 82, 48), rgb(255, 206, 96), 20, 45, "damage"),
	fish("fish_magma", "Magma Lionfish", "volcano", "Epic", "fancy", rgb(255, 96, 40), rgb(90, 50, 66), 25, 60, "damage"),
	fish("fish_dragon", "Dragon Arowana", "volcano", "Legendary", "long", rgb(214, 44, 60), rgb(255, 196, 70), 90, 210),
	fish("fish_shard", "Shard Tetra", "crystal", "Common", "slim", rgb(156, 126, 236), rgb(236, 226, 255), 6, 16),
	fish("fish_prism", "Prism Sunfish", "crystal", "Rare", "round", rgb(214, 128, 255), rgb(150, 246, 255), 30, 70, "xp"),
	fish("fish_void", "Void Jellyfin", "crystal", "Epic", "fancy", rgb(96, 70, 190), rgb(255, 150, 236), 25, 65, "damage"),
	fish("fish_star", "Starlight Oarfish", "crystal", "Legendary", "long", rgb(110, 220, 255), rgb(255, 255, 255), 200, 480),
	fish("fish_mud", "Mudskipper", "swamp", "Common", "slim", rgb(122, 128, 84), rgb(206, 206, 150), 10, 26),
	fish("fish_lantern", "Lantern Gulper", "swamp", "Rare", "round", rgb(62, 92, 92), rgb(190, 255, 120), 30, 70, "xp"),
	fish("fish_witch", "Witchfin", "swamp", "Epic", "fancy", rgb(122, 78, 160), rgb(176, 255, 96), 25, 60, "damage"),
	fish("fish_bone", "Bonejaw Gar", "swamp", "Legendary", "long", rgb(212, 214, 190), rgb(96, 200, 150), 140, 300),
	fish("fish_petal", "Petal Minnow", "sakura", "Common", "slim", rgb(255, 178, 206), rgb(255, 244, 248), 6, 16),
	fish("fish_koi", "Sakura Koi", "sakura", "Rare", "round", rgb(255, 250, 246), rgb(236, 74, 74), 35, 85, "coin"),
	fish("fish_geisha", "Silk Betta", "sakura", "Epic", "fancy", rgb(226, 60, 104), rgb(255, 206, 226), 18, 44, "luck"),
	fish("fish_ryu", "Ryujin Eel", "sakura", "Legendary", "long", rgb(196, 40, 60), rgb(255, 206, 96), 180, 380),
	fish("fish_spark", "Spark Dace", "thunder", "Common", "slim", rgb(122, 158, 226), rgb(255, 240, 130), 10, 24),
	fish("fish_volt", "Volt Puffer", "thunder", "Rare", "round", rgb(255, 218, 80), rgb(72, 92, 160), 22, 50, "damage"),
	fish("fish_tempest", "Tempest Ray", "thunder", "Epic", "fancy", rgb(76, 108, 206), rgb(160, 240, 255), 50, 130, "xp"),
	fish("fish_storm", "Stormscale Eel", "thunder", "Legendary", "long", rgb(56, 72, 140), rgb(255, 230, 90), 200, 440),
	fish("fish_cloud", "Cloud Smelt", "sky", "Common", "slim", rgb(226, 238, 255), rgb(255, 255, 255), 8, 20),
	fish("fish_halo", "Halo Sunfish", "sky", "Rare", "round", rgb(255, 236, 170), rgb(255, 255, 255), 40, 95, "coin"),
	fish("fish_angel", "Seraph Angelfish", "sky", "Epic", "fancy", rgb(255, 250, 240), rgb(146, 216, 255), 25, 65, "luck"),
	fish("fish_heaven", "Heavenly Arowana", "sky", "Legendary", "long", rgb(255, 214, 110), rgb(255, 255, 255), 160, 360),
	fish("fish_mackerel", "Realm Mackerel", "lake", "Common", "slim", rgb(66, 130, 190), rgb(226, 240, 250), 20, 45),
	fish("fish_puffer", "Lucky Puffer", "lake", "Rare", "round", rgb(255, 214, 86), rgb(255, 250, 226), 15, 40, "luck"),
	fish("fish_tuna", "Thunder Tuna", "lake", "Epic", "slim", rgb(58, 84, 170), rgb(255, 226, 96), 90, 210, "coin"),
	fish("fish_leviathan", "Baby Leviathan", "lake", "Legendary", "long", rgb(36, 168, 170), rgb(170, 255, 226), 180, 420),
}

local ById, ByZone = {} :: { [string]: any }, {} :: { [string]: { any } }
for index, def in List do
	local zone = Zones.ById[def.Zone]
	def.Index = index
	def.Place = if zone then zone.Name else "Any lake"
	ById[def.Id] = def
	ByZone[def.Zone] = ByZone[def.Zone] or {}
	table.insert(ByZone[def.Zone], def)
end

return { List = List, ById = ById, ByZone = ByZone, MealTime = 300 }
