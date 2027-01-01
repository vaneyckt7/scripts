config.target = 'trackstop'

local trackstop = reqscript('trackstop')

local stop1, stop2 = {id=1}, {id=2}

local function get_hovered_stop(mouse_y, scroll_position)
    -- one route with two stops; like a DF vector, the list starts at 0 and errors when read past its end
    local view_stops = setmetatable({}, {
        __len=function() return 3 end,
        __index=function(_, idx)
            if idx < 0 or idx > 2 then error('index out of bounds') end
            return ({stop1, stop2})[idx]
        end,
    })
    local hauling = {scroll_position=scroll_position, view_stops=view_stops}
    local widget = trackstop.HaulingStopOverlay{}
    return mock.patch({
            {trackstop, 'df', {global={plotinfo={hauling=hauling}}}},
            {widget, 'getMousePos', function() if mouse_y then return 0, mouse_y end end},
        },
        function() return (widget:getHoveredStop()) end)
end

function test.hovered_stop()
    expect.nil_(get_hovered_stop(nil, 0), 'mouse is not over the list')
    expect.nil_(get_hovered_stop(2, 0), 'route')
    expect.eq(stop1, get_hovered_stop(3, 0))
    expect.eq(stop1, get_hovered_stop(5, 0))
    expect.eq(stop2, get_hovered_stop(6, 0))
    expect.nil_(get_hovered_stop(9, 0), 'below the last stop')
end

function test.hovered_stop_scrolled()
    expect.eq(stop1, get_hovered_stop(0, 1))
    expect.eq(stop2, get_hovered_stop(3, 1))
    expect.nil_(get_hovered_stop(6, 1), 'below the last stop')
end
