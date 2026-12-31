config.target = 'fix/loyaltycascade'

local active = df.global.world.units.active
local activities = df.global.world.activities.all

-- runs the script with one non-citizen unit in a brawl and returns whether the unit is still in it
local function is_fighting_after_fix(is_fort_controlled)
    local unit = df.unit:new()
    unit.id = df.global.unit_next_id
    unit.hist_figure_id = -1

    local side = df.conflict_sidest:new()
    side.unit_ids:insert('#', unit.id)
    local event = df.activity_event_conflictst:new()
    event.sides:insert('#', side)
    local activity = df.activity_entry:new()
    activity.id = df.global.activity_next_id
    activity.type = df.activity_entry_type.Conflict
    activity.events:insert('#', event)
    unit.activities:insert('#', activity.id)

    return dfhack.with_finalize(
        function()
            active:erase(#active - 1)
            activities:erase(#activities - 1)
            unit:delete()
            -- the event's destructor may free the sides it still holds
            event.sides:resize(0)
            event:delete()
            side:delete()
            activity:delete()
        end,
        function()
            active:insert('#', unit)
            activities:insert('#', activity)
            mock.patch({
                {dfhack.units, 'getCitizens', mock.func({})},
                {dfhack.units, 'isFortControlled', function(u) return u == unit and is_fort_controlled end},
            }, function() dfhack.run_script('fix/loyaltycascade') end)
            expect.eq(#side.unit_ids, #unit.activities, 'unit and conflict must agree')
            return #unit.activities > 0
        end)
end

function test.stops_fort_animals()
    expect.false_(is_fighting_after_fix(true))
end

function test.leaves_other_units_alone()
    expect.true_(is_fighting_after_fix(false))
end
