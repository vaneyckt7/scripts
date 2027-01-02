config.target = 'gui/gm-editor'

local dialog = require('gui.dialogs')
local guiScript = require('gui.script')
local gm_editor = reqscript('gui/gm-editor')

-- an editor that shows a vector with the null pointers 0 and 1; prompts are answered right away
local function with_editor(answer, fn)
    dfhack.with_temp_object(df.activity_entry:new(), function(entry)
        entry.events:resize(2)
        local prompt = mock.func()
        mock.patch({
            {gm_editor, 'save_config', mock.func()},
            {dialog, 'showMessage', prompt},
            {dialog, 'showInputPrompt', function(_, _, _, _, on_input) prompt() on_input(answer) end},
        }, function()
            local view = gm_editor.GmScreen{target=entry.events}:show()
            view.subviews[1].read_only = false -- the saved setting can be true
            dfhack.with_finalize(function() view:dismiss() end, fn, view.subviews[1], entry.events, prompt)
        end)
    end)
end

local function click_row(editor, row)
    local body = editor.subviews.list_main.frame_body
    mock.patch(dfhack.screen, 'getMousePos', mock.func(body.x1, body.y1 + row - 1), function()
        expect.true_(editor:onInput{_MOUSE_L=true})
    end)
end

local ROW_KEYS = {
    CUSTOM_ALT_O='', STRING_A093='0', CUSTOM_ALT_S='nil', CUSTOM_ALT_D='', CUSTOM_ALT_R='activity_event',
}

