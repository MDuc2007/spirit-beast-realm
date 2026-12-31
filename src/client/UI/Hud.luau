-- HUD chính. Trái: 5 nút + tiền tệ. Giữa dưới: cấp, máu, XP và thanh chiêu. Phải: một dòng mục tiêu. Trên: thanh trùm.
-- Điện thoại: 5 nút nằm ngang phía trên, chiêu xếp vòng quanh nút nhảy, chừa trống vùng cần điều khiển.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local SeaMap = require(Shared.SeaMap)
local Social = require(Shared.Config.Social)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Controllers = script.Parent.Parent.Controllers
local Ambience = require(Controllers.Ambience)
local AutoFight = require(Controllers.AutoFight)
local Boat = require(Controllers.Boat)
local Combat = require(Controllers.Combat)
local EnemyRenderer = require(Controllers.EnemyRenderer)
local Fishing = require(Controllers.Fishing)
local Guide = require(Controllers.Guide)
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Bosses = require(script.Parent.Bosses)
local Dots = require(script.Parent.Dots)
local Kit = require(script.Parent.Kit)
local IslandCard = require(script.Parent.IslandCard)
local LevelCard = require(script.Parent.LevelCard)
local Manager = require(script.Parent.Manager)
local Minimap = require(script.Parent.Minimap)
local QuestPanel = require(script.Parent.QuestPanel)
local RankBadge = require(script.Parent.RankBadge)
local Toast = require(script.Parent.Toast)
local WorldEvent = require(script.Parent.WorldEvent)

local Hud = {}
local new, C = Kit.new, Kit.Colors
local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local combatButtons: { any } = {} -- ẩn khi đang đi thuyền
local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local touch = Manager.Touch

-- Khung phủ toàn màn hình có tỉ lệ riêng: mọi vị trí bên trong tính theo đơn vị thiết kế
local function layer()
	local frame = new("Frame", { Name = "Layer", Alpha = 1, Parent = Manager.Hud })
	local scale = Manager.autoScale(frame, 0.5, 1.35, 1.36)
	local function resize()
		frame.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(resize)
	resize()
	return frame
end

-- ===== Tiền tệ + thuốc đang có hiệu lực =====
local function wallet(root)
	local function chip(id: string, x: number, color: Color3)
		local frame = Kit.panel({ Name = id, Position = if touch then UDim2.fromOffset(108 + x * 0.83, 76) else UDim2.fromOffset(12 + x, 8), Size = UDim2.fromOffset(if touch then 112 else 134, 30), Parent = root }) -- điện thoại: chừa góc trái cho bản đồ nhỏ
		local scale = new("UIScale", { Parent = frame })
		Kit.icon({ Id = id, Position = UDim2.fromOffset(-2, -3), Size = UDim2.fromOffset(36, 36), Parent = frame })
		local label = Kit.text({ Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -46, 1, 0), TextSize = 17, TextColor3 = color, TextXAlignment = Right, Parent = frame })
		return { Label = label, Scale = scale }
	end
	local chips = { Coins = chip("coin", 0, Color3.fromRGB(255, 228, 140)), Gems = chip("gem", 142, Color3.fromRGB(170, 232, 255)) }
	local shown = {}
	for key, item in chips do
		shown[key] = State.Data[key]
		item.Label.Text = Format.number(shown[key])
	end
	-- số nhảy dần tới giá trị mới, nảy nhẹ khi được cộng
	local running = false
	State.watch({ "Coins", "Gems" }, function(data)
		for key, item in chips do
			if data[key] > shown[key] + 0.5 then
				Kit.bump(item.Scale, 1.12)
			end
		end
		if running then
			return
		end
		running = true
		task.spawn(function()
			local busy = true
			while busy do
				local dt = RunService.Heartbeat:Wait()
				busy = false
				for key, item in chips do
					local target = State.Data[key]
					if shown[key] ~= target then
						shown[key] += (target - shown[key]) * math.min(1, dt * 9)
						if math.abs(target - shown[key]) < 1 then
							shown[key] = target
						end
						item.Label.Text = Format.number(shown[key])
						busy = true
					end
				end
			end
			running = false
		end)
	end)

	-- hàng nhỏ: thuốc, bạn bè, cuối tuần
	local row = new("Frame", { Name = "Boosts", Position = if touch then UDim2.fromOffset(226, 111) else UDim2.fromOffset(298, 8), Size = UDim2.fromOffset(400, 30), Alpha = 1, Parent = root })
	Kit.list(row, "x", 5)
	local function pill(order: number, make)
		local frame = Kit.panel({ Size = UDim2.fromOffset(78, 30), LayoutOrder = order, Parent = row })
		make(frame)
		return frame, Kit.text({ Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -34, 1, 0), TextSize = 13, Parent = frame })
	end
	local function icon(id: string)
		return function(frame)
			Kit.icon({ Id = id, Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(26, 26), Parent = frame })
		end
	end
	local friendPill, friendText = pill(1, icon("heart"))
	local weekendPill, weekendText = pill(2, icon("gacha"))
	weekendText.Text = "x" .. Social.WeekendMult
	local boosts = {}
	task.spawn(function()
		while true do
			local now = os.time()
			local friends = player:GetAttribute("Friends") or 0
			friendPill.Visible = friends > 0
			friendText.Text = `+{math.floor(math.min(Social.FriendBonusMax, Social.FriendBonus * friends) * 100 + 0.5)}%`
			weekendPill.Visible = Social.isWeekend(now)
			for id, expires in State.Data.Boosts do
				local left = expires - now
				if left > 0 and Items.ById[id] then
					if not boosts[id] then
						local frame, label = pill(3, function(parent)
							Kit.icon({ Id = "item/" .. id, Position = UDim2.fromOffset(2, 1), Size = UDim2.fromOffset(28, 28), Parent = parent })
						end)
						boosts[id] = { Frame = frame, Label = label }
					end
					boosts[id].Label.Text = Format.time(left)
				elseif boosts[id] then
					boosts[id].Frame:Destroy()
					boosts[id] = nil
				end
			end
			task.wait(1)
		end
	end)
