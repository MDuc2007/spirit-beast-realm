--[[
	Điều khiển: đánh, kỹ năng, lướt, chạy nhanh, nhảy đôi, tự động đánh.
	Ngắm chiêu: máy tính giữ phím rồi thả, chiêu bay về phía con trỏ; điện thoại giữ nút rồi kéo để chọn hướng (và độ xa), kéo về giữa nút để huỷ.
	Bấm nhanh trên điện thoại thì ngắm giúp vào quái gần nhất (cách AUTO đánh nằm ở Controllers/AutoFight). Không bao giờ tự ngắm vào người chơi khác.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Aim = require(Shared.Aim)
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Styles = require(Shared.Config.Styles)
local Weapons = require(Shared.Config.Weapons)
local Effects = require(script.Parent.Effects)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Motion = require(script.Parent.Motion)
local Reticle = require(script.Parent.Reticle)
local SkillFx = require(script.Parent.SkillFx)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)

local Combat = {
	Auto = false,
	Job = nil :: string?, -- AUTO đang khai thác gì
	flip = nil :: any, -- nhảy lần hai khi đang ở trên không
	Locked = false, -- đang xem trùm ra mắt (BossScene): không đánh, không lướt
	Sprinting = false,
	Cooldowns = {}, -- [slot] = { Start, End }
	Changed = Signal.new(),
	Struck = Signal.new(), -- vừa đánh thường hoặc tung chiêu
	SkillUsed = Signal.new(), -- (slot, có giữ để ngắm không)
	Aiming = nil :: any, -- đang giữ nút chiêu: { Slot, Skill, Drag = Vector2? (điện thoại, -1..1), At = lúc bắt đầu }
	PotionResult = Signal.new(), -- (ok, thông báo)
	-- Lướt (phím Q hoặc Combat.dash())
	DashReady = true,
	DashCooldown = { Start = 0, End = 0 },
	DashUsed = Signal.new(), -- (giây hồi)
}
local DASH_COOLDOWN, DASH_STUDS, DASH_TIME = 1.6, 22, 0.2
local player = Players.LocalPlayer
local nextSwing, combo, lastSwing = 0, 0, 0
local holding = false
local controls: any = nil -- bộ điều khiển mặc định của Roblox, để biết người chơi có đang tự di chuyển không
local flat = Vector3.new(1, 0, 1)

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- đang treo máy ở khu AFK thì không đánh, không lướt
	if humanoid and root and humanoid.Health > 0 and not Combat.Locked and not player:GetAttribute("Afk") then
		return humanoid, root
	end
	return nil, nil
end

-- Kiểu đánh của nhân vật đang dùng và tầm đánh thường (khớp công thức ở server)
local function fighting(): (any, any, number)
	local hero = Heroes.ById[State.Data.Hero] or Heroes.List[1]
	local style = Styles.ById[hero.Style] or Styles.List[1]
	local weapon = Weapons.ById[State.Data.Weapon] or Weapons.List[1]
	return style, weapon, if style.Kind == "shot" then style.Range else weapon.Range * style.Reach
end

-- Đích gần nhất: quái, và người chơi đang bật PvP khi mình cũng bật. Chỉ dùng để dừng bước lướt, không dùng để ngắm
local function closest(position: Vector3, range: number, look: Vector3?): (Vector3?, number)
	local view, dist = EnemyRenderer.nearest(position, range, look)
	local best = if view then view.CFrame.Position else nil
	if player:GetAttribute("Pvp") then
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("Pvp") then
				local root = Effects.rootOf(other)
				local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 then
					local to = root.Position - position
					if to.Magnitude < dist and (not look or (to * flat).Magnitude < 1 or (to * flat).Unit:Dot(look) >= 0.5) then
						best, dist = root.Position, to.Magnitude
					end
				end
			end
		end
	end
	return best, dist
end

-- ===== Ngắm =====
local function facing(root: BasePart): Vector3
	local look = root.CFrame.LookVector * flat
	return if look.Magnitude > 0.05 then look.Unit else Vector3.new(0, 0, -1)
end

-- Có con trỏ chuột để ngắm không (điện thoại và tay cầm thì không)
local function mouseAim(): boolean
	return UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Gamepad1
end

--[[
	Điểm ngắm dưới con trỏ chuột. Trỏ thẳng vào quái (hoặc người đang đấu) thì lấy đúng chỗ nó đứng, còn lại lấy điểm trên mặt phẳng ngang chân mình.
	Không lấy vật đầu tiên tia chuột chạm phải: cây, nhà, vách đá nằm giữa máy quay và nhân vật làm chiêu bay ngược hướng.
]]
local FAR_AIM = 500
function Combat.pointer(root: BasePart): Vector3
	local mouse, camera = UserInputService:GetMouseLocation(), Workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local from, way = ray.Origin, ray.Direction.Unit
	local best: Vector3?, low = nil, 220
	local function touch(at: Vector3, radius: number)
		local along = (at - from):Dot(way)
		if ((at - root.Position) * flat).Magnitude < 3 then
			return -- đứng chồng lên mình thì không có hướng để lấy
		end
		if along > 0 and along < low and (from + way * along - at).Magnitude < radius then
			best, low = at, along
		end
	end
	for _, view in EnemyRenderer.List do
		if not view.Dying then
			touch(view.CFrame.Position, view.Radius + 0.8)
		end
	end
	if player:GetAttribute("Pvp") then
		for _, other in Players:GetPlayers() do
			local body = if other ~= player and other:GetAttribute("Pvp") then Effects.rootOf(other) else nil
			if body then
				touch(body.Position, 2.6)
			end
		end
	end
	if best then
		return best
	end
	local drop = root.Position.Y - 2.8 - from.Y
	if way.Y * drop > 0 and math.abs(way.Y) > 0.01 then
		local at = from + way * (drop / way.Y)
		if ((at - root.Position) * flat).Magnitude < FAR_AIM then
			return at
		end
	end
	-- trỏ lên trời: theo hướng ngang của tia
	local ahead = way * flat
	return root.Position + (if ahead.Magnitude > 0.05 then ahead.Unit else facing(root)) * FAR_AIM
end

-- Từ người chơi tới điểm ngắm: hướng phẳng, khoảng cách phẳng
local function toward(root: BasePart, goal: Vector3): (Vector3, number)
	local d = (goal - root.Position) * flat
	if d.Magnitude < 0.5 then
		return facing(root), 0
	end
	return d.Unit, d.Magnitude
end

-- Ngắm giúp: con quái gần nhất trong tầm, không có thì thẳng mặt
local function assist(root: BasePart, range: number, reach: number): Vector3
	local view = EnemyRenderer.nearest(root.Position, range)
	return if view then view.CFrame.Position else root.Position + facing(root) * reach
end

-- Điểm ngắm của chiêu đang giữ
local function goalOf(root: BasePart, skill, drag: Vector2?): Vector3
	local reach = Aim.of(skill).Reach
	if drag and drag.Magnitude > 0 then
		local camera = Workspace.CurrentCamera.CFrame
		local right, ahead = camera.RightVector * flat, camera.LookVector * flat
		if ahead.Magnitude < 0.05 then
			ahead = camera.UpVector * flat
		end
		local dir = right.Unit * drag.X - ahead.Unit * drag.Y
		return root.Position + dir.Unit * reach * math.min(1, drag.Magnitude)
	elseif mouseAim() then
		return Combat.pointer(root)
	end
	return assist(root, math.max(18, reach), reach * 0.6)
end

local function face(root: BasePart, dir: Vector3)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
end

-- Người chơi tự đánh, tự ngắm: giữ mặt quay về hướng ngắm một lúc, để chân vẫn chạy mà người không bị xoay lại theo hướng chạy
local held: any = nil -- { Root, Humanoid, Dir, Until }
local function letGo()
	if held then
		held.Humanoid.AutoRotate = true
		held = nil
	end
end
local function hold(root: BasePart, humanoid: Humanoid, dir: Vector3, time: number)
	if held and held.Root ~= root then
		letGo()
	end
	humanoid.AutoRotate = false
	held = { Root = root, Humanoid = humanoid, Dir = dir, Until = math.max(os.clock() + time, if held then held.Until else 0) }
	face(root, dir)
end
local function keep()
	if not held then
		return
	elseif os.clock() > held.Until or not held.Root.Parent or held.Humanoid.Health <= 0 then
		letGo()
	elseif held.Dir:Dot(facing(held.Root)) < 0.9995 then
		face(held.Root, held.Dir)
	end
end

-- ===== Lướt đi một quãng =====
local LIFT = 8 -- vận tốc đi lên tối đa trong lúc lướt: đủ leo dốc, không bị hất lên trời khi quệt vào vật
local function calm(y: number, rise: boolean?): number
	return if rise then y else math.min(y, LIFT)
end
local sliding: any = nil
local function stopSlide()
	local slide = sliding
	sliding = nil
	if slide then
		slide.Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
		slide.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
		slide.Conn:Disconnect()
		slide.Force:Destroy()
		if slide.Own then
			slide.Own:Destroy()
		end
		local root = slide.Root
		if root.Parent then
			-- giữ lại đà bằng tốc độ chạy để không bị trượt dài
			local speed = slide.Humanoid.WalkSpeed
			root.AssemblyLinearVelocity = slide.Dir * math.min(speed, slide.Speed) + Vector3.new(0, calm(root.AssemblyLinearVelocity.Y, slide.Rise), 0)
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

-- Quãng trống phía trước: hai tia ở hông và ngực, bỏ qua dốc thoai thoải và nhân vật
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local function clearance(root: BasePart, dir: Vector3, studs: number): number
	local ignore: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local free = studs
	-- năm tia: ngang gối, hông, ngực và hai vai, để cạnh vật và bậc thấp không lọt qua
	local side = Vector3.new(-dir.Z, 0, dir.X) * 1.1
	for _, from in { Vector3.new(0, -1.7, 0), Vector3.new(0, -0.4, 0), Vector3.new(0, 1.3, 0), side, -side } do
		local hit = Workspace:Raycast(root.Position + from, dir * (studs + 1.8), rayParams)
		if hit and hit.Normal.Y < 0.6 then
			free = math.min(free, hit.Distance - 1.8)
		end
	end
	return free
end

--[[
	Đẩy nhân vật đi studs stud theo dir trong time giây. Chỉ khoá vận tốc ngang nên vẫn bám dốc và rơi bình thường.
	rise: vận tốc nhảy lên ban đầu (chiêu nhảy giáng).
]]
local function glide(dir: Vector3, studs: number, time: number, rise: number?): boolean
	local humanoid, root = parts()
	if not humanoid or not root or root.Anchored then
		return false
	end
	stopSlide()
	local speed = studs / time
	local open = if rise then studs else clearance(root, dir, studs)
	if rise then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		root.AssemblyLinearVelocity = dir * speed + Vector3.new(0, rise, 0)
	end
	if open < 0.5 then
		return false
	end
	local own: Attachment? = nil
	local mount = root:FindFirstChild("RootAttachment") or root:FindFirstChild("RootRigAttachment")
	if not mount then
		local fresh = Instance.new("Attachment")
		fresh.Parent = root
		own, mount = fresh, fresh
	end
	local force = Instance.new("LinearVelocity")
	force.Name = "Glide"
	force.Attachment0 = mount :: Attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	force.PrimaryTangentAxis = Vector3.xAxis
	force.SecondaryTangentAxis = Vector3.zAxis
	force.PlaneVelocity = Vector2.new(dir.X, dir.Z) * speed
	force.ForceLimitsEnabled = false
	force.Parent = root
	local ends = os.clock() + open / speed
	-- trong lúc lướt không cho ngã nhào, xong thì trả lại
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	sliding = { Root = root, Humanoid = humanoid, Dir = dir, Speed = speed, Force = force, Own = own, Rise = rise ~= nil }
	sliding.Conn = RunService.Heartbeat:Connect(function(dt)
		-- gặp tường giữa chừng (góc cua, dốc đứng) hoặc chết thì dừng ngay
		if os.clock() >= ends or not root.Parent or humanoid.Health <= 0 or clearance(root, dir, speed * dt + 0.5) < 0.2 then
			stopSlide()
			return
		end
		local v = root.AssemblyLinearVelocity
		if not rise and v.Y > LIFT then
			root.AssemblyLinearVelocity = Vector3.new(v.X, LIFT, v.Z)
		end
		root.AssemblyAngularVelocity = Vector3.zero
	end)
	return true
end

-- Lướt né theo hướng đang di chuyển (đứng yên thì theo hướng mặt)
function Combat.dash(): boolean
	local humanoid, root = parts()
	local now = os.clock()
	if not humanoid or not root or now < Combat.DashCooldown.End or player:GetAttribute("Mount") or root.Anchored then
		return false
	end
	local move = humanoid.MoveDirection * flat
	local look = root.CFrame.LookVector * flat
	local dir = if move.Magnitude > 0.1 then move.Unit elseif look.Magnitude > 0.05 then look.Unit else Vector3.new(0, 0, -1)
	Combat.DashCooldown = { Start = now, End = now + DASH_COOLDOWN }
	Combat.DashReady = false
	face(root, dir)
	glide(dir, DASH_STUDS, DASH_TIME)
	Motion.play(player, "dash")
	Effects.rush(player, dir, DASH_TIME)
	Effects.push(9)
	Sound.play("open", 0.8)
	Combat.DashUsed:Fire(DASH_COOLDOWN)
	return true
end

-- goal: điểm nhắm (AUTO). Không có thì theo chuột, hoặc ngắm giúp vào quái khi không có chuột
function Combat.attack(goal: Vector3?)
	local now = os.clock()
	local humanoid, root = parts()
	if now < nextSwing or not humanoid or not root or not State.Data then
		return
	end
	local style, weapon, range = fighting()
	local interval = 1 / (weapon.Speed * style.Speed)
	nextSwing = now + interval
	combo = if now - lastSwing < 1.2 then combo % #style.Combo + 1 else 1
	lastSwing = now
	local near = if style.Kind == "shot" then range else range + 5
	local dir
	if goal then
		dir = toward(root, goal)
	elseif mouseAim() then
		dir = toward(root, Combat.pointer(root))
	else
		dir = toward(root, assist(root, near, near))
	end
	local ahead, dist: number? = closest(root.Position, near, dir)
	if not ahead then
		dist = nil
	end
	if goal then
		face(root, dir)
	else
		hold(root, humanoid, dir, math.min(interval, 0.45))
	end
	Net.send("Attack", dir)
	Combat.Struck:Fire()
	Effects.swing(player, combo, style.Id, interval)
	-- áp sát mục tiêu theo từng kiểu đánh; đòn kết lướt xa hơn
	if style.Lunge > 0 and not sliding then
		local last = combo == #style.Combo
		local want = style.Lunge * (if last then 1.4 else 1)
		local studs = if dist then math.min(want, dist - 2.5) else want * 0.4
		if studs > 0.8 then
			glide(dir, studs, math.clamp(interval * 0.35, 0.09, 0.2))
			if last and style.Id == "samurai" then
				Effects.rush(player, dir, 0.16)
			end
		end
	end
end

-- Chiêu ở ô này đã mở và hồi xong chưa
local function ready(slot: number): any
	local humanoid, root = parts()
	local data = State.Data
	if not humanoid or not root or not data then
		return nil
	end
	local skill: any = F.skills(data)[slot]
	local cd = Combat.Cooldowns[slot]
	if not skill or data.Level < skill.Level or (cd and os.clock() < cd.End) then
		return nil
	end
	return skill
end

-- auto: AUTO gọi. goal: điểm nhắm trong thế giới; không có thì theo chuột, hoặc ngắm giúp vào quái khi không có chuột
function Combat.skill(slot: number, goal: Vector3?, long: boolean?, auto: boolean?): boolean
	local skill = ready(slot)
	local humanoid, root = parts()
	if not skill or not root then
		return false
	end
	local dir, distance = toward(root, goal or goalOf(root, skill))
	distance = Aim.distance(skill, distance)
	if humanoid and not auto then
		hold(root, humanoid, dir, 0.5)
	else
		face(root, dir)
	end
	local now = os.clock()
	Combat.Cooldowns[slot] = { Start = now, End = now + F.cooldown(skill.Cooldown, F.bonuses(State.Data)) }
	Net.send("UseSkill", slot, dir, distance)
	Combat.Struck:Fire()
	SkillFx.pose(player, skill)
	if skill.Pattern == "dash" then
		glide(dir, skill.Range, math.clamp(skill.Range / 110, 0.18, 0.34))
	elseif skill.Pattern == "leap" then
		glide(dir, math.max(1, distance), SkillFx.LeapTime, Workspace.Gravity * SkillFx.LeapTime / 2)
	end
	Combat.SkillUsed:Fire(slot, long == true)
	return true
end

-- Bấm nhanh trên nút (không giữ phím, không kéo): ngắm giúp vào quái gần nhất
function Combat.quick(slot: number): boolean
	local skill = ready(slot)
	local _, root = parts()
	if not skill or not root then
		return false
	end
	local reach = Aim.of(skill).Reach
	return Combat.skill(slot, assist(root, math.max(18, reach), reach * 0.6))
end

-- Giữ để ngắm, thả để tung chiêu
function Combat.hold(slot: number): boolean
	local skill = ready(slot)
	if not skill then
		return false
	end
	Combat.Aiming = { Slot = slot, Skill = skill, At = os.clock() }
	return true
end

function Combat.cancel()
	Combat.Aiming = nil
	Reticle.hide()
end

function Combat.release(slot: number): boolean
	local aiming = Combat.Aiming
	if not aiming or aiming.Slot ~= slot then
		return false
	end
	Combat.cancel()
	local _, root = parts()
	if not root then
		return false
	end
	return Combat.skill(slot, goalOf(root, aiming.Skill, aiming.Drag), os.clock() - aiming.At > 0.25)
end

local function drawAim()
	local aiming = Combat.Aiming
	if not aiming then
		return
	end
	local _, root = parts()
	if not root or not ready(aiming.Slot) then
		Combat.cancel()
		return
	end
	local skill = aiming.Skill
	-- điện thoại: chưa kéo ra khỏi nút thì chưa hiện vạch
	if not aiming.Drag and not mouseAim() then
		Reticle.hide()
		return
	end
	local dir, distance = toward(root, goalOf(root, skill, aiming.Drag))
	local color = skill.Color or Elements.ById[skill.Element or "Neutral"].Color
	if Aim.of(skill).Kind ~= "self" then
		hold(root, root.Parent:FindFirstChildOfClass("Humanoid"), dir, 0.12) -- đang giữ nút: người quay theo con trỏ
	end
	Reticle.show(skill, color, root.Position - Vector3.new(0, 2.8, 0), dir, Aim.distance(skill, distance))
end

function Combat.setSprint(on: boolean)
	Combat.Sprinting = on
	Net.send("Sprint", on)
	Combat.Changed:Fire()
end

-- job: việc AUTO làm thay cho đánh quái ("wood", "mine", "fish"), nil = đánh quái
function Combat.setAuto(on: boolean, job: string?)
	Combat.Auto, Combat.Job = on, if on then job else nil
	Combat.Changed:Fire()
end

-- Cho Controllers/AutoFight
function Combat.parts(): (Humanoid?, BasePart?)
	return parts()
end
function Combat.fighting(): (any, any, number)
	return fighting()
end
Combat.ready = ready
-- Người chơi có đang tự di chuyển không
function Combat.steering(): boolean
	return controls ~= nil and controls:GetMoveVector().Magnitude > 0.1
end

local KEYS = { [Enum.KeyCode.Z] = 1, [Enum.KeyCode.X] = 2, [Enum.KeyCode.C] = 3, [Enum.KeyCode.V] = 4 }

function Combat.start()
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = true
		elseif KEYS[input.KeyCode] then
			Combat.hold(KEYS[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			Combat.dash()
		elseif input.KeyCode == Enum.KeyCode.LeftShift then
			Combat.setSprint(true)
		elseif input.KeyCode == Enum.KeyCode.T then
			Combat.setAuto(not Combat.Auto)
		elseif input.KeyCode == Enum.KeyCode.H then
			Combat.potion()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = false
		elseif KEYS[input.KeyCode] then
			Combat.release(KEYS[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.LeftShift then
			Combat.setSprint(false)
		end
	end)
	ContextActionService:BindAction("PadAttack", function(_, inputState)
		holding = inputState == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonR2)

	task.spawn(function()
		pcall(function()
			local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
			controls = (require :: any)(module):GetControls()
		end)
	end)

	-- Nhảy đôi
	local jumps = 0
	local function onCharacter(character: Model)
		stopSlide()
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		jumps = 0
		humanoid.StateChanged:Connect(function(_, state)
			if state == Enum.HumanoidStateType.Landed then
				jumps = 0
			end
		end)
		if Combat.Sprinting then
			task.delay(0.5, Net.send, "Sprint", true)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	function Combat.flip()
		local humanoid = parts()
		if humanoid and humanoid:GetState() == Enum.HumanoidStateType.Freefall and jumps < 1 then
			jumps += 1
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			Motion.play(player, "flip")
			local root = humanoid.RootPart
			if root then
				local feet = root.Position - Vector3.new(0, 3, 0)
				Effects.dust(feet, 0.9, Color3.fromRGB(210, 240, 255))
				Effects.puff(feet)
			end
			Sound.play("open", 1.3)
		end
	end
	UserInputService.JumpRequest:Connect(Combat.flip)

	-- Bị hệ Gió đẩy lùi khi đấu với người khác: máy của người trúng tự dời nhân vật
	Effects.listen("Status", function(target: any, kind: string, duration: number, push: Vector3?)
		if target == player and kind == "push" and typeof(push) == "Vector3" then
			local away = push * flat
			if away.Magnitude > 0.5 then
				glide(away.Unit, away.Magnitude, math.clamp(duration or 0.25, 0.15, 0.35))
				Motion.play(player, "hurt")
			end
		end
	end)

	RunService.RenderStepped:Connect(drawAim)
	UserInputService.WindowFocusReleased:Connect(Combat.cancel)
	RunService.Heartbeat:Connect(function(dt)
		keep()
		if holding then
			Combat.attack()
		end
		if not Combat.DashReady and os.clock() >= Combat.DashCooldown.End then
			Combat.DashReady = true
			Combat.Changed:Fire()
		end
		local camera = Workspace.CurrentCamera
		local humanoid = parts()
		local fast = Combat.Sprinting and humanoid and not player:GetAttribute("Mount") and humanoid.MoveDirection.Magnitude > 0.1
		camera.FieldOfView += ((if fast then 80 else 70) - camera.FieldOfView) * math.min(1, dt * 6)
	end)
end

function Combat.potion()
	task.spawn(function()
		local ok, message = Net.call("UseItem", "hppotion")
		Combat.PotionResult:Fire(ok, message)
	end)
end

return Combat
