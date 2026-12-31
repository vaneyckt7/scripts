config.target = 'split-stack'

-- runs split-stack on a fake stack of the given size and returns the sizes of the resulting stacks, the old stack last
local function split(stack_size, ...)
    local sizes, args = {}, {...}
    local item = {stack_size=stack_size, flags={on_ground=true}}
    function item:splitStack(size)
        self.stack_size = self.stack_size - size
        table.insert(sizes, size)
        return {categorize=function() end}
    end
    mock.patch(dfhack.gui, 'getSelectedItem', mock.func(item), function()
        dfhack.run_script('split-stack', table.unpack(args))
    end)
    table.insert(sizes, item.stack_size)
    return sizes
end

function test.split_sizes()
    expect.table_eq({3, 7}, split(10, '3'))
    expect.table_eq({4, 4, 2}, split(10, '--each', '4'))
    expect.table_eq({5, 5}, split(10, '--each', '5'))
    expect.table_eq({3, 3, 4}, split(10, '--stacks', '3'))
    expect.table_eq({2, 3, 3}, split(8, '--stacks', '3'))
    expect.table_eq({1, 1, 1}, split(3, '--stacks', '3'))
end

function test.refused()
    expect.error_match('must be smaller', curry(split, 10, '10'))
    expect.error_match('must be smaller', curry(split, 10, '--each', '10'))
    expect.error_match('from 2 to 10', curry(split, 10, '--stacks', '1'))
    expect.error_match('from 2 to 10', curry(split, 10, '--stacks', '11'))
    expect.error_match('not a stack', curry(split, 1, '1'))
    expect.error_match('positive integer', curry(split, 10, '0'))
    expect.error_match('only one of', curry(split, 10, '2', '--each', '3'))
end

function test.refused_when_held_by_unit_or_used_by_building()
    local item = df.item_ammost:new()
    item.stack_size = 5
    dfhack.with_finalize(function() item:delete() end, function()
        mock.patch(dfhack.gui, 'getSelectedItem', mock.func(item), function()
            local split_item = curry(dfhack.run_script, 'split-stack', '2')
            -- the new item is not on the ground, in a container, or in a building: the script sees it as held by a unit
            expect.error_match('held by a unit', split_item)
            item.flags.on_ground = true
            item.flags.in_building = true
            expect.error_match('in use by a building', split_item)
        end)
        expect.eq(5, item.stack_size)
    end)
end
