-- Bảng Gathering: ba nghề (cấp, dụng cụ, nâng bậc) và bộ sưu tập cá (bán cá, mua cần ở Windows/Angler). Con số ở Config/Gather.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Gather)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local GatherModels = require(Shared.Models.GatherModels)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Rarities = require(Shared.Config.Rarities)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Controllers = UI.Parent.Controllers
local Combat = require(Controllers.Combat)
local Effects = require(Controllers.Effects)
local Gather = require(Controllers.Gather)
local Guide = require(Controllers.Guide)
local Sound = require(Controllers.Sound)
local State = require(Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Source = require(UI.Source)
local Toast = require(UI.Toast)
local Wipe = require(UI.Wipe)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(72, 160, 84)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local Window = {}

-- Mô hình dụng cụ xoay trong thẻ
function Window.tool(job: string, tier: number)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.Anchored = "Root", Vector3.one, 1, true
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	GatherModels.build(model, GatherModels.tool(job, tier), CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(-34), 0, 0))
	return { Model = model, Root = root }
end

-- Vùng đang đứng, ở thị trấn thì vùng hợp cấp nhất
local function zoneHere(): string
	local body = Effects.rootOf(game:GetService("Players").LocalPlayer)
	local id = if body then Config.caveAt(body.Position) or WorldMap.landAt(body.Position.X, body.Position.Z) else nil
	return if id and Zones.ById[id] then id else F.topZone(State.Data.Level).Id
end

local function guideToMine()
	local zone = Zones.ById[zoneHere()]
	local point = workspace:GetAttribute("Guide_mine_" .. zone.Id)
	if Gather.Cave then
		Toast.show("You are in the mine. Break rocks and ore veins!", "info")
	elseif point then
		Guide.track({ Id = "mine_" .. zone.Id, Name = zone.Name .. " Mine", Color = zone.Color, Icon = "pickaxe", Point = point, Reach = 26 })
		Manager.close()
	end
end

