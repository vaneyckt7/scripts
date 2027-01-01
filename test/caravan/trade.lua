config.target = 'caravan'

local trade_internal = reqscript('internal/caravan/trade')

local trade = df.global.game.main_interface.trade
local goodflags = trade.goodflag[1]

-- a loose item, a bin with two items, and a bin with one item
local CONTAINED = {false, false, true, true, false, true}

local function resize_goods(size)
    trade.good[1]:resize(size)
    goodflags:resize(size)
end

local function test_wrapper(test_fn)
    dfhack.with_finalize(curry(resize_goods, 0), function()
        resize_goods(0)
        resize_goods(#CONTAINED)
        for i, contained in ipairs(CONTAINED) do
            goodflags[i-1].contained = contained
        end
        test_fn()
    end)
end
config.wrapper = test_wrapper

local function toggle(item_idx)
    trade_internal.Trade.toggle_item(nil, nil, {data={list_idx=1, item_idx=item_idx}})
end

local function get_selected()
    local selected = {}
    for item_idx, goodflag in ipairs(goodflags) do
        if goodflag.selected then table.insert(selected, item_idx) end
    end
    return selected
end

function test.toggle_bin_with_contents()
    toggle(1)
    expect.table_eq({1, 2, 3}, get_selected())
    toggle(1)
    expect.table_eq({}, get_selected())
end

function test.toggle_last_bin()
    toggle(4)
    expect.table_eq({4, 5}, get_selected())
end

function test.toggle_loose_item()
    toggle(0)
    expect.table_eq({0}, get_selected())
end

function test.toggle_one_item_in_selected_bin()
    toggle(1)
    toggle(2)
    expect.table_eq({1, 3}, get_selected())
end

function test.for_selected_item_skips_unselected_contents()
    goodflags[1].selected = true
    goodflags[3].selected = true
    local visited = {}
    trade_internal.for_selected_item(1, function(item_idx) table.insert(visited, item_idx) end)
    expect.table_eq({1, 3}, visited)
end
