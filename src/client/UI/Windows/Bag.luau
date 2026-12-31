-- Túi vật phẩm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Bag", Title = "Bag", Icon = "bag", Color = Color3.fromRGB(206, 134, 78), Width = 800, Height = 486, Parent = Manager.Main })
	local content = window.Content
	local selected = "hppotion"
	local grid = Kit.grid({ Size = UDim2.new(1, -270, 1, 0), Parent = content, Cell = UDim2.fromOffset(142, 124), Gap = UDim2.fromOffset(10, 10), Empty = "Your bag is empty. Defeat monsters or visit a market to get items." })
	local side = Kit.inset({ Position = UDim2.new(1, -260, 0, 0), Size = UDim2.new(0, 260, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(140, 140), Corner = 1, Color = C.Gold, Alpha = 0.68, Parent = side })
	local view = Kit.icon({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(156, 156), Spin = 0.9, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 180), Size = UDim2.new(1, -16, 0, 28), TextSize = 22, Parent = side })
	local amount = Kit.text({ Position = UDim2.fromOffset(8, 207), Size = UDim2.new(1, -16, 0, 20), TextSize = 15, TextColor3 = C.Muted, Parent = side })
	local desc = Kit.text({ Position = UDim2.fromOffset(20, 236), Size = UDim2.new(1, -40, 0, 84), TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = side })
	local use = Kit.button({ Text = "Use", Color = C.Green, Position = UDim2.new(0, 16, 1, -66), Size = UDim2.new(1, -32, 0, 50), TextSize = 20, Parent = side, Callback = function()
		local item = Items.ById[selected]
		if item.Use then
			Toast.result(Net.call("UseItem", selected))
		elseif item.Zone then
			Manager.open("Craft", { Zone = item.Zone })
		elseif item.Gather or item.Fish then
			Manager.open("Gather", if item.Fish then "fish" else nil)
		elseif selected == "stone" then
			Manager.open("Gear")
		elseif selected == "core" then
			Manager.open("Gear", "Weapon")
		else
			Manager.open("Gacha", if selected == "heroticket" then "hero" else "gear")
		end
	end })
	local shown
	local refresh
	function refresh()
		local data = State.Data
		-- chỉ hiện món đang có; món đang chọn vừa dùng hết thì chuyển sang món đầu tiên còn lại
		local owned = {}
		for _, def in Items.List do
			if (data.Items[def.Id] or 0) > 0 then
				table.insert(owned, def)
			end
		end
		if (data.Items[selected] or 0) <= 0 and owned[1] then
			selected = owned[1].Id
		end
		side.Visible = #owned > 0
		local item = Items.ById[selected]
		if shown ~= selected then
			shown = selected
			view.set("item/" .. selected)
		end
		glow.BackgroundColor3 = Rarities[item.Rarity].Color
		name.Text = item.Name
		desc.Text = item.Desc .. (if item.Source then "\n\nFrom: " .. item.Source else "")
		local have = data.Items[selected] or 0
		amount.Text = "Owned: " .. have
		use.set(if item.Use == "smelt" then "Smelt" elseif item.Use == "meal" then "Eat" elseif item.Use then "Use" elseif item.Zone then "Craft" elseif item.Gather then "Gathering" elseif item.Fish then "Sell fish" elseif selected == "stone" then "Upgrade gear" elseif selected == "core" then "Upgrade weapon" else "Go to Summon", C.Green)
		local items = {}
		for _, def in owned do
			table.insert(items, {
				Key = def.Id, Order = def.Index,
				Make = function(parent)
					return Kit.card({
						Rarity = def.Rarity, Title = def.Name, Lazy = true, Parent = parent,
						Art = "item/" .. def.Id,
						Callback = function()
							selected = def.Id
							refresh()
						end,
					})
				end,
				Update = function(card)
					card.Mark.Text = "x" .. (data.Items[def.Id] or 0)
					card.Selected.Visible = def.Id == selected
				end,
			})
		end
		grid.set(items)
	end
	Manager.links(window, "Bag", { { "Bag", "Items", "bag", Color3.fromRGB(206, 134, 78) }, { "Gear", "Gear", "gear", C.Cyan }, { "Craft", "Craft", "craft", Color3.fromRGB(222, 118, 40) } })
	Manager.register("Bag", window, refresh)
	State.Changed:Connect(function(roots)
		if window.IsOpen and roots.Items then
			refresh()
		end
	end)
end

return Window
