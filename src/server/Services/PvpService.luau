--[[
	Đấu người với người. Tự nguyện: cả hai phải bật PvP (attribute "Pvp"), không tính trong khu an toàn, phòng chơi, đảo AFK
	và vài giây sau khi hồi sinh. Trong đấu trường (chế độ "arena") PvP luôn bật.
	CombatService hỏi inRadius để tìm mục tiêu rồi gọi strike / afflict.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Pvp)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Gather = require(Shared.Config.Gather)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Weapons = require(Shared.Config.Weapons)
local WorldMap = require(Shared.WorldMap)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local ProgressService = require(script.Parent.ProgressService)

local PvpService = {
	Knockout = Signal.new(), -- (attacker, victim, room?): room = phòng đấu trường
}
local rng = Random.new()
local recent = {} -- [UserId người đánh] = { [UserId nạn nhân] = thời điểm được thưởng }

local function roomOf(session)
	local room = session.Room
	return if room and room.State == "running" then room else nil
end

-- Cập nhật attribute sau khi bật/tắt hoặc vào/ra phòng
function PvpService.refresh(player: Player)
	local session = DataService.session(player)
	if session then
		local room = roomOf(session)
		player:SetAttribute("Pvp", if room then room.Mode == "arena" else session.PvpOn == true)
	end
end

-- Hai người đang ở thế đối địch (chưa xét vị trí)
function PvpService.hostile(a: Player, b: Player): boolean
	if a == b or a:GetAttribute("Pvp") ~= true or b:GetAttribute("Pvp") ~= true then
		return false
	end
	local mine, theirs = DataService.session(a), DataService.session(b)
	return mine ~= nil and theirs ~= nil and roomOf(mine) == roomOf(theirs)
end

local function exposed(player: Player, room, now: number): boolean
	local session = DataService.session(player)
	local _, _, root = CharacterService.parts(player)
	if not session or not root or now - (session.SpawnedAt or 0) < Config.SpawnShield then
		return false
	elseif room then
		return room.Fighting == true
	end
	return not session.Afk and not Gather.caveAt(root.Position) and not WorldMap.isSafe(root.Position.X, root.Position.Z)
end

function PvpService.canHurt(attacker: Player, target: Player): boolean
	if not PvpService.hostile(attacker, target) then
		return false
	end
	local now, room = os.clock(), roomOf(DataService.session(attacker))
	return exposed(attacker, room, now) and exposed(target, room, now)
end

-- Cùng hình dạng với EnemyService.inRadius: { Player, Pos, Dist }
function PvpService.inRadius(attacker: Player, position: Vector3, radius: number, dir: Vector3?, minDot: number?)
	local found = {}
	if attacker:GetAttribute("Pvp") ~= true then
		return found
	end
	for _, target in Players:GetPlayers() do
		if PvpService.canHurt(attacker, target) then
			local _, _, root = CharacterService.parts(target)
			local dx, dz = root.Position.X - position.X, root.Position.Z - position.Z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist <= radius + 2 and math.abs(root.Position.Y - position.Y) < 26 and (not dir or dist < 4 or (dx * dir.X + dz * dir.Z) / dist >= (minDot or 0)) then
				table.insert(found, { Player = target, Pos = root.Position, Dist = math.max(0, dist - 2) })
			end
		end
	end
	return found
end

-- ===== Hạ gục =====
local function rewardable(attacker: Player, victim: Player): boolean
	local mine, theirs = DataService.get(attacker), DataService.get(victim)
	if mine.Level - theirs.Level > math.max(Config.LevelGapMin, mine.Level * Config.LevelGap) then
		return false
	end
	local now, list = os.clock(), recent[attacker.UserId] or {}
	for id, at in list do
		if now - at >= Config.RepeatTime then
			list[id] = nil
		end
	end
	recent[attacker.UserId] = list
	if list[victim.UserId] then
		return false
	end
	list[victim.UserId] = now
	return true
end

function PvpService.addHonor(player: Player, amount: number): number
	amount = math.floor(amount * Events.mult("honor"))
	DataService.add(player, { "Pvp", "Honor" }, amount)
	CharacterService.publish(player)
	return amount
end

local function knockout(attacker: Player, victim: Player)
	local mine, theirs = DataService.get(attacker), DataService.get(victim)
	local room = roomOf(DataService.session(attacker))
	DataService.add(attacker, { "Pvp", "Kills" }, 1)
	DataService.add(victim, { "Pvp", "Deaths" }, 1)
	DataService.session(victim).PvpAt = nil
	if room then
		Net.fireAll("PvpKill", attacker.DisplayName, victim.DisplayName, 0)
		PvpService.Knockout:Fire(attacker, victim, room)
		return
	end
	local bounty = math.min(5, theirs.Pvp.Streak) * Config.HonorPerStreak
	DataService.set(victim, { "Pvp", "Streak" }, 0)
	if rewardable(attacker, victim) then
		local streak = mine.Pvp.Streak + 1
		DataService.set(attacker, { "Pvp", "Streak" }, streak)
		DataService.set(attacker, { "Pvp", "Best" }, math.max(mine.Pvp.Best, streak))
		local honor = PvpService.addHonor(attacker, Config.Honor + bounty)
		local coins = ProgressService.reward(attacker, { Coins = F.enemyCoins({ Level = theirs.Level }) * Config.CoinKills })
		Net.notify(attacker, `Knocked out {victim.DisplayName}! +{honor} honor, +{coins} coins`, "success")
		if Config.Streaks[streak] then
			Net.fireAll("Announce", `🔥 {attacker.DisplayName} is on a {streak} knockout streak!`, Config.Streaks[streak])
		end
	else
		Net.notify(attacker, `Knocked out {victim.DisplayName}. No reward for repeat or much weaker opponents.`, "info")
	end
	Net.fireAll("PvpKill", attacker.DisplayName, victim.DisplayName, mine.Pvp.Streak)
	PvpService.Knockout:Fire(attacker, victim, nil)
end

-- Trừ máu theo tỉ lệ máu tối đa. Trả về lượng thực tế.
local function hurt(attacker: Player, target: Player, share: number, crit: boolean, relation: number): number
	local _, humanoid = CharacterService.parts(target)
	if not humanoid or share <= 0 then
		return 0
	end
	local amount = math.max(1, math.floor(humanoid.MaxHealth * share))
	local before = humanoid.Health
	humanoid:TakeDamage(amount)
	if humanoid.Health >= before then
		return 0 -- đang có ForceField
	end
	local now = os.clock()
	local mine, theirs = DataService.session(attacker), DataService.session(target)
	mine.PvpAt, theirs.PvpAt, theirs.HurtAt, theirs.PvpHurtAt = now, now, now, now
	Net.fire(attacker, "PvpHit", target, amount, crit, relation)
	Net.fire(target, "PvpHit", target, amount, crit, relation)
	if humanoid.Health <= 0 then
		knockout(attacker, target)
	end
	return amount
end

local function power(player: Player): number
	return F.combatPower(DataService.get(player), os.time(), ProgressService.bonuses(player))
end

-- cast.Skill = true nếu là chiêu; cast.Taken = phần máu mỗi người đã mất vì lần dùng chiêu này.
-- Trả về lượng máu trừ và phần máu (0..1) để tính hiệu ứng.
function PvpService.strike(attacker: Player, target: Player, mult: number, crit: boolean, cast, relation: number): (number, number)
	if not PvpService.canHurt(attacker, target) then
		return 0, 0
	end
	local ratio = math.clamp(math.sqrt(power(attacker) / math.max(1, power(target))), Config.MinRatio, Config.MaxRatio)
	local base = if cast.Skill then Config.Skill else Config.Swing / Weapons.ById[DataService.get(attacker).Weapon].Speed
	local share = base * mult * ratio * (0.9 + rng:NextNumber() * 0.2) * (if crit then Config.Crit else 1)
	local mark = DataService.session(target).Mark
	if mark and mark.Until > os.clock() then
		share *= 1 + mark.Power
	end
	share = math.min(share * CharacterService.guard(target), if cast.Skill then Config.SkillCap else Config.SwingCap)
	if cast.Skill then
		share = math.min(share, Config.CastCap - (cast.Taken[target] or 0))
		cast.Taken[target] = (cast.Taken[target] or 0) + math.max(0, share)
	end
	return hurt(attacker, target, share, crit, relation), share
end

-- Hiệu ứng hệ lên người chơi
function PvpService.afflict(attacker: Player, target: Player, status, share: number, cast, from: Vector3)
	local session = DataService.session(target)
	local _, _, root = CharacterService.parts(target)
	if not session or not root then
		return
	end
	local now, kind, duration = os.clock(), status.Kind, status.Duration or 0.35
	if kind == "burn" then
		local add = share * status.Power
		if cast.Skill then
			add = math.min(add, Config.CastCap - (cast.Taken[target] or 0))
			cast.Taken[target] = (cast.Taken[target] or 0) + math.max(0, add)
		end
		local old = if session.Burn and session.Burn.By == attacker then session.Burn.Left else 0
		session.Burn = { By = attacker, Left = old + math.max(0, add), Until = now + duration }
	elseif kind == "stun" then
		if now < (session.StunNext or 0) then
			return
		end
		duration = Config.StunTime
		session.StunUntil, session.StunNext = now + duration, now + Config.StunEvery
	elseif kind == "slow" then
		session.Slow = { Until = now + duration, Power = status.Power }
	elseif kind == "mark" then
		session.Mark = { Until = now + duration, Power = status.Power }
	elseif kind == "push" then
		-- nhân vật do máy của người chơi điều khiển nên máy đó tự đẩy theo vectơ này
		local away = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
		Net.fireAll("Status", target, "push", duration, (if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis) * status.Power)
		return
	else
		return
	end
	if kind == "stun" or kind == "slow" then
		CharacterService.refreshStats(target)
		task.delay(duration + 0.05, CharacterService.refreshStats, target)
	end
	session.Shown = session.Shown or {}
	EnemyService.showStatus(target, root.Position, session.Shown, kind, duration)
end

function PvpService.start()
	DataService.Loaded:Connect(PvpService.refresh)
	-- Thoát game khi đang thua: mất chuỗi thắng
	DataService.Leaving:Connect(function(player, data)
		local session = DataService.session(player)
		if session and session.PvpHurtAt and session.PvpAt and os.clock() - session.PvpHurtAt < Config.LockTime then
			data.Pvp.Streak = 0
		end
	end)

	Net.action("PvpToggle", function(player)
		local session = DataService.session(player)
		if not session or not DataService.get(player) then
			return false
		end
		if session.Room then
			return false, "Leave the room first"
		end
		if session.PvpOn and CharacterService.inPvp(player) then
			return false, `You're in a fight. Try again in {math.ceil(Config.LockTime - (os.clock() - session.PvpAt))}s`
		end
		session.PvpOn = not session.PvpOn
		PvpService.refresh(player)
		return true, if session.PvpOn then "PvP is ON. Other PvP players can attack you outside safe areas." else "PvP is OFF"
	end)

	-- Cháy theo thời gian
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local session = DataService.session(player)
				local burn = session and session.Burn
				if burn then
					local ticks = math.max(1, math.ceil((burn.Until - now) / 0.5))
					local share = burn.Left / ticks
					burn.Left -= share
					if burn.Left < 0.001 or now >= burn.Until then
						session.Burn = nil
					end
					if burn.By.Parent == Players and PvpService.canHurt(burn.By, player) then
						hurt(burn.By, player, share, false, 0)
					else
						session.Burn = nil
					end
				end
			end
		end
	end)
end

return PvpService
