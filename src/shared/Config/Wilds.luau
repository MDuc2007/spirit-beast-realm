--[[
	Đất hoang giữa các vùng: bầy quái lang thang, tiểu trùm, làng nhỏ, trạm nghỉ, tháp canh, phế tích.
	Mọi thứ tự theo bản đồ: chỗ đặt do WorldService.wild chọn, quái lấy của vùng gần nhất.
	Máy chủ: Services/WildsService (quái), World/Settlements (hình). Cả hai phía phải nạp file này trước khi vẽ quái,
	vì tiểu trùm được ghi thêm vào Enemies.ById ở cuối file.
]]
local Enemies = require(script.Parent.Enemies)
local MobSkills = require(script.Parent.MobSkills)
local Zones = require(script.Parent.Zones)

local rgb = Color3.fromRGB

local Wilds = {
	-- Bầy quái: chỉ sinh quanh người chơi đang ở ngoài trời, hết người thì mất
	Packs = {
		Size = { 3, 5 }, -- số con một bầy
		Near = 3, -- quanh một người (trong Sight stud) nhiều nhất chừng này bầy
		Total = 24, -- cả máy chủ
		Ring = { 100, 190 }, -- sinh cách người chơi bao xa
		Sight = 240,
		Forget = 330, -- không còn ai trong chừng này stud thì dọn bầy
		Respawn = 45, -- diệt xong một bầy thì chỗ đó (bán kính Gap) nghỉ chừng này giây
		Gap = 70, -- hai bầy cách nhau ít nhất
		Clear = 50, -- cách tim đường
		Town = 460, -- cách tâm thị trấn
		Above = 6, -- quái trong bầy không hơn người chơi quá chừng này cấp, trừ khi cả vùng đều hơn
		Elite = 0.1,
	},
	-- Tiểu trùm: mỗi vùng một con, đổi chỗ ngẫu nhiên giữa vài hang
	Mini = {
		Dens = 3, -- số chỗ mỗi vùng
		Respawn = 480, -- giây
		First = { 20, 150 }, -- máy chủ mở bao lâu thì ra lần đầu
		Hp = 14, -- lần máu quái thường cùng cấp
		Damage = 1.7,
		Reward = 12, -- lần vàng, kinh nghiệm của quái thường
		Gems = { 4, 8 },
		Calm = 45, -- không ai đánh chừng này giây thì hồi đầy máu
		Below = 15, -- báo cho người thấp hơn nó tối đa chừng này cấp...
		Over = 45, -- ...hoặc cao hơn tối đa chừng này
		Close = 900, -- ai ở gần chừng này stud thì cấp nào cũng báo
	},
	-- Đồ rơi từ tiểu trùm, mỗi người góp đủ sát thương quay riêng. Step = cộng thêm cho mỗi vùng sau đồng cỏ
	Loot = {
		Ore = { 5, 8, Step = 0.8 },
		Gem = { Chance = 0.5, Step = 0.05 }, -- quá 1 thì phần dư là tỉ lệ viên thứ hai
		Core = { Chance = 0.5, Step = 0.05 },
		Stone = { 3, 5, Step = 0.8 },
		Gear = 0.6,
		Tickets = { { Id = "gearticket", Chance = 0.2, Step = 0.03 }, { Id = "heroticket", Chance = 0.06, Step = 0.02 } },
	},
	-- Khu dân cư: Every = cứ chừng này stud đường nối thì một chỗ; Order = thứ tự các kiểu dọc theo cả bản đồ
	Places = {
		Every = 330,
		Most = 3, -- nhiều nhất trên một đường
		Order = { "village", "tower", "rest", "ruin" },
		Radius = { village = 24, rest = 14, tower = 11, ruin = 15 },
		Lost = 1, -- số phế tích nằm sâu trong đất hoang của mỗi vùng
	},
	ByZone = {} :: { [string]: any }, -- [mã vùng] = tiểu trùm
	Minis = {} :: { any },
}

