-- Cốt truyện: biển "!" trên đầu NPC đang có nhiệm vụ cho mình, và phần báo thưởng khi một nhiệm vụ xong (máy chủ tự trao).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Format = require(Shared.Format)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local Quests = require(Shared.Config.Quests)
local Rarities = require(Shared.Config.Rarities)
local Weapons = require(Shared.Config.Weapons)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent.UI
local Icons = require(UI.Icons)
local Toast = require(UI.Toast)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)

local Story = { Signs = {} :: { [string]: any } }
local GOLD = Color3.fromRGB(255, 206, 70)

local function done(index: number)
	local quest = Quests.Main[index]
	local reward = quest.Reward
	Sound.play("level", 1.2)
	Toast.banner("Quest complete!", quest.Name, GOLD, 3)
	Toast.show(`+{Format.number(reward.Coins)} 🪙   +{Format.number(reward.Xp)} XP   +{reward.Gems} 💎`, "success")
	for id, amount in reward.Items or {} do
		Toast.show(`+{amount} {Items.ById[id].Icon} {Items.ById[id].Name}`, "loot:" .. Items.ById[id].Rarity)
	end
	if reward.Weapon then
		local weapon = Weapons.ById[reward.Weapon]
		task.delay(3.4, Toast.banner, "New weapon!", F.weaponName(weapon.Id, Heroes.ById[State.Data.Hero].Style), Rarities[weapon.Rarity].Color, 3.5)
	end
	local follow = Quests.Main[index + 1]
	if follow and follow.By then
		task.delay(2, function()
			if State.Data.Quest.Index == index + 1 and not Quests.taken(State.Data) then
				Toast.show(`Next quest: talk to {Quests.Givers[follow.By].Name} in {Zones.ById[follow.By].Name}`, "info")
			end
		end)
	end
end

--[[
	Làm nổi NPC giao nhiệm vụ:
	- "story": người đó giữ nhiệm vụ cốt truyện kế tiếp: chữ "!" to nhún trên đầu, cột sáng vàng cao thấy từ xa, vòng sáng quay dưới chân.
	- "hunt": chưa nhận săn con nào mà NPC này hợp cấp: chỉ có bong bóng nhỏ trên đầu.
]]
local SIGN = 3.4
local function sign(zoneId: string)
	local at = Folk.at(zoneId, "npc")
	if not at then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "QuestSign_" .. zoneId
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3, alpha: number): Part
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame, part.Color, part.Transparency = name, size, cf, color, alpha
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.Neon
		part.Parent = folder
		return part
	end
	local feet = at - Vector3.new(0, 2.5, 0)
	local anchor = block("Anchor", Vector3.one, CFrame.new(at + Vector3.new(0, 9.4, 0)), GOLD, 1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "QuestSign"
	gui.Size = UDim2.fromScale(SIGN, SIGN)
	gui.MaxDistance = 260
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	Icons.draw(frame, "talk")
	frame.Parent = gui
	gui.Parent = anchor
	-- cột sáng: hai lớp, dựng đứng
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local glow = {}
	for i, layer in { { 1.1, 0.35, Color3.fromRGB(255, 244, 190) }, { 3.4, 0.8, GOLD } } do
		local tall = 90
		local pillar = block("Beam", Vector3.new(tall, layer[1], layer[1]), CFrame.new(feet + Vector3.new(0, 14 + tall / 2, 0)) * up, layer[3], layer[2])
		pillar.Shape = Enum.PartType.Cylinder
		glow[i] = { Part = pillar, Wide = layer[1] }
	end
	-- vòng sáng dưới chân: các vạch quay chậm
	local marks = {}
	for i = 1, 8 do
		marks[i] = block("Ring", Vector3.new(2.1, 0.14, 0.42), CFrame.new(feet), GOLD, 0.15)
	end
	local out = { Gui = gui, Kind = nil :: string? }
	function out.set(kind: string?)
		if out.Kind == kind then
			return
		end
		out.Kind = kind
		folder.Parent = if kind then Workspace else nil
		gui.Enabled = kind ~= nil
		for _, layer in glow do
			layer.Part.Parent = if kind == "story" then folder else nil
		end
		for _, mark in marks do
			mark.Parent = if kind == "story" then folder else nil
		end
	end
	function out.step(now: number)
		if out.Kind == "story" then
			local beat = math.sin(now * 3.2)
			local size = SIGN * (1.55 + 0.12 * beat)
			gui.Size = UDim2.fromScale(size, size)
			anchor.Position = at + Vector3.new(0, 10.2 + math.abs(math.sin(now * 2.4)) * 0.8, 0)
			for i, mark in marks do
				local a = i / 8 * math.pi * 2 + now * 0.7
				mark.CFrame = CFrame.new(feet + Vector3.new(math.cos(a) * 3.7, 0.2, math.sin(a) * 3.7)) * CFrame.Angles(0, -a + math.pi / 2, 0)
			end
			for _, layer in glow do
				local wide = layer.Wide * (1 + 0.14 * beat)
				layer.Part.Size = Vector3.new(90, wide, wide)
			end
		elseif out.Kind then
			gui.Size = UDim2.fromScale(SIGN * 0.8, SIGN * 0.8)
			anchor.Position = at + Vector3.new(0, 9.4, 0)
		end
	end
	return out
end

function Story.start()
	local signs: { [string]: any } = {}
	Story.Signs = signs
	local function refresh()
		local data = State.Data
		local quest = Quests.Main[data.Quest.Index]
		local from = if quest and not Quests.taken(data) then quest.By else nil
		for zoneId in Quests.Givers do
			signs[zoneId] = signs[zoneId] or sign(zoneId)
			if signs[zoneId] then
				signs[zoneId].set(if zoneId == from then "story" elseif not data.Bounty.Target and F.topZone(data.Level).Id == zoneId then "hunt" else nil)
			end
		end
	end
	for zoneId in Quests.Givers do
		Workspace:GetAttributeChangedSignal("Guide_npc_" .. zoneId):Connect(refresh)
	end
	State.watch({ "Quest", "Bounty", "Level", "Hero" }, refresh)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, one in signs do
			if one.Kind then
				one.step(now)
			end
		end
	end)
	Net.on("QuestDone", done)
end

return Story
