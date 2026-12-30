config.target = 'gui/blueprint'

local b = reqscript('gui/blueprint')
local dialogs = require('gui.dialogs')
local plugin = require('plugins.blueprint')

-- returns the depth and the cursor argument that the selection is run with
local function commit(first, second, bottom_up)
    local mock_run = mock.func({})
    local window = b.Blueprint{}
    window.subviews.bottom_up:setOption(bottom_up)
    window.mark, window.saved_cursor = first, second
    mock.patch({
            {b, 'print', mock.func()},
            {plugin, 'run', mock_run},
            {dialogs.MessageBox, 'show', mock.func()},
        },
        function() window:commit(second) end)
    local args = mock_run.call_args[1]
    return {args[3], args[5]}
end

function test.z_levels()
    local low, high = xyz2pos(10, 20, 30), xyz2pos(11, 22, 33)
    for _,corners in ipairs{{low, high}, {high, low}} do
        expect.table_eq({'-4', '--cursor=10,20,33'}, commit(corners[1], corners[2], false))
        expect.table_eq({'4', '--cursor=10,20,30'}, commit(corners[1], corners[2], true))
    end
    expect.table_eq({'1', '--cursor=10,20,30'}, commit(low, low, false))
    expect.table_eq({'1', '--cursor=10,20,30'}, commit(low, low, true))
end

function test.default_is_top_to_bottom()
    expect.false_(b.Blueprint{}.subviews.bottom_up:getOptionValue())
end
