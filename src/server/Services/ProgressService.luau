-- Kinh nghiệm, cấp độ, tiền tệ, điểm chỉ số.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Social = require(Shared.Config.Social)
local Weapons = require(Shared.Config.Weapons)
local DataService = require(script.Parent.DataService)

local ProgressService = {
	Changed = Signal.new(), -- (player): chỉ số chiến đấu thay đổi
	LeveledUp = Signal.new(), -- (player, level)
	Event = Signal.new(), -- (player, kind, target, amount): cho nhiệm vụ
}

-- Tính trước chỉ số tổng hợp, chỉ tính lại khi có thay đổi
function ProgressService.bonuses(player: Player)
	local session = DataService.session(player)
	if not session.Bonus then
		session.Bonus = F.bonuses(DataService.get(player))
	end
	return session.Bonus
end

function ProgressService.refresh(player: Player)
	local session = DataService.session(player)
	if session then
		session.Bonus = nil
		ProgressService.Changed:Fire(player)
	end
end

-- Sức mạnh cao nhất từng đạt, cho bảng xếp hạng: đổi sang nhân vật cấp thấp không bị tụt hạng
function ProgressService.bestPower(player: Player): number
	local data = DataService.get(player)
	local now = F.combatPower(data, 0)
	if now > data.BestPower then
		DataService.set(player, "BestPower", now)
	end
	return data.BestPower
end

-- Mỗi nhân vật có cấp, kinh nghiệm, điểm chỉ số và vũ khí cầm riêng: cất của nhân vật đang dùng rồi lấy của nhân vật mới ra
function ProgressService.swapHero(player: Player, heroId: string)
	local data = DataService.get(player)
	ProgressService.bestPower(player)
	DataService.set(player, { "HeroLv", data.Hero }, {
		Level = data.Level, Xp = data.Xp, StatPoints = data.StatPoints, Stats = table.clone(data.Stats), Weapon = data.Weapon,
	})
	local saved = data.HeroLv[heroId] or {}
	local level = saved.Level or 1
	local stats = { Power = 0, Vitality = 0, Agility = 0, Luck = 0 }
	for id in stats do
		stats[id] = saved.Stats and saved.Stats[id] or 0
	end
	local weapon = saved.Weapon or data.Weapon
	if not data.Weapons[weapon] or Weapons.ById[weapon].Level > level then
		weapon = F.bestWeapon(data, level)
	end
	DataService.set(player, "Hero", heroId)
	DataService.set(player, "Level", level)
	DataService.set(player, "Xp", saved.Xp or 0)
	DataService.set(player, "StatPoints", saved.StatPoints or 0)
	DataService.set(player, "Stats", stats)
	DataService.set(player, "Weapon", weapon)
end

function ProgressService.addXp(player: Player, amount: number)
	local data = DataService.get(player)
	if not data or data.Level >= Game.MaxLevel then
		return
	end
	local xp, level = data.Xp + math.floor(amount), data.Level
	local gems, points = 0, 0
	while level < Game.MaxLevel and xp >= F.xpForLevel(level) do
		xp -= F.xpForLevel(level)
		level += 1
		points += Game.PointsPerLevel
		gems += if level % 10 == 0 then Game.GemsPer10Levels else Game.GemsPerLevel
	end
	if level >= Game.MaxLevel then
		xp = 0
	end
	DataService.set(player, "Xp", xp)
	if level > data.Level then
		DataService.set(player, "Level", level)
		DataService.add(player, "StatPoints", points)
		DataService.add(player, "Gems", gems)
		ProgressService.refresh(player)
		Net.fireAll("LevelUp", player, level)
		ProgressService.LeveledUp:Fire(player, level)
		ProgressService.Event:Fire(player, "level", nil, level)
	end
end

-- Chơi cùng bạn bè + cuối tuần
function ProgressService.socialMult(player: Player): number
	local friends = DataService.session(player).Friends or 0
	local mult = 1 + math.min(Social.FriendBonusMax, Social.FriendBonus * friends)
	return if Social.isWeekend(os.time()) then mult * Social.WeekendMult else mult
end

-- Thưởng gốc, đã nhân hệ số của người chơi. Trả về số thực nhận.
function ProgressService.reward(player: Player, reward, position: Vector3?)
	local data = DataService.get(player)
	if not data then
		return
	end
	local now = os.time()
	local bonus = ProgressService.bonuses(player)
	local social = ProgressService.socialMult(player)
	local coins = math.floor((reward.Coins or 0) * F.coinMult(data, now, bonus) * social)
	local xp = math.floor((reward.Xp or 0) * F.xpMult(data, now, bonus) * social)
	local gems = reward.Gems or 0
	if coins > 0 then
		DataService.add(player, "Coins", coins)
	end
	if gems > 0 then
		DataService.add(player, "Gems", gems)
	end
	if xp > 0 then
		ProgressService.addXp(player, xp)
	end
	if position then
		Net.fire(player, "Loot", position, coins, xp, gems)
	end
	return coins, xp, gems
end

function ProgressService.start()
	Net.action("AddStat", function(player, stat, amount)
		local data = DataService.get(player)
		if not data or type(stat) ~= "string" or data.Stats[stat] == nil then
			return false
		end
		if type(amount) ~= "number" or amount ~= amount then
			return false
		end
		amount = math.clamp(math.floor(amount), 1, 1000)
		amount = math.min(amount, data.StatPoints)
		if amount <= 0 then
			return false, "No stat points left"
		end
		DataService.add(player, { "Stats", stat }, amount)
		DataService.add(player, "StatPoints", -amount)
		ProgressService.refresh(player)
		return true
	end)

	Net.action("ResetStats", function(player)
		local data = DataService.get(player)
		if not data then
			return false
		end
		local total = 0
		for _, value in data.Stats do
			total += value
		end
		if total == 0 then
			return false, "No points spent yet"
		end
		if not DataService.spend(player, "Gems", Game.StatResetCost) then
			return false, "Not enough gems"
		end
		DataService.set(player, "Stats", { Power = 0, Vitality = 0, Agility = 0, Luck = 0 })
		DataService.add(player, "StatPoints", total)
		ProgressService.refresh(player)
		return true, "Refunded " .. total .. " points"
	end)
end

return ProgressService
