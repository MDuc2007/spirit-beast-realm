--[[
	Giá nâng một cấp vũ khí, trang bị: vàng và một loạt nguyên liệu. Đồ càng hiếm, vùng càng xa, cấp càng cao thì càng tốn; mỗi loại đồ ngốn một thứ khác nhau:
	  vũ khí   quặng nhiều nhất, từ +4 thêm gỗ làm cán, từ +6 thêm đá quý và Boss Core
	  mũ, giáp  quặng và đá, giáp tốn nhất        giày  gỗ nhiều hơn quặng
	  nhẫn, dây chuyền, cánh  ít quặng nhưng cần đá quý từ +4
	Quặng, đá quý theo vùng của món đồ (Craft.weaponZone, Craft.gearZone); gỗ, đá lấy từ chặt cây và hầm mỏ (Config/Gather).
	Kết quả: { Coins, Items = { { mã, số lượng }, ... } }. Máy chủ (trừ đồ) và cửa sổ Gear (hiện giá) cùng đọc ở đây.
]]
local Craft = require(script.Parent.Craft)
local F = require(script.Parent.Parent.Formulas)
local Gather = require(script.Parent.Gather)
local Rarities = require(script.Parent.Rarities)
local Weapons = require(script.Parent.Weapons)
local Zones = require(script.Parent.Zones)

local Upgrade = {
	Wood = 4, Gem = 6, -- từ cấp này cần thêm gỗ, đá; đá quý
	Weapon = { Ore = 1, Wood = 0.25, Stone = 0, Gem = 1 },
	Slots = {
		Head = { Ore = 0.6, Wood = 0, Stone = 0.22, Gem = 0 },
		Body = { Ore = 0.8, Wood = 0, Stone = 0.32, Gem = 0.5 },
		Boots = { Ore = 0.4, Wood = 0.38, Stone = 0, Gem = 0 },
		Ring = { Ore = 0.3, Wood = 0, Stone = 0, Gem = 1, GemFrom = 4 },
		Neck = { Ore = 0.35, Wood = 0, Stone = 0, Gem = 1.2, GemFrom = 4 },
		Back = { Ore = 0.4, Wood = 0.22, Stone = 0, Gem = 0.8, GemFrom = 4 },
	} :: { [string]: any },
}

-- n: cấp sẽ lên; rank: bậc hiếm 1-6
local function materials(plan, n: number, rank: number, zoneId: string, stones: number, cores: number)
	local far = 1 + 0.12 * (Zones.ById[zoneId].Index - 1)
	local bulk = (3 + 2.2 * n ^ 1.35) * (0.7 + 0.3 * rank) * far
	local list = {}
	local function add(id: string, amount: number)
		amount = math.ceil(amount - 1e-6)
		if amount > 0 then
			table.insert(list, { id, amount })
		end
	end
	add(Craft.ore(zoneId), bulk * plan.Ore)
	if n >= Upgrade.Wood then
		add(Gather.WoodOf[zoneId], bulk * plan.Wood)
		add(Gather.StoneOf[zoneId], bulk * plan.Stone)
	end
	local from = plan.GemFrom or Upgrade.Gem
	if n >= from then
		add(Craft.gem(zoneId), (1 + (n - from) * 0.4) * (0.4 + rank * 0.2) * plan.Gem)
	end
	add("stone", stones)
	add("core", cores)
	return list
end

-- level: cấp đang có
function Upgrade.weapon(id: string, level: number)
	local coins, stones, cores = F.weaponUpgradeCost(id, level)
	return { Coins = coins, Items = materials(Upgrade.Weapon, level + 1, Rarities[Weapons.ById[id].Rarity].Rank, Craft.weaponZone(id), stones * 0.5, cores) }
end

function Upgrade.gear(gear)
	local coins, stones = F.enhanceCost(gear)
	return { Coins = coins, Items = materials(Upgrade.Slots[gear.Slot], gear.Lv + 1, Rarities[gear.Rarity].Rank, Craft.gearZone(gear), stones * 0.5, 0) }
end

return Upgrade
