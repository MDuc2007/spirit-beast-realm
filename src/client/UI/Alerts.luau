--[[
	Tin báo dạng thẻ trong làn thông báo ở mép trên màn hình: sự kiện bắt đầu, trùm xuất hiện (chỉ báo tin, không có nút dịch chuyển), thành tựu mở khoá (thẻ vàng).
	Tin chưa xem được đếm vào huy hiệu số trên nút Menu và ô Events, mở bảng Events thì coi như đã xem.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Achievements = require(Shared.Config.Achievements)
local EnemyModels = require(Shared.Models.EnemyModels)
local Events = require(Shared.Config.Events)
local Items = require(Shared.Config.Items)
local Zones = require(Shared.Config.Zones)
local Controllers = script.Parent.Parent.Controllers
local Guide = require(Controllers.Guide)
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Afk = require(script.Parent.Afk)
local Bosses = require(script.Parent.Bosses)
local Burst = require(script.Parent.Burst)
local Dots = require(script.Parent.Dots)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Reveal = require(script.Parent.Reveal)
local Toast = require(script.Parent.Toast)
local WorldEvent = require(script.Parent.WorldEvent)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left, Back = Enum.TextXAlignment.Left, Enum.EasingStyle.Back
local STAY = 11 -- giây
local MOST = if Manager.Touch then 1 else 2 -- số thẻ hiện cùng lúc

local Alerts = { Mute = nil :: ((any) -> boolean)? } -- Mute(mục trùm): không hiện thẻ trùm lúc này, chỉ đếm vào huy hiệu (UI/Lairs đặt)
local unseen: { [string]: boolean? } = {} -- ["event"] hoặc [id trùm]

local function count()
	local n = 0
	for _ in unseen do
		n += 1
	end
	Dots.alerts(n)
end

function Alerts.seen()
	table.clear(unseen)
	count()
end

-- Chỉ đường tới đấu trường của trùm, không dịch chuyển
function Alerts.hunt(entry)
	Guide.track({ Id = entry.Def.Id, Name = entry.Def.Name, Zone = entry.Zone })
	Manager.close()
end

-- ===== Thẻ boss, sự kiện =====
local W, H = 400, 60
local cards: { any } = {}

local function dismiss(card, quick: boolean?)
	local at = table.find(cards, card)
	if not at then
		return
	end
	table.remove(cards, at)
	if quick then
		card.Holder:Destroy()
		return
	end
	Toast.slide(card.Face, false)
	task.delay(0.24, function()
		card.Holder:Destroy()
	end)
end

-- props: Key, Title, Sub, Color, Draw(khung hình), Wide (bề ngang)
function Alerts.card(props)
	for _, card in table.clone(cards) do
		if card.Key == props.Key then
			dismiss(card, true)
		end
	end
	if #cards >= MOST then
		dismiss(cards[1], true)
	end
	local color = props.Color
	local holder = Toast.place("Alert", "card", props.Wide or W, H)
	local face = Kit.panel({ Size = UDim2.fromScale(1, 1), Alpha = 0.1, Corner = 12, Stroke = { 2.5, color, 0 }, ClipsDescendants = true, Parent = holder })
	new("Frame", { Size = UDim2.fromScale(1, 1), Color = color, Corner = 12, Grad = { WHITE, WHITE, 0, Alpha = { 0.55, 1 } }, Parent = face })
	local box = new("Frame", { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(H - 9, H - 9), Alpha = 1, Parent = face })
	props.Draw(box)
	local x = H + 4
	Kit.text({ Position = UDim2.fromOffset(x, 7), Size = UDim2.new(1, -x - 40, 0, 22), Text = props.Title, TextSize = 18, TextColor3 = color:Lerp(WHITE, 0.55), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
	Kit.text({ Position = UDim2.fromOffset(x, 30), Size = UDim2.new(1, -x - 40, 0, 20), Text = props.Sub, TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
	local card = { Holder = holder, Face = face, Key = props.Key }
	local close = new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(30, 44), Text = "✕", TextSize = 15, TextColor3 = C.Muted, Parent = face })
	close.Activated:Connect(function()
		dismiss(card)
	end)
	local fuse = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), Color = color, Parent = face })
	Toast.slide(face, true)
	table.insert(cards, card)
	task.spawn(function()
		-- đồng hồ dừng khi thẻ đang ẩn (mở cửa sổ, AFK), đóng ra vẫn kịp thấy
		local left = STAY
		while left > 0 and holder.Parent do
			left -= if holder.Visible then task.wait(0.1) else task.wait(0.1) * 0
			fuse.Size = UDim2.new(math.max(0, left / STAY), 0, 0, 3)
		end
		dismiss(card)
	end)
	-- nháy viền hai nhịp cho dễ thấy
	local glow = new("Frame", { Size = UDim2.fromScale(1, 1), Color = WHITE, Alpha = 0.35, Corner = 12, ZIndex = 6, Parent = face })
	Kit.tween(glow, 0.7, { BackgroundTransparency = 1 }, nil, nil, 0.3)
end

-- ===== Thành tựu =====
local queue, showing = {}, false
local function trophy(def, tier: number)
	for _, item in queue do
		if item[1] == def then
			item[2] = tier -- cùng một thành tựu lên hai bậc liền: chỉ hiện bậc cao
			return
		end
	end
	table.insert(queue, { def, tier })
	if showing then
		return
	end
	showing = true
	task.spawn(function()
		while #queue > 0 do
			-- đang mở cửa sổ, có biểu ngữ lớn, có bảng đồ rơi, xem màn quay hoặc AFK thì đợi, không che
			while Manager.Current or Toast.busy() or os.clock() < Toast.LootUntil or Reveal.Busy or Afk.Active do
				task.wait(0.3)
			end
			local item = table.remove(queue, 1) :: any
			local info, reward = item[1], item[1].Tiers[item[2]]
			local root = Toast.place("Trophy", "big", 430, 92, "TextButton")
			local face = Kit.panel({ Size = UDim2.fromScale(1, 1), Alpha = 0.05, Corner = 14, Stroke = { 3, C.Gold, 0 }, ClipsDescendants = true, Parent = root })
			new("Frame", { Size = UDim2.fromScale(1, 1), Color = C.Gold, Corner = 14, Grad = { WHITE, WHITE, 0, Alpha = { 0.6, 1 } }, Parent = face })
			Kit.shine(face)
			local halo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 48, 0.5, 0), Size = UDim2.fromOffset(20, 20), Corner = 1, Color = info.Color, Alpha = 0.5, Parent = face })
			local icon = Kit.icon({ Id = info.Icon, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 48, 0.5, 0), Size = UDim2.fromOffset(72, 72), Parent = face })
			local pop = new("UIScale", { Scale = 0.1, Parent = icon.Frame })
			Kit.text({ Display = true, Position = UDim2.fromOffset(96, 12), Size = UDim2.new(1, -106, 0, 16), Text = "ACHIEVEMENT UNLOCKED", TextSize = 12, TextColor3 = C.Gold, TextXAlignment = Left, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(96, 32), Size = UDim2.new(1, -106, 0, 26), Text = `{info.Name}  {string.rep("★", item[2])}`, TextSize = 21, TextXAlignment = Left, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(96, 60), Size = UDim2.new(1, -106, 0, 20), Text = Alerts.reward(reward) .. "   Tap to claim", TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Left, Parent = face })
			root.Activated:Connect(function()
				Manager.open("Quests", "trophy")
			end)
			Sound.play("level", 1.1)
			Toast.slide(face, true)
			Kit.tween(pop, 0.5, { Scale = 1 }, Back, nil, 0.25)
			Kit.tween(halo, 0.6, { Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 0.75 }, nil, nil, 0.25)
			task.wait(0.4)
			Burst.run(Burst.confetti(root, { C.Gold, info.Color, WHITE }, 26, UDim2.new(0, 48, 0.5, 0), 0.5))
			local limit = os.clock() + (if #queue > 1 then 1.6 else 3.6)
			while os.clock() < limit and not Manager.Current do
				task.wait(0.1)
			end
			Toast.slide(face, false)
			task.wait(0.3)
			root:Destroy()
		end
		showing = false
	end)
