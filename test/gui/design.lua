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
