--@ module = true

-- Returns the map tile under the mouse. While the mouse is over the window or off the map, returns the last tile it was
-- over before that, so a click on one of the window's buttons does not act on the map tile hidden behind the window. That
-- tile follows the player to other z-levels.
function get_mouse_map_pos(window)
    local pos = not window:getMouseFramePos() and dfhack.gui.getMousePos()
    if pos then
        window.last_mouse_map_pos = pos
    end
    local last_pos = window.last_mouse_map_pos
    return last_pos and xyz2pos(last_pos.x, last_pos.y, df.global.window_z)
end
