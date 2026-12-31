local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

function test.idle_citizens()
    local notification = notifications.NOTIFICATIONS_BY_NAME.idle_citizens
    local units = {}
    for id = 1, 9 do
        units[id] = {id=id, idle=id <= 3, profession=df.profession.MINER, individual_drills={},
            counters={unconscious=0, soldier_mood=df.soldier_mood_type.None}}
    end
    units[9].child = true
    units[9].idle = true
    local zoomed_to = mock.func()

    mock.patch({
        {notifications, 'idle_threshold_percent', 50},
        {dfhack.units, 'getCitizens', mock.func(units)},
        {dfhack.units, 'isAdult', function(unit) return not unit.child end},
        {dfhack.units, 'isJobAvailable', function(unit) return unit.idle end},
        {dfhack.units, 'getMiscTrait', function(unit) return unit.migrant end},
        {dfhack.units, 'getPosition', function(unit) return unit.id, 0, 0 end},
        {dfhack.gui, 'revealInDwarfmodeMap', zoomed_to},
    }, function()
        expect.nil_(notification.dwarf_fn(), '3 of 8')
        units[4].idle = true
        expect.eq('4 of 8 adult citizens idle', notification.dwarf_fn())
        units[4].migrant = {}
        expect.nil_(notification.dwarf_fn(), 'one of the 4 has only just arrived')
        units[4].migrant = nil
        units[4].counters.unconscious = 1
        expect.nil_(notification.dwarf_fn(), 'one of the 4 is unconscious')
        units[4].counters.unconscious = 0
        units[4].counters.soldier_mood = df.soldier_mood_type.Depressed
        expect.nil_(notification.dwarf_fn(), 'one of the 4 is depressed')
        units[4].counters.soldier_mood = df.soldier_mood_type.None
        units[4].profession = df.profession.RECRUIT
        expect.nil_(notification.dwarf_fn(), 'one of the 4 is on duty')
        units[4].profession = df.profession.MINER
        units[4].individual_drills = {1}
        expect.nil_(notification.dwarf_fn(), 'one of the 4 is training alone')
        notifications.idle_threshold_percent = 30
        expect.eq('3 of 8 adult citizens idle', notification.dwarf_fn())

        local state
        for _, id in ipairs{1, 2, 3, 1} do
            state = notification.on_click(state, false)
            expect.eq(id, state)
        end
        expect.eq(3, notification.on_click(state, true))
        expect.eq(3, zoomed_to.call_args[5][1].x)

        for _, unit in ipairs(units) do unit.idle = false end
        notifications.idle_threshold_percent = 0
        expect.nil_(notification.dwarf_fn(), 'nobody is idle')
    end)
end
