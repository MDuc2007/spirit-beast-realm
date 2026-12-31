-- Nói chuyện với NPC ở trại của từng vùng: nhận nhiệm vụ cốt truyện kế tiếp, nhiệm vụ đánh boss và nhiệm vụ săn, làm lại được nhiều lần.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local EnemyModels = require(Shared.Models.EnemyModels)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local HeroModels = require(Shared.Models.HeroModels)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Guide = require(UI.Parent.Controllers.Guide)
local State = require(UI.Parent.Controllers.State)
local Bosses = require(UI.Bosses)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local QuestPanel = require(UI.QuestPanel)
local Toast = require(UI.Toast)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left, Top = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Npc", Title = "Quests", Icon = "talk", Color = C.Gold, Width = 900, Height = 570, Parent = Manager.Main })
	local content = window.Content
	local zone = Zones.List[1]

	-- người giao nhiệm vụ
	local side = Kit.inset({ Size = UDim2.new(0, 236, 1, 0), Parent = content })
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(180, 180), Corner = 1, Alpha = 0.6, Parent = side })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(216, 250), Angle = 0.25, Parent = side })
	local name = Kit.text({ Position = UDim2.fromOffset(8, 258), Size = UDim2.new(1, -16, 0, 28), TextSize = 22, Parent = side })
	local place = Kit.text({ Position = UDim2.fromOffset(8, 286), Size = UDim2.new(1, -16, 0, 20), TextSize = 14, TextColor3 = C.Muted, Parent = side })
	local bubble = new("Frame", { Position = UDim2.fromOffset(12, 316), Size = UDim2.new(1, -24, 1, -328), Corner = 12, Color = C.Ink, Alpha = 0.45, Parent = side })
	local speech = Kit.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), TextSize = 16, TextWrapped = true, TextXAlignment = Left, TextYAlignment = Top, Parent = bubble })

	local area = Kit.inset({ Position = UDim2.fromOffset(250, 0), Size = UDim2.new(1, -250, 1, 0), Parent = content })
	local scroll = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), Alpha = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = C.Line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Pad = { 12, 18, 12, 14 }, Parent = area })
	Kit.list(scroll, "y", 9)

	local function card(order: number, height: number, color: Color3, key: string)
		local face = new("Frame", { Name = key, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order, Corner = 10, Color = C.Raised:Lerp(color, 0.12), Alpha = 0.1, ClipsDescendants = true, Parent = scroll })
		new("Frame", { Size = UDim2.new(0, 5, 1, 0), Color = color, Parent = face })
		return face
	end
	local function heading(order: number, text: string, color: Color3)
		Kit.text({ Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order, Text = text, TextSize = 16, TextColor3 = color, TextXAlignment = Left, Parent = scroll })
	end

	-- Nhiệm vụ cốt truyện
	local function story(data, giver)
		local index = data.Quest.Index
		local quest = Quests.Main[index]
		heading(1, if Quests.guiding(data) and zone.Id == "meadow" then "GUIDE  •  how to play" else "STORY QUEST", C.Gold)
		if not quest or (quest.By or quest.Type == "talk" and quest.Target) ~= zone.Id then
			local text = if not quest then "You have finished the whole story!"
				elseif Quests.guiding(data) then `Finish the guide first: {quest.Desc}. You can also skip it.`
				elseif Quests.taken(data) then `Finish your current quest first: {quest.Name}`
				else `{Quests.Givers[quest.By].Name} in {Zones.ById[quest.By].Name} has your next story quest.`
			local face = card(2, 52, C.Line, "Story")
			Kit.text({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -30, 1, 0), Text = text, TextSize = 15, TextColor3 = C.Muted, TextWrapped = true, TextXAlignment = Left, Parent = face })
			return
		end
		local info = QuestPanel.of(index, data.Quest.Progress, data.Hero, data.Level) :: QuestPanel.Info
		local face = card(2, math.max(150, 44 + #info.Rewards * 27), C.Gold, "Story")
		Kit.text({ Position = UDim2.fromOffset(18, 8), Size = UDim2.new(0.58, -26, 0, 26), Text = quest.Name, TextSize = 20, TextColor3 = C.Gold:Lerp(WHITE, 0.3), TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(18, 36), Size = UDim2.new(0.58, -26, 0, 24), Text = `{info.Goal} ({Format.number(info.Progress)}/{Format.number(info.Count)})`, TextSize = 16, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(18, 62), Size = UDim2.new(0.58, -26, 0, 36), Text = info.Hint, TextSize = 13, TextColor3 = C.Muted, TextWrapped = true, TextXAlignment = Left, TextYAlignment = Top, Parent = face })
		local taken = Quests.taken(data) and quest.Type ~= "talk"
		local droppable = Quests.canDrop(data)
		local button = Kit.button({ Name = "TakeQuest", Text = if taken then "In progress" else "Accept", Color = if taken then C.Gray else C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -10), Size = if droppable then UDim2.new(0.29, -20, 0, 38) else UDim2.new(0.58, -34, 0, 38), TextSize = 18, Parent = face, Callback = function()
			if not taken then
				Toast.result(Net.call("TakeQuest", zone.Id))
			end
		end })
		if not taken then
			Kit.pulse(button.Root, true)
		elseif droppable then
			QuestPanel.abandon({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.29, 4, 1, -10), Size = UDim2.new(0.29, -20, 0, 38), TextSize = 16, Parent = face })
		end
		for r, reward in info.Rewards do
			QuestPanel.row(face, UDim2.new(0.58, 6, 0, 10 + (r - 1) * 27), UDim.new(0.42, -16), 24).set(reward)
		end
	end

	-- Săn quái: chọn loại nào cũng được, xong tự nhận thưởng rồi nhận lại
	local function hunts(data)
		heading(3, "BOSS QUEST", C.Red:Lerp(WHITE, 0.3))
		heading(5, "HUNTS  •  repeat as often as you like", C.Pink:Lerp(WHITE, 0.25))
		for i, def in Enemies.ByZone[zone.Id] do
			local on = data.Bounty.Target == def.Id
			local boss = if def.Boss then Bosses.ById[def.Id] else nil
			local need = boss ~= nil and data.Level < def.Level -- boss: chưa đủ cấp thì chưa nhận được
			local face = card(if boss then 4 else 10 + i, 88, if on then C.Green elseif boss then C.Red else zone.Color, "Hunt_" .. def.Id)
			local pic = Kit.viewport({ Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(76, 76), Angle = 0.4, Parent = face })
			pic.show(EnemyModels.rig(def))
			local risky = def.Level > data.Level + 5
			Kit.text({ Position = UDim2.fromOffset(94, 8), Size = UDim2.new(1, -250, 0, 24), Text = if boss then `Defeat {def.Name}` else `Defeat {Quests.HuntCount} {def.Name}`, TextSize = 17, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = face })
			Kit.text({ Position = UDim2.fromOffset(94, 31), Size = UDim2.new(1, -250, 0, 18), Text = if boss then `Lv.{def.Level}  •  {if need then "level up first" else Bosses.status(boss)}` elseif on then `Hunting now: {data.Bounty.Progress}/{data.Bounty.Count}` elseif risky then `Lv.{def.Level}  •  too strong for you` else `Lv.{def.Level}`, TextSize = 13, TextColor3 = if on then C.Green elseif risky then C.Red:Lerp(WHITE, 0.3) else C.Muted, TextXAlignment = Left, Parent = face })
			local rewards = QuestPanel.rewards(F.bountyReward(def, Quests.huntCount(def)))
			local x = 94
			for _, reward in rewards do
				local wide = if reward.Short then 54 else 78
				QuestPanel.row(face, UDim2.fromOffset(x, 54), UDim.new(0, wide), 22).set({ Icon = reward.Icon, Text = reward.Short or reward.Brief or reward.Text, Color = reward.Color, Per = 1 })
				x += wide
			end
			Kit.button({ Name = "Take_" .. def.Id, Text = if on then "Active" elseif need then `Lv.{def.Level}` elseif data.Bounty.Target then "Switch" else "Accept", Color = if on or need then C.Gray elseif risky then C.Orange else C.Green, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(128, 44), TextSize = 17, Parent = face, Callback = function()
				if State.Data.Bounty.Target ~= def.Id then
					local ok, message = Net.call("TakeHunt", zone.Id, def.Id)
					Toast.result(ok, message)
					if ok then
						Guide.track({ Id = def.Id, Name = def.Name, Zone = zone, Hunt = true, Icon = "bounty" }) -- bám ngay con vừa chọn
					end
				end
			end })
		end
	end

	local function refresh()
		local data, giver = State.Data, Quests.Givers[zone.Id]
		name.Text = giver.Name
		name.TextColor3 = zone.Color:Lerp(WHITE, 0.5)
		place.Text = `{zone.Name}  •  Lv.{zone.Level}-{zone.MaxLevel}`
		speech.Text = giver.Hello
		glow.BackgroundColor3 = zone.Color
		Kit.clear(scroll)
		story(data, giver)
		hunts(data)
	end
	Manager.register("Npc", window, function(id)
		zone = Zones.ById[id] or zone
		view.show(HeroModels.rig(Quests.Givers[zone.Id].Hero))
		scroll.CanvasPosition = Vector2.zero
		refresh()
	end)
	Bosses.Changed:Connect(function()
		if window.IsOpen then
			refresh()
		end
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Quest or roots.Bounty or roots.Level) then
			refresh()
		end
	end)
end

return Window
