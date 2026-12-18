config.target = 'starvingdead'

local sd = reqscript('starvingdead')

local DAY = 1200
local YEAR = 12 * 28 * DAY

local tick, year, world

local function new_unit()
    return {race=1, caste=0, sex=1, birth_year=90, birth_time=5000,
        appearance={size_modifier=100, body_modifiers={90, 105}},
        enemy={undead=true}, flags1={inactive=false}, body={physical_attrs={{value=1000}}},
        usable_interaction={time_on_site=0}, animal={vanish_countdown=0}}
end

local function skip_days(days)
    tick = tick + days * DAY
    year, tick = year + tick // YEAR, tick % YEAR
end

-- one decay cycle a day with only this unit on the map; returns the day it is told to vanish
local function run_days(unit, days)
    world.units.active = {unit}
    for day = 1, days do
        skip_days(1)
        unit.usable_interaction.time_on_site = unit.usable_interaction.time_on_site + DAY
        sd.do_decay()
        if unit.animal.vanish_countdown == 1 then return day end
    end
end

config.wrapper = function(test_fn)
    tick, year, world = 0, 100, {units={active={}}}
    mock.patch({{sd, 'state', {decay_rate=1, death_threshold=6, risen={}}},
                {sd, 'df', {global={world=world}}},
                {dfhack.world, 'ReadCurrentTick', function() return tick end},
                {dfhack.world, 'ReadCurrentYear', function() return year end}},
               test_fn)
end

function test.rising_again_keeps_counting()
    expect.nil_(run_days(new_unit(), 70)) -- killed after 70 days
    -- the remains rise as a new unit, which has 168 - 70 days left of the 6 months
    expect.eq(99, run_days(new_unit(), 400))
end

function test.remains_unseen_for_a_year_start_over()
    expect.nil_(run_days(new_unit(), 100))
    skip_days(13 * 28)
    expect.eq(169, run_days(new_unit(), 400))
end
