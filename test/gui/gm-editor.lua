config.target = 'gui/gm-editor'

local dialogs = require('gui.dialogs')
local gm_editor = reqscript('gui/gm-editor')

function test.follow_selection()
    local unit, item = df.unit:new(), df.item_weaponst:new()
    local sheets = df.global.game.main_interface.view_sheets
    local selected_unit, selected_item
    local target = {}
    local df_screen = dfhack.gui.getDFViewscreen(true)
    local view, dialog

    dfhack.with_finalize(function()
        if dialog then dialog:dismiss() end
        if view then view:dismiss() end
        unit:delete()
        item:delete()
    end, function()
        -- other screens may find nothing, like a freeze screen under the editor
        mock.patch({
            {gm_editor, 'save_config', function() end},
            {dfhack.gui, 'getAnyUnit', function(scr) return scr == df_screen and selected_unit or nil end},
            {dfhack.gui, 'getAnyItem', function(scr) return scr == df_screen and selected_item or nil end},
            {sheets, 'open', true},
            {sheets, 'active_sheet', df.view_sheet_type.UNIT},
        }, function()
            view = gm_editor.GmScreen{target=target}:show()
            local editor = view.subviews[1]
            local function expect_target(expected, depth)
                view:onRender()
                expect.true_(editor:currentTarget().target == expected)
                expect.eq(depth, #editor.stack)
            end

            selected_unit = unit
            expect_target(target, 1)

            -- turning it on does not jump to what is already selected
            view:onInput{CUSTOM_ALT_F=true}
            expect_target(target, 1)
            selected_unit = nil
            expect_target(target, 1)
            selected_unit = unit
            expect_target(unit, 1)

            -- turning it on again keeps the shown part of the selected unit
            editor:pushTarget(target)
            view:onInput{CUSTOM_ALT_F=true}
            view:onInput{CUSTOM_ALT_F=true}
            expect_target(target, 2)

            -- without a unit sheet, the unit is only followed by the camera
            sheets.open = false
            expect_target(target, 2)
            sheets.open, sheets.active_sheet = true, df.view_sheet_type.ITEM
            selected_item = item
            expect_target(item, 1)

            -- inspecting a part of the item does not jump back to the item
            editor:pushTarget(target)
            expect_target(target, 2)

            -- selecting the same item again does
            selected_item = nil
            expect_target(target, 2)
            selected_item = item
            expect_target(item, 1)

            -- the target stays the same while a dialog is open, and after it closes
            editor:pushTarget(target)
            dialog = dialogs.InputBox{text=''}
            dialog:show()
            sheets.active_sheet, selected_item = df.view_sheet_type.UNIT, nil
            expect_target(target, 2)
            sheets.active_sheet, selected_item = df.view_sheet_type.ITEM, item
            dialog:dismiss()
            dialog = nil
            expect_target(target, 2)
            sheets.active_sheet, selected_item = df.view_sheet_type.UNIT, nil
            expect_target(unit, 1)

            view:onInput{CUSTOM_ALT_F=true}
            selected_item = item
            expect_target(unit, 1)
        end)
    end)
end
