-- BẢN THƯỜNG: phông tròn, biểu tượng vẽ mượt có viền và bóng sáng. tools/build.sh gắn file này vào Shared.Look của build/SpiritBeastRealm.rbxl
local rgb = Color3.fromRGB
local ROUND = Font.new("rbxasset://fonts/families/FredokaOne.json")

-- bề ngang chữ hoa, số của FredokaOne tính theo cỡ chữ (đo từ file phông)
local ADVANCE: { [string]: number } = {
	A = 0.77, B = 0.65, C = 0.68, D = 0.7, E = 0.64, F = 0.64, G = 0.71, H = 0.7, I = 0.26, J = 0.55, K = 0.64, L = 0.59, M = 0.87,
	N = 0.72, O = 0.78, P = 0.63, Q = 0.83, R = 0.63, S = 0.58, T = 0.73, U = 0.73, V = 0.78, W = 1, X = 0.74, Y = 0.69, Z = 0.64,
	["0"] = 0.61, ["1"] = 0.41, ["2"] = 0.61, ["3"] = 0.61, ["4"] = 0.59, ["5"] = 0.53, ["6"] = 0.56, ["7"] = 0.56, ["8"] = 0.58, ["9"] = 0.56,
	["!"] = 0.27, ["?"] = 0.51, ["."] = 0.24, [","] = 0.24, ["'"] = 0.21, ["-"] = 0.43, ["+"] = 0.53, [":"] = 0.24, ["&"] = 0.75, [" "] = 0.3,
}

return {
	Pixel = false,
	Title = ROUND,
	Button = ROUND,
	Damage = Font.new("rbxasset://fonts/families/LuckiestGuy.json"),
	TitleScale = 1.4,
	Round = 1.5,
	Colors = {
		Ink = rgb(20, 18, 46), Deep = rgb(36, 38, 88), Base = rgb(54, 58, 124), Raised = rgb(72, 78, 156), Line = rgb(132, 142, 220),
		Muted = rgb(204, 210, 244), Gold = rgb(255, 206, 60), Cyan = rgb(46, 178, 255), Pink = rgb(255, 86, 156), Green = rgb(66, 212, 92),
		Red = rgb(255, 72, 88), Purple = rgb(150, 92, 255), Orange = rgb(255, 150, 44), Gray = rgb(98, 100, 150),
	} :: { [string]: Color3 },
	advance = function(char: string): number
		return ADVANCE[char] or 0.62
	end,
}