end

-- ===== Năm nút chính =====
local MAIN = {
	{ "Heroes", "heroes", "Heroes", C.Orange }, { "Pets", "pets", "Pets", C.Green }, { "Bag", "bag", "Bag", Color3.fromRGB(206, 134, 78) },
	{ "Shop", "shop", "Shop", C.Red }, { "Menu", "menu", "Menu", C.Purple },
}

local function menu(root)
	local size = if touch then 62 else 68
	local list = new("Frame", {
		Name = "Main", AnchorPoint = if touch then Vector2.zero else Vector2.new(0, 0.5), Position = if touch then UDim2.fromOffset(10, 6) else UDim2.new(0, 12, 0.5, -16),
		Size = if touch then UDim2.fromOffset(5 * (size + 6), size) else UDim2.fromOffset(size, 5 * (size + 8)), Alpha = 1, Parent = root,
	})
	Kit.list(list, if touch then "x" else "y", if touch then 6 else 8)
	local tiles = {}
	for i, item in MAIN do
		tiles[item[1]] = Kit.tile({
			Name = item[1], Id = item[2], Text = item[3], Color = item[4], Size = UDim2.fromOffset(size, size), IconSize = if touch then 42 else 48, LayoutOrder = i, Parent = list,
			Callback = function()
				Manager.toggle(item[1])
			end,
		})
	end
	Dots.watch(function(on)
		tiles.Shop.dot(on.Gacha)
		tiles.Menu.dot(on.Events or on.Stats or on.Quests or on.Gifts)
	end)
end

-- ===== Cấp, máu, XP =====
local function profile(root)
	local width = if touch then 300 else 470
	local frame = new("Frame", { Name = "Profile", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, if touch then -30 else 0, 1, if touch then -8 else -90), Size = UDim2.fromOffset(width, 38), Alpha = 1, Parent = root })
	local box = Kit.panel({ Size = UDim2.fromOffset(62, 38), Parent = frame })
	Kit.text({ Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 14), Text = "LEVEL", TextSize = 10, TextColor3 = C.Muted, Parent = box })
	local level = Kit.text({ Display = true, Position = UDim2.fromOffset(1, 14), Size = UDim2.new(1, 0, 0, 22), TextSize = 15, TextColor3 = C.Gold, Parent = box })
	local levelScale = new("UIScale", { Parent = level })
	local hp = Kit.bar({ Position = UDim2.fromOffset(68, 0), Size = UDim2.new(1, -68, 0, 23), A = Color3.fromRGB(52, 200, 96), B = Color3.fromRGB(140, 240, 110), TextSize = 14, Parent = frame })
	local xp = Kit.bar({ Position = UDim2.fromOffset(68, 28), Size = UDim2.new(1, -68, 0, 10), A = Color3.fromRGB(70, 140, 255), B = Color3.fromRGB(110, 226, 255), TextSize = 10, Corner = 4, Parent = frame })
	xp.Label.Visible = not touch
	local element = Kit.element({ Id = "Neutral", Pixels = 24, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(4, 4), Parent = frame })

	-- huy hiệu PvP: chỉ hiện khi đang bật, bấm để tắt
	local pvp = new("TextButton", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 8, 0.5, 0), Size = UDim2.fromOffset(76, 34), Visible = false, Parent = frame })
	local face = Kit.panel({ Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(150, 24, 44), Alpha = 0.15, Parent = pvp })
	Kit.icon({ Id = "pvp", Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(30, 30), Parent = face })
	Kit.text({ Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -38, 1, 0), Text = "PVP", TextSize = 15, Parent = face })
	pvp.Activated:Connect(function()
		Toast.result(Net.call("PvpToggle"))
	end)
	local function readPvp()
		pvp.Visible = player:GetAttribute("Pvp") == true
	end
	player:GetAttributeChangedSignal("Pvp"):Connect(readPvp)
	readPvp()

	local low = false
	task.spawn(function()
		while true do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local ratio = humanoid.Health / math.max(1, humanoid.MaxHealth)
				hp.set(ratio, Format.number(math.max(0, humanoid.Health)) .. " / " .. Format.number(humanoid.MaxHealth))
				if low ~= (ratio < 0.3) then
					low = not low
					hp.tint(if low then Color3.fromRGB(236, 44, 66) else Color3.fromRGB(52, 200, 96), if low then Color3.fromRGB(255, 122, 92) else Color3.fromRGB(140, 240, 110))
				end
			end
			task.wait(0.1)
		end
	end)
	State.watch({ "Xp", "Level", "Hero" }, function(data)
		local need = F.xpForLevel(data.Level)
		if data.Level >= Game.MaxLevel then
			xp.set(1, "MAX LEVEL")
		else
			xp.set(data.Xp / need, `{Format.number(data.Xp)} / {Format.number(need)} XP`)
		end
		if level.Text ~= tostring(data.Level) then
			level.Text = tostring(data.Level)
			Kit.bump(levelScale, 1.5)
		end
		element.set(Heroes.ById[data.Hero].Element)
	end)
