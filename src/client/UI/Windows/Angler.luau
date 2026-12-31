-- Cửa hàng của người câu cá ngồi ở bến cảng: bán cá, mua cần câu tốt hơn. Tên, lời chào ở Config/Folk; giá ở Config/Gather.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local Folk = require(Shared.Config.Folk)
local Format = require(Shared.Format)
local HeroModels = require(Shared.Models.HeroModels)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local Tools = require(script.Parent.Gather)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local SEA = Color3.fromRGB(44, 140, 214)
local LEFT, RIGHT, TOP = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
local ROWS = 5
local Window = {}

local function placeName(land: string): string
	if Zones.ById[land] then
		return Zones.ById[land].Name
	end
	for _, isle in WorldMap.Isles do
		if isle.Id == land then
			return isle.Name
		end
	end
	return "Origin Town"
end

function Window.start()
	local window = Kit.window({ Name = "Angler", Title = "Fishing Pier", Icon = "rod", Color = SEA, Width = 940, Height = 560, Parent = Manager.Main })
	local content = window.Content

	-- người bán
	local side = Kit.inset({ Size = UDim2.new(0, 236, 1, 0), Parent = content })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(180, 180), Corner = 1, Color = SEA, Alpha = 0.5, Parent = side })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(216, 250), Angle = 0.25, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 258), Size = UDim2.new(1, -16, 0, 28), TextSize = 22, TextColor3 = SEA:Lerp(WHITE, 0.6), Parent = side })
	local place = Kit.text({ Position = UDim2.fromOffset(8, 286), Size = UDim2.new(1, -16, 0, 20), TextSize = 14, TextColor3 = C.Muted, Parent = side })
	local bubble = new("Frame", { Position = UDim2.fromOffset(12, 316), Size = UDim2.new(1, -24, 1, -328), Corner = 12, Color = C.Ink, Alpha = 0.45, Parent = side })
	local speech = Kit.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), TextSize = 16, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP, Parent = bubble })

	-- cần câu
	local shop = Kit.inset({ Name = "Rod", Position = UDim2.fromOffset(250, 0), Size = UDim2.new(0, 290, 1, 0), Parent = content })
	Kit.text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 24), Text = "FISHING RODS", TextSize = 16, TextColor3 = C.Gold, TextXAlignment = LEFT, Parent = shop })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(136, 136), Corner = 1, Color = SEA, Alpha = 0.62, Parent = shop })
	local rod = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36), Size = UDim2.fromOffset(170, 160), Sway = 0.5, Parent = shop })
	local title = Kit.text({ Position = UDim2.fromOffset(8, 200), Size = UDim2.new(1, -16, 0, 26), TextSize = 21, Parent = shop })
	local owned = Kit.text({ Position = UDim2.fromOffset(8, 226), Size = UDim2.new(1, -16, 0, 20), TextSize = 14, TextColor3 = C.Muted, Parent = shop })
	local needs = {}
	for n = 1, ROWS do
		local y = 254 + (n - 1) * 23
		needs[n] = {
			Kit.text({ Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 22), TextSize = 16, TextXAlignment = LEFT, Parent = shop }),
			Kit.text({ Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 22), TextSize = 16, TextXAlignment = RIGHT, Parent = shop }),
		}
	end
	local buy = Kit.button({ Name = "BuyRod", Text = "Buy", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 50), TextSize = 19, Parent = shop, Callback = function()
		if not Config.Tiers[State.Data.Tools.fish + 1] then
			return
		end
		local ok, message = Net.call("UpgradeTool", "fish")
		Toast.result(ok, message)
		if ok then
			Sound.play("level", 1.2)
		end
	end })

	-- bán cá
	local stock = Kit.inset({ Name = "Stock", Position = UDim2.fromOffset(554, 0), Size = UDim2.new(1, -554, 1, 0), Parent = content })
	Kit.text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 24), Text = "SELL YOUR FISH", TextSize = 16, TextColor3 = C.Gold, TextXAlignment = LEFT, Parent = stock })
	local grid = Kit.grid({ Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 1, -112), Parent = stock, Cell = UDim2.fromOffset(104, 122), Gap = UDim2.fromOffset(6, 8), Empty = "No fish yet. Stand by the water, equip your rod and cast!" })
	local function sellOff(id: string?)
		local ok, message = Net.call("SellFish", id)
		Toast.result(ok, message)
		if ok then
			Sound.play("coin", 0.8)
		end
	end
	local sell = Kit.button({ Name = "SellAll", Text = "Sell all", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 50), TextSize = 18, Parent = stock, Callback = function()
		sellOff(nil)
	end })

	local shown = 0
	local function refresh()
		local data = State.Data
		-- cần kế tiếp, hoặc cần đang có nếu đã tốt nhất
		local tier = data.Tools.fish
		local next = Config.Tiers[tier + 1]
		local look = if next then tier + 1 else tier
		if shown ~= look then
			shown = look
			rod.show(Tools.tool("fish", look))
			glow.BackgroundColor3 = Config.Tiers[look].Color
		end
		title.Text = Config.Tiers[look].Name .. " Rod"
		title.TextColor3 = Config.Tiers[look].Color:Lerp(WHITE, 0.4)
		owned.Text = if next then `You have: {Config.Tiers[tier].Name} Rod` else "You own the best rod!"
		local lines = {}
		if next then
			local level = Config.level(data.Jobs.fish)
			if level < next.Level then
				table.insert(lines, { "🔒 Fishing level", `{level}/{next.Level}`, false })
			end
			table.insert(lines, { "🪙 Coins", Format.number(next.Cost.Coins), data.Coins >= next.Cost.Coins })
			for _, item in Items.List do
				local amount = next.Cost.Items[item.Id]
				if amount then
					local own = data.Items[item.Id] or 0
					table.insert(lines, { item.Icon .. " " .. item.Name, `{Format.number(own)}/{amount}`, own >= amount })
				end
			end
			if #lines > ROWS then
				table.remove(lines, 2) -- thiếu chỗ thì bỏ dòng vàng, câu báo của máy chủ vẫn nói đủ
			end
		end
		local ready = next ~= nil
		for n, pair in needs do
			local line = lines[n]
			pair[1].Visible, pair[2].Visible = line ~= nil, line ~= nil
			if line then
				ready = ready and line[3]
				pair[1].Text, pair[2].Text = line[1], line[2]
				pair[2].TextColor3 = if line[3] then C.Green:Lerp(WHITE, 0.35) else C.Red:Lerp(WHITE, 0.25)
			end
		end
		buy.set(if next then `Buy {next.Name} Rod` else "Best rod", if ready then C.Green else C.Gray)

		local list, value, count = {}, 0, 0
		for _, def in Config.Fish do
			local own = data.Items[def.Id] or 0
			if own > 0 then
				value += Config.fishValue(def) * own
				count += own
				table.insert(list, {
					Key = def.Id, Order = -Config.fishValue(def),
					Make = function(parent)
						return Kit.card({ Rarity = def.Rarity, Title = def.Name, TextSize = 12, Lazy = true, Art = "item/" .. def.Id, Parent = parent, Callback = function()
							sellOff(def.Id)
						end })
					end,
					Update = function(card)
						card.Mark.Text = "x" .. own
						card.Badge.Text = Format.number(Config.fishValue(def) * own) .. " 🪙"
					end,
				})
			end
		end
		grid.set(list)
		sell.set(if value > 0 then `Sell all {count}  +{Format.number(value)} 🪙` else "No fish to sell", if value > 0 then C.Green else C.Gray)
	end

	Manager.register("Angler", window, function(land)
		local who = Folk.Anglers[land] or Folk.Anglers.hub
		view.show(HeroModels.rig(who[1]))
		name.Text, speech.Text = who[2], who[3]
		place.Text = placeName(land or "hub")
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Items or roots.Coins or roots.Tools or roots.Jobs) then
			refresh()
		end
	end)
end

return Window
