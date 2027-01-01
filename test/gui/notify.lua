local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

function test.nuisance_ignores_guests()
    local notification = notifications.NOTIFICATIONS_BY_NAME.warn_nuisance
    local unit = dfhack.units.getCitizens()[1]

    mock.patch({
        {dfhack.units, 'isMischievous', function(u) return u == unit end},
        {dfhack.units, 'isFortControlled', function(u) return u ~= unit end},
    }, function()
        expect.eq('1 thieving or mischievous creature', notification.dwarf_fn())

        for flag, flags in pairs{
            visitor=unit.flags2,
            merchant=unit.flags1,
            diplomat=unit.flags1,
        } do
            mock.patch(flags, flag, true, function() expect.nil_(notification.dwarf_fn(), flag) end)
        end
    end)
end
