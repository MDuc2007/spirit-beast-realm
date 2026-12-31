-- Toàn bộ công thức dùng chung cho server (tính thật) và client (hiển thị).
local Config = script.Parent.Config
local Events = require(Config.Events)
local Game = require(Config.Game)
local Gear = require(Config.Gear)
local Heroes = require(Config.Heroes)
local Pets = require(Config.Pets)
local Quests = require(Config.Quests)
local Rarities = require(Config.Rarities)
local SkillLevels = require(Config.SkillLevels)
local Stats = require(Config.Stats)
local Styles = require(Config.Styles)
local Weapons = require(Config.Weapons)
local Zones = require(Config.Zones)

local F = {}

-- ===== Cấp độ =====
function F.xpForLevel(level: number): number
	return math.floor(36 * level ^ 1.95 + 24)
end

-- ===== Quái =====
-- Quái trâu thêm theo cấp: người chơi mạnh lên theo cấp số nhân (vũ khí, trang bị, điểm), máu quái phải theo kịp.
-- Đo bằng tools/sim/balance: người đúng cấp (đồ Rare, chưa nâng cấp gì) hạ quái thường trong khoảng 10 giây, trùm chừng ba phút nếu đi một mình
function F.toughness(level: number): number
	return 1 + (level / 28) ^ 2.3
end

function F.enemyHp(def): number
	local hp = (22 * def.Level ^ 1.62 + 25) * F.toughness(def.Level)
	hp *= 1.4 + 0.9 * math.min(1, def.Level / 14) -- vài con đầu game vẫn nhanh gục
	return math.floor(if def.Boss then hp * 15 else hp)
end

function F.enemyDamage(def): number
	local dmg = 2 + def.Level * (0.9 + 0.004 * def.Level) -- nhẹ tay lúc đầu game, gắt dần về sau
	dmg *= 2 + 2.4 * math.min(1, def.Level / 20) -- người đúng cấp trúng chừng 12 đòn quái thường, 7 đòn trùm thì gục
	return math.floor(if def.Boss then dmg * 1.6 else dmg)
end

function F.enemyXp(def): number
	local xp = (9 * def.Level ^ 1.28 + 6) * F.toughness(def.Level) ^ 0.25 -- quái trâu hơn thì thưởng cũng nhiều hơn
	return math.floor(if def.Boss then xp * 25 else xp)
end

-- Thước đo giá hàng theo cấp: giá chế đồ, giá ở Travelling Market tính theo số này
function F.coinWorth(def): number
	local c = (6 * def.Level ^ 1.3 + 6) * F.toughness(def.Level) ^ 0.25
	return math.floor(if def.Boss then c * 30 else c)
end

-- Vàng quái thật sự cho: chỉ là một phần của thước đo giá, để đồ không rẻ quá so với tiền kiếm được
F.CoinShare = 0.4
function F.enemyCoins(def): number
	return math.max(1, math.floor(F.coinWorth(def) * F.CoinShare))
end

-- Thưởng một lượt săn thưởng (chưa nhân các mức cộng thêm)
function F.bountyReward(def, count: number)
	if def.Boss then
		local boss = Quests.Boss
		return { Coins = math.floor(F.enemyCoins(def) * boss.Share), Xp = math.floor(F.enemyXp(def) * boss.Share), Gems = boss.Gems, Items = { stone = boss.Stones, core = boss.Cores } }
	end
	local mult = Quests.BountyMultiplier * count / 5 / 3
	return { Coins = math.floor(F.enemyCoins(def) * mult), Xp = math.floor(F.enemyXp(def) * mult), Gems = Quests.BountyGems, Items = { stone = Quests.BountyStones, core = Quests.BountyCores } }
end

-- ===== Pet =====
function F.petXpForLevel(level: number, rarity: string): number
	return math.floor((60 * level ^ 1.6 + 40) * (0.6 + 0.4 * Rarities[rarity].Rank))
end

