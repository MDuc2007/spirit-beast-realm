-- Gacha: trưng bày nhân vật, công bố tỉ lệ và bảo hiểm. Trang bị quay ở lò rèn của khu chợ: đứng chợ nào ra bộ của vùng ấy.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Gacha = require(Shared.Config.Gacha)
local Gear = require(Shared.Config.Gear)
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Reveal = require(UI.Reveal)
local Source = require(UI.Source)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Gacha", Title = "Summon", Icon = "gacha", Color = C.Pink, Width = 1000, Height = 600, Parent = Manager.Main })
	local content = window.Content
	local banner = "hero"
	local tabs

	-- sân khấu
	local stage = new("Frame", { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(0, 560, 1, -132), Corner = 12, Grad = { Color3.fromRGB(126, 66, 190), Color3.fromRGB(36, 20, 84), 90 }, ClipsDescendants = true, Parent = content })
	for i = 0, 8 do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(34, 900), Rotation = i * 20, Grad = { WHITE, WHITE, 90, Alpha = { 0.9, 0.9 } }, Parent = stage })
	end
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromOffset(400, 74), Corner = 1, Color = C.Pink, Alpha = 0.5, Stroke = { 4, WHITE, 0.3 }, Parent = stage })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.62), Corner = 1, Color = WHITE, Alpha = 0.6, Parent = ring })
	local sideViews = {
		Kit.viewport({ Position = UDim2.fromOffset(-10, 84), Size = UDim2.fromOffset(210, 260), Angle = -0.5, Parent = stage }),
		Kit.viewport({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 10, 0, 84), Size = UDim2.fromOffset(210, 260), Angle = 0.5, Parent = stage }),
	}
	local center = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(290, 348), Spin = 0.5, ZIndex = 3, Parent = stage })
	local caption = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -20, 0, 34), TextSize = 24, ZIndex = 4, Parent = stage })

	-- thông tin
	local side = Kit.inset({ Position = UDim2.fromOffset(576, 58), Size = UDim2.new(1, -576, 1, -132), Parent = content })
	local desc = Kit.text({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 44), TextSize = 15, TextWrapped = true, TextColor3 = C.Muted, Parent = side })
	Kit.text({ Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 24), Text = "Base odds (before pity)", TextSize = 18, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = side })
	local rates = new("Frame", { Position = UDim2.fromOffset(16, 84), Size = UDim2.new(1, -32, 0, 176), Alpha = 1, Parent = side })
	Kit.list(rates, "y", 5)
	Kit.text({ Position = UDim2.fromOffset(16, 264), Size = UDim2.new(1, -32, 0, 24), Text = "Pity", TextSize = 18, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = side })
	local soft = Kit.bar({ Position = UDim2.fromOffset(16, 292), Size = UDim2.new(1, -32, 0, 24), A = C.Purple, B = C.Pink, TextSize = 13, Parent = side })
	local hard = Kit.bar({ Position = UDim2.fromOffset(16, 324), Size = UDim2.new(1, -32, 0, 24), A = C.Orange, B = C.Gold, TextSize = 13, Parent = side })

	local wallet = Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(300, 56), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Parent = content })
	local function summon(amount: number)
		return function()
			if Reveal.Busy then
				return
			end
			if banner == "gear" and not Source.here() then
				local _, _, go = Source.market(F.topZone(F.topLevel(State.Data)).Id, "forge")
				go()
				return
			end
			local ok, results = Net.call("Summon", banner, amount)
			if ok then
				Reveal.play(results)
			else
				Toast.show(results, "error")
			end
		end
	end
	local one = Kit.button({ Color = C.Cyan, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -322, 1, 0), Size = UDim2.fromOffset(240, 60), TextSize = 20, Parent = content, Callback = summon(1) })
	local ten = Kit.button({ Color = C.Orange, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(310, 60), TextSize = 21, Parent = content, Callback = summon(Gacha.MultiCount) })

	local function refresh()
		local data, info = State.Data, Gacha[banner]
		desc.Text = info.Desc
		Kit.clear(rates)
		for i = #info.Rates, 1, -1 do
			local entry = info.Rates[i]
			local r = Rarities[entry[1]]
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = -i, Corner = 6, Grad = { r.Dark, C.Deep, 0 }, Parent = rates })
			Kit.text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.6, 0, 1, 0), Text = r.Name, TextSize = 16, TextColor3 = r.Color, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			Kit.text({ Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, -12, 1, 0), Text = Format.percent(entry[2]), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
		end
		local pity = data.Pity[banner] or {}
		soft.set((pity.Soft or 0) / info.SoftPity.Every, `{Rarities[info.SoftPity.Rarity].Name}+ guaranteed within {info.SoftPity.Every - (pity.Soft or 0)}`)
		hard.set((pity.Hard or 0) / info.HardPity.Every, `{Rarities[info.HardPity.Rarity].Name}+ guaranteed within {info.HardPity.Every - (pity.Hard or 0)}`)
		local tickets = data.Items[info.Ticket] or 0
		local icon = Items.ById[info.Ticket].Icon
		wallet.Text = `💎 {Format.number(data.Gems)}     {icon} {tickets}`
		if banner == "gear" and not Source.here() then
			-- không đứng ở chợ nào: nút chỉ đường tới chợ hợp cấp nhất
			local text, color = Source.market(F.topZone(F.topLevel(data)).Id, "forge")
			one.set("Forge at a market", C.Gray)
			ten.set(text, color)
			return
		end
		one.set(nil, C.Cyan)
		ten.set(nil, C.Orange)
		one.set(if tickets >= 1 then `Pull 1 • {icon} 1` else `Pull 1 • 💎 {info.Cost}`)
		ten.set(if tickets >= Gacha.MultiCount then `Pull {Gacha.MultiCount} • {icon} {Gacha.MultiCount}` else `Pull {Gacha.MultiCount} • 💎 {math.floor(info.Cost * Gacha.MultiCount * Gacha.MultiDiscount)}`)
	end

	local function showcase()
		if banner == "hero" then
			local top = {}
			for _, hero in Heroes.List do
				if Rarities[hero.Rarity].Rank >= 5 then
					table.insert(top, hero.Id)
				end
			end
			local pick = math.random(1, #top)
			local main = Heroes.ById[top[pick]]
			center.show(HeroModels.rig(main.Id, "galaxy"), 1.12)
			sideViews[1].show(HeroModels.rig(top[pick % #top + 1]))
			sideViews[2].show(HeroModels.rig(top[(pick + 1) % #top + 1]))
			caption.Text = main.Name .. " • " .. main.Title
			caption.TextColor3 = Rarities[main.Rarity].Color:Lerp(WHITE, 0.6)
			ring.BackgroundColor3 = main.A
		else
			local set = Gear.SetById[(Source.here() or Markets.ById[F.topZone(F.topLevel(State.Data)).Id]).Set]
			center.show(GearModels.gear(set.Id, "Back"), 1.45)
			sideViews[1].show(GearModels.gear(set.Id, "Head"), 1.5)
			sideViews[2].show(GearModels.gear(set.Id, "Ring"), 1.3)
			caption.Text = "Set: " .. set.Name
			caption.TextColor3 = set.C:Lerp(WHITE, 0.6)
			ring.BackgroundColor3 = set.C
		end
	end

	tabs = Kit.tabs({
		Items = { { "hero", "Heroes", C.Pink, "heroes" }, { "gear", "Gear", C.Cyan, "gear" } }, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 2), Width = 190, Parent = content,
		Callback = function(id)
			banner = id
			showcase()
			refresh()
		end,
	})
	Manager.links(window, "Gacha", { { "Shop", "Shop", "shop", C.Red }, { "Gacha", "Summon", "gacha", C.Pink, 120 } })
	Manager.register("Gacha", window, function(id)
		tabs.select(id or banner)
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Gems or roots.Items or roots.Pity) then
			refresh()
		end
	end)
end

return Window
