-- Unforbid all items

local argparse = require('argparse')
local item = reqscript('item')

local help, quiet, include_unreachable, include_worn = false, false, false, false
local positionals = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() help = true end},
    {'q', 'quiet', handler=function() quiet = true end},
    {'X', 'include-worn', handler=function() include_worn = true end},
    {'u', 'include-unreachable', handler=function() include_unreachable = true end},
})

if help or positionals[1] == nil or positionals[1] == 'help' then
    print(dfhack.script_help())
    return
end
if positionals[1] ~= 'all' then
    qerror(('Unknown command: %s'):format(positionals[1]))
end
if positionals[2] then
    qerror(('Unknown argument: %s'):format(positionals[2]))
end

local conditions = {}
if not include_unreachable then item.condition_reachable(conditions) end
if not include_worn then item.condition_wear(conditions, 0, 1) end
local options = {artifact=true, owned=true, in_building=true}
if quiet then
    item.execute('unforbid', conditions, options)
else
    item.executeWithPrinting('unforbid', conditions, options)
end
