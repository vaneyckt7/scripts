-- Split the selected stack of items into smaller stacks.

local argparse = require('argparse')

local help = false
local each_size, stack_count

local positionals = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() help = true end},
    {'e', 'each', hasArg=true, handler=function(arg) each_size = argparse.positiveInt(arg, 'each') end},
    {'s', 'stacks', hasArg=true, handler=function(arg) stack_count = argparse.positiveInt(arg, 'stacks') end},
})

local split_size = positionals[1] and positionals[1] ~= 'help' and argparse.positiveInt(positionals[1], 'size')

if help or not (split_size or each_size or stack_count) then
    print(dfhack.script_help())
    return
end

if #positionals > 1 or (split_size and each_size) or (split_size and stack_count) or (each_size and stack_count) then
    qerror('Give only one of: a size, --each, or --stacks')
end

local item = dfhack.gui.getSelectedItem(true) or qerror('Select a stack of items first')
local total = item.stack_size

if total < 2 then
    qerror('The selected item is not a stack that can be split')
elseif (split_size or each_size or 1) >= total then
    qerror(('The size must be smaller than the selected stack, which has %d items'):format(total))
elseif stack_count and (stack_count < 2 or stack_count > total) then
    qerror(('The number of stacks must be from 2 to %d, the size of the selected stack'):format(total))
end

-- the game puts a new stack where the old one is, except when a unit holds the old one: then the new one is nowhere
if not (item.flags.on_ground or dfhack.items.getContainer(item) or dfhack.items.getHolderBuilding(item)) then
    qerror('Cannot split a stack that is held by a unit or is in flight')
end

-- the game does not add the new stack to what the building uses or displays, so the new stack would be stuck there
-- goods marked for trade in a depot have the same flag, and those can be split
if item.flags.in_building and not df.building_tradedepotst:is_instance(dfhack.items.getHolderBuilding(item)) then
    qerror('Cannot split a stack that is on display or in use by a building')
end

local stacks = stack_count or each_size and math.ceil(total / each_size) or 2
for stacks_left = stacks, 2, -1 do
    item:splitStack(split_size or each_size or item.stack_size // stacks_left, true):categorize(true)
end

print(('Split a stack of %d items into %d stacks'):format(total, stacks))
