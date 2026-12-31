-- Sự kiện ngẫu nhiên (đang diễn ra, đếm ngược, danh sách) và bảng trùm (đang có mặt hay bao lâu nữa trở lại, đồ rơi, còn mấy lần chắc chắn rơi).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Drops = require(Shared.Config.Drops)
local EnemyModels = require(Shared.Models.EnemyModels)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local Rarities = require(Shared.Config.Rarities)
local Weapons = require(Shared.Config.Weapons)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Guide = require(UI.Parent.Controllers.Guide)
local State = require(UI.Parent.Controllers.State)
local Alerts = require(UI.Alerts)
local Bosses = require(UI.Bosses)
local Kit = require(UI.Kit)
local Lairs = require(UI.Lairs)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local WorldEvent = require(UI.WorldEvent)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left = Enum.TextXAlignment.Left
local Window = {}

-- ===== Bảng trùm: 6 thẻ, mỗi thẻ một con =====
local function bossPage(parent)
	local page = new("Frame", { Size = UDim2.fromScale(1, 1), Alpha = 1, Visible = false, Parent = parent })
	new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0.5, -6), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
	local cards = {}
	local function paint()
		local data = State.Data
		local style = Heroes.ById[data.Hero].Style
		for _, card in cards do
			local entry = card.Entry
			local weapon = Weapons.ByBoss[entry.Def.Id]
			local open, alive = data.Level >= entry.Zone.Level, Bosses.alive(entry)
			card.Status.Text = if alive then "● HERE NOW" else Bosses.status(entry)
			card.Status.TextColor3 = if alive then C.Green else C.Muted
			card.Stroke.Transparency = if alive and open then 0 else 1
			if card.Style ~= style then
				card.Style = style
				local rig = GearModels.weapon(weapon.Id, nil, style)
				rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
				card.Blade.show(rig)
			end
			card.Weapon.Text = F.weaponName(weapon.Id, style)
			if data.Weapons[weapon.Id] then
				card.Luck.Text = "✅ Collected"
				card.Luck.TextColor3 = C.Green
			else
				local more = math.max(1, Drops.Pity - (data.BossLuck[entry.Def.Id] or 0))
				card.Luck.Text = `{math.floor(Drops.Weapon * 100 + 0.5)}%  •  sure in {more} win{if more == 1 then "" else "s"}`
				card.Luck.TextColor3 = C.Gold
			end
			local tracked = Guide.Track ~= nil and Guide.Track.Id == entry.Def.Id
			card.Go.set(if not open then "🔒 Requires Lv." .. entry.Zone.Level elseif tracked then "Tracking" else "Show the way", if not open then C.Gray elseif alive then C.Green else C.Cyan)
		end
	end
	for i, entry in Bosses.List do
		local def, zone = entry.Def, entry.Zone
		local cell = new("Frame", { Alpha = 1, LayoutOrder = i, Parent = page })
		local card = Kit.inset({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Stroke = { 2.5, zone.Color, 1 }, ClipsDescendants = true, Parent = cell })
		new("Frame", { Size = UDim2.new(0, 124, 1, 0), Color = zone.Color, Corner = 12, Grad = { WHITE, WHITE, 90, Alpha = { 0.35, 0.85 } }, Parent = card })
		Kit.viewport({ Position = UDim2.fromOffset(2, 6), Size = UDim2.new(0, 120, 1, -54), Sway = 0.35, Parent = card }).show(EnemyModels.rig(def), 1.1)
		local x = 134
		Kit.text({ Position = UDim2.fromOffset(x, 8), Size = UDim2.new(1, -x - 8, 0, 22), Text = def.Name, TextSize = 17, TextColor3 = zone.Color:Lerp(WHITE, 0.5), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(x, 30), Size = UDim2.new(1, -x - 8, 0, 18), Text = `{zone.Icon} Lv.{def.Level} • {if entry.Weather then entry.Weather.Name else `every {Game.BossRespawn[zone.Id] / 60} min`}`, TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, Parent = card })
		local status = Kit.text({ Position = UDim2.fromOffset(x, 49), Size = UDim2.new(1, -x - 8, 0, 20), TextSize = 15, TextXAlignment = Left, Parent = card })
		local weapon = Weapons.ByBoss[def.Id]
		local slot = new("Frame", { Position = UDim2.fromOffset(x, 76), Size = UDim2.fromOffset(48, 48), Corner = 8, Color = Rarities[weapon.Rarity].Dark, Stroke = { 2, Rarities[weapon.Rarity].Color, 0.2 }, Parent = card })
		local blade = Kit.viewport({ Parent = slot })
		local name = Kit.text({ Position = UDim2.fromOffset(x + 54, 74), Size = UDim2.new(1, -x - 60, 0, 34), TextSize = 13, TextWrapped = true, TextColor3 = Rarities[weapon.Rarity].Color:Lerp(WHITE, 0.4), TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Center, Parent = card })
		local luck = Kit.text({ Position = UDim2.fromOffset(x, 128), Size = UDim2.new(1, -x - 6, 0, 18), TextSize = 12, TextXAlignment = Left, Parent = card })
		local go = Kit.button({ Text = "Show the way", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(1, -20, 0, 36), TextSize = 16, Depth = 3, Parent = card, Callback = function()
			if State.Data.Level < zone.Level then
				Toast.show("Requires Lv." .. zone.Level, "error")
			else
				Alerts.hunt(entry)
			end
		end })
		table.insert(cards, { Entry = entry, Status = status, Stroke = card:FindFirstChildOfClass("UIStroke"), Blade = blade, Weapon = name, Luck = luck, Go = go })
	end
	return page, paint
