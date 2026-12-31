-- Bàn chế đồ: chọn vùng, chọn vũ khí riêng hoặc món trang bị của vùng, xem nguyên liệu đang có rồi chế. Công thức ở Config/Craft.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Craft = require(Shared.Config.Craft)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Gather = require(Shared.Config.Gather)
local Gear = require(Shared.Config.Gear)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local Stats = require(Shared.Config.Stats)
local Weapons = require(Shared.Config.Weapons)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Reveal = require(UI.Reveal)
local Source = require(UI.Source)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local ORANGE = Color3.fromRGB(222, 118, 40)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local ZONES, SIDE, GAP = 208, 270, 12 -- bề ngang cột vùng, cột chi tiết, khe giữa
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Craft", Title = "Crafting", Icon = "craft", Color = ORANGE, Width = 1090, Height = 600, Parent = Manager.Main })
	local content = window.Content
	local zone = Zones.List[1].Id
	local pick = Weapons.ByCraft[zone][1].Id -- id vũ khí hoặc id ô trang bị
	local grade = Craft.Gear[1]
	local refresh

	local function styleOf(): string
		return Heroes.ById[State.Data.Hero].Style
	end
	local function weaponRig(id: string)
		return function()
			local rig = GearModels.weapon(id, nil, styleOf())
			rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
			return rig
		end
	end
	-- Giá của món đang xem
	local function costOf(id: string)
		local def = Weapons.ById[id]
		return if def then Craft.weaponCost(def) else Craft.gearCost(zone, grade)
	end
	local function lines(cost)
		local data = State.Data
		local list = { { "🪙", "Coins", data.Coins, cost.Coins, C.Gold } }
		for _, entry in { { Craft.ore(zone), cost.Ore }, { Craft.gem(zone), cost.Gem }, { "core", cost.Core }, { Gather.WoodOf[zone], cost.Wood }, { Gather.StoneOf[zone], cost.Stone } } do
			local item = Items.ById[entry[1]]
			table.insert(list, { item.Icon, item.Name, data.Items[item.Id] or 0, entry[2], item.Color })
		end
		return list
	end
	local function enough(id: string): boolean
		for _, line in lines(costOf(id)) do
			if line[3] < line[4] then
				return false
			end
		end
		return true
	end

	-- 1. Vùng: tên, số quặng và đá quý đang có
	local column = new("Frame", { Size = UDim2.new(0, ZONES, 1, 0), Alpha = 1, Parent = content })
	local rows = {}
	for i, def in Zones.List do
		local row = new("TextButton", { Name = def.Id, Position = UDim2.fromScale(0, (i - 1) / #Zones.List), Size = UDim2.new(1, 0, 1 / #Zones.List, -8), Parent = column })
		local face = new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 11, Color = def.Color:Lerp(C.Ink, 0.62), Alpha = 0.1, Stroke = { 2.5, C.Gold, 0 }, Parent = row })
		Kit.text({ Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -20, 0, 24), Text = def.Name, TextSize = 17, TextColor3 = def.Color:Lerp(WHITE, 0.55), TextXAlignment = LEFT, Parent = face })
		local out = { Stroke = face:FindFirstChildOfClass("UIStroke") :: UIStroke }
		for k, id in { Craft.ore(def.Id), Craft.gem(def.Id) } do
			local x = 10 + (k - 1) * 96
			Kit.icon({ Id = "item/" .. id, Position = UDim2.fromOffset(x, 34), Size = UDim2.fromOffset(34, 34), Parent = face })
			out[k] = Kit.text({ Position = UDim2.fromOffset(x + 38, 36), Size = UDim2.fromOffset(56, 30), TextSize = 17, TextXAlignment = LEFT, Parent = face })
		end
		rows[def.Id] = out
		row.Activated:Connect(function()
			Sound.play("click")
			local second = zone ~= def.Id and Weapons.ByCraft[zone][2].Id == pick
			zone = def.Id
			-- giữ đúng loại món đang xem khi đổi vùng
			if Weapons.ById[pick] then
				pick = Weapons.ByCraft[zone][if second then 2 else 1].Id
			end
			refresh()
		end)
	end

	-- 2. Các món chế được ở vùng này
	local middle = Kit.inset({ Position = UDim2.fromOffset(ZONES + GAP, 0), Size = UDim2.new(1, -ZONES - SIDE - GAP * 2, 1, 0), Parent = content })
	local head = Kit.text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 22), Text = "CRAFT-ONLY WEAPONS", TextSize = 14, TextColor3 = C.Muted, TextXAlignment = LEFT, Parent = middle })
	head.Name = "WeaponHead"
	local blades = new("Frame", { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 176), Alpha = 1, Parent = middle })
	local setHead = Kit.text({ Position = UDim2.fromOffset(14, 214), Size = UDim2.new(1, -28, 0, 22), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = LEFT, Parent = middle })
	local pieces = new("Frame", { Position = UDim2.fromOffset(12, 238), Size = UDim2.new(1, -24, 1, -250), Alpha = 1, Parent = middle })
	local cards, built = {}, nil
	local function cell(parent, id: string, index: number, across: number, down: number, props)
		props.Parent = parent
		props.Position = UDim2.new(((index - 1) % across) / across, 3, ((index - 1) // across) / down, 3)
		props.Size = UDim2.new(1 / across, -6, 1 / down, -6)
		props.Callback = function()
			pick = id
			refresh()
		end
		local card = Kit.card(props)
		card.Root.Name = "Pick_" .. id
		cards[id] = card
	end
	local function build()
		local key = zone .. styleOf()
		if built == key then
			return
		end
		built = key
		Kit.clear(blades)
		Kit.clear(pieces)
		cards = {}
		for i, def in Weapons.ByCraft[zone] do
			cell(blades, def.Id, i, 2, 1, { Rarity = def.Rarity, Title = F.weaponName(def.Id, styleOf()), TextSize = 16, Rig = weaponRig(def.Id), Badge = "Lv." .. def.Level })
		end
		local set = Gear.SetById[Markets.ById[zone].Set]
		setHead.Text = `{set.Name:upper()} SET`
		for i, slot in Gear.Slots do
			cell(pieces, slot.Id, i, 3, 2, { Rarity = if grade.Odds.Rare then "Rare" else "Epic", Title = slot.Name, TextSize = 15, Rig = function()
				return GearModels.gear(set.Id, slot.Id)
			end })
		end
	end

	-- 3. Chi tiết và nguyên liệu
	local side = Kit.inset({ Position = UDim2.new(1, -SIDE, 0, 0), Size = UDim2.new(0, SIDE, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(112, 112), Corner = 1, Color = ORANGE, Alpha = 0.55, Parent = side })
	local big = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(134, 128), Spin = 0.8, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(6, 130), Size = UDim2.new(1, -12, 0, 26), TextSize = 19, Parent = side })
	local kind = Kit.text({ Position = UDim2.fromOffset(6, 155), Size = UDim2.new(1, -12, 0, 20), TextSize = 14, Parent = side })
	-- hai bậc chế trang bị
	local grades = {}
	for i, entry in Craft.Gear do
		grades[i] = Kit.button({ Name = "Grade_" .. entry.Id, Text = entry.Name, Color = C.Gray, Position = UDim2.new((i - 1) / 2, if i == 1 then 12 else 4, 0, 182), Size = UDim2.new(0.5, -16, 0, 36), TextSize = 14, Parent = side, Callback = function()
			grade = entry
			built = nil -- màu thẻ đổi theo bậc
			refresh()
		end })
	end
	local function line(y: number, size: number)
		return {
			Kit.text({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 20), TextSize = size, TextXAlignment = LEFT, Parent = side }),
			Kit.text({ Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 20), TextSize = size, TextXAlignment = RIGHT, Parent = side }),
		}
	end
	local facts = {}
	for i = 1, 3 do
		facts[i] = line(0, 15)
	end
	local needHead = Kit.text({ Position = UDim2.fromOffset(16, 292), Size = UDim2.new(1, -32, 0, 18), Text = "MATERIALS", TextSize = 12, TextColor3 = C.Muted, TextXAlignment = LEFT, Parent = side })
	needHead.Name = "NeedHead"
	local needs = {}
	for i = 1, 6 do
		needs[i] = line(310 + (i - 1) * 21, 15)
	end
	local hint = Kit.text({ Position = UDim2.fromOffset(14, 437), Size = UDim2.new(1, -28, 0, 18), TextSize = 13, TextWrapped = true, TextColor3 = C.Muted, Parent = side })
	local busy = false
	local make = Kit.button({ Name = "Craft", Text = "Craft", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -24, 0, 54), TextSize = 19, Parent = side, Callback = function()
		if busy or Reveal.Busy then
			return
		end
		local def = Weapons.ById[pick]
		if def and State.Data.Weapons[pick] then
			Manager.open("Gear", "Weapon")
			return
		end
		local here = Source.here()
		if not here or here.Id ~= zone then
			local _, _, go = Source.market(zone, "craft")
			go()
			return
		end
		busy = true
		local ok, result = Net.call("Craft", if def then "weapon" else "gear", pick, if def then nil else grade.Id)
		busy = false
		if ok then
			Reveal.play({ result })
		else
			Toast.result(false, result)
		end
	end })

	local shown
	function refresh()
		local data = State.Data
		build()
		for id, row in rows do
			row.Stroke.Enabled = id == zone
			row[1].Text = Format.number(data.Items[Craft.ore(id)] or 0)
			row[2].Text = Format.number(data.Items[Craft.gem(id)] or 0)
		end
		for id, card in cards do
			card.Selected.Visible = id == pick
			card.Mark.Text = if data.Weapons[id] then "✅" elseif enough(id) then "🔨" else ""
		end
		local def = Weapons.ById[pick]
		local set = Gear.SetById[Markets.ById[zone].Set]
		local key = if def then pick .. styleOf() else set.Id .. pick
		if shown ~= key then
			shown = key
			big.show(if def then weaponRig(pick)() else GearModels.gear(set.Id, pick))
		end
		for i, entry in Craft.Gear do
			grades[i].Root.Visible = def == nil
			grades[i].set(nil, if entry == grade then ORANGE else C.Gray)
		end
		-- ba dòng: chỉ số của vũ khí, hoặc tỉ lệ ra từng độ hiếm của trang bị
		local info = {}
		if def then
			glow.BackgroundColor3 = def.A
			name.Text = F.weaponName(pick, styleOf())
			kind.Text = `{Rarities[def.Rarity].Name} • Requires Lv.{def.Level}`
			kind.TextColor3 = Rarities[def.Rarity].Color
			info = {
				{ "⚔️ Damage", Format.number(F.weaponDamage(pick, 0)), C.Text },
				{ "⚡ Speed", def.Speed .. " hits/s", C.Text },
				{ "🎯 Targets", tostring(def.Targets), C.Text },
			}
		else
			local slot = Gear.SlotById[pick]
			glow.BackgroundColor3 = set.C
			name.Text = `{set.Name} {slot.Name}`
			kind.Text = `{Stats[slot.Main].Icon} Main stat: {Stats[slot.Main].Name}`
			kind.TextColor3 = C.Gold
			for _, id in Rarities.Order do
				if grade.Odds[id] then
					table.insert(info, { Rarities[id].Name, grade.Odds[id] .. "%", Rarities[id].Color })
				end
			end
		end
		for i, pair in facts do
			local y = (if def then 192 else 224) + (i - 1) * (if def then 26 else 21)
			for k, label in pair do
				label.Position = UDim2.fromOffset(16, y)
				label.Text, label.TextColor3 = info[i][k], if k == 1 or not def then info[i][3] else C.Gold
			end
		end
		local n = 0
		for _, item in lines(costOf(pick)) do
			if item[4] > 0 then
				n += 1
				needs[n][1].Text, needs[n][1].TextColor3 = item[1] .. " " .. item[2], item[5]:Lerp(WHITE, 0.35)
				needs[n][2].Text = `{Format.number(item[3])}/{Format.number(item[4])}`
				needs[n][2].TextColor3 = if item[3] >= item[4] then C.Green:Lerp(WHITE, 0.35) else C.Red:Lerp(WHITE, 0.25)
			end
		end
		for i, pair in needs do
			pair[1].Visible, pair[2].Visible = i <= n, i <= n
		end
		hint.Text = "Wood: chop trees. Stone: mines."
		local here = Source.here()
		if def and data.Weapons[pick] then
			make.set("Owned • Open Gear", C.Cyan)
		elseif not here or here.Id ~= zone then
			local text, color = Source.market(zone, "craft")
			make.set(text, color)
		else
			make.set("🔨 Craft", if enough(pick) then C.Green else C.Gray)
		end
	end

	-- chưa chế món nào: lần đầu nhặt quặng mỗi lượt chơi thì nhắc quặng dùng để làm gì
	local told = false
	Net.on("OreDrop", function(_, zoneId: string)
		if not told and State.Data.Counters.Crafted == 0 then
			told = true
			local ore = Items.ById[Craft.ore(zoneId)]
			Toast.show(`{ore.Icon} {ore.Name}! Craft weapons and gear at the {Markets.ById[zoneId].Name}`, "info")
		end
	end)

	Manager.links(window, "Craft", { { "Bag", "Items", "bag", Color3.fromRGB(206, 134, 78) }, { "Gear", "Gear", "gear", C.Cyan }, { "Craft", "Craft", "craft", ORANGE } })
	-- arg: { Zone, Id? }; không có thì mở vùng đang đứng chợ, hoặc vùng hợp cấp nhất
	Manager.register("Craft", window, function(arg)
		local market = Source.here()
		zone = if type(arg) == "table" and Zones.ById[arg.Zone] then arg.Zone elseif market then market.Id else F.topZone(State.Data.Level).Id
		pick = if type(arg) == "table" and arg.Id then arg.Id elseif Weapons.ById[pick] then Weapons.ByCraft[zone][1].Id else pick
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Items or roots.Coins or roots.Weapons or roots.Hero) then
			refresh()
		end
	end)
end

return Window
