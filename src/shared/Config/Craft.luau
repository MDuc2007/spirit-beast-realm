--[[
	Quặng và chế đồ. Mỗi vùng có một loại quặng (rơi từ quái và trùm) và một loại đá quý (trùm, quái tinh nhuệ), khai ở Config/Items.
	Bàn chế đồ ở khu chợ của từng vùng: chế vũ khí (các món có Craft trong Config/Weapons) và từng món trang bị thuộc bộ của vùng đó.
	Quặng cũng nâng cấp được vũ khí, trang bị: trả bằng quặng thay cho Upgrade Stone, bằng đá quý thay cho Boss Core.
]]
local Enemies = require(script.Parent.Enemies)
local F = require(script.Parent.Parent.Formulas)
local Gear = require(script.Parent.Gear)
local Weapons = require(script.Parent.Weapons)
local Zones = require(script.Parent.Zones)

local Craft = {
	-- Quái ngoài thế giới: Chance = tỉ lệ rơi quặng, Min-Max viên; Gem = tỉ lệ rơi một viên đá quý
	Drop = {
		Normal = { Chance = 0.3, Min = 1, Max = 1, Gem = 0 },
		Elite = { Chance = 1, Min = 3, Max = 5, Gem = 0.08 },
		Boss = { Chance = 1, Min = 8, Max = 12, Gem = 1, GemMax = 2 },
		Room = { Chance = 1, Min = 3, Max = 5, Gem = 0.3, GemMax = 1 }, -- trùm trong phòng Boss Challenge, Boss Rush
	},
	-- Số nguyên liệu ghi theo thứ tự vùng (đồng cỏ → thánh địa mây): vùng sau ở lại lâu hơn nên cần nhiều hơn.
	-- Gỗ và đá kiếm bằng cách chặt cây, đào mỏ (Config/Gather).
	-- Vũ khí: món đầu của vùng chỉ cần quặng, món sau mạnh hơn và cần đá quý
	Weapon = {
		{ Ore = { 14, 22, 32, 45, 60, 80, 100, 120, 140, 160 }, Gem = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, Core = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, Wood = { 10, 16, 22, 28, 36, 44, 52, 60, 68, 76 }, Stone = { 10, 16, 22, 28, 36, 44, 52, 60, 68, 76 } },
		{ Ore = { 30, 50, 75, 105, 140, 190, 230, 270, 310, 350 }, Gem = { 3, 4, 6, 8, 10, 12, 14, 16, 18, 20 }, Core = { 1, 1, 2, 3, 4, 5, 6, 7, 8, 9 }, Wood = { 22, 32, 42, 54, 68, 84, 100, 116, 132, 148 }, Stone = { 22, 32, 42, 54, 68, 84, 100, 116, 132, 148 } },
	},
	WeaponCoins = 0.35, -- vàng = phần này của giá trị vũ khí
	-- Trang bị: chọn được món, độ hiếm quay theo Odds
	Gear = {
		{ Id = "plain", Name = "Standard", Ore = { 8, 10, 12, 15, 18, 22, 26, 30, 34, 38 }, Gem = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, Wood = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }, Stone = { 5, 6, 7, 8, 10, 12, 14, 16, 18, 20 }, Kills = 40, Odds = { Rare = 70, Epic = 26, Legendary = 4 } },
		{ Id = "fine", Name = "Masterwork", Ore = { 18, 24, 30, 38, 46, 56, 64, 72, 80, 88 }, Gem = { 2, 2, 3, 3, 4, 4, 5, 5, 6, 6 }, Wood = { 8, 10, 12, 14, 17, 20, 23, 26, 29, 32 }, Stone = { 12, 15, 18, 22, 26, 30, 34, 38, 42, 46 }, Kills = 130, Odds = { Epic = 66, Legendary = 30, Mythic = 4 } },
	},
}

function Craft.ore(zoneId: string): string
	return "ore_" .. zoneId
end
function Craft.gem(zoneId: string): string
	return "gem_" .. zoneId
end

-- Nguyên liệu để chế vũ khí: { Coins, Ore, Gem, Core, Wood, Stone }. Loại gỗ, đá của vùng: Gather.WoodOf, Gather.StoneOf
function Craft.weaponCost(def)
	local list = Weapons.ByCraft[def.Craft]
	local need, i = Craft.Weapon[table.find(list, def) or 1], Zones.ById[def.Craft].Index
	return { Coins = math.floor(def.Value * Craft.WeaponCoins), Ore = need.Ore[i], Gem = need.Gem[i], Core = need.Core[i], Wood = need.Wood[i], Stone = need.Stone[i] }
end

-- Nguyên liệu để chế một món trang bị của vùng. grade: một mục của Craft.Gear
function Craft.gearCost(zoneId: string, grade)
	local zone = Zones.ById[zoneId]
	local level = zone.Level + (zone.MaxLevel - zone.Level) // 3
	return { Coins = F.coinWorth({ Level = level }) * grade.Kills, Ore = grade.Ore[zone.Index], Gem = grade.Gem[zone.Index], Core = 0, Wood = grade.Wood[zone.Index], Stone = grade.Stone[zone.Index] }
end

-- Quặng của vùng nào nâng được món này
function Craft.weaponZone(id: string): string
	local def = Weapons.ById[id]
	return def.OreZone or def.Craft or def.Zone or def.Boss and Enemies.ById[def.Boss].Zone or F.topZone(def.Level).Id
end
function Craft.gearZone(gear): string
	local set = Gear.SetById[gear.Set]
	-- đồ của các chế độ: bậc 7 đã có từ thời pha lê là vùng cuối, nên từ bậc 7 trở đi dùng quặng của vùng ngay trước nó
	local tier = gear.Tier or 1
	return set.Zone or Zones.List[math.clamp(if tier > 6 then tier - 1 else tier, 1, #Zones.List)].Id
end

return Craft
