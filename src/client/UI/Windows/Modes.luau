-- Chọn chế độ chơi: dungeon, raid, tháp, boss, liên chiến, đấu trường, AFK. Kèm đồ có thể rơi (tỉ lệ đọc từ Config/Spoils và Config/Drops) và phòng đang chờ.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Drops = require(Shared.Config.Drops)
local Enemies = require(Shared.Config.Enemies)
local EnemyModels = require(Shared.Models.EnemyModels)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Gear = require(Shared.Config.Gear)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local HeroModels = require(Shared.Models.HeroModels)
local Items = require(Shared.Config.Items)
local Modes = require(Shared.Config.Modes)
local Net = require(Shared.Net)
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)
local Raids = require(Shared.Config.Raids)
local Spoils = require(Shared.Config.Spoils)
local Weapons = require(Shared.Config.Weapons)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Afk = require(UI.Afk)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local LIST = { "dungeon", "raid", "tower", "boss", "rush", "arena", "afk" }
local ART = { afk = "afk", dungeon = "castle", raid = "raid", boss = "demon", rush = "modes", tower = "tower", arena = "trophy" } -- xem IconModels
local CARDS = 10
local Window = {}

local function infoOf(id: string): any
	return if id == "afk" then Modes.Afk else Modes[id]
end

local function percent(chance: number): string
	local value = chance * 100
	return if value >= 99.95 then "100%" elseif value < 10 and value % 1 > 0.04 then string.format("%.1f%%", value) else math.floor(value + 0.5) .. "%"
end

-- ===== Đồ có thể rơi =====
local function weaponEntry(id: string, badge: string)
	local def, style = Weapons.ById[id], Heroes.ById[State.Data.Hero].Style
	return { Key = "w" .. id .. style, Rarity = def.Rarity, Title = F.weaponName(id, style), Badge = badge, Owned = State.Data.Weapons[id], Rig = function()
		local rig = GearModels.weapon(id, nil, style)
		rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
		return rig
	end }
end

local function setEntry(id: string, rarity: string, badge: string, slot: string)
	return { Key = "s" .. id, Rarity = rarity, Title = Gear.SetById[id].Name .. " gear", Badge = badge, Rig = function()
		return GearModels.gear(id, slot)
	end }
end

local function petEntry(id: string, badge: string)
	return { Key = "p" .. id, Rarity = Pets.ById[id].Rarity, Title = Pets.ById[id].Name, Badge = badge, Rig = function()
		return PetModels.rig(id)
	end }
end

local function itemEntry(id: string, badge: string)
	return { Key = "i" .. id, Rarity = Items.ById[id].Rarity, Title = Items.ById[id].Name, Badge = badge, Art = "item/" .. id }
end

local function fromPlan(plan, list)
	if plan.Weapon then
		table.insert(list, weaponEntry(plan.Weapon.Id, percent(plan.Weapon.Chance)))
	end
	table.insert(list, setEntry(plan.Gear.Set, "Legendary", percent(Spoils.setChance(plan.Gear)), "Head"))
	table.insert(list, setEntry(Gear.Sets[plan.Gear.Zone].Id, "Epic", "x" .. plan.Gear.Count, "Body"))
	if plan.Pet then
		table.insert(list, petEntry(plan.Pet.Id, percent(plan.Pet.Chance)))
	end
	for _, item in plan.Items do
		table.insert(list, itemEntry(item.Id, percent(item.Chance)))
	end
	return list
end

