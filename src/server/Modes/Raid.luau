--[[
	Raid: một trùm khổng lồ, nhiều giai đoạn.
	  Khiên   : còn 66% và 33% máu thì trùm đứng yên, miễn sát thương cho tới khi vỡ hết pha lê; quái phụ ra cùng lúc.
	  Thiên thạch: vòng đỏ dưới chân từng người và vài chỗ ngẫu nhiên.
	  Nổ cả sân : ai không đứng trong vòng xanh thì trúng đòn nặng.
	Vỡ khiên thì trùm choáng một lúc và nhận thêm sát thương.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Raids = require(Shared.Config.Raids)
local Spoils = require(Shared.Config.Spoils)
local Server = script.Parent.Parent
local CharacterService = require(Server.Services.CharacterService)
local DataService = require(Server.Services.DataService)
local DropService = require(Server.Services.DropService)
local BossService = require(Server.Services.BossService)
local EnemyService = require(Server.Services.EnemyService)
local ProgressService = require(Server.Services.ProgressService)
local Rooms = require(Server.World.Rooms)
local Rewards = require(script.Parent.Rewards)

local Raid = {}
local rng = Random.new()
local V = Vector3.new
local cfg = Modes.raid
local STAGGER = 5 -- giây trùm choáng sau khi vỡ khiên

function Raid.build(room)
	Rooms.arena(room, rng)
	room.Entry = room.Origin + V(0, 0, -room.Radius + 16)
end

local function around(room, from: number, to: number): Vector3
	local a, d = rng:NextNumber() * math.pi * 2, room.Radius * (from + rng:NextNumber() * (to - from))
	return room.Origin + V(math.cos(a) * d, 0.2, math.sin(a) * d)
end

local function fighters(room)
	local list = {}
	for player in room.Players do
		local _, humanoid, root = CharacterService.parts(player)
		if humanoid and root and humanoid.Health > 0 and (root.Position - room.Origin).Magnitude < room.Radius + 40 then
			table.insert(list, { Player = player, Humanoid = humanoid, Root = root })
		end
	end
	return list
end

local function meteors(room, boss)
	local meteor = cfg.Meteor
	local spots = {}
	for _, f in fighters(room) do
		table.insert(spots, V(f.Root.Position.X, room.Origin.Y + 0.2, f.Root.Position.Z))
	end
	for _ = 1, 4 do
		table.insert(spots, around(room, 0.15, 0.9))
	end
	for _, at in spots do
		for player in room.Players do
			Net.fire(player, "Telegraph", at, meteor.Radius, meteor.Delay, boss.Def.C)
		end
		task.delay(meteor.Delay, function()
			if not boss.Dead then
				EnemyService.blast(room, at, meteor.Radius, boss.Damage * meteor.Damage)
			end
		end)
	end
end

local function blast(room, boss, count: number)
	local b, safe = cfg.Blast, {}
	for i = 1, count do
		-- mỗi vòng xanh nằm ở một phía khác nhau
		local a = (i / count + rng:NextNumber() * 0.3) * math.pi * 2
		local d = room.Radius * (0.4 + rng:NextNumber() * 0.3)
		safe[i] = room.Origin + V(math.cos(a) * d, 0.2, math.sin(a) * d)
	end
	boss.StunUntil = math.max(boss.StunUntil or 0, os.clock() + b.Delay)
	for player in room.Players do
		Net.fire(player, "Blast", room.Origin, room.Radius, safe, b.Radius, b.Delay, boss.Def.C)
	end
	task.delay(b.Delay, function()
		if boss.Dead then
			return
		end
		for _, f in fighters(room) do
			task.delay(BossService.lag(f.Player), function() -- chấm lúc người đó thấy sân nổ
				if boss.Dead or not f.Root.Parent or f.Humanoid.Health <= 0 then
					return
				end
				local hit = true
				for _, at in safe do
					if (V(f.Root.Position.X, at.Y, f.Root.Position.Z) - at).Magnitude < b.Radius then
						hit = false
					end
				end
				if hit then
					EnemyService.hurt(boss, f, boss.Damage * b.Damage, nil, true)
				end
			end)
		end
	end)
end

function Raid.run(room, api): boolean
	local raid = room.Raid
	local boss = api.spawn(room, raid.Boss, cfg.BossHp, { Pos = room.Origin + V(0, 0.2, 0) })
	local phase, casts, crystals = 1, 0, {}
	local nextCast = os.clock() + cfg.Pause[1]
	room.Stage = "Phase 1"
	api.push(room, { Banner = { raid.Name, "Raid boss", raid.Color } })

	local function shield(on: boolean)
		boss.Shield = on or nil
		boss.Part:SetAttribute("Shield", on)
	end

	while not boss.Dead do
		if api.over(room) then
			return false
		end
		local now = os.clock()
		if boss.Shield then
			boss.StunUntil = now + 1
			local left = 0
			for _, crystal in crystals do
				left += if crystal.Dead then 0 else 1
			end
			if left == 0 then
				shield(false)
				boss.StunUntil = now + STAGGER
				boss.Mark = { Until = now + STAGGER, Power = 0.3 }
				EnemyService.showStatus(boss.Id, boss.Pos, boss.Shown, "mark", STAGGER)
				nextCast = now + STAGGER + 1
				room.Stage = "Phase " .. phase
				api.push(room, { Banner = { "Shield broken!", `{raid.Name} takes extra damage for {STAGGER} seconds`, raid.Color } })
			end
		elseif cfg.Shields[phase] and boss.Hp <= boss.MaxHp * cfg.Shields[phase] then
			phase += 1
			shield(true)
			table.clear(crystals)
			local level = raid.Boss.Level
			for i = 1, cfg.Crystals do
				local a = i / cfg.Crystals * math.pi * 2 + rng:NextNumber()
				crystals[i] = api.spawn(room, api.scaled(Raids.Crystal, level), cfg.CrystalHp, { Pos = room.Origin + V(math.cos(a), 0, math.sin(a)) * room.Radius * 0.62 + V(0, 0.2, 0) })
			end
			local list = Enemies.ByZone[raid.Zone]
			for i = 1, 2 + math.ceil(api.size(room.Players) / 2) do
				api.spawn(room, api.scaled(list[i % (#list - 1) + 1], level * 0.85), 1, { Pos = around(room, 0.3, 0.8) })
			end
			room.Stage = "Break the crystals"
			api.push(room, { Banner = { "Shield up!", `Destroy the {cfg.Crystals} shield crystals`, Raids.Crystal.A } })
		end
		if now >= nextCast and #fighters(room) > 0 and not (boss.Casting and now < boss.Casting) then
			casts += 1
			nextCast = now + cfg.Pause[phase]
			if casts % 3 == 0 then
				blast(room, boss, if phase == 3 then 1 else 2)
				nextCast += cfg.Blast.Delay
			else
				meteors(room, boss)
				if phase == 3 then
					task.delay(0.9, function()
						if not boss.Dead then
							meteors(room, boss)
						end
					end)
				end
			end
		end
		task.wait(0.2)
	end

	for enemy in table.clone(room.Enemies) do
		EnemyService.remove(enemy)
		room.Enemies[enemy] = nil
	end
	-- người gây nhiều sát thương nhất lên trùm được thêm một Boss Core
	local mvp, most = nil, 0
	for player, damage in boss.Damagers do
		if room.Players[player] and damage > most then
			mvp, most = player, damage
		end
	end
	room.Stage = if mvp then "MVP " .. mvp.DisplayName else "Raid clear"
	for player in table.clone(room.Players) do
		DataService.add(player, { "Counters", "Raids" }, 1)
		ProgressService.Event:Fire(player, "raid", raid.Id, 1)
		local list = Rewards.roll(player, Spoils.raid(raid.Id), raid.Boss.Level, raid.Name)
		if player == mvp then
			DropService.item(player, list, "core", 1)
			Net.notify(player, "Raid MVP: +1 🔮 Boss Core", "success")
		end
		Net.fire(player, "BossLoot", boss.Pos, `{raid.Name:upper()} RAID`, list)
	end
	return true
end

return Raid
