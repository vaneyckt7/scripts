config = {
    mode = 'fortress',
    target = 'full-heal',
}

local full_heal = reqscript('full-heal')

function test.resurrected_unit_has_no_death_incident()
    local unit = dfhack.units.getCitizens(true)[1]
    unit.flags2.killed = true
    unit.counters.death_id = 0
    full_heal.heal(unit, true)
    expect.false_(unit.flags2.killed)
    expect.eq(-1, unit.counters.death_id)
end
