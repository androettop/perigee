local s = require("saved")("settings.json")
local layout, variant = (s.keyboard or "us:"):match("^([%w_-]+):([%w_-]*)$")

-- Three fingers sideways change the workspace
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

hl.config({
    input = {
        kb_layout      = layout or "us",
        kb_variant     = variant or "",
        follow_mouse   = s.focusFollowsMouse == false and 0 or 1,
        sensitivity    = s.sensitivity or 0,
        natural_scroll = s.naturalScroll or false,
        touchpad       = { natural_scroll = s.naturalScroll or false },
    },
})
