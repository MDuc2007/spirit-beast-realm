--[[
	Câu cá ở máy người chơi: tìm chỗ nước để ném, dây và phao, cá cắn, vạch chạy khi kéo. Đúng sai do FishService quyết.
	Nút bấm và thanh kéo cá vẽ ở UI/Fishing; phím F hoặc nút đó đều gọi Fishing.press().
	Phải cầm cần rồi mới câu: nút chỉ hiện khi đứng sát mép nước, lần bấm đầu là lấy cần ra, bấm nữa mới ném.
	Rời mép nước, ra đòn, bật AUTO thì tự cất cần.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local GatherModels = require(Shared.Models.GatherModels)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local Signal = require(Shared.Signal)
local Combat = require(script.Parent.Combat)
local Effects = require(script.Parent.Effects)
local Gather = require(script.Parent.Gather)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Rooms = require(script.Parent.Rooms)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)

local Fishing = {
	Near = false, -- đang đứng sát mép nước
	Equipped = false, -- đang cầm cần
	State = "idle", -- "idle" | "wait" | "bite" | "pull"
	Stage = nil :: any, -- lượt kéo hiện tại máy chủ gửi về: { Center, Width, Period, Left, Total, Misses, Rarity, Began }
	Changed = Signal.new(),
	Result = Signal.new(), -- (bảng kết quả của máy chủ: State = "caught" | "escaped" | "scared")
	Pulled = Signal.new(), -- (trúng hay trượt)
}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local FOAM = { WHITE, Color3.fromRGB(190, 232, 255) }
local rnd = Pixels.rnd
local player = Players.LocalPlayer
local folder: Folder
local lines: { [Player]: any } = {} -- { At, Tier, T, Bobber = { khối }, End, Beam, Stage, Pose }
local busy, castAt, spot = false, 0, nil :: Vector3?

local function set(state: string, stage: any?)
	Fishing.State, Fishing.Stage = state, stage
	Fishing.Changed:Fire()
end

-- ===== Dây và phao =====
local function splash(at: Vector3, power: number)
	for _ = 1, Pixels.amount(5 + power * 6) do
		Pixels.spawn({ Pos = at, Vel = V(rnd(-5, 5), rnd(9, 15), rnd(-5, 5)) * (0.6 + power * 0.4), Gravity = 50, Size = rnd(0.25, 0.5), Life = rnd(0.4, 0.7), Shape = "Ball", Colors = FOAM, Hold = 0.6 })
	end
	for i = 0, 1 do
		Pixels.spawn({
			CF = CF(at) * A(0, 0, math.pi / 2), Size = V(0.12, 5 + power * 2, 5 + power * 2), Life = 0.7, Delay = i * 0.16, Shape = "Cylinder", Colors = FOAM, Alpha = 0.55, Fade = 0.2, Grow = 1, Hold = 1,
		})
	end
end

local function reelIn(owner: Player)
	local line = lines[owner]
	if line then
		lines[owner] = nil
		line.Model:Destroy()
		Gather.drop(owner)
	end
end

local function cast(owner: Player, at: Vector3, tier: number)
	reelIn(owner)
	local tool = Gather.hold(owner, "fish", tier, 3)
	if not tool then
		return
	end
	local model = Instance.new("Model")
	model.Name = "FishingLine"
	local specs = GatherModels.bobber()
	local parts = GatherModels.build(model, specs, CF(tool.Hand.Position))
	local tail = Instance.new("Attachment")
	tail.Position = V(0, 0.3, 0)
	tail.Parent = parts[1]
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = tool.Tip, tail
	beam.Width0, beam.Width1 = 0.09, 0.09
	beam.Color = ColorSequence.new(WHITE)
	beam.LightInfluence, beam.FaceCamera, beam.Segments = 0.4, true, 12
	beam.Transparency = NumberSequence.new(0.25)
	beam.Parent = model
	model.Parent = folder
	lines[owner] = { At = at, Tier = tier, T = 0, Model = model, Parts = parts, Specs = specs, Beam = beam, Tool = tool, Stage = "cast", Pose = 0.7, Dip = 0 }
	Motion.play(owner, "cast")
	if owner == player then
		Gather.aim(at)
		Sound.play("open", 1.2)
	end
end

local function step(dt: number)
	for owner, line in lines do
		line.T += dt
		line.Pose -= dt
		local tip: Attachment = line.Tool.Tip
		if not tip.Parent or not tip.Parent.Parent or (tip.WorldPosition - line.At).Magnitude > 70 then -- đi xa mà không nghe báo thu cần
			reelIn(owner)
			continue
		end
		Gather.hold(owner, "fish", line.Tier, 3)
		if line.Pose <= 0 then
			line.Pose = 1.5
			Motion.play(owner, "fish")
		end
		local pos: Vector3
		if line.Stage == "cast" then
			-- phao bay vòng cung từ đầu cần
			local k = math.clamp((line.T - 0.42) / 0.55, 0, 1)
			pos = tip.WorldPosition:Lerp(line.At, k) + V(0, math.sin(k * math.pi) * 6, 0)
			if k >= 1 then
				line.Stage = "wait"
				splash(line.At, 0.4)
				if owner == player then
					Sound.play("pop", 0.7)
				end
			end
		else
			local bob = math.sin(line.T * 2.4) * 0.14
			if line.Stage == "bite" then
				bob = -0.7 + math.sin(line.T * 22) * 0.35
			elseif line.Stage == "hook" then
				bob = -0.5 + math.sin(line.T * 14) * 0.25
				line.Dip += dt
				if line.Dip > 0.35 then
					line.Dip = 0
					splash(line.At + V(rnd(-1.5, 1.5), 0, rnd(-1.5, 1.5)), 0.2)
				end
				pos = line.At + V(math.sin(line.T * 3.1) * 1.8, bob, math.cos(line.T * 2.3) * 1.8)
			end
			pos = pos or line.At + V(0, bob, 0)
		end
		for i, part in line.Parts do
			part.CFrame = CF(pos) * line.Specs[i].CF
		end
		local far = (tip.WorldPosition - pos).Magnitude
		local slack = if line.Stage == "hook" or line.Stage == "bite" then 0 else far * 0.16
		line.Beam.CurveSize0, line.Beam.CurveSize1 = slack, -slack
	end
end

-- Cá nhảy khỏi mặt nước bay về tay
local function leap(owner: Player, id: string)
	local line, body = lines[owner], Effects.rootOf(owner)
	local item = Items.ById[id]
	if not line or not body then
		return
	end
	local from, def = line.At, Config.FishById[id]
	splash(from, 1)
	local long = 1.6 + Rarities[item.Rarity].Rank * 0.3
	for i, piece in { { V(long, long * 0.55, long * 0.34), V(0, 0, 0), def.A }, { V(long * 0.45, long * 0.5, 0.2), V(-long * 0.62, 0, 0), def.B } } do
		Pixels.spawn({
			Pos = from, Size = piece[1], Life = 0.85, Colors = { piece[3] }, Matte = true, Hold = 0.95, End = 0.5, Shape = "Block",
			Fn = function(_, k)
				local to = body.Position + V(0, 1.5, 0)
				local at = from:Lerp(to, k) + V(0, math.sin(k * math.pi) * 8, 0)
				return CF(at) * A(0, k * 5, math.sin(k * 20) * 0.5) * CF(piece[2])
			end,
		})
		_ = i
	end
	if Rarities[item.Rarity].Rank >= 4 then
		task.delay(0.8, function()
			Pixels.sparkle(body.Position + V(0, 2, 0), Rarities[item.Rarity].Color, 24, 22)
			Pixels.flash(body.Position, Rarities[item.Rarity].Color, 24, 3, 0.6)
		end)
	end
end

-- ===== Bấm nút =====
local BANK = { 5, 9, 13 } -- cách mép nước tối đa chừng này stud thì coi là đứng cạnh nước
local function beside(root: BasePart): boolean
	for i = 0, 11 do
		local x, z = math.cos(i / 12 * math.pi * 2), math.sin(i / 12 * math.pi * 2)
		for _, r in BANK do
			local kind, top = Config.water(root.Position.X + x * r, root.Position.Z + z * r)
			if kind and top and math.abs(root.Position.Y - top) < 18 then
				return true
			end
		end
	end
	return false
end

-- Lấy cần ra hoặc cất đi
function Fishing.equip(on: boolean)
	if Fishing.Equipped == on then
		return
	end
	Fishing.Equipped = on
	if on then
		if Combat.Auto and Combat.Job ~= "fish" then
			Combat.setAuto(false)
		end
		Gather.hold(player, "fish", State.Data.Tools.fish, 3)
		Sound.play("open", 1.3)
	else
		Fishing.cancel()
		if not lines[player] and Gather.holding(player) == "fish" then
			Gather.drop(player)
		end
	end
	Fishing.Changed:Fire()
end

-- Chỗ ném: ưu tiên trước mặt, rồi mới tới các hướng khác
local function seek(root: BasePart): Vector3?
	local look = root.CFrame.LookVector
	local base = math.atan2(look.Z, look.X)
	for _, turn in { 0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8, 2.6, -2.6, math.pi } do
		local a = base + turn
		for _, r in { 18, 22, 14, 10, 26, 30 } do
			local x, z = root.Position.X + math.cos(a) * r, root.Position.Z + math.sin(a) * r
			local kind, top = Config.water(x, z)
			if kind and top and math.abs(root.Position.Y - top) < 34 then
				return V(x, top, z)
			end
		end
	end
	return nil
end

-- Trả lời của máy chủ cho một lần kéo
local function answer(ok: boolean, info: any)
	if not ok or type(info) ~= "table" then
		set("idle")
	elseif info.State == "pull" then
		info.Began = os.clock()
		set("pull", info)
	else
		set("idle")
		Fishing.Result:Fire(info)
	end
end

function Fishing.press()
	local now = os.clock()
	if busy then
		return
	elseif Fishing.State == "idle" then
		if not Fishing.Near or not spot then
			return
		elseif not Fishing.Equipped then
			Fishing.equip(true)
			return
		end
		busy, castAt = true, now
		task.spawn(function()
			local ok, message = Net.call("FishCast", spot.X, spot.Z)
			busy = false
			if ok then
				if Combat.Auto and Combat.Job ~= "fish" then
					Combat.setAuto(false)
				end
				if Fishing.State == "idle" then
					set("wait")
				end
			elseif message then
				Fishing.Result:Fire({ State = "refused", Text = message })
			end
		end)
	elseif Fishing.State == "wait" and now - castAt < 1 then
		return -- lỡ tay bấm đúp
	else
		busy = true
		local before = Fishing.Stage
		local t = if before then now - before.Began else 0
		if before then
			before.Stopped = t -- vạch đứng lại chờ máy chủ
			Motion.play(player, "reel")
		end
		task.spawn(function()
			local ok, info = Net.call("FishPull", t)
			busy = false
			if before and ok and type(info) == "table" then
				local hit = info.State == "caught" or info.State == "pull" and info.Left < before.Left
				Fishing.Pulled:Fire(hit)
				Sound.play(if hit then "pop" else "error", if hit then 1.3 else 1)
				task.wait(0.22) -- cho kịp nhìn thấy vạch dừng ở đâu
			end
			answer(ok, info)
		end)
	end
end

function Fishing.cancel()
	if Fishing.State ~= "idle" then
		set("idle")
		task.spawn(Net.call, "FishStop")
	end
end

function Fishing.start()
	folder = Instance.new("Folder")
	folder.Name = "FishingLines"
	folder.Parent = Workspace
	Net.on("Fish", function(kind: string, owner: Player, ...)
		local line = lines[owner]
		if kind == "cast" then
			cast(owner, ...)
			return
		elseif kind == "bite" and line then
			line.Stage = "bite"
			splash(line.At, 0.8)
		elseif kind == "hook" and line then
			line.Stage = "hook"
			Motion.play(owner, "reel")
		elseif kind == "catch" then
			leap(owner, ...)
			Motion.play(owner, "reel")
			reelIn(owner)
		elseif kind == "stop" then
			reelIn(owner)
		end
		if owner == player then
			if kind == "bite" and Fishing.State == "wait" then
				set("bite")
				Sound.play("level", 1.7)
				Effects.shake(0.25)
			elseif kind == "stop" and not busy and Fishing.State ~= "idle" then
				local was = Fishing.State
				set("idle")
				if was ~= "wait" then
					Fishing.Result:Fire({ State = "escaped" })
				end
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F then
			Fishing.press()
		end
	end)
	Players.PlayerRemoving:Connect(reelIn)
	Combat.Changed:Connect(function()
		if Combat.Auto and Combat.Job ~= "fish" then
			Fishing.equip(false)
		end
	end)
	Combat.Struck:Connect(function()
		Fishing.equip(false)
	end)
	local dry = 0 -- đã rời mép nước bao nhiêu nhịp
	local acc = 1
	RunService.RenderStepped:Connect(function(dt)
		step(dt)
		acc += dt
		if acc >= 0.35 then
			acc = 0
			local body = Effects.rootOf(player)
			local humanoid = body and (body.Parent :: Instance):FindFirstChildOfClass("Humanoid")
			local able = body ~= nil and humanoid ~= nil and humanoid.Health > 0 and body.Position.Y < 280 and not Rooms.Inside and not player:GetAttribute("Mount") and not player:GetAttribute("Afk")
			local near = able and beside(body :: BasePart)
			spot = if near then seek(body :: BasePart) else nil
			near = spot ~= nil
			if near ~= Fishing.Near then
				Fishing.Near = near
				Fishing.Changed:Fire()
			end
			dry = if near then 0 else dry + 1
			if Fishing.Equipped then
				local tool = Gather.holding(player)
				if dry > 5 or not able or tool and tool ~= "fish" then -- lấy rìu, cuốc ra thì cất cần
					Fishing.equip(false)
				else
					Gather.hold(player, "fish", State.Data.Tools.fish, 3)
				end
			end
			if Fishing.State ~= "idle" and not lines[player] and not busy and os.clock() - castAt > 3 then
				set("idle")
			end
		end
	end)
end

return Fishing