end

-- ===== Thanh chiêu =====
-- Góc phải dưới của từng nút khi chơi cảm ứng. Máy tính bảng có nút nhảy to và cao hơn nên cụm nút dạt sang trái, lên trên.
local PHONE = { Skills = { { -238, -14, 62 }, { -234, -82, 62 }, { -170, -112, 62 }, { -92, -128, 74 } }, Attack = { -138, -14 }, Dash = { -10, -128, 74 }, Side = -308 }
local TABLET = { Skills = { { -278, -14, 62 }, { -274, -82, 62 }, { -210, -112, 62 }, { -126, -206, 74 } }, Attack = { -178, -14 }, Dash = { -40, -206, 78 }, Side = -348 }

-- Điện thoại: giữ nút chiêu rồi kéo để ngắm, thả ra thì tung chiêu. Bấm nhanh thì ngắm giúp vào quái; kéo ra rồi kéo về giữa nút là huỷ.
local function dragAim(button, slot: number, size: number)
	local root = button.Root
	local knob = new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.5, size * 0.5), Corner = 1, Color = WHITE, Alpha = 0.35, Stroke = { 2, C.Ink, 0.2 }, Visible = false, ZIndex = 8, Parent = root })
	local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 2.4, size * 2.4), Corner = 1, Color = WHITE, Alpha = 0.88, Stroke = { 2, WHITE, 0.4 }, Visible = false, ZIndex = 7, Parent = root })
	local finger: InputObject? = nil
	local from, pulled = Vector2.zero, false
	local function stop()
		finger, pulled = nil, false
		knob.Visible, ring.Visible = false, false
	end
	root.InputBegan:Connect(function(input)
		if finger or input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if Combat.hold(slot) then
			finger, from, pulled = input, Vector2.new(input.Position.X, input.Position.Y), false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input ~= finger then
			return
		end
		local aiming = Combat.Aiming
		if not aiming or aiming.Slot ~= slot then
			stop()
			return
		end
		local reach = math.max(40, root.AbsoluteSize.X * 1.2)
		local pull = (Vector2.new(input.Position.X, input.Position.Y) - from) / reach
		if pull.Magnitude > 1 then
			pull = pull.Unit
		end
		local out = pull.Magnitude > 0.22
		pulled = pulled or out
		aiming.Drag = if out then pull else nil
		knob.Visible, ring.Visible = pulled, pulled
		knob.Position = UDim2.new(0.5, pull.X * size * 1.2, 0.5, pull.Y * size * 1.2)
		knob.BackgroundColor3 = if out then WHITE else C.Red
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input ~= finger then
			return
		end
		local aiming = Combat.Aiming
		local cancelled = pulled and not (aiming and aiming.Drag)
		stop()
		if cancelled then
			Combat.cancel()
		else
			Combat.release(slot)
		end
	end)
end

