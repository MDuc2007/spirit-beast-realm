-- Màn mở trứng / triệu hồi: vật phẩm rung lắc và đổi màu leo dần theo độ hiếm, nổ hạt, màn ra mắt cho món hiếm (Entrance, tướng hiếm nhất có phim riêng), rồi lật từng thẻ.
-- Chạm khi đang rung thì mở luôn. Chết, hồi sinh, lỗi giữa chừng: màn tự đóng và dọn sạch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local PetModels = require(Shared.Models.PetModels)
local Rarities = require(Shared.Config.Rarities)
local Sound = require(script.Parent.Parent.Controllers.Sound)
local State = require(script.Parent.Parent.Controllers.State)
local Styles = require(Shared.Config.Styles)
local Burst = require(script.Parent.Burst)
local Entrance = require(script.Parent.Entrance)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local Reveal = { Busy = false }
local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Back = Enum.EasingStyle.Back
local CENTER = Vector2.new(0.5, 0.5)

-- Tên, dòng phụ, hàm dựng model
local function describe(result): (string, string, () -> any)
	local rarity = Rarities[result.Rarity].Name
	if result.Kind == "pet" then
		return F.petName({ Id = result.Id, Tier = result.Tier or 0 }), rarity, function()
			return PetModels.rig(result.Id, result.Tier)
		end
	elseif result.Kind == "hero" then
		local hero = Heroes.ById[result.Id]
		return hero.Name, `{Elements.ById[hero.Element].Name} • {Styles.ById[hero.Style].Name}`, function()
			return HeroModels.rig(result.Id)
		end
	end
	if result.Kind == "weapon" then
		local style = Heroes.ById[State.Data.Hero].Style
		return F.weaponName(result.Id, style), rarity, function()
			local rig = GearModels.weapon(result.Id, nil, style)
			rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
			return rig
		end
	end
	return F.gearName(result), rarity, function()
		return GearModels.gear(result.Set, result.Slot)
	end
end

local function note(result): string
	if result.New then
		return "NEW!"
	elseif result.Star then
		return "⭐ Now " .. result.Star .. " stars"
	elseif result.Gems then
		return "+" .. result.Gems .. " 💎"
	end
	return ""
end

-- Ai được diễn màn ra mắt: nhân vật từ Epic, pet và trang bị từ Legendary. Nhiều nhất ba món hiếm nhất mỗi lượt.
local function stars(results)
	local list, seen = {}, {}
	for _, result in results do
		local rank = Rarities[result.Rarity].Rank
		if result.Kind == "hero" and seen[result.Id] then
			continue -- quay trúng hai lần cùng một tướng: diễn một lần
		end
		if result.Kind ~= "weapon" and rank >= 5 or rank == 4 and result.Kind == "hero" then
			seen[result.Id or ""] = true
			table.insert(list, result)
		end
	end
	table.sort(list, function(x, y)
		return Rarities[x.Rarity].Rank < Rarities[y.Rarity].Rank -- món hiếm nhất ra sau cùng
	end)
	while #list > 3 do
		table.remove(list, 1)
	end
	return list
end

local function introduce(root, results, stopped: () -> boolean)
	for _, result in stars(results) do
		if stopped() then
			return
		end
		local name, sub, rig = describe(result)
		local rarity = Rarities[result.Rarity]
		local hero = if result.Kind == "hero" then Heroes.ById[result.Id] else nil
		local skipped = Entrance.play(root, {
			Name = name, Title = if hero then `{hero.Title}  •  {Styles.ById[hero.Style].Name}` elseif sub == rarity.Name then "" else sub,
			Rank = rarity.Rank, Rarity = rarity.Name, Color = rarity.Color, Element = if hero then hero.Element else nil, Rig = rig, Note = note(result),
			Id = if hero then hero.Id else nil, Short = #results > 1, Stopped = stopped,
		})
		if skipped then
			return
		end
	end
end

