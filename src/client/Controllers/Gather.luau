--[[
	Chặt cây, đào đá, hầm mỏ, rương ngẫu nhiên ở máy người chơi. Máy chủ chỉ đặt khối vô hình mang tag "GatherNode", "WildChest";
	ở đây dựng hình khi tới gần (Models/GatherModels), rung khi bị chém, đổ khi có thuộc tính Down, bật nắp khi có Open.
	Dụng cụ cầm tay cũng dựng ở đây, vũ khí tạm giấu trong lúc làm. Câu cá: Controllers/Fishing.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local GatherModels = require(Shared.Models.GatherModels)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Zones = require(Shared.Config.Zones)
local Ambience = require(script.Parent.Ambience)
local Combat = require(script.Parent.Combat)
local Effects = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Sound = require(script.Parent.Sound)

local Gather = {
	Working = nil :: any, -- người chơi trên máy này đang chặt, đào: { Part, Left = 0..1 }
	Cave = nil :: string?, -- đang ở trong hầm của vùng nào
	Changed = Signal.new(), -- Working đổi
	LeveledUp = Signal.new(), -- (nghề, cấp)
	Travel = Signal.new(), -- (mã vùng, vào hay ra): vừa bấm nút cửa hầm
}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local flat = V(1, 0, 1)
local NEAR, FAR = 230, 270 -- dựng khi gần hơn NEAR, xoá khi xa hơn FAR
local rnd = Pixels.rnd
local player = Players.LocalPlayer
local folder: Folder
local controls: any = nil

type Node = { Part: BasePart, Chest: boolean, Model: Model?, Base: CFrame, Shake: number, Dir: Vector3, Broken: boolean, Parts: { BasePart }?, Specs: any?, Halo: Instance? }
local nodes: { [Instance]: Node } = {}
local moving: { [Node]: boolean } = {} -- đang rung
local falling: { any } = {} -- cây đang đổ, rương đang mở: tách khỏi nodes vì khối đánh dấu biến mất trước

-- ===== Dựng hình =====
local function draw(node: Node)
	local part = node.Part
	local model = Instance.new("Model")
	model.Name = part.Name
	local kind = part:GetAttribute("Kind") :: string
	local specs
	if node.Chest then
		specs = GatherModels.chest(kind)
		node.Base = part.CFrame * CF(0, -part.Size.Y / 2, 0)
	else
		local zone, item, seed = part:GetAttribute("Zone") :: string, part:GetAttribute("Item") :: string, part:GetAttribute("Seed") :: number
		specs = if kind == "tree" then GatherModels.tree(zone, seed) else GatherModels.rock(zone, item, seed)
		node.Base = part.CFrame * CF(0, -part.Size.Y / 2 + 0.3, 0)
	end
	node.Specs = specs
	node.Parts = GatherModels.build(model, specs, node.Base)
	model.WorldPivot = node.Base
	model.Parent = folder
	node.Model = model
	local shine, color = false, WHITE
	if node.Chest then
		shine, color = GatherModels.chestGlow(kind)
	else
		local item = Items.ById[part:GetAttribute("Item") :: string]
		shine, color = item.Gem == true, item.Color
	end
	if shine then -- rương quý, mạch đá quý: đèn và hạt lấp lánh gọi từ xa
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 16, 1.6
		light.Parent = (node.Parts :: any)[1]
		local spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = ColorSequence.new(WHITE, color)
		spark.LightEmission, spark.Rate, spark.Lifetime, spark.Speed = 0.8, 7, NumberRange.new(0.8, 1.6), NumberRange.new(1, 4)
		spark.SpreadAngle, spark.Size = Vector2.new(180, 180), NumberSequence.new(0.9, 0)
		spark.Parent = (node.Parts :: any)[1]
	end
end

local function erase(node: Node)
	moving[node] = nil
	if node.Model then
		node.Model:Destroy()
		node.Model, node.Parts = nil, nil
	end
end

-- Dăm gỗ mỏng, vụn đá tròn văng về phía dir
local function chips(at: Vector3, color: Color3, count: number, tree: boolean, dir: Vector3?)
	for _ = 1, Pixels.amount(count) do
		local size = rnd(0.7, 1.3)
		Pixels.spawn({
			CF = CF(at + V(rnd(-0.5, 0.5), rnd(-0.4, 0.4), rnd(-0.5, 0.5))) * A(rnd(0, 3), rnd(0, 3), 0), Vel = (dir or Vector3.zero) * rnd(5, 13) + V(rnd(-7, 7), rnd(5, 15), rnd(-7, 7)), Gravity = 60, Drag = 1,
			Spin = V(rnd(-12, 12), rnd(-12, 12), 0), Size = if tree then V(0.8, 0.16, 0.36) * size else V(0.5, 0.5, 0.5) * size, Shape = if tree then "Block" else "Ball",
			Life = rnd(0.5, 0.9), Colors = { color:Lerp(WHITE, 0.4), color, color }, Matte = true, Hold = 0.75,
		})
	end
end

-- Khói bụi tròn mềm
local function dust(at: Vector3, count: number, size: number, color: Color3)
	for _ = 1, Pixels.amount(count) do
		Pixels.spawn({
			Pos = at + V(rnd(-1.5, 1.5), rnd(0, 1), rnd(-1.5, 1.5)), Vel = V(rnd(-7, 7), rnd(1, 5), rnd(-7, 7)), Drag = 3, Size = size * rnd(0.6, 1.2), Life = rnd(0.5, 0.9),
			Colors = { color }, Alpha = 0.35, Fade = 0.3, Grow = 0.4, Hold = 1, Shape = "Ball", Matte = true,
		})
	end
end

-- Đổ: cây ngã theo hướng Fall, đá vỡ tung
local function collapse(node: Node)
	if node.Broken then
		return
	end
	node.Broken = true
	local part, model = node.Part, node.Model
	if not model then
		return
	end
	node.Model = nil -- từ đây cảnh đổ tự giữ hình
	moving[node] = nil
	local color = Items.ById[part:GetAttribute("Item") :: string].Color
	if part:GetAttribute("Kind") == "tree" then
		local stump = Instance.new("Model")
		GatherModels.build(stump, GatherModels.stump(part:GetAttribute("Item") :: string), node.Base)
		stump.Parent = folder
		table.insert(falling, { Kind = "tree", Model = model, Base = node.Base, Dir = part:GetAttribute("Fall") or V(1, 0, 0), T = 0, Color = color, Stump = stump })
		Sound.play("hit", 0.6)
	else
		model:Destroy()
		local at = node.Base.Position + V(0, 2.4, 0)
		chips(at, color, 14, false)
		dust(at, 8, 3, Color3.fromRGB(196, 190, 200))
		Pixels.sparkle(at, color, 10, 16)
		Sound.play("boom", 1.7)
	end
end

-- Mở rương: nắp bật, ánh sáng và tiền tuôn ra, rồi rương co lại biến mất
local function openChest(node: Node)
	if node.Broken then
		return
	end
	node.Broken = true
	if not node.Model then
		return
	end
	local _, color = GatherModels.chestGlow(node.Part:GetAttribute("Kind") :: string)
	table.insert(falling, { Kind = "chest", Model = node.Model, Base = node.Base, Parts = node.Parts, Specs = node.Specs, T = 0, Color = color })
	node.Model = nil
	Sound.play("reveal", 1.1)
end

local function add(part: Instance)
	if nodes[part] or not part:IsA("BasePart") then
		return
	end
	local node: Node = { Part = part, Chest = part:HasTag("WildChest"), Model = nil, Base = part.CFrame, Shake = 0, Dir = V(1, 0, 0), Broken = false }
	nodes[part] = node
	if node.Chest then
		part:GetAttributeChangedSignal("Open"):Connect(function()
			openChest(node)
		end)
	else
		part:GetAttributeChangedSignal("Down"):Connect(function()
			collapse(node)
		end)
	end
end

local function remove(part: Instance)
	local node = nodes[part]
	if node then
		nodes[part] = nil
		erase(node)
		if Gather.Working and Gather.Working.Part == part then
			Gather.Working = nil
			Gather.Changed:Fire()
		end
	end
end

-- ===== Dụng cụ trên tay =====
local held: { [Player]: any } = {} -- { Model, Key, Until, Hidden = { [khối hoặc hiệu ứng] = giá trị cũ }, Tip }

local function drop(owner: Player)
	local item = held[owner]
	if item then
		held[owner] = nil
		item.Model:Destroy()
		for thing, old in item.Hidden do
			if thing:IsA("BasePart") then
				thing.LocalTransparencyModifier = old
			else
				(thing :: any).Enabled = old
			end
		end
	end
end
Gather.drop = drop

-- Đang cầm dụng cụ của nghề nào
function Gather.holding(owner: Player): string?
	return if held[owner] then held[owner].Job else nil
end

local function hideWeapon(item, character: Model)
	for _, tool in character:GetChildren() do
		if tool:IsA("Tool") then
			for _, thing in tool:GetDescendants() do
				if item.Hidden[thing] ~= nil then
					continue
				elseif thing:IsA("BasePart") then
					item.Hidden[thing] = thing.LocalTransparencyModifier
					thing.LocalTransparencyModifier = 1
				elseif thing:IsA("ParticleEmitter") or thing:IsA("Beam") or thing:IsA("Trail") or thing:IsA("Light") then
					item.Hidden[thing] = (thing :: any).Enabled;
					(thing :: any).Enabled = false
				end
			end
		end
	end
end

-- Cầm dụng cụ trong seconds giây (gọi lại để giữ tiếp). Trả về { Model, Tip } hoặc nil khi nhân vật chưa có tay
function Gather.hold(owner: Player, job: string, tier: number, seconds: number): any
	local character = owner.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if not character or not hand then
		return nil
	end
	local key = job .. tier
	local item = held[owner]
	if item and (item.Key ~= key or item.Hand ~= hand) then
		drop(owner)
		item = nil
	end
	if not item then
		local model = Instance.new("Model")
		model.Name = "GatherTool"
		local grip = CF(0, -hand.Size.Y / 2, 0) * A(-math.pi / 2, 0, 0) -- cùng cách cầm với vũ khí
		for i, part in GatherModels.build(model, GatherModels.tool(job, tier), hand.CFrame * grip) do
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = hand, part
			weld.C0 = hand.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Massless, part.Anchored = true, false
			part.Name = "Tool" .. i
		end
		local tip = Instance.new("Attachment")
		tip.Name = "RodTip"
		tip.CFrame = grip * CF(GatherModels.RodTip)
		tip.Parent = hand
		model.Destroying:Once(function()
			tip:Destroy()
		end)
		model.Parent = character
		item = { Model = model, Job = job, Key = key, Hand = hand, Hidden = {}, Tip = tip, Until = 0 }
		held[owner] = item
	end
	item.Until = os.clock() + seconds
	hideWeapon(item, character)
	return item
end

-- ===== Một nhát =====
local walked = 0 -- giây người chơi đang tự bước đi

local function aimAt(point: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		local to = (point - root.Position) * flat
		if to.Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + to)
		end
	end
end
Gather.aim = aimAt

local function stopWorking()
	if Gather.Working then
		Gather.Working = nil
		Gather.Changed:Fire()
	end
end

local function swing(owner: Player, part: BasePart?, left: number, crit: boolean, time: number, tier: number)
	local node = part and nodes[part]
	if not part or not node then
		return
	end
	local tree = part:GetAttribute("Kind") == "tree"
	local mine = owner == player
	if mine then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		aimAt(part.Position)
		if root and humanoid then -- bước tới sát gốc
			local to = (part.Position - root.Position) * flat
			local gap = if tree then 4 else 5.4
			if to.Magnitude > gap + 1 then
				humanoid:MoveTo(root.Position + to.Unit * (to.Magnitude - gap))
			end
		end
		Gather.Working = { Part = part, Left = left }
		Gather.Changed:Fire()
	end
	Gather.hold(owner, if tree then "wood" else "mine", tier, time + 0.55)
	Motion.play(owner, if tree then "chop" else "mine", math.max(0.6, 0.8 * time / Config.Swing))
	if mine then
		Sound.play("swing", 0.8)
	end
	task.delay(Config.Impact, function()
		local model = node.Model
		if not model or node.Broken then
			return
		end
		local body = Effects.rootOf(owner)
		local from = if body then ((body.Position - part.Position) * flat) else V(0, 0, 1)
		from = if from.Magnitude > 0.1 then from.Unit else V(0, 0, 1)
		local at = node.Base.Position + V(0, if tree then 2.4 else 2.6, 0) + from * (if tree then 1.2 else 2.6)
		local color = Items.ById[part:GetAttribute("Item") :: string].Color
		node.Shake, node.Dir = if crit then 1.6 else 1, -from
		moving[node] = true
		chips(at, color, if crit then 11 else 6, tree, from * 0.9)
		if tree then -- vài chiếc lá rơi khỏi tán
			local leaf = (node.Parts :: any)[6]
			for _ = 1, Pixels.amount(3) do
				Pixels.spawn({ CF = CF(leaf.Position + V(rnd(-3, 3), rnd(-3, 0), rnd(-3, 3))) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-2, 2), -3, rnd(-2, 2)), Gravity = 6, Drag = 1.5, Spin = V(3, 4, 0), Size = V(0.7, 0.1, 0.45), Life = rnd(1, 1.6), Colors = { leaf.Color }, Matte = true, Hold = 0.8 })
			end
		else
			dust(at, 2, 1.6, Color3.fromRGB(190, 184, 196))
		end
		if crit then
			Pixels.sparkle(at, Color3.fromRGB(255, 226, 120), 8, 18)
			if mine then
				Effects.number(at + V(0, 2, 0), "PERFECT!", Color3.fromRGB(255, 206, 84), false)
			end
		end
		if mine then
			Sound.play(if tree then "pop" else "hit", if tree then rnd(0.6, 0.7) else rnd(1.4, 1.6))
			Effects.shake(if crit then 0.35 else 0.15)
		end
	end)
