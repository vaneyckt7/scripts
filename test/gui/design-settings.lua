config = {
    target = 'gui/design',
    mode = 'fortress',
}

local json = require('json')
local design = reqscript('gui/design')
local shapes = reqscript('internal/design/shapes')

local CONFIG_FILE = dfhack.getConfigPath() .. '/design-test.json'

local function get_shape(name)
    for _, shape in ipairs(shapes.all_shapes) do
        if shape.name == name then return shape end
    end
end

-- runs fn with a config file of its own, and puts back the shape options, which the test files after this one share
local function with_test_config(fn)
    local patches = {{design, 'config', json.open(CONFIG_FILE)}}
    for _, shape in ipairs(shapes.all_shapes) do
        table.insert(patches, {shape, 'invert', shape.invert})
        for _, option in pairs(shape.options) do table.insert(patches, {option, 'value', option.value}) end
    end
    dfhack.with_finalize(
        function() os.remove(CONFIG_FILE) end,
        function() mock.patch(patches, fn) end)
end

function test.settings_are_kept_after_closing()
    with_test_config(function()
        local rows, rectangle = get_shape('Rows'), get_shape('Rectangle')
        local screen = design.DesignScreen{}:show()
        local subviews = screen.design_window.subviews
        subviews.priority:setOption(6)
        subviews.autocommit:setOption(true)
        subviews.show_guides:setOption(false)
        rows.options.spacing.value = 7
        rectangle.options.hollow.value = true
        rectangle.invert = true
        screen:dismiss()

        -- what a new game session starts with
        rows.options.spacing.value = 3
        rectangle.options.hollow.value = false
        rectangle.invert = false
        design.config = json.open(CONFIG_FILE)

        screen = design.DesignScreen{}:show()
        subviews = screen.design_window.subviews
        expect.eq(6, subviews.priority:getOptionValue())
        expect.true_(subviews.autocommit:getOptionValue())
        expect.false_(subviews.show_guides:getOptionValue())
        expect.eq(7, rows.options.spacing.value)
        expect.true_(rectangle.options.hollow.value)
        expect.true_(rectangle.invert)
        screen:dismiss()
    end)
end

function test.settings_are_saved_when_the_map_is_unloaded()
    with_test_config(function()
        design.view = design.DesignScreen{}:show()
        design.view.design_window.subviews.priority:setOption(6)
        dfhack.onStateChange['gui/design'](SC_MAP_UNLOADED)
        expect.nil_(design.view)
        expect.eq(6, json.open(CONFIG_FILE).data.priority)
    end)
end

function test.invalid_settings_are_ignored()
    with_test_config(function()
        local rows, star = get_shape('Rows'), get_shape('Star')
        rows.options.spacing.value = 3
        star.options.total_points.value = 5
        for _, spacing in ipairs{0, 2.5, 'wide'} do
            design.config.data = {priority=9, autocommit='off',
                shapes={Rows={spacing=spacing, vertical=1}, Star={total_points=20000}, Line=5}}
            local screen = design.DesignScreen{}:show()
            local subviews = screen.design_window.subviews
            expect.eq(4, subviews.priority:getOptionValue())
            expect.eq(false, subviews.autocommit:getOptionValue())
            screen:dismiss()
            expect.eq(3, rows.options.spacing.value)
            expect.eq(true, rows.options.vertical.value)
            expect.eq(5, star.options.total_points.value)
        end
    end)
end
