local rgb = Color3.fromRGB

-- Thuyền mua bằng vàng. Speed: stud mỗi giây (giữ dưới 96). Seats gồm cả người lái. Length, Width: thân thuyền, phải khớp Models/BoatModels.
local List = {
	{ Id = "raft", Name = "Driftwood Raft", Rarity = "Common", Level = 1, Cost = 0, Speed = 40, Turn = 2.6, Seats = 2, Length = 12, Width = 8, Color = rgb(196, 146, 92) },
	{ Id = "skiff", Name = "Sailing Skiff", Rarity = "Uncommon", Level = 8, Cost = 4000, Speed = 52, Turn = 2.4, Seats = 3, Length = 17, Width = 8, Color = rgb(84, 176, 236) },
	{ Id = "sloop", Name = "Jade Sloop", Rarity = "Rare", Level = 24, Cost = 48000, Speed = 64, Turn = 2.1, Seats = 4, Length = 21, Width = 9, Color = rgb(76, 190, 132) },
	{ Id = "longboat", Name = "Dragon Longboat", Rarity = "Epic", Level = 48, Cost = 380000, Speed = 78, Turn = 2, Seats = 6, Length = 27, Width = 9, Color = rgb(150, 96, 232) },
	{ Id = "phoenix", Name = "Phoenix Galleon", Rarity = "Legendary", Level = 85, Cost = 3600000, Speed = 92, Turn = 1.9, Seats = 6, Length = 30, Width = 11, Color = rgb(255, 120, 52) },
}
local ById = {}
for index, def in List do
	def.Index = index
	ById[def.Id] = def
end

return {
	List = List,
	ById = ById,
	-- Đồ trôi trên biển: Weight = tỉ lệ xuất hiện, Coins / Xp = số lần phần thưởng của một con quái cùng cấp người nhặt
	Drift = {
		Count = 40,
		Respawn = { 40, 90 }, -- giây
		Kinds = {
			crate = { Name = "Floating Crate", Weight = 50, Coins = 4, Xp = 0 },
			barrel = { Name = "Drifting Barrel", Weight = 32, Coins = 2, Xp = 3 },
			chest = { Name = "Sunken Treasure", Weight = 10, Coins = 14, Xp = 4, Gems = { 2, 5 }, Stone = 2 },
			bottle = { Name = "Message in a Bottle", Weight = 8, Coins = 2, Xp = 2, Gems = { 1, 3 }, Ticket = 0.12 },
		},
	},
}
