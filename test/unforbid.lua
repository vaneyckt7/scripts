config.mode = 'fortress'
config.target = 'unforbid'

local itemlib = reqscript('item')

-- conditions for items no citizen can reach (reachable == false) or some citizen can reach
local function reach(reachable, extra)
    local conditions = {extra}
    itemlib.condition_reachable(conditions, {negate=not reachable})
    return conditions
end

-- runs fn(item) on an unworn, forbidden item that `item` may change and that matches conditions,
-- then puts back every forbid flag and the item's wear
local function with_forbidden_item(conditions, fn)
    table.insert(conditions, function(item) return df.item_actual:is_instance(item) end)
    local _, items = itemlib.execute('count', conditions, {artifact=true, owned=true, in_building=true}, true)
    expect.lt(0, #items, 'needs a matching item')
    if #items == 0 then return end
    local item, before = items[1], {}
    for _, it in ipairs(df.global.world.items.other.IN_PLAY) do before[it.id] = it.flags.forbid end
    local wear = item.wear
    item.wear, item.flags.forbid = 0, true
    dfhack.with_finalize(function()
        item.wear = wear
        for _, it in ipairs(df.global.world.items.other.IN_PLAY) do it.flags.forbid = before[it.id] end
    end, function() fn(item) end)
end

function test.worn_items_need_include_worn()
    with_forbidden_item(reach(true), function(item)
        item.wear = 2
        dfhack.run_command_silent('unforbid', 'all')
        expect.true_(item.flags.forbid, 'unforbid all unforbade a worn item')
        dfhack.run_command_silent('unforbid', 'all', '-X')
        expect.false_(item.flags.forbid, 'unforbid all -X kept a worn item forbidden')
    end)
end

function test.unreachable_items_need_include_unreachable()
    with_forbidden_item(reach(false), function(item)
        dfhack.run_command_silent('unforbid', 'all')
        expect.true_(item.flags.forbid, 'unforbid all unforbade an unreachable item')
        dfhack.run_command_silent('unforbid', 'all', '-u')
        expect.false_(item.flags.forbid, 'unforbid all -u kept an unreachable item forbidden')
    end)
end

function test.owned_items_are_unforbidden()
    with_forbidden_item(reach(true, function(item) return item.flags.owned end), function(item)
        dfhack.run_command_silent('unforbid', 'all')
        expect.false_(item.flags.forbid)
    end)
end

function test.building_parts_are_unforbidden()
    with_forbidden_item(reach(true, function(item) return item.flags.in_building end), function(item)
        dfhack.run_command_silent('unforbid', 'all')
        expect.false_(item.flags.forbid)
    end)
end

function test.artifacts_are_unforbidden()
    with_forbidden_item(reach(true, function(item) return item.flags.artifact end), function(item)
        dfhack.run_command_silent('unforbid', 'all')
        expect.false_(item.flags.forbid)
    end)
end

function test.quiet_prints_nothing()
    with_forbidden_item(reach(true), function(item)
        local output, status = dfhack.run_command_silent('unforbid', 'all', '-q')
        expect.eq(CR_OK, status)
        expect.eq('', output)
        expect.false_(item.flags.forbid)
    end)
end

function test.unknown_command()
    expect.error_match('Unknown command: foo', curry(dfhack.run_script, 'unforbid', 'foo'))
end

function test.extra_words_are_an_error()
    with_forbidden_item(reach(true), function(item)
        expect.error_match('Unknown argument: rock', curry(dfhack.run_script, 'unforbid', 'all', 'rock'))
        expect.true_(item.flags.forbid, 'unforbid all rock unforbade an item')
    end)
end
