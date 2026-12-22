-- Binds with a description are listed in the help (Super+/). "keys | text" overrides how the keys are shown.
local mod = "SUPER"
local function run(cmd) return hl.dsp.exec_cmd(cmd) end
local function desc(text, options)
    options = options or {}
    options.description = text
    return options
end
local function panel(name) return run("qs ipc call panel toggle " .. name) end

-- Panels. Super alone fires on release, and not if another key was pressed meanwhile.
hl.bind(mod .. " + SUPER_L", panel("open"), desc("Super | open an application", { release = true }))
hl.bind(mod .. " + SUPER_R", panel("open"), { release = true })
hl.bind(mod .. " + V", panel("clipboard"), desc("clipboard"))
hl.bind(mod .. " + period", panel("emoji"), desc("emojis"))
hl.bind(mod .. " + N", panel("notifications"), desc("side panel"))
hl.bind(mod .. " + T", panel("theme"), desc("theme"))

hl.bind(mod .. " + I", run("qs ipc call settings toggle"), desc("settings"))
hl.bind(mod .. " + slash", panel("help"), desc("show the shortcuts"))

-- Windows
hl.bind(mod .. " + Return",      run("kitty"), desc("terminal"))
hl.bind(mod .. " + W",           run([[n=$(xdg-settings get default-web-browser); if [ -n "$n" ]; then exec gtk-launch "$n"; else notify-send -a browser "None installed"; fi]]), desc("browser"))
hl.bind(mod .. " + E",           run("xdg-open ~"), desc("files"))
hl.bind("CTRL + SHIFT + Escape",  run("kitty btop"), desc("task manager"))
hl.bind(mod .. " + Q",           hl.dsp.window.close(), desc("close the window"))
hl.bind(mod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }), desc("float the window"))
hl.bind(mod .. " + F",           hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), desc("fullscreen"))
hl.bind(mod .. " + D",           hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), desc("maximize"))
hl.bind(mod .. " + SHIFT + E",   panel("exit"), desc("power off or log out"))
hl.bind(mod .. " + L",           run("qs ipc call session run lock"), desc("lock"))

local first = { left = true, ["1"] = true } -- describe each series once
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. dir,         hl.dsp.focus({ direction = dir }), first[dir] and desc("Super+arrows | move the focus") or nil)
    hl.bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), first[dir] and desc("Super+Shift+arrows | move the window") or nil)
end
for dir, step in pairs({ left = { -40, 0 }, right = { 40, 0 }, up = { 0, -40 }, down = { 0, 40 } }) do
    hl.bind(mod .. " + CTRL + " .. dir, hl.dsp.window.resize({ x = step[1], y = step[2], relative = true }),
        { repeating = true, description = first[dir] and "Super+Ctrl+arrows | resize" or nil })
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   desc("Super+click | drag the window", { mouse = true }))
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), desc("Super+right click | resize", { mouse = true }))

-- Alt+Tab lists the windows, last used first. Releasing Alt goes to the chosen one.
local switching = false
local function switch(step)
    return function()
        switching = true
        hl.dispatch(run("qs ipc call windows move -- " .. step))
    end
end
hl.bind("ALT + Tab",         switch(1), desc("switch windows"))
hl.bind("ALT + SHIFT + Tab", switch(-1))
hl.bind("ALT + ALT_L", function()
    if switching then hl.dispatch(run("qs ipc call windows choose")) end
    switching = false
end, { release = true, transparent = true, non_consuming = true })

-- Workspaces
for i = 1, 10 do
    local key = i % 10 -- 10 is on the 0 key
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }), first[tostring(i)] and desc("Super+1…0 | go to workspace") or nil)
    hl.bind(mod .. " + ALT + " .. key,   hl.dsp.window.move({ workspace = i, follow = false }), first[tostring(i)] and desc("Super+Alt+1…0 | send the window to workspace") or nil)
end
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e+1" }), desc("Super+wheel | cycle through workspaces"))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad: a workspace that floats over the current one
hl.bind(mod .. " + S",       hl.dsp.workspace.toggle_special("scratch"), desc("show the scratchpad"))
hl.bind(mod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:scratch", follow = false }), desc("send the window to the scratchpad"))

-- Screen zoom that follows the mouse
local function zoom(factor)
    return function()
        local z = hl.get_config("cursor.zoom_factor") * factor
        hl.config({ cursor = { zoom_factor = z < 1.05 and 1 or math.min(z, 8) } })
    end
end
local function zooms(keys, factor, text)
    for i, key in ipairs(keys) do
        hl.bind(mod .. " + " .. key, zoom(factor), { repeating = true, description = i == 1 and text or nil })
    end
end
-- "+" is Shift+= on some layouts and its own key on others
zooms({ "equal", "SHIFT + equal", "plus", "KP_Add" }, 1.25, "Super++ | zoom in")
zooms({ "minus", "KP_Subtract" }, 1 / 1.25, "Super+- | zoom out")

-- Captures. Super+Shift+R again stops the recording.
local screen = [[grim -o "$(hyprctl activeworkspace -j | jq -r .monitor)"]]
hl.bind("Print",              run(screen .. " - | wl-copy"), desc("copy the screen"))
hl.bind(mod .. " + SHIFT + S", run("qs ipc call capture start photo"), desc("take a screenshot"))
hl.bind(mod .. " + SHIFT + R", run("qs ipc call capture start video"), desc("record the screen"))
hl.bind(mod .. " + SHIFT + T", run("qs ipc call capture start text"), desc("copy text from the screen"))
hl.bind(mod .. " + SHIFT + C", run("qs ipc call capture start color"), desc("pick a color from the screen"))
hl.bind("CTRL + Print",       run([[d="$(xdg-user-dir PICTURES)/Screenshots"; f="$d/$(date +%F_%H-%M-%S).png"; mkdir -p "$d" && ]]
    .. screen .. [[ "$f" && wl-copy < "$f" && notify-send -a screenshot "Saved to ${f/#$HOME/\~}"]]), desc("copy and save the screen"))

-- Media keys
local once, repeated = { locked = true }, { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  run("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), repeated)
hl.bind("XF86AudioLowerVolume",  run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), repeated)
hl.bind("XF86AudioMute",         run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), once)
hl.bind("XF86AudioMicMute",      run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), once)
hl.bind("XF86MonBrightnessUp",   run("qs ipc call brightness move 5"), repeated)
hl.bind("XF86MonBrightnessDown", run("qs ipc call brightness move -- -5"), repeated)
hl.bind("XF86AudioPlay",         run("playerctl play-pause"), once)
hl.bind("XF86AudioNext",         run("playerctl next"), once)
hl.bind("XF86AudioPrev",         run("playerctl previous"), once)