-- Trả về danh sách thẻ và một dòng ghi chú ngắn
local function lootOf(mode: string, pick, difficulty: number, floor: number): ({ any }, string)
	local data = State.Data
	if mode == "dungeon" then
		return fromPlan(Spoils.dungeon(pick.Index, difficulty, "A"), {}), `Rank S (under {Format.time(Modes.dungeon.RankTime.S[difficulty])}, nobody falls): +1 gear`
	elseif mode == "raid" then
		local plan = Spoils.raid(pick.Id)
		local tries = data.BossLuck[plan.Weapon.Key] or 0
		return fromPlan(plan, {}), if data.Weapons[plan.Weapon.Id] then "You own this raid weapon" else `Weapon guaranteed by clear {plan.Weapon.Pity} ({tries}/{plan.Weapon.Pity})`
	elseif mode == "tower" then
		local list, goal = {}, Spoils.nextMilestone(data.BestFloor)
		if goal then
			table.insert(list, weaponEntry(goal.Id, "Floor " .. goal.Floor))
		end
		local top = math.ceil(floor / 5) * 5
		return fromPlan(Spoils.floor(top), list), `Chances for boss floor {top}`
	elseif mode == "boss" then
		local list = Enemies.ByZone[pick.Id]
		local boss, reward = list[#list], Modes.bossReward(pick.Index, difficulty)
		return {
			weaponEntry(Weapons.ByBoss[boss.Id].Id, percent(Drops.Weapon * Drops.Room)), setEntry(Gear.Sets[pick.Index].Id, "Epic", "x" .. reward.Gear, "Head"), petEntry(boss.Pet, percent(Drops.Pet * Drops.Room)),
			itemEntry("core", percent(Drops.Core * Drops.Room)), itemEntry("stone", "100%"), itemEntry("gearticket", percent(math.min(1, reward.GearTicket))), itemEntry("heroticket", percent(math.min(1, reward.HeroTicket))),
		}, "World bosses drop their weapon more often"
	elseif mode == "rush" then
		local reward = Modes.rushReward()
		return {
			setEntry(Gear.Sets[#Gear.Sets].Id, "Legendary", "x" .. reward.Gear, "Head"), itemEntry("core", percent(Drops.Core * Drops.Room)), itemEntry("stone", "100%"),
			itemEntry("gearticket", percent(reward.GearTicket)), itemEntry("heroticket", percent(reward.HeroTicket)),
		}, "New record: +1 Hero Ticket for every boss"
	end
	return {}, ""
end

function Window.start()
	local window = Kit.window({ Name = "Modes", Title = "Game Modes", Icon = "modes", Color = C.Purple, Width = 1060, Height = 650, Parent = Manager.Main })
	local content = window.Content
	local mode, zone, raid, difficulty = "dungeon", Zones.List[1], Raids.List[1], 1
	local floor: number? = nil -- tầng bắt đầu, nil = cao nhất có thể
	local refresh

	-- danh sách chế độ
	local left = new("Frame", { Size = UDim2.new(0, 270, 1, 0), Alpha = 1, Parent = content })
	Kit.list(left, "y", 8)
	local entries = {}
	for i, id in LIST do
		local info = infoOf(id)
		local button = new("TextButton", { Size = UDim2.new(1, 0, 0, 74), LayoutOrder = i, Parent = left })
		local face = new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 10, Grad = { info.Color, info.Color:Lerp(C.Ink, 0.72), 10 }, Stroke = { 3, C.Gold, 1 }, ClipsDescendants = true, Parent = button })
		Kit.icon({ Id = ART[id] or "modes", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(64, 64), Parent = face })
		Kit.text({ Position = UDim2.fromOffset(16, 7), Size = UDim2.new(1, -30, 0, 32), Text = info.Name, TextSize = 21, TextXAlignment = LEFT, Parent = face })
		local sub = Kit.text({ Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -30, 0, 24), TextSize = 15, TextXAlignment = LEFT, Parent = face })
		face.AnchorPoint, face.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		entries[id] = { Face = face, Sub = sub, Scale = new("UIScale", { Parent = face }) }
		button.Activated:Connect(function()
			mode = id
			refresh()
		end)
	end

	-- chi tiết
	local side = Kit.inset({ Position = UDim2.fromOffset(286, 0), Size = UDim2.new(1, -286, 1, 0), Parent = content })
	local art = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(250, 212), Corner = 10, Grad = { C.Purple, C.Ink, 90 }, ClipsDescendants = true, Parent = side })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(180, 180), Corner = 1, Color = WHITE, Alpha = 0.84, Parent = art })
	local view = Kit.viewport({ Spin = 0.5, Parent = art })
	local artName = Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -4), Size = UDim2.new(1, -12, 0, 28), TextSize = 18, ZIndex = 3, Parent = art })
	local title = Kit.text({ Position = UDim2.fromOffset(280, 10), Size = UDim2.new(1, -294, 0, 34), TextSize = 28, TextXAlignment = LEFT, Parent = side })
	local desc = Kit.text({ Position = UDim2.fromOffset(280, 46), Size = UDim2.new(1, -294, 0, 62), TextSize = 16, TextColor3 = C.Muted, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP, Parent = side })

	-- hàng 1: vùng, raid hoặc tầng bắt đầu
	local function row(y: number, height: number)
		local frame = new("Frame", { Position = UDim2.fromOffset(280, y), Size = UDim2.new(1, -294, 0, height), Alpha = 1, Parent = side })
		Kit.list(frame, "x", 8)
		return frame
	end
	local zoneRow, raidRow, floorRow = row(112, 58), row(112, 58), row(112, 58)
	local zoneButtons, raidButtons = {}, {}
	for i, z in Zones.List do
		zoneButtons[z.Id] = Kit.button({ Icon = z.Icon, Color = z.Color, Size = UDim2.new(1 / #Zones.List, -8, 0, 54), TextSize = if #Zones.List > 7 then 21 else 26, LayoutOrder = i, Parent = zoneRow, Callback = function()
			zone = z
			refresh()
		end })
	end
	for i, r in Raids.List do
		raidButtons[r.Id] = Kit.button({ Text = `{r.Icon} Lv.{r.Level}`, Color = r.Color, Size = UDim2.fromOffset(132, 54), TextSize = 19, LayoutOrder = i, Parent = raidRow, Callback = function()
			raid = r
			refresh()
		end })
	end
	local function step(by: number)
		floor = Spoils.startFloor(State.Data.BestFloor, Spoils.startFloor(State.Data.BestFloor, floor) + by * Modes.tower.Step)
		refresh()
	end
	local less = Kit.button({ Text = "-10", Color = C.Cyan, Size = UDim2.fromOffset(76, 54), TextSize = 20, LayoutOrder = 1, Parent = floorRow, Callback = function()
		step(-1)
	end })
	local floorBox = Kit.inset({ Size = UDim2.fromOffset(228, 54), LayoutOrder = 2, Parent = floorRow })
	local floorText = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 19, Parent = floorBox })
	local more = Kit.button({ Text = "+10", Color = C.Cyan, Size = UDim2.fromOffset(76, 54), TextSize = 20, LayoutOrder = 3, Parent = floorRow, Callback = function()
		step(1)
	end })

	-- hàng 2: độ khó, hoặc một dòng ghi chú
	local diffRow = row(178, 46)
	local diffButtons = {}
	for i, d in Modes.Difficulty do
		diffButtons[i] = Kit.button({ Text = d.Name, Color = d.Color, Size = UDim2.fromOffset(132, 44), TextSize = 17, LayoutOrder = i, Parent = diffRow, Callback = function()
			difficulty = i
			refresh()
		end })
	end
	local fact = Kit.text({ Position = UDim2.fromOffset(280, 178), Size = UDim2.new(1, -294, 0, 44), TextSize = 16, TextWrapped = true, TextXAlignment = LEFT, Parent = side })

	local create = Kit.button({ Text = "Create room", Color = C.Green, Position = UDim2.fromOffset(14, 236), Size = UDim2.new(1, -28, 0, 54), TextSize = 23, Parent = side, Callback = function()
		if mode == "afk" then
			Afk.toggle()
			return
		end
		local ok, message = Net.call("ModeCreate", mode, if mode == "raid" then raid.Id else zone.Id, if mode == "tower" then Spoils.startFloor(State.Data.BestFloor, floor) else difficulty)
		if ok then
			Manager.close()
			Toast.show("Room created! Wait for friends or press Start on the right.", "success")
		else
			Toast.show(message, "error")
		end
	end })

	-- đồ có thể rơi
	local dropHead = Kit.text({ Position = UDim2.fromOffset(16, 298), Size = UDim2.fromOffset(200, 24), Text = "Possible drops", TextSize = 18, TextColor3 = C.Gold, TextXAlignment = LEFT, Parent = side })
	local dropNote = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 298), Size = UDim2.new(1, -240, 0, 24), TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Right, Parent = side })
	local dropRow = new("Frame", { Position = UDim2.fromOffset(14, 326), Size = UDim2.new(1, -28, 0, 104), Alpha = 1, Parent = side })
	local dropKey
	local function drops(list)
		local keys = {}
		for i, entry in list do
			keys[i] = entry.Key .. entry.Badge .. (if entry.Owned then "+" else "")
		end
		local key = table.concat(keys, " ")
		if key == dropKey then
			return
		end
		dropKey = key
		Kit.clear(dropRow)
		for i = 1, math.min(#list, CARDS) do
			local entry = list[i]
			local card = Kit.card({ Rarity = entry.Rarity, Title = entry.Title, Sub = "", TextSize = 11, Badge = entry.Badge, Rig = entry.Rig, Art = entry.Art, Size = UDim2.new(1 / CARDS, -6, 1, 0), Position = UDim2.new((i - 1) / CARDS, 3, 0, 0), Parent = dropRow })
			card.Mark.Text = if entry.Owned then "✅" else ""
		end
	end

	local heading = Kit.text({ Position = UDim2.fromOffset(16, 438), Size = UDim2.new(1, -32, 0, 24), Text = "Rooms waiting for players", TextSize = 18, TextColor3 = C.Gold, TextXAlignment = LEFT, Parent = side })
	local lobby = new("ScrollingFrame", { Position = UDim2.fromOffset(14, 466), Size = UDim2.new(1, -28, 1, -476), Alpha = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = side })
	Kit.list(lobby, "y", 6)
	local none = Kit.text({ Position = UDim2.fromOffset(14, 484), Size = UDim2.new(1, -28, 0, 40), Text = "No rooms yet. Be the first!", TextSize = 16, TextColor3 = C.Muted, Parent = side })

	-- cõi AFK và đấu trường không rơi đồ: chỗ này ghi mức thưởng
	local earn = Kit.text({ Position = UDim2.fromOffset(16, 326), Size = UDim2.new(1, -32, 0, 104), TextSize = 17, LineHeight = 1.2, TextXAlignment = LEFT, TextYAlignment = TOP, Visible = false, Parent = side })

	local function rooms()
		if mode == "afk" then
			return
		end
		local ok, list = Net.call("ModeList")
		if not ok or mode == "afk" then
			return
		end
		Kit.clear(lobby)
		none.Visible = #list == 0
		for i, room in list do
			local line = new("Frame", { Size = UDim2.new(1, -10, 0, 44), Corner = 8, Color = Modes[room.Mode].Color:Lerp(C.Ink, 0.72), LayoutOrder = i, Parent = lobby })
			Kit.text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -240, 1, 0), Text = `{Modes[room.Mode].Icon} {room.Title}  •  {room.Host}`, TextSize = 16, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = line })
			Kit.text({ Position = UDim2.new(1, -228, 0, 0), Size = UDim2.fromOffset(110, 44), Text = `👥 {room.Count}/{room.Max}  {math.ceil(room.StartsIn)}s`, TextSize = 15, Parent = line })
			Kit.button({ Text = "Join", Color = C.Green, Position = UDim2.new(1, -108, 0, 3), Size = UDim2.fromOffset(98, 38), TextSize = 16, Parent = line, Callback = function()
				local joined, message = Net.call("ModeJoin", room.Id)
				if joined then
					Manager.close()
				else
					Toast.show(message, "error")
				end
			end })
		end
	end

	local artKey
	function refresh()
		local data, info = State.Data, infoOf(mode)
		local resting = mode == "afk"
		local start = Spoils.startFloor(data.BestFloor, floor)
		heading.Visible, lobby.Visible = not resting, not resting
		if resting then
			none.Visible = false
			local afk, me = Modes.Afk, { Level = data.Level }
			earn.Text = `🪙 {Format.number(F.enemyCoins(me) * afk.CoinKills)} coins every minute\n📘 {Format.number(F.enemyXp(me) * afk.XpKills)} XP every minute\n💎 1 gem every {afk.MinutesPerGem} minutes\n💠 1 Upgrade Stone every {afk.MinutesPerStone} minutes`
		elseif mode == "arena" then
			local first, last = Modes.arenaReward(1, 1), Modes.arenaReward(4, 0)
			earn.Text = `🏅 {last.Honor} - {first.Honor} honor\n💎 {last.Gems} - {first.Gems} gems\n💠 {last.Stones} - {first.Stones} Upgrade Stones`
		end
		local list, note = lootOf(mode, if mode == "raid" then raid else zone, difficulty, start)
		drops(list)
		dropNote.Text = note
		dropHead.Text = if resting then "Rewards while you rest" elseif mode == "arena" then "Rewards by rank" else "Possible drops"
		earn.Visible = #list == 0
		for id, entry in entries do
			local stroke = entry.Face:FindFirstChildOfClass("UIStroke")
			stroke.Transparency = if id == mode then 0 else 1
			entry.Scale.Scale = if id == mode then 1 else 0.95
		end
		entries.dungeon.Sub.Text = `Cleared: {data.Counters.Dungeons}`
		entries.raid.Sub.Text = `Up to {Modes.limit("raid")} players`
		entries.boss.Sub.Text = "3 difficulties"
		entries.rush.Sub.Text = `Best: {data.BestRush}/{#Zones.List} bosses`
		entries.tower.Sub.Text = "Best: floor " .. data.BestFloor
		entries.arena.Sub.Text = `{data.Pvp.Wins} wins`
		entries.afk.Sub.Text = "Rest and earn"
		title.Text = info.Name
		desc.Text = info.Desc
		zoneRow.Visible, raidRow.Visible, floorRow.Visible = info.PickZone == true, mode == "raid", mode == "tower"
		diffRow.Visible = info.PickDifficulty == true
		fact.Visible = mode == "raid" or mode == "tower"
		if mode == "raid" then
			fact.Text = `❤️ {info.Lives} revives each   👥 more players = more boss HP\n🔮 The top damage dealer gets +1 Boss Core`
		elseif mode == "tower" then
			local goal = Spoils.nextMilestone(data.BestFloor)
			fact.Text = `Monsters start at Lv.{Spoils.floorLevel(start)}. Best: floor {data.BestFloor}\n` .. (if goal then `First clear of floor {goal.Floor}: {goal.Name}` else "Every tower weapon is yours!")
			floorText.Text = "Start at floor " .. start
			less.set(nil, if start > 1 then C.Cyan else C.Gray)
			more.set(nil, if start < Spoils.startFloor(data.BestFloor, math.huge) then C.Cyan else C.Gray)
		end
		for id, button in zoneButtons do
			local z = Zones.ById[id]
			button.set(nil, if id == zone.Id then z.Color else C.Gray)
		end
		for id, button in raidButtons do
			button.set(nil, if id == raid.Id then Raids.ById[id].Color else C.Gray)
		end
		for i, button in diffButtons do
			button.set(nil, if i == difficulty then Modes.Difficulty[i].Color else C.Gray)
		end
		local shown = if info.PickZone then zone elseif mode == "rush" then Zones.List[5] else Zones.List[6]
		local foes = Enemies.ByZone[shown.Id]
		local boss = if mode == "tower" then foes[3] elseif mode == "raid" then raid.Boss else foes[#foes]
		local key = if mode == "arena" or mode == "afk" then mode else boss.Id
		if artKey ~= key then
			artKey = key
			view.show(if mode == "arena" then HeroModels.rig("assassin", "katana") elseif mode == "afk" then HeroModels.rig(data.Hero) else EnemyModels.rig(boss), 1.2);
			(art:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new(if mode == "raid" then raid.Color else shown.Color, C.Ink)
		end
		artName.Text = if mode == "dungeon" then Modes.DungeonNames[zone.Id] elseif mode == "raid" then `{raid.Name} Lv.{raid.Boss.Level}` elseif mode == "boss" then `{boss.Name} Lv.{math.floor(boss.Level * Modes.Difficulty[difficulty].Level)}` else info.Name
		local need = if mode == "raid" then raid.Level elseif info.PickZone then zone.Level else info.Level or 1
		local locked = data.Level < need
		create.set(if locked then "🔒 Requires Lv." .. need elseif mode ~= "afk" then "Create room" elseif Afk.Active then "Leave AFK" else "Enter the AFK Realm", if locked then C.Gray else C.Green)
	end

	Manager.register("Modes", window, function(arg)
		if type(arg) == "table" then
			mode = arg.Mode or mode
			zone = Zones.ById[arg.Zone] or zone
			raid = Raids.ById[arg.Raid] or raid
		end
		floor = nil
		refresh()
		task.spawn(function()
			while window.IsOpen do
				rooms()
				task.wait(2)
			end
		end)
	end)
end

return Window