local function skillBar(root)
	local view = Workspace.CurrentCamera.ViewportSize
	local spots = if math.min(view.X, view.Y) > 500 then TABLET else PHONE
	local row
	if touch then
		row = root
	else
		row = new("Frame", { Name = "Skills", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(620, 76), Alpha = 1, Parent = root })
		Kit.list(row, "x", 7, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom)
	end
	-- vị trí: trên máy tính theo LayoutOrder, trên điện thoại theo toạ độ góc phải dưới
	local function spot(props, order: number, x: number, y: number)
		props.LayoutOrder, props.Parent = order, row
		if touch then
			props.AnchorPoint, props.Position = Vector2.new(1, 1), UDim2.new(1, x, 1, y)
		end
		return props
	end

	local slots = {}
	for slot = 1, 4 do
		local at = spots.Skills[slot]
		local size = if touch then at[3] elseif slot == 4 then 74 else 64
		local button = Kit.button(spot({
			Name = "Skill" .. slot, Color = C.Purple, Corner = if touch then 1 else 11, Size = UDim2.fromOffset(size, size), Pixel = "nova", PixelSize = size - 18,
			Callback = if touch then nil else function()
				Combat.quick(slot)
			end,
		}, slot + 2, at[1], at[2]))
		if touch then
			dragAim(button, slot, size)
		end
		button.Face.ClipsDescendants = true
		local cover = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Color = C.Ink, Alpha = 0.3, Corner = if touch then 1 else 11, ZIndex = 3, Parent = button.Face })
		local timer = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 25, ZIndex = 5, Parent = button.Face })
		local key = Kit.text({ Position = UDim2.fromOffset(5, 1), Size = UDim2.fromOffset(20, 20), TextSize = 14, TextXAlignment = Left, ZIndex = 5, Visible = not touch, Parent = button.Face })
		slots[slot] = { Button = button, Cover = cover, Timer = timer, Key = key, Rank = RankBadge.new(button.Body, touch) }
		table.insert(combatButtons, button)
	end
	State.watch({ "Hero", "Level", "SkillLv" }, function(data)
		for slot, skill in F.skills(data) do
			local s = slots[slot]
			s.Rank(if data.Level >= skill.Level then skill.Rank else 1)
			local color = skill.Color or Elements.ById[skill.Element or "Neutral"].Color
			local fresh = s.Open == false
			s.Open = data.Level >= skill.Level
			s.Key.Text = if s.Open then skill.Key else ""
			s.Button.set(nil, if s.Open then color:Lerp(C.Ink, 0.5) else C.Base)
			if s.Open then
				s.Button.Pixel.set(skill.Pattern, color:Lerp(WHITE, 0.1))
			else
				s.Button.Pixel.set("lock")
			end
			s.Button.Pixel.Frame.Position = UDim2.new(0.5, 0, 0.5, if s.Open then 1 else -7)
			s.Timer.Text = if s.Open then "" else "\n\nLv." .. skill.Level
			s.Timer.TextSize = if s.Open then 25 else 13
			if fresh and s.Open then
				Kit.bump(s.Button.Scale, 1.5)
			end
		end
	end)

	local attack = Kit.button(spot({ Name = "Attack", Pixel = "attack", PixelSize = if touch then 56 else 48, Color = C.Red, Corner = if touch then 1 else 11, Size = UDim2.fromOffset(if touch then 88 else 64, if touch then 88 else 64), Callback = Combat.attack }, 2, spots.Attack[1], spots.Attack[2]))
	attack.Label.Visible = false
	-- nút đánh hiện đúng vũ khí đang cầm
	State.watch({ "Weapon", "Hero" }, function(data)
		local rig = GearModels.weapon(data.Weapon, nil, Heroes.ById[data.Hero].Style)
		rig.Model:PivotTo(CFrame.Angles(0, 0, math.rad(-42)))
		attack.Pixel.show(rig, 0.92)
	end)

	local small = if touch then 48 else 44
	local potion = Kit.button(spot({ Name = "Potion", Color = Color3.fromRGB(150, 44, 80), Corner = 1, Size = UDim2.fromOffset(small, small), Callback = Combat.potion }, 1, spots.Side, -130))
	Kit.icon({ Id = "item/hppotion", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(34, 34), Parent = potion.Face })
	local count = Kit.text({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 3, 1, 2), Size = UDim2.fromOffset(40, 16), TextXAlignment = Right, TextSize = 13, ZIndex = 4, Parent = potion.Face })
	State.watch({ "Items" }, function(data)
		count.Text = "x" .. (data.Items.hppotion or 0)
	end)
	Combat.PotionResult:Connect(function(ok, message)
		if not ok then
			Toast.show(message, "error")
		else
			Sound.play("coin", 0.7)
			Kit.bump(potion.Scale, 1.3)
		end
	end)

	local auto = Kit.button(spot({
		Name = "Auto", Pixel = "auto", PixelSize = 30, Color = C.Base, Corner = 1, Size = UDim2.fromOffset(small, small),
		Callback = function()
			if Boat.Role == "driver" and Combat.Auto then
				Combat.setAuto(false) -- AUTO đang tự lái sang đảo khác: tắt cả hai
				Boat.sail(nil)
			elseif Boat.Role == "driver" then
				Hud.autopilot()
			else
				Combat.setAuto(not Combat.Auto)
			end
		end,
	}, 8, spots.Side, -14))
	local run = Kit.button(spot({
		Name = "Sprint", Pixel = "sprint", PixelSize = 30, Color = C.Base, Corner = 1, Size = UDim2.fromOffset(small, small),
		Callback = function()
			Combat.setSprint(not Combat.Sprinting)
		end,
	}, 9, spots.Side, -72))
	-- Lướt: nút to ngay trên nút nhảy (điện thoại) hoặc cuối hàng chiêu (máy tính)
	local dashSize = if touch then spots.Dash[3] else 64
	local dash = Kit.button(spot({
		Name = "Dash", Pixel = "dash", PixelSize = dashSize - 26, Color = Color3.fromRGB(20, 128, 172), Corner = if touch then 1 else 11, Size = UDim2.fromOffset(dashSize, dashSize), Callback = Combat.dash,
	}, 7, spots.Dash[1], spots.Dash[2]))
	dash.Face.ClipsDescendants = true
	dash.Pixel.Frame.Position = UDim2.new(0.5, 0, 0.5, -6)
	local dashCover = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Color = C.Ink, Alpha = 0.3, Corner = if touch then 1 else 11, ZIndex = 3, Parent = dash.Face })
	Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if touch then -6 else -1), Size = UDim2.fromOffset(70, 16), Text = "DASH", TextSize = 14, ZIndex = 4, Parent = dash.Face })
	Kit.text({ Position = UDim2.fromOffset(5, 1), Size = UDim2.fromOffset(20, 20), Text = "Q", TextSize = 14, TextXAlignment = Left, ZIndex = 5, Visible = not touch, Parent = dash.Face })
	local dashing = false
	-- người mới: bong bóng nhắc cho tới lần lướt đầu tiên
	if F.topLevel(State.Data) < 10 then
		local tip = Kit.panel({
			Name = "DashTip", AnchorPoint = Vector2.new(if touch then 1 else 0.5, if touch then 0 else 1), Position = if touch then UDim2.new(1, 0, 1, 6) else UDim2.new(0.5, 0, 0, -62), -- điện thoại: nằm dưới nút, phía trên là bảng nhiệm vụ
			Size = UDim2.fromOffset(if touch then 104 else 150, if touch then 26 else 30), Color = C.Cyan, ZIndex = 6, Parent = dash.Root,
		})
		Kit.text({ Size = UDim2.fromScale(1, 1), Text = if touch then "Tap to dash!" else "Press Q to dash!", TextSize = if touch then 14 else 15, ZIndex = 7, Parent = tip })
		Kit.pulse(tip, true)
		local function yield()
			tip.Visible = Boat.Role == nil and not Fishing.Near -- nhường chỗ cho nút rời thuyền, nút câu cá
		end
		Boat.Changed:Connect(yield)
		Fishing.Changed:Connect(yield)
		local used
		used = Combat.DashUsed:Connect(function()
			used:Disconnect()
			tip:Destroy()
		end)
	end
	local autoText = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(60, 14), Text = "AUTO", TextSize = 11, ZIndex = 4, Parent = auto.Face })
	Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(60, 14), Text = "RUN", TextSize = 11, ZIndex = 4, Parent = run.Face })
	-- đang làm gì: "Fighting", "Dodging"... để người chơi biết AUTO không bị đơ
	local doing = Kit.panel({ Name = "Doing", AnchorPoint = if touch then Vector2.new(1, 0.5) else Vector2.new(0.5, 1), Position = if touch then UDim2.new(0, -8, 0.5, -44) else UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(112, 22), Visible = false, Parent = auto.Root })
	local doingText = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 12, Parent = doing })
	task.spawn(function()
		while true do
			doing.Visible = Combat.Auto and (not Boat.Role or AutoFight.Voyage ~= nil) and AutoFight.Doing ~= ""
			doingText.Text = AutoFight.Doing
			task.wait(0.25)
		end
	end)
	table.insert(combatButtons, attack)
	table.insert(combatButtons, dash)
	table.insert(combatButtons, run)
	local function showToggles()
		-- trên thuyền, nút AUTO bật tắt tự lái
		local on = if Boat.Role then Boat.Course ~= nil or Combat.Auto else Combat.Auto
		auto.set(nil, if on then C.Green else C.Base)
		autoText.Text = if on then "ON" else "AUTO"
		auto.Root.Visible = Boat.Role ~= "rider"
		run.set(nil, if Combat.Sprinting then C.Cyan else C.Base)
	end
	Combat.Changed:Connect(showToggles)
	local aboard = false
	Boat.Changed:Connect(function()
		showToggles()
		if aboard ~= (Boat.Role ~= nil) then
			aboard = not aboard
			for _, button in combatButtons do
				button.Root.Visible = not aboard
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dashLeft = Combat.DashCooldown.End - now
		if dashLeft > 0 then
			dashing = true
			dashCover.Size = UDim2.fromScale(1, math.min(1, dashLeft / (Combat.DashCooldown.End - Combat.DashCooldown.Start)))
		elseif dashing then
			dashing = false
			dashCover.Size = UDim2.fromScale(1, 0)
			Kit.bump(dash.Scale, 1.16)
		end
		for slot, s in slots do
			local cd = Combat.Cooldowns[slot]
			if s.Open and (cd or s.Cooling) then
				local left = if cd then cd.End - now else 0
				if left > 0 then
					s.Cooling = true
					s.Cover.Size = UDim2.fromScale(1, left / (cd.End - cd.Start))
					local text = if left >= 1 then tostring(math.ceil(left)) else string.format("%.1f", left)
					if s.Timer.Text ~= text then
						s.Timer.Text = text
					end
				elseif s.Cooling then
					s.Cooling = false
					s.Cover.Size = UDim2.fromScale(1, 0)
					s.Timer.Text = ""
					Kit.bump(s.Button.Scale, 1.16)
				end
			end
		end
	end)
