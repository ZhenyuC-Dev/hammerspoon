-- shortcuts.lua
-- Global keyboard shortcuts

local util = require("util")

-- ctrl+cmd+r: Reload Hammerspoon config
hs.hotkey.bind({"ctrl", "cmd"}, "r", function()
    hs.reload()
end)

util.showNotification("Hammerspoon reload complete")

local THINGS_BUNDLE = "com.culturedcode.ThingsMac"

-- alt+t: Open / focus Things 3
hs.hotkey.bind({'alt'}, 't', function()
    hs.application.launchOrFocusByBundleID(THINGS_BUNDLE)
end)

-- alt+y: Open Things 3 and enter search mode (cmd+f) once ready
hs.hotkey.bind({'alt'}, 'y', function()
    hs.application.launchOrFocusByBundleID(THINGS_BUNDLE)
    hs.timer.waitUntil(
        function()
            local a = hs.application.get(THINGS_BUNDLE)
            return a ~= nil and a:isFrontmost()
        end,
        function()
            local a = hs.application.get(THINGS_BUNDLE)
            hs.eventtap.keyStroke({'cmd'}, 'f', 0, a)
        end,
        0.1
    )
end)
