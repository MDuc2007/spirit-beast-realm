--[[
	AUTO khai thác (Combat.Job): chặt cây, đào đá trong hầm, câu cá. AutoFight gọi step mỗi nhịp khi không phải né đòn hay đánh trả.
	Chỉ bấm thay người chơi: mọi lần chặt, ném cần, kéo cá vẫn do máy chủ kiểm tra như bấm tay.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local Folk = require(Shared.Config.Folk)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Combat = require(script.Parent.Combat)
local Fishing = require(script.Parent.Fishing)
local Gather = require(script.Parent.Gather)
local State = require(script.Parent.State)

export type Legs = { trek: (Humanoid, BasePart, Vector3, number) -> string, walk: (Humanoid, BasePart, Vector3) -> boolean, rest: (Humanoid, BasePart) -> () }

local AutoGather = {}
local flat = Vector3.new(1, 0, 1)
local node: BasePart? = nil -- cây, tảng đá đang nhắm
local asked = 0 -- lần gần nhất xin máy chủ bắt đầu làm
local tries = 0
local skip: { [Instance]: number } = {}
local press, state = 0, "" -- giờ được bấm lần kế tiếp khi câu; trạng thái câu của nhịp trước

function AutoGather.reset()
	node, asked, tries, press, state = nil, 0, 0, 0, ""
	table.clear(skip)
end

-- Vùng nên làm: vùng đang đứng nếu đủ cấp, không thì vùng hợp cấp nhất
local function field(from: Vector3)
	local here = WorldMap.zoneAt(from.X, from.Z)
	return if here and here.Level <= State.Data.Level then here else F.topZone(State.Data.Level)
end

local function nearest(kind: string, from: Vector3): BasePart?
	local best, low = nil, math.huge
	local now = os.clock()
	for _, part in CollectionService:GetTagged("GatherNode") do
		local p = part :: BasePart
		if p:GetAttribute("Kind") ~= kind or p:GetAttribute("Down") or (skip[p] or 0) > now then
			continue
		elseif kind == "tree" and Zones.ById[p:GetAttribute("Zone") :: string].Level > State.Data.Level then
			continue
		end
		local d = ((p.Position - from) * flat).Magnitude
		if kind == "rock" and d > Config.Cave.Radius * 2.2 then
			continue -- hầm khác
		elseif d < low then
			best, low = p, d
		end
	end
	return best
end

-- Tới sát cây, đá rồi chặt tới khi đổ
local function work(kind: string, humanoid: Humanoid, root: BasePart, legs: Legs): string
	local from, now = root.Position, os.clock()
	if node and (not node.Parent or node:GetAttribute("Down")) then
		node, tries = nil, 0
	end
	node = node or nearest(kind, from)
	local part = node
	if not part then
		legs.rest(humanoid, root)
		return if kind == "tree" then "Waiting for trees" else "Waiting for rocks"
	end
	local gap = ((part.Position - from) * flat).Magnitude
	if gap > (if kind == "tree" then 7 else 8) and not (Gather.Working and Gather.Working.Part == part) then
		local ok = if kind == "tree" then legs.trek(humanoid, root, part.Position, 6) ~= "lost" else legs.walk(humanoid, root, part.Position)
		if not ok then
			skip[part], node = now + 45, nil
		end
		return if kind == "tree" then "To a tree" else "To a rock"
	end
	if not Gather.Working or Gather.Working.Part ~= part then
		legs.rest(humanoid, root)
		if now - asked > 1.6 then
			asked = now
			tries += 1
			if tries > 4 then
				skip[part], node, tries = now + 45, nil, 0
			else
				task.spawn(Net.call, "GatherWork", part)
			end
		end
	end
	return if kind == "tree" then "Chopping" else "Mining"
end

local function mine(humanoid: Humanoid, root: BasePart, legs: Legs): string
	if Gather.Cave then
		return work("rock", humanoid, root, legs)
	end
	local zone = field(root.Position)
	local door = Workspace:GetAttribute("Guide_mine_" .. zone.Id)
	if typeof(door) ~= "Vector3" then
		return "No mine here"
	end
	if legs.trek(humanoid, root, door, 12) == "there" and os.clock() - asked > 3 then
		asked = os.clock()
		Gather.Travel:Fire(zone.Id, true) -- màn che như khi tự bấm nút cửa hầm
		task.spawn(Net.call, "GatherEnter", zone.Id)
	end
	return "To the mine"
end

local function fish(humanoid: Humanoid, root: BasePart, legs: Legs): string
	local now = os.clock()
	if not Fishing.Near and Fishing.State == "idle" then
		local land = WorldMap.landAt(root.Position.X, root.Position.Z)
		local at = Folk.at(land, "fish")
		if not at then
			_, at = Folk.angler(root.Position)
		end
		if not at then
			return "No water here"
		elseif legs.trek(humanoid, root, at, 7) == "there" then
			-- đang trên yên thì chưa câu được: xuống đã
			if root.Parent and game:GetService("Players").LocalPlayer:GetAttribute("Mount") and now > press then
				press = now + 1
				task.spawn(Net.call, "Ride")
			end
		end
		return "To the water"
	end
	legs.rest(humanoid, root)
	if Fishing.State ~= state then
		state = Fishing.State
		press = now + (if state == "bite" then 0.3 elseif state == "idle" then 1.4 else 0.35)
	end
	if state == "idle" and now > press then
		press = now + 1.5
		Fishing.press() -- lần đầu lấy cần, lần sau ném
	elseif state == "bite" and now > press then
		press = now + 0.8
		Fishing.press()
	end
	return "Fishing"
end

-- Đang kéo cá: bấm khi vạch vào giữa vùng xanh. Gọi mỗi khung hình vì vạch chạy nhanh
function AutoGather.pull()
	local stage = Fishing.Stage
	if Fishing.State == "pull" and stage and not stage.Stopped and os.clock() > press then
		local at = Config.needle(os.clock() - stage.Began, stage.Period)
		if math.abs(at - stage.Center) < stage.Width * 0.3 then
			press = os.clock() + 0.3
			Fishing.press()
		end
	end
end

function AutoGather.step(humanoid: Humanoid, root: BasePart, legs: Legs): string
	if Combat.Job == "wood" then
		return work("tree", humanoid, root, legs)
	elseif Combat.Job == "mine" then
		return mine(humanoid, root, legs)
	end
	return fish(humanoid, root, legs)
end

return AutoGather
