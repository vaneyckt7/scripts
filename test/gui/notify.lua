local civ_alert = reqscript('gui/civ-alert')
local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

local function set_in_burrow(burrow, unit, enable)
    dfhack.burrows.setAssignedTile(burrow, xyz2pos(dfhack.units.getPosition(unit)), enable)
end

function test.outside_fort()
    local notification = notifications.NOTIFICATIONS_BY_NAME.outside_fort
    local all_burrows = df.global.plotinfo.burrows.list
    local people = dfhack.units.getCitizens()
    local everyone_outside = ('%d people outside the fort'):format(#people)
    local enemy = people[1]

    civ_alert.can_sound_alarm() -- creates the civilian alert if the fort does not have one yet
    local inside_ids = df.global.plotinfo.alerts.list[1].burrows
    local old_inside_ids = copyall(inside_ids)
    old_inside_ids.resize = true -- a copied DF list starts at 0, but assign() reads a plain table from 1
    local burrow = df.burrow:new()
    burrow.id = df.global.plotinfo.burrows.next_id

    dfhack.with_finalize(function()
        dfhack.burrows.clearTiles(burrow)
        if #all_burrows > 0 and all_burrows[#all_burrows-1] == burrow then all_burrows:erase(#all_burrows-1) end
        burrow:delete()
        inside_ids:assign(old_inside_ids)
    end, function()
        mock.patch({
            {dfhack.units, 'isInvader', function(unit) return unit == enemy end},
            {dfhack.units, 'isDanger', mock.func(false)},
            {dfhack.units, 'isAgitated', mock.func(false)},
        }, function()
            inside_ids:resize(0)
            expect.eq(everyone_outside, notification.dwarf_fn(), 'no burrow selected')
            inside_ids:insert('#', burrow.id)
            expect.eq(everyone_outside, notification.dwarf_fn(), 'the selected burrow does not exist')
            all_burrows:insert('#', burrow)
            expect.eq(everyone_outside, notification.dwarf_fn(), 'the selected burrow is empty')

            enemy = nil
            expect.nil_(notification.dwarf_fn(), 'no enemies')
            enemy = people[1]

            for _, unit in ipairs(people) do set_in_burrow(burrow, unit, true) end
            expect.nil_(notification.dwarf_fn(), 'everyone is inside')

            set_in_burrow(burrow, people[1], false)
            expect.str_find('outside the fort', notification.dwarf_fn())
            expect.eq(people[1].id, notification.on_click())
        end)
    end)
end
