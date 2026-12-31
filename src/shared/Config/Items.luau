local Fish = require(script.Parent.Fish)

local rgb = Color3.fromRGB

-- Use: heal | boost | petfood | smelt (quặng: nung ra Give = { mã vật phẩm, ít nhất, nhiều nhất }). Cost = giá kim cương; CoinCost = giá vàng (nhân theo cấp).
-- Không có giá = không bán; Source: dòng ngắn ghi chỗ kiếm, hiện ở cửa hàng và túi đồ.
local List = {
	{ Id = "hppotion", Name = "Health Potion", Icon = "🧪", Rarity = "Common", Desc = "Restores 50% HP. Press H.", Use = "heal", Heal = 0.5, Cooldown = 12, CoinCost = 60, Color = rgb(255, 84, 104) },
	{ Id = "petfood", Name = "Beast Treat", Icon = "🍖", Rarity = "Uncommon", Desc = "Gives every equipped pet +500 XP.", Use = "petfood", Amount = 500, Cost = 10, Color = rgb(255, 160, 90) },
	{ Id = "stone", Name = "Upgrade Stone", Icon = "💠", Rarity = "Uncommon", Desc = "Upgrades weapons, gear and accessories.", Source = "Monsters, salvage", Color = rgb(96, 210, 255) },
	{ Id = "core", Name = "Boss Core", Icon = "🔮", Rarity = "Legendary", Desc = "Needed to upgrade a weapon to +6 and beyond.", Source = "Bosses, raids, bounties", Color = rgb(255, 92, 132) },
	{ Id = "ironore", Name = "Iron Ore", Icon = "🪨", Rarity = "Rare", Desc = "Smelt it into 12-20 Upgrade Stones.", Use = "smelt", Give = { "stone", 12, 20 }, Source = "Travelling Market", Color = rgb(214, 158, 122) },
	{ Id = "moonore", Name = "Moon Ore", Icon = "🌘", Rarity = "Epic", Desc = "Smelt it into 45-70 Upgrade Stones.", Use = "smelt", Give = { "stone", 45, 70 }, Source = "Travelling Market", Color = rgb(126, 156, 255) },
	{ Id = "starore", Name = "Star Ore", Icon = "🔶", Rarity = "Legendary", Desc = "Smelt it into 3-5 Boss Cores.", Use = "smelt", Give = { "core", 3, 5 }, Source = "Travelling Market", Color = rgb(255, 196, 76) },
	-- Quặng (Ore) và đá quý (Gem) riêng của từng vùng: tỉ lệ rơi, công thức chế đồ ở Config/Craft
	{ Id = "ore_meadow", Name = "Copper Ore", Rarity = "Uncommon", Desc = "Craft and upgrade weapons and gear with it.", Zone = "meadow", Ore = true, Source = "Monsters and boss of Green Meadow", Color = rgb(236, 132, 76) },
	{ Id = "gem_meadow", Name = "Royal Amber", Rarity = "Rare", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "meadow", Gem = true, Source = "Boss and elites of Green Meadow", Color = rgb(255, 186, 48) },
	{ Id = "ore_forest", Name = "Jade Ore", Rarity = "Uncommon", Desc = "Craft and upgrade weapons and gear with it.", Zone = "forest", Ore = true, Source = "Monsters and boss of Ancient Forest", Color = rgb(86, 214, 130) },
	{ Id = "gem_forest", Name = "Heartwood Gem", Rarity = "Rare", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "forest", Gem = true, Source = "Boss and elites of Ancient Forest", Color = rgb(196, 255, 96) },
	{ Id = "ore_desert", Name = "Sungold Ore", Rarity = "Rare", Desc = "Craft and upgrade weapons and gear with it.", Zone = "desert", Ore = true, Source = "Monsters and boss of Golden Desert", Color = rgb(255, 214, 84) },
	{ Id = "gem_desert", Name = "Pharaoh Ruby", Rarity = "Epic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "desert", Gem = true, Source = "Boss and elites of Golden Desert", Color = rgb(255, 74, 96) },
	{ Id = "ore_snow", Name = "Froststeel Ore", Rarity = "Rare", Desc = "Craft and upgrade weapons and gear with it.", Zone = "snow", Ore = true, Source = "Monsters and boss of Frozen Tundra", Color = rgb(150, 222, 255) },
	{ Id = "gem_snow", Name = "Winter Sapphire", Rarity = "Epic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "snow", Gem = true, Source = "Boss and elites of Frozen Tundra", Color = rgb(72, 122, 255) },
	{ Id = "ore_volcano", Name = "Magmite Ore", Rarity = "Epic", Desc = "Craft and upgrade weapons and gear with it.", Zone = "volcano", Ore = true, Source = "Monsters and boss of Flame Volcano", Color = rgb(255, 112, 40) },
	{ Id = "gem_volcano", Name = "Dragon Garnet", Rarity = "Legendary", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "volcano", Gem = true, Source = "Boss and elites of Flame Volcano", Color = rgb(226, 36, 72) },
	{ Id = "ore_crystal", Name = "Astral Ore", Rarity = "Epic", Desc = "Craft and upgrade weapons and gear with it.", Zone = "crystal", Ore = true, Source = "Monsters and boss of Crystal Abyss", Color = rgb(190, 124, 255) },
	{ Id = "gem_crystal", Name = "Void Diamond", Rarity = "Legendary", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "crystal", Gem = true, Source = "Boss and elites of Crystal Abyss", Color = rgb(122, 246, 255) },
	{ Id = "ore_swamp", Name = "Gravesteel Ore", Rarity = "Legendary", Desc = "Craft and upgrade weapons and gear with it.", Zone = "swamp", Ore = true, Source = "Monsters and boss of Haunted Swamp", Color = rgb(126, 220, 168) },
	{ Id = "gem_swamp", Name = "Cursed Emerald", Rarity = "Mythic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "swamp", Gem = true, Source = "Boss and elites of Haunted Swamp", Color = rgb(44, 214, 116) },
	{ Id = "ore_sakura", Name = "Petalsteel Ore", Rarity = "Legendary", Desc = "Craft and upgrade weapons and gear with it.", Zone = "sakura", Ore = true, Source = "Monsters and boss of Sakura Empire", Color = rgb(255, 160, 200) },
	{ Id = "gem_sakura", Name = "Blossom Ruby", Rarity = "Mythic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "sakura", Gem = true, Source = "Boss and elites of Sakura Empire", Color = rgb(255, 64, 122) },
	{ Id = "ore_thunder", Name = "Voltaic Ore", Rarity = "Legendary", Desc = "Craft and upgrade weapons and gear with it.", Zone = "thunder", Ore = true, Source = "Monsters and boss of Thunder Highlands", Color = rgb(104, 176, 255) },
	{ Id = "gem_thunder", Name = "Storm Topaz", Rarity = "Mythic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "thunder", Gem = true, Source = "Boss and elites of Thunder Highlands", Color = rgb(255, 204, 50) },
	{ Id = "ore_sky", Name = "Halo Ore", Rarity = "Legendary", Desc = "Craft and upgrade weapons and gear with it.", Zone = "sky", Ore = true, Source = "Monsters and boss of Sky Sanctuary", Color = rgb(255, 232, 160) },
	{ Id = "gem_sky", Name = "Seraph Opal", Rarity = "Mythic", Desc = "Rare gem for masterwork crafts and +6 weapon upgrades.", Zone = "sky", Gem = true, Source = "Boss and elites of Sky Sanctuary", Color = rgb(176, 236, 255) },
	{ Id = "coin", Name = "Fortune Potion", Icon = "💰", Rarity = "Rare", Desc = "x2 coins for 15 minutes.", Use = "boost", Duration = 900, Cost = 30, Color = rgb(255, 196, 60) },
	{ Id = "xp", Name = "Wisdom Potion", Icon = "📘", Rarity = "Rare", Desc = "x2 XP for 15 minutes.", Use = "boost", Duration = 900, Cost = 30, Color = rgb(96, 180, 255) },
	{ Id = "damage", Name = "Power Potion", Icon = "⚔️", Rarity = "Rare", Desc = "+50% damage for 15 minutes.", Use = "boost", Duration = 900, Cost = 40, Color = rgb(255, 96, 96) },
	{ Id = "luck", Name = "Luck Potion", Icon = "🍀", Rarity = "Epic", Desc = "x2 chance of Rare or better pets for 15 minutes.", Use = "boost", Duration = 900, Source = "Bosses, achievements", Color = rgb(104, 226, 124) },
	{ Id = "gearticket", Name = "Forge Ticket", Icon = "🎫", Rarity = "Epic", Desc = "Good for 1 Divine Forge pull.", Source = "Bosses, dungeons, tower", Color = rgb(170, 130, 255) },
	{ Id = "heroticket", Name = "Hero Ticket", Icon = "🎟️", Rarity = "Legendary", Desc = "Good for 1 Hero Summon pull.", Source = "Bosses, raids, achievements", Color = rgb(255, 180, 60) },
}
-- Gỗ và đá (Gather): chặt cây, đào mỏ (Config/Gather). Hai đảo liền nhau dùng chung một loại
for _, m in {
	{ "oakwood", "Oak Log", "Uncommon", "Trees of Green Meadow and Ancient Forest", rgb(196, 138, 82) },
	{ "roughstone", "Rough Stone", "Uncommon", "Mines of Green Meadow and Ancient Forest", rgb(160, 164, 176) },
	{ "frostwood", "Hardwood", "Rare", "Trees of Golden Desert and Frozen Tundra", rgb(226, 196, 160) },
	{ "granite", "Granite", "Rare", "Mines of Golden Desert and Frozen Tundra", rgb(206, 150, 142) },
	{ "emberwood", "Emberwood", "Epic", "Trees of Flame Volcano and Crystal Abyss", rgb(214, 86, 62) },
	{ "obsidian", "Obsidian", "Epic", "Mines of Flame Volcano and Crystal Abyss", rgb(104, 84, 158) },
	{ "spiritwood", "Spiritwood", "Legendary", "Trees of Haunted Swamp and Sakura Empire", rgb(232, 150, 186) },
	{ "hauntstone", "Hauntstone", "Legendary", "Mines of Haunted Swamp and Sakura Empire", rgb(110, 150, 132) },
	{ "stormwood", "Stormwood", "Mythic", "Trees of Thunder Highlands and Sky Sanctuary", rgb(134, 170, 232) },
	{ "skystone", "Skystone", "Mythic", "Mines of Thunder Highlands and Sky Sanctuary", rgb(206, 224, 250) },
} do
	table.insert(List, { Id = m[1], Name = m[2], Rarity = m[3], Desc = "Material for crafting and for better gathering tools.", Gather = true, Source = m[4], Color = m[5] } :: any)
end
local MEALS = { coin = "x2 coins", xp = "x2 XP", damage = "+50% damage", luck = "x2 pet luck" }
for _, def in Fish.List do
	table.insert(List, {
		Id = def.Id, Name = def.Name, Rarity = def.Rarity, Fish = true, Source = "Fishing, " .. def.Place, Color = def.A,
		Desc = if def.Meal then `Eat it: {MEALS[def.Meal]} for {Fish.MealTime // 60} minutes. Or sell it.` else "Sell it for coins in the Gathering window.",
		Use = if def.Meal then "meal" else nil, Boost = def.Meal, Duration = if def.Meal then Fish.MealTime else nil,
	} :: any)
end

local ById = {}
for index, item in List do
	item.Index = index
	-- quặng không có emoji: dùng ký tự riêng, UI/Glyphs đổi thành hình của vật phẩm
	if item.Zone or item.Gather or item.Fish then
		item.Icon = utf8.char(0xE000 + index)
	end
	ById[item.Id] = item
end

return {
	List = List,
	ById = ById,
	SlotCosts = { 100, 300, 800 },
	StorageStep = 20,
	StorageCosts = { 40, 80, 120, 180, 250, 350, 500, 700 },
	Daily = {
		{ Coins = 500, Gems = 20 },
		{ Coins = 1500, Gems = 30, Items = { hppotion = 5 } },
		{ Coins = 3000, Gems = 40, Items = { gearticket = 1 } },
		{ Coins = 6000, Gems = 50, Items = { xp = 1, petfood = 3 } },
		{ Coins = 10000, Gems = 60, Items = { stone = 20 } },
		{ Coins = 20000, Gems = 80, Items = { coin = 1, gearticket = 2 } },
		{ Coins = 40000, Gems = 150, Items = { heroticket = 2, luck = 1 } },
	},
}
