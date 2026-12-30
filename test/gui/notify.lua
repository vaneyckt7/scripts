local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

local mi = df.global.game.main_interface
local reports = df.global.world.status.interrogation_reports

local function add_report(title)
    reports:insert('#', {new=true, title=title, officer_hf=-1, subject_hf=-1, subject_identity_id=-1})
end

function test.interrogations_done()
    local notification = notifications.NOTIFICATIONS_BY_NAME.interrogations_done
    local num_reports = #reports
    local was_viewed = {}
    for i, report in ipairs(reports) do
        was_viewed[i] = report.flags.viewed
        report.flags.viewed = true
    end

    dfhack.with_finalize(function()
        mi.info.open = false
        mi.info.justice.interrogation_report:resize(0)
        mi.info.justice.viewing_interrogation_report = nil
        for i = #reports-1, num_reports, -1 do
            local report = reports[i]
            reports:erase(i)
            report:delete()
        end
        for i, viewed in pairs(was_viewed) do reports[i].flags.viewed = viewed end
    end, function()
        expect.nil_(notification.dwarf_fn())
        add_report('Interrogation Report: Urist')
        expect.eq('Interrogation Report: Urist', notification.dwarf_fn())
        add_report('Interrogation Report: Domas')
        expect.eq('2 unread interrogation reports', notification.dwarf_fn())

        -- draw directly instead of with delay(): after a delay, matchFocusString() can still report the justice screen
        -- when the test ends, and then the next fortress test run does not start
        local screen = dfhack.gui.getDFViewscreen(true)
        notification.on_click()
        expect.false_(mi.help.open)
        screen:render(dfhack.getTickCount())
        expect.eq('dwarfmode/Info/JUSTICE/COUNTERINTELLIGENCE', dfhack.gui.getFocusStrings(screen)[1])
        expect.eq('Interrogation Report: Domas', mi.info.justice.interrogation_report_box.text[0].value)
        expect.eq('Interrogation Report: Urist', notification.dwarf_fn())

        mi.info.open = false
        notification.on_click()
        screen:render(dfhack.getTickCount())
        expect.eq('Interrogation Report: Urist', mi.info.justice.interrogation_report_box.text[0].value)
        expect.nil_(notification.dwarf_fn())
    end)
end