function test.keys_do_nothing_without_a_selected_row()
    for key, answer in pairs(ROW_KEYS) do
        with_editor(answer, function(editor, events, prompt)
            editor.subviews.filter_input:setText('no match')
            expect.eq(0, #editor.subviews.list_main:getChoices())
            expect.true_(editor:onInput{[key]=true}, key)
            expect.eq(0, prompt.call_count, key)
            expect.eq(2, #events, key)
        end)
    end
end

function test.keys_do_nothing_when_selected_element_was_removed()
    for key, answer in pairs(ROW_KEYS) do
        with_editor(answer, function(editor, events, prompt)
            editor.subviews.list_main:setSelected(2)
            events:resize(1)
            expect.true_(editor:onInput{[key]=true}, key)
            expect.eq(0, prompt.call_count, key)
            expect.eq(1, #events, key)
        end)
    end
end

function test.keys_do_nothing_after_the_last_element_was_deleted()
    for key, answer in pairs(ROW_KEYS) do
        with_editor(answer, function(editor, events)
            editor:onInput{CUSTOM_ALT_D=true}
            editor:onInput{CUSTOM_ALT_D=true}
            expect.eq(0, #events)
            expect.true_(editor:onInput{[key]=true}, key)
        end)
    end
end

function test.click_on_removed_element_does_nothing()
    with_editor('', function(editor, events)
        events:resize(1)
        click_row(editor, 2)
        expect.eq(1, #editor.stack)
    end)
end

-- opens a target from the second element
local function with_opened_element(target, fn)
    with_editor('', function(editor, events, prompt)
        editor.subviews.list_main:setSelected(2)
        editor:pushTarget(target)
        fn(editor, events, prompt)
    end)
end

function test.esc_returns_to_the_list_that_lost_its_element()
    with_opened_element({7}, function(editor, events)
        events:resize(1)
        editor:popTarget()
        expect.eq(1, #editor.stack)
        expect.eq(1, #editor.subviews.list_main:getChoices())
    end)
end

-- all keys that change or open something, with an answer for their prompt
local EDIT_KEYS = {SELECT='5', CUSTOM_ALT_I=''}
for key, answer in pairs(ROW_KEYS) do EDIT_KEYS[key] = answer end

function test.keys_show_the_list_when_the_opened_element_was_removed()
    for key in pairs(EDIT_KEYS) do
        with_opened_element({7}, function(editor, events, prompt)
            events:resize(1)
            editor:onInput{[key]=true}
            expect.eq(0, prompt.call_count, key)
            expect.eq(1, #editor.stack, key)
            expect.eq(1, #editor.subviews.list_main:getChoices(), key)
            expect.eq(1, #events, key)
        end)
    end
end

function test.answer_is_ignored_when_its_target_was_removed()
    for _, key in ipairs{'SELECT', 'STRING_A093', 'CUSTOM_ALT_S', 'CUSTOM_ALT_I', 'CUSTOM_ALT_R'} do
        with_opened_element({7}, function(editor, events)
            local prompt = mock.func()
            mock.patch(dialog, 'showInputPrompt', function(_, _, _, _, on_input)
                prompt()
                events:resize(1)
                on_input(EDIT_KEYS[key])
            end, function() editor:onInput{[key]=true} end)
            expect.eq(1, prompt.call_count, key)
            expect.eq(1, #editor.stack, key)
            expect.eq(1, #events, key)
        end)
    end
end

function test.enum_choice_is_ignored_when_its_target_was_removed()
    dfhack.with_temp_object(df.job:new(), function(job)
        with_opened_element(job, function(editor, events)
            editor.subviews.filter_input:setText('job_type')
            local prompt = mock.func()
            mock.patch(guiScript, 'showListPrompt', function(_, _, _, choices)
                prompt()
                events:resize(1)
                return true, 2, choices[2]
            end, function() editor:onInput{SELECT=true} end)
            expect.eq(1, prompt.call_count)
            expect.eq(1, #editor.stack)
            expect.eq(-1, job.job_type)
        end)
    end)
end

function test.keys_go_back_when_the_opened_field_changed()
    dfhack.with_temp_object(df.unit:new(), function(unit)
        dfhack.with_temp_object(df.job:new(), function(job)
            with_editor('', function(editor)
                unit.job.current_job = job
                editor:pushTarget(unit.job)
                editor.subviews.filter_input:setText('current_job')
                editor:onInput{SELECT=true}
                expect.eq(job, editor:currentTarget().target)
                unit.job.current_job = nil
                editor:onInput{CUSTOM_ALT_A=true}
                expect.eq(unit.job, editor:currentTarget().target)
                expect.eq('current_job', editor.subviews.filter_input.text)
            end)
        end)
    end)
end

function test.found_element_stays_open_until_it_is_removed()
    dfhack.with_temp_object(df.building_workshopst:new(), function(workshop)
        dfhack.with_temp_object(df.job:new(), function(job)
            with_editor('', function(editor)
                workshop.jobs:resize(3)
                workshop.jobs[1] = job
                editor:pushTarget(workshop.jobs)
                editor.subviews.filter_input:setText('2') -- hides the row of the job
                editor:find('k==1')
                workshop.jobs:erase(0) -- moves the job to row 0
                editor:onInput{CUSTOM_ALT_A=true}
                expect.eq(job, editor:currentTarget().target)
                workshop.jobs:erase(0)
                editor:onInput{CUSTOM_ALT_A=true}
                expect.eq(workshop.jobs, editor:currentTarget().target)
            end)
        end)
    end)
end

function test.going_back_shows_the_current_rows()
    with_editor('5', function(editor)
        local go_back = {
            esc=function() editor:popTarget() end,
            submit=function() editor:editSelected(1) end,
            click=function() click_row(editor, 1) end,
            key=function() editor:onInput{CUSTOM_ALT_S=true} end,
            double_click=function() for _ = 1, 2 do click_row(editor, 1) end end,
            live_update=function() editor:updateTarget(true, true) end,
            live_update_before_click=function() editor:updateTarget(true, true) click_row(editor, 1) end,
        }
        for name, fn in pairs(go_back) do
            -- clicks of the previous case must not count
            editor.went_back_ms = nil
            editor.subviews.list_main.last_select_click_ms = 0
            local list = {{1, 2, 3}, {1, 2, 3}, {1, 2, 3}}
            editor:pushTarget(list)
            editor.subviews.list_main:setSelected(2)
            editor:editSelected(3)
            editor.subviews.list_main:setSelected(1)
            table.remove(list, 3)
            fn()
            expect.eq(list, editor:currentTarget().target, name)
            expect.eq(2, #editor.subviews.list_main:getChoices(), name)
            expect.eq(2, editor.subviews.list_main:getSelected(), name)
        end
    end)
end

function test.going_back_leaves_the_pause_key_for_the_game()
    with_opened_element({7}, function(editor, events)
        events:resize(1)
        expect.false_(editor:onInput{D_PAUSE=true})
        expect.eq(1, #editor.stack)
    end)
end

function test.only_clicks_on_a_row_are_ignored_after_a_slow_refresh_went_back()
    with_editor('', function(editor)
        local now = dfhack.getTickCount()
        local list = {{1}, {2}}
        editor:pushTarget(list)
        editor:pushTarget(list[2], 2)
        table.remove(list)
        mock.patch({
            {dfhack, 'getTickCount', function() return now end},
            {editor, 'getStringValue', function() now = now + 1000 return '' end},
        }, function()
            editor:updateTarget(true, true)
            click_row(editor, 1)
            expect.eq(list, editor:currentTarget().target)
            mock.patch(dfhack.screen, 'getMousePos', mock.func(-1, -1), function()
                expect.false_(editor:onInput{_MOUSE_L=true})
            end)
        end)
    end)
end

function test.keys_keep_the_selected_row_when_another_row_was_removed()
    with_editor('', function(editor, events)
        events:resize(4)
        editor:updateTarget(false, true)
        editor.subviews.list_main:setSelected(4)
        editor:pushTarget({7})
        editor:popTarget()
        editor.subviews.list_main:setSelected(2)
        events:resize(3)
        editor:onInput{CUSTOM_ALT_A=true}
        expect.eq(3, #editor.subviews.list_main:getChoices())
        expect.eq(2, editor.subviews.list_main:getSelected())
    end)
end

function test.new_value_is_shown_when_the_list_got_shorter()
    for key, value in pairs{SELECT=1, CUSTOM_ALT_S=true} do
        with_editor('7', function(editor)
            local list = {value, value, value}
            editor:pushTarget(list)
            table.remove(list)
            editor:onInput{[key]=true}
            expect.eq(7, list[1], key)
            expect.eq(2, #editor.subviews.list_main:getChoices(), key)
        end)
    end
    with_editor('', function(editor)
        local list = {true, true, true}
        editor:pushTarget(list)
        table.remove(list)
        editor:onInput{SELECT=true}
        expect.false_(list[1])
        expect.eq(2, #editor.subviews.list_main:getChoices())
    end)
end
