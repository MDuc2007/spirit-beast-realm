--[[
	Chặt cây, đào đá, vào ra hầm mỏ, dụng cụ, cấp nghề. Con số ở Config/Gather.
	Người chơi bấm nút trên cây hoặc tảng đá một lần; từ đó máy chủ tự vung từng nhát tới khi nó đổ, người đó đi chỗ khác hoặc thôi.
	Cả server một vòng lặp: chỉ duyệt người đang làm và hàng chờ mọc lại. Cây đá là một khối vô hình có thuộc tính, máy người chơi tự vẽ (Controllers/Gather).
	Ai góp ít nhất một nhát đều có phần khi nó đổ, nên không ai cướp được của ai.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Gather = require(Shared.Config.Gather)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Folk = require(Shared.Config.Folk)
local Zones = require(Shared.Config.Zones)
local Build = require(script.Parent.Parent.World.Build)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProgressService = require(script.Parent.ProgressService)
local WorldService = require(script.Parent.WorldService)

local GatherService = {
	Nodes = {} :: { [BasePart]: any }, -- { Kind = "tree" | "rock", Zone, Item, Part, Hp, Max, Hits = { [Player] = true }, Spot }
}
local V = Vector3.new
local flat = V(1, 0, 1)
local rng = Random.new()
local NEAR = 190 -- người ở gần hơn chừng này mới được báo để vẽ
local SHARE = 70 -- lúc đổ mà đứng xa hơn thì mất phần

local folder: Folder
local workers: { [Player]: any } = {} -- { Node, Job, Next }
local waiting: { any } = {} -- { At, Run }: việc hẹn giờ của cây đá

-- Báo cho những người đứng quanh đó và cho chính người đang làm (owner), kể cả khi vừa bị đưa đi nơi khác
function GatherService.near(position: Vector3, name: string, event: string, owner: Player, ...)
	for _, player in Players:GetPlayers() do
		local _, _, root = CharacterService.parts(player)
		if player == owner or root and (root.Position - position).Magnitude < NEAR then
			Net.fire(player, name, event, owner, ...)
		end
	end
end

-- Đang rảnh tay không. Trả về lý do nếu không
function GatherService.blocked(player: Player): string?
	local session = DataService.session(player)
	if not DataService.get(player) or not session or not CharacterService.parts(player) then
		return "Wait until you respawn"
	elseif session.Room then
		return "You can't do this inside a mode"
	elseif session.Afk or session.AfkBusy then
		return "Leave AFK mode first"
	elseif session.Trade then
		return "Finish your trade first"
	end
	return nil
end

-- ===== Cấp nghề =====
function GatherService.level(player: Player, job: string): number
	return (Gather.level(DataService.get(player).Jobs[job]))
end

function GatherService.addXp(player: Player, job: string, amount: number)
	local before = GatherService.level(player, job)
	DataService.add(player, { "Jobs", job }, math.floor(amount))
	local level = GatherService.level(player, job)
	if level > before then
		Net.fire(player, "Gather", "level", job, level)
	end
end

-- ===== Cây và đá =====
local function later(delay: number, run: () -> ())
	table.insert(waiting, { At = os.clock() + delay, Run = run })
end

local function within(range: { number }): number
	return range[1] + rng:NextNumber() * (range[2] - range[1])
end

local function stop(player: Player)
	local job = workers[player]
	if job then
		workers[player] = nil
		if player.Parent == Players then
			Net.fire(player, "Gather", "stop")
		end
	end
end
GatherService.stop = stop

local function work(player: Player, node)
	local why = GatherService.blocked(player)
	if why then
		Net.notify(player, why, "error")
		return
	end
	local _, humanoid, root = CharacterService.parts(player)
	local current = workers[player]
	if not humanoid or not root or node.Down or current and current.Node == node
		or ((root.Position - node.Part.Position) * flat).Magnitude > Gather.Reach + 3 or math.abs(root.Position.Y - node.Part.Position.Y) > 16 then
		return
	end
	CharacterService.dismount(player)
	-- đổi mục tiêu không được bỏ qua thời gian nghỉ giữa hai nhát
	local session = DataService.session(player)
	workers[player] = { Node = node, Job = if node.Kind == "tree" then "wood" else "mine", Next = math.max(os.clock() + 0.25, session.SwingAt or 0) }
end

-- Khối đánh dấu một cây hoặc tảng đá. at: điểm trên mặt đất
local function plant(kind: string, zone, item: string, at: Vector3, hp: number, spot: any)
	local tree = kind == "tree"
	local part = Instance.new("Part")
	part.Name = if tree then "Tree" else "Rock"
	part.Anchored, part.CanTouch, part.CastShadow = true, false, false
	part.Transparency = 1
	part.Size = if tree then V(2.4, 9, 2.4) else V(5, 5, 5)
	part.CFrame = CFrame.new(at + V(0, part.Size.Y / 2 - 0.3, 0)) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0)
	part:SetAttribute("Kind", kind)
	part:SetAttribute("Zone", zone.Id)
	part:SetAttribute("Item", item)
	part:SetAttribute("Seed", rng:NextInteger(1, 1e6))
	local node = { Kind = kind, Zone = zone, Item = item, Part = part, Hp = hp, Max = hp, Hits = {}, Spot = spot } :: any
	node.Prompt = Build.prompt(part, if tree then "Chop" else "Mine", if tree then Items.ById[item].Name:gsub(" Log", "") .. " Tree" else Items.ById[item].Name, function(player)
		work(player, node)
	end)
	part:AddTag("GatherNode")
	part.Parent = folder
	GatherService.Nodes[part] = node
	return node
end

local function growTree(zone)
	local pos = WorldService.claim(zone, rng, 4, 1, 3)
	if pos then
		plant("tree", zone, Gather.WoodOf[zone.Id], pos, Gather.Hp[Gather.rank(zone.Id)], pos)
	else
		later(30, function()
			growTree(zone)
		end)
	end
end

local used: { [Vector3]: boolean } = {}
local function growRock(zone)
	local free = {}
	for _, spot in WorldService.Points.mines[zone.Id].Spots do
		if not used[spot] then
			table.insert(free, spot)
		end
	end
	local spot = free[rng:NextInteger(1, #free)]
	local roll, kind = rng:NextNumber() * 100, "stone"
	for id, vein in Gather.Vein do
		roll -= vein.Weight
		if roll <= 0 then
			kind = id
			break
		end
	end
	used[spot] = true
	local item = if kind == "stone" then Gather.StoneOf[zone.Id] elseif kind == "ore" then "ore_" .. zone.Id else "gem_" .. zone.Id
	local node = plant("rock", zone, item, spot, Gather.Hp[Gather.rank(zone.Id)] * Gather.Vein[kind].Hp, spot)
	node.Vein = Gather.Vein[kind]
end

-- Đổ: chia phần cho mọi người đã góp sức, hẹn mọc lại
local function fell(node, last: Player)
	node.Down = true
	node.Prompt.Enabled = false
	later(Gather.Impact, function()
		local part, tree = node.Part, node.Kind == "tree"
		local _, _, body = CharacterService.parts(last)
		local away = if body then (part.Position - body.Position) * flat else V(1, 0, 0)
		part:SetAttribute("Fall", if away.Magnitude > 0.1 then away.Unit else V(1, 0, 0))
		part:SetAttribute("Down", true) -- máy người chơi vẽ cảnh đổ khi thấy thuộc tính này
		part.CanCollide = false
		local info = if tree then Gather.Tree else node.Vein
		local job, rank = if tree then "wood" else "mine", Gather.rank(node.Zone.Id)
		for player in node.Hits do
			local data = DataService.get(player)
			local _, _, root = CharacterService.parts(player)
			if data and root and (root.Position - part.Position).Magnitude < SHARE then
				local amount = rng:NextInteger(info.Min, info.Max) + (if rng:NextNumber() < Gather.extra(GatherService.level(player, job)) then 1 else 0)
				local xp = math.floor(Gather.Xp[rank] * (if tree then 1 else info.Xp))
				InventoryService.give(player, node.Item, amount)
				DataService.add(player, { "Counters", if tree then "Chopped" else "Mined" }, 1)
				Net.fire(player, "Gather", "gain", part.Position, node.Item, amount, job, xp)
				GatherService.addXp(player, job, xp)
				ProgressService.reward(player, { Xp = F.enemyXp({ Level = math.min(data.Level, node.Zone.MaxLevel) }) })
			end
		end
		later(1, function()
			GatherService.Nodes[part] = nil
			part:Destroy()
			later(within(if tree then Gather.TreeDelay else Gather.RockDelay), function()
				if tree then
					WorldService.release(node.Spot)
					growTree(node.Zone)
				else
					used[node.Spot] = nil
					growRock(node.Zone)
				end
			end)
		end)
	end)
end

local function swing(player: Player, job, now: number)
	local node = job.Node
	local _, humanoid, root = CharacterService.parts(player)
	if not root or not humanoid or node.Down or GatherService.blocked(player)
		or ((root.Position - node.Part.Position) * flat).Magnitude > Gather.Reach or math.abs(root.Position.Y - node.Part.Position.Y) > 16 then
		stop(player)
		return
	end
	local data = DataService.get(player)
	local time = Gather.swingTime(GatherService.level(player, job.Job))
	job.Next = now + time
	DataService.session(player).SwingAt = job.Next
	local crit = rng:NextNumber() < 0.12
	node.Hp -= Gather.Tiers[data.Tools[job.Job]].Power * (if crit then 2 else 1)
	node.Hits[player] = true
	GatherService.near(node.Part.Position, "Gather", "swing", player, node.Part, math.max(0, node.Hp / node.Max), crit, time, data.Tools[job.Job])
	if node.Hp <= 0 then
		workers[player] = nil
		fell(node, player)
		for other, entry in workers do
			if entry.Node == node then
				stop(other)
			end
		end
	end
end

-- ===== Hầm mỏ =====
local function travel(player: Player, to: CFrame)
	local session = DataService.session(player)
	if session.MineBusy then
		return
	end
	session.MineBusy = true
	stop(player)
	CharacterService.teleport(player, to.Position, to.Position + to.LookVector * 10)
	session.MineBusy = nil
end

function GatherService.enter(player: Player, zoneId: string)
	local why = GatherService.blocked(player) or (if CharacterService.inPvp(player) then "You can't enter the mine during a PvP fight" else nil)
	local mine = WorldService.Points.mines[zoneId]
	local _, _, root = CharacterService.parts(player)
	if why then
		Net.notify(player, why, "error")
	elseif root and (root.Position - mine.Door.Position).Magnitude < 24 then
		travel(player, mine.Entry)
	end
end

function GatherService.leave(player: Player, zoneId: string)
	local mine = WorldService.Points.mines[zoneId]
	local _, _, root = CharacterService.parts(player)
	if root and (root.Position - mine.Exit.Position).Magnitude < 24 then
		travel(player, mine.Front)
	end
end

-- ===== Dụng cụ =====
-- Cần câu chỉ mua, cá chỉ bán được khi đứng cạnh người câu cá ở bến. Trả về lý do nếu còn ở xa
function GatherService.away(player: Player): string?
	local _, _, root = CharacterService.parts(player)
	if root and root.Position.Y < 280 then
		local _, _, far = Folk.angler(root.Position)
		if far <= Folk.Reach then
			return nil
		end
	end
	return "Find a fisherman on a pier"
end

local function upgrade(player: Player, job): (boolean, string?)
	local data = DataService.get(player)
	if not data or type(job) ~= "string" or not Gather.JobById[job] then
		return false
	end
	local why = if job == "fish" then GatherService.away(player) else nil
	if why then
		return false, why
	end
	local tier = data.Tools[job] + 1
	local def = Gather.Tiers[tier]
	if not def then
		return false, "This tool is already the best"
	elseif GatherService.level(player, job) < def.Level then
		return false, `Reach {Gather.JobById[job].Name} level {def.Level} first`
	end
	for id, amount in def.Cost.Items do
		if (data.Items[id] or 0) < amount then
			return false, `Not enough {Items.ById[id].Name}`
		end
	end
	if not DataService.spend(player, "Coins", def.Cost.Coins) then
		return false, "Not enough coins"
	end
	for id, amount in def.Cost.Items do
		InventoryService.take(player, id, amount)
	end
	DataService.set(player, { "Tools", job }, tier)
	return true, `{def.Name} {Gather.JobById[job].Tool} ready!`
end

function GatherService.start()
	folder = Instance.new("Folder")
	folder.Name = "GatherNodes"
	folder.Parent = workspace
	for _, zone in Zones.List do
		local mine = WorldService.Points.mines[zone.Id]
		Build.prompt(mine.Door, "Enter mine", zone.Name, function(player)
			GatherService.enter(player, zone.Id)
		end)
		Build.prompt(mine.Exit, "Leave mine", zone.Name, function(player)
			GatherService.leave(player, zone.Id)
		end)
		for _ = 1, Gather.Trees do
			growTree(zone)
		end
		for _ = 1, Gather.Rocks do
			growRock(zone)
		end
	end
	Net.action("UpgradeTool", upgrade)
	-- AUTO chặt cây, đào đá: cùng luật với nút bấm trên cây (khoảng cách kiểm tra trong work, enter)
	Net.action("GatherWork", function(player, part)
		local node = typeof(part) == "Instance" and GatherService.Nodes[part :: any]
		if not node then
			return false
		end
		work(player, node)
		return true
	end)
	Net.action("GatherEnter", function(player, zoneId)
		if type(zoneId) ~= "string" or not Zones.ById[zoneId] then
			return false
		end
		GatherService.enter(player, zoneId)
		return true
	end)
	Net.action("GatherStop", function(player)
		stop(player)
		return true
	end)
	Players.PlayerRemoving:Connect(function(player)
		workers[player] = nil
		for _, node in GatherService.Nodes do
			node.Hits[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local now = os.clock()
			for player, job in table.clone(workers) do
				if now >= job.Next and workers[player] == job then
					swing(player, job, now)
				end
			end
			for i = #waiting, 1, -1 do
				local entry = waiting[i]
				if now >= entry.At then
					table.remove(waiting, i)
					entry.Run()
				end
			end
		end
	end)
end

return GatherService
