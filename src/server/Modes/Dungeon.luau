-- Dungeon: đi từ phòng này sang phòng khác. Dọn sạch thì cửa mở, cả nhóm vào đủ (hoặc chờ vài giây) thì cửa đóng lại và phòng mới bắt đầu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Spoils = require(Shared.Config.Spoils)
local Server = script.Parent.Parent
local CharacterService = require(Server.Services.CharacterService)
local DataService = require(Server.Services.DataService)
local EnemyService = require(Server.Services.EnemyService)
local ProgressService = require(Server.Services.ProgressService)
local Rooms = require(Server.World.Rooms)
local Rewards = require(script.Parent.Rewards)

local Dungeon = {}
local rng = Random.new()
local V = Vector3.new
local cfg = Modes.dungeon
local WAIT = 6 -- giây chờ người đi sau
local NAMES = { fight = "Guard hall", trap = "Trap room", treasure = "Treasure room", elite = "Elite den", boss = "Boss chamber" }

function Dungeon.build(room)
	local middle = table.clone(cfg.Middle)
	for i = #middle, 2, -1 do
		local j = rng:NextInteger(1, i)
		middle[i], middle[j] = middle[j], middle[i]
	end
	local kinds = { "fight", table.unpack(middle) }
	table.insert(kinds, "boss")
	Rooms.dungeon(room, kinds, rng)
	room.Area = room.Layout.Cells[1]
	room.Entry = room.Area.Entry
end

local function inside(cell, position: Vector3): boolean
	return math.abs(position.X - cell.Center.X) < cell.Half - 2 and math.abs(position.Z - cell.Center.Z) < cell.Half - 2
end

-- Chỗ sinh quái: trong phòng, cách cửa vào một quãng
local function spot(cell): Vector3
	local r = cell.Half - 7
	local at = cell.Center
	for _ = 1, 12 do
		at = cell.Center + V((rng:NextNumber() * 2 - 1) * r, 0.2, (rng:NextNumber() * 2 - 1) * r)
		if (at - cell.Entry).Magnitude > 20 and (cell.Kind ~= "treasure" or (at - cell.Center).Magnitude > 11) then
			break
		end
	end
	return at
end

-- Bẫy: vòng đỏ hiện dưới chân từng người và vài chỗ ngẫu nhiên, một lúc sau thì nổ
local function traps(room, cell, level: number)
	local trap, nextAt = cfg.Trap, os.clock() + 2
	local damage = F.enemyDamage({ Level = level }) * trap.Damage
	return function()
		if os.clock() < nextAt then
			return
		end
		nextAt = os.clock() + trap.Every
		local spots = { spot(cell), spot(cell) }
		for player in room.Players do
			local _, humanoid, root = CharacterService.parts(player)
			if humanoid and root and humanoid.Health > 0 and inside(cell, root.Position) then
				table.insert(spots, V(root.Position.X, cell.Center.Y + 0.2, root.Position.Z))
			end
		end
		for _, at in spots do
			for player in room.Players do
				Net.fire(player, "Telegraph", at, trap.Radius, trap.Delay, Color3.fromRGB(255, 96, 60))
			end
			task.delay(trap.Delay, function()
				EnemyService.blast(room, at, trap.Radius, damage)
			end)
		end
	end
end

-- Đi sang phòng thứ i
local function walk(room, api, i: number): boolean
	local cell, link = room.Layout.Cells[i], room.Layout.Links[i - 1]
	Rooms.open(link.Exit, true)
	Rooms.open(link.Enter, true)
	room.Goal, room.Door, room.Stage = cell.Entry, link.Exit.Wall.Position, "Door open"
	api.push(room)
	local first
	while true do
		local count, total = 0, 0
		for player in room.Players do
			local _, humanoid, root = CharacterService.parts(player)
			if humanoid and root and humanoid.Health > 0 then
				total += 1
				count += if inside(cell, root.Position) then 1 else 0
			end
		end
		if api.over(room) then
			return false
		end
		if count > 0 then
			first = first or os.clock()
			if count >= total or os.clock() - first > WAIT then
				break
			end
		end
		task.wait(0.2)
	end
	room.Goal, room.Door, room.Area, room.Entry = nil, nil, cell, cell.Entry
	for player in table.clone(room.Players) do
		local _, humanoid, root = CharacterService.parts(player)
		if humanoid and root and humanoid.Health > 0 and not inside(cell, root.Position) then
			task.spawn(CharacterService.teleport, player, cell.Entry)
		end
	end
	Rooms.open(link.Enter, false)
	return true
end

function Dungeon.run(room, api): boolean
	local zone, diff = room.Zone, Modes.Difficulty[room.Difficulty]
	local hp = cfg.Hp[room.Difficulty]
	local list = Enemies.ByZone[zone.Id]
	local boss, cells = list[#list], room.Layout.Cells
	local started = os.clock()

	local function mobs(cell, count: number, elites: number)
		for i = 1, count do
			local def = list[(i + cell.Index) % (#list - 1) + 1]
			api.spawn(room, api.scaled(def, def.Level * diff.Level), hp, { Elite = i <= elites, Pos = spot(cell) })
		end
		api.push(room)
	end

	for i, cell in cells do
		if i > 1 and not walk(room, api, i) then
			return false
		end
		local label = `Room {i}/{#cells}`
		room.Stage = label
		api.push(room, { Banner = { NAMES[cell.Kind], `{Modes.DungeonNames[zone.Id]}  •  {label}`, zone.Color } })
		task.wait(1)
		local tick
		if cell.Kind == "fight" then
			mobs(cell, 4, 0)
			if not api.clear(room) then
				return false
			end
			mobs(cell, 5, 0)
		elseif cell.Kind == "trap" then
			mobs(cell, 6, 0)
			tick = traps(room, cell, zone.Level * diff.Level + 4)
		elseif cell.Kind == "treasure" then
			mobs(cell, 4, 2)
		elseif cell.Kind == "elite" then
			mobs(cell, 5, 2)
		else
			api.spawn(room, api.scaled(boss, boss.Level * diff.Level), cfg.BossHp * hp, { Pos = cell.Center + V(0, 0.2, 0) })
			api.push(room)
		end
		if not api.clear(room, tick) then
			return false
		end
		if cell.Kind == "treasure" then
			cell.Chest:SetAttribute("Open", true)
			Rewards.all(room, Spoils.chest(zone.Index, room.Difficulty), zone.Level * diff.Level, "TREASURE", cell.Center + V(0, 4, 0), "a dungeon chest")
		end
	end

	room.Rank = Spoils.rank(os.clock() - started, room.Deaths, room.Difficulty)
	room.Stage = "Rank " .. room.Rank
	for player in room.Players do
		DataService.add(player, { "Counters", "Dungeons" }, 1)
		ProgressService.Event:Fire(player, "dungeon", zone.Id, 1)
	end
	Rewards.all(room, Spoils.dungeon(zone.Index, room.Difficulty, room.Rank), boss.Level * diff.Level, `{Modes.DungeonNames[zone.Id]:upper()}  •  RANK {room.Rank}`, cells[#cells].Center + V(0, 2, 0), Modes.DungeonNames[zone.Id])
	return true
end

return Dungeon
