--!nonstrict
-- Shows a full-screen cue for the events of the "Daily Routine" calendar.
-- "Run: Put your running clothes on" shows "Run" in large letters with the
-- rest below it. Each event is shown once, at its start or, if the laptop was
-- off or asleep then, as soon as it is back while the event is still running.
-- The event's normal reminder is not affected.

local CALENDAR = "Daily Routine"
-- Events that only get their normal reminder (exact titles).
local SKIP = { ["Food"] = true, ["Sleep"] = true, ["Church St.Bernhard"] = true }

local dataDir = noctalia.pluginDataDir()
local shownPath = dataDir and (dataDir .. "/shown.json")

-- End times of events already shown, so a shell restart doesn't repeat them.
local shown = {}
if shownPath then
	local raw = noctalia.readFile(shownPath)
	local decoded = raw and noctalia.json.decode(raw)
	if type(decoded) == "table" then
		shown = decoded
	end
end

local function save(now)
	for key, endMs in pairs(shown) do
		if now >= endMs then
			shown[key] = nil
		end
	end
	if shownPath then
		noctalia.writeFile(shownPath, noctalia.json.encode(shown))
	end
end

noctalia.setUpdateInterval(5000)

function update()
	local events = noctalia.calendarEvents()
	if events == nil then
		return
	end
	local now = noctalia.nowMs()
	for _, e in ipairs(events) do
		local cue = noctalia.string.trim(e.title or "")
		local wanted = e.calendarName == CALENDAR and cue ~= "" and not SKIP[cue]
		local key = string.format("%s@%d", e.id, e.startMs)
		if wanted and not e.allDay and now >= e.startMs and now < e.endMs and not shown[key] then
			shown[key] = e.endMs
			save(now)
			cue = string.gsub(cue, "%c", " ")
			local title, text = string.match(cue, "^([^:]+):%s*(.*)$")
			noctalia.runAsync({ "routine-cue", title or cue, text or "" })
		end
	end
end
