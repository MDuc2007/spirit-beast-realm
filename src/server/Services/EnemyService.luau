--[[
	Quái chạy hoàn toàn trên server dưới dạng dữ liệu + một Part vô hình (nhẹ mạng).
	Client tự dựng model và nội suy chuyển động theo Part đó.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local EnemyModels = require(Shared.Models.EnemyModels)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Game = require(Shared.Config.Game)
local Merchant = require(Shared.Config.Merchant)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Weather = require(Shared.Config.Weather)
local WorldMap = require(Shared.WorldMap)
local BossSkills = require(Shared.Config.BossSkills)
local Zones = require(Shared.Config.Zones)
local BossService = require(script.Parent.BossService)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local MobSkills = require(script.Parent.MobSkills)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local EnemyService = {
	Died = Signal.new(), -- (enemy, contributors)
	List = {}, -- [id] = enemy
	Haven = nil :: Vector2?, -- chỗ Travelling Market đang đỗ: quái bỏ qua người đứng ở quầy nếu họ chưa đánh nó
}

local rng = Random.new()
local folder: Folder
local nextId = 0
local TICK = 0.1
local BURN_TICK = 0.5
local CROWD = 4 / 3 -- nhân số quái mỗi loại (Enemies.Count ghi theo khung gốc của bản đồ)

local function groundY(enemy, x: number, z: number): number
	return enemy.FloorY or WorldMap.height(x, z)
end
EnemyService.ground = groundY

-- Hệ số máu theo sự kiện (Trăng máu). Quái trong phòng riêng không bị ảnh hưởng.
local function mood(group): number
	return if group then 1 else Events.mult("mobHp")
end

-- opts: FloorY, Hp (hệ số), Elite, Group (phòng riêng), Respawn (giây), SpawnFn, Loot (hệ số thưởng), Gems (thưởng thêm), Event, Damage (hệ số sát thương)
function EnemyService.spawn(def, position: Vector3, opts)
	opts = opts or {}
	nextId += 1
	local elite = opts.Elite and not def.Boss
	local E = Enemies.Elite
	local baseHp = F.enemyHp(def) * (opts.Hp or 1) * (if elite then E.Hp else 1)
	local maxHp = math.floor(baseHp * mood(opts.Group))
	local scale = def.Scale * (if elite then E.Scale else 1)
	local part = Instance.new("Part")
	part.Name = tostring(nextId)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(2, 2, 2)
	part.CFrame = CFrame.new(position)
	part:SetAttribute("Kind", def.Id)
	part:SetAttribute("Level", def.Level)
	part:SetAttribute("Elite", elite == true)
	part:SetAttribute("MaxHp", maxHp)
	part:SetAttribute("Hp", maxHp)
	part:SetAttribute("Atk", 0)
	if opts.FloorY then
		part:SetAttribute("Indoor", true)
	end
	local enemy = {
		Id = nextId, Def = def, Elite = elite, Part = part, Pos = position, Home = position,
		Hp = maxHp, MaxHp = maxHp, Scale = scale,
		Radius = EnemyModels.Radius[def.Shape] * scale,
		Damage = F.enemyDamage(def) * (if elite then E.Damage else 1) * (opts.Damage or 1),
		Speed = if def.Boss then 13 else 14 + math.min(6, def.Level * 0.05),
		BaseHp = baseHp, Loot = opts.Loot, Gems = opts.Gems, Event = opts.Event, Burns = {}, Shown = {},
		Damagers = {}, NextAttack = 0, NextWander = os.clock() + rng:NextNumber() * 6,
		FloorY = opts.FloorY, Group = opts.Group, Respawn = opts.Respawn, SpawnFn = opts.SpawnFn,
		Angle = nextId * 2.4,
	}
	EnemyService.List[nextId] = enemy
	BossService.attach(enemy)
	part.Parent = folder
	return enemy
end

function EnemyService.remove(enemy)
	if EnemyService.List[enemy.Id] then
		EnemyService.List[enemy.Id] = nil
		enemy.Dead = true
		BossService.died(enemy)
		enemy.Part:Destroy()
	end
end

-- Tự rút lui (trùm khi thời tiết tan): ngừng đánh ngay, khối nán lại cho máy người chơi dựng cảnh biến mất
function EnemyService.depart(enemy)
	if EnemyService.List[enemy.Id] then
		EnemyService.List[enemy.Id] = nil
		enemy.Dead = true
		BossService.died(enemy)
		enemy.Part:SetAttribute("Leaving", true)
		task.delay(1.8, function()
			enemy.Part:Destroy()
		end)
	end
end

-- Gọi khi sự kiện bắt đầu / kết thúc: chỉnh máu của quái đang sống theo hệ số mới, giữ nguyên % máu
function EnemyService.refreshMood()
	for _, enemy in EnemyService.List do
		local maxHp = math.floor(enemy.BaseHp * mood(enemy.Group))
		if maxHp ~= enemy.MaxHp then
			local ratio = maxHp / enemy.MaxHp
			enemy.MaxHp = maxHp
			enemy.Hp = math.clamp(math.floor(enemy.Hp * ratio), 1, maxHp)
			for player, damage in enemy.Damagers do
				enemy.Damagers[player] = damage * ratio
			end
			enemy.Part:SetAttribute("MaxHp", maxHp)
			enemy.Part:SetAttribute("Hp", enemy.Hp)
		end
	end
end

-- Biến một phần quái đang rảnh ngoài thế giới thành tinh nhuệ
function EnemyService.promote(chance: number)
	for _, enemy in table.clone(EnemyService.List) do
		if not enemy.Group and not enemy.Event and not enemy.Elite and not enemy.Def.Boss and enemy.Respawn and next(enemy.Damagers) == nil and rng:NextNumber() < chance then
			EnemyService.remove(enemy)
			EnemyService.spawn(enemy.Def, enemy.Home, { Elite = true, Respawn = enemy.Respawn, SpawnFn = enemy.SpawnFn })
		end
	end
end

local function die(enemy)
	enemy.Dead = true
	EnemyService.List[enemy.Id] = nil
	enemy.Part:SetAttribute("Dead", true)
	BossService.died(enemy)
	task.delay(0.8, function()
		enemy.Part:Destroy()
	end)
	if enemy.Minion then
		return -- tay sai của trùm: không thưởng, không tính vào đâu
	end

	local def = enemy.Def
	local mult = (if enemy.Elite then Enemies.Elite.Reward else 1) * (if enemy.Group and def.Boss then 0.4 else 1)
	local loot = if enemy.Group then 1 else Events.mult("loot")
	mult *= loot * (enemy.Loot or 1)
	local contributors = {}
	-- Trong phòng riêng cả nhóm cùng hưởng; ngoài thế giới cần góp đủ sát thương tối thiểu
	local shares = enemy.Damagers
	if enemy.Group then
		shares = {}
		for player in enemy.Group.Players do
			shares[player] = math.huge
		end
	end
	for player, damage in shares do
		if player.Parent == Players and damage >= enemy.MaxHp * Game.MinDamageShare then
			table.insert(contributors, player)
			local gems = 0
			if def.Boss then
				gems = rng:NextInteger(8, 14)
			elseif enemy.Elite then
				gems = rng:NextInteger(2, 4)
			elseif rng:NextNumber() < 0.06 then
				gems = 1
			end
			gems = gems * loot + (enemy.Gems or 0)
			ProgressService.reward(player, { Coins = F.enemyCoins(def) * mult, Xp = F.enemyXp(def) * mult, Gems = gems }, enemy.Pos + Vector3.new(0, 2, 0))
			DataService.add(player, { "Counters", "Kills" }, 1)
			if def.Boss then
				DataService.add(player, { "Counters", "Bosses" }, 1)
			end
			ProgressService.Event:Fire(player, "kill", def.Id, 1)
		end
	end
	EnemyService.Died:Fire(enemy, contributors)
	if def.Boss and not enemy.Group and not enemy.Event and #contributors > 0 then
		Net.fireAll("Announce", `{def.Name} was defeated by {#contributors} player(s)!`, "Legendary")
	end
	if def.Boss and enemy.SpawnFn then
		ReplicatedStorage:SetAttribute("Boss_" .. def.Id, workspace:GetServerTimeNow() + enemy.Respawn)
	end
	if enemy.Respawn and enemy.SpawnFn then
		task.delay(enemy.Respawn, enemy.SpawnFn)
	end
end

-- Gây sát thương. Trả về lượng thực tế.
function EnemyService.damage(enemy, player: Player, amount: number): number
	if enemy.Dead or enemy.Shield then
		return 0
	end
	if enemy.Mark and enemy.Mark.Until > os.clock() then
		amount *= 1 + enemy.Mark.Power
	end
	amount = math.floor(math.min(amount, enemy.Hp))
	enemy.Hp -= amount
	enemy.Damagers[player] = (enemy.Damagers[player] or 0) + amount
	enemy.Target = enemy.Target or player
	enemy.HitAt = os.clock()
	if enemy.Lair then
		BossService.endScene(player) -- đã ra tay thì hết màn ra mắt
	end
	enemy.Part:SetAttribute("Hp", enemy.Hp)
	if enemy.Hp <= 0 then
		die(enemy)
	end
	return amount
end

function EnemyService.heal(enemy, amount: number)
	if not enemy.Dead and enemy.Hp < enemy.MaxHp then
		enemy.Hp = math.min(enemy.MaxHp, enemy.Hp + math.ceil(amount)) -- máu luôn là số nguyên, lẻ thì không hạ được
		enemy.Part:SetAttribute("Hp", enemy.Hp)
	end
end

-- Báo cho người chơi ở gần: quái (id) hoặc người chơi đang dính hiệu ứng gì, trong bao lâu
function EnemyService.showStatus(target: any, position: Vector3, shown, kind: string, duration: number)
	local now = os.clock()
	if (shown[kind] or 0) - now > duration * 0.5 then
		return -- vừa báo xong, hiệu ứng trên máy người chơi vẫn còn
	end
	shown[kind] = now + duration
	for _, player in Players:GetPlayers() do
		local _, _, root = CharacterService.parts(player)
		if player == target or root and (root.Position - position).Magnitude < 260 then
			Net.fire(player, "Status", target, kind, duration)
		end
	end
end

-- Giữ quái trong phòng riêng: phòng dungeon là hình vuông (Area), còn lại là sân tròn
local function keepIn(enemy, x: number, z: number): (number, number)
	local room = enemy.Group
	local area = room.Area
	if area then
		local r = area.Half - math.min(enemy.Radius, 10)
		return math.clamp(x, area.Center.X - r, area.Center.X + r), math.clamp(z, area.Center.Z - r, area.Center.Z + r)
	end
	local origin, limit = room.Origin, (room.Radius or Modes.RoomRadius) - 4
	local dx, dz = x - origin.X, z - origin.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if d > limit then
		return origin.X + dx / d * limit, origin.Z + dz / d * limit
	end
	return x, z
end

-- Dời quái theo mặt phẳng ngang, không cho rơi xuống biển, vào khu an toàn hay ra khỏi phòng
function EnemyService.shove(enemy, delta: Vector3)
	if enemy.Dead or enemy.Def.Boss or enemy.Def.Still then
		return
	end
	local x, z = enemy.Pos.X + delta.X, enemy.Pos.Z + delta.Z
	if enemy.Group then
		x, z = keepIn(enemy, x, z)
	elseif not enemy.FloorY and (WorldMap.isSafe(x, z) or WorldMap.height(x, z) <= WorldMap.WaterLevel) then
		return
	end
	enemy.Pos = Vector3.new(x, groundY(enemy, x, z), z)
	enemy.Moved = true
end

-- Hiệu ứng hệ nguyên tố (xem Elements.luau). dealt = sát thương của đòn gây ra hiệu ứng.
function EnemyService.afflict(enemy, player: Player, status, dealt: number, from: Vector3)
	local kind = status.Kind
	if enemy.Dead or enemy.Def.Boss and (kind == "stun" or kind == "push") then
		return
	end
	local now, duration = os.clock(), status.Duration or 0.4
	if kind == "burn" then
		local burn = enemy.Burns[player] or { Left = 0, NextAt = now + BURN_TICK }
		burn.Left += dealt * status.Power
		burn.Until = now + duration
		enemy.Burns[player] = burn
	elseif kind == "stun" then
		BossService.hush(enemy) -- choáng thì mất chiêu đang ra
		enemy.StunUntil = math.max(enemy.StunUntil or 0, now + duration)
	elseif kind == "slow" then
		enemy.Slow = { Until = now + duration, Power = status.Power }
	elseif kind == "mark" then
		enemy.Mark = { Until = now + duration, Power = status.Power }
	elseif kind == "push" then
		local away = Vector3.new(enemy.Pos.X - from.X, 0, enemy.Pos.Z - from.Z)
		if away.Magnitude < 0.1 then
			return
		end
		EnemyService.shove(enemy, away.Unit * status.Power)
	else
		return -- drain, bless: hiệu ứng của người đánh, CombatService lo
	end
	EnemyService.showStatus(enemy.Id, enemy.Pos, enemy.Shown, kind, duration)
end

local function burnStep(enemy, now: number)
	for player, burn in enemy.Burns do
		if now >= burn.NextAt then
			burn.NextAt = now + BURN_TICK
			local ticks = math.max(1, math.ceil((burn.Until - now) / BURN_TICK))
			local amount = burn.Left / ticks
			burn.Left -= amount
			if burn.Left < 1 or now >= burn.Until then
				enemy.Burns[player] = nil
			end
			if player.Parent == Players then
				local dealt = EnemyService.damage(enemy, player, amount)
				if dealt > 0 then
					Net.fire(player, "Hits", { { enemy.Id, dealt, false, 0 } })
				end
			end
			if enemy.Dead then
				return
			end
		end
	end
end

-- Quái trong hình tròn (có thể giới hạn góc nhìn về phía dir)
function EnemyService.inRadius(position: Vector3, radius: number, dir: Vector3?, minDot: number?)
	local found = {}
	for _, enemy in EnemyService.List do
		local dx, dz = enemy.Pos.X - position.X, enemy.Pos.Z - position.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist <= radius + enemy.Radius and math.abs(enemy.Pos.Y - position.Y) < 26 + enemy.Radius * 2 then
			local ok = true
			if dir and dist > enemy.Radius + 2 then
				ok = (dx * dir.X + dz * dir.Z) / dist >= (minDot or 0)
			end
			if ok then
				table.insert(found, { Enemy = enemy, Dist = dist - enemy.Radius })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.Dist < b.Dist
	end)
	return found
end

-- ===== AI =====
-- cap: lấy nhiều nhất chừng này phần máu tối đa (chiêu của trùm)
-- heavy: đòn có báo trước (vòng đỏ), máy người chơi diễn mạnh hơn
local function hurt(enemy, info, damage: number, cap: number?, heavy: boolean?)
	local session = DataService.session(info.Player)
	if not session then
		return
	end
	session.HurtAt = os.clock()
	damage *= if enemy.Group then 1 else Events.mult("mobDamage")
	damage = F.damageTaken(damage, ProgressService.bonuses(info.Player))
	if cap then
		damage = math.min(damage, info.Humanoid.MaxHealth * cap)
	end
	damage *= CharacterService.guard(info.Player)
	if info.Humanoid.Health > 0 and damage > 0 then
		info.Humanoid:TakeDamage(damage)
		Net.fire(info.Player, "Hurt", math.max(1, math.round(damage)), heavy == true)
	end
end

function EnemyService.hurt(enemy, info, damage: number, cap: number?, heavy: boolean?)
	hurt(enemy, info, damage, cap, heavy)
end

-- Nổ một vòng tròn trong phòng riêng (bẫy, thiên thạch): trúng mọi người chơi của phòng đứng trong đó
function EnemyService.blast(room, position: Vector3, radius: number, damage: number)
	for player in table.clone(room.Players) do
		task.delay(BossService.lag(player), function() -- chấm lúc người đó thấy vòng nổ
			local _, humanoid, root = CharacterService.parts(player)
			if not room.Players[player] then
				return
			end
			if humanoid and root and humanoid.Health > 0 and (Vector3.new(root.Position.X, position.Y, root.Position.Z) - position).Magnitude < radius and math.abs(root.Position.Y - position.Y) < 14 then
				hurt({ Group = room }, { Player = player, Humanoid = humanoid }, damage, nil, true)
			end
		end)
	end
end

local function bossSlam(enemy)
	local radius = 15 + enemy.Radius
	local position = enemy.Pos
	enemy.Casting = os.clock() + 1.5
	Net.fireAll("Telegraph", position, radius, 1.4, enemy.Def.C)
	BossService.pending(enemy, { Kind = "circle", Pos = position, Radius = radius, At = 1.4 }, { Damage = 2.2 })
	task.delay(1.4, function()
		if not enemy.Dead then
			enemy.Part:SetAttribute("Atk", enemy.Part:GetAttribute("Atk") + 1)
		end
	end)
end

local function step(enemy, infos, now: number)
	local def = enemy.Def
	if def.Still then
		return
	end
	if enemy.Casting and now < enemy.Casting or enemy.StunUntil and now < enemy.StunUntil then
		if enemy.Moved then
			enemy.Moved = nil
			enemy.Part.CFrame = CFrame.new(enemy.Pos) * enemy.Part.CFrame.Rotation
		end
		return
	end
	-- 1. Chọn mục tiêu
	local aggro = if enemy.Group then 400 elseif def.Boss then 46 else 26
	local best, bestDist
	for _, info in infos do
		if (not info.Safe or enemy.Group) and not info.Scene and not (info.Shopping and not enemy.Damagers[info.Player]) then
			local d = (info.Pos - enemy.Pos).Magnitude
			if info.Player == enemy.Target and now - (enemy.HitAt or 0) < 6 then
				d *= 0.5
			end
			if d < aggro and (not bestDist or d < bestDist) then
				best, bestDist = info, d
			end
		end
	end
	local fromHome = (enemy.Pos - enemy.Home).Magnitude
	if not enemy.Group and fromHome > (if def.Boss then 60 else 75) then
		enemy.Returning = true
	elseif fromHome < (if best and enemy.Brain then 40 else 6) then
		enemy.Returning = false
	end
	-- Trùm giữ nguyên máu khi người đánh gục hoặc bỏ đi: về chỗ đứng chờ, quay lại thì đánh tiếp.
	-- Vắng người quá BossSkills.Keep giây mới hồi máu, đầy thì trận sau bắt đầu lại từ đầu
	if best then
		enemy.IdleAt = nil
	elseif enemy.Brain and not enemy.Group and not enemy.Event and (enemy.Hp < enemy.MaxHp or next(enemy.Damagers)) then
		enemy.IdleAt = enemy.IdleAt or now
		local idle = now - math.max(enemy.IdleAt, enemy.HitAt or 0)
		if idle > BossSkills.Idle and fromHome >= 6 then
			enemy.Returning = true
		end
		if idle > BossSkills.Keep then
			EnemyService.heal(enemy, enemy.MaxHp * 0.02)
			if enemy.Hp >= enemy.MaxHp and fromHome < 6 then
				enemy.IdleAt = nil
				BossService.reset(enemy)
			end
		end
	end

	local goal, stop = nil, 0.5
	if enemy.Returning then
		goal = enemy.Home
	elseif best and def.Boss and BossService.act(enemy, now) then
		return
	elseif best and not def.Boss and MobSkills.act(enemy, best.Pos, now) then
		return
	elseif best then
		local reach = enemy.Radius + 4.5
		local real = (Vector3.new(best.Pos.X, enemy.Pos.Y, best.Pos.Z) - enemy.Pos).Magnitude
		if real <= reach + 1 then
			enemy.Look = best.Pos
			if now >= enemy.NextAttack then
				enemy.Swings = (enemy.Swings or 0) + 1
				if def.Boss and enemy.Swings % 4 == 0 then
					bossSlam(enemy)
				else
					enemy.Part:SetAttribute("Atk", enemy.Part:GetAttribute("Atk") + 1)
					hurt(enemy, best, enemy.Damage)
				end
				enemy.NextAttack = now + (if def.Boss then 1.5 else 1.25)
			end
		else
			-- mỗi con đứng một góc quanh mục tiêu để không chồng lên nhau
			local ring = Vector3.new(math.cos(enemy.Angle), 0, math.sin(enemy.Angle)) * reach * 0.75
			goal = best.Pos + ring
		end
	elseif now >= enemy.NextWander then
		enemy.NextWander = now + 4 + rng:NextNumber() * 6
		local near = false
		for _, info in infos do
			if (info.Pos - enemy.Pos).Magnitude < 220 then
				near = true
				break
			end
		end
		if near then
			local a, r = rng:NextNumber() * 6.28, rng:NextNumber() * (if def.Boss then 14 else 16)
			enemy.WanderTo = enemy.Home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
	elseif enemy.WanderTo then
		goal = enemy.WanderTo
	end

	-- 2. Di chuyển
	local look = enemy.Look
	if goal then
		local dx, dz = goal.X - enemy.Pos.X, goal.Z - enemy.Pos.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist > stop then
			local speed = enemy.Speed * (if goal == enemy.WanderTo then 0.4 elseif enemy.Returning then 1.6 else 1)
			if enemy.Slow and enemy.Slow.Until > now then
				speed *= 1 - enemy.Slow.Power
			end
			local move = math.min(dist, speed * TICK)
			local x, z = enemy.Pos.X + dx / dist * move, enemy.Pos.Z + dz / dist * move
			if enemy.Group then
				x, z = keepIn(enemy, x, z)
			end
			if enemy.Group or not WorldMap.isSafe(x, z) then
				enemy.Pos = Vector3.new(x, groundY(enemy, x, z), z)
			end
			look = Vector3.new(goal.X, enemy.Pos.Y, goal.Z)
		elseif goal == enemy.WanderTo then
			enemy.WanderTo = nil
		end
	end
	if goal or look ~= enemy.LastLook or enemy.Moved then
		enemy.Moved = nil
		enemy.LastLook = look
		local target = look and Vector3.new(look.X, enemy.Pos.Y, look.Z)
		if target and (target - enemy.Pos).Magnitude > 0.1 then
			enemy.Part.CFrame = CFrame.lookAt(enemy.Pos, target)
		else
			enemy.Part.CFrame = CFrame.new(enemy.Pos)
		end
	end
	enemy.Look = nil
end

local function populate()
	for _, zone in Zones.List do
		for _, def in Enemies.ByZone[zone.Id] do
			local function spawnOne(home: Vector3)
				local function again()
					local elite = rng:NextNumber() < Enemies.Elite.Chance * Events.mult("elite")
					EnemyService.spawn(def, home, {
						Elite = elite, SpawnFn = again,
						Respawn = if def.Boss then Game.BossRespawn[zone.Id] else Game.EnemyRespawn + rng:NextNumber() * 4,
					})
					if def.Boss then
						-- 0 = đang có mặt, số khác = giờ server sẽ trở lại. Client tự báo cho người đủ cấp.
						ReplicatedStorage:SetAttribute("Boss_" .. def.Id, 0)
					end
				end
				again()
			end
			if def.Boss and Weather.ByZone[zone.Id] then
				continue -- trùm chỉ ra khi có thời tiết: WeatherService gọi ra
			elseif def.Boss then
				spawnOne(WorldMap.ground(zone.Arena.X, zone.Arena.Y, 0.6))
			else
				-- quái cấp cao đứng xa thị trấn hơn, chia thành cụm 3 con
				local cluster: Vector3
				for i = 1, math.round(def.Count * CROWD) do
					if (i - 1) % 3 == 0 then
						cluster = WorldService.randomPoint(zone, rng, 8, 0.92)
						if i == 1 then
							workspace:SetAttribute("Guide_mob_" .. def.Id, cluster) -- chỗ chắc chắn có loại này, để chỉ đường khi còn ở xa
						end
					end
					local a = i * 2.1
					local x, z = cluster.X + math.cos(a) * 9, cluster.Z + math.sin(a) * 9
					spawnOne(WorldMap.ground(x, z))
				end
			end
		end
	end
end

function EnemyService.start()
	BossService.bind(EnemyService)
	MobSkills.ground = groundY
	MobSkills.keep = function(enemy, to: Vector3): Vector3
		local x, z = keepIn(enemy, to.X, to.Z)
		return Vector3.new(x, to.Y, z)
	end
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
	populate()
	task.spawn(function()
		while true do
			task.wait(TICK)
			local infos = {}
			for _, player in Players:GetPlayers() do
				local _, humanoid, root = CharacterService.parts(player)
				if humanoid and root and DataService.get(player) then
					local p = root.Position
					local haven = EnemyService.Haven
					table.insert(infos, {
						Player = player, Humanoid = humanoid, Pos = p, Scene = BossService.inScene(player), Lag = BossService.lag(player), Safe = WorldMap.isSafe(p.X, p.Z),
						Shopping = haven ~= nil and p.Y < 280 and (Vector2.new(p.X, p.Z) - haven).Magnitude < Merchant.Reach,
					})
				end
			end
			if #infos > 0 then
				local now = os.clock()
				BossService.tick(infos, now)
				for _, enemy in EnemyService.List do
					if next(enemy.Burns) then
						burnStep(enemy, now)
					end
					if not enemy.Dead then
						step(enemy, infos, now)
					end
				end
			end
		end
	end)
end

return EnemyService
