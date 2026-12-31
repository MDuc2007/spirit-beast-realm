-- Bảng Menu: mọi thứ không nằm ở cột chính, chia ba nhóm.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local UI = script.Parent.Parent
local Afk = require(UI.Afk)
local Dots = require(UI.Dots)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local WorldEvent = require(UI.WorldEvent)

local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local player = Players.LocalPlayer
local Window = {}

local GROUPS = {
	{ "ADVENTURE", { { "Quests", "quests", "Quests", C.Gold }, { "Map", "map", "Map", rgb(60, 190, 160) }, { "Modes", "modes", "Modes", C.Purple }, { "Events", "events", "Events", C.Orange }, { "Merchant", "merchant", "Market", rgb(226, 78, 96) }, { "Gather", "axe", "Gather", rgb(72, 160, 84) } } },
	{ "HERO", { { "Skills", "nova", "Skills", C.Purple }, { "Gear", "gear", "Gear", C.Cyan }, { "Gacha", "gacha", "Summon", C.Pink }, { "Stats", "stats", "Stats", rgb(240, 100, 200) }, { "Craft", "craft", "Craft", rgb(222, 118, 40) }, { "Pvp", "pvp", "PvP: OFF", C.Red } } },
	{ "MORE", { { "Portal", "portal", "Portals", rgb(96, 150, 255) }, { "Trade", "trade", "Trade", C.Green }, { "Gifts", "gifts", "Gifts", C.Red }, { "Afk", "afk", "AFK", rgb(110, 140, 230) }, { "Bag", "bag", "Bag", rgb(206, 134, 78) }, { "Settings", "settings", "Settings", C.Gray } } },
}

function Window.start()
	local window = Kit.window({ Name = "Menu", Title = "Menu", Icon = "menu", Color = C.Purple, Width = 822, Height = 462, Parent = Manager.Main })
	local tiles, rows = {}, {}
	for g, group in GROUPS do
		local y = (g - 1) * 129
		Kit.text({ Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(300, 18), Text = group[1], TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, Parent = window.Content })
		local row = new("Frame", { Position = UDim2.fromOffset(0, y + 20), Size = UDim2.new(1, 0, 0, 102), Alpha = 1, Parent = window.Content })
		Kit.list(row, "x", 10)
		rows[g] = row
		for i, item in group[2] do
			tiles[item[1]] = Kit.tile({
				Name = item[1], Id = item[2], Text = item[3], Color = item[4], Size = UDim2.fromOffset(122, 102), IconSize = 68, Top = 6, TextSize = 16, LayoutOrder = i, Parent = row,
				Callback = function()
					if item[1] == "Afk" then
						Afk.toggle()
					elseif item[1] == "Pvp" then
						Toast.result(Net.call("PvpToggle"))
					else
						Manager.open(item[1])
					end
				end,
			})
		end
	end
	Dots.watch(function(on)
		for name, value in on do
			tiles[name].dot(value)
		end
	end)
	local function refresh()
		local on = player:GetAttribute("Pvp") == true
		tiles.Pvp.Label.Text = if on then "PvP: ON" else "PvP: OFF"
		tiles.Pvp.Label.TextColor3 = if on then rgb(255, 130, 140) else C.Text
		tiles.Afk.Label.Text = if Afk.Active then "Leave AFK" else "AFK"
		tiles.Events.Label.Text = if WorldEvent.Current then "Event now!" else "Events"
		tiles.Events.Label.TextColor3 = if WorldEvent.Current then C.Gold else C.Text
	end
	player:GetAttributeChangedSignal("Pvp"):Connect(refresh)
	WorldEvent.Changed:Connect(refresh)
	Manager.register("Menu", window, function()
		refresh()
		for _, row in rows do
			Kit.stagger(row)
		end
	end)
end

return Window