-- keep(kết nối): Reveal.play tự ngắt khi màn đóng. stopped(): phải dừng ngay
local function perform(root, results, opener, keep: (RBXScriptConnection) -> (), stopped: () -> boolean)
	local best = results[1]
	for _, r in results do
		if Rarities[r.Rarity].Rank > Rarities[best.Rarity].Rank then
			best = r
		end
	end
	local glow, rank = Rarities[best.Rarity].Color, Rarities[best.Rarity].Rank
	Kit.tween(root, 0.2, { BackgroundTransparency = 0.1 })
	local stage = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1180, 640), Alpha = 1, Parent = root })
	Manager.autoScale(stage, 0.4)

	-- hai lớp tia sáng xoay ngược chiều
	local rays = {}
	for layer = 1, 2 do
		local hub = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(10, 10), Alpha = 1, Parent = stage })
		new("UIScale", { Scale = 0.35, Parent = hub })
		for i = 0, 5 do
			new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if layer == 1 then 74 else 30, 1500), Rotation = i * 30, Color = if layer == 1 then glow else glow:Lerp(WHITE, 0.5), Alpha = if layer == 1 then 0.84 else 0.88, Parent = hub })
		end
		rays[layer] = hub
	end
	local burst: any = nil
	keep(RunService.RenderStepped:Connect(function(dt)
		rays[1].Rotation += dt * 16
		rays[2].Rotation -= dt * 26
		if burst then
			burst(dt)
		end
	end))
	local tapped = false
	keep(UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
			tapped = true
		end
	end))

	-- 1. Vật mở: rơi xuống, rung mạnh dần, bẹp phồng, sáng rực
	-- màu leo từ Rare lên tới độ hiếm thật: mỗi lần lên bậc là một cú sốc
	local steps = {}
	for _, id in Rarities.Order do
		local r = Rarities[id]
		if r.Rank == rank or r.Rank < rank and r.Rank >= 3 then
			table.insert(steps, r)
		end
	end
	local star: any = nil
	local holder = new("Frame", { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.46, -420), Size = UDim2.fromOffset(360, 360), Alpha = 1, Parent = stage })
	local halo = new("Frame", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(120, 120), Corner = 1, Color = steps[1].Color, Alpha = 0.6, Parent = holder })
	local shock = new("UIScale", { Parent = holder })
	if opener then
		Kit.viewport({ Parent = holder }).show(opener())
	else
		star = Kit.icon({ Id = "gacha", Tint = steps[1].Color, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(280, 280), Parent = holder })
	end
	Kit.tween(holder, 0.45, { Position = UDim2.fromScale(0.5, 0.46) }, Enum.EasingStyle.Bounce)
	task.wait(0.5)
	local function paint(color: Color3)
		halo.BackgroundColor3 = color
		if star then
			star.set("gacha", color)
		end
		for layer, hub in rays do
			for _, ray in hub:GetChildren() do
				if ray:IsA("Frame") then
					ray.BackgroundColor3 = if layer == 1 then color else color:Lerp(WHITE, 0.5)
				end
			end
		end
	end
	paint(steps[1].Color)
	local each = 5
	local shakes = math.max(7, each * #steps)
	local level = 1
	for i = 1, shakes do
		if tapped or stopped() then
			break
		end
		local k = i / shakes
		if level < #steps and i > level * each then
			level += 1
			local color = steps[level].Color
			paint(color)
			Burst.ring(stage, UDim2.fromScale(0.5, 0.46), 520 + level * 110, color, 0.5, 12)
			Burst.run(Burst.confetti(stage, { color, WHITE }, 14, UDim2.fromScale(0.5, 0.46), 0.6))
			Sound.play("reveal", 0.8 + level * 0.15)
			Kit.bump(shock, 1.25)
			task.wait(0.22)
		end
		Kit.tween(holder, 0.06, { Rotation = (if i % 2 == 0 then 1 else -1) * (5 + 15 * k), Size = if i % 2 == 0 then UDim2.fromOffset(360 + 34 * k, 360 - 34 * k) else UDim2.fromOffset(360 - 24 * k, 360 + 34 * k) })
		Kit.tween(halo, 0.06, { Size = UDim2.fromOffset(120 + 300 * k, 120 + 300 * k), BackgroundTransparency = 0.6 - 0.25 * k })
		Sound.play("pop", 0.75 + k * 0.7)
		task.wait(0.14 - 0.06 * k)
	end
	if stopped() then
		return
	end
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), Color = glow:Lerp(WHITE, 0.7), ZIndex = 20, Parent = root })
	Kit.tween(flash, 0.55, { BackgroundTransparency = 1 })
	for _, hub in rays do
		Kit.tween(hub:FindFirstChildOfClass("UIScale"), 0.5, { Scale = 1 }, Back)
	end
	holder:Destroy()
	burst = Burst.confetti(stage, { glow, glow:Lerp(WHITE, 0.5), C.Gold, WHITE }, if rank >= 5 then 70 else 36)
	Sound.play("reveal")

	introduce(root, results, stopped)

	-- 2. Thẻ kết quả bay ra từ giữa
	local columns = if #results > 5 then 5 else #results
	local big = #results <= 3
	local w, h = if big then 236 else 196, if big then 306 else 236
	local gap = 20
	for i, result in results do
		if stopped() then
			return
		end
		local row, col = (i - 1) // columns, (i - 1) % columns
		local lines = math.ceil(#results / columns)
		local x = (col - (math.min(columns, #results) - 1) / 2) * (w + gap)
		local y = (row - (lines - 1) / 2) * (h + gap)
		local name, sub, rig = describe(result)
		local color = Rarities[result.Rarity].Color
		local card = Kit.card({
			Rarity = result.Rarity, Rig = rig, Title = name, Sub = "", TextSize = if big then 22 else 17,
			Size = UDim2.fromOffset(w, h), AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.47), Parent = stage,
		})
		card.Title.Position = UDim2.new(0, 3, 1, if big then -30 else -24)
		card.Title.Size = UDim2.new(1, -6, 0, if big then 28 else 42)
		Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -5), Size = UDim2.new(1, -6, 0, if big then 24 else 20), Text = sub, TextSize = if big then 16 else 14, TextColor3 = color:Lerp(WHITE, 0.55), ZIndex = 5, Parent = card.Face })
		if result.Kind == "hero" then
			Kit.element({ Id = Heroes.ById[result.Id].Element, Pixels = if big then 40 else 32, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 5, Parent = card.Face })
		end
		card.Badge.Text = note(result)
		card.Badge.TextColor3 = C.Gold
		card.Badge.TextSize = if big then 19 else 15
		card.Scale.Scale = 0
		card.Root.Rotation = -14
		Kit.tween(card.Scale, 0.34, { Scale = 1 }, Back)
		Kit.tween(card.Root, 0.34, { Position = UDim2.new(0.5, x, 0.47, y), Rotation = 0 }, Back)
		local special = Rarities[result.Rarity].Rank >= 5
		if special then
			-- quầng sáng thở quanh thẻ hiếm
			local aura = new("Frame", { Name = "Aura", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 26, 1, 26), Color = color, Alpha = 0.45, Corner = 20, ZIndex = 0, Parent = card.Body })
			TweenService:Create(aura, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.82, Size = UDim2.new(1, 44, 1, 44) }):Play()
			Burst.ring(stage, UDim2.new(0.5, x, 0.47, y), w * 1.8, color, 0.55, 8, 0.12)
		end
		Sound.play(if special then "level" else "pop", 1 + i * 0.05)
		task.wait(if special then 0.45 else 0.11)
	end
	local tap = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 20), Size = UDim2.fromOffset(500, 34), Text = "Tap to continue", TextSize = 20, TextColor3 = C.Muted, Parent = stage })
	Kit.pulse(tap, true)

	-- 3. Chờ bấm hoặc hết giờ
	tapped = false
	local deadline = os.clock() + (if #results > 3 then 8 else 3.5)
	while not tapped and not stopped() and os.clock() < deadline do
		task.wait()
	end
end

-- opener: hàm trả về rig (quả trứng) hoặc nil cho ngôi sao triệu hồi
function Reveal.play(results, opener)
	if Reveal.Busy then
		return
	end
	Reveal.Busy = true
	local root = new("Frame", { Name = "Reveal", Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(10, 6, 30), Alpha = 1, Active = true, Parent = Manager.Top })
	local links: { RBXScriptConnection } = {}
	local function keep(link: RBXScriptConnection)
		table.insert(links, link)
	end
	-- chết hay đổi thân giữa chừng thì đóng màn ngay (tướng đã nằm trong kho từ trước)
	local dead = false
	local function stop()
		dead = true
	end
	local player = Players.LocalPlayer
	keep(player.CharacterRemoving:Connect(stop))
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		keep(humanoid.Died:Connect(stop))
	end
	local ok, why = pcall(perform, root, results, opener, keep, function()
		return dead or root.Parent == nil
	end)
	for _, link in links do
		link:Disconnect()
	end
	root:Destroy()
	Reveal.Busy = false
	if not ok then
		warn("Reveal: " .. tostring(why))
	end
end

return Reveal
