-- Các cửa sổ nhỏ: chỉ số, cài đặt, thưởng ngoại tuyến, khám phá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Explore = require(Shared.Config.Explore)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local Net = require(Shared.Net)
local Stats = require(Shared.Config.Stats)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local Window = {}

local function live(window, keys: { string }, refresh)
	State.Changed:Connect(function(roots)
		if window.IsOpen then
			for _, key in keys do
				if roots[key] then
					refresh()
					return
				end
			end
		end
	end)
end

local function stats()
	local window = Kit.window({ Name = "Stats", Title = "Stats", Icon = "stats", Color = Color3.fromRGB(240, 100, 200), Width = 920, Height = 540, Parent = Manager.Main })
	local content = window.Content
	local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local points = Kit.text({ Size = UDim2.new(0, 300, 0, 40), TextSize = 21, TextColor3 = C.Gold, TextXAlignment = Left, Parent = content })
	Kit.button({ Text = `Reset  💎 {Game.StatResetCost}`, Color = C.Gray, Position = UDim2.fromOffset(350, 0), Size = UDim2.fromOffset(160, 40), TextSize = 15, Parent = content, Callback = function()
		Toast.result(Net.call("ResetStats"))
	end })
	local rows = {}
	for i, stat in Stats.Player do
		local face = Kit.inset({ Position = UDim2.fromOffset(0, 52 + (i - 1) * 76), Size = UDim2.fromOffset(510, 68), Parent = content })
		new("Frame", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(4, 44), Color = stat.Color, Corner = 2, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(52, 68), Text = stat.Icon, TextSize = 32, Outline = false, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(66, 11), Size = UDim2.fromOffset(190, 24), Text = stat.Name, TextSize = 19, TextXAlignment = Left, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(66, 35), Size = UDim2.fromOffset(200, 20), Text = stat.Desc, TextSize = 13, TextColor3 = C.Muted, TextXAlignment = Left, Parent = face })
		rows[stat.Id] = Kit.text({ Position = UDim2.fromOffset(262, 0), Size = UDim2.fromOffset(66, 68), TextSize = 25, TextColor3 = stat.Color:Lerp(Color3.new(1, 1, 1), 0.35), Parent = face })
		for k, amount in { 1, 10, 1000 } do
			Kit.button({ Text = if amount == 1000 then "All" else "+" .. amount, Color = stat.Color, Position = UDim2.fromOffset(332 + (k - 1) * 58, 11), Size = UDim2.fromOffset(52, 46), TextSize = 16, Parent = face, Callback = function()
				local ok, message = Net.call("AddStat", stat.Id, amount)
				if not ok then
					Toast.show(message, "error")
				end
			end })
		end
	end

	-- thành tích PvP
	local pvp = Kit.inset({ Position = UDim2.fromOffset(0, 360), Size = UDim2.fromOffset(510, 104), Parent = content })
	Kit.icon({ Id = "pvp", Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(68, 68), Parent = pvp })
	local record = {}
	for i, item in { { "Kills", "Knockouts" }, { "Deaths", "Defeats" }, { "Best", "Best streak" }, { "Wins", "Arena wins" }, { "Honor", "Honor" } } do
		local x = 88 + (i - 1) * 83
		record[item[1]] = Kit.text({ Position = UDim2.fromOffset(x, 24), Size = UDim2.fromOffset(80, 32), TextSize = 23, TextColor3 = if item[1] == "Honor" then C.Gold else C.Text, Parent = pvp })
		Kit.text({ Position = UDim2.fromOffset(x, 56), Size = UDim2.fromOffset(80, 18), Text = item[2], TextSize = 12, TextColor3 = C.Muted, Parent = pvp })
	end

	local side = Kit.inset({ Position = UDim2.fromOffset(524, 0), Size = UDim2.new(1, -524, 1, 0), Parent = content })
	local names = Kit.text({ Position = UDim2.fromOffset(20, 14), Size = UDim2.new(0.65, 0, 1, -24), TextSize = 17, LineHeight = 1.42, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = side })
	local values = Kit.text({ Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0.5, -20, 1, -24), TextSize = 17, LineHeight = 1.42, TextXAlignment = Right, TextYAlignment = Enum.TextYAlignment.Top, Parent = side })
	local function refresh()
		local data, now = State.Data, os.time()
		local b = F.bonuses(data)
		points.Text = `{data.StatPoints} points left`
		for id, label in rows do
			label.Text = tostring(data.Stats[id])
		end
		for key, label in record do
			label.Text = Format.number(data.Pvp[key])
		end
		local list = {
			{ "⚔️ Combat power", Format.number(F.combatPower(data, now)) },
			{ "🗡️ Damage", Format.number(F.damage(data, now, b)) },
			{ "❤️ Max HP", Format.number(F.maxHealth(data, b)) },
			{ "🛡️ Damage reduction", string.format("%.0f%%", 100 - F.damageTaken(100, b)) },
			{ "🎯 Crit rate", string.format("%.1f%%", F.critChance(data, b) * 100) },
			{ "💢 Crit damage", string.format("%.0f%%", F.critMult(b) * 100) },
			{ "👟 Speed", string.format("%.1f", F.walkSpeed(data, b)) },
			{ "🩸 Lifesteal", string.format("%.1f%%", b.Lifesteal) },
			{ "⏱️ Cooldown", string.format("-%.0f%%", (1 - 1 / (1 + math.min(100, b.Haste) / 100)) * 100) },
			{ "🐾 Pet power", string.format("+%.0f%%", F.petBonus(data)) },
			{ "🪙 Coins", string.format("x%.2f", F.coinMult(data, now, b)) },
			{ "📘 XP", string.format("x%.2f", F.xpMult(data, now, b)) },
			{ "🍀 Luck", string.format("x%.2f", F.luck(data, now, b)) },
		}
		local a, v = {}, {}
		for _, entry in list do
			table.insert(a, entry[1])
			table.insert(v, entry[2])
		end
		names.Text, values.Text = table.concat(a, "\n"), table.concat(v, "\n")
	end
	Manager.links(window, "Stats", { { "Heroes", "Heroes", "heroes", C.Orange }, { "Gear", "Gear", "gear", C.Cyan }, { "Stats", "Stats", "stats", Color3.fromRGB(240, 100, 200) } })
	Manager.register("Stats", window, refresh)
	live(window, { "Stats", "StatPoints", "Level", "Gear", "Worn", "Equipped", "Hero", "Boosts", "Pvp" }, refresh)
