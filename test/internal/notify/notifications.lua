config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')

-- clicks are 'next' or 'previous'; returns the ids of the units that were shown
local function zoom(units, state, clicks)
    local reveal, ids = mock.func(), {}
    local function for_unit(fn)
        notifications.for_iter(units, function(unit) return not unit.gone end, fn)
    end
    mock.patch({
        {dfhack.units, 'getPosition', function(unit) return unit.id, 0, 0 end},
        {dfhack.gui, 'revealInDwarfmodeMap', reveal},
    }, function()
        for i,click in ipairs(clicks) do
            state = notifications.zoom_to_next(for_unit, state, click == 'previous')
            expect.eq(state, reveal.call_args[i] and reveal.call_args[i][1].x)
            table.insert(ids, state)
        end
    end)
    return ids
end

function test.zoom_to_each_unit_in_turn()
    local units = {{id=7}, {id=3}, {id=5}}
    expect.table_eq({3, 5, 7, 3}, zoom(units, nil, {'next', 'next', 'next', 'next'}))
    expect.table_eq({7, 5, 3, 7}, zoom(units, nil, {'previous', 'previous', 'previous', 'previous'}))
    expect.table_eq({5, 3}, zoom(units, 3, {'next', 'previous'}))
end

function test.zoom_goes_on_after_last_shown_unit_is_gone()
    local units = {{id=7}, {id=3}, {id=5, gone=true}, {id=9}}
    expect.table_eq({7}, zoom(units, 5, {'next'}))
    expect.table_eq({3}, zoom(units, 5, {'previous'}))
    units[4].gone = true
    expect.table_eq({3}, zoom(units, 9, {'next'}))
end

function test.zoom_without_units()
    expect.table_eq({}, zoom({{id=3, gone=true}}, 3, {'next', 'previous'}))
end
