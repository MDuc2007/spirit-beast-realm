-- Đường nối các vùng: cổng chào mang nét riêng của từng vùng và đèn dọc đường.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local part = Build.part
local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local M = Enum.Material

-- Cổng chào: hai cột ở x = ±w, chân cột cắm xuống đất 6 stud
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
	elseif id == "swamp" then
		-- hai thân cây mục, xương thú và đèn ma
		for _, x in { -w, w } do
			local s = math.sign(x)
			b(x, 5, 0, 3.2, 22, 3.2, rgb(76, 66, 54))
			b(x + s * 1.8, 2, 0.6, 2.4, 14, 2.4, rgb(62, 54, 46))
			b(x, 6, 0, 3.8, 2.2, 3.8, rgb(92, 126, 70), soft)
			b(x - s * 3, 10.4, 0, 1.6, 2.2, 1.6, rgb(150, 255, 130), glow)
			b(x - s * 3, 12.8, 0, 0.4, 2.8, 0.4, rgb(48, 42, 38), soft)
		end
		b(0, 15.2, 0, span + 6, 2.2, 2.6, rgb(86, 74, 58))
		for i = -3, 3 do
			b(i * 2.6, 13 - (i % 2) * 0.6, 0, 0.7, 2.6 + (i % 2) * 1.4, 0.7, rgb(92, 126, 70), soft)
		end
		b(0, 18, 0, 4.4, 3.6, 3.2, rgb(232, 226, 204))
		b(0, 15.9, -0.2, 3, 1.2, 2.6, rgb(214, 206, 182))
		for _, x in { -1, 1 } do
			b(x, 18, 0, 0.9, 1, 3.5, rgb(150, 255, 130), glow)
		end
	elseif id == "sakura" then
		-- cổng thành hai mái, đèn lồng đỏ
		for _, x in { -w, w } do
			local s = math.sign(x)
			b(x, 5, 0, 3, 22, 3, rgb(196, 56, 52))
			b(x, -1, 0, 4.2, 6, 4.2, rgb(196, 186, 180))
			b(x - s * 3, 9.6, 0, 2, 2.8, 2, rgb(255, 110, 90), glow)
			b(x - s * 3, 12, 0, 0.4, 2, 0.4, rgb(58, 50, 64), soft)
		end
		b(0, 13.4, 0, span + 3, 1.6, 2, rgb(196, 56, 52))
		b(0, 16.4, 0, span - 1, 4.4, 2.2, rgb(250, 240, 226))
		b(0, 19.2, 0, span + 9, 1.4, 5.4, rgb(70, 62, 84))
		b(0, 20.4, 0, span + 3, 1.4, 3.4, rgb(70, 62, 84))
		for _, x in { -1, 1 } do
			b(x * (w + 4.6), 20.2, 0, 2, 1.2, 5.4, rgb(232, 186, 88))
		end
		b(0, 16.4, 0, 3.4, 3.4, 2.8, rgb(255, 166, 198))
	elseif id == "thunder" then
		-- đá xanh, cột đồng tích sét
		for _, x in { -w, w } do
			b(x, 3, 0, 4.6, 18, 4.6, rgb(92, 104, 134))
			b(x, 12.6, 0, 5.4, 1.4, 5.4, rgb(70, 80, 108))
			b(x, 17, 0, 1.4, 8, 1.4, rgb(200, 144, 86), { Material = M.Metal })
			b(x, 16, 0, 3, 0.7, 3, rgb(255, 230, 100), glow)
			b(x, 18.6, 0, 2.6, 0.7, 2.6, rgb(255, 230, 100), glow)
			b(x, 22, 0, 2.2, 2.2, 2.2, rgb(170, 216, 255), glow)
		end
		b(0, 14.6, 0, span - 1, 2.6, 3, rgb(108, 122, 154))
		-- tia sét giữa cổng
		b(0.9, 20, 0, 1.6, 3.4, 1, rgb(255, 230, 100), glow)
		b(0, 18.4, 0, 3.4, 1.2, 1, rgb(255, 230, 100), glow)
		b(-0.9, 16.8, 0, 1.6, 3.4, 1, rgb(255, 230, 100), glow)
	elseif id == "sky" then
		-- cột cẩm thạch, vòng hào quang và đôi cánh
		for _, x in { -w, w } do
			local s = math.sign(x)
			b(x, 4, 0, 3.4, 20, 3.4, rgb(248, 244, 234))
			b(x, 0, 0, 4.8, 2.4, 4.8, rgb(232, 194, 104))
			b(x, 14.4, 0, 4.8, 1.4, 4.8, rgb(232, 194, 104))
			for i = 0, 2 do
				b(x + s * (2.6 + i * 1.5), 12 - i * 1.6, 0.4, 1.5, 6.4 - i * 1.4, 0.8, rgb(255, 254, 248), soft)
			end
		end
		b(0, 16, 0, span + 5, 2, 3.4, rgb(250, 246, 238))
		b(0, 17.4, 0, span + 7, 0.8, 4.2, rgb(232, 194, 104))
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			b(math.cos(a) * 3, 21.6 + math.sin(a) * 3, 0, 1.7, 1.7, 0.9, rgb(255, 222, 120), glow)
		end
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

local Gateways = {}
local HALF, LAMPS = 10, 150 -- nửa bề rộng cổng; khoảng cách hai cây đèn liền nhau

function Gateways.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Gateways"
	folder.Parent = root
	for _, link in WorldMap.Links do
		local m = Build.model(folder, `Road_{link.From}_{link.To}`)
		-- vùng nào có quái mới cần cổng; mặt có chữ quay ra ngoài vùng
		for _, stop in { { link.From, link.A }, { link.To, link.B } } do
			local zone, p = Zones.ById[stop[1] :: string], stop[2] :: Vector2
			if zone then
				local y = WorldMap.land(p.X, p.Y)
				gateway(Build.model(m, "Gateway"), CFrame.lookAt(V(p.X, y, p.Y), V(p.X + link.Dir.X, y, p.Y + link.Dir.Y)), zone, HALF)
			end
		end
		local side = Vector2.new(-link.Dir.Y, link.Dir.X)
		for i = 1, math.floor(link.Length / LAMPS) do
			local p = link.A + link.Dir * (i * LAMPS - LAMPS / 2) + side * (if i % 2 == 0 then 11 else -11)
			if WorldMap.lakeShore(p.X, p.Y) > 20 then
				local y = WorldMap.land(p.X, p.Y)
				local face = p + side * (if i % 2 == 0 then -5 else 5)
				Props.lamp(m, CFrame.lookAt(V(p.X, y, p.Y), V(face.X, y, face.Y)), nil)
			end
		end
	end
	return folder
end

return Gateways
