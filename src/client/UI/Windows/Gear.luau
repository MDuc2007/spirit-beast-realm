-- Trang bị, phụ kiện và vũ khí: nhân vật mặc đồ, túi đồ, chi tiết + nâng cấp.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Gear = require(Shared.Config.Gear)
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local Stats = require(Shared.Config.Stats)
local Upgrade = require(Shared.Config.Upgrade)
local Weapons = require(Shared.Config.Weapons)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Burst = require(UI.Burst)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Source = require(UI.Source)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local Window = {}

local function amount(stat: string, value: number): string
	return if stat == "Defense" then string.format("+%.0f", value) else string.format("+%.1f%%", value)
end

function Window.start()
	local window = Kit.window({ Name = "Gear", Title = "Gear", Icon = "gear", Color = C.Cyan, Width = 1090, Height = 600, Parent = Manager.Main })
	local content = window.Content
	local selected: string? = nil
	local filter = "All" -- "Weapon": đang xem vũ khí thay vì trang bị
	local blade = "wood" -- vũ khí đang chọn
	local refresh

	local function styleOf(): string
		return Heroes.ById[State.Data.Hero].Style
	end
	local function bladeRig(id: string)
		return function()
			local rig = GearModels.weapon(id, nil, styleOf())
			rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
			return rig
		end
	end

	-- 1. Nhân vật
	local doll = Kit.inset({ Size = UDim2.new(0, 282, 1, 0), Parent = content })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(150, 214), Corner = 1, Color = C.Cyan, Alpha = 0.75, Parent = doll })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(170, 288), Spin = 0.5, Parent = doll })
	local slots = {}
	for i, slot in Gear.Slots do
		local right = i > 3
		local box = new("TextButton", { Position = UDim2.new(if right then 1 else 0, if right then -78 else 12, 0, 12 + ((i - 1) % 3) * 96), Size = UDim2.fromOffset(66, 84), Parent = doll })
		local face = new("Frame", { Size = UDim2.fromOffset(66, 66), Corner = 10, Color = C.Ink, Alpha = 0.2, Stroke = { 2, C.Line, 0.5 }, Parent = box })
		local icon = Kit.text({ Size = UDim2.fromScale(1, 1), Text = slot.Icon, TextSize = 30, TextTransparency = 0.45, Outline = false, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(-10, 66), Size = UDim2.new(1, 20, 0, 18), Text = slot.Name, TextSize = 13, TextColor3 = C.Muted, Parent = box })
		local lv = Kit.text({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -1), Size = UDim2.fromOffset(50, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4, Parent = face })
		slots[slot.Id] = { Face = face, Icon = icon, Lv = lv, View = nil }
		box.Activated:Connect(function()
			selected = State.Data.Worn[slot.Id] or selected
			filter = slot.Id
			refresh()
		end)
	end
	-- vũ khí đang cầm: bấm để xem và nâng cấp
	local strip = new("TextButton", { Position = UDim2.fromOffset(12, 298), Size = UDim2.new(1, -24, 0, 50), Parent = doll })
	local stripFace = new("Frame", { Size = UDim2.fromScale(1, 1), Corner = 10, Color = C.Ink, Alpha = 0.2, Stroke = { 2, C.Line, 0 }, Parent = strip })
	local stripView = Kit.viewport({ Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(46, 46), Parent = stripFace })
	local stripName = Kit.text({ Position = UDim2.fromOffset(56, 4), Size = UDim2.new(1, -62, 0, 22), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = stripFace })
	local stripSub = Kit.text({ Position = UDim2.fromOffset(56, 25), Size = UDim2.new(1, -62, 0, 20), TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = stripFace })
	strip.Activated:Connect(function()
		Sound.play("click")
		filter, blade = "Weapon", State.Data.Weapon
		refresh()
	end)
	local setInfo = Kit.text({ Position = UDim2.fromOffset(12, 354), Size = UDim2.new(1, -24, 0, 100), TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.Muted, Parent = doll })
	Kit.button({ Text = "⚡ Equip Best", Color = C.Orange, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.new(1, -28, 0, 46), TextSize = 18, Parent = doll, Callback = function()
		Toast.result(Net.call("WearBest"))
	end })

	-- 2. Túi
	local middle = Kit.inset({ Position = UDim2.fromOffset(296, 44), Size = UDim2.new(0, 468, 1, -100), Parent = content })
	local grid = Kit.grid({ Size = UDim2.fromScale(1, 1), Parent = middle, Cell = UDim2.fromOffset(101, 118), Gap = UDim2.fromOffset(9, 11), Empty = "No gear yet. Defeat monsters or forge some in Summon!" })
	local filterRow = new("Frame", { Position = UDim2.fromOffset(296, 0), Size = UDim2.fromOffset(468, 36), Alpha = 1, Parent = content })
	Kit.list(filterRow, "x", 7)
	local filters = {}
	for i, item in { { "All", "All" }, { "Weapon", "⚔️" }, { "Head", "🪖" }, { "Body", "🛡️" }, { "Boots", "🥾" }, { "Ring", "💍" }, { "Neck", "📿" }, { "Back", "🪽" } } do
		filters[item[1]] = Kit.button({ Text = item[2], Color = C.Gray, Size = UDim2.fromOffset(if i == 1 then 62 else 51, 36), TextSize = 16, Corner = 12, Depth = 4, LayoutOrder = i, Parent = filterRow, Callback = function()
			filter = item[1]
			refresh()
		end })
	end
	local count = Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 300, 1, -8), Size = UDim2.fromOffset(200, 32), TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = content })
	Kit.button({ Text = "♻️ Salvage up to Rare", Color = C.Red, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 510, 1, 0), Size = UDim2.fromOffset(254, 46), TextSize = 17, Parent = content, Callback = function()
		local list = {}
		for uid, gear in State.Data.Gear do
			if Rarities[gear.Rarity].Rank <= 3 and State.Data.Worn[gear.Slot] ~= uid and not gear.Locked and gear.Lv == 0 then
				table.insert(list, uid)
			end
		end
		if #list == 0 then
			Toast.show("Nothing to salvage", "info")
		else
			Toast.result(Net.call("SalvageGear", list))
		end
	end })

	-- 3. Chi tiết
	local side = Kit.inset({ Position = UDim2.new(1, -266, 0, 0), Size = UDim2.new(0, 266, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(130, 130), Corner = 1, Color = C.Cyan, Alpha = 0.55, Parent = side })
	local big = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(150, 146), Spin = 0.8, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(6, 150), Size = UDim2.new(1, -12, 0, 26), TextSize = 19, Parent = side })
	local rarity = Kit.text({ Position = UDim2.fromOffset(6, 174), Size = UDim2.new(1, -12, 0, 20), TextSize = 14, Parent = side })
	local main = Kit.text({ Position = UDim2.fromOffset(16, 200), Size = UDim2.new(1, -32, 0, 26), TextSize = 19, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = side })
	local subs = Kit.text({ Position = UDim2.fromOffset(16, 228), Size = UDim2.new(1, -32, 0, 86), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = side })
	local cost = Kit.text({ Position = UDim2.fromOffset(8, 316), Size = UDim2.new(1, -16, 0, 22), TextSize = 15, Parent = side })
	-- chớp sáng và số cấp nảy lên ở khung bên phải
	local SPOT = UDim2.new(0.5, 0, 0, 78)
	local function celebrate(color: Color3, level: number, grand: boolean)
		Sound.play(if grand then "level" else "reveal", 1 + level * 0.02)
		Burst.upgrade(side, color, "+" .. level, SPOT, grand)
	end
	local function act(action: string, sound: string?)
		return function()
			if filter == "Weapon" then
				return
			end
			if selected then
				local ok, message = Net.call(action, if action == "SalvageGear" then { selected } else selected)
				if ok and sound then
					Sound.play(sound)
				end
				Toast.result(ok, message)
			end
		end
	end
	local function upgrade()
		if filter == "Weapon" then
			local id = blade
			local ok, result = Net.call("UpgradeWeapon", id)
			if ok then
				celebrate(Weapons.ById[id].A, result, table.find(Weapons.Glow, result) ~= nil)
			else
				Toast.result(ok, result)
			end
		elseif selected then
			local gear = State.Data.Gear[selected]
			local level = gear.Lv + 1
			local ok, message = Net.call("EnhanceGear", selected)
			if ok then
				celebrate(Rarities[gear.Rarity].Color, level, level == Gear.MaxLevel)
			else
				Toast.result(ok, message)
			end
		end
	end
	-- ô nguyên liệu: hình món, số đang có / số cần, đỏ khi thiếu; rê hoặc chạm để xem tên và chỗ kiếm
	local needs = {}
	for i = 1, 6 do
		local cell = new("TextButton", { Name = "Need" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(14 + (i - 1) % 3 * 80, 340 + (i - 1) // 3 * 25), Size = UDim2.fromOffset(77, 23), Color = C.Ink, Corner = 6, Parent = side })
		local text = Kit.text({ Size = UDim2.new(1, -6, 1, 0), Position = UDim2.fromOffset(3, 0), TextSize = 13, Parent = cell })
		local need = { Root = cell, Text = text, Id = nil :: string? }
		cell.Activated:Connect(function()
			local item = need.Id and Items.ById[need.Id]
			if item then
				Toast.show(`{item.Icon} {item.Name}: {item.Source or item.Desc}`, "info")
			end
		end)
		needs[i] = need
	end
	local enhance = Kit.button({ Name = "Enhance", Text = "Upgrade", Color = C.Purple, Position = UDim2.fromOffset(14, 392), Size = UDim2.new(1, -28, 0, 36), TextSize = 16, Parent = side, Callback = upgrade })
	local function price(level: number, plan)
		local data = State.Data
		local ok = data.Coins >= plan.Coins
		cost.Text = `Upgrade to +{level + 1}   🪙 {Format.number(plan.Coins)}`
		cost.TextColor3 = if ok then C.Text else C.Red
		for i, need in needs do
			local entry = plan.Items[i]
			need.Root.Visible, need.Id = entry ~= nil, entry and entry[1]
			if entry then
				local have = data.Items[entry[1]] or 0
				need.Text.Text = `{Items.ById[entry[1]].Icon} {Format.number(have)}/{entry[2]}`
				need.Text.TextColor3 = if have >= entry[2] then C.Text else C.Red
				ok = ok and have >= entry[2]
			end
		end
		enhance.set("⬆️ Upgrade", if ok then C.Purple else C.Gray)
	end
	local function free()
		for _, need in needs do
			need.Root.Visible = false
		end
	end
	local wear = Kit.button({ Text = "Equip", Color = C.Green, Position = UDim2.fromOffset(14, 430), Size = UDim2.new(1, -28, 0, 42), Parent = side, Callback = function()
		if filter ~= "Weapon" then
			act("WearGear")()
			return
		end
		local def = Weapons.ById[blade]
		local _, _, go = Source.weapon(def)
		if State.Data.Weapons[blade] then
			Toast.result(Net.call("BuyWeapon", blade)) -- đã có thì đây là lệnh cầm vũ khí
		elseif go then
			go()
		else
			Manager.open("Shop", "weapon")
		end
	end })
	local lock = Kit.button({ Text = "🔓", Color = C.Gray, Position = UDim2.fromOffset(14, 477), Size = UDim2.new(0.5, -19, 0, 38), TextSize = 16, Parent = side, Callback = act("LockGear") })
	local scrap = Kit.button({ Text = "♻️ Salvage", Color = C.Red, Position = UDim2.new(0.5, 5, 0, 477), Size = UDim2.new(0.5, -19, 0, 38), TextSize = 14, Parent = side, Callback = act("SalvageGear") })

	local heroKey, bigKey, stripKey
	-- Chi tiết vũ khí: sát thương trước và sau khi nâng, giá, chỗ kiếm nếu chưa có
	local function weaponDetail()
		local data, def = State.Data, Weapons.ById[blade]
		local owned, level = data.Weapons[blade] == true, F.weaponLevel(data, blade)
		local r, style = Rarities[def.Rarity], styleOf()
		for _, child in side:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = true
			end
		end
		lock.Root.Visible, scrap.Root.Visible = false, false
		local key = "w" .. blade .. style
		if bigKey ~= key then
			bigKey = key
			big.show(bladeRig(blade)())
		end
		glow.BackgroundColor3 = def.A
		name.Text = F.weaponName(blade, style) .. (if level > 0 then " +" .. level else "")
		rarity.Text = `{r.Name} • Requires Lv.{def.Level}`
		rarity.TextColor3 = r.Color
		local damage = F.weaponDamage(blade, level)
		local max = level >= Weapons.MaxLevel
		main.Text = `⚔️ {Format.number(damage)}` .. (if owned and not max then ` → {Format.number(F.weaponDamage(blade, level + 1))}` else "")
		subs.Text = `⚡ {def.Speed} hits/s\n🎯 {def.Targets} targets\n✨ Glow at +{table.concat(Weapons.Glow, ", +")}`
		enhance.Root.Visible = owned
		free()
		cost.TextColor3 = C.Text
		if not owned then
			local text, color = Source.weapon(def)
			cost.Text = if def.Craft then "Craft-only weapon" elseif def.Boss then "Rare boss drop" elseif def.Raid then "Raid drop" elseif def.Floor then "First clear reward" elseif def.Quest then "Story quest reward" else "Sold in the Shop"
			wear.set(text or "🪙 " .. Format.number(def.Cost), color or C.Green)
			return
		end
		if max then
			cost.Text = "Fully upgraded"
			enhance.set("Max", C.Gray)
		else
			price(level, Upgrade.weapon(blade, level))
		end
		if data.Weapon == blade then
			wear.set("Equipped", C.Gray)
		else
			wear.set(if data.Level < def.Level then "🔒 Requires Lv." .. def.Level else "Equip", if data.Level < def.Level then C.Gray else C.Green)
		end
	end

	local function weaponCards()
		local data, style, items = State.Data, styleOf(), {}
		for i, def in Weapons.List do
			local id = def.Id
			local owned = data.Weapons[id] == true
			table.insert(items, {
				Key = "w" .. id .. style, Order = (if data.Weapon == id then 0 elseif owned then 100 else 200) + i,
				Make = function(parent)
					local card = Kit.card({ Rarity = def.Rarity, Title = F.weaponName(id, style), TextSize = 12, Lazy = true, Parent = parent, Rig = bladeRig(id), Callback = function()
						blade = id
						refresh()
					end })
					card.Title.Size = UDim2.new(1, -6, 0, 32)
					card.Veil = new("Frame", { Size = UDim2.fromScale(1, 1), Color = C.Ink, Alpha = 0.42, Corner = 9, ZIndex = 4, Parent = card.Face })
					return card
				end,
				Update = function(card)
					local level = F.weaponLevel(data, id)
					card.Badge.Text = if level > 0 then "+" .. level elseif owned then "" elseif def.Boss then "👑" elseif def.Craft then "🔨" elseif def.Raid then "🐲" elseif def.Floor then "🗼" elseif def.Quest then "📜" else "🪙"
					card.Mark.Text = if data.Weapon == id then "✅" elseif owned then "" else "🔒"
					card.Selected.Visible = id == blade
					card.Veil.Visible = not owned
				end,
			})
		end
		return items
	end

	local function detail()
		local data = State.Data
		local gear = selected and data.Gear[selected]
		if not gear then
			selected = nil
			for _, uid in data.Worn do
				selected = uid
			end
			selected = selected or next(data.Gear)
			gear = selected and data.Gear[selected]
		end
		for _, child in side:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = gear ~= nil and child.Name ~= "Ring"
			end
		end
		if not gear then
			return
		end
		local r = Rarities[gear.Rarity]
		local key = gear.Set .. gear.Slot
		if bigKey ~= key then
			bigKey = key
			big.show(GearModels.gear(gear.Set, gear.Slot))
		end
		glow.BackgroundColor3 = r.Color
		name.Text = F.gearName(gear) .. (if gear.Lv > 0 then " +" .. gear.Lv else "")
		rarity.Text = `{r.Name} • {if Gear.SlotById[gear.Slot].Accessory then "Accessory" else "Gear"} • {F.gearScore(gear)} pts`
		rarity.TextColor3 = r.Color
		local stat, value = F.gearMain(gear)
		main.Text = `{Stats[stat].Icon} {Stats[stat].Name} {amount(stat, value)}`
		local lines = {}
		for _, sub in gear.Subs do
			table.insert(lines, `{Stats[sub[1]].Icon} {Stats[sub[1]].Name} {amount(sub[1], sub[2])}`)
		end
		subs.Text = if #lines > 0 then table.concat(lines, "\n") else "No bonus stats"
		free()
		cost.TextColor3 = C.Text
		if gear.Lv >= Gear.MaxLevel then
			cost.Text = "Fully upgraded"
			enhance.set("Max", C.Gray)
		else
			price(gear.Lv, Upgrade.gear(gear))
		end
		local on = data.Worn[gear.Slot] == selected
		wear.set(if on then "Unequip" else "Equip", if on then C.Orange else C.Green)
		lock.set(if gear.Locked then "🔒 Unlock" else "🔓 Lock")
	end

	function refresh()
		local data = State.Data
		for id, button in filters do
			button.set(nil, if id == filter then C.Cyan else C.Gray)
		end
		local back = data.Worn.Back and data.Gear[data.Worn.Back]
		local key = data.Hero .. data.Weapon .. (if back then back.Set else "")
		if heroKey ~= key then
			heroKey = key
			view.show(HeroModels.rig(data.Hero, data.Weapon, if back then back.Set else nil), 1.32)
		end
		for id, slot in slots do
			local gear = data.Worn[id] and data.Gear[data.Worn[id]]
			local gearKey = if gear then gear.Set .. gear.Rarity else ""
			if slot.Key ~= gearKey then
				slot.Key = gearKey
				if slot.View then
					slot.View.Frame:Destroy()
					slot.View = nil
				end
				local stroke = slot.Face:FindFirstChildOfClass("UIStroke")
				slot.Icon.Visible = gear == nil
				stroke.Color = if gear then Rarities[gear.Rarity].Color else C.Line
				slot.Face.BackgroundColor3 = if gear then Rarities[gear.Rarity].Dark else C.Ink
				if gear then
					slot.View = Kit.viewport({ Parent = slot.Face, ZIndex = 2 })
					slot.View.show(GearModels.gear(gear.Set, id))
				end
			end
			slot.Lv.Text = if gear and gear.Lv > 0 then "+" .. gear.Lv else ""
		end
		local held = Weapons.ById[data.Weapon]
		local level = F.weaponLevel(data)
		if stripKey ~= data.Weapon .. styleOf() then
			stripKey = data.Weapon .. styleOf()
			stripView.show(bladeRig(data.Weapon)());
			(stripFace:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Rarities[held.Rarity].Color
		end
		stripName.Text = F.weaponName(data.Weapon, styleOf()) .. (if level > 0 then " +" .. level else "")
		stripSub.Text = `⚔️ {Format.number(F.weaponDamage(data.Weapon, level))}   ` .. (if level < Weapons.MaxLevel then "Tap to upgrade" else "Max level")
		local lines = {}
		for setId, n in F.setCounts(data) do
			if n >= 2 then
				local set = Gear.SetById[setId]
				local function describe(bonus)
					local parts = {}
					for stat, value in bonus do
						table.insert(parts, `{Stats[stat].Name} {amount(stat, value)}`)
					end
					return table.concat(parts, ", ")
				end
				table.insert(lines, `{set.Name} Set ({n}/6)\n{if n >= 3 then "✅" else "⬜"} 3 pieces: {describe(set.Bonus3)}\n{if n >= 6 then "✅" else "⬜"} 6 pieces: {describe(set.Bonus6)}`)
			end
		end
		setInfo.Text = if #lines > 0 then table.concat(lines, "\n") else "Wear 3 or 6 pieces of the same set to activate its set bonus."

		local list, total = {}, 0
		for uid, gear in data.Gear do
			total += 1
			if filter == "All" or gear.Slot == filter then
				table.insert(list, { Uid = uid, Gear = gear, On = data.Worn[gear.Slot] == uid, Score = F.gearScore(gear) })
			end
		end
		table.sort(list, function(a, b)
			if a.On ~= b.On then
				return a.On
			elseif a.Score ~= b.Score then
				return a.Score > b.Score
			end
			return a.Uid < b.Uid
		end)
		local items = {}
		for i, entry in list do
			local uid, gear = entry.Uid, entry.Gear
			table.insert(items, {
				Key = uid, Order = i,
				Make = function(parent)
					local card = Kit.card({
						Rarity = gear.Rarity, Title = F.gearName(gear), TextSize = 12, Lazy = true, Parent = parent,
						Rig = function()
							return GearModels.gear(gear.Set, gear.Slot)
						end,
						Callback = function()
							selected = uid
							refresh()
						end,
					})
					card.Title.Size = UDim2.new(1, -6, 0, 32)
					return card
				end,
				Update = function(card)
					card.Badge.Text = if gear.Lv > 0 then "+" .. gear.Lv else ""
					card.Mark.Text = (if entry.On then "✅" else "") .. (if gear.Locked then "🔒" else "")
					card.Selected.Visible = uid == selected
				end,
			})
		end
		count.Text = `🎒 {total}/{Gear.MaxStorage}   💠 {data.Items.stone or 0}   🔮 {data.Items.core or 0}`
		if filter == "Weapon" then
			weaponDetail()
			grid.set(weaponCards())
		else
			detail()
			grid.set(items)
		end
	end

	Manager.links(window, "Gear", { { "Heroes", "Heroes", "heroes", C.Orange }, { "Bag", "Items", "bag", Color3.fromRGB(206, 134, 78) }, { "Gear", "Gear", "gear", C.Cyan }, { "Craft", "Craft", "craft", Color3.fromRGB(222, 118, 40) } })
	-- arg "Weapon": mở thẳng phần vũ khí
	Manager.register("Gear", window, function(arg)
		if arg == "Weapon" then
			filter, blade = "Weapon", State.Data.Weapon
		end
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Gear or roots.Worn or roots.Items or roots.Hero or roots.Weapon or roots.Weapons or roots.WeaponLv or roots.Coins) then
			refresh()
		end
	end)
end

return Window
