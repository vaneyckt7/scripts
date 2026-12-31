config = {
    mode = 'fortress',
    target = 'caravan',
}

local movegoods = reqscript('internal/caravan/movegoods')
local common = reqscript('internal/caravan/common')
local gui = require('gui')
local mock = require('test_util.mock')

local function get_depot()
    for _, b in ipairs(df.global.world.buildings.all) do
        if df.building_tradedepotst:is_instance(b) then return b end
    end
end

local function expected_pending(w)
    local pending = w.pending_item_ids
    local sum = 0
    for item_id, item in pairs(w.items_by_id) do
        local marked = w.marked[item_id]
        if marked == nil then
            marked = not not pending[item_id] or item.flags.in_building
        end
        if marked then
            sum = sum + (w.item_values[item_id] or 0)
        end
    end
    return sum
end

local function find_choice(w, item_id)
    for _, choices in pairs(w.choices_cache) do
        for _, choice in ipairs(choices) do
            if choice.data.items[item_id] then return choice end
        end
    end
end

local function run_check()
    local depot = get_depot() or {centerx=0, centery=0, z=0, contained_items={}}
    local ids = {}
    for _, item in ipairs(df.global.world.items.other.IN_PLAY) do
        if common.get_perceived_value(item) > 0 then ids[item.id] = true end
    end
    if not next(ids) then return end
    local w = movegoods.MoveGoods{pending_item_ids=ids, depot=depot}
    for _, inside in ipairs{false, true} do
        for _, group in ipairs{false, true} do
            -- setOption matches option values, not labels
            w.subviews.inside_containers:setOption(inside)
            w.subviews.group_items:setOption(group)
            w:cache_choices()
            w:finish_scans()
            expect.eq(expected_pending(w), w.value_pending)
        end
    end
    return w
end

function test.value_pending_not_doubled_by_cache_builds()
    run_check()
end

function test.marks_persist_across_filter_views()
    local w = run_check()
    if not w then return end
    -- mark a non-container item (those appear in every filter view)
    local marked_id
    for _, choice in ipairs(w.choices_cache[1]) do
        for item_id, item_data in pairs(choice.data.items) do
            if not df.item_binst:is_instance(item_data.item)
                    and not item_data.item:isFoodStorage() then
                marked_id = item_id
                break
            end
        end
        if marked_id then break end
    end
    if not marked_id then return end
    local choice = find_choice(w, marked_id)
    w:toggle_item_base(choice, true)
    expect.true_(w.marked[marked_id])
    -- rebuild every view and verify the mark propagated
    for idx in pairs(w.choices_cache) do w.choices_cache[idx] = nil end
    for _, inside in ipairs{false, true} do
        for _, group in ipairs{false, true} do
            -- setOption matches option values, not labels
            w.subviews.inside_containers:setOption(inside)
            w.subviews.group_items:setOption(group)
            w:cache_choices()
            w:finish_scans()
            local c = find_choice(w, marked_id)
            if c then expect.true_(c.data.items[marked_id].pending) end
        end
    end
end

function test.overlays_hidden_when_depot_sheet_is_covered()
    local caravans, popups = df.global.plotinfo.caravans, df.global.world.status.popups
    caravans:insert('#', {new=true, trade_state=df.caravan_state.T_trade_state.AtDepot, time_remaining=1})
    -- set aside any popup the game is showing now
    local shown_popups = {}
    for i, popup in ipairs(popups) do shown_popups[i+1] = popup end
    popups:resize(0)
    local test_popup = df.popup_message:new()
    local depot = {jobs={}, getBuildStage=function() return 3 end, getMaxBuildStage=function() return 3 end}
    local covered_by
    dfhack.with_finalize(function()
        local caravan = caravans[#caravans-1]
        caravans:erase(#caravans-1)
        caravan:delete()
        test_popup:delete()
        popups:resize(0)
        for _, popup in ipairs(shown_popups) do popups:insert('#', popup) end
    end, function()
        mock.patch({
            {dfhack.gui, 'getSelectedBuilding', mock.func(depot)},
            {dfhack.gui, 'matchFocusString', function(focus) return focus == covered_by end},
        }, function()
            for _, overlay in ipairs{movegoods.MoveGoodsOverlay, movegoods.MoveGoodsHiderOverlay} do
                covered_by = nil
                expect.true_(overlay.ATTRS.visible())
                for _, focus in ipairs{'dwarfmode/UnitSelector', 'dwarfmode/Help'} do
                    covered_by = focus
                    expect.false_(overlay.ATTRS.visible())
                end
                covered_by = nil
                popups:insert('#', test_popup)
                expect.false_(overlay.ATTRS.visible())
                popups:resize(0)
            end
            -- these windows can leave the vanilla button uncovered, so it stays hidden
            for _, focus in ipairs{'dwarfmode/PatrolRoutes', 'dwarfmode/BurrowSelector', 'dwarfmode/AnnouncementAlert'} do
                covered_by = focus
                expect.false_(movegoods.MoveGoodsOverlay.ATTRS.visible())
                expect.true_(movegoods.MoveGoodsHiderOverlay.ATTRS.visible())
            end
        end)
    end)
end

function test.hider_not_drawn_over_announcement_alert()
    local hider = movegoods.MoveGoodsHiderOverlay{}
    local alert_open
    mock.patch(dfhack.gui, 'matchFocusString', function() return alert_open end, function()
        -- first column of the hider and its first column to the right of the alert window
        for x1, uncovered_x1 in pairs{[54]=98, [80]=98, [144]=144} do
            local rect = gui.mkdims_wh(x1, 11, 27, 3)
            for _, open in ipairs{false, true} do
                alert_open = open
                hider:onRenderFrame({fill=function(_, drawn)
                    expect.eq(open and uncovered_x1 or x1, drawn.x1)
                    expect.eq(x1 + 26, drawn.x2)
                end}, rect)
            end
        end
    end)
end

function test.hider_passes_clicks_to_announcement_alert()
    local sheets = df.global.game.main_interface.view_sheets
    local BUILDING, NONE = df.view_sheet_type.BUILDING, df.view_sheet_type.NONE
    local saved_open, saved_active_sheet = sheets.open, sheets.active_sheet
    local hider = movegoods.MoveGoodsHiderOverlay{}
    local mouse_over_hider, alert_open, click_closes_sheet = true, false, false
    hider.getMouseFramePos = function() return mouse_over_hider and 0 or nil end
    local click = mock.observe_func(function()
        -- with the depot sheet shown, the vanilla button would take the click
        expect.eq(NONE, sheets.active_sheet)
        if click_closes_sheet then sheets.open = false end
    end)
    dfhack.with_finalize(function()
        sheets.open, sheets.active_sheet = saved_open, saved_active_sheet
    end, function()
        mock.patch({
            {dfhack.gui, 'matchFocusString', function() return alert_open end},
            {gui, 'simulateInput', click},
        }, function()
            sheets.open, sheets.active_sheet = true, BUILDING
            expect.true_(hider:onInput{_MOUSE_L=true})
            alert_open = true
            expect.false_(hider:onInput{_MOUSE_R=true})
            mouse_over_hider = false
            expect.false_(hider:onInput{_MOUSE_L=true})
            expect.eq(0, click.call_count)

            mouse_over_hider = true
            expect.true_(hider:onInput{_MOUSE_L=true})
            expect.eq(1, click.call_count)
            expect.eq(BUILDING, sheets.active_sheet)

            click_closes_sheet = true
            expect.true_(hider:onInput{_MOUSE_L=true})
            expect.eq(2, click.call_count)
            expect.eq(NONE, sheets.active_sheet)
        end)
    end)
end
