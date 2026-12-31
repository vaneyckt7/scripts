config = {
    mode = 'fortress',
    target = 'full-heal',
}

local full_heal = reqscript('full-heal')

function test.resurrected_unit_is_not_reported_dead()
    local unit = dfhack.units.getCitizens(true)[1]
    local incidents = df.global.world.incidents.all
    incidents:insert('#', {new=true, id=df.global.incident_next_id, type=df.incident_type.Death, victim=unit.id})
    local incident = incidents[#incidents-1]
    unit.flags2.killed = true
    dfhack.with_finalize(
        function()
            incidents:erase(#incidents-1)
            incident:delete()
        end,
        function()
            full_heal.heal(unit, true)
            expect.false_(unit.flags2.killed)
            expect.true_(incident.flags.announced_missing)
            expect.true_(incident.flags.discovered)
        end)
end
