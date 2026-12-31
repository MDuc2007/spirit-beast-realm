-- Địa danh: T = vị trí dọc theo trục vùng tính từ tâm, P = lệch ngang. Kind: xem server/World/Landmarks
local Zones = require(script.Parent.Zones)

local function mark(id, zone, name, icon, kind, t, p, lore)
	return { Id = id, Zone = zone, Name = name, Icon = icon, Kind = kind, T = t, P = p, Lore = lore }
end

local List = {
	mark("windmill", "meadow", "Old Windmill", "🌾", "windmill", -45, -104, "They say the wind here once whispered the name of the first spirit beast."),
	mark("stonecircle", "meadow", "Ritual Stone Circle", "🪨", "circle", 9, 119, "Twelve stones, twelve heroes. One place is still empty."),
	mark("lookout", "meadow", "Skyview Lookout", "🔭", "tower", 194, -38, "You can see the whole realm from here. No one knows what lies beyond the mountains."),

	mark("mothertree", "forest", "Mother Tree", "🌳", "bigtree", -9, 119, "Its roots reach every land. When it weeps, rain falls on the whole forest."),
	mark("shrine", "forest", "Mossy Shrine", "⛩️", "shrine", 36, -114, "The god of this place accepts only courage as an offering."),
	mark("lostcamp", "forest", "Lost Camp", "🏕️", "ruins", 171, 66, "The expedition's journal ends with: 'The trees are moving.'"),

	mark("pyramid", "desert", "Sunken Pyramid", "🔺", "pyramid", 0, -122, "The Pharaoh was buried with the sun itself, so that night would never come."),
	mark("oasis", "desert", "Crescent Oasis", "🌴", "oasis", -18, 112, "The water rises only for a traveler who is truly thirsty."),
	mark("bones", "desert", "Dragon Graveyard", "🦴", "bones", 166, 28, "The desert's last dragon lay down here, still facing the volcano."),

	mark("frozenship", "snow", "Frozen Ship", "🧊", "ship", 0, 116, "How did a ship end up in the middle of the tundra, with no sea in sight?"),
	mark("icegate", "snow", "Gate of Eternal Ice", "🧊", "gate", 27, -116, "The Queen once walked through this gate, back when she was human."),
	mark("peak", "snow", "Northern Peak", "🏔️", "tower", 198, 57, "The aurora hangs so low here that you can touch it."),

	mark("altar", "volcano", "Lava Altar", "🔥", "altar", -9, -118, "The Fire Demons were born from a promise broken at this very altar."),
	mark("forge", "volcano", "Ancient Forge", "⚒️", "ruins", 9, 116, "The first divine sword was forged here. It broke here, too."),
	mark("dragonnest", "volcano", "Dragon's Nest", "🥚", "nest", 143, -74, "The eggs are still warm."),

	mark("spire", "crystal", "Resonance Spire", "💎", "spire", -9, 120, "Listen: the crystals are singing back the voices of lost worlds."),
	mark("skyisle", "crystal", "Drifting Isle", "🏝️", "skyisle", 27, -112, "Gravity forgot about this place long ago."),
	mark("rift", "crystal", "Void Rift", "🌀", "gate", 166, 63, "The Void Lord didn't come from anywhere. He is the part that was missing."),

	mark("graveyard", "swamp", "Sunken Graveyard", "🪦", "graveyard", -30, 114, "Every name on these stones has been scratched out from below."),
	mark("witchhut", "swamp", "Crooked Hut", "🛖", "witchhut", -30, -116, "Something is always cooking here. Do not ask what."),
	mark("drownedchapel", "swamp", "Drowned Chapel", "⛪", "ruins", 168, 56, "The bell still rings at midnight, under three feet of mud."),

	mark("pagoda", "sakura", "Thousand Petal Pagoda", "🏯", "pagoda", -30, 116, "One floor was added for every emperor. The last one was never finished."),
	mark("foxshrine", "sakura", "Fox Shrine", "⛩️", "shrine", -30, -114, "Leave a treat for the fox, or it will take one from your bag."),
	mark("firstcherry", "sakura", "First Cherry Tree", "🌸", "bigtree", 168, 50, "All the cherry trees of the empire grew from this one."),

	mark("stormrods", "thunder", "Storm Rods", "🌩️", "rods", -30, 116, "The old smiths caught lightning here and hammered it into blades."),
	mark("runecircle", "thunder", "Humming Stones", "🪨", "circle", -92, -122, "Put your ear to the stone. It is counting down."),
	mark("skywatch", "thunder", "Stormwatch Tower", "🗼", "tower", 168, 52, "The watchman saw the Roc once. He never blinked again."),

	mark("suntemple", "sky", "Temple of the Sun", "🏛️", "temple", -30, -116, "Dawn arrives here first, and asks for permission."),
	mark("goldengate", "sky", "Golden Gate", "🌅", "gate", -24, 118, "It opens only for those who have nothing left to prove."),
	mark("cloudisle", "sky", "Cloud Garden", "☁️", "skyisle", 168, -56, "The gardener left long ago. The clouds still water the flowers."),
}

local ById, ByZone = {}, {}
for index, m in List do
	local zone = Zones.ById[m.Zone]
	m.Index = index
	local at = Zones.place(zone, m.T, m.P)
	m.X, m.Z = at.X, at.Y
	ById[m.Id] = m
	ByZone[m.Zone] = ByZone[m.Zone] or {}
	table.insert(ByZone[m.Zone], m)
end

return {
	List = List,
	ById = ById,
	ByZone = ByZone,
	Radius = 24,
	GemsPerLandmark = 15,
	ZoneCompleteGems = 60, -- khám phá đủ 3 địa danh của một vùng
	-- Rương: hiện ra ở chỗ ngẫu nhiên, ai mở trước thì lấy, mở xong biến mất; một lúc sau rương khác hiện ở chỗ khác
	Chests = {
		Land = 4, Wild = 1, -- số rương còn đó cùng lúc trên mỗi vùng, ở các cảnh lẻ ngoài đất hoang của vùng
		Delay = { 60, 180 }, -- giây tới khi rương kế tiếp hiện ra
		-- Trong rương (nhân thêm Loot của loại rương). Coins, Xp = số lần phần thưởng của một con quái cùng cấp; Gems, Ore = ít nhất, nhiều nhất; Gem = tỉ lệ có đá quý của vùng
		Coins = 2, Xp = 1.5, Gems = { 1, 2 }, Ore = { 3, 6 }, Gem = 0.12,
		-- Loot: nhân phần thưởng. Color: màu đai, ánh sáng
		Kinds = {
			{ Id = "wood", Name = "Wooden Chest", Rarity = "Uncommon", Weight = 70, Loot = 1, Color = Color3.fromRGB(196, 138, 82) },
			{ Id = "silver", Name = "Silver Chest", Rarity = "Rare", Weight = 24, Loot = 2.2, Color = Color3.fromRGB(196, 216, 246) },
			{ Id = "gold", Name = "Golden Chest", Rarity = "Legendary", Weight = 6, Loot = 5, Color = Color3.fromRGB(255, 200, 62) },
		} :: { any },
	},
}
