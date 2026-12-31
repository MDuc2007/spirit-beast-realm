-- Cửa sổ ấp trứng: công bố tỉ lệ thật (đã tính may mắn). Trứng của vùng nào chỉ ấp được ở khu chợ vùng đó; hàng trên là các trứng của chợ này.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local PetModels = require(Shared.Models.PetModels)
local Markets = require(Shared.Config.Markets)
local Pets = require(Shared.Config.Pets)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Reveal = require(UI.Reveal)
local Source = require(UI.Source)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Egg", Title = "Hatch Eggs", Icon = "egg", Color = C.Purple, Width = 860, Height = 556, Parent = Manager.Main })
	local content = window.Content
	local egg = Pets.Eggs[1]
	local auto = false

	local picker = new("Frame", { Size = UDim2.new(1, 0, 0, 46), Alpha = 1, Parent = content })
	Kit.list(picker, "x", 8)
	local left = Kit.inset({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(0, 230, 1, -56), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(180, 180), Corner = 1, Color = C.Purple, Alpha = 0.55, Parent = left })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(210, 216), Spin = 0.8, Parent = left })
	local name = Kit.text({ Position = UDim2.fromOffset(6, 228), Size = UDim2.new(1, -12, 0, 30), TextSize = 22, Parent = left })
	local price = Kit.text({ Position = UDim2.fromOffset(6, 256), Size = UDim2.new(1, -12, 0, 26), TextSize = 19, TextColor3 = C.Gold, Parent = left })
	local luck = Kit.text({ Position = UDim2.fromOffset(6, 284), Size = UDim2.new(1, -12, 0, 22), TextSize = 15, TextColor3 = C.Green, Parent = left })

	local right = Kit.inset({ Position = UDim2.fromOffset(244, 56), Size = UDim2.new(1, -244, 1, -128), Parent = content })
	Kit.text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 28), Text = "You can get", TextSize = 18, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = right })
	local cards = new("Frame", { Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 1, -56), Alpha = 1, Parent = right })
	Kit.list(cards, "x", 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

	local function hatch(amount: number): boolean
		if Reveal.Busy then
			return false
		end
		local here = Source.here()
		if not here or here.Id ~= egg.Zone then
			local _, _, go = Source.market(egg.Zone, "egg")
			go()
			return false
		end
		local ok, results = Net.call("Hatch", egg.Id, amount)
		if not ok then
			Toast.show(results, "error")
			return false
		end
		Reveal.play(results, function()
			return PetModels.egg(egg)
		end)
		return true
	end
	local autoButton
	Kit.button({ Text = "Hatch 1", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 244, 1, 0), Size = UDim2.fromOffset(170, 58), TextSize = 23, Parent = content, Callback = function()
		hatch(1)
	end })
	Kit.button({ Text = "Hatch 3", Color = C.Orange, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 426, 1, 0), Size = UDim2.fromOffset(190, 58), TextSize = 23, Parent = content, Callback = function()
		hatch(3)
	end })
	autoButton = Kit.button({ Text = "Auto", Color = C.Gray, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(180, 58), TextSize = 20, Parent = content, Callback = function()
		auto = not auto
		autoButton.set(if auto then "Stop" else "Auto", if auto then C.Red else C.Gray)
		if auto then
			task.spawn(function()
				while auto and window.IsOpen and hatch(1) do
					task.wait(0.3)
				end
				auto = false
				autoButton.set("Auto", C.Gray)
			end)
		end
	end })

	local refresh
	local function choices()
		Kit.clear(picker)
		for i, def in Markets.ById[egg.Zone].Eggs do
			local on = def == egg
			Kit.button({ Name = "Pick_" .. def.Id, Text = def.Name, Color = if on then C.Purple else C.Base, Size = UDim2.fromOffset(190, 42), TextSize = 16, LayoutOrder = i, Parent = picker, Callback = function()
				if egg ~= def then
					egg, auto = def, false
					refresh()
				end
			end })
		end
	end
	function refresh()
		choices()
		window.Title.Text = Markets.ById[egg.Zone].Name
		local value = F.luck(State.Data, os.time())
		view.show(PetModels.egg(egg))
		glow.BackgroundColor3 = egg.A
		name.Text = egg.Name
		price.Text = (if egg.Gems then "💎 " .. Format.number(egg.Gems) else "🪙 " .. Format.number(egg.Cost)) .. " each"
		price.TextColor3 = if egg.Gems then C.Cyan else C.Gold
		luck.Text = string.format("🍀 Luck x%.2f", value)
		Kit.clear(cards)
		for i, entry in F.eggChances(egg, value) do
			local def = Pets.ById[entry.Id]
			local card = Kit.card({
				Rarity = def.Rarity, Size = UDim2.fromOffset(100, 190), LayoutOrder = i, Parent = cards, Title = def.Name .. "\n" .. Format.percent(entry.Chance), Sub = "", TextSize = 15,
				Rig = function()
					return PetModels.rig(def.Id)
				end,
			})
			card.Title.Size = UDim2.new(1, -6, 0, 58)
			card.Mark.Text = if State.Data.PetIndex[def.Id] then "✅" else "❔"
		end
	end
	Manager.register("Egg", window, function(id)
		egg = Pets.EggById[id] or egg
		refresh()
	end, function()
		auto = false
	end)
end

return Window
