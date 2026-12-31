--[[
	Chế độ chơi theo phòng riêng: phòng chờ, vào trận, gục và hồi sinh, kết thúc.
	Ở đây có thách đấu boss, liên chiến boss, đấu trường. Dungeon, Raid, Tower nằm ở server/Modes; hình khối phòng ở World/Rooms.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Raids = require(Shared.Config.Raids)
local Spoils = require(Shared.Config.Spoils)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Server = script.Parent.Parent
local Rooms = require(Server.World.Rooms)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local GearService = require(script.Parent.GearService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local PvpService = require(script.Parent.PvpService)
local Special = { dungeon = require(Server.Modes.Dungeon), raid = require(Server.Modes.Raid), tower = require(Server.Modes.Tower) }

local ModeService = {}
local rng = Random.new()
local rooms = {} -- [id] = room
local nextId = 0
local V = Vector3.new

local function size(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function title(room): string
	local mode = Modes[room.Mode]
	if room.Mode == "dungeon" then
		return `{Modes.DungeonNames[room.Zone.Id]} ({Modes.Difficulty[room.Difficulty].Name})`
	elseif room.Raid then
		return room.Raid.Name
	elseif room.Mode == "boss" then
		local list = Enemies.ByZone[room.Zone.Id]
		return `{list[#list].Name} ({Modes.Difficulty[room.Difficulty].Name})`
	end
	return mode.Name
end

-- Bảng điểm đấu trường, cao xuống thấp
local function ranking(room)
	local list = {}
	for player in room.Players do
		table.insert(list, { Player = player, Kills = room.Scores[player] or 0, At = room.ScoredAt[player] or 0 })
	end
	table.sort(list, function(a, b)
		if a.Kills ~= b.Kills then
			return a.Kills > b.Kills
		end
		return if a.At ~= b.At then a.At < b.At else a.Player.UserId < b.Player.UserId
	end)
	return list
end

local function push(room, extra)
	local names = {}
	for player in room.Players do
		table.insert(names, player.DisplayName)
	end
	local state = {
		Id = room.Id, Mode = room.Mode, Title = title(room), State = room.State, Players = names,
		Host = room.Host.UserId, StartsIn = if room.State == "lobby" then math.max(0, room.StartsAt - os.clock()) else nil,
		TimeLeft = if room.Deadline then math.max(0, room.Deadline - os.clock()) else nil,
		Stage = room.Stage, Remaining = size(room.Enemies), Goal = room.Goal, Door = room.Door, Max = Modes.limit(room.Mode),
	}
	for key, value in extra or {} do
		state[key] = value
	end
	if room.Mode == "arena" and room.State ~= "lobby" then
		state.Scores = {}
		for i, entry in ranking(room) do
			state.Scores[i] = { Name = entry.Player.DisplayName, UserId = entry.Player.UserId, Kills = entry.Kills }
		end
	end
	for player in room.Players do
		local mine = table.clone(state)
		if room.Winner then
			mine.Won = player == room.Winner
		end
		mine.Lives = room.Lives[player]
		Net.fire(player, "ModeState", mine)
	end
end

-- Chỗ đứng lúc vào trận (thường là cổng dungeon): xong trận thì về đúng chỗ đó
local function remember(player: Player)
	local session = DataService.session(player)
	local _, humanoid, root = CharacterService.parts(player)
	if session and humanoid and root then
		local p = root.Position
		local firm = humanoid.SeatPart == nil and (p.Y > 280 or WorldMap.inland(p.X, p.Z) > 1 or WorldMap.dockAt(p.X, p.Z) ~= nil)
		session.Gate = if firm then { At = p + V(0, 0.5, 0), Look = p + root.CFrame.LookVector * V(10, 0, 10) } else nil
	end
end

local function goBack(player: Player)
	local session = DataService.session(player)
	local gate = session and session.Gate
	if gate then
		session.Gate, session.GateDue = nil, nil
		CharacterService.teleport(player, gate.At, gate.Look)
	else
		CharacterService.teleport(player, V(0, WorldMap.Base + 2, 34))
	end
end

local function leave(player: Player, silent: boolean?)
	local session = DataService.session(player)
	local room = session and session.Room
	if not room then
		return
	end
	session.Room = nil
	room.Players[player] = nil
	PvpService.refresh(player)
	if player.Parent == Players then
		Net.fire(player, "ModeState", nil)
		if room.State == "running" and not silent then
			goBack(player)
		elseif room.State == "running" and session.Gate then
			session.GateDue = true -- bị loại lúc đang gục: hồi sinh xong mới đưa về cổng
		end
	end
	if room.State == "lobby" then
		if room.Host == player then
			for other in room.Players do
				room.Host = other
				break
			end
		end
		if size(room.Players) == 0 then
			rooms[room.Id] = nil
		else
			push(room)
		end
	end
end

-- ===== Phòng đấu =====
local function scaled(def, level: number)
	local copy = table.clone(def)
	copy.Level = math.max(1, math.floor(level))
	return copy
end

-- opts: Elite, Pos (mặc định: trùm ở tâm, quái thường rải quanh tâm)
local function spawn(room, def, hp: number, opts)
	opts = opts or {}
	local pos = opts.Pos
	if not pos then
		local a = rng:NextNumber() * math.pi * 2
		local dist = if def.Boss then 0 else 22 + rng:NextNumber() * 24
		pos = room.Origin + V(math.cos(a) * dist, 0.2, math.sin(a) * dist)
	end
	local more = Modes[room.Mode].HpPerPlayer or Modes.HpPerPlayer
	local enemy = EnemyService.spawn(def, pos, {
		FloorY = pos.Y, Group = room, Elite = opts.Elite, Hp = hp * (1 + more * (size(room.Players) - 1)),
	})
	room.Enemies[enemy] = true
	return enemy
end

-- Hết giờ hoặc không còn ai
local function over(room): boolean
	return size(room.Players) == 0 or os.clock() > room.Deadline
end

-- Chờ dọn sạch đợt. false = thua. tick: việc làm thêm mỗi nhịp (bẫy)
local function clear(room, tick: (() -> ())?): boolean
	while size(room.Enemies) > 0 do
		if over(room) then
			return false
		end
		if tick then
			tick()
		end
		task.wait(0.25)
	end
	return size(room.Players) > 0
end

local function prize(room, reward)
	for player in room.Players do
		local lines = { `+{reward.Gems} 💎`, `+{reward.Stones} 💠` }
		DataService.add(player, "Gems", reward.Gems)
		InventoryService.give(player, "stone", reward.Stones)
		for _ = 1, reward.Gear do
			GearService.drop(player, room.Zone.Index, reward.Source)
		end
		if rng:NextNumber() < reward.GearTicket then
			InventoryService.give(player, "gearticket", 1)
			table.insert(lines, "+1 🎫")
		end
		if rng:NextNumber() < reward.HeroTicket then
			InventoryService.give(player, "heroticket", 1)
			table.insert(lines, "+1 🎟️")
		end
		Net.notify(player, "Rewards: " .. table.concat(lines, "  "), "success")
	end
end

local Run = {}

function Run.boss(room): boolean
	local list = Enemies.ByZone[room.Zone.Id]
	local boss, diff = list[#list], Modes.Difficulty[room.Difficulty]
	room.Stage = diff.Name
	spawn(room, scaled(boss, boss.Level * diff.Level), diff.Hp)
	push(room)
	if not clear(room) then
		return false
	end
	prize(room, Modes.bossReward(room.Zone.Index, room.Difficulty))
	return true
end

function Run.rush(room): boolean
	for i, zone in Zones.List do
		local list = Enemies.ByZone[zone.Id]
		room.Zone = zone
		room.Stage = `Boss {i}/{#Zones.List}`
		spawn(room, list[#list], Modes.rush.BossHp)
		push(room)
		if not clear(room) then
			return i > 1
		end
		for player in room.Players do
			local data = DataService.get(player)
			DataService.add(player, "Gems", 6 + i * 4)
			if i > data.BestRush then
				DataService.set(player, "BestRush", i)
				InventoryService.give(player, "heroticket", 1)
				Net.notify(player, `New record: {i} boss(es)! +1 🎟️ Hero Ticket`, "success")
			end
		end
		task.wait(3)
	end
	prize(room, Modes.rushReward())
	return true
end

-- Hỗn chiến: gục thì hồi sinh trong phòng, hết giờ ai hạ nhiều nhất thắng
function Run.arena(room): boolean
	room.Stage = "Fight!"
	room.Fighting = true
	push(room)
	while os.clock() < room.Deadline and size(room.Players) > 1 do
		task.wait(0.25)
	end
	room.Fighting = false
	local list = ranking(room)
	if not list[1] then
		return false
	end
	if list[1].Kills > 0 then
		room.Winner = list[1].Player
		DataService.add(room.Winner, { "Pvp", "Wins" }, 1)
		Net.fireAll("Announce", `🏟️ {room.Winner.DisplayName} won the PvP Arena with {list[1].Kills} knockout(s)!`, "Epic")
	end
	for rank, entry in list do
		local reward = Modes.arenaReward(rank, entry.Kills)
		local honor = PvpService.addHonor(entry.Player, reward.Honor)
		local coins = ProgressService.reward(entry.Player, {
			Coins = F.enemyCoins({ Level = DataService.get(entry.Player).Level }) * reward.CoinKills, Gems = reward.Gems,
		})
		InventoryService.give(entry.Player, "stone", reward.Stones)
		Net.notify(entry.Player, `Rank #{rank}: +{honor} honor  +{reward.Gems} 💎  +{reward.Stones} 💠  +{coins} coins`, "success")
	end
	return true
end

PvpService.Knockout:Connect(function(attacker, _, room)
	if room and room.Fighting and room.Players[attacker] then
		room.Scores[attacker] = (room.Scores[attacker] or 0) + 1
		room.ScoredAt[attacker] = os.clock()
		local top = ranking(room)[1]
		room.Stage = `Leader: {top.Player.DisplayName} ({top.Kills})`
		push(room)
	end
end)

local api = { spawn = spawn, scaled = scaled, clear = clear, over = over, push = push, size = size } -- cho server/Modes

local function finish(room, won: boolean)
	room.State = "ended"
	push(room, { Won = won, Rank = room.Rank })
	task.wait(if size(room.Players) == 0 then 0.5 elseif won and Modes[room.Mode].OwnLoot then 8 elseif won then 5 else 2) -- đủ lâu để xem đồ rơi
	for enemy in room.Enemies do
		EnemyService.remove(enemy)
	end
	for player in table.clone(room.Players) do
		room.State = "running" -- để leave() đưa người chơi về chỗ đã vào
		leave(player)
	end
	rooms[room.Id] = nil
	task.wait(1)
	if room.Model then
		room.Model:Destroy()
	end
end

local function launch(room)
	if room.State ~= "lobby" then
		return
	end
	if size(room.Players) < (Modes[room.Mode].MinPlayers or 1) then
		for player in table.clone(room.Players) do
			Net.notify(player, "Not enough players joined. Try again!", "error")
			leave(player)
		end
		return
	end
	room.State = "running"
	room.Deadline = os.clock() + Modes[room.Mode].TimeLimit
	local special = Special[room.Mode]
	if special then
		special.build(room)
	else
		Rooms.arena(room, rng)
	end
	local i = 0
	for player in table.clone(room.Players) do
		i += 1
		local a = i * 1.05
		room.Lives[player] = Modes[room.Mode].Lives
		remember(player)
		if room.Entry then
			-- đứng thành hàng ở cửa vào, nhìn về phía trong
			local at = room.Entry + V((i - (size(room.Players) + 1) / 2) * 4, 1, 0)
			CharacterService.teleport(player, at, at + V(0, 0, 10))
		else
			CharacterService.teleport(player, room.Origin + V(math.cos(a) * 42, 1, math.sin(a) * 42))
		end
		PvpService.refresh(player)
	end
	room.Stage = "Get ready!"
	push(room)
	task.wait(3)
	local ok, won = pcall(if special then special.run else Run[room.Mode], room, api)
	if not ok then
		warn("[Mode]", won)
	end
	finish(room, ok and won)
end

local function canEnter(player: Player, modeId: string, zone, raid): (boolean, string?)
	local data, session = DataService.get(player), DataService.session(player)
	if not data then
		return false
	end
	if session.Room then
		return false, "You're already in another room"
	end
	if session.Trade then
		return false, "You're in a trade"
	end
	if session.Afk then
		return false, "Leave AFK mode first"
	end
	if CharacterService.inPvp(player) then
		return false, "Finish your PvP fight first"
	end
	local need = if raid then raid.Level elseif Modes[modeId].PickZone then zone.Level else Modes[modeId].Level
	if data.Level < need then
		return false, "Requires Lv." .. need
	end
	return true
end

function ModeService.start()
	EnemyService.Died:Connect(function(enemy)
		local room = enemy.Group
		if room then
			room.Enemies[enemy] = nil
			if room.State == "running" then
				push(room)
			end
		end
	end)

	Net.action("ModeList", function()
		local out = {}
		for _, room in rooms do
			if room.State == "lobby" then
				table.insert(out, {
					Id = room.Id, Mode = room.Mode, Title = title(room), Host = room.Host.DisplayName,
					Count = size(room.Players), Max = Modes.limit(room.Mode), StartsIn = math.max(0, room.StartsAt - os.clock()),
				})
			end
		end
		return true, out
	end)

	-- pick: id vùng (dungeon, boss) hoặc id raid. option: độ khó, hoặc tầng bắt đầu của tháp
	Net.action("ModeCreate", function(player, modeId, pick, option)
		if type(modeId) ~= "string" or not table.find(Modes.Order, modeId) then
			return false
		end
		local mode = Modes[modeId]
		local zone = if mode.PickZone then (type(pick) == "string" and Zones.ById[pick]) elseif modeId == "arena" then Zones.List[rng:NextInteger(1, #Zones.List)] else Zones.List[1]
		local raid = if modeId == "raid" and type(pick) == "string" then Raids.ById[pick] else nil
		local difficulty = if mode.PickDifficulty then option or 1 else nil
		if not zone or modeId == "raid" and not raid or difficulty and (type(difficulty) ~= "number" or not Modes.Difficulty[difficulty]) then
			return false
		end
		if raid then
			zone = Zones.ById[raid.Zone]
		end
		local ok, why = canEnter(player, modeId, zone, raid)
		if not ok then
			return false, why
		end
		nextId += 1
		local room = {
			Id = nextId, Mode = modeId, Zone = zone, Difficulty = difficulty, Host = player,
			Players = { [player] = true }, Enemies = {}, State = "lobby",
			StartsAt = os.clock() + (mode.LobbyTime or Modes.LobbyTime), Scores = {}, ScoredAt = {}, Lives = {}, Deaths = 0, Raid = raid,
			Floor = if modeId == "tower" then Spoils.startFloor(DataService.get(player).BestFloor, option) else nil,
		}
		rooms[nextId] = room
		DataService.session(player).Room = room
		push(room)
		if #Players:GetPlayers() > 1 then
			Net.fireAll("Announce", `{mode.Icon} {player.DisplayName} opened a {title(room)} room. Open Modes to join!`, "Rare")
		end
		task.delay(mode.LobbyTime or Modes.LobbyTime, function()
			if rooms[room.Id] == room then
				launch(room)
			end
		end)
		return true
	end)

	Net.action("ModeJoin", function(player, id)
		local room = rooms[id]
		if not room or room.State ~= "lobby" then
			return false, "That room has already started"
		end
		if size(room.Players) >= Modes.limit(room.Mode) then
			return false, "That room is full"
		end
		local ok, why = canEnter(player, room.Mode, room.Zone, room.Raid)
		if not ok then
			return false, why
		end
		room.Players[player] = true
		DataService.session(player).Room = room
		push(room)
		return true
	end)

	Net.action("ModeStart", function(player)
		local room = DataService.session(player) and DataService.session(player).Room
		if not room or room.Host ~= player or room.State ~= "lobby" then
			return false
		end
		local need = Modes[room.Mode].MinPlayers or 1
		if size(room.Players) < need then
			return false, `Needs at least {need} players`
		end
		task.spawn(launch, room)
		return true
	end)

	Net.action("ModeLeave", function(player)
		leave(player)
		return true
	end)

	DataService.Leaving:Connect(function(player)
		leave(player, true)
	end)

	-- Gục trong phòng: còn lượt thì hồi sinh ngay trong phòng, hết lượt là bị loại và về chỗ đã vào. Đấu trường hồi sinh thoải mái.
	CharacterService.Spawned:Connect(function(player)
		local current = DataService.session(player)
		local room = current and current.Room
		if current and current.GateDue and not room then
			goBack(player)
			return
		end
		if room and room.State == "running" and room.Origin then
			if room.Entry then
				CharacterService.teleport(player, room.Entry + V(0, 1, 0))
			else
				local a = rng:NextNumber() * math.pi * 2
				CharacterService.teleport(player, room.Origin + V(math.cos(a) * 46, 1, math.sin(a) * 46))
			end
		end
	end)
	DataService.Loaded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if humanoid then
				humanoid.Died:Once(function()
					local session = DataService.session(player)
					local mine = session and session.Room
					if not mine or mine.State ~= "running" or Modes[mine.Mode].Nonstop then
						return
					end
					mine.Deaths += 1
					local left = (mine.Lives[player] or 0) - 1
					if left >= 0 then
						mine.Lives[player] = left
						Net.notify(player, if left > 0 then `Reviving... {left} revive(s) left` else "Reviving... this is your last life!", "error")
						push(mine)
					else
						leave(player, true)
						push(mine)
					end
				end)
			end
		end)
	end)
end

return ModeService
