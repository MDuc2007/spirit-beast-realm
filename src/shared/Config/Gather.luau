--[[
	Chặt cây, đào đá, câu cá. Cây có vạch sơn đỏ mọc rải trên đảo; đá và quặng nằm trong hầm mỏ của từng đảo (server/World/Caves);
	câu ở hồ, sông. Gỗ và đá dùng để chế đồ (Config/Craft) và nâng dụng cụ. Luật chơi chạy ở GatherService, FishService.
]]
local F = require(script.Parent.Parent.Formulas)
local Fish = require(script.Parent.Fish)
local Rarities = require(script.Parent.Rarities)
local WorldMap = require(script.Parent.Parent.WorldMap)
local Zones = require(script.Parent.Zones)

local rgb = Color3.fromRGB

local Gather = {
	-- Hai đảo liền nhau dùng chung một loại gỗ, một loại đá
	WoodOf = { meadow = "oakwood", forest = "oakwood", desert = "frostwood", snow = "frostwood", volcano = "emberwood", crystal = "emberwood", swamp = "spiritwood", sakura = "spiritwood", thunder = "stormwood", sky = "stormwood" } :: { [string]: string },
	StoneOf = { meadow = "roughstone", forest = "roughstone", desert = "granite", snow = "granite", volcano = "obsidian", crystal = "obsidian", swamp = "hauntstone", sakura = "hauntstone", thunder = "skystone", sky = "skystone" } :: { [string]: string },

	-- ===== Nghề và dụng cụ =====
	Jobs = {
		{ Id = "wood", Name = "Woodcutting", Tool = "Axe", Icon = "axe", Verb = "Chop", Color = rgb(96, 184, 84), Hint = "Chop trees with a red paint ring. Every zone has some." },
		{ Id = "mine", Name = "Mining", Tool = "Pickaxe", Icon = "pickaxe", Verb = "Mine", Color = rgb(240, 156, 62), Hint = "Enter a zone's mine and break rocks and ore veins." },
		{ Id = "fish", Name = "Fishing", Tool = "Rod", Icon = "rod", Verb = "Fish", Color = rgb(62, 168, 236), Hint = "Stand near any water and cast. Pull when the fish bites!" },
	},
	MaxLevel = 30,
	-- Power: sức một nhát (cây, đá có Hp). Rod: thêm bề ngang vùng xanh khi kéo cá. Level: cấp nghề cần có. Cost: giá để lên bậc này
	Tiers = {
		{ Name = "Worn", Power = 1, Rod = 0, Level = 1, Color = rgb(150, 142, 134) },
		{ Name = "Iron", Power = 1.6, Rod = 0.03, Level = 3, Color = rgb(196, 206, 224), Cost = { Coins = 3000, Items = { oakwood = 20, roughstone = 20 } } },
		{ Name = "Steel", Power = 2.4, Rod = 0.06, Level = 8, Color = rgb(108, 176, 255), Cost = { Coins = 40000, Items = { oakwood = 40, frostwood = 25, granite = 25 } } },
		{ Name = "Sunforged", Power = 3.4, Rod = 0.09, Level = 14, Color = rgb(255, 190, 54), Cost = { Coins = 400000, Items = { frostwood = 60, granite = 60, emberwood = 30, obsidian = 30 } } },
		{ Name = "Astral", Power = 5, Rod = 0.13, Level = 21, Color = rgb(202, 124, 255), Cost = { Coins = 3000000, Items = { emberwood = 90, obsidian = 90, core = 5 } } },
		{ Name = "Seraphic", Power = 7, Rod = 0.17, Level = 27, Color = rgb(255, 226, 130), Cost = { Coins = 30000000, Items = { spiritwood = 120, hauntstone = 120, stormwood = 60, skystone = 60, core = 12 } } },
	} :: { any },

	-- ===== Cây và đá =====
	Reach = 16, -- xa hơn thì nhát chặt không tính
	Swing = 0.95, -- giây mỗi nhát ở cấp 1
	Impact = 0.32, -- lưỡi chạm vào sau chừng này giây (khớp dáng vung trong MotionClips)
	Trees = 12, -- số cây sống cùng lúc trên một đảo
	TreeDelay = { 35, 80 }, -- giây tới khi cây mới mọc chỗ khác
	Rocks = 14, -- số tảng còn nguyên cùng lúc trong một hầm (hầm có Caves.Spots chỗ)
	RockDelay = { 20, 50 },
	-- theo bậc của vùng (1: đồng cỏ, rừng; 2: sa mạc, tuyết; 3: núi lửa, pha lê; 4: đầm lầy, hoa anh đào; 5: cao nguyên sấm, thánh địa mây)
	Hp = { 5, 8, 12, 15, 18 },
	Xp = { 8, 14, 22, 32, 44 },
	Tree = { Min = 2, Max = 4 },
	-- Trong hầm: mỗi lần đá mọc lại thì quay xem ra gì
	Vein = {
		stone = { Weight = 66, Min = 2, Max = 4, Hp = 1, Xp = 1 },
		ore = { Weight = 30, Min = 1, Max = 2, Hp = 1.5, Xp = 1.6 },
		gem = { Weight = 4, Min = 1, Max = 1, Hp = 2.5, Xp = 4 },
	} :: { [string]: any },

	-- ===== Hầm mỏ =====
	Cave = { X = 2300, Y = 330, Z = -1500, Gap = 500, Radius = 58 }, -- X trên 1500 (ngoài thế giới), xa dãy phòng phụ bản X từ 3000, Z = 3000; hầm của vùng thứ i nằm ở Z + (i - 1) * Gap

	-- ===== Câu cá =====
	Fishing = {
		Min = 5, Max = 34, -- quãng ném tính từ người
		Wait = { 3, 8 }, -- giây chờ cá cắn
		Bite = 1.4, -- giây để giật cần sau khi cá cắn
		Lag = 0.6, -- bù độ trễ mạng
		Stage = 7, -- giây tối đa cho một lần kéo
		Misses = 2, -- kéo trượt chừng này lần thì cá thoát
		Rest = 1.2, Scared = 3, -- giây nghỉ sau khi câu xong, sau khi kéo quá sớm
		-- Pulls: số lần kéo trúng; Period: giây vạch chạy từ đầu này sang đầu kia; Width: bề ngang vùng xanh (0..1); Kills: giá bán tính bằng số quái
		Rarity = {
			Common = { Weight = 60, Pulls = 1, Period = 1.35, Width = 0.32, Kills = 3, Xp = 8 },
			Rare = { Weight = 27, Pulls = 2, Period = 1.15, Width = 0.27, Kills = 8, Xp = 16 },
			Epic = { Weight = 10, Pulls = 2, Period = 0.95, Width = 0.22, Kills = 22, Xp = 34 },
			Legendary = { Weight = 3, Pulls = 3, Period = 0.8, Width = 0.19, Kills = 70, Xp = 80 },
		} :: { [string]: any },
		LakeChance = 0.45, -- câu ở hồ lớn: tỉ lệ ra cá hồ (hồ nào cũng có) thay vì cá riêng của vùng
		Trophy = 0.9, -- dài hơn chừng này phần của cỡ lớn nhất thì được 2 con
	},
}