function F.petPower(pet): number
	local def = Pets.ById[pet.Id]
	return if def then def.Power * Pets.Tiers[pet.Tier].Mult * (1 + 0.01 * (pet.Lv - 1)) else 0
end

function F.petBonus(data): number -- tổng % từ pet đang mang
	local total = 0
	for _, id in data.Equipped do
		local pet = data.Pets[id]
		if pet then
			total += F.petPower(pet)
		end
	end
	return total
end

function F.petName(pet): string
	local def, tier = Pets.ById[pet.Id], Pets.Tiers[pet.Tier]
	return if tier.Name ~= "" then tier.Name .. " " .. def.Name else def.Name
end

-- ===== Trang bị & phụ kiện =====
-- Bậc sức mạnh: đồ theo vùng lấy số thứ tự vùng, đồ của các chế độ tự ghi Tier
function F.gearTier(gear): number
	return gear.Tier or Gear.SetById[gear.Set].Index
end

local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }
function F.gearName(gear): string
	return Gear.SetById[gear.Set].Name .. " " .. Gear.SlotById[gear.Slot].Name .. (if gear.Tier then " " .. (ROMAN[gear.Tier] or gear.Tier) else "")
end

function F.gearMain(gear): (string, number)
	local slot = Gear.SlotById[gear.Slot]
	local value = (slot.Base + slot.Step * (F.gearTier(gear) - 1)) * Gear.RarityMult[gear.Rarity] * (1 + Gear.LevelBonus * gear.Lv)
	return slot.Main, value
end

function F.gearScore(gear): number
	local main, value = F.gearMain(gear)
	local score = value / Stats[main].Base
	for _, sub in gear.Subs do
		score += sub[2] / Stats[sub[1]].Base
	end
	return math.floor(score * 25)
end

function F.enhanceCost(gear): (number, number) -- vàng, đá
	local rank, tier = Rarities[gear.Rarity].Rank, F.gearTier(gear)
	local n = gear.Lv + 1
	-- mỗi bậc đắt gấp 3; từ bậc 8 (cấp 200 trở lên) tiền kiếm được tăng chậm nên giá chỉ thêm 35% mỗi bậc
	return math.floor(120 * n ^ 1.6 * rank * 3 ^ (math.min(tier, 7) - 1) * 1.35 ^ math.max(0, tier - 7)), math.ceil(n * rank * 0.5)
end

