local M = {}

function M.showNotification(text)
    local screen = hs.screen.mainScreen():frame()
    local w, h = 480, 56
    local canvas = hs.canvas.new({
        x = screen.x + (screen.w - w) / 2,
        y = screen.y + (screen.h - h) / 2,
        w = w,
        h = h,
    })

    canvas:appendElements(
        {
            type = "rectangle",
            action = "fill",
            fillColor = { red = 0.2, green = 0.2, blue = 0.2, alpha = 0.85 },
            roundedRectRadii = { xRadius = 8, yRadius = 8 },
        },
        {
            type = "text",
            text = text,
            textColor = { white = 1, alpha = 1 },
            textSize = 20,
            textAlignment = "center",
            frame = { x = 0, y = 15, w = w, h = h },
            textLineBreak = "truncateTail",
            withShadow = false,
        }
    )

    canvas:show()
    hs.timer.doAfter(1, function() canvas:delete() end)
end

return M
