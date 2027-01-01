local argparse = require('argparse')

local quiet = false
argparse.processArgsGetopt({...}, {
    {'q', 'quiet', handler=function() quiet = true end},
})

local count = 0
for _, tomb in ipairs(df.global.world.buildings.other.ZONE_TOMB) do
    local unit = df.unit.find(tomb.assigned_unit_id)
    if not unit then goto next_tomb end
    -- parts that were reanimated are still listed here, although they now have the unit_id of the undead unit
    for _, item_id in ipairs(unit.corpse_parts) do
        local item = df.item.find(item_id)
        if item and not item.flags.dead_dwarf then
            item.flags.dead_dwarf = true
            count = count + 1
        end
    end
    ::next_tomb::
end

if count > 0 or not quiet then
    print(('Allowed %d body part(s) to be buried.'):format(count))
end
