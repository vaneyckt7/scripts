config.target = 'gui/gm-editor'

local gm_editor = reqscript('gui/gm-editor')

-- an editor that shows a table of 100 rows, each of which is a table that holds one table
local function with_editor(fn)
    local target = {}
    for i=1,100 do target[i] = {{}} end
    -- leave the player's settings alone
    mock.patch(gm_editor, 'save_config', mock.func(), function()
        local screen = gm_editor.GmScreen{target=target}:show()
        local editor = screen.subviews[1]
        dfhack.with_finalize(function() screen:dismiss() end, fn, editor, target)
    end)
end

local function click_visible_row(editor, row)
    local body = editor.subviews.list_main.frame_body
    mock.patch(dfhack.screen, 'getMousePos', mock.func(body.x1, body.y1 + row - 1),
        function() editor:onInput{_MOUSE_L=true} end)
end

function test.click_opens_clicked_row_when_list_scrolls()
    with_editor(function(editor, target)
        local list = editor.subviews.list_main
        local last_row = list.page_size
        click_visible_row(editor, last_row)
        expect.eq(2, #editor.stack)
        expect.eq(target[last_row], editor:currentTarget().target)
    end)
end

function test.quick_second_click_opens_one_level()
    with_editor(function(editor, target)
        editor.subviews.list_main.last_select_click_ms = dfhack.getTickCount()
        click_visible_row(editor, 1)
        expect.eq(2, #editor.stack)
        expect.eq(target[1], editor:currentTarget().target)
    end)
end

function test.click_on_help_page_opens_nothing()
    with_editor(function(editor)
        editor.subviews.pages:setSelected(2)
        click_visible_row(editor, 1)
        expect.eq(1, #editor.stack)
    end)
end

local function get_text(target, field)
    return gm_editor.GmEditorUi.getStringValue({helpers=true}, {target=target}, field)
end

function test.one_byte_numbers_show_their_character()
    dfhack.with_temp_object(df.burrow:new(), function(burrow)
        burrow.tile = 43
        expect.eq('43 (+)', get_text(burrow, 'tile'))
        burrow.tile = 219
        expect.eq('219 (\219)', get_text(burrow, 'tile'))
        burrow.tile = 0
        expect.eq('0', get_text(burrow, 'tile'))
        burrow.id = 43
        expect.eq('43', get_text(burrow, 'id'))
    end)
end

function test.negative_number_shows_the_character_of_its_byte()
    dfhack.with_temp_object(df.activity_info:new(), function(meeting)
        meeting.worstroomrank = -37
        expect.eq('-37 (\219)', get_text(meeting, 'worstroomrank'))
    end)
end

function test.globals_show_what_their_number_means()
    local gametype = df.global.gametype
    expect.eq(('%d (%s)'):format(gametype, df.game_type[gametype]), get_text(df.global, 'gametype'))
end

local dialog = require('gui.dialogs')
local gm_editor = reqscript('gui/gm-editor')
local guiScript = require('gui.script')
local utils = require('utils')

-- opens the editor on a struct, follows the keys in path, selects the last one, and looks up its ID
-- with an offset, it opens the objects at that offset from the selected ones, like "Open reference offseted by index"
local function find_id(target, path, offset)
    local view = gm_editor.GmScreen{target=target}:show()
    local editor = view.subviews[1]
    local show_message, show_types = mock.func(), mock.func()
    dfhack.with_finalize(function() view:dismiss() end, function()
        for depth, key in ipairs(path) do
            local list = editor.subviews.list_main
            list:setSelected(utils.linear_index(editor:currentTarget().keys, key))
            if depth < #path then
                if offset then
                    editor:pushTarget(editor:getSelectedValue():_displace(offset))
                else
                    editor:editSelected(list:getSelected())
                end
            end
        end
        mock.patch({
            {dialog, 'showMessage', show_message},
            {guiScript, 'start', show_types},
        }, function() editor:find_id() end)
    end)
    return show_message.call_args[1] and show_message.call_args[1][2], show_types.call_count
end

local function with_participants(fn)
    dfhack.with_temp_object(df.activity_event_participants:new(), function(participants)
        participants.histfigs:insert('#', -5)
        participants.activity_id = -6
        fn(participants)
    end)
end

function test.element_uses_ref_target_of_vector()
    with_participants(function(participants)
        local message, type_dialogs = find_id(participants, {'histfigs', 0})
        expect.eq('historical_figure with ID -5 not found', message)
        expect.eq(0, type_dialogs)
    end)
end

function test.plain_field_uses_its_ref_target()
    with_participants(function(participants)
        expect.eq('activity_entry with ID -6 not found', (find_id(participants, {'activity_id'})))
    end)
end

function test.element_without_known_ref_target_asks_for_type()
    with_participants(function(participants)
        for _, case in ipairs{{participants.histfigs, {0}}, {{ids=participants.histfigs}, {'ids', 0}}} do
            local message, type_dialogs = find_id(case[1], case[2])
            expect.nil_(message)
            expect.eq(1, type_dialogs)
        end
    end)
end

function test.displaced_vector_does_not_use_ref_target_of_selected_vector()
    with_participants(function(participants)
        participants.units:insert('#', -7)
        -- units comes right after histfigs, so this opens units while histfigs is selected
        local message, type_dialogs = find_id(participants, {'histfigs', 0}, 1)
        expect.nil_(message)
        expect.eq(1, type_dialogs)
    end)
end

function test.nothing_to_look_up()
    with_participants(function(participants)
        for _, path in ipairs{{'histfigs'}, {'units', 'no element'}} do
            local message, type_dialogs = find_id(participants, path)
            expect.nil_(message)
            expect.eq(0, type_dialogs)
        end
    end)
end

function test.selected_element_was_removed()
    with_participants(function(participants)
        local view = gm_editor.GmScreen{target=participants.histfigs}:show()
        dfhack.with_finalize(function() view:dismiss() end, function()
            local editor = view.subviews[1]
            participants.histfigs:erase(0)
            expect.nil_(editor:getSelectedValue())
            editor:editSelected(1)
            expect.nil_(editor:getSelectedValue())
            editor:updateTarget(true, true)
            expect.nil_(editor:getSelectedValue())
            -- no opened object closes here, so the search text stays
            participants.histfigs:insert('#', -5)
            editor:updateTarget(true, true)
            participants.histfigs:erase(0)
            editor.subviews.filter_input:setText('0')
            expect.eq('0', editor.subviews.filter_input.text)
        end)
    end)
end

function test.list_stays_open_when_opened_element_was_removed()
    with_participants(function(participants)
        participants.histfigs:insert('#', -7)
        local view = gm_editor.GmScreen{target=participants}:show()
        dfhack.with_finalize(function() view:dismiss() end, function()
            local editor = view.subviews[1]
            editor:pushTarget(participants.histfigs)
            editor.subviews.list_main:setSelected(2)
            editor:pushTarget(participants) -- stands in for the opened element
            editor.subviews.filter_input:setText('units')
            participants.histfigs:erase(1)
            editor:updateTarget(true, true)
            expect.eq(participants.histfigs, editor:currentTarget().target)
            expect.eq('', editor.subviews.filter_input.text)
            expect.eq(1, #editor.subviews.list_main:getChoices())
        end)
    end)
end

function test.selected_row_opens_after_another_was_removed()
    dfhack.with_temp_object(df.activity_entry:new(), function(entry)
        dfhack.with_temp_object(df.activity_event_conversationst:new(), function(event)
            for _ = 1, 3 do entry.events:insert('#', event) end
            local view = gm_editor.GmScreen{target=entry.events}:show()
            dfhack.with_finalize(function() view:dismiss() end, function()
                local editor = view.subviews[1]
                local list = editor.subviews.list_main
                editor:editSelected(list:setSelected(3))
                editor:popTarget()
                entry.events:erase(2)
                editor:editSelected(list:setSelected(2))
                expect.eq(event, editor:currentTarget().target)
                expect.eq(2, editor.stack[1].selected)
                entry.events:resize(0)
                editor:updateTarget(true, true)
                editor:editSelected(list:getSelected()) -- no rows left
                expect.eq(entry.events, editor:currentTarget().target)
            end)
        end)
    end)
end

function test.locate_lua_table()
    expect.nil_(gm_editor.GmEditorUi:locate({}))
    expect.nil_(gm_editor.GmEditorUi:locate(dfhack.pen.parse{}))
    expect.table_eq({x=1, y=2, z=3}, gm_editor.GmEditorUi:locate({x=1.5, y=2, z=3}))
end
