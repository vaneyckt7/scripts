config = {
    target = 'gui/design',
    mode = 'fortress',
}

local utils = require('utils')
local design = reqscript('gui/design')
local shapes = reqscript('internal/design/shapes')

-- the names of the options that are shown for the selected shape, from top to bottom
local function get_shown_names(view, option_names, shown_names)
    for _, subview in ipairs(view.subviews) do
        if utils.getval(subview.visible) then
            local name = tostring(utils.getval(subview.label)):match('^(.-):')
            if option_names[name] then table.insert(shown_names, name) end
            get_shown_names(subview, option_names, shown_names)
        end
    end
    return shown_names
end

local function check_order(shape_name, keys, expected_names)
    local _, shape = utils.linear_index(shapes.all_shapes, shape_name, 'name')
    -- a table whose pairs() order is known, and is not the expected one
    local options = utils.OrderedTable()
    for _, key in ipairs(keys) do options[key] = shape.options[key] end
    mock.patch(shape, 'options', options, function()
        local screen = design.DesignScreen{}:show()
        local window = screen.design_window
        window.subviews.shape:setOption(shape)
        expect.table_eq(expected_names, get_shown_names(window, utils.invert(expected_names), {}))
        screen:dismiss()
    end)
end

function test.shape_options_are_sorted_by_name()
    check_order('Star', {'total_points', 'next_point_offset', 'thickness', 'hollow'},
        {'Hollow', 'Line thickness', 'Next point offset', 'Total points'})
    check_order('Rows', {'vertical', 'spacing', 'horizontal'}, {'Horizontal', 'Vertical', 'Spacing'})
end