function Window.start()
	local window = Kit.window({ Name = "Gather", Title = "Gathering", Icon = "axe", Color = GREEN, Width = 960, Height = 560, Parent = Manager.Main })
	local content = window.Content
	local pages = { jobs = new("Frame", { Name = "Jobs", Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50), Alpha = 1, Parent = content }), fish = new("Frame", { Name = "FishPage", Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50), Alpha = 1, Visible = false, Parent = content }) }
	local refresh
	local tabs = Kit.tabs({ Items = { { "jobs", "Tools", GREEN, "axe" }, { "fish", "Fish", Color3.fromRGB(44, 140, 214), "item/fish_carp" } }, Size = UDim2.new(1, 0, 0, 42), Width = 170, Parent = content, Callback = function(id: string)
		for name, page in pages do
			page.Visible = name == id
		end
		refresh()
	end })

	-- ===== Ba nghề =====
	local cards = {}
	for i, job in Config.Jobs do
		local face = Kit.inset({ Name = "Job_" .. job.Id, Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else 5, 0, 0), Size = UDim2.new(1 / 3, if i == 2 then -10 else -5, 1, 0), Parent = pages.jobs })
		new("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(118, 118), Corner = 1, Color = job.Color, Alpha = 0.62, Parent = face })
		local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(150, 142), Sway = 0.5, Parent = face })
		local name = Kit.text({ Position = UDim2.fromOffset(10, 146), Size = UDim2.new(1, -20, 0, 26), TextSize = 21, Parent = face })
		local level = Kit.text({ Position = UDim2.fromOffset(14, 174), Size = UDim2.new(1, -28, 0, 20), TextSize = 15, TextColor3 = job.Color:Lerp(WHITE, 0.45), Parent = face })
		local bar = Kit.bar({ Position = UDim2.fromOffset(18, 197), Size = UDim2.new(1, -36, 0, 18), A = job.Color:Lerp(WHITE, 0.2), B = job.Color, TextSize = 13, Parent = face })
		local info = Kit.text({ Position = UDim2.fromOffset(14, 220), Size = UDim2.new(1, -28, 0, 36), TextSize = 14, TextColor3 = C.Muted, TextWrapped = true, Parent = face })
		local needs = {}
		for n = 1, 5 do
			local y = 264 + (n - 1) * 21
			needs[n] = {
				Kit.text({ Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 20), TextSize = 15, TextXAlignment = LEFT, Parent = face }),
				Kit.text({ Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 20), TextSize = 15, TextXAlignment = RIGHT, Parent = face }),
			}
		end
		local up = Kit.button({ Name = "Upgrade", Text = "Upgrade", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(1, if job.Id == "mine" then -156 else -108, 0, 46), TextSize = 15, Parent = face, Callback = function()
			if job.Id == "fish" then
				Source.angler() -- cần câu chỉ bán ở chỗ người câu cá ngoài bến cảng
				return
			end
			local ok, message = Net.call("UpgradeTool", job.Id)
			Toast.result(ok, message)
			if ok then
				Sound.play("level", 1.2)
			end
		end })
		if job.Id == "mine" then -- chỉ đường tới cửa hầm gần đây
			Kit.button({ Name = "FindMine", Pixel = "pin", PixelSize = 32, Color = C.Orange, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -96, 1, -10), Size = UDim2.fromOffset(44, 46), Parent = face, Callback = guideToMine })
		end
		-- AUTO làm nghề này thay cho đánh quái
		local auto = Kit.button({ Name = "Auto", Text = "AUTO", Color = C.Base, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.fromOffset(78, 46), TextSize = 16, Parent = face, Callback = function()
			local on = not (Combat.Auto and Combat.Job == job.Id)
			if Combat.Auto then
				Combat.setAuto(false)
			end
			if on then
				Combat.setAuto(true, job.Id)
				Manager.close()
			end
		end })
		Combat.Changed:Connect(function()
			local on = Combat.Auto and Combat.Job == job.Id
			auto.set(if on then "ON" else "AUTO", if on then C.Green else C.Base)
		end)
		cards[job.Id] = { View = view, Name = name, Level = level, Bar = bar, Info = info, Needs = needs, Up = up, Shown = 0 }
	end

	local function jobsPage()
		local data = State.Data
		for _, job in Config.Jobs do
			local card, tier = cards[job.Id], data.Tools[job.Id]
			local level, have, need = Config.level(data.Jobs[job.Id])
			if card.Shown ~= tier then
				card.Shown = tier
				card.View.show(Window.tool(job.Id, tier))
			end
			card.Name.Text = `{Config.Tiers[tier].Name} {job.Tool}`
			card.Name.TextColor3 = Config.Tiers[tier].Color:Lerp(WHITE, 0.4)
			card.Level.Text = `{job.Name} Lv.{level}`
			card.Bar.set(if need > 0 then have / need else 1, if need > 0 then `{have}/{need} XP` else "MAX")
			card.Info.Text = job.Hint
			local next = Config.Tiers[tier + 1]
			local lines = {}
			if next then
				if level < next.Level then
					table.insert(lines, { `🔒 {job.Name} level`, `{level}/{next.Level}`, false })
				end
				table.insert(lines, { "🪙 Coins", Format.number(next.Cost.Coins), data.Coins >= next.Cost.Coins })
				for _, item in Items.List do
					local amount = next.Cost.Items[item.Id]
					if amount then
						local own = data.Items[item.Id] or 0
						table.insert(lines, { item.Icon .. " " .. item.Name, `{Format.number(own)}/{amount}`, own >= amount })
					end
				end
			end
			-- bậc 4 cần tới sáu dòng khi chưa đủ cấp nghề: bỏ dòng vàng, câu báo của máy chủ vẫn nói đủ
			if #lines > #card.Needs then
				table.remove(lines, 2)
			end
			local ready = next ~= nil
			for n, pair in card.Needs do
				local line = lines[n]
				pair[1].Visible, pair[2].Visible = line ~= nil, line ~= nil
				if line then
					ready = ready and line[3]
					pair[1].Text, pair[2].Text = line[1], line[2]
					pair[2].TextColor3 = if line[3] then C.Green:Lerp(WHITE, 0.35) else C.Red:Lerp(WHITE, 0.25)
				end
			end
			if job.Id == "fish" then
				card.Up.set(if next then "📍 Fisherman" else "Best tool", if next then Color3.fromRGB(46, 150, 190) else C.Gray)
			else
				card.Up.set(if next then "Upgrade" else "Best tool", if ready then C.Green else C.Gray)
			end
		end
	end

	-- ===== Cá =====
	local grid = Kit.grid({ Size = UDim2.new(1, 0, 1, -58), Parent = pages.fish, Cell = UDim2.fromOffset(120, 128), Gap = UDim2.fromOffset(6, 8) })
	local found = Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -10), Size = UDim2.fromOffset(420, 28), TextSize = 18, TextXAlignment = LEFT, Parent = pages.fish })
	Kit.button({ Name = "Sell", Text = "📍 Sell to a fisherman", Color = Color3.fromRGB(46, 150, 190), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(320, 48), TextSize = 18, Parent = pages.fish, Callback = Source.angler })
	local function fishPage()
		local data = State.Data
		local list, value, kinds = {}, 0, 0
		for _, def in Config.Fish do
			local log, own = data.Fish[def.Id], data.Items[def.Id] or 0
			value += Config.fishValue(def) * own
			kinds += if log then 1 else 0
			table.insert(list, {
				Key = def.Id .. (if log then "" else "?"), Order = def.Index,
				Make = function(parent)
					return Kit.card({
						Rarity = def.Rarity, Title = if log then def.Name else "???", TextSize = 13, Lazy = true, Art = if log then "item/" .. def.Id else "mystery", Parent = parent,
						Callback = function()
							Toast.show(if log then `{def.Name}: {def.Place}, best {data.Fish[def.Id].Best} cm, {Format.number(Config.fishValue(def))} 🪙 each` else `{Rarities[def.Rarity].Name} fish. Lives in {def.Place}`, "info")
						end,
					})
				end,
				Update = function(card)
					card.Mark.Text = if own > 0 then "x" .. own else ""
				end,
			})
		end
		grid.set(list)
		found.Text = `Collection {kinds}/{#Config.Fish}{if value > 0 then "   •   " .. Format.number(value) .. " 🪙" else ""}`
	end

	function refresh()
		if pages.fish.Visible then
			fishPage()
		else
			jobsPage()
		end
	end

	Gather.LeveledUp:Connect(function(id: string, level: number)
		local job = Config.JobById[id]
		Toast.banner(`{job.Name} level {level}`, if id == "fish" then "Rare fish bite more often" else "You work faster and find more", job.Color, 2)
		Sound.play("level", 1.15)
	end)
	-- qua cửa hầm: che màn hình tới khi đã sang bên kia
	Gather.Travel:Connect(function(id: string, inside: boolean)
		local zone = Zones.ById[id]
		local body = Effects.rootOf(game:GetService("Players").LocalPlayer)
		local from = if body then body.Position else Vector3.zero
		local open = Wipe.cover(if inside then zone.Name .. " Mine" else zone.Name, zone.Color)
		Sound.play("open", 0.8)
		local stop = os.clock() + 4
		task.wait(0.5)
		repeat
			task.wait(0.1)
			local now = Effects.rootOf(game:GetService("Players").LocalPlayer)
		until now and (now.Position - from).Magnitude > 200 or os.clock() > stop or os.clock() > stop - 2.5 and now and (now.Position - from).Magnitude < 40
		task.wait(0.2)
		open()
	end)

	-- arg: "fish" mở thẳng trang cá
	Manager.register("Gather", window, function(arg)
		tabs.select(if arg == "fish" then "fish" else "jobs")
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Items or roots.Coins or roots.Tools or roots.Jobs or roots.Fish) then
			refresh()
		end
	end)
end

return Window
