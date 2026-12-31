-- Tính năng thu hút & giữ chân người chơi. Đăng mã quà mới ở đây mỗi lần cập nhật / đạt mốc like.
local Social = {}

-- Mã quà tặng (không phân biệt hoa thường). Expires: os.time() hết hạn, bỏ trống = vô thời hạn.
Social.Codes = {
	SPIRIT = { Gems = 100, Items = { heroticket = 1 } },
	WELCOME = { Gems = 50, Items = { luck = 1, petfood = 3 } },
	["1KLIKES"] = { Gems = 150, Items = { gearticket = 3 } },
}

-- Quà theo tổng thời gian chơi trong ngày (phút)
Social.Playtime = {
	{ Minutes = 5, Icon = "💎", Gems = 20 },
	{ Minutes = 10, Icon = "🍖", Items = { petfood = 2, hppotion = 5 } },
	{ Minutes = 20, Icon = "🎫", Items = { gearticket = 1 } },
	{ Minutes = 35, Icon = "🍀", Items = { luck = 1, xp = 1 } },
	{ Minutes = 60, Icon = "🎟️", Items = { heroticket = 1 } },
	{ Minutes = 90, Icon = "👑", Gems = 80, Items = { heroticket = 1, stone = 20 } },
}

-- Chơi cùng bạn bè Roblox trong cùng server: +10% vàng & XP mỗi người, tối đa +50%
Social.FriendBonus = 0.1
Social.FriendBonusMax = 0.5

-- Mời bạn mới: cả hai cùng nhận khi người được mời vào game lần đầu
Social.Referral = { Gems = 100, Items = { heroticket = 1 } }
Social.ReferralMax = 10 -- mỗi người chỉ được thưởng mời tối đa bấy nhiêu lần

-- Điền ID nhóm Roblox của bạn để bật quà vào nhóm (0 = ẩn)
Social.GroupId = 0
Social.GroupReward = { Gems = 100, Items = { heroticket = 1 } }

-- Thứ Bảy, Chủ Nhật (giờ UTC): nhân vàng và XP
Social.WeekendMult = 2
function Social.isWeekend(now: number): boolean
	local day = (now // 86400 + 4) % 7 -- 0 = Chủ Nhật
	return day == 0 or day == 6
end

return Social
