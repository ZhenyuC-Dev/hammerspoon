-- Window Management
--
-- When the window is already snapped to a known position (half or quarter),
-- arrow keys perform incremental/contextual moves instead of jumping to an
-- absolute position:
--
--   half-left  + right → half-right          (slide across, keep height)
--   half-left  + up    → quarter-top-left
--   half-left  + down  → quarter-bottom-left
--   half-left  + left  → (nothing)
--
--   half-right + left  → half-left
--   half-right + up    → quarter-top-right
--   half-right + down  → quarter-bottom-right
--   half-right + right → (nothing)
--
--   quarter-top-left    + right → quarter-top-right
--   quarter-top-left    + down  → half-left
--   quarter-top-left    + left/up → (nothing)
--
--   quarter-top-right   + left  → quarter-top-left
--   quarter-top-right   + down  → half-right
--   quarter-top-right   + right/up → (nothing)
--
--   quarter-bottom-left  + right → quarter-bottom-right
--   quarter-bottom-left  + up    → half-left
--   quarter-bottom-left  + left/down → (nothing)
--
--   quarter-bottom-right + left  → quarter-bottom-left
--   quarter-bottom-right + up    → half-right
--   quarter-bottom-right + right/down → (nothing)
--
-- When the window is not in a known snapped position:
--   left/right → snap to half-left / half-right
--   up/down    → (no-op, no half-top/half-bottom positions exist)

-- ── Positions ────────────────────────────────────────────────────────────────

-- A position is a table { x, y, w, h } expressed as fractions of the screen.
local POSITIONS = {
    ["full"]                 = { x=0,   y=0,   w=1,   h=1   },
    ["half-left"]            = { x=0,   y=0,   w=0.5, h=1   },
    ["half-right"]           = { x=0.5, y=0,   w=0.5, h=1   },
    ["quarter-top-left"]     = { x=0,   y=0,   w=0.5, h=0.5 },
    ["quarter-top-right"]    = { x=0.5, y=0,   w=0.5, h=0.5 },
    ["quarter-bottom-left"]  = { x=0,   y=0.5, w=0.5, h=0.5 },
    ["quarter-bottom-right"] = { x=0.5, y=0.5, w=0.5, h=0.5 },
}

-- ── Transition table ─────────────────────────────────────────────────────────
-- transitions[current_position][direction] = next_position  (nil = no-op)
local TRANSITIONS = {
    ["full"] = {
        left  = "half-left",
        right = "half-right",
    },
    ["half-left"] = {
        right = "half-right",
        up    = "quarter-top-left",
        down  = "quarter-bottom-left",
    },
    ["half-right"] = {
        left  = "half-left",
        up    = "quarter-top-right",
        down  = "quarter-bottom-right",
    },
    ["quarter-top-left"] = {
        right = "quarter-top-right",
        down  = "half-left",
    },
    ["quarter-top-right"] = {
        left  = "quarter-top-left",
        down  = "half-right",
    },
    ["quarter-bottom-left"] = {
        right = "quarter-bottom-right",
        up    = "half-left",
    },
    ["quarter-bottom-right"] = {
        left  = "quarter-bottom-left",
        up    = "half-right",
    },
}

-- ── Helpers ───────────────────────────────────────────────────────────────────

local SNAP_TOLERANCE = 10  -- pixels

local function snapEqual(a, b) return math.abs(a - b) < SNAP_TOLERANCE end

-- Detect whether the focused window is currently in one of the known positions.
-- Returns the position name or nil.
local function detectPosition(win)
    local screen = win:screen():frame()
    local f = win:frame()

    for name, pos in pairs(POSITIONS) do
        if snapEqual(f.x, screen.x + pos.x * screen.w) and
           snapEqual(f.y, screen.y + pos.y * screen.h) and
           snapEqual(f.w, pos.w * screen.w) and
           snapEqual(f.h, pos.h * screen.h) then
            return name
        end
    end
    return nil
end

-- Detect the tile shape of a window based on size alone (ignores x/y position).
-- Returns "half", "quarter-top", "quarter-bottom", or nil.
local function detectShape(win)
    local screen = win:screen():frame()
    local f = win:frame()
    local isHalfW = snapEqual(f.w, screen.w * 0.5)
    local isHalfH = snapEqual(f.h, screen.h * 0.5)
    local isFullH = snapEqual(f.h, screen.h)

    if isHalfW and isFullH  then return "half" end
    if isHalfW and isHalfH then
        local topEdge = snapEqual(f.y, screen.y)
        return topEdge and "quarter-top" or "quarter-bottom"
    end
    return nil
end

-- Apply a named position to the focused window.
local function applyPosition(win, name)
    local pos = POSITIONS[name]
    if not pos then return end
    local screen = win:screen():frame()
    win:setFrame({
        x = screen.x + pos.x * screen.w,
        y = screen.y + pos.y * screen.h,
        w = pos.w * screen.w,
        h = pos.h * screen.h,
    })
end

-- ── Main dispatch ─────────────────────────────────────────────────────────────

local function handleDirection(direction)
    local win = hs.window.focusedWindow()
    if not win then return end

    local current = detectPosition(win)

    if current then
        -- Snapped window: use transition table (no-op if nil)
        local transitions = TRANSITIONS[current] or {}
        local next = transitions[direction]
        if next then applyPosition(win, next) end
        return
    end

    -- Correctly-sized but off-edge: snap to the matching edge position
    local shape = detectShape(win)
    if shape and (direction == "left" or direction == "right") then
        if shape == "half" then
            applyPosition(win, direction == "left" and "half-left" or "half-right")
        elseif shape == "quarter-top" then
            applyPosition(win, direction == "left" and "quarter-top-left" or "quarter-top-right")
        elseif shape == "quarter-bottom" then
            applyPosition(win, direction == "left" and "quarter-bottom-left" or "quarter-bottom-right")
        end
        return
    end

    -- Arbitrary window: snap to the nearest half on left/right
    if direction == "left" then
        applyPosition(win, "half-left")
    elseif direction == "right" then
        applyPosition(win, "half-right")
    end
    -- up/down on an arbitrary window: no-op (no half-top/half-bottom positions)
end

-- ── Keybindings ───────────────────────────────────────────────────────────────

hs.hotkey.bind({"alt", "cmd"}, "left",  function() handleDirection("left")  end)
hs.hotkey.bind({"alt", "cmd"}, "right", function() handleDirection("right") end)
hs.hotkey.bind({"alt", "cmd"}, "up",    function() handleDirection("up")    end)
hs.hotkey.bind({"alt", "cmd"}, "down",  function() handleDirection("down")  end)
hs.hotkey.bind({"alt", "cmd"}, "f", function()
    local win = hs.window.focusedWindow()
    if win then applyPosition(win, "full") end
end)