-- Màu nhà theo vùng gần nhất
Wilds.Look = {
	meadow = { Wall = rgb(246, 232, 204), Roof = rgb(204, 88, 66), Stone = rgb(158, 156, 164) },
	forest = { Wall = rgb(214, 190, 150), Roof = rgb(74, 126, 74), Stone = rgb(126, 138, 122) },
	desert = { Wall = rgb(236, 204, 146), Roof = rgb(70, 126, 176), Stone = rgb(214, 178, 118) },
	snow = { Wall = rgb(214, 224, 238), Roof = rgb(74, 108, 170), Stone = rgb(166, 186, 210) },
	volcano = { Wall = rgb(150, 122, 116), Roof = rgb(124, 44, 44), Stone = rgb(84, 74, 84) },
	crystal = { Wall = rgb(206, 194, 236), Roof = rgb(112, 74, 190), Stone = rgb(120, 104, 170) },
	swamp = { Wall = rgb(148, 142, 116), Roof = rgb(66, 84, 78), Stone = rgb(98, 112, 104) },
	sakura = { Wall = rgb(250, 240, 232), Roof = rgb(176, 52, 60), Stone = rgb(166, 156, 164) },
	thunder = { Wall = rgb(176, 184, 204), Roof = rgb(62, 82, 138), Stone = rgb(112, 122, 148) },
	sky = { Wall = rgb(252, 250, 246), Roof = rgb(226, 178, 76), Stone = rgb(232, 230, 240) },
} :: { [string]: any }

-- Tên riêng của tiểu trùm; Of = mượn dáng con nào của vùng
local MINIS = {
	{ "meadow", "beetle", "Old Ironshell", 14 },
	{ "forest", "wolf", "Greyfang the Hungry", 29 },
	{ "desert", "scorpion", "Dune Reaper", 48 },
	{ "snow", "yeti", "Avalanche Bjorn", 75 },
	{ "volcano", "hellhound", "Cinder Maw", 107 },
	{ "crystal", "voidknight", "Sir Hollow", 154 },
	{ "swamp", "plaguetoad", "Grandfather Croak", 197 },
	{ "sakura", "kitsune", "Nine-Tailed Aiko", 238 },
	{ "thunder", "voltram", "Thunderhorn", 283 },
	{ "sky", "sunlion", "Solar Pride", 328 },
}
for _, row in MINIS do
	local base = Enemies.ById[row[2]]
	if base and Zones.ById[row[1]] then
		local def: any = table.clone(base)
		def.Id, def.Name, def.Level, def.Look = "mini_" .. row[1], row[3], row[4], base.Look or base.Id
		def.Scale, def.Mini, def.Count = base.Scale * 2.3, true, 0
		Enemies.ById[def.Id] = def
		-- dùng chiêu của con gốc, vòng báo đòn rộng hơn cho hợp thân hình
		local skill = MobSkills.ById[base.Id]
		if skill then
			local big: any = table.clone(skill)
			for _, key in { "Radius", "Width", "Length", "Reach" } do
				big[key] = big[key] and big[key] * 1.35
			end
			big.Warn *= 1.15
			MobSkills.ById[def.Id] = big
		end
		Wilds.ByZone[row[1]] = def
		table.insert(Wilds.Minis, def)
	end
end

-- Dân ở từng kiểu: { nhân vật mượn dáng, tên, vai }. {mini}, {zone}, {level} thay bằng tiểu trùm và vùng gần đó
Wilds.Folk = {
	village = {
		{ "druid", "Mira", "Villager" }, { "saint", "Elder Rowan", "Village Elder" }, { "wizard", "Pip", "Villager" },
		{ "blossom", "Hana", "Villager" }, { "berserker", "Borin", "Woodcutter" }, { "emperor", "Elder Quill", "Village Elder" },
	},
	rest = { { "thief", "Sable", "Traveler" }, { "novice", "Finn", "Traveler" }, { "icemage", "Wren", "Wanderer" } },
	tower = { { "archer", "Scout Leif", "Lookout" }, { "ronin", "Scout Ren", "Lookout" }, { "dragoon", "Captain Oda", "Lookout" } },
	ruin = { { "assassin", "Vesper", "Relic Hunter" }, { "voidking", "Mordecai", "Relic Hunter" } },
} :: { [string]: { any } }
Wilds.Lines = {
	village = {
		"Welcome, traveler! Rest your feet, {zone} is not far.",
		"{mini} trampled our fields again. It is level {level}, so be careful.",
		"Monsters roam in packs away from the road. Good hunting!",
	},
	rest = {
		"Sit by the fire. The road to {zone} is long.",
		"I saw {mini} out in the wilds. I ran the other way!",
		"Stay on the road and the packs will leave you alone.",
	},
	tower = {
		"From up here I can see all the way to {zone}.",
		"{mini} has its dens off the road. Look for the ring of bones.",
		"When {mini} falls, another takes its place a while later.",
	},
	ruin = {
		"These stones are older than {zone} itself.",
		"There is a chest in here. Someone keeps filling it up again...",
		"They say {mini} carries ore and gems in its hide.",
	},
} :: { [string]: { string } }

return Wilds
