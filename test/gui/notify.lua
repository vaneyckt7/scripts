config.target = 'gui/notify'

local dlg = require('gui.dialogs')
local gui_notify = reqscript('gui/notify')
local notifications = reqscript('internal/notify/notifications')

function test.alert_only_for_new_targets()
    local targets, zoomed_to
    local notification = {
        name='test',
        fn=function() if targets then return 'text', targets end end,
        on_click=function(_, _, target) zoomed_to = target end,
    }
    local conf = {enabled=true, alert='zoom'}
    local show_message = mock.func()
    mock.patch({
        {notifications, 'NOTIFICATIONS_BY_IDX', {notification}},
        {notifications.config, 'data', {test=conf}},
        {dlg, 'showMessage', show_message},
        {df.global, 'pause_state', false},
        {dfhack.gui, 'getCurViewscreen', dfhack.gui.getDFViewscreen},
    }, function()
        local overlay = gui_notify.NotifyOverlay{}
        local function get_zoom(new_targets)
            targets, zoomed_to = new_targets, nil
            overlay:overlay_onupdate()
            return zoomed_to
        end
        expect.nil_(get_zoom({[5]=true}), 'already there at the first check')
        expect.nil_(get_zoom({[5]=true}), 'still there')
        expect.false_(df.global.pause_state)
        expect.eq(6, get_zoom({[5]=true, [6]=true}))
        expect.true_(df.global.pause_state)
        expect.nil_(get_zoom({[6]=true}), 'one is gone')
        expect.nil_(get_zoom(nil))
        expect.eq(6, get_zoom({[6]=true}), 'came back')

        mock.patch(dfhack.gui, 'getCurViewscreen', mock.func(), function()
            expect.nil_(get_zoom({[10]=true}), 'DFHack window keeps the game paused')
        end)
        expect.eq(10, get_zoom({[10]=true}), 'window closed')

        conf.enabled = false
        get_zoom({[6]=true})
        conf.enabled = true
        expect.nil_(get_zoom({[7]=true}), 'already there when enabled')

        conf.alert = 'popup'
        expect.nil_(get_zoom({[8]=true}))
        expect.eq(1, show_message.call_count)

        conf.alert = nil
        expect.nil_(get_zoom({[9]=true}))
        expect.eq(1, show_message.call_count)

        conf.alert = 'zoom'
        local second_click = mock.func()
        table.insert(notifications.NOTIFICATIONS_BY_IDX, {name='second', fn=notification.fn, on_click=second_click})
        notifications.config.data.second = {enabled=true, alert='zoom'}
        expect.eq(11, get_zoom({[11]=true}))
        expect.eq(12, get_zoom({[12]=true}), 'both have a new target')
        expect.eq(0, second_click.call_count, 'only the first one zooms')

        local text
        notifications.NOTIFICATIONS_BY_IDX[1].on_click = nil
        notifications.NOTIFICATIONS_BY_IDX[2].fn = function() return text end
        get_zoom(nil)
        text = 'text'
        get_zoom({[13]=true})
        expect.eq(1, second_click.call_count, 'the first one has nothing to zoom to')
        expect.nil_(second_click.call_args[1][3], 'text only, so there is no target')
        notifications.forget_targets('test')
        notifications.forget_targets('second')
    end)
end

function test.zoom_to_new_unit()
    local function for_unit(fn) return fn{id=5} or fn{id=6} end
    expect.table_eq({[5]=true, [6]=true}, select(2, notifications.count_units(for_unit, 'unit')))
    mock.patch({
        {dfhack.gui, 'revealInDwarfmodeMap', mock.func()},
        {dfhack.units, 'getPosition', mock.func(0, 0, 0)},
    }, function()
        expect.eq(6, notifications.zoom_to_next(for_unit, nil, false, 6))
    end)
end
