-- app_watchers/things.lua
-- Hotkey overrides when Things 3 is active

local thingsOverride = hs.hotkey.new({'cmd', 'shift'}, 'c', function()
    local things = hs.application.get("com.culturedcode.ThingsMac")
    if things then
        thingsOverride:disable()
        hs.eventtap.keyStroke({'cmd', 'shift'}, 'c', 0, things)
        hs.timer.doAfter(0.2, function() thingsOverride:enable() end)
    end
end)

local function onActivated()
    thingsOverride:enable()
end

local function onDeactivated()
    thingsOverride:disable()
end

return {
    appName = "Things",
    onActivated = onActivated,
    onDeactivated = onDeactivated,
}
