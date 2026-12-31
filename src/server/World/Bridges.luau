-- Cầu nối các đảo: ván ghép, cong nhẹ, lan can, đèn lồng, trụ cắm xuống biển.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Build = require(script.Parent.Build)

local part = Build.part
local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local M = Enum.Material

-- Mặt cầu theo phong cách đảo ở đầu xa: { ván sáng, ván tối, trụ }
local STYLE = {
	meadow = { rgb(206, 156, 98), rgb(182, 132, 80), rgb(120, 82, 54) },
	forest = { rgb(148, 108, 72), rgb(126, 90, 60), rgb(78, 58, 46) },
	desert = { rgb(238, 196, 126), rgb(220, 172, 102), rgb(168, 116, 68) },
	snow = { rgb(206, 226, 244), rgb(176, 204, 232), rgb(96, 124, 164) },
	volcano = { rgb(110, 96, 104), rgb(84, 72, 80), rgb(56, 46, 56) },
	crystal = { rgb(178, 152, 226), rgb(152, 124, 206), rgb(92, 70, 148) },
}
-- Chất liệu { mặt cầu, lan can và trụ }
local STUFF = {
	meadow = { M.WoodPlanks, M.Wood }, forest = { M.WoodPlanks, M.Wood }, desert = { M.WoodPlanks, M.Wood },
	snow = { M.WoodPlanks, M.Wood }, volcano = { M.Basalt, M.Slate }, crystal = { M.Pavement, M.Slate },
}

