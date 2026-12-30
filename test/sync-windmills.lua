config.target = 'sync-windmills'

local function get_windmill(x, y, orient_x, orient_y, is_working)
    return {centerx=x, centery=y, orient_x=orient_x, orient_y=orient_y, is_working=is_working or 1,
        rotation=-1, rotate_timer=-1}
end

local function run(windmills, ...)
    local mock_df = {global={world={buildings={other={WINDMILL=windmills}}}}}
    local args = {...}
    mock.patch(dfhack.BASE_G, 'df', mock_df, function()
        dfhack.run_script('sync-windmills', '-q', table.unpack(args))
    end)
end

function test.wave()
    local windmills = {
        get_windmill(3, 50, 1, 0),
        get_windmill(9, 50, 1, 0),
        get_windmill(3, 50, -1, 0),
        get_windmill(50, 3, 0, 1),
        get_windmill(3, 6, -1, 1),
        get_windmill(3, 50, 1, 0, 0),
    }
    run(windmills, '--wave')
    local expected = {{0, 30}, {1, 15}, {1, 45}, {0, 30}, {0, 30}, {-1, -1}}
    for i, windmill in ipairs(windmills) do
        expect.table_eq(expected[i], {windmill.rotation, windmill.rotate_timer}, 'windmill ' .. i)
    end
end

function test.synchronize()
    local windmills = {get_windmill(3, 50, 1, 0)}
    run(windmills)
    expect.eq(0, windmills[1].rotation)
    expect.eq(0, windmills[1].rotate_timer)
end

function test.wave_with_random_options()
    for _, option in ipairs({'--randomize', '--timing-only'}) do
        expect.error_match('cannot be combined', function() run({}, '--wave', option) end)
    end
end
