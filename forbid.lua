-- Forbid and list forbidden items on the map.

local argparse = require('argparse')
local item = reqscript('item')

local help = false
local positionals = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() help = true end},
})
local command = positionals[1] or 'list'

if help or command == 'help' then
    print(dfhack.script_help())
    return
end
if not ({list=true, all=true, unreachable=true})[command] then
    qerror(('Unknown command: %s'):format(command))
end
if positionals[2] then
    qerror(('Unknown argument: %s'):format(positionals[2]))
end

-- dwarves will not take apart a building whose part is forbidden
local function not_building_part(it)
    local bld = it.flags.in_building and dfhack.items.getHolderBuilding(it)
    if not bld then return true end
    for _, ci in ipairs(bld.contained_items) do
        if ci.item.id == it.id then return ci.use_mode ~= df.building_item_role_type.PERM end
    end
    return true
end

local conditions = {}
if command == 'list' then
    item.condition_forbid(conditions)
    item.executeWithPrinting('count', conditions, {artifact=true, owned=true, in_building=true, bytype=true})
elseif command == 'all' then
    table.insert(conditions, not_building_part)
    item.executeWithPrinting('forbid', conditions, {artifact=true, owned=true, in_building=true})
elseif command == 'unreachable' then
    item.condition_reachable(conditions, {negate=true})
    table.insert(conditions, not_building_part)
    item.executeWithPrinting('forbid', conditions, {owned=true, in_building=true})
end
