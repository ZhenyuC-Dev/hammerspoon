-- Meta Utils
-- Ctrl+Cmd+R → reload Hammerspoon config

local util = require("util")

hs.hotkey.bind({"ctrl", "cmd"}, "r", function()
    hs.reload()
end)

util.showNotification("Hammerspoon reload complete")
