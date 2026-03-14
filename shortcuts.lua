-- shortcuts.lua
-- Global keyboard shortcuts

local util = require("util")

-- ctrl+cmd+r: Reload Hammerspoon config
hs.hotkey.bind({"ctrl", "cmd"}, "r", function()
    hs.reload()
end)

util.showNotification("Hammerspoon reload complete")

-- alt+t: Open Things 3 and enter search mode (cmd+f) once ready
hs.hotkey.bind({'alt'}, 't', function()
    local bundleID = "com.culturedcode.ThingsMac"
    local app = hs.application.get(bundleID)

    if app and app:isFrontmost() then
        -- Already in front, just trigger search
        hs.eventtap.keyStroke({'cmd'}, 'f', 0, app)
    else
        -- Launch or bring to front, then wait until it's ready
        hs.application.launchOrFocusByBundleID(bundleID)
        hs.timer.waitUntil(
            function()
                local a = hs.application.get(bundleID)
                return a ~= nil and a:isFrontmost()
            end,
            function()
                local a = hs.application.get(bundleID)
                hs.eventtap.keyStroke({'cmd'}, 'f', 0, a)
            end,
            0.1  -- check every 100ms
        )
    end
end)