end

-- Phần thưởng: viên tròn bay về người, chữ nổi "+3 Oak Log"
local function gain(position: Vector3, id: string, amount: number, _, _)
	local item = Items.ById[id]
	local from = position + V(0, 1, 0)
	Effects.number(from + V(0, 2.5, 0), `+{amount} {item.Name}`, item.Color:Lerp(WHITE, 0.35), true)
	for i = 1, math.min(6, amount + 1) do
		local side = V(rnd(-5, 5), rnd(3, 6), rnd(-5, 5))
		Pixels.spawn({
			Pos = from, Size = 0.9, Life = 0.75 + i * 0.05, Delay = i * 0.05, Shape = "Ball", Colors = { item.Color:Lerp(WHITE, 0.3), item.Color }, Matte = item.Gather == true, Hold = 0.9, End = 0.4,
			Fn = function(_, k)
				local body = Effects.rootOf(player)
				local goal = if body then body.Position else from
				local out = from + side * math.min(1, k * 2.2)
				return CF(out:Lerp(goal, math.clamp((k - 0.35) / 0.65, 0, 1) ^ 2))
			end,
		})
	end
	task.delay(0.7, Sound.play, "coin", 0.8)
end

-- ===== Mỗi khung hình =====
local function animate(dt: number)
	for node in moving do
		node.Shake = math.max(0, node.Shake - dt * 3.2)
		local model = node.Model
		if not model then
			moving[node] = nil
			continue
		end
		local lean = math.sin(node.Shake * 16) * node.Shake * 0.05
		local axis = V(0, 1, 0):Cross(node.Dir)
		model:PivotTo(CF(node.Base.Position) * CFrame.fromAxisAngle(axis, lean) * node.Base.Rotation)
		if node.Shake <= 0 then
			moving[node] = nil
		end
	end
	for i = #falling, 1, -1 do
		local item = falling[i]
		item.T += dt
		local t, model = item.T, item.Model
		if item.Kind == "tree" then
			local k = math.clamp(t / 1.05, 0, 1)
			if model then
				local angle = k ^ 2.4 * math.rad(88)
				model:PivotTo(CF(item.Base.Position + V(0, 1, 0)) * CFrame.fromAxisAngle(V(0, 1, 0):Cross(item.Dir), angle) * CF(0, -1, 0) * item.Base.Rotation)
				if k >= 1 then
					for s = 3, 13, 5 do
						local at = item.Base.Position + item.Dir * s + V(0, 0.8, 0)
						dust(at, 5, 2.8, Color3.fromRGB(214, 200, 176))
						chips(at + V(0, 1, 0), model:GetChildren()[7].Color, 6, true)
					end
					Sound.play("boom", 1.4)
					model:Destroy()
					item.Model = nil
				end
			elseif t > 7 then
				item.Stump:Destroy()
				table.remove(falling, i)
			end
		else
			-- 0 - 0,4 giây bật nắp, 1,1 giây bắt đầu co lại
			local lid = 1 - (1 - math.clamp(t / 0.4, 0, 1)) ^ 3
			local size = 1 - math.clamp((t - 1.1) / 0.35, 0, 1)
			local base = item.Base * CF(0, math.sin(math.clamp(t / 0.4, 0, 1) * math.pi) * 0.7, 0)
			if not item.Burst and t > 0.16 then
				item.Burst = true
				local at = item.Base.Position + V(0, 3, 0)
				Pixels.flash(at, item.Color, 26, 3, 0.6)
				Pixels.sparkle(at, item.Color, 26, 26)
				for _ = 1, Pixels.amount(16) do
					Pixels.spawn({ Pos = at, Vel = V(rnd(-13, 13), rnd(20, 34), rnd(-13, 13)), Gravity = 70, Size = rnd(0.5, 0.9), Life = rnd(0.7, 1.1), Shape = "Ball", Colors = { Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 200, 64) }, Floor = item.Base.Position.Y + 0.3, Hold = 0.8 })
				end
				Sound.play("coin", 0.9)
			end
			if size <= 0.02 then
				dust(item.Base.Position + V(0, 1.4, 0), 8, 2.6, item.Color:Lerp(WHITE, 0.4))
				model:Destroy()
				table.remove(falling, i)
			else
				local hinge = CF(GatherModels.Hinge) * A(-lid * math.rad(108), 0, 0) * CF(-GatherModels.Hinge)
				for n, part in item.Parts do
					local spec = item.Specs[n]
					local at = if spec.Group == "Lid" then hinge * spec.CF else spec.CF
					part.Size = spec.Size * size
					part.CFrame = base * CF(at.Position * size) * at.Rotation
				end
			end
		end
	end
