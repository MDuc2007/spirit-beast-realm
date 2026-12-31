-- BẢN PIXEL: phông khối vuông, biểu tượng ghép từ ô vuông. tools/build.sh gắn file này vào Shared.Look của build/SpiritBeastRealm-pixel.rbxl
local PIXEL = Font.new("rbxasset://fonts/families/PressStart2P.json")

return {
	Pixel = true,
	Title = PIXEL, -- tiêu đề ngắn, số lớn
	Button = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy),
	Damage = PIXEL, -- số sát thương
	TitleScale = 1, -- nhân vào TextSize của chữ dùng phông tiêu đề
	Round = 1, -- nhân vào bán kính bo góc
	Colors = {} :: { [string]: Color3 }, -- màu ghi đè lên Kit.Colors
	-- bề ngang một chữ cái của phông tiêu đề, tính theo TextSize
	advance = function(_char: string): number
		return 1
	end,
}