-- Cổng đảo: hai cột ở x = ±w, chân cột chạm đất dưới mặt cầu 6 stud
local function gateway(m, at: CFrame, zone, w: number)
	local id, color = zone.Id, zone.Color
	local glow = { Material = M.Neon, Collide = false }
	local soft = { Collide = false }
	local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, opts)
		return part(m, V(sx, sy, sz), at * CF(x, y, z), c, opts)
	end
	local span = w * 2
	if id == "meadow" then
		-- gỗ sáng quấn hoa lá
		for _, x in { -w, w } do
			b(x, 5, 0, 2.6, 22, 2.6, rgb(150, 104, 66))
			b(x, 7, 0, 3.4, 2, 3.4, rgb(104, 184, 84), soft)
			b(x, 13, 0.4, 3.4, 1.6, 3.4, rgb(104, 184, 84), soft)
		end
		b(0, 16, 0, span + 8, 2, 3, rgb(176, 126, 80))
		b(0, 17.6, 0, span + 3, 1.6, 4, rgb(112, 196, 88), soft)
		for i = -3, 3 do
			b(i * 3, 18.8 - math.abs(i) * 0.2, (i % 2) * 1.4 - 0.7, 1.8, 1.4, 1.8, if i % 2 == 0 then rgb(255, 150, 190) else rgb(255, 224, 110), soft)
		end
	elseif id == "forest" then
		-- cổng torii phủ rêu
		local red = rgb(206, 66, 54)
		for _, x in { -w, w } do
			b(x, 5, 0, 2.6, 22, 2.6, red)
			b(x, -2, 0, 3.8, 6, 3.8, rgb(70, 60, 66))
		end
		b(0, 12.6, 0, span + 3, 1.6, 1.8, red)
		b(0, 16.6, 0, span + 8, 1.8, 2.8, red)
		b(0, 18, 0, span + 11, 1.2, 3.8, rgb(58, 50, 64))
		for _, x in { -1, 1 } do
			b(x * (w + 5), 18.8, 0, 2.6, 1.2, 3.8, rgb(58, 50, 64))
			b(x * (w - 2), 18.9, 0, 5, 0.7, 3.9, rgb(104, 176, 84), soft)
		end
		b(0, 14.6, 0, 3, 3, 2.2, rgb(255, 216, 120))
	elseif id == "desert" then
		-- cổng đá cát có mặt trời
		for _, x in { -w, w } do
			b(x, 4, 0, 4.4, 20, 4.4, rgb(232, 184, 116))
			b(x, 14.6, 0, 5.4, 1.6, 5.4, rgb(206, 146, 84))
			b(x, 6, 0, 4.8, 1.2, 4.8, rgb(66, 170, 190))
			b(x, 11, 0, 4.8, 1.2, 4.8, rgb(66, 170, 190))
		end
		b(0, 17, 0, span + 8, 3.4, 4, rgb(242, 200, 132))
		b(0, 19.2, 0, span + 10, 1, 5, rgb(206, 146, 84))
		b(0, 21.6, 0, 4, 4, 2, rgb(255, 206, 80), glow)
		b(0, 21.6, 0.1, 6, 2, 1.4, rgb(255, 230, 140), glow)
	elseif id == "snow" then
		-- cột băng nhọn
		for _, x in { -w, w } do
			b(x, 4, 0, 4, 20, 4, rgb(166, 220, 250), { Material = M.Glass, Transparency = 0.08 })
			b(x, 16, 0, 2.6, 5, 2.6, rgb(206, 240, 255), { Material = M.Glass, Transparency = 0.08 })
			b(x, 19.4, 0, 1.2, 2.6, 1.2, rgb(230, 250, 255), glow)
			b(x * 1.22, 0, 0.6, 2.4, 10, 2.4, rgb(130, 196, 240), { Material = M.Glass, Transparency = 0.08 })
		end
		b(0, 14.6, 0, span + 1, 2.4, 2.8, rgb(190, 232, 252))
		b(0, 16.1, 0, span + 1.4, 0.8, 3.4, rgb(252, 254, 255))
		for i = -3, 3 do
			b(i * 2.4, 12.8 - (i % 2) * 0.7, 0, 0.9, 1.6 + (i % 2) * 1.4, 0.9, rgb(206, 240, 255), soft)
		end
	elseif id == "volcano" then
		-- đá đen, sừng và dung nham
		for _, x in { -w, w } do
			local s = math.sign(x)
			b(x, 4, 0, 4.6, 20, 4.6, rgb(74, 62, 74))
			b(x, 5, 0, 4.9, 10, 1, rgb(255, 118, 44), glow)
			b(x, 14.8, 0, 5.6, 1.8, 5.6, rgb(54, 44, 56))
			b(x + s * 1.4, 17.6, 0, 2.8, 4, 2.8, rgb(54, 44, 56))
			b(x + s * 0.4, 20.8, 0, 2, 3, 2, rgb(92, 74, 82))
			b(x - s * 0.8, 23, 0, 1.4, 2, 1.4, rgb(255, 140, 60), glow)
		end
		b(0, 15.4, 0, span - 2, 3, 3.4, rgb(66, 54, 66))
		b(0, 15.4, 0, span - 5, 0.8, 3.7, rgb(255, 118, 44), glow)
	else
		-- tinh thể mọc từ cột đá tím
		for _, x in { -w, w } do
			local s = math.sign(x)
			b(x, 3, 0, 4.2, 18, 4.2, rgb(110, 88, 168))
			b(x, 14.4, 0, 2.8, 5.6, 2.8, rgb(178, 108, 255), { Material = M.Glass, Transparency = 0.1 })
			b(x, 18.4, 0, 1.4, 2.8, 1.4, rgb(226, 190, 255), glow)
			b(x + s * 2.6, 6, 0, 2, 9, 2, rgb(110, 226, 255), { Material = M.Glass, Transparency = 0.1 })
			b(x + s * 2.6, 11, 0, 1, 1.8, 1, rgb(200, 246, 255), glow)
			b(x, 8, 0, 4.6, 0.8, 4.6, rgb(255, 130, 230), glow)
		end
		-- thanh ngang vỡ đôi lơ lửng
		b(-w * 0.52, 13.4, 0, w * 0.86, 2.2, 3, rgb(126, 102, 188))
		b(w * 0.52, 14.4, 0, w * 0.86, 2.2, 3, rgb(126, 102, 188))
		b(0, 17.4, 0, 2, 3, 2, rgb(255, 130, 230), glow)
	end
	-- cờ phướn màu đảo hai bên
	for _, x in { -w, w } do
		b(x, 9, if id == "volcano" then 2.7 else 2.4, 2, 6, 0.3, color:Lerp(rgb(255, 255, 255), 0.15), soft)
		b(x, 9.4, if id == "volcano" then 2.9 else 2.6, 1, 2, 0.3, rgb(255, 250, 235), soft)
	end
	local anchor = part(m, V(1, 1, 1), at * CF(0, 18, 0), color, { Transparency = 1, Collide = false })
	Build.label(anchor, zone.Name, `Level {zone.Level} - {zone.MaxLevel}`, color:Lerp(rgb(255, 255, 255), 0.35), 7, 190)
