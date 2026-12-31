--[[
	Dẫn đường nhiệm vụ. Đường đi do Router tìm (theo đường mòn, vòng qua nước và vách núi, qua cầu, ra bến cảng nếu đích ở đảo khác).
	Ở đây chỉ quyết định đích và đường: UI/Tracker vẽ chấm đỏ lên đích (Guide.Mark) và dấu "!" vàng lên NPC đang chờ giao nhiệm vụ (Guide.Call).
	Đích luôn là một NPC, một con quái hay một món cụ thể: chưa thấy con nào thì tới chỗ loại đó sinh ra, không trỏ vào giữa vùng.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Quests = require(Shared.Config.Quests)
local SeaMap = require(Shared.SeaMap)
local Signal = require(Shared.Signal)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Effects = require(script.Parent.Effects)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Net = require(Shared.Net)
local Router = require(script.Parent.Router)
local State = require(script.Parent.State)

local Guide = {
	Enabled = false,
	Distance = nil :: number?,
	Path = {} :: { Vector3 }, -- các điểm rẽ còn phải đi qua, điểm cuối là đích (hoặc đầu bến cảng nếu phải đi thuyền)
	-- chỗ chấm đỏ đang bám: { Key, Name?, View? (quái, chấm đi theo nó) hoặc Point (mặt đất), Lift (cao bao nhiêu stud), Radius (vòng dưới chân), Boat? }
	Mark = nil :: any,
	Call = nil :: any, -- NPC đang giữ nhiệm vụ cốt truyện kế tiếp (dạng của Mark, có Quest = true), nil = đang làm nhiệm vụ rồi
	Sailing = false, -- đang ngồi thuyền (Boat.luau đặt)
	Port = nil :: string?, -- vùng có bến gần mục tiêu nhất, để tự lái tới
	ByBoat = false, -- mục tiêu ở đảo khác, phải đi thuyền
	-- { Id, Name, Zone, Hunt? }: trùm hoặc quái (Hunt: thôi theo dấu khi săn xong), hoặc { Id, Name, Color, Icon, Point, Checkpoint?, Reach? }: một chỗ cần tới (cổng, khu chợ...), thay cho mục tiêu nhiệm vụ. Reach: tới gần chừng này thì thôi
	Track = nil :: any,
	Tracked = Signal.new(), -- (Track hoặc nil)
}
local V3 = Vector3.new

local function flat(v: Vector2): Vector3
	return WorldMap.ground(v.X, v.Y)
end

-- Chỗ chắc chắn có một loại quái, dùng khi chưa thấy con nào
local function nest(def: any): Vector3
	local at = if def.Boss then nil else Workspace:GetAttribute("Guide_mob_" .. def.Id)
	local zone = Zones.ById[def.Zone]
	return if typeof(at) == "Vector3" then at else flat(if def.Boss then zone.Arena else zone.Center)
end

Guide.nest = nest

local hunted -- con quái đang dẫn tới, giữ nguyên cho tới khi nó chết để đích không nhảy qua nhảy lại
local function seek(origin: Vector3, match: (any) -> boolean): any
	hunted = EnemyRenderer.viewOf(origin, match, hunted)
	return hunted
end

local function place(point: Vector3?, name: string?, lift: number?, radius: number?): any
	return point and { Key = point, Name = name, Point = point, Lift = lift or 10, Radius = radius or 5 }
end

-- Dấu bám đúng một NPC (Config/Folk): chấm nằm trên bảng tên, vòng nằm dưới chân
local function person(where: string, key: string, lift: number?): any
	local at, who = Folk.at(where, key), Folk.find(where, key)
	local tall = if key == "egg" then 5 else 2.5 -- khối đánh dấu cao hơn mặt đất chừng này
	return if at and who then place(at - V3(0, tall, 0), who.Name, (lift or 8.2) + tall, 3.4) else nil
end

-- NPC giao nhiệm vụ của một vùng; chấm nằm trên bong bóng "!" của NPC
local function giver(zoneId: string): any
	local mark = person(zoneId, "npc", 12.6)
	if mark then
		mark.Quest = true
	end
	return mark
end

-- Chỗ cần tới, dạng của Guide.Mark (chưa tính chuyện đi thuyền). nil = không có điểm cụ thể
local function choose(origin: Vector3): any
	local function beast(view: any): any
		return { Key = view, Name = view.Def.Name, View = view, Lift = view.Height + (if view.Def.Boss then 4.6 else 3.2), Radius = view.Radius + 2 }
	end
	local track = Guide.Track
	if track then
		local mark
		if track.Point then
			mark = place(track.Point, track.Name, track.Lift or 12, track.Radius or 6)
		else
			local view = seek(origin, function(other)
				return other.Id == track.Id
			end)
			mark = if view then beast(view) else place(nest(Enemies.ById[track.Id]), track.Name, 14, 8)
		end
		mark.Named = true -- người chơi tự chọn: luôn ghi tên để biết đang theo ai
		return mark
	end
	local data = State.Data
	local quest = Quests.Main[data.Quest.Index]
	if not quest then
		return nil
	elseif not Quests.taken(data) then
		return giver(quest.By) -- tới NPC nhận đã
	end
	local home = F.topZone(data.Level).Id -- khu chợ hợp cấp nhất
	if quest.Type == "kill" or quest.Type == "killzone" or quest.Type == "level" then
		local def = if quest.Type == "kill" then Enemies.ById[quest.Target] else nil
		local zoneId = if def then def.Zone elseif quest.Type == "level" then home else quest.Target
		local view = seek(origin, function(other)
			return if def then other == def else other.Zone == zoneId and not other.Boss
		end)
		if view then
			return beast(view)
		end
		local first = def or Enemies.ByZone[zoneId][1]
		return place(nest(first), first.Name, 14, 8)
	elseif quest.Type == "hatch" then
		return person(home, "egg")
	elseif quest.Type == "weapon" then
		return person(home, "weapon")
	elseif quest.Type == "craft" then
		return person(home, "craft")
	elseif quest.Type == "talk" then
		return giver(quest.Target)
	end
	return nil
end

-- Vị trí cần tới cho nhiệm vụ hiện tại, nil = không có điểm cụ thể
function Guide.target(origin: Vector3): Vector3?
	local mark = choose(origin)
	return mark and (if mark.View then mark.View.CFrame.Position else mark.Point)
end

-- Theo dấu một con trùm hoặc một cổng (nil = thôi). Chấm đỏ bật trong lúc theo dấu rồi trở lại như cũ
local before = false
function Guide.track(track)
	if track and not Guide.Track then
		before = Guide.Enabled
	end
	if track then
		Guide.Enabled = true
	elseif Guide.Track then
		Guide.Enabled = before
	end
	Guide.Track = track
	Guide.Tracked:Fire(track)
end

-- Theo dấu đúng một NPC. Trả về tên người đó, nil = chưa dựng xong
function Guide.person(where: string, key: string): string?
	local mark, who = person(where, key), Folk.find(where, key)
	if not mark or not who then
		return nil
	end
	local color = if Zones.ById[where] then Zones.ById[where].Color else Color3.fromRGB(150, 226, 255)
	Guide.track({ Id = `npc_{where}_{key}`, Name = who.Name, Color = color, Icon = who.Icon, Point = mark.Point, Lift = mark.Lift, Radius = 3.4, Reach = 9 })
	return who.Name
end

-- Nút Guide: bật tắt và nhớ cho lần sau
function Guide.toggle()
	Guide.Enabled = not Guide.Enabled
	before = Guide.Enabled
	task.spawn(Net.call, "SetSetting", "Guide", Guide.Enabled)
end

-- Cả chặng đường từ `from` tới `goal`: từng đoạn đi bộ do Router tìm, cầu và bến cảng theo WorldMap. Có nghỉ giữa chừng
-- afoot: chỉ tính đường đi bộ (AUTO đi việc của nó, không theo bến mà chấm đỏ đang chỉ)
local function plan(from: Vector3, goal: Vector3, afoot: boolean?): { Vector3 }
	local path: { Vector3 } = {}
	local at = from
	if Guide.Port and not afoot and (Guide.Sailing or WorldMap.inland(from.X, from.Z) < -30 and not WorldMap.dockAt(from.X, from.Z) and not WorldMap.bridgeAt(from.X, from.Z)) then
		-- trên biển: men theo luồng tới bến
		for _ = 1, 4 do
			local next = SeaMap.route(at.X, at.Z, Guide.Port)
			if not next or (V3(next.X, 0, next.Y) - at).Magnitude < 1 then
				break
			end
			at = V3(next.X, 0, next.Y)
			table.insert(path, at)
		end
		return path
	end
	if afoot and not WorldMap.dockAt(at.X, at.Z) and WorldMap.inland(at.X, at.Z) < 0 then
		-- vừa bước khỏi thuyền hoặc rơi xuống nước sát bến: lên mặt cầu trước đã, không thì đường tính ra lại vòng sang đảo khác
		local dock, t = WorldMap.dockAt(at.X, at.Z, 60)
		if dock then
			local step = WorldMap.pierPoint(dock, math.clamp(t, 2, dock.Length - 4), 0)
			at = V3(step.X, 0, step.Y)
			table.insert(path, at)
		end
	end
	for _ = 1, 14 do
		local x, z = WorldMap.stop(at.X, at.Z, goal.X, goal.Z)
		local next = V3(x, 0, z)
		if (next - at).Magnitude < 1 then
			break
		end
		if WorldMap.dockAt(at.X, at.Z) or WorldMap.bridgeAt(at.X, at.Z) or (next - at).Magnitude < 24 then
			table.insert(path, next)
		else
			for _, point in Router.find(at, next) do
				table.insert(path, point)
			end
		end
		at = next
	end
	return path
end

Guide.plan = plan

-- Bỏ các điểm đã đi qua. Trả về quãng đường còn lại và độ lệch khỏi đường
local function follow(at: Vector3): (number, number)
	local path = Guide.Path
	-- đang ở gần đoạn nào nhất trong mấy đoạn tới (đoạn 0 là từ chỗ đứng tới điểm đầu)
	local off = math.huge
	local skip = 0
	for i = 1, math.min(#path - 1, 5) do
		local a, line = path[i], path[i + 1] - path[i]
		local t = math.clamp((at - a):Dot(line) / math.max(1, line:Dot(line)), 0, 1)
		local d = (a + line * t - at).Magnitude
		if d < off then
			off = d
			if (t > 0.02 or (at - a).Magnitude < 8) and d < 14 then
				skip = i
			end
		end
	end
	for _ = 1, skip do
		table.remove(path, 1)
	end
	local left, last = 0, at
	for _, point in path do
		left += (point - last).Magnitude
		last = point
	end
	return left, if #path <= 1 or skip > 0 then 0 else off
end

function Guide.start()
	Guide.Enabled = State.Data.Settings.Guide ~= false
	before = Guide.Enabled

	local target: Vector3?, job, busy = nil, 0, false
	local planned: Vector3?, plannedAt = nil, 0
	local aim = ""

	-- Tìm lại đường trong luồng riêng; kết quả cũ vẫn dùng cho tới khi có đường mới
	local function renew(from: Vector3, goal: Vector3)
		busy = true
		job += 1
		local mine = job
		planned, plannedAt = goal, os.clock()
		task.spawn(function()
			local ok, path = pcall(plan, from, goal)
			busy = false
			if ok and mine == job and target then
				Guide.Path = path
			end
		end)
	end

	local function check(root: BasePart, now: number)
		local task_ = Guide.Track
		if task_ and task_.Hunt and State.Data.Bounty.Target ~= task_.Id then
			Guide.track(nil) -- săn xong hoặc đổi con khác
		end
		local next = if root.Position.Y < 280 then Quests.Main[State.Data.Quest.Index] else nil
		Guide.Call = if not next then nil elseif next.Type == "talk" then giver(next.Target) elseif not Quests.taken(State.Data) then giver(next.By) else nil
		local mark = if root.Position.Y < 280 then choose(root.Position) else nil
		target = mark and (if mark.View then mark.View.CFrame.Position else mark.Point)
		Guide.Port, Guide.ByBoat = nil, false
		local from = V3(root.Position.X, 0, root.Position.Z)
		local goal = target and V3(target.X, 0, target.Z)
		Guide.Distance = if goal then (goal - from).Magnitude else nil
		if Guide.Track and Guide.Track.Reach and Guide.Distance and Guide.Distance < Guide.Track.Reach then
			Guide.track(nil)
			check(root, now)
			return
		end
		if not goal then
			Guide.Path, Guide.Mark, planned = {}, nil, nil
			return
		end
		-- đích mới: bỏ đường cũ
		local quest = State.Data.Quest
		local name = if Guide.Track then "t" .. tostring(Guide.Track.Id) else `q{quest.Index}{quest.Taken == true}`
		if name ~= aim then
			aim = name
			Guide.Path, planned, plannedAt = {}, nil, 0
			job += 1
		end
		local port = WorldMap.landAt(goal.X, goal.Z)
		Guide.Port = if port and WorldMap.DockOf[port] then port else nil
		Guide.ByBoat = not Guide.Sailing and WorldMap.needBoat(WorldMap.landAt(from.X, from.Z), port)
		local _, off = follow(from)
		local moved = if planned then (goal - planned).Magnitude else math.huge
		if not busy and (moved > 30 or off > 26 or #Guide.Path == 0 or Guide.Sailing and now - plannedAt > 1.5) and now - plannedAt > 0.8 then
			renew(from, goal)
		elseif moved > 1 and #Guide.Path > 0 and not Guide.ByBoat and not Guide.Sailing and moved <= 30 then
			Guide.Path[#Guide.Path] = goal -- quái đi lại quanh chỗ cũ
		end
		-- đích ở đảo khác: chấm bám vào đầu bến cảng phải tới trước (trên bờ: bến của đảo này, trên biển: bến của đảo kia)
		local path = Guide.Path
		if (Guide.ByBoat or Guide.Sailing and Guide.Port) and #path > 0 then
			local dock = path[#path]
			mark = { Key = "dock", Name = if Guide.Sailing then "Land here" else "Take a boat", Point = V3(dock.X, math.max(WorldMap.height(dock.X, dock.Z), WorldMap.WaterLevel + 2), dock.Z), Lift = 9, Radius = 6, Boat = true }
		end
		Guide.Mark = mark
	end

	local checked = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - checked > 0.4 then
			checked = now
			local root = Effects.rootOf(Players.LocalPlayer)
			if root then
				check(root, now)
			else
				Guide.Mark, Guide.Call = nil, nil
			end
		end
	end)
end

return Guide
