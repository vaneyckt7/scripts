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
