-- Reads one of the JSON files that the interface saves in ~/.local/state/perigee.
-- Returns a flat table: enough here, since the keys Hyprland needs are never repeated.
return function(name)
    local t = {}
    local f = io.open(os.getenv("HOME") .. "/.local/state/perigee/" .. name)
    if not f then return t end
    for k, v in f:read("a"):gmatch('"([^"]+)"%s*:%s*("?[^,"}%]\n]*"?)') do
        if v:sub(1, 1) == '"' then t[k] = v:sub(2, -2)
        elseif v == "true" or v == "false" then t[k] = v == "true"
        else t[k] = tonumber(v) end
    end
    f:close()
    return t
end
