-- Creates a bedroom zone for each bed that isn't in a zone yet.

local argparse = require('argparse')
local quickfort = reqscript('quickfort')

local cur_zlevel, quiet = false, false
local positionals = argparse.processArgsGetopt({...}, {
    {'z', 'cur-zlevel', handler=function() cur_zlevel = true end},
    {'q', 'quiet', handler=function() quiet = true end},
})
if #positionals > 0 then
    print(dfhack.script_help())
    return
end

if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
    qerror('bedrooms needs a fortress map to be loaded')
end

local bedroom_count = 0
for _, bed in ipairs(df.global.world.buildings.other.BED) do
    if #bed.relations == 0 and (not cur_zlevel or bed.z == df.global.window_z) and
        not dfhack.buildings.markedForRemoval(bed)
    then
        local stats = quickfort.apply_blueprint{mode='zone', pos=xyz2pos(bed.x1, bed.y1, bed.z), data='b'}
        bedroom_count = bedroom_count + stats.zone_designated.value
    end
end

if not quiet then
    print(('Created %d bedroom(s).'):format(bedroom_count))
end
