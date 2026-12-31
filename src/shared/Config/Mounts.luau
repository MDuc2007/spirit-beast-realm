local rgb = Color3.fromRGB

-- Thú cưỡi mua bằng vàng. Speed: stud mỗi giây (giữ dưới 96, chạy bộ hết sức khoảng một nửa).
-- Id và khoá lưu ("Boats", "Boat" trong dữ liệu người chơi) giữ từ thời còn là thuyền: ai đã mua thuyền nào thì có con thú ở đúng dòng đó.
-- Saddle: người cưỡi được nâng lên chừng này stud (lưng con thú cao hơn số này 1,8, xem Models/MountModels).
local List = {
	{ Id = "raft", Name = "Meadow Pony", Rarity = "Common", Level = 1, Cost = 0, Speed = 40, Saddle = 1.8, Color = rgb(196, 146, 92) },
	{ Id = "skiff", Name = "Storm Wolf", Rarity = "Uncommon", Level = 8, Cost = 4000, Speed = 49, Saddle = 1.6, Color = rgb(84, 176, 236) },
	{ Id = "sloop", Name = "Jade Elk", Rarity = "Rare", Level = 24, Cost = 48000, Speed = 58, Saddle = 2.4, Color = rgb(76, 190, 132) },
	{ Id = "longboat", Name = "Dragon Lion", Rarity = "Epic", Level = 48, Cost = 380000, Speed = 68, Saddle = 2.2, Color = rgb(150, 96, 232) },
	{ Id = "phoenix", Name = "Phoenix", Rarity = "Legendary", Level = 85, Cost = 3600000, Speed = 80, Saddle = 2.4, Color = rgb(255, 120, 52) },
}
local ById = {}
for index, def in List do
	def.Index = index
	ById[def.Id] = def
end

return { List = List, ById = ById }
