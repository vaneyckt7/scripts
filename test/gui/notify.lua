local dlg = require('gui.dialogs')
local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

function test.pregnant()
    local notification = notifications.NOTIFICATIONS_BY_NAME.pregnant
    local people = dfhack.units.getCitizens()
    local outsider, visitor, egg_layer
    local shown = mock.func()
    local zoomed_to = mock.func()

    local old_timers = {}
    for _, unit in ipairs(df.global.world.units.active) do
        old_timers[unit] = unit.pregnancy_timer
        unit.pregnancy_timer = 0
    end

    dfhack.with_finalize(function()
        for unit, timer in pairs(old_timers) do unit.pregnancy_timer = timer end
    end, function()
        mock.patch({
            {dfhack.units, 'isFortControlled', function(unit) return unit ~= outsider end},
            {dfhack.units, 'isVisiting', function(unit) return unit == visitor end},
            {dfhack.units, 'isEggLayer', function(unit) return unit == egg_layer end},
            {dlg, 'showListPrompt', shown},
            {dfhack.gui, 'revealInDwarfmodeMap', zoomed_to},
        }, function()
            expect.nil_(notification.dwarf_fn())
            notification.on_click()
            expect.eq(0, shown.call_count, 'no empty list')

            people[1].pregnancy_timer = 1
            expect.eq('1 pregnant unit', notification.dwarf_fn())
            people[2].pregnancy_timer = 1000
            expect.eq('2 pregnant units', notification.dwarf_fn())
            visitor = people[1]
            expect.eq('1 pregnant unit', notification.dwarf_fn(), 'one of the 2 is a visitor')
            visitor, egg_layer = nil, people[1]
            expect.eq('1 pregnant unit', notification.dwarf_fn(), 'one of the 2 lays eggs')
            egg_layer, outsider = nil, people[1]
            expect.eq('1 pregnant unit', notification.dwarf_fn(), 'one of the 2 is not from the fort')

            notification.on_click()
            local choices, on_select = shown.call_args[1][4], shown.call_args[1][5]
            expect.eq(1, #choices)
            expect.eq(dfhack.units.getReadableName(people[2]), choices[1].text)
            on_select(1, choices[1])
            expect.table_eq(xyz2pos(dfhack.units.getPosition(people[2])), zoomed_to.call_args[1][1])
        end)
    end)
end

local warn_stranded = reqscript('warn-stranded')

function test.stranded_reindex_cooldown()
    local groups, running_timer_id = {}, nil

    -- returns whether checking for stranded citizens asks DF to recompute the walkability map
    local function reindexes()
        df.global.world.reindex_pathfinding = false
        notifications.NOTIFICATIONS_BY_NAME.warn_stranded.dwarf_fn()
        return df.global.world.reindex_pathfinding
    end

    mock.patch({
        {notifications, 'reindex_cooldown_id', nil},
        {df.global.world, 'reindex_pathfinding', false},
        {warn_stranded, 'getStrandedGroups', function() return groups end},
        {dfhack, 'timeout', function() running_timer_id = 7 return running_timer_id end},
        {dfhack, 'timeout_active', function(id) return id and id == running_timer_id end},
    }, function()
        expect.false_(reindexes(), 'nobody is stranded')
        groups = {{}}
        expect.true_(reindexes())
        expect.false_(reindexes(), 'still in the cooldown')
        running_timer_id = nil
        expect.true_(reindexes(), 'the cooldown is over')
    end)
end
