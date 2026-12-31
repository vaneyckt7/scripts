local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

function test.labor_conflict()
    local notification = notifications.NOTIFICATIONS_BY_NAME.labor_conflict
    local function make_unit(squad_id, labors)
        return {status={labors=labors}, military={squad_id=squad_id}}
    end
    local function expect_text(text, ...)
        mock.patch(dfhack.units, 'getCitizens', mock.func({...}), function()
            expect.eq(text, notification.dwarf_fn())
        end)
    end

    expect_text(nil, make_unit(-1, {}), make_unit(5, {}))
    for _, labor in ipairs{'MINE', 'CUTWOOD', 'HUNT'} do
        expect_text(nil, make_unit(-1, {[labor]=true}))
        expect_text('1 labor conflict', make_unit(0, {[labor]=true}))
    end
    expect_text('3 labor conflicts',
        make_unit(-1, {MINE=true, CUTWOOD=true}),
        make_unit(-1, {MINE=true, HUNT=true}),
        make_unit(-1, {CUTWOOD=true, HUNT=true}))
end
