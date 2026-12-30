config.target = 'gui/autochop'
config.mode = 'fortress'

local plugin = require('plugins.autochop')

local function make_data()
    local burrow_configs = {}
    for id=1,30 do
        table.insert(burrow_configs, {id=id, name='Burrow '..id, chop=true})
    end
    return {
        summary={accessible_yield=0, designated_trees=0, expected_yield=0},
        tree_counts={},
        designated_tree_counts={},
        burrow_configs=burrow_configs,
    }
end

function test.refresh_keeps_scroll_position()
    local data = make_data()
    mock.patch(plugin, 'getTreeCountsAndBurrowConfigs', function() return data end, function()
        local _, env = dfhack.run_script_with_env({}, 'gui/autochop')
        dfhack.with_finalize(function() env.view:dismiss() end, function()
            local window = env.view.subviews[1]
            local list = window.subviews.list
            local function refresh()
                window.next_refresh_ms = 0
                window:onRenderBody()
            end

            list:on_scrollbar('down_large')
            local top = list.page_top
            expect.lt(1, top)
            refresh()
            expect.eq(top, list.page_top)
            expect.eq(top, list.scrollbar.top_elem)
            expect.eq(1, (list:getSelected()))

            -- moving the window keeps the scroll position
            window.frame.l = 1
            window:updateLayout()
            expect.eq(top, list.page_top)

            -- a shorter window keeps the selected burrow in view, also at the minimum height, which shows one burrow
            for _,height in ipairs{28, window.resize_min.h} do
                window.frame.h = 40
                window:updateLayout()
                list:setSelected(12)
                window.frame.h = height
                window:updateLayout()
                expect.le(list.page_top, 12)
                expect.lt(12, list.page_top + list.page_size)
            end

            -- minimizing and restoring the window keeps the scroll position
            window.frame.h = 28
            window:updateLayout()
            list:on_scrollbar(10)
            window:onInput{CUSTOM_ALT_M=true}
            window:onInput{CUSTOM_ALT_M=true}
            expect.eq(10, list.page_top)

            -- also when the list is scrolled to the end and the minimized window is made taller
            list:on_scrollbar(#data.burrow_configs)
            top = list.page_top
            window:onInput{CUSTOM_ALT_M=true}
            window.frame.h = 40
            window:updateLayout()
            window:onInput{CUSTOM_ALT_M=true}
            expect.eq(top, list.page_top)

            -- a selected burrow below the visible rows does not scroll the list
            list:setSelected(20)
            list:on_scrollbar(3)
            window:updateLayout()
            expect.eq(3, list.page_top)

            -- a selected burrow that was in view is in view after restoring into a shorter game window
            window.frame.h = 40
            window:updateLayout()
            list:setSelected(12)
            window:onInput{CUSTOM_ALT_M=true}
            env.view:onResize(dfhack.screen.getWindowSize(), 30)
            window:onInput{CUSTOM_ALT_M=true}
            expect.le(list.page_top, 12)
            expect.lt(12, list.page_top + list.page_size)

            -- also when the list got shorter and longer again while the window was minimized
            list:setSelected(20)
            window:onInput{CUSTOM_ALT_M=true}
            local burrow_configs = data.burrow_configs
            data.burrow_configs = {burrow_configs[1]}
            refresh()
            data.burrow_configs = burrow_configs
            refresh()
            window:onInput{CUSTOM_ALT_M=true}
            expect.eq(1, list.page_top)

            -- the selected last burrow is gone
            list:setSelected(#data.burrow_configs)
            table.remove(data.burrow_configs)
            refresh()
            expect.eq(#data.burrow_configs, list.selected)
            expect.lt(list.selected, list.page_top + list.page_size)

            -- fewer burrows than fit below the old scroll position
            while #data.burrow_configs > list.page_size + 1 do
                table.remove(data.burrow_configs)
            end
            list:on_scrollbar(30)
            refresh()
            expect.eq(2, list.page_top)

            data.burrow_configs = {}
            refresh()
            expect.eq(1, list.page_top)
        end)
    end)
end
