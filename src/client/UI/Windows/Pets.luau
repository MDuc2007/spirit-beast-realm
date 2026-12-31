-- Túi pet: lưới bên trái, chi tiết 3D bên phải.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)
local Rarities = require(Shared.Config.Rarities)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Reveal = require(UI.Reveal)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Pets", Title = "Spirit Beasts", Icon = "pets", Color = C.Green, Width = 960, Height = 580, Parent = Manager.Main })
	local content = window.Content
	local selected: string? = nil
	local marking: any = nil -- chế độ thả hàng loạt

	local info = Kit.text({ Position = UDim2.fromOffset(350, -42), Size = UDim2.fromOffset(340, 32), TextSize = 18, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = content })
	local left = Kit.inset({ Size = UDim2.new(1, -306, 1, -58), Parent = content })
	local grid = Kit.grid({ Size = UDim2.fromScale(1, 1), Parent = left, Cell = UDim2.fromOffset(106, 124), Gap = UDim2.fromOffset(9, 11), Empty = "No pets yet. Hatch an egg in town!" })

	-- chi tiết
	local side = Kit.inset({ Position = UDim2.new(1, -292, 0, 0), Size = UDim2.new(0, 292, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(196, 196), Corner = 1, Color = C.Purple, Alpha = 0.6, Parent = side })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68), Corner = 1, Color = Color3.new(1, 1, 1), Alpha = 0.75, Parent = glow })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(216, 210), Spin = 0.6, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 214), Size = UDim2.new(1, -16, 0, 30), TextSize = 23, TextScaled = false, Parent = side })
	local rarity = Kit.text({ Position = UDim2.fromOffset(8, 242), Size = UDim2.new(1, -16, 0, 22), TextSize = 16, Parent = side })
	local xp = Kit.bar({ Position = UDim2.fromOffset(20, 270), Size = UDim2.new(1, -40, 0, 20), A = C.Cyan, B = C.Green, TextSize = 13, Parent = side })
	local stats = Kit.text({ Position = UDim2.fromOffset(12, 294), Size = UDim2.new(1, -24, 0, 40), TextSize = 16, TextColor3 = C.Gold, Parent = side })

	local function act(action: string)
		return function()
			if selected then
				Toast.result(Net.call(action, selected))
			end
		end
	end
	local equip = Kit.button({ Text = "Equip", Color = C.Green, Position = UDim2.fromOffset(16, 342), Size = UDim2.new(1, -32, 0, 46), Parent = side, Callback = act("EquipPet") })
	local fuse = Kit.button({
		Text = "Fuse", Color = C.Purple, Position = UDim2.fromOffset(16, 394), Size = UDim2.new(1, -32, 0, 44), TextSize = 18, Parent = side,
		Callback = function()
			if selected then
				local ok, result = Net.call("FusePet", selected)
				if ok then
					Reveal.play({ result })
				else
					Toast.show(result, "error")
				end
			end
		end,
	})
	local lock = Kit.button({ Text = "🔓 Lock", Color = C.Gray, Position = UDim2.fromOffset(16, 444), Size = UDim2.new(0.5, -21, 0, 42), TextSize = 16, Parent = side, Callback = act("LockPet") })
	Kit.button({
		Text = "🗑️ Release", Color = C.Red, Position = UDim2.new(0.5, 5, 0, 444), Size = UDim2.new(0.5, -21, 0, 42), TextSize = 16, Parent = side,
		Callback = function()
			if selected then
				Toast.result(Net.call("DeletePets", { selected }))
			end
		end,
	})

	-- hàng nút dưới
	local row = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -306, 0, 48), Alpha = 1, Parent = content })
	Kit.list(row, "x", 10)
	Kit.button({ Text = "⚡ Equip Best", Color = C.Orange, Size = UDim2.fromOffset(196, 48), TextSize = 18, LayoutOrder = 1, Parent = row, Callback = function()
		Toast.result(Net.call("EquipBestPets"))
	end })
	local refresh
	local mass
	local confirm = Kit.button({ Text = "Confirm release", Color = C.Red, Size = UDim2.fromOffset(180, 48), TextSize = 18, LayoutOrder = 3, Visible = false, Parent = row, Callback = function()
		local list = {}
		for uid in marking or {} do
			table.insert(list, uid)
		end
		marking = nil
		Toast.result(Net.call("DeletePets", list))
		refresh()
	end })
	mass = Kit.button({ Text = "Bulk release", Color = C.Gray, Size = UDim2.fromOffset(170, 48), TextSize = 18, LayoutOrder = 2, Parent = row, Callback = function()
		marking = if marking then nil else {}
		refresh()
	end })

	local shownKey
	local function detail()
		local data = State.Data
		local pet = selected and data.Pets[selected]
		if not pet then
			selected = nil
			for uid in data.Pets do
				if table.find(data.Equipped, uid) or not selected then
					selected = uid
				end
			end
			pet = selected and data.Pets[selected]
		end
		for _, child in side:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = pet ~= nil
			end
		end
		if not pet then
			return
		end
		local def = Pets.ById[pet.Id]
		local r = Rarities[def.Rarity]
		local key = pet.Id .. pet.Tier
		if shownKey ~= key then
			shownKey = key
			view.show(PetModels.rig(pet.Id, pet.Tier))
		end
		glow.BackgroundColor3 = r.Color
		name.Text = F.petName(pet)
		rarity.Text = r.Name .. (if pet.Tier > 0 then " • " .. Pets.Tiers[pet.Tier].Name else "")
		rarity.TextColor3 = r.Color
		if pet.Lv >= Game.PetMaxLevel then
			xp.set(1, "Max level")
		else
			local need = F.petXpForLevel(pet.Lv, def.Rarity)
			xp.set(pet.Xp / need, `Level {pet.Lv}  •  {Format.number(pet.Xp)}/{Format.number(need)}`)
		end
		local power = F.petPower(pet)
		stats.Text = string.format("⚔️ +%.1f%% damage\n🪙 +%.1f%% coins", power, power / 2)
		local on = table.find(data.Equipped, selected :: string) ~= nil
		equip.set(if on then "Unequip" else "Equip", if on then C.Orange else C.Green)
		local same = 0
		for _, other in data.Pets do
			if other.Id == pet.Id and other.Tier == pet.Tier then
				same += 1
			end
		end
		fuse.set(if pet.Tier >= Pets.MaxTier then "Max tier" else `✨ Fuse ({math.min(same, Game.FuseCount)}/{Game.FuseCount})`, if same >= Game.FuseCount and pet.Tier < Pets.MaxTier then C.Purple else C.Gray)
		lock.set(if pet.Locked then "🔒 Unlock" else "🔓 Lock")
	end

	function refresh()
		local data = State.Data
		local list, total = {}, 0
		for uid, pet in data.Pets do
			total += 1
			table.insert(list, { Uid = uid, Pet = pet, On = table.find(data.Equipped, uid) ~= nil, Power = F.petPower(pet) })
		end
		table.sort(list, function(a, b)
			if a.On ~= b.On then
				return a.On
			elseif a.Power ~= b.Power then
				return a.Power > b.Power
			end
			return a.Uid < b.Uid
		end)
		local items = {}
		for i, entry in list do
			local uid, pet = entry.Uid, entry.Pet
			table.insert(items, {
				Key = uid .. pet.Tier, Order = i,
				Make = function(parent)
					return Kit.card({
						Rarity = Pets.ById[pet.Id].Rarity, Title = F.petName(pet), Lazy = true, Parent = parent,
						Rig = function()
							return PetModels.rig(pet.Id, pet.Tier)
						end,
						Callback = function()
							if marking then
								marking[uid] = if marking[uid] then nil else true
							else
								selected = uid
							end
							refresh()
						end,
					})
				end,
				Update = function(card)
					card.Badge.Text = "Lv." .. pet.Lv
					card.Mark.Text = (if entry.On then "✅" else "") .. (if pet.Locked then "🔒" else "")
					card.Selected.Visible = if marking then marking[uid] == true else uid == selected
				end,
			})
		end
		info.Text = `🎒 {total}/{data.PetStorage}     🐾 Equipped {#data.Equipped}/{data.PetSlots}`
		mass.set(if marking then "Cancel" else "Bulk release")
		confirm.Root.Visible = marking ~= nil
		detail()
		grid.set(items)
	end

	Manager.register("Pets", window, refresh, function()
		marking = nil
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Pets or roots.Equipped or roots.PetSlots) then
			refresh()
		end
	end)
end

return Window
