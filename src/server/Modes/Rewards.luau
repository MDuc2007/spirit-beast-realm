-- Trao đồ rơi của Dungeon, Raid, Tower theo kế hoạch ở Config/Spoils, rồi báo cho client diễn cảnh đồ văng ra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Services = script.Parent.Parent.Services
local DataService = require(Services.DataService)
local DropService = require(Services.DropService)
local GearService = require(Services.GearService)
local ProgressService = require(Services.ProgressService)

local Rewards = {}
local rng = Random.new()

-- from: tên nguồn rơi, để thông báo khi có người nhận vũ khí
function Rewards.roll(player: Player, plan, level: number, from: string)
	local data, out = DataService.get(player), {}
	if not data then
		return out
	end
	local coins = ProgressService.reward(player, { Coins = F.enemyCoins({ Level = level }) * plan.Coins, Gems = plan.Gems })

	local weapon = plan.Weapon
	if weapon then
		local streak = (data.BossLuck[weapon.Key] or 0) + 1
		local sure = weapon.Pity and not data.Weapons[weapon.Id] and streak >= weapon.Pity
		if sure or rng:NextNumber() < weapon.Chance then
			streak = 0
			DropService.weapon(player, out, weapon.Id, from)
		end
		if weapon.Pity then
			DataService.set(player, { "BossLuck", weapon.Key }, streak)
		end
	end
	if plan.Pet and rng:NextNumber() < plan.Pet.Chance then
		DropService.pet(player, out, plan.Pet.Id)
	end
	local gear = plan.Gear
	for _ = 1, gear.Count do
		local rarity = GearService.rollRarity(gear.Weights)
		local special = rng:NextNumber() < gear.SetChance
		DropService.gear(player, out, if special then GearService.special(gear.Set, gear.Tier, rarity) else GearService.random(gear.Zone, rarity))
	end
	for _, item in plan.Items do
		if rng:NextNumber() < item.Chance then
			DropService.item(player, out, item.Id, rng:NextInteger(item.Min, item.Max))
		end
	end
	DropService.sort(out)
	Net.notify(player, `Rewards: +{plan.Gems} 💎   +{Format.number(coins)} 🪙`, "success")
	return out
end

-- Trao cho cả phòng và diễn ở vị trí position. title = chữ trên bảng liệt kê
function Rewards.all(room, plan, level: number, title: string, position: Vector3, from: string)
	for player in table.clone(room.Players) do
		local list = Rewards.roll(player, plan, level, from)
		if #list > 0 then
			Net.fire(player, "BossLoot", position, title, list)
		end
	end
end

return Rewards
