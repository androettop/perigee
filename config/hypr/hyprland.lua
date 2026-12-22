require("monitors")
require("input")
require("appearance")
require("keybinds")
require("autostart")

-- Your own binds and rules go in user.lua, next to this file: updates keep it.
local user = io.open(os.getenv("HOME") .. "/.config/hypr/user.lua")
if user then
    user:close()
    require("user")
end
