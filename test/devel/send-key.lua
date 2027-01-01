config.target = 'devel/send-key'

local gui = require('gui')

local KEYS = {'CUSTOM_A', 'CUSTOM_B', 'CUSTOM_C'}

local function with_recording_screens(fn)
    -- the screens of the previous test may still be closing
    delay_until(function() return not dfhack.screen.isDismissed(dfhack.gui.getCurViewscreen()) end)
    local received = {parent={}, top={}}
    local screens = {}
    for _, name in ipairs{'parent', 'top'} do
        local screen = gui.Screen{}
        screen.onInput = function(_, keys)
            for _, key in ipairs(KEYS) do
                if keys[key] then table.insert(received[name], key) end
            end
        end
        table.insert(screens, screen:show())
    end
    dfhack.with_finalize(function()
        for i = #screens, 1, -1 do screens[i]:dismiss() end
    end, fn, received, screens[2])
end

function test.keys_arrive_in_order()
    with_recording_screens(function(received)
        dfhack.run_script('devel/send-key', table.unpack(KEYS))
        expect.table_eq({'CUSTOM_A'}, received.top)
        delay_until(function() return #received.top == #KEYS end)
        expect.table_eq(KEYS, received.top)
        expect.table_eq({}, received.parent)
    end)
end

function test.depth_applies_to_every_key()
    with_recording_screens(function(received)
        dfhack.run_script('devel/send-key', 'CUSTOM_A', 'CUSTOM_B', '1')
        delay_until(function() return #received.parent == 2 end)
        expect.table_eq({'CUSTOM_A', 'CUSTOM_B'}, received.parent)
        expect.table_eq({}, received.top)
    end)
end

function test.next_key_goes_to_the_new_current_screen()
    with_recording_screens(function(received, top)
        local record = top.onInput
        top.onInput = function(self, keys)
            record(self, keys)
            self:dismiss()
        end
        dfhack.run_script('devel/send-key', 'CUSTOM_A', 'CUSTOM_B')
        delay_until(function() return #received.parent == 1 end)
        expect.table_eq({'CUSTOM_A'}, received.top)
        expect.table_eq({'CUSTOM_B'}, received.parent)
    end)
end

function test.waits_until_a_closing_screen_is_removed()
    with_recording_screens(function(received, top)
        local record, closing = top.onInput, nil
        top.onInput = function(self, keys)
            record(self, keys)
            closing = dfhack.screen.isDismissed(dfhack.gui.getCurViewscreen())
        end
        local closing_screen = gui.Screen{}:show()
        -- after 2 frames the script has already seen this screen open on top
        dfhack.timeout(2, 'frames', function() closing_screen:dismiss() end)
        dfhack.run_script('devel/send-key', 'CUSTOM_A', 'CUSTOM_B')
        delay_until(function() return #received.top == 1 end)
        expect.table_eq({'CUSTOM_B'}, received.top)
        expect.false_(closing)
    end)
end

function test.screen_runs_a_frame_between_keys()
    -- each closing screen takes over one frame, so an even and an odd number of them end on different frames
    for num_closing = 1, 2 do
        with_recording_screens(function(received, top)
            local record, ran_frame = top.onInput, nil
            top.onIdle = function() ran_frame = true end
            top.onInput = function(self, keys)
                record(self, keys)
                if keys.CUSTOM_B then expect.true_(ran_frame, num_closing .. ' closing screens') end
                ran_frame = false
            end
            for _ = 1, num_closing do gui.Screen{}:show():dismiss() end
            dfhack.run_script('devel/send-key', 'CUSTOM_A', 'CUSTOM_B')
            delay_until(function() return #received.top == 2 end)
            expect.table_eq({'CUSTOM_A', 'CUSTOM_B'}, received.top)
        end)
    end
end

function test.launcher_closes_and_unpauses_only_when_it_runs_a_sequence()
    local launcher = dfhack.reqscript('gui/launcher')
    local saved_pause_state = df.global.pause_state
    with_recording_screens(function(received)
        dfhack.with_finalize(function()
            if launcher.view then launcher.view:dismiss() end
            df.global.pause_state = saved_pause_state
        end, function()
            df.global.pause_state = false
            mock.patch({
                {dfhack, 'isMapLoaded', mock.func(true)},
                -- keep the test's commands out of the player's command history and counts
                {dfhack, 'addCommandToHistory', mock.func()},
                {launcher, 'user_freq', {data={}, write=mock.func()}},
            }, function()
                dfhack.run_command('gui/launcher')
                expect.true_(df.global.pause_state)
                dfhack.run_script('devel/send-key', 'CUSTOM_D', 'CUSTOM_D')
                expect.true_(launcher.view, 'sequence from elsewhere')
                launcher.view:run_command(true, 'devel/send-key CUSTOM_D')
                expect.true_(launcher.view, 'single key')
                launcher.view:run_command(true, 'devel/send-key CUSTOM_A CUSTOM_B')
            end)
            expect.nil_(launcher.view)
            expect.false_(df.global.pause_state)
            delay_until(function() return #received.top == 2 end)
            expect.table_eq({'CUSTOM_A', 'CUSTOM_B'}, received.top)
        end)
    end)
end

function test.bad_arguments_send_nothing()
    with_recording_screens(function(received)
        expect.error_match('No key specified', function()
            dfhack.run_script('devel/send-key')
        end)
        expect.error_match('Unrecognized key: FOO', function()
            dfhack.run_script('devel/send-key', 'CUSTOM_A', 'FOO')
        end)
        expect.error_match('No screen at depth 99', function()
            dfhack.run_script('devel/send-key', 'CUSTOM_A', '99')
        end)
        expect.table_eq({}, received.top)
    end)
end
