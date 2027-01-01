-- Lock and unlock doors and hatches

--@module = true

local argparse = require('argparse')
local utils = require('utils')

local BUILDINGS = {
    doors={'DOOR'},
    hatches={'HATCH'},
    all={'DOOR', 'HATCH'},
}

-- follows the rules of the lock buttons on the building sheet; returns whether the game allows the change
function set_locked(bld, locked)
    local flags = bld.door_flags
    if flags.operated_by_mechanisms or flags.taken_by_invaders or flags.used_by_intruder or
        (locked and not flags.closed)
    then
        return false
    end
    flags.forbidden = locked
    -- the game does not change the occupancy for hatches
    if df.building_doorst:is_instance(bld) then
        local _, occupancy = dfhack.maps.getTileFlags(utils.getBuildingCenter(bld))
        occupancy.building = locked and df.tile_building_occ.Impassable or df.tile_building_occ.Dynamic
    end
    df.global.world.reindex_pathfinding = true
    return true
end

local function main(args)
    local help, burrow_name = false, nil
    local positionals = argparse.processArgsGetopt(args, {
        {'h', 'help', handler=function() help = true end},
        {'b', 'burrow', hasArg=true, handler=function(name) burrow_name = name end},
    })

    local command, which = positionals[1], positionals[2] or 'doors'
    if help or not command or command == 'help' then
        print(dfhack.script_help())
        return
    end
    if command ~= 'lock' and command ~= 'unlock' then
        qerror('Unknown command: ' .. command)
    end
    if not BUILDINGS[which] or #positionals > 2 then
        qerror('Expected one of: doors, hatches, all')
    end
    if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
        qerror('This script requires a fortress map to be loaded')
    end
    local burrow = burrow_name and
        (dfhack.burrows.findByName(burrow_name, true) or qerror('Burrow not found: ' .. burrow_name))

    local locked = command == 'lock'
    local changed, skipped = 0, 0
    for _, category in ipairs(BUILDINGS[which]) do
        for _, bld in ipairs(df.global.world.buildings.other[category]) do
            if bld.door_flags.forbidden ~= locked and
                bld:getBuildStage() == bld:getMaxBuildStage() and
                (not burrow or dfhack.burrows.isAssignedTile(burrow, utils.getBuildingCenter(bld)))
            then
                if set_locked(bld, locked) then
                    changed = changed + 1
                else
                    skipped = skipped + 1
                end
            end
        end
    end

    local noun = which == 'all' and 'doors and hatches' or which
    print(('%s %d %s'):format(locked and 'Locked' or 'Unlocked', changed, noun))
    if skipped > 0 then
        print(('Skipped %d %s that are %slinked to a lever or pressure plate, or used by intruders'):format(
            skipped, noun, locked and 'open, ' or ''))
    end
end

if not dfhack_flags.module then
    main({...})
end
