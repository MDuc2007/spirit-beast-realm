--[[
	Chuyển động nhân vật R15 bằng mã: đòn đánh, tung chiêu, lướt, lộn vòng, đáp đất, thở, áo choàng, cánh.
	Ghi đè Motor6D.Transform ở Stepped (sau khi Animator của Roblox đã tính xong), nên dáng đi mặc định vẫn chạy
	và không bị đụng tới khi không có clip nào. Thiếu khớp (R6, avatar lạ) thì bỏ qua khớp đó.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Shared.Signal)
local Clips = require(script.Parent.MotionClips)

local Motion = {
	Landed = Signal.new(), -- (player, tốc độ rơi)
	Rushed = Signal.new(), -- (player, hướng): người chơi khác vừa lướt
	Flipped = Signal.new(), -- (player): người chơi khác vừa nhảy đôi
}

local A, CF = CFrame.Angles, CFrame.new
local rad, sin = math.rad, math.sin
local localPlayer = Players.LocalPlayer
local FAR, SWAY_RANGE, CLOTH_RANGE = 140, 60, 75

local JOINTS = {
	RightShoulder = "RS", RightElbow = "RE", RightWrist = "RW", LeftShoulder = "LS", LeftElbow = "LE", LeftWrist = "LW",
	RightHip = "RH", RightKnee = "RK", RightAnkle = "RA", LeftHip = "LH", LeftKnee = "LK", LeftAnkle = "LA",
	Waist = "Waist", Neck = "Neck", Root = "Root",
}
-- cộng thêm vào dáng hiện tại thay vì thay hẳn
local ADD = { Root = true, Waist = true, Neck = true }

local states = {} -- [player]

local function smooth(k: number): number
	return k * k * (3 - 2 * k)
end

-- ===== Khớp =====
local function scan(state)
	table.clear(state.Joints)
	local count = 0
	for _, item in state.Character:GetDescendants() do
		if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
			local key = JOINTS[item.Name]
			if key and not state.Joints[key] then
				state.Joints[key] = item
				count += 1
			end
		end
	end
	state.Count = count
end

local function stateOf(player: Player)
	local character = player.Character
	local state = states[player]
	if state and state.Character == character and state.Root.Parent then
		return state
	end
	states[player] = nil
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root then
		return nil
	end
	local fresh: any = {
		Player = player, Character = character, Humanoid = humanoid, Root = root, Joints = {}, Count = 0, Scanned = os.clock(),
		Saved = {}, Written = {}, Arms = nil, Body = nil, Sway = 0, Phase = math.random() * 6, Vy = 0, Air = 0, Rush = 0, Dream = 0, Ride = 0, Cloth = nil, ClothAt = 0, Lean = 0,
	}
	scan(fresh)
	states[player] = fresh
	return fresh
end

-- Nhân vật có đủ khớp để diễn bằng mã không
function Motion.ready(player: Player): boolean
	local state = stateOf(player)
	return state ~= nil and state.Joints.RS ~= nil and state.Joints.Waist ~= nil
end

-- ===== Điều khiển clip =====
function Motion.play(player: Player, name: string, time: number?): boolean
	local def = Clips[name]
	local state = def and stateOf(player)
	if not state or state.Count == 0 then
		return false
	end
	local clip = { Def = def, T = 0, Time = time or def.Time, Freeze = 0 }
	if def.Body then
		state.Body = clip
	else
		state.Arms = clip
	end
	return true
end

-- Khựng lại một nhịp khi đòn trúng đích
function Motion.hold(player: Player, seconds: number)
	local state = states[player]
	if state and state.Arms then
		state.Arms.Freeze = math.max(state.Arms.Freeze, seconds)
	end
end

function Motion.playing(player: Player): string?
	local state = states[player]
	local clip = state and (state.Arms or state.Body)
	return if clip then clip.Def.Name else nil
end

-- ===== Tính tư thế =====
local function sample(track, k: number): (Vector3, Vector3)
	local n = #track
	if k <= track[1].T or n == 1 then
		return track[1].Rot, track[1].Pos
	end
	for i = 2, n do
		local b = track[i]
		if k <= b.T then
			local a = track[i - 1]
			local t = (k - a.T) / math.max(1e-4, b.T - a.T)
			t = if b.Fast then 1 - (1 - t) ^ 3 else smooth(t)
			return a.Rot:Lerp(b.Rot, t), a.Pos:Lerp(b.Pos, t)
		end
	end
	return track[n].Rot, track[n].Pos
end

local function layer(pose, clip, dt: number): boolean
	if clip.Freeze > 0 then
		clip.Freeze -= dt
	else
		clip.T += dt
	end
	local def = clip.Def
	local k = clip.T / clip.Time
	if k >= 1 then
		return false
	end
	local w = math.min(1, k / def.In, (1 - k) / def.Out)
	w = smooth(math.max(0, w))
	for joint, track in def.Tracks do
		local rot, pos = sample(track, k)
		if ADD[joint] then
			local q = if def.Hard and joint == "Root" then 1 else w
			local delta = CF(pos * q) * A(rad(rot.X * q), rad(rot.Y * q), rad(rot.Z * q))
			local cur = pose[joint]
			pose[joint] = { Add = if cur and cur.Add then cur.Add * delta else delta }
		else
			pose[joint] = { To = CF(pos) * A(rad(rot.X), rad(rot.Y), rad(rot.Z)), W = w, Under = pose[joint] }
		end
	end
	return true
end

local function resolve(base: CFrame, item): CFrame
	if item.Under then
		base = resolve(base, item.Under)
	end
	if item.To then
		base = base:Lerp(item.To, item.W)
	end
	if item.Add then
		base *= item.Add
	end
	return base
end

local function write(state, pose)
	for key, motor in state.Joints do
		local item = pose[key]
		if item then
			local now = motor.Transform
			-- Animator không ghi khung này thì giá trị đọc được chính là giá trị ta ghi lần trước
			local base = if state.Written[key] == now then state.Saved[key] else now
			motor.Transform = resolve(base, item)
			state.Saved[key], state.Written[key] = base, motor.Transform
		elseif state.Written[key] then
			if motor.Transform == state.Written[key] then
				motor.Transform = state.Saved[key]
			end
			state.Written[key], state.Saved[key] = nil, nil
		end
	end
end

-- ===== Vải của bộ "Costume": áo choàng, cánh, khăn, tóc, tà áo, nơ, đuôi =====
--[[
	HeroModels gắn mỗi món vào một khối trục có thuộc tính Cloth (tên món) và Rest (vị trí nghỉ so với gốc mảnh).
	Tên có số ở cuối là đoạn nối tiếp: Cape2 treo dưới Cape. Đuôi L / R là bên trái, bên phải.
	Lift: hất ra sau khi chạy. Wave: biên độ đung đưa. Side: nghiêng ngang. Yaw: quẫy trái phải. Speed: nhịp. Max: góc hất lớn nhất (radian).
]]
local CLOTH = {
	Cape = { Lift = 0.8, Wave = 1, Side = 0.05, Speed = 1, Max = 1.3 },
	Scarf = { Lift = 1.25, Wave = 1.6, Side = 0.12, Speed = 1.3, Max = 1.6 },
	Hair = { Lift = 0.6, Wave = 0.8, Side = 0.07, Speed = 0.9, Max = 0.8 },
	Veil = { Lift = 0.5, Wave = 0.7, Side = 0.03, Speed = 0.9, Max = 0.7 },
	Tail = { Lift = 0.8, Wave = 1.1, Side = 0.04, Speed = 1.1, Max = 1.1 },
	Beast = { Lift = 0.25, Wave = 0.6, Side = 0, Yaw = 0.22, Speed = 0.8, Max = 0.5 }, -- đuôi rồng: quẫy sang hai bên
	Front = { Lift = -0.42, Wave = 0.9, Side = 0.04, Speed = 1.2, Max = 0.6 }, -- vạt trước bị đầu gối đẩy ra
	Bow = { Lift = 0.12, Wave = 0.8, Side = 0.1, Speed = 1.2, Max = 0.2 },
}

local function findCloth(state)
	local costume = state.Character:FindFirstChild("Costume")
	if not costume then
		return nil
	end
	local cloth: any = { Costume = costume, Items = {}, Swords = {}, Want = costume:GetAttribute("Cloths") or 0, Count = 0, Lift = 0, Phase = 0 }
	local byName = {}
	for _, piece in costume:GetChildren() do
		for _, hinge in piece:GetChildren() do
			local name = hinge:GetAttribute("Cloth")
			local weld = name and hinge:FindFirstChildOfClass("Weld")
			if not weld then
				continue
			end
			cloth.Count += 1
			local rest = hinge:GetAttribute("Rest")
			local base, number = string.match(name, "^(%a+)(%d*)$")
			if base == "Sword" then
				-- kiếm lơ lửng của Chỉ huy: ba thanh, mỗi thanh một trục
				local parts = {}
				for _, part in piece:GetChildren() do
					if part.Name == name then
						table.insert(parts, part)
					end
				end
				table.insert(cloth.Swords, { Weld = weld, Rest = rest, Parts = parts, Slot = tonumber(number) or 2 })
			else
				local tail = string.sub(base, -1)
				local side = if tail == "L" then -1 elseif tail == "R" then 1 else 0
				local kind = if string.sub(base, 1, 4) == "Wing" then "Wing" elseif base == "Tail" then "Beast" else string.match(base, "^(%u%l+)")
				local item = { Weld = weld, Rest = rest, Kind = kind, Base = base, Side = side, Index = tonumber(number) or 1, Def = CLOTH[kind], Now = rest }
				byName[name] = item
				table.insert(cloth.Items, item)
			end
		end
	end
	-- đoạn sau treo vào đoạn trước: xếp đoạn trước lên đầu để tính xong rồi mới tới đoạn sau
	table.sort(cloth.Items, function(a, b)
		return a.Index < b.Index
	end)
	for _, item in cloth.Items do
		if item.Index > 1 then
			item.Up = byName[item.Base .. (if item.Index > 2 then tostring(item.Index - 1) else "")]
			item.Step = item.Up and item.Up.Rest:Inverse() * item.Rest
		end
	end
	return cloth
end

-- Ba thanh kiếm sau lưng nhấp nhô lệch nhịp; vừa phóng đi thì ẩn, một lúc sau bật trở lại
local function moveSwords(state, cloth, now: number)
	local away = now < (state.SwordsAt or 0)
	if away ~= cloth.Away then
		cloth.Away = away
		for _, item in cloth.Swords do
			for _, part in item.Parts do
				part.Transparency = if away then 1 else 0
			end
		end
	end
	local back = math.clamp((now - (state.SwordsAt or 0)) / 0.25, 0, 1)
	for _, item in cloth.Swords do
		local lift = sin(now * 2.2 + item.Slot * 1.9) * 0.24 - (1 - back) * 0.8
		item.Weld.C0 = CF(0, lift, 0) * item.Rest
	end
end

-- Phóng kiếm lơ lửng đi trong seconds giây. Trả về false khi nhân vật không có kiếm
function Motion.swords(player: Player, seconds: number): boolean
	local state = states[player]
	local cloth = state and state.Cloth
	if not cloth or #cloth.Swords == 0 then
		return false
	end
	state.SwordsAt = os.clock() + seconds
	return true
end

local function moveCloth(state, dt: number, now: number)
	if now > state.ClothAt then
		state.ClothAt = now + 1
		local costume = state.Character:FindFirstChild("Costume")
		if costume and (not state.Cloth or state.Cloth.Costume ~= costume or state.Cloth.Count < (costume:GetAttribute("Cloths") or 0)) then
			state.Cloth = findCloth(state)
		elseif not costume then
			state.Cloth = nil
		end
	end
	local cloth = state.Cloth
	if not cloth or not cloth.Costume.Parent then
		return
	end
	if #cloth.Swords > 0 then
		moveSwords(state, cloth, now)
	end
	if #cloth.Items == 0 then
		return
	end
	local vel = state.Root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local air = math.clamp(-vel.Y / 50, -0.6, 1)
	local lift = math.clamp(speed / 26, 0, 1.4) * 0.85 + math.max(0, air) * 0.9
	cloth.Lift += (lift - cloth.Lift) * math.min(1, dt * 6)
	cloth.Phase += dt * (2 + math.min(speed, 60) * 0.22)
	-- cánh: đập nhẹ khi đứng, mạnh hơn khi ở trên không, gập ra sau khi lướt
	local power = if math.abs(vel.Y) > 8 then 0.55 else 0.16
	local flap = sin(cloth.Phase * (if power > 0.3 then 3 else 1)) * power
	for _, item in cloth.Items do
		local def, turn = item.Def, nil
		if item.Kind == "Wing" then
			local side = item.Side
			turn = A(0, side * (flap - math.min(0.7, cloth.Lift * 0.4)), side * flap * 0.35)
		elseif item.Kind == "Disc" then
			turn = A(0, 0, now * 0.35 % (math.pi * 2)) -- vòng hào quang quay chậm
		elseif def then
			-- đoạn sau trễ nhịp hơn đoạn trước và chỉ gập thêm một phần, nên vải uốn như sóng
			local t = cloth.Phase * def.Speed - (item.Index - 1) * 0.9 + item.Side * 0.5
			local more = if item.Index > 1 then 0.3 / (item.Index - 1) else 1
			local lean = math.clamp(cloth.Lift * def.Lift, -def.Max, def.Max) * more
			local swing = sin(t) * (0.04 + cloth.Lift * 0.09) * def.Wave
			turn = A(-(lean + swing + (if item.Index > 1 then 0 else 0.04 * math.sign(def.Lift))), sin(t) * (def.Yaw or 0), sin(t * 0.6) * def.Side * (1 + cloth.Lift) + item.Side * cloth.Lift * def.Side)
		else
			turn = CF()
		end
		item.Now = (if item.Up then item.Up.Now * item.Step else item.Rest) * turn
		item.Weld.C0 = item.Now
	end
end

-- Ngồi trên lưng thú: hai chân kẹp hai bên, tay cầm cương, nhún theo bước chạy
local function ride(state, pose, now: number, speed: number)
	local w = smooth(state.Ride)
	local bob = sin(now * (3 + math.min(speed, 80) * 0.22) * 2) * math.min(1, speed / 26)
	local function to(joint: string, cf: CFrame)
		pose[joint] = { To = cf, W = w }
	end
	for side = -1, 1, 2 do
		local hip, knee, shoulder, elbow = "RH", "RK", "RS", "RE"
		if side < 0 then
			hip, knee, shoulder, elbow = "LH", "LK", "LS", "LE"
		end
		to(hip, A(rad(58), 0, rad(34 * side)))
		to(knee, A(rad(-62), 0, 0))
		to(shoulder, A(rad(42 + bob * 5), 0, rad(-6 * side)))
		to(elbow, A(rad(34 - bob * 4), 0, 0))
	end
	to("Waist", A(rad(-6 - bob * 3), 0, 0))
end

-- Ngồi thiền lơ lửng (chế độ AFK): bắt chéo chân, tay đặt lên gối, cả người nhấp nhô
local function meditate(state, pose, now: number)
	local w = smooth(state.Dream)
	local s = now * 1.1 + (state.Player.UserId % 7)
	local function to(joint: string, cf: CFrame)
		pose[joint] = { To = cf, W = w }
	end
	for side = -1, 1, 2 do
		local hip, knee, shoulder, elbow, ankle = "RH", "RK", "RS", "RE", "RA"
		if side < 0 then
			hip, knee, shoulder, elbow, ankle = "LH", "LK", "LS", "LE", "LA"
		end
		to(hip, A(rad(84), 0, 0) * A(0, 0, rad(44 * side)) * A(0, rad(-72 * side), 0))
		to(knee, A(rad(-112), 0, 0))
		to(ankle, A(rad(-18), 0, 0))
		to(shoulder, A(rad(30 + sin(s) * 2), 0, rad(13 * side)))
		to(elbow, A(rad(22), 0, 0))
	end
	to("RW", A(rad(10), 0, 0))
	to("LW", A(rad(10), 0, 0))
	pose.Waist = { Add = A(rad(sin(s) * 2 * w), 0, 0) }
	pose.Neck = { Add = A(rad((-12 + sin(s + 0.5) * 3) * w), 0, 0) }
	pose.Root = { Add = CF(0, (0.5 + sin(s) * 0.28) * w, 0) }
end

-- ===== Mỗi khung hình =====
local function update(player: Player, state, dt: number, now: number, dist: number)
	if state.Count < 15 and now - state.Scanned > 1.5 and now - state.Scanned < 60 then
		state.Scanned = now
		scan(state) -- bộ phận tới muộn do streaming
	end
	local vel = state.Root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	-- đáp đất / nhảy đôi / lướt suy ra từ vận tốc để người khác cũng có hiệu ứng
	if state.Vy < -38 and vel.Y > -6 then
		Motion.play(player, "land")
		Motion.Landed:Fire(player, -state.Vy)
	end
	if math.abs(vel.Y) > 2 then
		state.Air += dt
	else
		state.Air = 0
	end
	if player ~= localPlayer then
		if state.Air > 0.18 and state.Vy < 24 and vel.Y > 38 then
			Motion.play(player, "flip")
			Motion.Flipped:Fire(player)
		end
		if speed > 98 and now > state.Rush and not state.Humanoid.Sit then
			state.Rush = now + 0.6
			Motion.play(player, "dash")
			Motion.Rushed:Fire(player, Vector3.new(vel.X, 0, vel.Z).Unit)
		end
	end
	state.Vy = vel.Y

	local pose = {}
	if state.Body and not layer(pose, state.Body, dt) then
		state.Body = nil
	end
	if state.Arms and not layer(pose, state.Arms, dt) then
		state.Arms = nil
	end
	-- đứng yên: thở và đung đưa vũ khí thật nhẹ
	local dreaming = player:GetAttribute("Afk") == true
	state.Dream = math.clamp(state.Dream + (if dreaming then dt else -dt) * 1.6, 0, 1)
	if state.Dream > 0 then
		meditate(state, pose, now)
	end
	state.Ride = math.clamp(state.Ride + (if player:GetAttribute("Mount") then dt else -dt) * 5, 0, 1)
	if state.Ride > 0 then
		ride(state, pose, now, speed)
	end
	local idle = state.Dream == 0 and state.Ride == 0 and not state.Arms and not state.Body and speed < 1 and dist < SWAY_RANGE and state.Humanoid.Health > 0 and not state.Humanoid.Sit
	state.Sway += ((if idle then 1 else 0) - state.Sway) * math.min(1, dt * 4)
	if state.Sway > 0.02 and state.Dream == 0 and state.Ride == 0 and not state.Arms and not state.Body then
		state.Phase += dt
		local s, w = state.Phase, state.Sway
		pose.Waist = { Add = A(rad(sin(s * 1.7) * 1.6 * w), rad(sin(s * 0.8) * 2.4 * w), 0) }
		pose.Neck = { Add = A(rad(sin(s * 1.7 + 0.6) * -1.4 * w), rad(sin(s * 0.5) * 4 * w), 0) }
		pose.RS = { Add = A(rad(sin(s * 1.7 + 0.4) * 3 * w), 0, rad((1 + sin(s * 1.1)) * 1.6 * w)) }
		pose.RW = { Add = A(rad(sin(s * 1.3) * 6 * w), 0, rad(sin(s * 0.9) * 4 * w)) }
		pose.LS = { Add = A(rad(sin(s * 1.7) * 2 * w), 0, rad(-(1 + sin(s * 1.1)) * 1.6 * w)) }
	end
	-- chạy nhanh: đổ người về trước
	state.Lean += ((if state.Ride > 0 then 0 else math.clamp((speed - 20) / 16, 0, 1)) - state.Lean) * math.min(1, dt * 5)
	if state.Lean > 0.03 and not state.Body then
		local lean = A(rad(-9 * state.Lean), 0, 0)
		local cur = pose.Waist
		pose.Waist = { Add = if cur and cur.Add then cur.Add * lean else lean }
	end
	write(state, pose)
	-- vải của người khác cập nhật thưa hơn cho nhẹ máy
	state.ClothDt = (state.ClothDt or 0) + dt
	if dist < CLOTH_RANGE and (player == localPlayer or state.ClothDt > 0.045) then
		moveCloth(state, math.min(0.1, state.ClothDt), now)
		state.ClothDt = 0
	end
end

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye, now = camera.CFrame.Position, os.clock()
	for _, player in Players:GetPlayers() do
		local state = stateOf(player)
		if state then
			local dist = (state.Root.Position - eye).Magnitude
			if dist < FAR or player == localPlayer then
				update(player, state, dt, now, dist)
			end
		end
	end
end

-- Vị trí hai bàn tay (để hạt phép bám theo), thiếu thì lấy trước ngực
function Motion.hand(player: Player, left: boolean?): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return nil
	end
	local hand = character:FindFirstChild(if left then "LeftHand" else "RightHand") :: BasePart?
	return if hand then hand.Position else (root.CFrame * CF(if left then -1.2 else 1.2, 0.4, -1.6)).Position
end

local started = false
function Motion.start()
	if started then
		return
	end
	started = true
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	RunService.Stepped:Connect(function(_, dt)
		step(dt)
	end)
end

return Motion
