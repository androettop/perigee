hl.env("QT_QPA_PLATFORMTHEME", "qt6ct") -- Qt apps take the colors from there
local ours, dirs = os.getenv("HOME") .. "/.local/state/perigee/xdg", os.getenv("XDG_CONFIG_DIRS") or "/etc/xdg"
if not dirs:find(ours, 1, true) then
    hl.env("XDG_CONFIG_DIRS", ours .. ":" .. dirs) -- and KDE apps, from there
end

local theme = require("theme")
local settings = require("saved")("settings.json")

hl.config({
    general = {
        gaps_in     = math.floor(theme.gaps / 2),
        gaps_out    = math.floor(theme.gaps),
        border_size = theme.border,
        col = {
            active_border   = "rgba(" .. theme.accent:sub(2) .. "73)",
            inactive_border = "rgba(33342fff)",
        },
        layout           = "dwindle",
        resize_on_border = true,
    },
    decoration = {
        rounding = theme.rounding,
        dim_special = 0.5, -- behind the scratchpad
        blur     = { enabled = false },
        shadow   = { enabled = false },
    },
    animations = { enabled = settings.animations ~= false },
    dwindle = { preserve_split = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        allow_session_lock_restore = true, -- lets Quickshell lock again after a crash
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
        background_color        = "rgb(141513)",
    },
})

-- "speed" is in tenths of a second
hl.curve("out", { type = "bezier", points = { { 0.2, 0.9 }, { 0.3, 1 } } })
hl.animation({ leaf = "global",     enabled = true, speed = 1.5, bezier = "out" })
hl.animation({ leaf = "windows",    enabled = true, speed = 1.8, bezier = "out", style = "popin 96%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 1.2, bezier = "out" })
hl.animation({ leaf = "layers",     enabled = true, speed = 1.2, bezier = "out", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.8, bezier = "out", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 1.8, bezier = "out", style = "fade" })

hl.workspace_rule({ workspace = "special:scratch", gaps_out = 30 })

-- The frozen screen of a capture must appear at once
hl.layer_rule({ name = "capture", match = { namespace = "^perigee-(capture|frame)$" }, no_anim = true })
-- The settings window floats in the middle
hl.window_rule({ name = "file properties", match = { class = "^nemo$", title = ".* Properties|Propiedades.*|.* Propiedades" }, float = true, center = true, size = "600 640" })
hl.window_rule({ name = "settings", match = { class = "^org\\.quickshell$" }, float = true, center = true, size = "880 620" })
