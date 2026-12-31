-- Trao đổi giữa hai người chơi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local GearModels = require(Shared.Models.GearModels)
local Net = require(Shared.Net)
local PetModels = require(Shared.Models.PetModels)
local Pets = require(Shared.Config.Pets)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local BLUE = Color3.fromRGB(84, 132, 255)
local Window = {}

local function thing(bag: string, item)
	if bag == "Pets" then
		return Pets.ById[item.Id].Rarity, F.petName(item), "Lv." .. item.Lv, function()
			return PetModels.rig(item.Id, item.Tier)
		end
	end
	return item.Rarity, F.gearName(item), if item.Lv > 0 then "+" .. item.Lv else "", function()
		return GearModels.gear(item.Set, item.Slot)
	end
end

function Window.start()
	local window = Kit.window({ Name = "Trade", Title = "Trade", Icon = "trade", Color = BLUE, Width = 1040, Height = 620, Parent = Manager.Main })
	local content = window.Content
	local state: any = nil
	local bag = "Pets"
	local receivedAt = 0

	-- ===== Màn chọn người =====
	local lobby = Kit.inset({ Size = UDim2.fromScale(1, 1), Parent = content })
	Kit.text({ Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 0, 30), Text = `Pick a player to trade with (both must be level {Game.TradeMinLevel}+)`, TextSize = 18, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = lobby })
	local people = new("ScrollingFrame", { Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -28, 1, -62), Alpha = 1, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 6, 12, 6, 6 }, Parent = lobby })
	Kit.list(people, "y", 10)
	local alone = Kit.text({ Position = UDim2.fromScale(0, 0.4), Size = UDim2.new(1, 0, 0, 40), Text = "No other players in this server yet", TextSize = 20, TextColor3 = C.Muted, Parent = lobby })
	local function listPeople()
		Kit.clear(people)
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= Players.LocalPlayer then
				n += 1
				local row = new("Frame", { Size = UDim2.new(1, 0, 0, 72), Corner = 18, Grad = { C.Raised, C.Deep, 90 }, Stroke = { 2.5, BLUE, 0.2 }, Parent = people })
				new("ImageLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(56, 56), Corner = 1, Color = C.Base, Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, other.UserId)}&w=100&h=100`, Parent = row })
				Kit.text({ Position = UDim2.fromOffset(82, 10), Size = UDim2.new(1, -280, 0, 28), Text = other.DisplayName, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
				Kit.text({ Position = UDim2.fromOffset(82, 38), Size = UDim2.new(1, -280, 0, 22), Text = "Level " .. (other:GetAttribute("Level") or "?"), TextSize = 16, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
				Kit.button({ Text = "Request trade", Color = C.Green, Position = UDim2.new(1, -186, 0, 12), Size = UDim2.fromOffset(172, 48), TextSize = 18, Parent = row, Callback = function()
					Toast.result(Net.call("TradeRequest", other.UserId))
				end })
			end
		end
		alone.Visible = n == 0
	end

	-- ===== Phòng trao đổi =====
	local room = new("Frame", { Size = UDim2.fromScale(1, 1), Alpha = 1, Visible = false, Parent = content })
	local function column(x: UDim, title: string)
		local panel = Kit.inset({ Position = UDim2.new(x.Scale, x.Offset, 0, 0), Size = UDim2.new(0.5, -8, 0, 268), Parent = room })
		local name = Kit.text({ Position = UDim2.fromOffset(16, 6), Size = UDim2.new(0.6, 0, 0, 30), Text = title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
		local status = Kit.text({ Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.5, -16, 0, 30), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
		local cells = new("Frame", { Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 0, 178), Alpha = 1, Parent = panel })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(108, 84), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cells })
		return { Panel = panel, Name = name, Status = status, Cells = cells }
	end
	local mine, theirs = column(UDim.new(0, 0), "You give"), column(UDim.new(0.5, 8), "You get")
	Kit.text({ Position = UDim2.fromOffset(16, 224), Size = UDim2.fromOffset(34, 34), Text = "💎", TextSize = 24, Outline = false, Parent = mine.Panel })
	local gems = new("TextBox", { Position = UDim2.fromOffset(54, 224), Size = UDim2.new(1, -70, 0, 34), Corner = 12, Color = C.Ink, Stroke = { 2, C.Cyan, 0.3, Border = true }, TextSize = 18, Text = "0", PlaceholderText = "Enter gem amount", ClearTextOnFocus = true, Parent = mine.Panel })
	gems.FocusLost:Connect(function()
		local n = tonumber((gems.Text:gsub("%D", ""))) or 0
		local ok, message = Net.call("TradeGems", n)
		if not ok then
			Toast.show(message, "error")
		end
	end)
	local theirGems = Kit.text({ Position = UDim2.fromOffset(16, 224), Size = UDim2.new(1, -32, 0, 34), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Parent = theirs.Panel })

	local bagPanel = Kit.inset({ Position = UDim2.fromOffset(0, 280), Size = UDim2.new(1, -262, 1, -280), Parent = room })
	local grid = Kit.grid({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -46), Parent = bagPanel, Cell = UDim2.fromOffset(94, 104), Gap = UDim2.fromOffset(9, 10), Empty = "Nothing you can trade" })
	local tabs
	local warnBox = Kit.inset({ Position = UDim2.new(1, -250, 0, 280), Size = UDim2.new(0, 250, 1, -280), Parent = room })
	local hint = Kit.text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 94), TextSize = 15, TextWrapped = true, TextColor3 = C.Muted, Parent = warnBox })
	local ready = Kit.button({ Text = "Ready", Color = C.Green, Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 0, 56), TextSize = 21, Parent = warnBox, Callback = function()
		if state then
			local ok, message = Net.call(if state.Phase == "confirm" then "TradeConfirm" else "TradeReady")
			if not ok then
				Toast.show(message, "error")
			end
		end
	end })
	Kit.button({ Text = "Cancel trade", Color = C.Red, Position = UDim2.fromOffset(12, 172), Size = UDim2.new(1, -24, 0, 44), TextSize = 17, Parent = warnBox, Callback = function()
		Net.call("TradeCancel")
	end })

	local function toggle(item)
		return function()
			local ok, message = Net.call("TradeToggle", item.Bag, item.Uid)
			if not ok then
				Toast.show(message, "error")
			end
		end
	end
	local function fill(target, offer, own: boolean)
		Kit.clear(target.Cells)
		for i = 1, Game.TradeMaxPets do
			local item = offer.Items[i]
			if item then
				local rarity, name, badge, rig = thing(item.Bag, item.Data)
				local card = Kit.card({ Rarity = rarity, Title = name, TextSize = 12, Badge = badge, Rig = rig, LayoutOrder = i, Parent = target.Cells, Callback = if own then toggle(item) else nil })
				card.Title.TextWrapped = false
				card.Title.TextTruncate = Enum.TextTruncate.AtEnd
			else
				new("Frame", { Color = C.Ink, Alpha = 0.6, Corner = 14, Stroke = { 2, C.Line, 0.7 }, LayoutOrder = i, Parent = target.Cells })
			end
		end
		local done = offer.Confirmed or (state.Phase == "offer" and offer.Ready)
		target.Status.Text = if offer.Confirmed then "✅ Confirmed" elseif offer.Ready then "👍 Ready" else "⏳ Choosing"
		target.Status.TextColor3 = if done then C.Green else C.Muted
		local stroke = target.Panel:FindFirstChildOfClass("UIStroke")
		stroke.Color = if offer.Ready then C.Green else C.Line
		stroke.Transparency = if offer.Ready then 0 else 0.65
		stroke.Thickness = if offer.Ready then 4 else 2
	end

	local function bagItems()
		local data = State.Data
		local list = {}
		for uid, item in data[bag] do
			local using = if bag == "Pets" then table.find(data.Equipped, uid) ~= nil else data.Worn[item.Slot] == uid
			if not using and not item.Locked then
				table.insert(list, { Uid = uid, Item = item, Score = if bag == "Pets" then F.petPower(item) else F.gearScore(item) })
			end
		end
		table.sort(list, function(a, b)
			if a.Score ~= b.Score then
				return a.Score > b.Score
			end
			return a.Uid < b.Uid
		end)
		local offered = {}
		for _, item in state.Mine.Items do
			offered[item.Uid] = true
		end
		local items = {}
		for i, entry in list do
			local rarity, name, badge, rig = thing(bag, entry.Item)
			table.insert(items, {
				Key = bag .. entry.Uid, Order = i,
				Make = function(parent)
					return Kit.card({ Rarity = rarity, Title = name, TextSize = 11, Badge = badge, Rig = rig, Lazy = true, Parent = parent, Callback = toggle({ Bag = bag, Uid = entry.Uid }) })
				end,
				Update = function(card)
					card.Selected.Visible = offered[entry.Uid] == true
				end,
			})
		end
		grid.set(items)
	end
	tabs = Kit.tabs({
		Items = { { "Pets", "Pets", C.Green, "pets" }, { "Gear", "Gear", C.Cyan, "gear" } }, Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(12, 6), Width = 210, TextSize = 15, Parent = bagPanel,
		Callback = function(id)
			bag = id
			if state then
				bagItems()
			end
		end,
	})

	local function render()
		lobby.Visible = state == nil
		room.Visible = state ~= nil
		if not state then
			listPeople()
			return
		end
		theirs.Name.Text = state.Partner .. " gives"
		fill(mine, state.Mine, true)
		fill(theirs, state.Theirs, false)
		if not gems:IsFocused() then
			gems.Text = tostring(state.Mine.Gems)
		end
		theirGems.Text = "💎 " .. Format.number(state.Theirs.Gems)
		bagItems()
	end

	Net.on("TradeState", function(new_)
		local opening = new_ ~= nil and state == nil
		local ended = new_ == nil and state ~= nil
		state = new_
		receivedAt = os.clock()
		if opening then
			Manager.open("Trade")
			Sound.play("open")
		elseif ended and window.IsOpen then
			Manager.close()
		elseif window.IsOpen then
			render()
		end
	end)
	task.spawn(function()
		while true do
			if state and window.IsOpen then
				if state.Phase == "confirm" then
					local left = (state.UnlockIn or 0) - (os.clock() - receivedAt)
					hint.Text = "⚠️ Check both sides carefully! Once you both confirm, it can't be undone."
					if state.Mine.Confirmed then
						ready.set("Waiting for partner...", C.Gray)
					elseif left > 0 then
						ready.set("Confirm (" .. math.ceil(left) .. ")", C.Gray)
					else
						ready.set("CONFIRM", C.Orange)
					end
				else
					hint.Text = "Tap items in your bag to add or remove them. Any change resets both players' ready state."
					ready.set(if state.Mine.Ready then "Unready" else "Ready", if state.Mine.Ready then C.Gray else C.Green)
				end
			end
			task.wait(0.2)
		end
	end)

	Manager.register("Trade", window, function()
		tabs.select(bag, true)
		render()
	end, function()
		if state then -- đóng cửa sổ khi đang trao đổi = huỷ
			task.spawn(Net.call, "TradeCancel")
		end
	end)

	-- ===== Lời mời: một thẻ trong hàng thông báo ở mép trên =====
	Net.on("TradeRequest", function(fromId: number, name: string, level: number)
		Sound.play("open", 1.4)
		local box = Toast.place("Invite", "invite", 470, 66)
		local face = Kit.panel({ Name = "Face", Size = UDim2.fromScale(1, 1), Color = C.Deep, Alpha = 0.08, Corner = 14, Stroke = { 2.5, BLUE, 0 }, Parent = box })
		Kit.icon({ Id = "trade", Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(48, 48), Parent = face })
		Kit.text({ Position = UDim2.fromOffset(64, 8), Size = UDim2.new(1, -274, 0, 28), Text = `{name} (Lv.{level})`, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -274, 0, 22), Text = "wants to trade with you", TextSize = 14, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		local done = false
		local function answer(accept: boolean)
			if done then
				return
			end
			done = true
			Toast.slide(face, false)
			task.delay(0.25, box.Destroy, box)
			local ok, message = Net.call("TradeRespond", fromId, accept)
			if not ok then
				Toast.show(message, "error")
			end
		end
		Kit.button({ Text = "Accept", Color = C.Green, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -112, 0, 12), Size = UDim2.fromOffset(96, 40), TextSize = 18, Parent = face, Callback = function()
			answer(true)
		end })
		Kit.button({ Text = "Decline", Color = C.Red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 12), Size = UDim2.fromOffset(96, 40), TextSize = 18, Parent = face, Callback = function()
			answer(false)
		end })
		Toast.slide(face, true)
		task.delay(Game.TradeRequestTimeout - 1, answer, false)
	end)
end

return Window
