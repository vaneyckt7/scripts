config.target = 'deathcause'

-- runs deathcause on a made-up unit and returns the flags of its death incident afterwards
local function incident_flags_after(killed, ...)
    local args = {...}
    local incidents = df.global.world.incidents.all
    return dfhack.with_temp_object(df.unit:new(), function(unit)
        return dfhack.with_temp_object(df.incident:new(), function(incident)
            incident.id = 0x7fffffff -- the vector is sorted by id
            unit.race, unit.caste, unit.hist_figure_id = 0, 0, -1
            unit.flags2.killed = killed
            unit.counters.death_id = incident.id
            return dfhack.with_finalize(function() incidents:erase(#incidents - 1) end, function()
                incidents:insert('#', incident)
                mock.patch(dfhack.gui, 'getSelectedUnit', mock.func(unit), function()
                    dfhack.run_script('deathcause', table.unpack(args))
                end)
                return copyall(incident.flags)
            end)
        end)
    end)
end

function test.only_discover_option_marks_death()
    expect.false_(incident_flags_after(true).discovered)
    local flags = incident_flags_after(true, '--discover')
    expect.true_(flags.discovered)
    expect.true_(flags.announced_missing)
end

function test.living_unit_is_an_error()
    expect.error_match('no death incident to mark', function() incident_flags_after(false, '--discover') end)
end