-- rng: đối tượng Random của server
-- tier: chỉ dùng cho bộ riêng của các chế độ
function F.rollGear(rng, setId: string, slotId: string, rarity: string, tier: number?)
	local set = Gear.SetById[setId]
	local power = if set.Mode then tier or 1 else nil
	local pool = table.clone(Gear.SubPool)
	local main = Gear.SlotById[slotId].Main
	local at = table.find(pool, main)
	if at then
		table.remove(pool, at)
	end
	local subs = {}
	for _ = 1, Gear.Subs[rarity] do
		local stat = table.remove(pool, rng:NextInteger(1, #pool)) :: string
		local value = Stats[stat].Base * (0.7 + 0.6 * rng:NextNumber()) * (1 + 0.3 * ((power or set.Index) - 1)) * Gear.RarityMult[rarity]
		table.insert(subs, { stat, math.floor(value * 10 + 0.5) / 10 })
	end
	return { Set = setId, Slot = slotId, Rarity = rarity, Lv = 0, Subs = subs, Tier = power }
end

function F.setCounts(data): { [string]: number }
	local counts = {}
	for _, uid in data.Worn do
		local gear = data.Gear[uid]
		if gear then
			counts[gear.Set] = (counts[gear.Set] or 0) + 1
		end
	end
	return counts
end

-- ===== Tổng chỉ số cộng thêm (%) =====
function F.heroStats(heroId: string, stars: number)
	local out = {}
	for stat, value in Heroes.ById[heroId].Stats do
		out[stat] = value * (1 + Heroes.StarBonus * stars)
	end
	return out
end

function F.bonuses(data)
	local sum = {}
	for _, stat in Stats.Order do
		sum[stat] = 0
	end
	local function add(list)
		for stat, value in list do
			sum[stat] += value
		end
	end
	add(F.heroStats(data.Hero, data.Heroes[data.Hero] or 0))
	for _, uid in data.Worn do
		local gear = data.Gear[uid]
		if gear then
			local main, value = F.gearMain(gear)
			sum[main] += value
			for _, sub in gear.Subs do
				sum[sub[1]] += sub[2]
			end
		end
	end
	for setId, count in F.setCounts(data) do
		local set = Gear.SetById[setId]
		if count >= 3 then
			add(set.Bonus3)
		end
		if count >= 6 then
			add(set.Bonus6)
		end
	end
	return sum
end

-- ===== Người chơi =====
function F.boostActive(data, id: string, now: number): boolean
	local expires = data.Boosts[id]
	return expires ~= nil and expires > now
end

-- ===== Vũ khí =====
function F.weaponLevel(data, id: string?): number
	return data.WeaponLv[id or data.Weapon] or 0
end

function F.weaponDamage(id: string, level: number): number
	return (Weapons.ById[id] or Weapons.List[1]).Damage * (1 + Weapons.LevelBonus * level)
end

-- Giá lên cấp kế tiếp: vàng, đá, Boss Core
function F.weaponUpgradeCost(id: string, level: number): (number, number, number)
	local def, n = Weapons.ById[id], level + 1
	local rank = Rarities[def.Rarity].Rank
	return math.floor(math.max(40, Weapons.CoinRate * def.Value * n ^ 1.3)), math.ceil(n * (0.5 + rank * 0.4)), if n >= Weapons.CoreFrom then 1 + (n - Weapons.CoreFrom) // 4 else 0
end

-- Bậc hào quang 0-3 theo cấp nâng
function F.weaponGlow(level: number): number
	local tier = 0
	for i, at in Weapons.Glow do
		if level >= at then
			tier = i
		end
	end
	return tier
end

function F.damage(data, now: number, bonus): number
	local b = bonus or F.bonuses(data)
	local dmg = F.weaponDamage(data.Weapon, F.weaponLevel(data))
		* (1 + 0.035 * data.Stats.Power)
		* (1 + 0.01 * (data.Level - 1))
		* (1 + F.petBonus(data) / 100)
		* (1 + b.Damage / 100)
	return if F.boostActive(data, "damage", now) then dmg * 1.5 else dmg
end

-- Tên vũ khí theo kiểu đánh: Iron Sword của cung thủ là Iron Bow
function F.weaponName(id: string, styleId: string?): string
	local def = Weapons.ById[id]
	local noun = styleId and Styles.ById[styleId] and Styles.ById[styleId].Weapon
	return if noun then `{def.Short} {noun}` else def.Name
end

function F.maxHealth(data, bonus): number
	local b = bonus or F.bonuses(data)
	return math.floor((130 + 12 * (data.Level - 1) + 16 * data.Stats.Vitality) * (1 + b.Health / 100))
end

function F.damageTaken(raw: number, bonus): number
	return raw * 100 / (100 + math.max(0, bonus.Defense))
end

function F.walkSpeed(data, bonus): number
	local b = bonus or F.bonuses(data)
	return (20 + math.min(10, 0.08 * data.Stats.Agility)) * (1 + math.min(60, b.Speed) / 100)
end

function F.critChance(data, bonus): number
	local b = bonus or F.bonuses(data)
	return math.min(0.8, 0.05 + 0.002 * data.Stats.Agility + b.Crit / 100)
end

function F.critMult(bonus): number
	return Game.CritMultiplier + bonus.CritDmg / 100
end

function F.cooldown(base: number, bonus): number
	return base / (1 + math.min(100, bonus.Haste) / 100)
end

function F.coinMult(data, now: number, bonus): number
	local b = bonus or F.bonuses(data)
	local m = (1 + F.petBonus(data) / 200) * (1 + b.Coins / 100) * (1 + 0.005 * data.Stats.Luck) * Events.mult("coin")
	return if F.boostActive(data, "coin", now) then m * 2 else m
end

function F.xpMult(data, now: number, bonus): number
	local b = bonus or F.bonuses(data)
	local m = (1 + b.Xp / 100) * Events.mult("xp")
	return if F.boostActive(data, "xp", now) then m * 2 else m
end

function F.luck(data, now: number, bonus): number
	local b = bonus or F.bonuses(data)
	local m = (1 + 0.004 * data.Stats.Luck) * (1 + b.Luck / 100) * Events.mult("luck")
	return if F.boostActive(data, "luck", now) then m * 2 else m
end

-- Giá vật phẩm hiện tại (đã tính ngày hội giảm giá): loại tiền, tổng tiền. nil = không bán
function F.itemCost(item, level: number, amount: number): (string?, number)
	local off = Events.mult("price")
	if item.CoinCost then
		return "Coins", math.floor(item.CoinCost * (1 + level * 0.5) * off) * amount
	elseif item.Cost then
		return "Gems", math.max(1, math.floor(item.Cost * off)) * amount
	end
	return nil, 0
end

-- Danh sách { Id, Chance(%) } sau khi áp dụng may mắn cho pet Hiếm trở lên.
function F.eggChances(egg, luck: number)
	local total, out = 0, {}
	for _, entry in egg.Pool do
		local rank = Rarities[Pets.ById[entry[1]].Rarity].Rank
		local weight = entry[2] * (if rank >= 3 then luck else 1)
		total += weight
		table.insert(out, { Id = entry[1], Chance = weight })
	end
	for _, entry in out do
		entry.Chance = entry.Chance / total * 100
	end
	return out
end

function F.combatPower(data, now: number, bonus: any?): number
	local b = bonus or F.bonuses(data)
	local crit = 1 + F.critChance(data, b) * (F.critMult(b) - 1)
	crit *= 1 + SkillLevels.Power * SkillLevels.extra(data, data.Hero) -- cấp chiêu góp thêm một chút
	return math.floor(F.damage(data, now, b) * crit * 3 + F.maxHealth(data, b) * (1 + b.Defense / 100) * 0.5)
end

-- Cấp của một nhân vật: đang dùng thì đọc Level, còn lại đọc phần đã cất; chưa chơi lần nào là 1
function F.heroLevel(data, heroId: string): number
	if heroId == data.Hero then
		return data.Level
	end
	local saved = data.HeroLv and data.HeroLv[heroId]
	return saved and saved.Level or 1
end

-- Cấp cao nhất trong các nhân vật: dùng cho những gì của chung tài khoản (giá hàng, trứng, thuyền, trao đổi, thành tựu, bảng xếp hạng)
function F.topLevel(data): number
	local best = data.Level
	for _, saved in data.HeroLv or {} do
		best = math.max(best, saved.Level or 1)
	end
	return best
end

-- Vũ khí mạnh nhất đang có mà cấp này cầm được
function F.bestWeapon(data, level: number): string
	local best, power = "wood", 0
	for id in data.Weapons do
		local def = Weapons.ById[id]
		if def and def.Level <= level then
			local value = F.weaponDamage(id, F.weaponLevel(data, id)) * def.Speed
			if value > power then
				best, power = id, value
			end
		end
	end
	return best
end

-- Vùng cao nhất người chơi đủ cấp vào
function F.topZone(level: number)
	local best = Zones.List[1]
	for _, zone in Zones.List do
		if level >= zone.Level then
			best = zone
		end
	end
	return best
end

-- Bốn chiêu (Z X C V) của nhân vật đang dùng, hoặc của heroId, đã tính cấp chiêu (Config/SkillLevels)
function F.skills(data, heroId: string?)
	return SkillLevels.forHero(data, heroId or data.Hero)
end

return F
