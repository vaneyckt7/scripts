config.target = 'cannibalism'

local function make_item(...)
    return {flags={dead_dwarf=true}, contents={...}}
end

local function run(selected_item, adventurer)
    mock.patch({
        {dfhack.gui, 'getSelectedItem', mock.func(selected_item)},
        {dfhack.world, 'getAdventurer', mock.func(adventurer)},
        {dfhack.items, 'getContainedItems', function(item) return item.contents end},
    }, function() dfhack.run_script('cannibalism') end)
end

function test.carried_items()
    local meat = make_item()
    local bag = make_item(meat)
    local backpack = make_item(bag)
    run(nil, {inventory={{item=backpack}}})
    expect.false_(backpack.flags.dead_dwarf)
    expect.false_(bag.flags.dead_dwarf)
    expect.false_(meat.flags.dead_dwarf)
end

function test.only_selected_item()
    local selected, carried = make_item(), make_item()
    run(selected, {inventory={{item=carried}}})
    expect.false_(selected.flags.dead_dwarf)
    expect.true_(carried.flags.dead_dwarf)
end

function test.selected_item_without_adventurer()
    local selected = make_item()
    expect.error_match('adventure mode', function() run(selected) end)
    expect.true_(selected.flags.dead_dwarf)
end
