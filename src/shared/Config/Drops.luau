--[[
	Đồ rơi từ trùm. Mỗi người góp đủ sát thương được quay riêng, không tranh nhau.
	Weapon: tỉ lệ rơi vũ khí riêng của trùm (Weapons.luau, trường Boss). Pity: chắc chắn rơi ở lần hạ thứ Pity nếu trước đó chưa rơi.
	Items: { id, tỉ lệ, ít nhất, nhiều nhất }. Zone = cộng thêm tỉ lệ cho mỗi vùng sau đồng cỏ.
	Room: hệ số tỉ lệ khi đánh trùm trong phòng riêng (Boss Challenge, Boss Rush, Dungeon, Tower), vì các chế độ đó đã có thưởng riêng.
]]
return {
	Weapon = 0.1,
	Pity = 12,
	Room = 0.35,
	Pet = 0.04,
	Core = 1, -- Boss Core mỗi lần hạ trùm ngoài thế giới; trong phòng riêng nhân với Room thành tỉ lệ
	DupeWeapon = { Id = "heroticket", Amount = 1 }, -- đã có vũ khí thì đổi thành vé
	Items = {
		{ Id = "hppotion", Chance = 1, Min = 2, Max = 4 },
		{ Id = "petfood", Chance = 0.6, Min = 1, Max = 3 },
		{ Id = "coin", Chance = 0.25, Min = 1, Max = 1 },
		{ Id = "xp", Chance = 0.25, Min = 1, Max = 1 },
		{ Id = "damage", Chance = 0.15, Min = 1, Max = 1, Zone = 0.02 },
		{ Id = "luck", Chance = 0.08, Min = 1, Max = 1, Zone = 0.02 },
		{ Id = "gearticket", Chance = 0.2, Min = 1, Max = 1, Zone = 0.04 },
		{ Id = "heroticket", Chance = 0.06, Min = 1, Max = 1, Zone = 0.02 },
	},
}
