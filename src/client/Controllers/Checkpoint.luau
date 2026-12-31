-- Cổng dịch chuyển ở máy người chơi: mặt cổng xoáy và các ô phát sáng (chỉ sáng khi người này đã mở khoá), cảnh mở khoá, bước vào cổng thì mở bảng Portals.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Checkpoints = require(Shared.Config.Checkpoints)
local GateModels = require(Shared.Models.GateModels)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local UI = script.Parent.Parent.UI
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local Combat = require(script.Parent.Combat)
local Effects = require(script.Parent.Effects)
local Guide = require(script.Parent.Guide)
local Pixels = require(script.Parent.Pixels)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)

local Checkpoint = {}
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local WHITE, OFF = Color3.new(1, 1, 1), Color3.fromRGB(74, 70, 100)
local RANGE = 170 -- xa hơn thì mặt cổng đứng yên
local gates: { [Instance]: any } = {}
local folder: Folder

local function block(size: Vector3, cf: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Size, part.CFrame, part.Color = size, cf, color
	part.Parent = folder
	return part
end

local function light(gate, on: boolean)
	gate.On = on
	for _, rune in gate.Runes do
		rune.Color = if on then gate.Shades[2] else OFF
		rune.Material = if on then M.Neon else M.SmoothPlastic
	end
	for _, tile in gate.Tiles do
		tile.Part.Transparency = if on then 0.12 else 1
		tile.Shade = 0
	end
	gate.Light.Enabled = on
end

local function add(anchor: Instance)
	local point = Checkpoints.ById[anchor:GetAttribute("Checkpoint") :: any]
	if not point or gates[anchor] then
		return
	end
	local cf = Checkpoints.frame(point)
	local gate = { Point = point, CF = cf, Middle = (cf * CF(GateModels.Middle)).Position, Shades = GateModels.shades(point.Color), Runes = {}, Tiles = {}, Crystal = {}, On = false, OpenAt = 0 } :: any
	for _, spec in GateModels.runes() do
		local part = block(spec[1], cf * spec[2], OFF)
		table.insert(gate.Runes, part)
		if spec[3] == "crystal" then
			table.insert(gate.Crystal, { Part = part, CF = part.CFrame })
		end
	end
	if not Look.Pixel then
		-- mặt cổng mượt: ba lớp bầu dục sáng dần vào giữa và hai dải hạt xoắn quay liên tục
		local wide, tall = 0, 0
		for _, cell in GateModels.Cells do
			wide, tall = math.max(wide, math.abs(cell[1]) + 0.5), math.max(tall, math.abs(cell[2]) + 0.5)
		end
		wide, tall = wide * GateModels.Tile, tall * GateModels.Tile
		local function round(size: Vector3, color: Color3, item)
			local part = block(size, cf * CF(GateModels.Middle), color)
			part.Material = M.Neon
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
			item.Part, item.Shade, item.Size = part, 0, size
			table.insert(gate.Tiles, item)
		end
		for i, k in { 1, 0.72, 0.4 } do
			round(V(wide * 2 * k, tall * 2 * k, 0.3 + i * 0.16), gate.Shades[5 - i], { Reach = i, Disc = true, Beat = i })
		end
		for arm = 0, 1 do
			for j = 1, 9 do
				local s = 1.5 - j * 0.09
				round(V(s, s, 1.1), gate.Shades[if j < 5 then 1 else 2], { Reach = j * 0.5, Turn = arm * math.pi + j * 0.42, Far = j / 9 * 0.92, W = wide, H = tall })
			end
		end
	end
	for _, cell in if Look.Pixel then GateModels.Cells else {} do
		local part = block(V(GateModels.Tile, GateModels.Tile, 0.5), cf * CF(GateModels.Middle + V(cell[1], cell[2], 0) * GateModels.Tile), point.Color)
		part.Material = M.Neon
		table.insert(gate.Tiles, { Part = part, Cell = cell, Reach = math.max(math.abs(cell[1]), math.abs(cell[2])), Shade = 0 })
	end
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = point.Color, 34, 2
	lamp.Parent = gate.Runes[#gate.Runes]
	gate.Light = lamp
	gates[anchor] = gate
	light(gate, Checkpoints.has(State.Data, point.Id))
end

local function remove(anchor: Instance)
	local gate = gates[anchor]
	if gate then
		gates[anchor] = nil
		for _, part in gate.Runes do
			part:Destroy()
		end
		for _, tile in gate.Tiles do
			tile.Part:Destroy()
		end
	end
end

-- Hạt bay quanh chỗ vừa bước ra
function Checkpoint.arrive(id: string)
	local point = Checkpoints.ById[id]
	local at = Checkpoints.arrival(point) - V(0, 1.6, 0)
	Pixels.ring(at, 9, point.Color, { Life = 0.5 })
	Pixels.burst(at + V(0, 3, 0), point.Color, 16, { Speed = 20, Up = 0.9, Life = 0.7, Size = 0.6, Floor = at.Y, Colors = { WHITE, point.Color } })
end

-- Cổng thức dậy: hạt tụ vào, mặt cổng loang từ giữa ra, cột sáng và vòng sáng dưới chân
local function awaken(gate)
	local color, base = gate.Point.Color, gate.CF.Position + V(0, 1.2, 0)
	light(gate, true)
	gate.OpenAt = os.clock() + 0.55
	Pixels.gather(gate.Middle, 14, color, 24, 0.55, { Colors = gate.Shades })
	Pixels.flash(gate.Middle, color, 46, 6, 0.9)
	for i = 1, 3 do
		Pixels.ring(base, 8 + i * 6, if i == 2 then WHITE else color, { Delay = 0.5 + i * 0.12, Life = 0.7 })
	end
	for i = 0, 14 do
		local s = 5 - (i % 2) * 1.4 - i * 0.12
		Pixels.spawn({ CF = gate.CF * CF(0, 24 + i * 3.4, 0), Size = V(s, 3.2, s), Delay = 0.5 + i * 0.035, Life = 1.5, Alpha = 0.4, Grow = 0.12, Hold = 0.7, End = 0.1, Colors = { WHITE, gate.Shades[2], color } })
	end
	Pixels.burst(gate.Middle, color, 30, { Delay = 0.55, Speed = 34, Up = 0.8, Life = 1.1, Size = 0.9, Floor = base.Y, Colors = gate.Shades })
	Effects.shake(0.8)
end

function Checkpoint.start()
	folder = Instance.new("Folder")
	folder.Name = "PortalGlow"
	folder.Parent = Workspace
	CollectionService:GetInstanceAddedSignal("Checkpoint"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Checkpoint"):Connect(remove)
	for _, anchor in CollectionService:GetTagged("Checkpoint") do
		add(anchor)
	end

	Net.on("Checkpoint", function(id: string, gems: number)
		local point = Checkpoints.ById[id]
		for _, gate in gates do
			if gate.Point == point and not gate.On then
				awaken(gate)
			end
		end
		if Guide.Track and Guide.Track.Checkpoint == id then
			Guide.track(nil)
		end
		Sound.play("reveal", 0.9)
		Sound.play("level", 1.2)
		Toast.banner("Checkpoint!", `{point.Icon} {point.Name} portal unlocked. Travel here anytime!`, point.Color, 4)
		-- gói dữ liệu có thể tới sau tin này một nhịp
		local count = Checkpoints.count(State.Data) + (if Checkpoints.has(State.Data, id) then 0 else 1)
		Toast.show(`Checkpoint {count}/{Checkpoints.Total} unlocked! +{gems} 💎`, "success")
	end)
	State.watch({ "Checkpoints" }, function(data)
		for _, gate in gates do
			local on = Checkpoints.has(data, gate.Point.Id)
			-- vừa mở khoá thì để cảnh thức dậy tự bật
			if gate.On and not on then
				light(gate, false)
			elseif on and not gate.On then
				task.delay(0.5, function()
					if not gate.On then
						light(gate, true)
					end
				end)
			end
		end
	end)

	-- Bản pixel: xoáy nhích từng nấc 10 lần mỗi giây. Bản thường: quay liền
	local inside: any, tick = nil, 0
	local opened: any = nil -- bảng Portals do bước vào cổng mà mở
	Combat.Changed:Connect(function()
		if Combat.Auto and inside and opened and Manager.Current == opened then
			Manager.close() -- bảng tự mở lúc bước vào cổng, giờ AUTO chạy tiếp
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		tick += dt
		if tick < (if Look.Pixel then 0.1 else 1 / 30) then
			return
		end
		tick = 0
		local root, now = Effects.rootOf(Players.LocalPlayer), os.clock()
		if not root then
			return
		end
		local near: any = nil
		for _, gate in gates do
			local away = (root.Position - gate.Middle).Magnitude
			if gate.On and away < RANGE then
				local open = (now - gate.OpenAt) * 9 -- số vòng ô đã loang ra
				if not Look.Pixel then
					for _, tile in gate.Tiles do
						local k = math.clamp(open - tile.Reach, 0, 1)
						tile.Part.Transparency = if k <= 0 then 1 elseif tile.Disc then 0.3 else 0.1
						if tile.Disc then
							tile.Part.Size = tile.Size * math.max(0.05, k * (1 + math.sin(now * 2.2 + tile.Beat) * 0.03))
						else
							local a = tile.Turn - now * 1.7
							tile.Part.CFrame = gate.CF * CF(GateModels.Middle + V(math.cos(a) * tile.W * tile.Far, math.sin(a) * tile.H * tile.Far, 0))
						end
					end
				end
				for _, tile in if Look.Pixel then gate.Tiles else {} do
					local shade = if tile.Reach > open then 5 else GateModels.swirl(tile.Cell, now)
					if shade ~= tile.Shade then
						tile.Shade = shade
						tile.Part.Transparency = if shade == 5 then 1 else 0.12
						tile.Part.Color = gate.Shades[math.min(shade, 4)]
					end
				end
				for _, item in gate.Crystal do
					item.Part.CFrame = if Look.Pixel
						then item.CF * CF(0, math.floor(math.sin(now * 2) * 4) / 8, 0) * CFrame.Angles(0, math.floor(now * 6) * 0.2, 0)
						else item.CF * CF(0, math.sin(now * 2) * 0.5, 0) * CFrame.Angles(0, now * 1.2, 0)
				end
			end
			if away < 14 then
				near = gate
			end
		end
		if not near then
			inside = nil
		elseif near.On and now - near.OpenAt > 1 then
			local p = near.CF:PointToObjectSpace(root.Position)
			if math.abs(p.X) < 5 and math.abs(p.Z) < 1.8 and p.Y < 14 then
				if inside ~= near and not Manager.Current and not Combat.Auto then -- AUTO đi ngang qua cổng thì không mở bảng
					Manager.open("Portal")
					opened = Manager.Current
				end
				inside = near
			elseif inside == near and math.abs(p.Z) > 5 then
				inside = nil -- đã bước hẳn ra ngoài: lần sau bước vào lại mở bảng
			end
		end
	end)
end

return Checkpoint
