-- Vẽ pet của mọi người chơi: đi theo, lao vào cắn quái cùng chủ, và có tính cách khi rảnh (ngó nghiêng, nhảy, ngồi, ngủ).
-- Chỉ là hình ảnh. Server công bố danh sách pet qua attribute.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)
local WorldMap = require(Shared.WorldMap)
local Effects = require(script.Parent.Effects)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Pixels = require(script.Parent.Pixels)

local PetRenderer = {}
local groups = {} -- [player] = { Views, ... }
local folder: Folder
local A, CF, V = CFrame.Angles, CFrame.new, Vector3.new
local rnd = Pixels.rnd
local WHITE = Color3.new(1, 1, 1)
local PI2 = math.pi * 2
local LEASH, TURN, LUNGE = 26, 0.85, 0.36 -- tầm lao vào quái, giây giữa hai lượt cắn của một con, giây một cú bổ

local function clear(player: Player)
	local group = groups[player]
	for _, view in if group then group.Views else {} do
		view.Rig.Model:Destroy()
	end
	groups[player] = nil
end

local function rebuild(player: Player)
	clear(player)
	local json = player:GetAttribute("Pets")
	if type(json) ~= "string" then
		return
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok then
		return
	end
	local views = {}
	for i, entry in list do
		local def = Pets.ById[entry[1]]
		if def then
			local rig = PetModels.rig(entry[1], entry[2], 0.95)
			rig.Model.Parent = folder
			table.insert(views, {
				Rig = rig, Phase = i * 1.3, Move = 0, Def = def, Flying = def.Extras.wings or def.Shape == "ghost", Glow = entry[2] > 0 and Pets.Tiers[entry[2]].Color or nil, Spark = 0,
				Mood = nil, MoodAt = 0, Lunge = nil, Angle = i / #list * PI2,
			})
		end
	end
	groups[player] = { Views = views, Checked = 0, Prey = nil, Angry = 0, Still = 0, Next = 0, Turn = 0 }
end

-- ===== Lúc rảnh =====
-- Mỗi tâm trạng trả về: độ cao thêm, nghiêng trước sau, xoay ngang, nghiêng bên
local Moods = {
	look = { 1.8, function(k: number)
		return 0, -0.12 * math.sin(k * math.pi), math.sin(k * PI2) * 0.75, 0.1 * math.sin(k * PI2)
	end },
	hop = { 0.9, function(k: number)
		return math.abs(math.sin(k * PI2)) * 1.5, math.cos(k * PI2 * 2) * 0.14, 0, 0
	end },
	sit = { 5, function(k: number)
		local w = math.min(1, k * 10, (1 - k) * 10)
		return -0.32 * w, 0.32 * w, math.sin(k * 9) * 0.25 * w, 0
	end },
	spin = { 1, function(k: number)
		return math.sin(k * math.pi) * 2.2, 0, k * PI2 * 2, 0
	end },
	shake = { 0.6, function(k: number)
		return 0, 0, 0, math.sin(k * 40) * 0.22 * (1 - k)
	end },
}
local PLAYFUL = { "look", "look", "hop", "sit", "shake", "spin" }

