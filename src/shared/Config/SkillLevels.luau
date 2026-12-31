--[[
	Cấp của từng chiêu: mỗi nhân vật nâng riêng 4 chiêu (Z X C V), từ cấp 1 tới MaxLevel.
	Lưu ở data.SkillLv[id nhân vật][ô chiêu dạng chữ "1".."4"] = cấp; thiếu là cấp 1. Dùng khoá chữ vì bảng số thủng lỗ không sống qua JSON.
	SkillLevels.of(nhân vật, ô, cấp) trả về chiêu đã tính đủ cấp (bản sao, có thêm Lv, Rank, Fair). Máy chủ, vạch ngắm, HUD, AUTO, hiệu ứng đều đọc bản này.
]]
local Heroes = require(script.Parent.Heroes)
local Rarities = require(script.Parent.Rarities)
local Skills = require(script.Parent.Skills)
local Weapons = require(script.Parent.Weapons)

local rgb = Color3.fromRGB

local SkillLevels = {
	MaxLevel = 10,
	-- ===== Mỗi cấp thêm =====
	Damage = 0.08, -- +8% sát thương gốc
	Support = 0.04, -- hồi máu, mức tăng sức mạnh: +4%
	Lasting = 0.02, -- khiên và cuồng nộ kéo dài thêm 2%
	Shield = 0.02, -- phần sát thương còn lọt qua khiên giảm 2%
	Cooldown = 0.015, MaxCooldown = 0.15, -- hồi nhanh hơn 1,5%, tối đa 15%
	Reach = 0.05, -- mỗi bậc (Ranks) tầm và vùng trúng rộng thêm 5%
	Pvp = 0.5, -- đánh người chơi chỉ hưởng một nửa phần sát thương cộng thêm
	Power = 0.005, -- lực chiến: mỗi cấp chiêu +0,5% phần sát thương
	-- ===== Giá =====
	CoinRate = 0.0075, -- cấp n tốn CoinRate * giá trị vũ khí ngang cấp người chơi * n^1.3 vàng
	EasyLevel = 20, EasyStep = 12, -- cấp n tính giá theo người chơi cấp 20 + 12n là cao nhất: nhân vật mới dễ nâng những cấp đầu
	CoreFrom = 7, -- từ cấp này cần thêm Boss Core
	LevelStep = 4, -- cấp n cần người chơi đạt: cấp mở chiêu + 4 * (n - 1)
	-- Bậc: mốc đổi tên, tầm và hình hiệu ứng
	Ranks = {
		{ From = 1, Name = "Rank I", Short = "I", Color = rgb(150, 164, 196) },
		{ From = 4, Name = "Rank II", Short = "II", Color = rgb(66, 186, 255) },
		{ From = 7, Name = "Rank III", Short = "III", Color = rgb(190, 108, 255) },
		{ From = 10, Name = "MAX", Short = "MAX", Color = rgb(255, 186, 40) },
	},
}

-- Bậc 1-4 của một cấp
function SkillLevels.rank(level: number): number
	local rank = 1
	for i, def in SkillLevels.Ranks do
		if level >= def.From then
			rank = i
		end
	end
	return rank
end

-- Cấp đang có của một chiêu
function SkillLevels.level(data, heroId: string, slot: number): number
	local mine = data.SkillLv and data.SkillLv[heroId]
	local level = mine and mine[tostring(slot)]
	return if type(level) == "number" and level == level then math.clamp(math.floor(level), 1, SkillLevels.MaxLevel) else 1
end

