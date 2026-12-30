config.target = 'catsplosion'

local catsplosion = reqscript('catsplosion')
local utils = require('utils')

local NEMESIS_ID = 2000000000 -- no real nemesis record has this id

-- sets the timer twice and returns the due date, the size of status, how often the mother is in the births list of
-- due_day, and the timer
local function due_date(cur_year_tick, ticks, due_day, info, adventure)
    local unit = {hist_figure_id=7}
    local births = df.global.world.daily_events.births[due_day]
    local hf = df.historical_figure:new()
    hf.nemesis_id = NEMESIS_ID
    local listed = 0
    return dfhack.with_finalize(function() hf:delete() end, function()
        if info then hf.info = {new=true, wounds={new=true, childbirth_year=-1, childbirth_tick=-1}} end
        mock.patch({
            {df.historical_figure, 'find', mock.func(hf)},
            {df.global, 'cur_year', 50},
            {df.global, 'cur_year_tick', cur_year_tick},
            {dfhack.units, 'getCasteRaw', function(race) return race == hf.race and {body_info={body_parts={1, 2, 3}}} end},
            {dfhack.world, 'isAdventureMode', mock.func(adventure or false)},
        }, function()
            catsplosion.set_pregnancy_timer(unit, ticks)
            catsplosion.set_pregnancy_timer(unit, ticks)
        end)
        local idx = utils.linear_index(births, NEMESIS_ID)
        while idx do
            births:erase(idx)
            listed = listed + 1
            idx = utils.linear_index(births, NEMESIS_ID)
        end
        local wounds = hf.info.wounds
        return {wounds.childbirth_year, wounds.childbirth_tick, #wounds.status, listed, unit.pregnancy_timer}
    end)
end

function test.due_this_year()
    expect.table_eq({50, 403199, 3, 1, 100}, due_date(403099, 100, 335))
end

function test.due_next_year()
    expect.table_eq({51, 0, 3, 1, 100}, due_date(403100, 100, 0))
end

function test.keeps_existing_wounds()
    expect.table_eq({50, 150, 0, 1, 100}, due_date(50, 100, 0, true))
end

function test.adventure_mode()
    -- one calendar tick is 144 adventure ticks
    expect.table_eq({50, 1300, 3, 1, 14400}, due_date(1200, 100, 1, false, true))
end

function test.a_day_or_more_is_due_after_the_list_is_read()
    expect.table_eq({50, 1611, 3, 1, 1561}, due_date(50, 1200, 1))
    expect.table_eq({50, 1611, 3, 1, 1112}, due_date(499, 1900, 1))
    expect.table_eq({51, 411, 3, 1, 1611}, due_date(402000, 1200, 0))
end

function test.unit_without_historical_figure()
    local unit = {hist_figure_id=-1}
    catsplosion.set_pregnancy_timer(unit, 100)
    expect.eq(100, unit.pregnancy_timer)
end