local function mood(group, view, dt: number): (number, number, number, number)
	if view.Mood then
		view.MoodAt += dt
		local def = Moods[view.Mood]
		local k = view.MoodAt / def[1]
		if k < 1 then
			return def[2](k)
		end
		view.Mood = nil
		view.Rest = rnd(1.5, 5)
	elseif group.Still > 25 then
		-- ngủ: nằm bẹp, thở chậm, chữ Z pixel bay lên
		view.Snore = (view.Snore or 0) + dt
		if view.Snore > 1.6 and view.Pos and Pixels.near(view.Pos, 70) then
			view.Snore = rnd(-0.6, 0)
			local at = view.Pos + V(0.6, 2, 0)
			for i, piece in { { V(0, 0.3, 0), 0, 0.7 }, { V(0, 0, 0), 0.8, 0.75 }, { V(0, -0.3, 0), 0, 0.7 } } do
				Pixels.spawn({
					Pos = at, Size = V(piece[3], 0.16, 0.16), Life = 1.7, Colors = { WHITE }, Low = true, Hold = 0.6, Grow = 0.15,
					Fn = function(_, k)
						local eye = Workspace.CurrentCamera.CFrame
						return (CF(at + V(math.sin(k * 5 + i * 0) * 0.35, k * 2.6, 0)) * eye.Rotation) * CF(piece[1] * (0.7 + k * 0.6)) * A(0, 0, piece[2])
					end,
				})
			end
		end
		return -0.5 + math.sin(os.clock() * 1.6) * 0.05, 0.06, 0, if view.Flying then 0 else 0.16
	else
		view.Snore = nil
		view.Rest = (view.Rest or rnd(1, 4)) - dt
		if view.Rest <= 0 and group.Still > 1.5 then
			view.Mood, view.MoodAt = PLAYFUL[math.random(#PLAYFUL)], 0
		end
	end
	return 0, 0, 0, 0
end

-- ===== Đánh nhau =====
local function hunt(player: Player, group, root: BasePart, now: number)
	if now > group.Checked then
		group.Checked = now + 0.2
		local prey = EnemyRenderer.prey(root.Position, LEASH)
		if not prey and now < group.Angry then
			prey = EnemyRenderer.nearest(root.Position, LEASH)
		end
		if prey ~= group.Prey then
			group.Prey = prey
			group.Next = now + 0.25
		end
	end
	local prey = group.Prey
	if prey and (prey.Dying or not prey.Part.Parent) then
		group.Prey, group.Checked = nil, 0
		-- hạ được mục tiêu: một con nhảy mừng
		local view = group.Views[math.random(math.max(1, #group.Views))]
		if view and prey.Dying then
			view.Mood, view.MoodAt = "hop", 0
		end
		return nil
	end
	-- lần lượt từng con bổ vào
	local count = #group.Views
	if prey and now > group.Next and count > 0 then
		group.Next = now + TURN / count
		group.Turn = group.Turn % count + 1
		local view = group.Views[group.Turn]
		if not view.Lunge and view.Pos and (view.Pos - prey.CFrame.Position).Magnitude < prey.Radius + 9 then
			view.Lunge = { T = 0, Hit = false }
		end
	end
	return prey
end

local function follow(player: Player, group, dt: number, eye: Vector3, now: number)
	local root = Effects.rootOf(player)
	if not root then
		return
	end
	local views = group.Views
	local visible = (root.Position - eye).Magnitude < 220
	if not visible then
		if not group.Hidden then
			group.Hidden = true
			for _, view in views do
				view.Rig.Root.CFrame = CF(0, -150, 0)
				view.Pos = nil
			end
		end
		return
	end
	group.Hidden = false
	local vel = root.AssemblyLinearVelocity
	local last = group.At or root.Position
	group.At = root.Position
	local moved = (root.Position - last).Magnitude / math.max(dt, 0.001)
	group.Still = if moved < 0.6 and vel.Magnitude < 1 then group.Still + dt else 0
	local prey = hunt(player, group, root, now)
	if prey then
		group.Still = 0
	end
	local count = #views
	local feet = root.Position.Y - 3
	for i, view in views do
		local goal
		if prey then
			-- vây quanh con mồi, xoay chậm quanh nó
			local a = view.Angle + now * 0.5
			local r = prey.Radius + 3.4
			local c = prey.CFrame.Position
			goal = V(c.X + math.cos(a) * r, 0, c.Z + math.sin(a) * r)
		else
			local row, col = (i - 1) // 3, (i - 1) % 3
			local inRow = math.min(3, count - row * 3)
			goal = (root.CFrame * CF((col - (inRow - 1) / 2) * 4.4, 0, 5.5 + row * 4.2)).Position
		end
		-- bám mặt đất khi ở ngoài thế giới, bám chân chủ khi ở phòng riêng / trên không
		local ground = WorldMap.height(goal.X, goal.Z)
		local y = if math.abs(ground - feet) < 7 then math.max(ground, feet - 2) else feet
		goal = V(goal.X, y + (if view.Flying then 1.8 else 0), goal.Z)
		if not view.Pos or (view.Pos - goal).Magnitude > 60 then
			view.Pos, view.Look = goal, root.CFrame.LookVector
		end
		local before = view.Pos
		view.Pos = view.Pos:Lerp(goal, math.min(1, dt * (if prey then 8 else 5.5)))
		local delta = view.Pos - before
		local speed = V(delta.X, 0, delta.Z).Magnitude / math.max(dt, 0.001)
		view.Move += (math.min(1, speed / 9) - view.Move) * math.min(1, dt * 8)
		local want = if speed > 1.5 then V(delta.X, 0, delta.Z).Unit else V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if prey then
			want = (prey.CFrame.Position - view.Pos) * V(1, 0, 1)
		end
		if want.Magnitude > 0.05 then
			view.Look = view.Look:Lerp(want.Unit, math.min(1, dt * (if prey then 12 else 7)))
		end
		view.Phase += dt * (2.5 + view.Move * 10)
		local s = math.sin(view.Phase)
		local hop = if view.Flying then math.sin(view.Phase * 0.7) * 0.35 else math.abs(s) * (0.08 + view.Move * 0.75)
		local at = view.Pos + V(0, hop, 0)
		local pitch, yaw, roll = math.cos(view.Phase) * 0.07 * view.Move, 0, s * 0.05

		local lunge = view.Lunge
		if lunge then
			lunge.T += dt
			local k = lunge.T / LUNGE
			if k >= 1 then
				view.Lunge = nil
			elseif prey then
				-- co người lại, bổ nhào vào, bật về
				local push = if k < 0.25 then -0.25 * k / 0.25 elseif k < 0.5 then -0.25 + 1.25 * (k - 0.25) / 0.25 else 1 - (k - 0.5) / 0.5
				local aimAt = prey.CFrame.Position + V(0, prey.Height * 0.35, 0)
				at = at:Lerp(aimAt, math.max(-0.2, push * 0.72)) + V(0, math.sin(math.max(0, push) * math.pi) * 1.4, 0)
				pitch = -push * 0.6
				if k >= 0.5 and not lunge.Hit then
					lunge.Hit = true
					local color = view.Glow or view.Def.A or WHITE
					local dir = (aimAt - view.Pos) * V(1, 0, 1)
					Effects.hit(at, color, false, if dir.Magnitude > 0.1 then dir.Unit else nil)
					if prey.Freeze <= 0 and not prey.Def.Boss then
						prey.Tilt = math.min(1, prey.Tilt + 0.25)
					end
				end
			end
		elseif not prey and (view.Mood or view.Move < 0.15) then
			local up, p, turn, r = mood(group, view, dt)
			at += V(0, up, 0)
			pitch, yaw, roll = pitch + p, turn, roll + r
		end
		local look = V(view.Look.X, 0, view.Look.Z)
		local rig = view.Rig
		rig.Root.CFrame = (if look.Magnitude > 0.05 then CFrame.lookAt(at, at + look) else CF(at)) * A(pitch, yaw, roll)
		local swing = s * 0.6 * view.Move + (if view.Lunge then 0.5 else 0)
		rig:pose("FrontLegL", A(swing, 0, 0))
		rig:pose("FrontLegR", A(-swing, 0, 0))
		rig:pose("BackLegL", A(-swing, 0, 0))
		rig:pose("BackLegR", A(swing, 0, 0))
		local happy = if view.Mood == "spin" or view.Mood == "hop" then 3 else 1
		rig:pose("Tail", A(0, math.sin(view.Phase * 1.4 * happy) * 0.35, 0))
		rig:pose("EarL", A(s * 0.12, 0, 0))
		rig:pose("EarR", A(-s * 0.12, 0, 0))
		rig:pose("Flame", A(0, view.Phase, 0))
		local flap = math.sin(view.Phase * 1.8) * 0.45
		rig:pose("WingL", A(0, 0, -flap))
		rig:pose("WingR", A(0, 0, flap))
		-- bậc cao thì lấp lánh khối nhỏ
		if view.Glow and now > view.Spark then
			view.Spark = now + rnd(0.35, 0.7)
			if Pixels.near(at, 80) then
				Pixels.spawn({
					Pos = at + V(rnd(-1.2, 1.2), rnd(0, 1.8), rnd(-1.2, 1.2)), Vel = V(0, rnd(1, 2), 0), Size = rnd(0.18, 0.34), Life = rnd(0.7, 1.2), Color = view.Glow, Low = true, Hold = 0.5, Grow = 0.2,
				})
			end
		end
	end
end

function PetRenderer.start()
	folder = Instance.new("Folder")
	folder.Name = "PetViews"
	folder.Parent = Workspace
	local function add(player: Player)
		player:GetAttributeChangedSignal("Pets"):Connect(function()
			rebuild(player)
		end)
		rebuild(player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(clear)
	-- chủ ra đòn: cả đàn nổi giận; chủ lên cấp: cả đàn xoay vòng mừng
	Effects.Swung:Connect(function(player)
		local group = groups[player]
		if group then
			group.Angry = os.clock() + 2.5
		end
	end)
	Effects.LeveledUp:Connect(function(player)
		local group = groups[player]
		for _, view in if group then group.Views else {} do
			view.Mood, view.MoodAt = "spin", 0
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local eye, now = Workspace.CurrentCamera.CFrame.Position, os.clock()
		for player, group in groups do
			follow(player, group, dt, eye, now)
		end
	end)
end

-- Số pet đang bổ nhào hoặc vây quái của một người chơi (cho kiểm thử)
function PetRenderer.fighting(player: Player): boolean
	local group = groups[player]
	return group ~= nil and group.Prey ~= nil
end

return PetRenderer