-- ===== Chiêu đã tính cấp =====
local function tenth(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

local function build(base, level: number)
	local def, up, rank = table.clone(base), level - 1, SkillLevels.rank(level)
	local more = 1 + SkillLevels.Damage * up
	def.Lv, def.Rank = level, rank
	def.Fair = (1 + SkillLevels.Damage * SkillLevels.Pvp * up) / more -- nhân thêm khi đánh người chơi
	def.Cooldown = math.floor(base.Cooldown * (1 - math.min(SkillLevels.MaxCooldown, SkillLevels.Cooldown * up)) * 100 + 0.5) / 100
	if base.Mult then
		def.Mult = base.Mult * more
	end
	if base.Burst then
		def.Burst = base.Burst * more
	end
	if base.Heal then
		def.Heal = math.min(1, base.Heal * (1 + SkillLevels.Support * up))
	end
	if base.Bonus then
		def.Bonus = base.Bonus * (1 + SkillLevels.Support * up)
		def.FairBonus = base.Bonus * (1 + SkillLevels.Support * SkillLevels.Pvp * up)
	end
	if base.Reduce then
		def.Reduce = 1 - (1 - base.Reduce) * (1 - SkillLevels.Shield * up)
	end
	if base.Pattern == "guard" or base.Pattern == "buff" then
		def.Duration = tenth(base.Duration * (1 + SkillLevels.Lasting * up))
	end
	if rank > 1 then
		for _, key in { "Range", "Cast", "Width", "Radius" } do
			if base[key] then
				def[key] = tenth(base[key] * (1 + SkillLevels.Reach * (rank - 1)))
			end
		end
	end
	return table.freeze(def)
end

local cache = {} -- [nhân vật][ô * 100 + cấp]
function SkillLevels.of(heroId: string, slot: number, level: number)
	local base = Skills.forHero(heroId)[slot]
	if not base then
		return nil
	end
	local mine = cache[heroId]
	if not mine then
		mine = {}
		cache[heroId] = mine
	end
	local key = slot * 100 + level
	local def = mine[key]
	if not def then
		def = build(base, level)
		mine[key] = def
	end
	return def
end

-- Bốn chiêu của một nhân vật ở đúng cấp người chơi đã nâng
local sets = {}
function SkillLevels.forHero(data, heroId: string)
	local level = SkillLevels.level
	local a, b, c, d = level(data, heroId, 1), level(data, heroId, 2), level(data, heroId, 3), level(data, heroId, 4)
	local key = `{heroId}/{a}/{b}/{c}/{d}`
	local set = sets[key]
	if not set then
		set = table.freeze({ SkillLevels.of(heroId, 1, a), SkillLevels.of(heroId, 2, b), SkillLevels.of(heroId, 3, c), SkillLevels.of(heroId, 4, d) })
		sets[key] = set
	end
	return set
end

-- Tổng số cấp đã nâng thêm của một nhân vật (0 = chưa nâng gì)
function SkillLevels.extra(data, heroId: string): number
	local sum = 0
	for slot = 1, 4 do
		sum += SkillLevels.level(data, heroId, slot) - 1
	end
	return sum
end

-- ===== Giá =====
-- Giá trị vũ khí ngang một cấp người chơi, nối mượt giữa các món trong Config/Weapons
local points = {}
for _, def in Weapons.List do
	if not def.Merchant and not def.Craft then
		local last = points[#points]
		if last and last[1] >= def.Level then
			last[2] = math.max(last[2], def.Value)
		else
			table.insert(points, { def.Level, def.Value })
		end
	end
end
local function worth(level: number): number
	local before = points[1]
	for _, point in points do
		if level < point[1] then
			local k = math.max(0, (level - before[1]) / (point[1] - before[1]))
			return before[2] * (point[2] / before[2]) ^ k
		end
		before = point
	end
	return before[2]
end

-- Giá từ cấp đang có lên cấp kế tiếp: vàng, đá, Boss Core
function SkillLevels.cost(heroId: string, level: number, playerLevel: number): (number, number, number)
	local n = level + 1
	local rank = Rarities[Heroes.ById[heroId].Rarity].Rank
	local value = worth(math.min(playerLevel, SkillLevels.EasyLevel + SkillLevels.EasyStep * n))
	return math.floor(math.max(40, SkillLevels.CoinRate * value * n ^ 1.3)), math.ceil(n * (0.4 + rank * 0.3)), if n >= SkillLevels.CoreFrom then 1 + (n - SkillLevels.CoreFrom) // 3 else 0
end

-- Cấp người chơi cần có để nâng chiêu ở ô slot lên cấp kế tiếp
function SkillLevels.need(slot: number, level: number): number
	return Skills.Levels[slot] + SkillLevels.LevelStep * level
end

return table.freeze(SkillLevels)
