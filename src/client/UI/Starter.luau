-- Màn chọn nhân vật lần đầu vào game: kiếm, cung, phép. Chỉ chọn được một lần nên có bước hỏi lại. Đóng khi server xác nhận.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Net = require(Shared.Net)
local Skills = require(Shared.Config.Skills)
local Styles = require(Shared.Config.Styles)
local Controllers = script.Parent.Parent.Controllers
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Toast = require(script.Parent.Toast)

local Starter = { Open = false }
local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local INK = rgb(20, 18, 46)
local CENTER, TOP = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0)
local Back = Enum.EasingStyle.Back
local WIDE, TALL, GAP = 344, 512, 28
local COLORS = { novice = rgb(255, 92, 72), archer = rgb(52, 200, 92), wizard = rgb(158, 92, 255) }
local BARS = { "Damage", "Range", "Crowd" }

-- Nhân vật đứng trên quầng sáng trắng, ánh sáng mạnh để nổi hẳn khỏi nền
local function portrait(parent, id: string, tint: Color3, y: number, size: number, zoom: number)
	for i, layer in { { 0.98, 0.72 }, { 0.8, 0.45 }, { 0.6, 0.1 } } do
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, y + size * 0.5), Size = UDim2.fromOffset(size * layer[1], size * layer[1]), Corner = 1, Color = tint:Lerp(WHITE, 0.55 + i * 0.12), Alpha = layer[2], Parent = parent })
	end
	new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, y + size * 0.93), Size = UDim2.fromOffset(size * 0.56, size * 0.13), Corner = 1, Color = INK, Alpha = 0.55, Parent = parent })
	local view = Kit.viewport({ AnchorPoint = TOP, Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(size * 1.1, size), Angle = 0.3, Sway = 0.45, ZIndex = 3, Parent = parent })
	view.Frame.Ambient, view.Frame.LightColor = rgb(224, 222, 236), WHITE
	view.show(HeroModels.rig(id, "iron"), zoom)
	return view
end

