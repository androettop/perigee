hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Picked in the settings window: "mode|position|scale"
for name, v in pairs(require("saved")("settings.json")) do
    if type(v) == "string" then
        local mode, position, scale = v:match("^(%d+x%d+@[%d.]+)|(%-?%d+x%-?%d+)|([%d.]+)$")
        if mode then hl.monitor({ output = name, mode = mode, position = position, scale = tonumber(scale) }) end
    end
end