end

-- "+30 💎  +2 🔮"
function Alerts.reward(tier): string
	local text = `+{tier[2]} 💎`
	for id, amount in tier[3] or {} do
		text ..= `  +{amount} {Items.ById[id].Icon}`
	end
	return text
end

function Alerts.start()
	WorldEvent.Changed:Connect(function(event, started)
		if not event then
			unseen.event = nil
			count()
		elseif started then
			unseen.event = true
			count()
			local def = Events.ById[event.Id]
			local zone = event.Zone and Zones.ById[event.Zone]
			Alerts.card({
				Key = "event", Title = def.Name, Color = def.Color, Sub = if zone then `Now in {zone.Name}!` else def.Desc,
				Draw = function(box)
					local id, tint = WorldEvent.icon(def.Id)
					Kit.icon({ Id = id, Tint = tint, Size = UDim2.fromScale(1, 1), Parent = box })
				end,
			})
		end
	end)
	Bosses.Changed:Connect(function(entry, fresh)
		local id = entry.Def.Id
		if not Bosses.alive(entry) then
			unseen[id] = nil
			count()
			if Guide.Track and Guide.Track.Id == id then
				Guide.track(nil)
			end
		elseif fresh and Bosses.fits(entry, State.Data.Level) then
			unseen[id] = true
			count()
			if Alerts.Mute and Alerts.Mute(entry) then
				return
			end
			Sound.play("boom", 0.8)
			Alerts.card({
				Key = id, Title = entry.Def.Name, Color = entry.Zone.Color, Sub = `Boss Lv.{entry.Def.Level} is here! {entry.Zone.Name}`,
				Draw = function(box)
					Kit.viewport({ Size = UDim2.fromScale(1, 1), Sway = 0.3, Parent = box }).show(EnemyModels.rig(entry.Def), 1.05)
				end,
			})
		end
	end)

	-- thành tựu: so với bậc đã đạt lúc vào game, vượt lên bậc mới thì báo
	local reached = {}
	for _, def in Achievements.List do
		reached[def.Id] = Achievements.reached(def, State.Data)
	end
	State.watch(Dots.AchievementKeys, function(data)
		for _, def in Achievements.List do
			local tier = Achievements.reached(def, data)
			if tier > reached[def.Id] then
				reached[def.Id] = tier
				trophy(def, tier)
			end
		end
	end)
end

return Alerts
