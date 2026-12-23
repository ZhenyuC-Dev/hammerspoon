-- Option-Tab: bring the focused window into the last focused visible stage.
-- Build the frame reader with: swiftc stage_bounds.swift -o stage_bounds
local M = {}
local recent, busy = {}, false
local function remember(w)
    if not w or not w:isStandard() or not w:id() then return end
    for i,v in ipairs(recent) do
        if v:id() == w:id() then table.remove(recent,i) break end
    end
    table.insert(recent,1,w)
    recent[21] = nil
end
local function track(app)
    if M.watch then M.watch:stop() M.watch=nil end
    if not app or app:kind()~=1 then return end
    remember(app:focusedWindow())
    M.watch = app:newWatcher(function()
        if app:isFrontmost() then remember(app:focusedWindow()) end
    end)
    M.watch:start({hs.uielement.watcher.focusedWindowChanged})
end
M.apps = hs.application.watcher.new(function(_,event,app)
    if event==hs.application.watcher.activated then track(app) end
end):start()
track(hs.application.frontmostApplication())

local function ensureReader()
    local path = hs.configdir .. "/stage_bounds"
    local built = hs.fs.attributes(path, "modification")
    local source = hs.fs.attributes(path .. ".swift", "modification")
    if built and (not source or built >= source) then return true end
    local output, ok = hs.execute('cd "' .. hs.configdir .. '" && /usr/bin/swiftc stage_bounds.swift -o stage_bounds 2>&1')
    if not ok then print(output) end
    return ok
end

local function frames()
    local s = hs.execute('"' .. hs.configdir .. '/stage_bounds"')
    local map = {}
    for id,state,x,y,width,height in s:gmatch("(%d+) (%a+) (%-?%d+) (%-?%d+) (%d+) (%d+)") do
        map[tonumber(id)] = {mini=state=="mini", x=tonumber(x), y=tonumber(y),
            w=tonumber(width), h=tonumber(height)}
    end
    return map
end
local function finish(msg)
    print("Stage join",msg or "OK")
    busy = false
    if msg then hs.alert.show(msg) end
end
local function focused()
    local w = hs.window.focusedWindow()
    return w and w:id()
end
local function join()
    local src = hs.window.focusedWindow()
    if not src or not src:isStandard() or src:isFullScreen() then return finish("请选择普通窗口") end
    local id, screen = src:id(), src:screen()
    if not ensureReader() then return finish("编译失败，请检查 Swift 工具链") end
    local map, dest = frames()
    if not map[id] or map[id].mini then return finish("无法识别当前窗口") end
    for _,win in ipairs(recent) do
        local r = map[win:id()]
        if r and r.mini and win:screen()==screen then dest = win break end
    end
    if not dest then return finish("未找到上一组，请先切换一次窗口组") end
    local target = dest:id()
    dest:focus()
    dest:raise()
    local tries = 0
    local function check()
        tries = tries + 1
        local f = frames()
        local r,d = f[id],f[target]
        if focused()==target and d and not d.mini and r and r.mini
            and r.w<=260 and r.h<=260 and math.abs(r.x-screen:fullFrame().x)<240 then
            local old = hs.mouse.absolutePosition()
            local p = {x=r.x,y=r.y}
            local ev = hs.eventtap.event
            hs.mouse.absolutePosition(p)
            ev.newMouseEvent(ev.types.leftMouseDown,p):setFlags({shift=true}):post()
            hs.timer.usleep(15000)
            ev.newMouseEvent(ev.types.leftMouseUp,p):setFlags({shift=true}):post()
            hs.mouse.absolutePosition(old)
            M.step = hs.timer.doAfter(.55,function()
                local after = frames()
                if after[id] and not after[id].mini and after[target] and not after[target].mini then
                    finish()
                else finish("未能合并窗口") end
            end)
        elseif tries<10 then M.step = hs.timer.doAfter(.09,check)
        else finish("未找到对应缩略图") end
    end
    M.step = hs.timer.doAfter(.38,check)
end
M.key = hs.hotkey.bind({"alt"},"tab",function()
    if busy then return end
    busy = true
    M.timeout = hs.timer.doAfter(4,function() busy=false end)
    M.step = hs.timer.doAfter(.05,join)
end)
return M
