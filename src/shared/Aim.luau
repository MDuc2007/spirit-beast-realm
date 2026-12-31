--[[
	Cách ngắm của từng chiêu. Máy chủ, vạch ngắm và bảng mô tả đọc chung ở đây.
	Kind:
	  line  = theo hướng: luồng, sóng, lướt (Reach = dài, Width = rộng)
	  shot  = theo hướng: đạn và sét chỉ bắt mục tiêu nằm trong làn ngắm rồi mới đuổi theo
	  point = chọn điểm trên đất trong tầm Reach: mưa đòn, hố hút, nhảy giáng (Radius = vùng trúng)
	  cone  = quạt trước mặt (Reach = dài, Arc = góc mở)
	  self  = quanh người, không cần ngắm (Radius)
	Tầm xa gần của mỗi chiêu là Range hoặc Cast trong Config/Skills.
]]
local Aim = { Lane = 9 } -- Lane: bề rộng làn ngắm của đạn khi nhắm người chơi

local KIND = { beam = "line", wave = "line", dash = "line", volley = "shot", chain = "shot", rain = "point", vortex = "point", leap = "point", cone = "cone", fissure = "line", boomerang = "line", flurry = "line", turret = "point" }
local BANDS = { { 28, "Close" }, { 52, "Mid" }, { math.huge, "Long" } }

function Aim.of(skill)
	local kind = KIND[skill.Pattern] or "self"
	local reach, radius = skill.Cast or skill.Range or 0, skill.Radius or 0
	if skill.Pattern == "rain" or skill.Pattern == "nova" or skill.Pattern == "heal" then
		radius = skill.Range
	end
	return { Kind = kind, Reach = if kind == "self" then radius else reach, Radius = radius, Width = if kind == "shot" then Aim.Lane else skill.Width or 0, Arc = skill.Arc }
end

-- "Close", "Mid", "Long"
function Aim.band(skill): string
	local reach = Aim.of(skill).Reach
	for _, band in BANDS do
		if reach <= band[1] then
			return band[2]
		end
	end
	return "Long"
end

-- Chữ trên bảng chiêu: "Long 60m", chiêu quanh người thì "Around 14m", chiêu tự cường hoá thì "Self"
function Aim.label(skill): string
	local aim = Aim.of(skill)
	if aim.Reach <= 0 then
		return "Self"
	end
	return `{if aim.Kind == "self" then "Around" else Aim.band(skill)} {math.floor(aim.Reach)}m`
end

-- Chỗ rơi người chơi chọn: số stud tính từ người, đã giới hạn trong tầm. asked = nil thì lấy hết tầm
function Aim.distance(skill, asked: any): number
	local reach = Aim.of(skill).Reach
	return if type(asked) == "number" and asked == asked then math.clamp(asked, 0, reach) else reach
end

--[[
	Mục tiêu có nằm trong làn đạn không. look: hướng ngắm (đơn vị, phẳng); radius: bán kính mục tiêu.
	Quái được nới rộng dần theo khoảng cách cho dễ đánh, người chơi thì phải ngắm trúng.
	Trả về độ lệch khỏi đường ngắm, nil = ngoài làn.
]]
function Aim.lane(from: Vector3, look: Vector3, at: Vector3, radius: number, person: boolean): number?
	local x, z = at.X - from.X, at.Z - from.Z
	local along, across = x * look.X + z * look.Z, math.abs(x * look.Z - z * look.X)
	if along < -radius then
		return nil
	end
	local half = Aim.Lane / 2 + radius + (if person then 0 else math.max(0, along) * 0.35)
	return if across <= half then across else nil
end

return Aim
