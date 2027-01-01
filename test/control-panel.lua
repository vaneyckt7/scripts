config.target = 'control-panel'

local common = reqscript('internal/control-panel/common')

function test.set_boolean_preference_from_string()
    local set_fn = mock.func()
    local data = {name='TEST_BOOL_PREF', default=false, set_fn=set_fn}
    local prefs = {}
    -- an in-memory config, so nothing is written to control-panel.json
    mock.patch(common, 'config', {data={preferences=prefs}}, function()
        common.set_preference(data, 'true')
        expect.eq(1, set_fn.call_count)
        expect.eq(true, set_fn.call_args[1][1])
        expect.eq(true, prefs.TEST_BOOL_PREF.val)
        expect.error_match('unknown value', curry(common.set_preference, data, 'maybe'))
        expect.eq(1, set_fn.call_count)
        expect.eq(true, prefs.TEST_BOOL_PREF.val)
    end)
end

function test.hide_hotkeys_lays_out_overlays_and_open_windows_again()
    local gui = require('gui')
    local overlay = require('plugins.overlay')
    local pref = reqscript('internal/control-panel/registry').PREFERENCES_BY_NAME.HIDE_HOTKEYS
    local old_val = pref.get_fn()

    local screen = gui.ZScreen{}:show()
    -- windows below a DF screen must be laid out too
    local df_screen = df.viewscreen_dwarfmodest:new()
    dfhack.screen.show(df_screen)
    dfhack.with_finalize(function()
        pref.set_fn(old_val)
        dfhack.screen.dismiss(df_screen)
        screen:dismiss()
    end, function()
        mock.patch({{overlay, 'reposition_widgets', mock.func()}, {screen, 'onResize', mock.func()}}, function()
            pref.set_fn(true)
            expect.true_(gui.HIDE_HOTKEYS)
            expect.eq(1, overlay.reposition_widgets.call_count)
            expect.eq(1, screen.onResize.call_count)
            pref.set_fn(false)
            expect.false_(gui.HIDE_HOTKEYS)
            expect.eq(2, overlay.reposition_widgets.call_count)
            expect.eq(2, screen.onResize.call_count)
        end)
    end)
end
