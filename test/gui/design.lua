config = {
    target = 'gui/design',
    mode = 'fortress',
}

local gui = require('gui')
local design = reqscript('gui/design')

local function with_design(fn)
    dfhack.run_script('gui/design')
    dfhack.with_finalize(
        function() design.view:dismiss() end,
        function() fn(design.view.design_window.subviews.shape) end)
end

function test.opens_with_last_selected_shape()
    mock.patch(design, 'last_shape_idx', 1, function()
        with_design(function(shape)
            expect.eq('Rectangle', shape:getOptionLabel())
            gui.simulateInput(dfhack.gui.getCurViewscreen(true), 'CUSTOM_Z')
            expect.eq('Ellipse', shape:getOptionLabel())
        end)
        with_design(function(shape)
            expect.eq('Ellipse', shape:getOptionLabel())
            gui.simulateInput(dfhack.gui.getCurViewscreen(true), 'CUSTOM_SHIFT_Z')
            gui.simulateInput(dfhack.gui.getCurViewscreen(true), 'CUSTOM_SHIFT_Z')
        end)
        with_design(function(shape)
            expect.eq('FreeForm', shape:getOptionLabel())
        end)
    end)
end

config.target = 'gui/design'
config.mode = 'fortress'

local design = reqscript('gui/design')
local Point = reqscript('internal/design/util').Point

-- returns the x and y of the corner on a map of 100x50 tiles
local function get_corner(anchor_x, anchor_y, x, y, width, height)
    return mock.patch(dfhack.maps, 'getTileSize', mock.func(100, 50), function()
        local corner = design.get_proportional_corner(
            Point{x=anchor_x, y=anchor_y}, Point{x=x, y=y, z=3}, width, height)
        expect.eq(3, corner.z)
        return {corner.x, corner.y}
    end)
end

function test.equal_sides_in_every_direction()
    expect.table_eq({20, 20}, get_corner(10, 10, 20, 13, 1, 1))
    expect.table_eq({0, 20}, get_corner(10, 10, 7, 20, 1, 1))
    expect.table_eq({20, 0}, get_corner(10, 10, 20, 9, 1, 1))
    expect.table_eq({5, 5}, get_corner(10, 10, 5, 8, 1, 1))
    expect.table_eq({10, 10}, get_corner(10, 10, 10, 10, 1, 1))
end

function test.keeps_proportions()
    -- 5x10 shrinks to 1.5x3, rounded to 2x3
    expect.table_eq({11, 12}, get_corner(10, 10, 10, 12, 5, 10))
end

function test.stays_on_the_map()
    expect.table_eq({59, 49}, get_corner(50, 40, 90, 41, 1, 1))
    expect.table_eq({0, 6}, get_corner(5, 1, 0, 30, 1, 1))
    expect.table_eq({69, 49}, get_corner(50, 40, 99, 41, 2, 1))
    -- 30x1 has room for only 3x1 here: never thinner than one tile
    expect.table_eq({99, 10}, get_corner(97, 10, 98, 10, 30, 1))
end

function test.modifier_keys_in_window()
    local mouse_pos, modifiers = xyz2pos(10, 10, 0), {}
    mock.patch({
        {dfhack.gui, 'getMousePos', function() return copyall(mouse_pos) end},
        -- the real mouse may be over the window, which ignores map clicks there
        {dfhack.screen, 'getMousePos', function() end},
        {dfhack.internal, 'getModifiers', function() return modifiers end},
    }, function()
        local screen = design.DesignScreen{}:show()
        local window = screen.design_window

        local function move_mouse(x, y)
            mouse_pos = xyz2pos(x, y, 0)
            screen:onRender()
        end
        local function click(x, y)
            move_mouse(x, y)
            screen:onInput{_MOUSE_L=true}
        end
        local function expect_corner(x, y)
            expect.table_eq({x, y}, {window.marks[2].x, window.marks[2].y})
        end

        dfhack.with_finalize(function() screen:dismiss() end, function()
            click(10, 10)
            modifiers = {shift=true}
            move_mouse(19, 14)
            expect_corner(19, 19)
            -- a Line is not drawn in a box, so the keys do nothing
            window.subviews.shape:setOption(6)
            move_mouse(19, 14)
            expect_corner(19, 14)
            window.subviews.shape:setOption(1)

            modifiers = {}
            move_mouse(19, 14)
            modifiers = {ctrl=true}
            -- 3x1.5 is rounded to 3x2, but the proportions stay 10x5
            move_mouse(12, 10)
            expect_corner(12, 11)
            click(29, 12)
            expect_corner(29, 19)

            -- made square while Ctrl stays held: the next drag keeps it square
            modifiers = {ctrl=true, shift=true}
            click(29, 19)
            click(19, 12)
            modifiers = {ctrl=true}
            click(19, 19)
            move_mouse(29, 12)
            expect_corner(29, 29)

            -- a new shape does not take over the proportions, even if Ctrl was never released
            window:reset()
            click(20, 20)
            move_mouse(22, 26)
            expect_corner(22, 26)

            -- the first end of a Line is still on the mouse when the Line becomes a Rectangle: 3x7 grows to 6x14
            modifiers = {}
            click(22, 26)
            window.subviews.shape:setOption(6)
            click(20, 20)
            window.subviews.shape:setOption(1)
            modifiers = {ctrl=true}
            click(20, 13)
            expect.table_eq({17, 13}, {window.marks[1].x, window.marks[1].y})

            -- rotated to 14x6 while Ctrl stays held: the next drag grows it to 21x9
            window:on_transform('cw')
            click(13, 22)
            move_mouse(6, 22)
            expect_corner(6, 25)
        end)
    end)
end
