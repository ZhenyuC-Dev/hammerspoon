-- Space Management
-- Ctrl+Cmd+1/2/3 → move focused window to space N on the same monitor
--
-- Uses the simulated-click workaround because hs.spaces.moveWindowToSpace
-- is broken on macOS Sequoia (returns true but doesn't actually move).
-- Technique: hold mouse down on window's zoom button, send Ctrl+Fn+Arrow
-- to switch spaces one at a time, release when the window arrives.

local function getUserSpacesForScreen(screenUUID)
    local result = {}
    for k, v in pairs(hs.spaces.allSpaces()) do
        if k == screenUUID then
            for _, spc in ipairs(v) do
                if hs.spaces.spaceType(spc) == "user" then
                    table.insert(result, spc)
                end
            end
            break
        end
    end
    return result
end

local previousSpaceID = nil

local function moveToSpace(targetIndex)
    local win = hs.window.focusedWindow()
    if not win or not win:isStandard() or win:isFullScreen() then
        print("[spaces] no valid window to move")
        return
    end

    local screen = win:screen()
    local userSpaces = getUserSpacesForScreen(screen:getUUID())
    if #userSpaces == 0 then
        print("[spaces] could not get user spaces")
        return
    end

    local targetID = userSpaces[targetIndex]
    if not targetID then
        print("[spaces] space " .. targetIndex .. " not found (only " .. #userSpaces .. " spaces)")
        return
    end

    local initialSpace = hs.spaces.windowSpaces(win)
    if not initialSpace then
        print("[spaces] could not determine window's current space")
        return
    end
    initialSpace = initialSpace[1]

    if initialSpace == targetID then
        print("[spaces] window already on space " .. targetIndex)
        return
    end

    previousSpaceID = initialSpace

    -- Determine direction and number of steps
    local currentIndex = nil
    for i, spc in ipairs(userSpaces) do
        if spc == initialSpace then currentIndex = i; break end
    end
    if not currentIndex then
        print("[spaces] current space not found in user spaces list")
        return
    end

    local steps = targetIndex - currentIndex
    local dir = steps > 0 and "right" or "left"
    steps = math.abs(steps)

    print(string.format("[spaces] moving from space %d to %d (%d steps %s)", currentIndex, targetIndex, steps, dir))

    -- Hold mouse on zoom button and step through spaces one at a time
    local savedCursor = hs.mouse.getRelativePosition()
    local zoomRect = win:zoomButtonRect()
    local clickPoint = hs.geometry(zoomRect):move({-1, -1}).topleft

    hs.eventtap.event.newMouseEvent(hs.eventtap.event.types.leftMouseDown, clickPoint):post()

    local stepsLeft = steps
    local function step()
        if stepsLeft == 0 then
            hs.eventtap.event.newMouseEvent(hs.eventtap.event.types.leftMouseUp, clickPoint):post()
            hs.mouse.setRelativePosition(savedCursor)
            print("[spaces] done")
            return
        end

        -- Wait until windowSpaces is non-nil (window settled in current space)
        hs.timer.waitUntil(
            function()
                local s = hs.spaces.windowSpaces(win)
                return s ~= nil and s[1] ~= nil
            end,
            function()
                local currentSpace = hs.spaces.windowSpaces(win)[1]
                print(string.format("[spaces] step: stepsLeft=%d currentSpace=%s", stepsLeft, tostring(currentSpace)))
                hs.eventtap.keyStroke({"ctrl", "fn"}, dir, 0)
                stepsLeft = stepsLeft - 1
                -- Wait for window to actually move to a different space
                hs.timer.waitUntil(
                    function()
                        local s = hs.spaces.windowSpaces(win)
                        return s ~= nil and s[1] ~= nil and s[1] ~= currentSpace
                    end,
                    step,
                    0.05
                )
            end,
            0.05
        )
    end

    step()
end

local function goBack()
    if not previousSpaceID then
        print("[spaces] no previous space recorded")
        return
    end
    local target = previousSpaceID
    previousSpaceID = nil
    hs.spaces.gotoSpace(target)
end

for i = 1, 3 do
    hs.hotkey.bind({"ctrl", "cmd"}, tostring(i), function() moveToSpace(i) end)
end
hs.hotkey.bind({"ctrl", "cmd"}, "`", goBack)
