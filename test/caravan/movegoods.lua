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

function test.assign_trade_select_and_collapse_all()
    local assign_trade = df.global.game.main_interface.assign_trade
    if assign_trade.open then return end
    local category_vectors = {'current_type_a_subtype', 'current_type_a_subcat1', 'current_type_a_subcat2',
        'current_type_a_expanded', 'current_type_a_on', 'current_type_a_flag'}
    local goods = {}
    local function add_good(mat_index, tag)
        local good = df.tradegoodslistst:new()
        good.it = df.item_boulderst:new()
        good.it:setMaterial(0)
        good.it:setMaterialIndex(mat_index)
        good.tag = tag
        table.insert(goods, good)
        assign_trade.current_type_tgi:insert('#', good)
        return good
    end
    local function get_tags()
        local tags = {}
        for _, good in ipairs(goods) do table.insert(tags, good.tag) end
        return tags
    end
    dfhack.with_finalize(function()
        assign_trade.current_type_tgi:resize(0)
        for _, name in ipairs(category_vectors) do assign_trade[name]:resize(0) end
        for _, good in ipairs(goods) do
            good.it:delete()
            good:delete()
        end
    end, function()
        assign_trade.current_type_tgi:resize(0)
        for _, name in ipairs(category_vectors) do assign_trade[name]:resize(4) end
        for idx = 0, 3 do
            assign_trade.current_type_a_subtype[idx] = -1
            assign_trade.current_type_a_subcat1[idx] = 0
            assign_trade.current_type_a_subcat2[idx] = idx
            assign_trade.current_type_a_expanded[idx] = true
            assign_trade.current_type_a_on[idx] = idx ~= 1 -- the item filter hides the second category
            assign_trade.current_type_a_flag[idx].can_do_select = idx ~= 3 -- the last category has no goods
        end
        add_good(2, 0)
        add_good(0, -1)
        add_good(1, 0)
        add_good(0, -2)
        local container = add_good(2, 3)
        container.expanded_container = true
        container.container_amount = 4

        movegoods.toggle_select_all()
        expect.table_eq({1, 2, 0, 3, 3}, get_tags())
        expect.true_(movegoods.all_selected())
        expect.false_(assign_trade.current_type_a_flag[1].all_selected)
        expect.eq(0, assign_trade.current_type_a_flag[3].whole)
        movegoods.toggle_select_all()
        expect.table_eq({0, -1, 0, -2, -2}, get_tags())
        expect.false_(movegoods.all_selected())
        expect.eq(0, assign_trade.current_type_a_flag[3].whole)

        assign_trade.scroll_position_item = 5
        movegoods.toggle_collapse_all()
        expect.eq(0, assign_trade.scroll_position_item)
        assign_trade.current_type_a_expanded[1] = true -- hidden categories do not count
        expect.true_(movegoods.all_collapsed())
        expect.eq(3 * 3, assign_trade.i_height)
        movegoods.toggle_collapse_all()
        expect.false_(movegoods.all_collapsed())
        expect.eq((3 + 4 + 4) * 3, assign_trade.i_height)
    end)
end
