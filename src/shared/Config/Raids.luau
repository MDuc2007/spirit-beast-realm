--[[
	Raid: cả nhóm đánh một trùm khổng lồ trong đấu trường riêng.
	Level = cấp cần để vào. Tier = bậc của trang bị Titan rơi ra (tính như số thứ tự vùng). Zone = vùng mượn cảnh và quái phụ.
	Boss được đăng ký thêm vào Enemies.ById (xem cuối Enemies.luau) nhưng không nằm trong danh sách quái ngoài thế giới.
]]
local rgb = Color3.fromRGB

local List = {
	{
		Id = "colossus", Name = "Stone Colossus", Level = 20, Tier = 3, Zone = "forest", Icon = "🗿", Color = rgb(96, 226, 170), Weapon = "colossusmaul",
		Boss = { Level = 24, Shape = "golem", Scale = 5, Element = "Earth", A = rgb(122, 126, 132), B = rgb(78, 128, 88), C = rgb(96, 255, 190), Horns = true },
	},
	{
		Id = "leviathan", Name = "Storm Leviathan", Level = 65, Tier = 5, Zone = "snow", Icon = "🐉", Color = rgb(96, 170, 255), Weapon = "stormfang",
		Boss = { Level = 72, Shape = "dragon", Scale = 4.2, Element = "Wind", A = rgb(44, 78, 156), B = rgb(130, 214, 255), C = rgb(255, 240, 120), Horns = true },
	},
	{
		Id = "worldeater", Name = "World Eater", Level = 140, Tier = 7, Zone = "crystal", Icon = "🌌", Color = rgb(206, 90, 255), Weapon = "worldender",
		Boss = { Level = 155, Shape = "humanoid", Scale = 5.6, Element = "Dark", A = rgb(54, 34, 92), B = rgb(24, 16, 48), C = rgb(255, 84, 190), Horns = true, Crown = true },
	},
}

local Raids = {
	List = List,
	ById = {} :: { [string]: any },
	-- Pha lê nuôi khiên của trùm: đứng yên, không đánh lại
	Crystal = {
		Id = "raidcrystal", Zone = "crystal", Name = "Shield Crystal", Level = 1, Shape = "crystal", Scale = 1.5, Element = "Neutral", Still = true,
		A = rgb(96, 214, 255), B = rgb(60, 110, 230), C = rgb(210, 250, 255), Count = 0,
	},
}
for index, raid in List do
	raid.Index = index
	local boss: any = raid.Boss
	boss.Id, boss.Name, boss.Zone, boss.Boss, boss.Raid, boss.Count = "raid_" .. raid.Id, raid.Name, raid.Zone, true, raid.Id, 0
	Raids.ById[raid.Id] = raid
end

return Raids