Gather.Fish, Gather.FishById, Gather.FishOf = Fish.List, Fish.ById, Fish.ByZone

Gather.JobById = {} :: { [string]: any }
for _, job in Gather.Jobs do
	Gather.JobById[job.Id] = job
end

-- Bậc 1..5 của vùng
function Gather.rank(zoneId: string): number
	return (Zones.ById[zoneId].Index + 1) // 2
end

-- ===== Cấp nghề =====
function Gather.need(level: number): number
	return math.floor(28 * level ^ 1.35)
end

-- Cấp, kinh nghiệm trong cấp, kinh nghiệm cần để lên cấp sau (0 = đã tối đa) từ tổng kinh nghiệm của nghề
function Gather.level(total: number?): (number, number, number)
	local left, level = total or 0, 1
	while level < Gather.MaxLevel and left >= Gather.need(level) do
		left -= Gather.need(level)
		level += 1
	end
	return level, left, if level < Gather.MaxLevel then Gather.need(level) else 0
end

function Gather.swingTime(level: number): number
	return Gather.Swing * (1 - 0.012 * (level - 1))
end

-- Tỉ lệ được thêm một món mỗi lần chặt đổ, đập vỡ
function Gather.extra(level: number): number
	return 0.03 * (level - 1)
end

-- ===== Cá: hệ số =====
function Gather.fishValue(def): number
	local zone = Zones.ById[def.Zone]
	return F.enemyCoins({ Level = if zone then (zone.Level + zone.MaxLevel) // 2 else 60 }) * Gather.Fishing.Rarity[def.Rarity].Kills
end

-- Trọng số từng độ hiếm: cấp nghề và bậc cần làm cá hiếm dễ cắn hơn
function Gather.fishWeight(rarity: string, level: number, tier: number): number
	local rank = Rarities[rarity].Rank - 1
	return Gather.Fishing.Rarity[rarity].Weight * (1 + rank * (0.02 * (level - 1) + 0.12 * (tier - 1)))
end

-- Vạch chạy qua chạy lại: chỗ của nó (0..1) sau t giây
function Gather.needle(t: number, period: number): number
	local k = (t / period) % 2
	return if k > 1 then 2 - k else k
end

-- Mặt nước câu được tại (x, z): "lake" | "pond" và độ cao, nil = không phải nước
function Gather.water(x: number, z: number): (string?, number?)
	if WorldMap.dockAt(x, z) then
		return nil, nil
	end
	local river = WorldMap.waterAt(x, z)
	if river then
		return "pond", river.Top
	elseif WorldMap.lakeShore(x, z) < -8 then
		return "lake", WorldMap.WaterLevel
	end
	return nil, nil
end

-- ===== Hầm mỏ =====
function Gather.caveCenter(zoneId: string): Vector3
	local c = Gather.Cave
	return Vector3.new(c.X, c.Y, c.Z + (Zones.ById[zoneId].Index - 1) * c.Gap)
end

-- Vị trí này nằm trong hầm của vùng nào, nil = không ở trong hầm
function Gather.caveAt(at: Vector3): string?
	local c = Gather.Cave
	if at.Y < 280 or math.abs(at.X - c.X) > c.Radius * 1.6 then
		return nil
	end
	local index = math.round((at.Z - c.Z) / c.Gap) + 1
	local zone = Zones.List[index]
	return if zone and math.abs(at.Z - c.Z - (index - 1) * c.Gap) < c.Radius * 1.6 then zone.Id else nil
end

return Gather