function Starter.show()
	if Starter.Open or State.Data.Starter ~= "" then
		return
	end
	Starter.Open = true
	local root = new("Frame", { Name = "Starter", Size = UDim2.fromScale(1, 1), Grad = { rgb(126, 220, 255), rgb(38, 104, 236), 90 }, Active = true, ZIndex = 40, Parent = Manager.Top })
	-- tia nắng xoay chậm sau lưng ba thẻ
	local sun = new("Frame", { Name = "Sun", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(10, 10), Alpha = 1, Parent = root })
	for i = 0, 8 do
		new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2600, 130), Rotation = i * 20, Color = WHITE, Alpha = 0.86, Parent = sun })
	end
	local rng, motes = Random.new(5), {}
	for i = 1, 22 do
		local s = rng:NextInteger(6, 16)
		motes[i] = {
			Frame = new("Frame", { Size = UDim2.fromOffset(s, s), Rotation = 45, Color = if i % 3 == 0 then rgb(255, 232, 120) else WHITE, Alpha = rng:NextNumber(0.15, 0.6), Parent = root }),
			X = rng:NextNumber(), Y = rng:NextNumber(), Speed = rng:NextNumber(0.03, 0.09),
		}
	end
	local beat = RunService.RenderStepped:Connect(function(dt)
		sun.Rotation = (sun.Rotation + dt * 5) % 360
		for _, m in motes do
			m.Y = (m.Y - m.Speed * dt) % 1
			m.Frame.Position = UDim2.fromScale(m.X + math.sin(m.Y * 9) * 0.012, m.Y)
		end
	end)

	local stage = new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDE * 3 + GAP * 2, 676), Alpha = 1, ZIndex = 2, Parent = root })
	Manager.autoScale(stage, 0.4, 1.5)
	Kit.text({ Display = true, AnchorPoint = TOP, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1000, 62), Text = "CHOOSE YOUR HERO", TextSize = 42, TextColor3 = rgb(255, 224, 76), Outline = 5, Parent = stage })
	local notice = new("Frame", { Name = "Notice", AnchorPoint = TOP, Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(410, 36), Corner = 12, Color = rgb(255, 64, 84), Stroke = { 3, INK, 0 }, Parent = stage })
	Kit.text({ Size = UDim2.fromScale(1, 1), Text = "You can only choose once!", TextSize = 22, Outline = 2, Parent = notice })
	Kit.pulse(notice, true)

	local ask: any -- hộp hỏi lại đang mở
	local busy = false
	local function close(message: string?)
		Sound.play("level")
		-- chớp trắng rồi lộ ra thế giới
		local flash = new("Frame", { Name = "StarterFlash", Size = UDim2.fromScale(1, 1), Color = WHITE, Alpha = 1, ZIndex = 41, Parent = Manager.Top })
		Kit.tween(flash, 0.25, { BackgroundTransparency = 0 })
		task.delay(0.3, function()
			beat:Disconnect()
			root:Destroy()
			Starter.Open = false
			Kit.tween(flash, 0.6, { BackgroundTransparency = 1 })
			Toast.show(message or "", "success")
			task.wait(0.65)
			flash:Destroy()
		end)
	end

	local function confirm(id: string)
		if ask or busy then
			return
		end
		local hero, tint = Heroes.ById[id], COLORS[id]
		ask = new("TextButton", { Name = "Confirm", Size = UDim2.fromScale(1, 1), Color = INK, Alpha = 0.35, ZIndex = 10, Parent = root })
		local box = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 380), Alpha = 1, Parent = ask })
		Manager.autoScale(box, 0.5, 1.5)
		local card = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Corner = 16, Grad = { tint:Lerp(WHITE, 0.3), tint:Lerp(Color3.new(), 0.1), 90 }, Stroke = { 5, WHITE, 0 }, Parent = box })
		local pop = new("UIScale", { Scale = 0.6, Parent = card })
		Kit.tween(pop, 0.3, { Scale = 1 }, Back)
		local left = new("Frame", { Position = UDim2.fromOffset(10, 40), Size = UDim2.fromOffset(270, 300), Alpha = 1, Parent = card })
		portrait(left, id, tint, 10, 270, 1.02)
		Kit.text({ Display = true, Position = UDim2.fromOffset(286, 34), Size = UDim2.fromOffset(318, 44), Text = hero.Name:upper(), TextSize = 32, Outline = 4, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(286, 80), Size = UDim2.fromOffset(318, 24), Text = hero.Title, TextSize = 19, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(296, 116), Size = UDim2.fromOffset(300, 92), Text = "This is your hero for good.\nYou can't change it later!", TextSize = 20, TextWrapped = true, TextColor3 = rgb(255, 240, 170), Parent = card })
		local yes: any
		yes = Kit.button({ Name = "Yes", Text = "Start!", Color = rgb(62, 208, 92), Position = UDim2.fromOffset(292, 222), Size = UDim2.fromOffset(306, 62), TextSize = 28, Parent = card, Callback = function()
			if busy then
				return
			end
			busy = true
			yes.set("Joining...", C.Gold)
			local ok, message = Net.call("ChooseStarter", id)
			if not ok and State.Data.Starter == "" then
				-- máy chủ từ chối hoặc nghẽn mạng: cho chọn lại
				busy = false
				yes.set("Start!", rgb(62, 208, 92))
				Toast.show(message or "Please try again", "error")
				return
			end
			close(message)
		end })
		Kit.pulse(yes.Root, true)
		Kit.button({ Name = "No", Text = "Go back", Color = C.Gray, Position = UDim2.fromOffset(292, 298), Size = UDim2.fromOffset(306, 48), TextSize = 20, Parent = card, Callback = function()
			if ask and not busy then
				ask:Destroy()
				ask = nil
			end
		end })
	end

	for i, id in Heroes.Starters do
		local hero = Heroes.ById[id]
		local style, element, tint = Styles.ById[hero.Style], Elements.ById[hero.Element], COLORS[id]
		local x = (i - 2) * (WIDE + GAP)
		local holder = new("TextButton", { Name = id, AnchorPoint = TOP, Position = UDim2.new(0.5, x, 0, 210), Size = UDim2.fromOffset(WIDE, TALL), Parent = stage })
		Kit.tween(holder, 0.5, { Position = UDim2.new(0.5, x, 0, 142) }, Back, nil, i * 0.09)
		local card = new("Frame", { Name = "Card", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Corner = 16, Grad = { tint:Lerp(WHITE, 0.42), tint:Lerp(Color3.new(), 0.06), 90 }, Stroke = { 5, WHITE, 0 }, Parent = holder })
		local scale = new("UIScale", { Parent = card })
		portrait(card, id, tint, -22, 236, 1)
		Kit.element({ Id = element.Id, Pixels = 44, Position = UDim2.fromOffset(14, 14), ZIndex = 5, Parent = card })
		Kit.text({ Display = true, Position = UDim2.fromOffset(8, 208), Size = UDim2.new(1, -16, 0, 46), Text = hero.Path:upper(), TextSize = 32, Outline = 4.5, ZIndex = 4, Parent = card })
		-- bảng thông tin nền đậm để chữ và thanh dễ đọc
		local info = new("Frame", { Name = "Info", Position = UDim2.fromOffset(14, 256), Size = UDim2.new(1, -28, 0, 178), Corner = 10, Color = INK, Alpha = 0.22, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 40), Text = style.Desc, TextSize = 15, TextWrapped = true, Parent = info })
		for row, label in BARS do
			local y = 46 + (row - 1) * 23
			Kit.text({ Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(80, 20), Text = label, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = info })
			for cell = 1, 5 do
				local on = cell <= hero.Bars[row]
				new("Frame", { Position = UDim2.fromOffset(96 + (cell - 1) * 41, y + 3), Size = UDim2.fromOffset(37, 14), Corner = 4, Color = if on then rgb(255, 214, 64) else rgb(74, 72, 116), Parent = info })
			end
		end
		for slot, skill in Skills.forHero(id) do
			local color = skill.Color or element.Color
			local box = new("Frame", { AnchorPoint = TOP, Position = UDim2.new(0.5, (slot - 2.5) * 74, 0, 119), Size = UDim2.fromOffset(52, 52), Corner = 8, Color = color:Lerp(INK, 0.55), Stroke = { 2.5, WHITE, 0 }, Parent = info })
			Kit.icon({ Id = skill.Pattern, Tint = color:Lerp(WHITE, 0.1), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), Parent = box })
		end
		Kit.button({ Name = "Choose", Text = "Choose", Color = rgb(255, 184, 40), Position = UDim2.new(0, 14, 1, -68), Size = UDim2.new(1, -28, 0, 56), TextSize = 26, Parent = card, Callback = function()
			confirm(id)
		end })
		holder.MouseEnter:Connect(function()
			holder.ZIndex = 5
			Kit.tween(scale, 0.18, { Scale = 1.05 }, Back)
		end)
		holder.MouseLeave:Connect(function()
			holder.ZIndex = 1
			Kit.tween(scale, 0.18, { Scale = 1 })
		end)
		holder.Activated:Connect(function()
			Sound.play("click")
			confirm(id)
		end)
	end
end

return Starter
