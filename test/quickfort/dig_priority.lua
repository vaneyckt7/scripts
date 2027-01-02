config.mode = 'fortress'
config.target = 'quickfort'

local quickfort = reqscript('quickfort')

local function get_priority_event(block_events)
    for i, event in ipairs(block_events) do
        if df.block_square_event_designation_priorityst:is_instance(event) then return event, i end
    end
end

function test.other_tiles_get_default_priority()
    -- a hidden tile at the bottom of the map: quickfort designates any hidden tile
    local pos = xyz2pos(24, 24, 0)
    local block_events = dfhack.maps.getTileBlock(pos).block_events
    expect.true_(dfhack.maps.getTileFlags(pos).hidden)
    expect.nil_(get_priority_event(block_events))
    dfhack.with_finalize(function()
        quickfort.apply_blueprint{mode='dig', data='h', pos=pos, command='undo'}
        local event, i = get_priority_event(block_events)
        block_events:erase(i)
        event:delete()
    end, function()
        quickfort.apply_blueprint{mode='dig', data='h2', pos=pos}
        for x, column in ipairs(get_priority_event(block_events).priority) do
            for y, priority in ipairs(column) do
                expect.eq(x == 8 and y == 8 and 2000 or 4000, priority, ('%d, %d'):format(x, y))
            end
        end
    end)
end
