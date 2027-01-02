config.target = {'gui/autodump', 'gui/design', 'gui/pathable', 'gui/quickfort', 'gui/teleport'}
config.mode = 'fortress'

local gui = require('gui')

local design = reqscript('gui/design')
local pathable = reqscript('gui/pathable')
local quickfort = reqscript('gui/quickfort')

local mouse_x, mouse_y, map_pos -- the mouse starts off the map

config.wrapper = function(test_fn)
    mouse_x, mouse_y, map_pos = nil, nil, nil
    mock.patch({
        {dfhack.screen, 'getMousePos', function() return mouse_x, mouse_y end},
        {dfhack.gui, 'getMousePos', function() return map_pos and copyall(map_pos) end},
        -- the tools must follow the mouse also while their ASCII highlights are blinked off
        {gui, 'blink_visible', function() return false end},
    }, test_fn)
end

local function move_mouse(screen, x, y, tile_x, tile_y)
    mouse_x, mouse_y, map_pos = x, y, xyz2pos(tile_x, tile_y, df.global.window_z)
    screen:onRender()
end

-- moves the mouse to a button, with map tile 90, 80 behind it, and clicks it
local function click_button(screen, view)
    local rect = view.frame_body
    move_mouse(screen, rect.x1, rect.y1, 90, 80)
    screen:onInput{_MOUSE_L=true}
    screen:onRender()
end

local function find_button(view, key)
    if view.key == key then return view end
    for _, subview in ipairs(view.subviews) do
        local found = find_button(subview, key)
        if found then return found end
    end
end

-- screen tile 0, 0 is outside of the windows
function test.design_commit()
    local apply_blueprint = mock.func()
    mock.patch(reqscript('quickfort'), 'apply_blueprint', apply_blueprint, function()
        local screen = design.DesignScreen{}:show()
        dfhack.with_finalize(function() screen:dismiss() end, function()
            move_mouse(screen, 0, 0, 10, 10)
            screen:onInput{_MOUSE_L=true}
            move_mouse(screen, 0, 0, 13, 12)
            click_button(screen, find_button(screen.design_window, 'SELECT'))
        end)
    end)
    expect.eq(1, apply_blueprint.call_count)
    local params = apply_blueprint.call_args[1][1]
    expect.table_eq({x=10, y=10, z=df.global.window_z}, params.pos)
    expect.eq(2, #params.data[0])
    expect.eq(3, #params.data[0][0])
end

function test.quickfort_lock_and_undo()
    local do_command = mock.func()
    local screen = quickfort.QuickfortScreen{}
    local window = screen.subviews[1]
    window.show_dialog = function() end
    local refresh_count = 0
    window.refresh_preview = function()
        refresh_count = refresh_count + 1
        window.saved_preview = {tiles={}, bounds={}, total_tiles=0, invalid_tiles=0}
    end
    window.run_quickfort_command = function(_, command)
        do_command(command, copyall(window.saved_cursor))
        return {messages={}, stats={}}
    end
    screen:show()
    dfhack.with_finalize(function() screen:dismiss() end, function()
        mock.patch({
            {quickfort, 'print', mock.func()},
            {reqscript('internal/quickfort/command'), 'finish_commands', mock.func()},
        }, function()
            window.blueprint_name = 'test.csv'
            move_mouse(screen, 0, 0, 10, 10)
            click_button(screen, find_button(window, 'CUSTOM_SHIFT_U'))
            click_button(screen, find_button(window, 'CUSTOM_SHIFT_L'))
            expect.true_(window.cursor_locked)
            local locked_refresh_count = refresh_count
            move_mouse(screen, 0, 0, 20, 20)
            map_pos = nil -- off the map
            screen:onRender()
            expect.eq(locked_refresh_count, refresh_count)
            expect.table_eq(xyz2pos(10, 10, df.global.window_z), window.saved_cursor)
        end)
    end)
    expect.table_eq({{'undo', xyz2pos(10, 10, df.global.window_z)}}, do_command.call_args)
end

function test.pathable_lock_and_unlock()
    local screen = pathable.PathableScreen{}:show()
    local page = screen.subviews.pages.subviews[1]
    local z = df.global.window_z
    dfhack.with_finalize(function()
        df.global.window_z = z
        screen:dismiss()
    end, function()
        move_mouse(screen, 0, 0, 10, 10)
        df.global.window_z = z - 1
        click_button(screen, page.subviews.lock)
        expect.table_eq(xyz2pos(10, 10, z - 1), page.saved_target)
        df.global.window_z = z
        move_mouse(screen, 0, 0, 20, 20)
        expect.table_eq(xyz2pos(10, 10, z - 1), page.saved_target)
        click_button(screen, page.subviews.lock)
        expect.table_eq(xyz2pos(20, 20, z), page.saved_target)
    end)
end

-- draws a selection box from map tile 10, 10 to 13, 12 and then clicks a button
local function click_tool_button(script_name, key, init_window)
    local _, env = dfhack.run_script_with_env(nil, script_name)
    local screen = env.view
    dfhack.with_finalize(function() screen:dismiss() end, function()
        local window, size_label = table.unpack(screen.subviews)
        if init_window then init_window(window) end
        move_mouse(screen, 0, 0, 10, 10)
        screen:onInput{_MOUSE_L=true}
        move_mouse(screen, 0, 0, 13, 12)
        expect.true_(size_label.get_anchor_pos_fn())
        map_pos = nil -- off the map
        expect.nil_(size_label.get_anchor_pos_fn())
        click_button(screen, find_button(window, key))
        expect.false_(size_label.get_anchor_pos_fn())
    end)
end

function test.autodump_dump()
    local get_tile_type = mock.func() -- returns no tile type, so no items are moved
    mock.patch(dfhack.maps, 'getTileType', get_tile_type, function()
        expect.printerr_match('Dump tile not visible', function() click_tool_button('gui/autodump', 'CUSTOM_CTRL_D') end)
    end)
    expect.table_eq({{xyz2pos(13, 12, df.global.window_z)}}, get_tile_type.call_args)
end

function test.teleport_units()
    local teleport = mock.func()
    local unit = {}
    mock.patch(dfhack.units, 'teleport', teleport, function()
        click_tool_button('gui/teleport', 'CUSTOM_CTRL_T', function(window) window.selected_units.list = {unit} end)
    end)
    expect.table_eq({{unit, xyz2pos(13, 12, df.global.window_z)}}, teleport.call_args)
end
