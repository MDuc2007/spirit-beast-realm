-- Xưởng của thợ đóng thuyền ở bến cảng: mua thuyền, đóng thuyền ra biển rồi lên lái luôn. Tên, lời chào ở Config/Folk; thuyền ở Config/Boats.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoatModels = require(Shared.Models.BoatModels)
local Boats = require(Shared.Config.Boats)
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Format = require(Shared.Format)
local HeroModels = require(Shared.Models.HeroModels)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Boat = require(UI.Parent.Controllers.Boat)
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local SEA = Color3.fromRGB(38, 156, 190)
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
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
	local window = Kit.window({ Name = "Shipyard", Title = "Shipyard", Icon = "boat", Color = SEA, Width = 900, Height = 560, Parent = Manager.Main })
	local content = window.Content

	-- người thợ
	local side = Kit.inset({ Size = UDim2.new(0, 236, 1, 0), Parent = content })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(180, 180), Corner = 1, Color = SEA, Alpha = 0.5, Parent = side })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(216, 250), Angle = 0.25, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 258), Size = UDim2.new(1, -16, 0, 28), TextSize = 22, TextColor3 = SEA:Lerp(WHITE, 0.6), Parent = side })
	local place = Kit.text({ Position = UDim2.fromOffset(8, 286), Size = UDim2.new(1, -16, 0, 20), TextSize = 14, TextColor3 = C.Muted, Parent = side })
	local bubble = new("Frame", { Position = UDim2.fromOffset(12, 316), Size = UDim2.new(1, -24, 1, -328), Corner = 12, Color = C.Ink, Alpha = 0.45, Parent = side })
	local speech = Kit.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), TextSize = 16, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP, Parent = bubble })

	local area = Kit.inset({ Position = UDim2.fromOffset(250, 0), Size = UDim2.new(1, -250, 1, 0), Parent = content })
	local scroll = new("ScrollingFrame", { Name = "Boats", Size = UDim2.fromScale(1, 1), Alpha = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 10, 18, 10, 12 }, Parent = area })
	Kit.list(scroll, "y", 8)

	local rows = {}
	local function build()
		for i, def in Boats.List do
			local color = Rarities[def.Rarity].Color
			local face = new("Frame", { Name = def.Id, Size = UDim2.new(1, 0, 0, 98), LayoutOrder = i, Corner = 12, Color = C.Raised:Lerp(color, 0.16), Alpha = 0.1, ClipsDescendants = true, Parent = scroll })
			new("Frame", { Size = UDim2.new(0, 5, 1, 0), Color = color, Parent = face })
			local pic = Kit.viewport({ Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(120, 90), Angle = 0.7, Parent = face })
			pic.show(BoatModels.rig(def.Id, 0.1))
			Kit.text({ Position = UDim2.fromOffset(142, 10), Size = UDim2.new(1, -310, 0, 26), Text = def.Name, TextSize = 19, TextColor3 = color:Lerp(WHITE, 0.4), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(142, 38), Size = UDim2.new(1, -310, 0, 20), Text = `⚡ Speed {def.Speed}   👥 Seats {def.Seats}`, TextSize = 15, TextXAlignment = LEFT, Parent = face })
			local note = Kit.text({ Position = UDim2.fromOffset(142, 61), Size = UDim2.new(1, -310, 0, 20), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = LEFT, Parent = face })
			local button = Kit.button({ Name = "Boat_" .. def.Id, Text = "Launch", Color = C.Green, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(150, 48), TextSize = 17, Parent = face, Callback = function()
				if State.Data.Boats[def.Id] then
					Boat.launch(def.Id)
					return
				end
				local ok, message = Net.call("BuyBoat", def.Id)
				Toast.result(ok, message)
				if ok then
					Sound.play("level", 1.2)
				end
			end })
			rows[i] = { Def = def, Note = note, Button = button }
		end
	end
	local function refresh()
		if #rows == 0 then
			build()
		end
		local data = State.Data
		for _, row in rows do
			local def = row.Def
			if data.Boats[def.Id] then
				row.Note.Text = if data.Boat == def.Id then "Yours  •  last used" else "Yours"
				row.Button.set("Launch", C.Green)
			elseif F.topLevel(data) < def.Level then
				row.Note.Text = "Not built yet"
				row.Button.set("🔒 Lv." .. def.Level, C.Gray)
			else
				row.Note.Text = "Not built yet"
				row.Button.set("🪙 " .. Format.number(def.Cost), if data.Coins >= def.Cost then C.Gold else C.Red)
			end
		end
	end

	Manager.register("Shipyard", window, function(land)
		local who = Folk.Wrights[land] or Folk.Wrights.hub
		view.show(HeroModels.rig(who[1]))
		name.Text, speech.Text = who[2], who[3]
		place.Text = placeName(land or "hub")
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Boats or roots.Boat or roots.Coins or roots.Level) then
			refresh()
		end
	end)
	Boat.Changed:Connect(function()
		if window.IsOpen and Boat.Role then
			Manager.close() -- đã lên thuyền
		end
	end)
end

return Window
