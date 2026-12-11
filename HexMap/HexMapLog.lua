-- Enable diagnostics to send HexMap messages to Civ V's Lua.log.
local loggingEnabled = true

function Log(...)
    if not loggingEnabled then
        return
    end

    local parts = {}
    for index = 1, select("#", ...) do
        parts[index] = tostring(select(index, ...))
    end
    print("[HexMap] " .. table.concat(parts, " "))
end