end

-- ===== Thuyền: nút rời thuyền chỉ hiện khi đang ngồi thuyền (lên thuyền ở chỗ thợ đóng thuyền) =====
local function landName(id: string?): string
	local zone = id and Zones.ById[id]
	if zone then
		return zone.Name
	end
	for _, isle in WorldMap.Isles do
		if isle.Id == id then
			return isle.Name
		end
	end
	return "Origin Town"
end

-- Bật tắt tự lái: tới đảo có mục tiêu đang dẫn đường, không có thì chọn trên bản đồ
function Hud.autopilot()
	if Boat.Course then
		Boat.sail(nil)
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local port = Guide.Port
	local berth = port and SeaMap.berth(port)
	if port and berth and root and (berth - Vector2.new(root.Position.X, root.Position.Z)).Magnitude > 90 then
		Boat.sail(port)
		Toast.show("Sailing to " .. landName(port), "success")
	else
		Manager.open("Map")
		Toast.show("Pick an island, then tap Sail here", "info")
	end
end

local function boatButton(root)
	local button = Kit.button({
		Name = "Boat", Text = "Leave boat", Pixel = "boat", PixelSize = 34, Left = true, Color = C.Red, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, if touch then -30 else 0, 1, if touch then -58 else -140),
		Size = UDim2.fromOffset(190, 46), TextSize = 18, Corner = 14, Parent = root, Callback = Boat.press,
	})
	button.Root.Visible = false
	Kit.text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, -1), Size = UDim2.fromOffset(20, 20), Text = "B", TextSize = 14, TextColor3 = C.Gold, ZIndex = 5, Visible = not touch, Parent = button.Face })
	-- dòng nhỏ phía trên nút: đang tự lái tới đâu, còn bao xa
	local note = Kit.panel({ Name = "Course", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(250, 28), Visible = false, Parent = button.Root })
	local noteText = Kit.text({ Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, Parent = note })
	local shown = false
	local function refresh()
		local on = Boat.Role ~= nil
		note.Visible = Boat.Role == "driver"
		if on ~= shown then
			shown = on
			button.Root.Visible = on
			if on then
				Kit.bump(button.Scale, 1.2)
			end
		end
	end
	Boat.Changed:Connect(refresh)
	Boat.Refused:Connect(function(message)
		Toast.show(message, "error")
	end)
	Boat.Arrived:Connect(function(id)
		Toast.show("Arrived at " .. landName(id), "success")
		Sound.play("level", 1.2)
	end)
	task.spawn(function()
		while true do
			if Boat.Role == "driver" then
				noteText.Text = if Boat.Course then `{landName(Boat.Course)}  •  {math.floor(Boat.Left / 10) * 10}m` elseif touch then "Steer with the stick, or tap AUTO" else "WASD to steer, or press AUTO"
			end
			task.wait(0.3)
		end
	end)
	refresh()