end

function Window.start()
	local window = Kit.window({ Name = "Events", Title = "World Events", Icon = "events", Color = C.Orange, Width = 960, Height = 560, Parent = Manager.Main })
	local tab = "event"
	local area = new("Frame", { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56), Alpha = 1, Parent = window.Content })
	local content = new("Frame", { Size = UDim2.fromScale(1, 1), Alpha = 1, Parent = area })
	local bossCards, paint = bossPage(area)

	-- đang diễn ra
	local now = Kit.inset({ Size = UDim2.new(0, 330, 1, -92), Parent = content })
	local tag = Kit.text({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextColor3 = C.Muted, Parent = now })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36), Size = UDim2.fromOffset(120, 120), Corner = 1, Color = C.Orange, Alpha = 0.72, Parent = now })
	local icon = Kit.icon({ Id = "mystery", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36), Size = UDim2.fromOffset(120, 120), Parent = now })
	local name = Kit.text({ Display = true, Position = UDim2.fromOffset(8, 166), Size = UDim2.new(1, -16, 0, 26), TextSize = 17, Parent = now })
	local desc = Kit.text({ Position = UDim2.fromOffset(20, 196), Size = UDim2.new(1, -40, 0, 42), TextSize = 15, TextWrapped = true, TextColor3 = C.Muted, TextYAlignment = Enum.TextYAlignment.Top, Parent = now })
	local bar = Kit.bar({ Position = UDim2.fromOffset(24, 244), Size = UDim2.new(1, -48, 0, 22), A = C.Orange, B = C.Gold, TextSize = 14, Parent = now })
	local go = Kit.button({ Text = "Show the way", Pixel = "map", Color = C.Green, Position = UDim2.new(0, 24, 1, -58), Size = UDim2.new(1, -48, 0, 46), Parent = now, Callback = function()
		local event = WorldEvent.Current
		if event and event.Zone then
			local zone = Zones.ById[event.Zone]
			Guide.track({ Id = "event_zone", Name = Events.ById[event.Id].Name, Color = zone.Color, Icon = "events", Point = WorldMap.ground(event.X or zone.Center.X, event.Z or zone.Center.Y), Reach = 24 })
			Manager.close()
		end
	end })

	-- lần sau
	local later = Kit.inset({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(330, 80), Parent = content })
	Kit.icon({ Id = "mystery", Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(60, 60), Parent = later })
	Kit.text({ Position = UDim2.fromOffset(88, 14), Size = UDim2.new(1, -96, 0, 20), Text = "Next event", TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Left, Parent = later })
	local timer = Kit.text({ Display = true, Position = UDim2.fromOffset(88, 38), Size = UDim2.new(1, -96, 0, 26), TextSize = 18, TextColor3 = C.Gold, TextXAlignment = Left, Parent = later })

	-- danh sách
	local list = new("ScrollingFrame", { Position = UDim2.fromOffset(344, 0), Size = UDim2.new(1, -344, 1, 0), Alpha = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = C.Line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 2, 10, 2, 2 }, Parent = content })
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 76), CellPadding = UDim2.fromOffset(10, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local cards = {}
	for i, def in Events.List do
		local cell = new("Frame", { Alpha = 1, LayoutOrder = i, Parent = list })
		local card = Kit.inset({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = cell })
		local id, tint = WorldEvent.icon(def.Id)
		Kit.icon({ Id = id, Tint = tint, Position = UDim2.fromOffset(8, 12), Size = UDim2.fromOffset(52, 52), Parent = card })
		Kit.text({ Position = UDim2.fromOffset(68, 6), Size = UDim2.new(1, -74, 0, 20), Text = def.Name, TextSize = 15, TextColor3 = def.Color:Lerp(WHITE, 0.3), TextXAlignment = Left, Parent = card })
		Kit.text({ Position = UDim2.fromOffset(68, 27), Size = UDim2.new(1, -76, 0, 46), Text = def.Desc, TextSize = 12, TextWrapped = true, TextColor3 = C.Muted, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		cards[def.Id] = card
	end

	local sky = Lairs.row(window.Content, UDim2.new(1, 0, 0, 2)) -- thời tiết ba đảo, bên phải hai thẻ
	local function clock()
		sky()
		if tab == "boss" then
			paint()
			return
		end
		local event, left = WorldEvent.Current, WorldEvent.untilNext()
		timer.Text = if left then Format.time(left) else "???"
		if event then
			tag.Text = "HAPPENING NOW  •  " .. Format.time(WorldEvent.left()) .. " left"
			if not event.Goal then
				bar.set(WorldEvent.left() / math.max(1, event.EndsAt - event.StartedAt), Format.time(WorldEvent.left()))
			end
		end
	end
	local function refresh()
		local event = WorldEvent.Current
		local def = event and Events.ById[event.Id]
		if def then
			icon.set(WorldEvent.icon(def.Id))
		else
			icon.set("mystery")
		end
		glow.BackgroundColor3 = if def then def.Color else C.Purple
		tag.Text = "ALL QUIET"
		name.Text = if def then def.Name else "???"
		name.TextSize = if #name.Text > 15 then 14 else 17
		name.TextColor3 = if def then def.Color:Lerp(WHITE, 0.3) else C.Muted
		desc.Text = if def then def.Desc .. (if event.Zone then ` ({Zones.ById[event.Zone].Name})` else "") else "A surprise event starts every few minutes."
		bar.Root.Visible = def ~= nil
		if event and event.Goal then
			bar.set((event.Killed or 0) / event.Goal, `{event.Killed or 0} / {event.Goal}`)
		end
		go.Root.Visible = event ~= nil and event.Zone ~= nil
		for id, card in cards do
			local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Color = Events.ById[id].Color
			stroke.Transparency = if def and def.Id == id then 0 else 1
		end
		clock()
	end
	WorldEvent.Changed:Connect(function()
		if window.IsOpen then
			refresh()
		end
	end)
	local tabs = Kit.tabs({
		Items = { { "event", "Events", C.Orange, "events" }, { "boss", "Bosses", C.Red, "demon" } }, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 2), Width = 170, Parent = window.Content,
		Callback = function(id)
			tab = id
			content.Visible, bossCards.Visible = id == "event", id == "boss"
			if id == "boss" then
				paint()
				Kit.stagger(bossCards)
			else
				refresh()
				Kit.stagger(list)
			end
		end,
	})
	Manager.register("Events", window, function(id)
		Alerts.seen()
		tabs.select(if type(id) == "string" then id else tab)
		task.spawn(function()
			while window.IsOpen do
				clock()
				task.wait(0.5)
			end
		end)
	end)
end

return Window
