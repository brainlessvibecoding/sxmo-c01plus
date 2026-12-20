-- The month on Sxmo's desktop (docs/UI.md, "The desktop"), for conky's ${lua_parse calendar}: the weather, if
-- c01-weather fetched it in the last 3 hours (the sky and the temperature, the chance of precipitation in the next 12
-- hours, the place), then the month and the year, the days of the week from Monday, and the weeks, today in conky's
-- colour 1 and the days of the week in its colour 2. All the lines of the weeks have the same number of characters of
-- the monospaced font, so that centred they stay in columns.

local WEATHER = (os.getenv("XDG_CACHE_HOME") or (os.getenv("HOME") .. "/.cache")) .. "/c01-weather"
local ICONS = "DejaVuSansM Nerd Font Propo"

-- an icon of the Nerd Font's Material Design set for a WMO weather code (Open-Meteo's), by day or by night
local function sky(code, day)
	if code == 0 then
		return day and "\u{F0599}" or "\u{F0594}" -- weather-sunny, weather-night
	elseif code <= 2 then
		return day and "\u{F0595}" or "\u{F0F31}" -- weather-partly-cloudy, weather-night-partly-cloudy
	elseif code == 45 or code == 48 then
		return "\u{F0591}" -- weather-fog
	elseif code == 65 or code == 82 then
		return "\u{F0596}" -- weather-pouring
	elseif code >= 51 and code <= 67 or code >= 80 and code <= 82 then
		return "\u{F0597}" -- weather-rainy (drizzle, rain, showers)
	elseif code >= 71 and code <= 77 or code == 85 or code == 86 then
		return "\u{F0598}" -- weather-snowy
	elseif code >= 95 then
		return "\u{F067E}" -- weather-lightning-rainy
	end
	return "\u{F0590}" -- weather-cloudy
end

local function weather_lines()
	local file = io.open(WEATHER)

	if not file then
		return {}
	end

	local line = file:read("l") or ""
	file:close()

	local at, place, temperature, code, day, rain =
		line:match("^(%d+)\t([^\t]*)\t(-?%d+)\t(%d+)\t(%d)\t(%d+)$")

	if not at or os.time() - tonumber(at) > 3 * 3600 then
		return {}
	end
	return {
		"${alignc}${font " .. ICONS .. ":size=20}" .. sky(tonumber(code), day == "1") ..
			"${font Adwaita Sans:size=20} " .. temperature .. "°${font}    ${color2}${font " .. ICONS ..
			":size=14}\u{F058E}${font Adwaita Sans:size=14} " .. rain .. " %${font}${color}",
		"${alignc}${color2}" .. place:gsub("%$", "$$") .. "${color}",
		"${voffset 14}",
	}
end

local function week_line(cells, first)
	return "${alignc}" .. table.concat(cells, " ", first, first + 6)
end

function conky_calendar()
	local today = os.date("*t")
	-- at noon, so that a change of the clocks never moves a date
	local first = os.date("*t", os.time({ year = today.year, month = today.month, day = 1, hour = 12 }))
	local days = os.date("*t", os.time({ year = today.year, month = today.month + 1, day = 0, hour = 12 })).day
	local lines = weather_lines()
	local cells = {}

	lines[#lines + 1] = "${alignc}${font Adwaita Sans:size=17}" .. os.date("%B %Y") .. "${font}"
	lines[#lines + 1] = "${voffset 4}${alignc}${color2}Mo Tu We Th Fr Sa Su${color}"

	-- wday counts from Sunday, 1
	for _ = 1, (first.wday + 5) % 7 do
		cells[#cells + 1] = "  "
	end
	for day = 1, days do
		local cell = string.format("%2d", day)

		if day == today.day then
			cell = "${color1}${font Adwaita Mono:bold:size=13}" .. cell .. "${font}${color}"
		end
		cells[#cells + 1] = cell
	end
	while #cells % 7 ~= 0 do
		cells[#cells + 1] = "  "
	end
	for i = 1, #cells, 7 do
		lines[#lines + 1] = week_line(cells, i)
	end
	return table.concat(lines, "\n")
end
