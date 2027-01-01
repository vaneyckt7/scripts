config = {
    mode = 'fortress',
    target = 'caravan',
}

local movegoods = reqscript('internal/caravan/movegoods')
local common = reqscript('internal/caravan/common')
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

function test.search_by_stockpile_number()
    local piles = {df.building_stockpilest:new(), df.building_stockpilest:new()}
    piles[1].stockpile_number, piles[2].stockpile_number = 9071, 90710
    -- pretend that all items can be brought to the depot, on stockpile #9071 at odd x and on #90710 at even x
    local w
    dfhack.with_finalize(
        function() for _, pile in ipairs(piles) do pile:delete() end end,
        function()
            mock.patch({
                {dfhack.maps, 'getWalkableGroup', function() return 1 end},
                {dfhack.buildings, 'findAtTile', function(pos) return piles[2 - pos.x % 2] end},
            }, function() w = run_check() end)
        end)
    if not w then return end
    w.subviews.inside_containers:setOption(false)

    for _, char in ipairs{'#', '9', '0', '7', '1', '#'} do
        w.subviews.search:onInput{_STRING=char:byte()}
    end
    expect.eq('#9071#', w.subviews.search.text)
    -- a group is listed if any of its items are on the stockpile, an ungrouped item only if it is there itself
    for _, group_items in ipairs{true, false} do
        w.subviews.group_items:setOption(group_items)
        w:refresh_list()
        local listed = {}
        for _, choice in ipairs(w.subviews.list:getVisibleChoices()) do listed[choice.item_id or choice.data] = true end
        for _, choice in ipairs(w:get_choices()) do
            local on_pile = false
            for item_id, item_data in pairs(choice.data.items) do
                on_pile = on_pile or (choice.item_id or item_id) == item_id and dfhack.items.getPosition(item_data.item) % 2 == 1
            end
            expect.eq(on_pile, listed[choice.item_id or choice.data] or false, choice.data.desc)
        end
    end
end