end

-- ===== Mục tiêu bên phải: bảng nhiệm vụ (UI/QuestPanel), sự kiện, trùm đang theo dấu =====
local function tracker(root)
	local width = if touch then 250 else 272
	local list = new("Frame", { Name = "Tracker", AnchorPoint = Vector2.new(1, 0), Position = if touch then UDim2.new(1, -10, 0, 6) else UDim2.new(1, -12, 0, Minimap.Bottom + 8), Size = UDim2.fromOffset(width, 260), Alpha = 1, Parent = root })
	Kit.list(list, "y", 6, Enum.HorizontalAlignment.Right)

	-- Một dòng: biểu tượng, chữ, số bên phải, vạch tiến độ mảnh ở đáy
	local function line(order: number, id: string, color: Color3, onTap)
		local button = new("TextButton", { Name = id, Size = UDim2.fromOffset(width, 36), LayoutOrder = order, ClipsDescendants = true, Parent = list })
		local face = Kit.panel({ Size = UDim2.fromScale(1, 1), Parent = button })
		local icon = Kit.icon({ Id = id, Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(30, 30), Parent = face })
		local text = Kit.text({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -96, 0, 34), TextSize = 14, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		local value = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(60, 34), TextSize = 14, TextColor3 = color:Lerp(WHITE, 0.35), TextXAlignment = Right, Parent = face })
		local fill = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 0, 36), Size = UDim2.fromOffset(0, 3), Color = color, Parent = face })
		local item: any = { Root = button, Face = face, Icon = icon, Text = text, Value = value, Color = color }
		function item.progress(ratio: number)
			Kit.tween(fill, 0.25, { Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 0, 3) })
		end
		function item.show(on: boolean)
			if button.Visible ~= on then
				button.Visible = on
				if on then
					face.Position = UDim2.fromScale(1.1, 0)
					Kit.tween(face, 0.35, { Position = UDim2.new() }, Enum.EasingStyle.Back)
				end
			end
		end
		button.Activated:Connect(function()
			Sound.play("click")
			onTap()
		end)
		return item
	end

	-- 1. Phòng chế độ (thay chỗ nhiệm vụ khi đang trong phòng)
	local mode = Kit.panel({ Name = "Mode", Size = UDim2.fromOffset(width, 104), LayoutOrder = 0, Visible = false, Stroke = { 2, C.Purple, 0.2 }, Parent = list })
	local modeTitle = Kit.text({ Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 22), TextSize = 16, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = mode })
	local modeInfo = Kit.text({ Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 34), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Left, TextWrapped = true, Parent = mode })
	local start = Kit.button({ Text = "Start", Color = C.Green, Position = UDim2.fromOffset(10, 64), Size = UDim2.new(0.5, -14, 0, 34), TextSize = 15, Parent = mode, Callback = function()
		Net.call("ModeStart")
	end })
	Kit.button({ Text = "Leave", Color = C.Red, Position = UDim2.new(0.5, 4, 0, 64), Size = UDim2.new(0.5, -14, 0, 34), TextSize = 15, Parent = mode, Callback = function()
		Net.call("ModeLeave")
	end })
	local room, received = nil :: any, 0

	-- 2. Sự kiện
	local event = line(1, "events", C.Red, function()
		Manager.open("Events")
	end)
	event.Root.Visible = false
	WorldEvent.Changed:Connect(function(now, started)
		event.show(now ~= nil and room == nil)
		if now then
			local def = Events.ById[now.Id]
			event.Icon.set(WorldEvent.icon(now.Id))
			event.Text.Text = now.Name .. (if now.Zone then " • " .. Zones.ById[now.Zone].Name else "")
			event.Text.TextColor3 = def.Color:Lerp(WHITE, 0.35)
			event.progress(if now.Goal then (now.Killed or 0) / now.Goal else 0)
			if started then
				Sound.play("level", 0.8) -- thẻ báo ở UI/Alerts
			end
		end
	end)

	-- Trùm hoặc cổng đang theo dấu: bấm để thôi
	local hunt = line(1, "demon", C.Orange, function()
		Guide.track(nil)
	end)
	hunt.Root.Visible = false
	hunt.Text.Size, hunt.Value.Size = UDim2.new(1, -114, 0, 34), UDim2.fromOffset(74, 34)
	Guide.Tracked:Connect(function(track)
		hunt.show(track ~= nil)
		if track then
			hunt.Text.Text = track.Name
			hunt.Text.TextColor3 = (track.Color or track.Zone.Color):Lerp(WHITE, 0.45)
			hunt.Icon.set(track.Icon or "demon")
		end
	end)

	-- 3. Nhiệm vụ và săn thưởng. Điện thoại chỉ đủ chỗ cho một bảng mở
	local quest, bounty
	local function way()
		return "Guide", if Guide.Enabled then C.Green else C.Gray -- xanh: đang chỉ đường
	end
	local text, tint = way()
	quest = QuestPanel.new({
		Name = "Quest", Title = "QUEST", Icon = "quests", Color = C.Gold, Width = width, Order = 2, Parent = list, Tight = touch, Drop = true,
		Action = { Text = text, Color = tint, Callback = function()
			Guide.toggle()
			quest.Action.set(way())
		end },
		Opened = function()
			if touch then
				bounty.open(false)
			end
		end,
	})
	bounty = QuestPanel.new({
		Name = "Bounty", Title = "HUNT", Icon = "bounty", Color = C.Pink, Width = width, Order = 3, Parent = list, Tight = true,
		Action = { Text = "Drop", Color = C.Red, Callback = function()
			Toast.result(Net.call("DropBounty"))
		end },
		Opened = function()
			if touch then
				quest.open(false)
			end
		end,
	})
	if touch then
		bounty.open(false)
	end

	local last
	local function refresh()
		local data = State.Data
		mode.Visible = room ~= nil
		local info = QuestPanel.quest(data)
		-- sang nhiệm vụ mới, hoặc vừa nhận từ NPC: mở bảng ra cho thấy
		local step = `{data.Quest.Index}/{Quests.taken(data)}`
		if last and last ~= step then
			quest.open(true)
		end
		last = step
		quest.fill(if room then nil else info)
		local job = if room then nil else QuestPanel.bounty(data)
		bounty.Shown = job ~= nil
		bounty.fill(job)
		event.show(room == nil and WorldEvent.Current ~= nil)
	end
	State.watch({ "Quest", "Bounty", "Hero" }, refresh)

	Net.on("ModeState", function(state)
		room, received = state, os.clock()
		refresh()
		if state then
			modeTitle.Text = Modes[state.Mode].Icon .. " " .. state.Title;
			(mode:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Modes[state.Mode].Color
			start.Root.Visible = state.State == "lobby" and state.Host == player.UserId
			if state.Banner and state.State == "running" then
				Toast.banner(state.Banner[1], state.Banner[2], state.Banner[3], 2)
			end
			if state.State == "ended" then
				Toast.banner(if not state.Won then "DEFEATED" elseif state.Rank then `RANK {state.Rank}!` else "VICTORY!", state.Title .. (if state.Stage then " • " .. state.Stage else ""), if state.Won then C.Gold else C.Red, 3)
				Sound.play(if state.Won then "level" else "error")
			end
		end
	end)

	task.spawn(function()
		while true do
			if room then
				local passed = os.clock() - received
				if room.State == "lobby" then
					modeInfo.Text = `Players {#room.Players}/{room.Max or Modes.MaxPlayers}  •  starts in {math.ceil(math.max(0, room.StartsIn - passed))}s`
				elseif room.State == "ended" then
					modeInfo.Text = `{room.Stage or ""}\nReturning to town...`
				elseif room.Scores then
					local lines = {}
					for i = 1, math.min(2, #room.Scores) do
						table.insert(lines, `{i}. {room.Scores[i].Name}  {room.Scores[i].Kills}`)
					end
					modeInfo.Text = `⏳ {Format.time(math.max(0, (room.TimeLeft or 0) - passed))}\n{table.concat(lines, "    ")}`
				else
					local lives = if room.Lives then `   ❤️ {room.Lives}` else ""
					modeInfo.Text = (if room.Goal then "Follow the red dot to the next room" else `{room.Stage or ""}  •  {room.Remaining} left`) .. `\n⏳ {Format.time(math.max(0, (room.TimeLeft or 0) - passed))}{lives}`
				end
			end
			if WorldEvent.Current then
				event.Value.Text = Format.time(WorldEvent.left())
			end
			local away = Guide.Distance
			if Guide.Track then
				local gone = Bosses.away(Guide.Track.Id) -- trùm đang vắng: hiện giờ trở lại thay cho quãng đường
				hunt.Value.Text = if gone then "⏳ " .. gone elseif away then `{if Guide.ByBoat then "⛵" else ""}{math.floor(away)}m` else "..."
			end
			local gone = Bosses.quest(State.Data)
			quest.distance(if gone and not room then `⏳ {gone}  ` elseif Guide.Enabled and not Guide.Track and away and away > 22 then `{if Guide.ByBoat then "⛵" else ""}{math.floor(away)}m  ` else "")
			-- máy tính: các bảng nằm dưới bản đồ nhỏ, không đủ chỗ thì cũng viết gọn
			local lines = (if event.Root.Visible then 1 else 0) + (if hunt.Root.Visible then 1 else 0)
			local room = Manager.Hud.AbsoluteSize.Y * width / math.max(1, list.AbsoluteSize.X) - Minimap.Bottom - 16
			local busy = if touch then lines > 0 else room < 460 + lines * 42
			quest.compact(busy)
			bounty.compact(busy)
			if touch then
				bounty.Root.Visible = bounty.Shown and not (event.Root.Visible and hunt.Root.Visible and quest.Open)
			end
			task.wait(0.4)
		end
	end)
end

-- ===== Thanh trùm + treo máy =====
local function top(root)
	local width = if touch then 380 else 460
	local boss = new("Frame", { Name = "Boss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, if touch then 20 else 0, 0, 8), Size = UDim2.fromOffset(width, 54), Alpha = 1, Visible = false, Parent = root })
	Toast.Bar = boss
	local badge = Kit.element({ Id = "Neutral", Pixels = 26, Parent = boss })
	local name = Kit.text({ Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -130, 0, 26), TextSize = 19, TextColor3 = Color3.fromRGB(255, 214, 130), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = boss })
	local relation = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(120, 26), TextSize = 14, TextXAlignment = Right, Parent = boss })
	local bar = Kit.bar({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 22), A = Color3.fromRGB(236, 40, 66), B = Color3.fromRGB(255, 150, 60), Line = 2.5, TextSize = 14, Parent = boss })
	task.spawn(function()
		while true do
			local character = player.Character
			local at = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local view, part = nil, nil
			if at then
				view, part = EnemyRenderer.boss(at.Position)
			end
			if view and part then
				local hp, max = part:GetAttribute("Hp"), part:GetAttribute("MaxHp")
				local element = Elements.ofEnemy(view.Def)
				local k = Elements.multiplier(Heroes.ById[State.Data.Hero].Element, element)
				name.Text = `{view.Def.Name}  Lv.{view.Level}`
				badge.set(element)
				relation.Text = if k > 1 then `▲ +{math.floor((k - 1) * 100 + 0.5)}% DMG` elseif k < 1 then `▼ -{math.floor((1 - k) * 100 + 0.5)}% DMG` else ""
				relation.TextColor3 = if k > 1 then C.Green else C.Red
				bar.set(hp / max, if part:GetAttribute("Shield") then "SHIELDED! Break the crystals" else Format.number(hp) .. " / " .. Format.number(max))
				if not boss.Visible then
					boss.Visible = true
					boss.Position = UDim2.new(0.5, boss.Position.X.Offset, 0, -70)
					Kit.tween(boss, 0.45, { Position = UDim2.new(0.5, boss.Position.X.Offset, 0, 8) }, Enum.EasingStyle.Back)
				end
			else
				boss.Visible = false
			end
			task.wait(0.15)
		end
	end)