end

local Bridges = {}

function Bridges.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Bridges"
	folder.Parent = root
	local width = WorldMap.BridgeWidth
	for _, s in WorldMap.Bridges do
		local zone = s.Zone
		local style, stuff = STYLE[zone.Id], STUFF[zone.Id]
		local plank, beam = { Material = stuff[1] }, { Material = stuff[2] }
		local m = Build.model(folder, `Bridge_{s.From}_{s.To}`)
		local start = CFrame.lookAt(V(s.A.X, 0, s.A.Y), V(s.B.X, 0, s.B.Y)) -- -Z dọc theo cầu
		-- gộp các đoạn cùng độ cao thành một nhịp
		local spans, from, y = {}, 0, WorldMap.deck(s.Length, 0)
		for t = 1, math.floor(s.Length) do
			local h = WorldMap.deck(s.Length, t)
			if h ~= y or t == math.floor(s.Length) then
				table.insert(spans, { from, t, y })
				from, y = t, h
			end
		end
		for _, span in spans do
			local length, at = span[2] - span[1], (span[1] + span[2]) / 2
			part(m, V(width, 1, length), start * CF(0, span[3] - 0.5, -at), style[1], plank)
			part(m, V(width - 4, 1.2, length), start * CF(0, span[3] - 1.4, -at), style[3], { Material = stuff[2], Shadow = false })
			for _, x in { -1, 1 } do
				part(m, V(1.2, 0.8, length + 0.4), start * CF(x * (width / 2 - 0.6), span[3] + 3.2, -at), style[3], beam)
				part(m, V(1.6, 1.4, length), start * CF(x * (width / 2 - 0.4), span[3] + 0.3, -at), style[2], beam)
			end
		end
		-- cọc lan can, đèn lồng và trụ biển
		local count = math.floor(s.Length / 27)
		for i = 0, count do
			local t = i / count * s.Length
			local h = WorldMap.deck(s.Length, t)
			for _, x in { -1, 1 } do
				local post = start * CF(x * (width / 2 - 0.6), 0, -t)
				local lamp = i % 2 == 0
				part(m, V(1.6, if lamp then 6.4 else 4, 1.6), post * CF(0, h + (if lamp then 3.2 else 2), 0), style[3], beam)
				if lamp then
					local light = part(m, V(2, 2, 2), post * CF(0, h + 7.4, 0), zone.Color:Lerp(rgb(255, 240, 200), 0.35), { Material = M.Neon, Shadow = false, Collide = false })
					part(m, V(2.6, 0.6, 2.6), post * CF(0, h + 8.7, 0), style[3], { Collide = false })
					if x == 1 then
						Build.light(light, zone.Color:Lerp(rgb(255, 240, 200), 0.4), 30, 1.4, true)
					end
				end
				if i % 3 == 0 and WorldMap.land(post.Position.X, post.Position.Z) < h - 3 then
					local bottom = WorldMap.SeaFloor
					part(m, V(3, h - 1.5 - bottom, 3), post * CF(-x * 1.4, (h - 1.5 + bottom) / 2, 0), style[3]:Lerp(rgb(0, 0, 0), 0.15), beam)
					part(m, V(4, 2, 4), post * CF(-x * 1.4, WorldMap.WaterLevel, 0), rgb(150, 156, 170), { Material = M.Cobblestone })
				end
			end
		end
		-- cổng chào mang nét riêng của đảo ở từng đầu; thị trấn đã có cổng lớn, đảo chặng thì để trống
		for _, stop in { { s.From, 3 }, { s.To, s.Length - 3 } } do
			if Zones.ById[stop[1] :: string] then
				local arch = start * CF(0, WorldMap.deck(s.Length, stop[2]), -stop[2])
				gateway(Build.model(m, "Gateway"), arch, Zones.ById[stop[1] :: string], width / 2 + 1.2)
			end
		end
	end
	return folder
end

return Bridges
