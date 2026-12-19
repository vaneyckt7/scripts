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

local conditions = {}
if command == 'list' then
    item.condition_forbid(conditions)
    item.executeWithPrinting('count', conditions, {artifact=true, owned=true, in_building=true, bytype=true})
elseif command == 'all' then
    -- leaves building parts alone: dwarves will not take apart a building whose part is forbidden
    item.executeWithPrinting('forbid', conditions, {artifact=true, owned=true})
elseif command == 'unreachable' then
    item.condition_reachable(conditions, {negate=true})
    item.executeWithPrinting('forbid', conditions, {owned=true})
else
    qerror(('Unknown command: %s'):format(command))
end