end

local function settings()
	local window = Kit.window({ Name = "Settings", Title = "Settings", Icon = "settings", Color = C.Line, Width = 520, Height = 452, Parent = Manager.Main })
	local content = window.Content
	local rows = {}
	for i, item in { { "Sfx", "🔊 Sound effects" }, { "Music", "🎵 Music" }, { "Shake", "📳 Screen shake" }, { "OtherFx", "✨ Other players' effects" } } do
		local box = Kit.inset({ Position = UDim2.fromOffset(0, (i - 1) * 64), Size = UDim2.new(1, 0, 0, 56), Parent = content })
		Kit.text({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -160, 1, 0), Text = item[2], TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
		rows[item[1]] = Kit.button({ Text = "", Color = C.Green, Position = UDim2.new(1, -116, 0, 7), Size = UDim2.fromOffset(102, 42), TextSize = 18, Parent = box, Callback = function()
			Net.call("SetSetting", item[1], not State.Data.Settings[item[1]])
		end })
	end
	Kit.text({ Position = UDim2.fromOffset(4, 264), Size = UDim2.new(1, -8, 0, 132), TextSize = 15, TextColor3 = C.Muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.2, Text = if Manager.Touch
			then "Controls\nBig red button: attack\nSkill buttons: tap to use, or hold and drag to aim\nBlue DASH button: dash and dodge  •  Jump twice: double jump"
			else "Shortcuts\nLeft click: attack  •  Z X C: skills  •  V: ultimate\nHold a skill key to aim with the mouse, release to use\nH: health potion  •  T: AUTO (finds and fights monsters)\nShift: sprint  •  Q: dash  •  Space twice: double jump\nE: interact  •  K: back to checkpoint", Parent = content })
	local function refresh()
		for key, button in rows do
			local on = State.Data.Settings[key]
			button.set(if on then "ON" else "OFF", if on then C.Green else C.Red)
		end
	end
	Manager.register("Settings", window, refresh)
	live(window, { "Settings" }, refresh)
end

function Window.start()
	stats()
	settings()
	Net.on("Discover", function(id: string, gems: number, complete: boolean)
		local mark = Explore.ById[id]
		Sound.play("level", 1.3)
		Toast.banner(mark.Icon .. " " .. mark.Name, "“" .. mark.Lore .. "”", Zones.ById[mark.Zone].Color, 5)
		Toast.show(`New landmark discovered! +{gems} 💎`, "success")
		if complete then
			Toast.show("Zone fully explored! +1 🎟️ Hero Ticket", "success")
		end
	end)
end

return Window
