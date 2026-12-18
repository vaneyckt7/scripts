config.target = 'item'

local item = reqscript('item')

function test.condition_position()
    local conds = {}
    item.condition_position(conds, xyz2pos(1, 2, 3))
    mock.patch(dfhack.items, 'getPosition', function(pos) return pos.x, pos.y, pos.z end, function()
        expect.true_(conds[1](xyz2pos(1, 2, 3)))
        expect.false_(conds[1](xyz2pos(1, 2, 4)))
    end)
    mock.patch(dfhack.items, 'getPosition', mock.func(), function() -- item has no position
        expect.false_(conds[1]({}))
    end)
end

function test.here_needs_cursor_or_selected_item()
    mock.patch({
        {require('gui.dwarfmode'), 'getCursorPos', mock.func()},
        {dfhack.gui, 'getSelectedItem', mock.func()},
    }, function()
        expect.error_match('needs the keyboard cursor', function()
            dfhack.run_script('item', 'count', '--here')
        end)
    end)
end
