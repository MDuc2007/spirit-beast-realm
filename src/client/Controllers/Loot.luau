-- Đồ rơi từ trùm và rương của các chế độ: vật phẩm văng ra quanh xác trùm, đứng xoay trong cột sáng theo độ hiếm rồi bay về người chơi.
-- Máy chủ đã trao đồ từ trước, ở đây chỉ là hình ảnh và bảng liệt kê.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local GearModels = require(Shared.Models.GearModels)
local Heroes = require(Shared.Config.Heroes)
local ItemModels = require(Shared.Models.ItemModels)
local Items = require(Shared.Config.Items)
local Net = require(Shared.Net)
local PetModels = require(Shared.Models.PetModels)
local Rarities = require(Shared.Config.Rarities)
local UI = script.Parent.Parent.UI
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local Pixels = require(script.Parent.Pixels)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Themes = require(script.Parent.Themes)

local Loot = { Live = 0 }
local localPlayer = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local C = Kit.Colors
local STAY, FLY = 2.4, 0.55 -- giây nằm trên đất, giây bay về

local function root(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Tên hiển thị và model của một món
local function describe(item, scale: number): (string, any)
	if item.Kind == "weapon" then
		local style = Heroes.ById[State.Data.Hero].Style
		return F.weaponName(item.Id, style), (GearModels.weapon(item.Id, scale, style))
	elseif item.Kind == "gear" then
		return item.Name, GearModels.gear(item.Set, item.Slot, scale)
	elseif item.Kind == "pet" then
		return item.Name, PetModels.rig(item.Id, 0, scale)
	end
	local name = Items.ById[item.Id].Name
	return if item.Amount > 1 then `{name} x{item.Amount}` else name, ItemModels.rig(item.Id, scale)
end

-- ===== Vật phẩm trong thế giới =====
local folder: Folder
local flying = {}

local function drop(origin: Vector3, item, index: number, total: number)
	local color, rank = Rarities[item.Rarity].Color, Rarities[item.Rarity].Rank
	-- dựng thử để đo rồi dựng lại cùng một cỡ, món nào cũng dễ thấy
	local _, sample = describe(item, 1)
	local _, size = sample.Model:GetBoundingBox()
	sample.Model:Destroy()
	local name, rig = describe(item, (2.8 + rank * 0.22) / math.max(size.X, size.Y, size.Z, 0.1))
	local angle = index / total * math.pi * 2 + 0.4
	local radius = 5 + (index % 2) * 2.5 + total * 0.35
	local at = origin + V(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	at = V(at.X, Themes.ground(at.X, at.Z, origin.Y - 2), at.Z)

	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = true, false, false, false, false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 1
	beam.Size = V(0.5 + rank * 0.08, 5 + rank * 3, 0.5 + rank * 0.08)
	beam.CFrame = CF(at + V(0, beam.Size.Y / 2, 0))
	beam.Parent = rig.Model
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(200, 24)
	tag.StudsOffsetWorldSpace = V(0, 2.6, 0)
	tag.MaxDistance = 110
	tag.Adornee = rig.Root
	tag.Enabled = false
	Kit.text({ Size = UDim2.fromScale(1, 1), Text = name, TextSize = 16, TextColor3 = color:Lerp(WHITE, 0.35), Outline = 2, Parent = tag })
	tag.Parent = rig.Model
	rig.Root.CFrame = CF(origin)
	rig.Model.Parent = folder
	table.insert(flying, { Rig = rig, Beam = beam, Tag = tag, From = origin, At = at, Color = color, Rank = rank, T = -index * 0.09, Stay = STAY + index * 0.12 })
	Loot.Live += 1
end

local function remove(index: number)
	flying[index].Rig.Model:Destroy()
	table.remove(flying, index)
	Loot.Live -= 1
end

local function step(dt: number)
	for i = #flying, 1, -1 do
		local d = flying[i]
		d.T += dt
		local t = d.T
		if t < 0 then
			continue
		end
		if t < 0.6 then
			-- văng theo đường cong
			local k = t / 0.6
			d.Rig.Root.CFrame = CF(d.From:Lerp(d.At + V(0, 2, 0), k) + V(0, math.sin(k * math.pi) * 9, 0)) * A(k * 9, k * 6, 0)
		elseif t < d.Stay then
			if not d.Landed then
				d.Landed = true
				d.Beam.Transparency = 0.45
				d.Tag.Enabled = true
				Pixels.ring(d.At + V(0, 0.3, 0), 3 + d.Rank * 0.6, d.Color, { Life = 0.35 })
				Pixels.burst(d.At + V(0, 1, 0), d.Color, 5 + d.Rank * 2)
				Sound.play(if d.Rank >= 5 then "reveal" else "pop", 1.1)
			end
			d.Beam.Transparency = 0.5 + math.sin(t * 6) * 0.12
			d.Rig.Root.CFrame = CF(d.At + V(0, 2.1 + math.sin(t * 3) * 0.3, 0)) * A(0, t * 2.4, 0)
		else
			local target = root()
			local k = (t - d.Stay) / FLY
			if not target or k >= 1 or (target.Position - d.At).Magnitude > 260 then
				if target and k >= 1 then
					Pixels.burst(target.Position, d.Color, 6)
					Sound.play("coin")
				end
				remove(i)
				continue
			end
			d.Beam.Transparency, d.Tag.Enabled = 1, false
			local from = d.At + V(0, 2.1, 0)
			d.Rig.Root.CFrame = CF(from:Lerp(target.Position, k * k) + V(0, math.sin(k * math.pi) * 5, 0)) * A(0, t * 14, 0)
		end
	end
end

-- ===== Bảng liệt kê =====
local panel
-- title: id trùm, hoặc chữ sẵn (dungeon, raid, tầng tháp)
local function list(title: string, items)
	if panel then
		panel:Destroy()
	end
	local shown = math.min(#items, if Manager.Touch then 5 else 7)
	local width = math.max(300, shown * 94 + 14)
	local holder = Toast.place("BossLoot", "big", width, 164)
	local frame = Kit.panel({ Size = UDim2.fromScale(1, 1), Alpha = 0.2, Corner = 12, Stroke = { 2.5, C.Gold, 0.1 }, Parent = holder })
	panel = holder
	Kit.text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 26), Text = (if Enemies.ById[title] then Enemies.ById[title].Name:upper() .. " DROPS" else title) .. (if #items > shown then `  +{#items - shown} more` else ""), TextSize = 20, TextColor3 = C.Gold, Outline = 3, Parent = frame })
	for i = 1, shown do
		local item = items[i]
		local name, rig = describe(item, 1)
		local card = Kit.card({ Rarity = item.Rarity, Art = if item.Kind == "item" then "item/" .. item.Id else nil, Title = name, TextSize = 12, Sub = "", Size = UDim2.fromOffset(92, 116), Position = UDim2.new(0.5, (i - (shown + 1) / 2) * 94 - 46, 0, 38), Parent = frame, Rig = function()
			if item.Kind == "weapon" then
				rig.Model:PivotTo(A(0, math.rad(20), math.rad(-38)))
			end
			return rig
		end })
		card.Root.Active = false
		card.Scale.Scale = 0
		Kit.tween(card.Scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, nil, 0.25 + i * 0.08)
	end
	Toast.slide(frame, true)
	task.delay(6.5, function()
		if panel == holder then
			panel = nil
			Toast.slide(frame, false)
			task.wait(0.26)
			holder:Destroy()
		end
	end)
end

function Loot.start()
	folder = Instance.new("Folder")
	folder.Name = "Loot"
	folder.Parent = Workspace
	RunService.RenderStepped:Connect(step)
	Net.on("BossLoot", function(position: Vector3, title: string, items)
		for i, item in items do
			drop(position, item, i, #items)
		end
		Toast.LootUntil = os.clock() + 8
		task.delay(1, function()
			-- chữ VICTORY, RANK và thẻ thành tựu nằm đúng chỗ này: đợi chúng tắt rồi mới hiện
			local stop = os.clock() + 4
			while Toast.busy() and os.clock() < stop do
				task.wait(0.1)
			end
			Toast.LootUntil = os.clock() + 7
			list(title, items)
		end)
		if Rarities[items[1].Rarity].Rank >= 5 then
			task.delay(0.7, Sound.play, "level")
		end
	end)
end

return Loot