end

-- Mỗi 0,4 giây: dựng, xoá hình theo khoảng cách; biết mình đang ở trong hầm nào; thu dụng cụ hết hạn
local function survey()
	local eye = Workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for part, node in nodes do
		local dist = ((part :: BasePart).Position - eye).Magnitude
		if not node.Model and not node.Broken and dist < NEAR then
			draw(node)
		elseif node.Model and dist > FAR then
			erase(node)
		end
	end
	for owner, item in held do
		if now > item.Until or not item.Hand.Parent then
			drop(owner)
		end
	end
	local body = Effects.rootOf(player)
	local cave = if body then Config.caveAt(body.Position) else nil
	if cave ~= Gather.Cave then
		Gather.Cave = cave
		if cave then
			if Combat.Auto and Combat.Job ~= "mine" then
				Combat.setAuto(false) -- trong hầm không có quái
			end
			if not Ambience.Scene then
				Ambience.scene("cave")
			end
		elseif Ambience.Scene == "cave" then
			Ambience.scene(nil)
		end
	end
end

function Gather.start()
	folder = Instance.new("Folder")
	folder.Name = "GatherModels"
	folder.Parent = Workspace
	for _, tag in { "GatherNode", "WildChest" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
		for _, part in CollectionService:GetTagged(tag) do
			add(part)
		end
	end
	task.spawn(function()
		pcall(function()
			local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
			controls = (require :: any)(module):GetControls()
		end)
	end)
	Net.on("Gather", function(kind: string, ...)
		if kind == "swing" then
			swing(...)
		elseif kind == "gain" then
			gain(...)
		elseif kind == "stop" then
			stopWorking()
		elseif kind == "level" then
			Gather.LeveledUp:Fire(...)
		end
	end)
	-- bấm nút cửa hầm: che màn hình trong lúc máy chủ đưa sang (UI/Windows/Gather)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who ~= player then
			return
		end
		local action = prompt.ActionText
		if Combat.Auto and (action == "Chop" or action == "Mine" or action == "Enter mine") then
			Combat.setAuto(false) -- không thì AUTO kéo người chơi đi chỗ khác giữa chừng
		end
		if action == "Enter mine" or action == "Leave mine" then
			for _, zone in Zones.List do
				if zone.Name == prompt.ObjectText then
					Gather.Travel:Fire(zone.Id, action == "Enter mine")
				end
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Gather.Working and input.UserInputType == Enum.UserInputType.MouseButton1 then
			stopWorking() -- quay sang đánh thì thôi chặt
			task.spawn(Net.call, "GatherStop")
		end
	end)
	Players.PlayerRemoving:Connect(drop)
	local acc = 1
	RunService.RenderStepped:Connect(function(dt)
		animate(dt)
		acc += dt
		if acc >= 0.4 then
			acc = 0
			survey()
		end
		-- tự bước đi chỗ khác là thôi làm
		if Gather.Working and controls then
			walked = if controls:GetMoveVector().Magnitude > 0.3 then walked + dt else 0
			if walked > 0.25 then
				walked = 0
				stopWorking()
				task.spawn(Net.call, "GatherStop")
			end
		end
	end)
end

return Gather
