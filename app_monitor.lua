-- app_monitor.lua
-- Loads all app-specific watchers from app_watchers/

local watchers = {
    require("app_watchers.things"),
}

-- Build a lookup table by app name
local watcherMap = {}
for _, w in ipairs(watchers) do
    watcherMap[w.appName] = w
end

local appWatcher = hs.application.watcher.new(function(appName, eventType, appObject)
    if eventType == hs.application.watcher.activated then
        -- Deactivate all, then activate the matching one
        for _, w in ipairs(watchers) do
            w.onDeactivated()
        end
        if watcherMap[appName] then
            watcherMap[appName].onActivated()
        end
    end
end)

appWatcher:start()
