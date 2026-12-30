config.mode = 'fortress'
config.target = 'exterminate'

-- marks units for slaughter instead of killing them, removes the marks again, and returns the ids of the marked units
local function marked_ids(...)
    local before, ids = {}, {}
    for _, unit in ipairs(df.global.world.units.active) do
        before[unit.id] = unit.flags2.slaughter
        unit.flags2.slaughter = false
    end
    local _, status = dfhack.run_command_silent('exterminate', 'all', '-f', '-m', 'butcher', ...)
    for _, unit in ipairs(df.global.world.units.active) do
        if unit.flags2.slaughter then table.insert(ids, unit.id) end
        unit.flags2.slaughter = before[unit.id]
    end
    expect.eq(CR_OK, status)
    return ids
end

function test.percent()
    local total = #marked_ids()
    expect.lt(1, total, 'needs at least 2 units')
    expect.eq(total, #marked_ids('-p', '100'))
    expect.eq(total // 2, #marked_ids('--percent', '50'))
    expect.eq(total // 2, #marked_ids('--thanos'))
    expect.eq(total * 99 // 100, #marked_ids('-p', '99'))
end

function test.limit()
    expect.eq(1, #marked_ids('-l', '1'))
    expect.eq(1, #marked_ids('-l', '1', '-p', '100'))
end

function test.percent_picks_at_random()
    local picked = {}
    for _ = 1, 50 do
        picked[marked_ids('-l', '1', '-p', '100')[1]] = true
    end
    local num_picked = 0
    for _ in pairs(picked) do num_picked = num_picked + 1 end
    expect.lt(1, num_picked)
end

function test.invalid_percent()
    for _, percent in ipairs{'0', '-5', '1.5', '101', 'half'} do
        expect.error_match('percent', curry(dfhack.run_script, 'exterminate', 'list', '-p', percent))
    end
end
