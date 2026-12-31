local Format = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp" }

function Format.number(n: number): string
	n = math.floor(n + 0.5)
	if math.abs(n) < 10000 then
		local s = tostring(n)
		return (s:reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse())
	end
	local i = 1
	local v = n
	while math.abs(v) >= 1000 and i < #SUFFIX do
		v /= 1000
		i += 1
	end
	local text = if v >= 100 then string.format("%d", math.floor(v)) else string.format("%.1f", math.floor(v * 10) / 10)
	return (text:gsub("%.0$", "")) .. SUFFIX[i]
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	local h, m, s = seconds // 3600, (seconds % 3600) // 60, seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function Format.percent(p: number): string
	if p >= 10 then
		return string.format("%.0f%%", p)
	elseif p >= 1 then
		return string.format("%.1f%%", p)
	end
	return string.format("%.2f%%", p)
end

return Format