end

function Hud.start()
	local root = layer()
	wallet(root)
	menu(root)
	profile(root)
	skillBar(root)
	boatButton(root)
	tracker(root)
	Minimap.start(root)
	top(root)
	Net.on("Notify", Toast.show)
	Net.on("Announce", Toast.announce)
	Net.on("PvpKill", Toast.kill)
	Ambience.ZoneChanged:Connect(function(zone)
		if zone then
			Toast.banner(zone.Name, `{if State.Data.Level < zone.Level then "⚠️ Danger!  " else ""}Level {zone.Level} - {zone.MaxLevel}  •  {Bosses.sky(zone)}`, zone.Color, 3)
		else
			Toast.banner("Origin Town", "Safe zone", C.Gold)
		end
	end)
	local was = State.Data.Level -- cấp trước lần báo này; đổi nhân vật thì tính lại
	State.watch({ "Hero" }, function()
		was = State.Data.Level
	end)
	Net.on("LevelUp", function(who, level)
		if who == player then
			LevelCard.show(if was < level and level - was <= 40 then was else level - 1, level)
			local old = was
			was = level
			-- vừa đủ cấp sang một đảo mới (thẻ lên cấp hiện xong mới báo)
			for _, zone in Zones.List do
				if old < zone.Level and zone.Level <= level then
					task.delay(3, IslandCard.show, zone)
				end
			end
		end
	end)
end

return Hud
