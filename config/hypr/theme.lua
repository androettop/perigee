-- What was picked in the theme panel. The fallbacks match services/Theme.qml
local t = require("saved")("theme.json")
return {
    accent   = t.accent or "#2b83ff",
    gaps     = t.gaps or 14,
    border   = t.border or 1,
    rounding = t.rounding or 0,
}
