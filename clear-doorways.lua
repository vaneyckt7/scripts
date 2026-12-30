-- Marks items that lie in doorways for dumping
--@module = true

local argparse = require('argparse')

-- ids of the clothes that soldiers wear and the tools that they work with when off duty, such as a pick
local function get_off_duty_gear()
    local gear = {}
    local function add_gear(unit)
        for _, id in ipairs(unit.uniform.uniforms.CLOTHING) do gear[id] = true end
    end
    -- not only squad members: a soldier who has just left the squad may not have taken the things back yet
    for _, unit in ipairs(df.global.world.units.active) do
        if not dfhack.units.isDead(unit) and not dfhack.units.isInvader(unit) then add_gear(unit) end
    end
    -- soldiers away on a mission are only in this list, but so are those who were expelled or who died on a mission,
    -- and isDead does not notice the latter
    for _, unit in ipairs(df.global.world.units.all) do
        -- a mercenary who lives in the fort can be in a squad without being a member of the fort's group
        local squad = df.squad.find(unit.military.squad_id)
        local is_ours = dfhack.units.isOwnGroup(unit) or squad and squad.entity_id == df.global.plotinfo.group_id
        local figure = is_ours and df.historical_figure.find(unit.hist_figure_id)
        if figure and figure.died_year == -1 then add_gear(unit) end
    end
    return gear
end

local function should_dump(item, off_duty_gear)
    local flags = item.flags
    -- dwarves do not fetch an item that is marked for dumping while it is owned or forbidden
    if flags.dump and not (flags.owned or flags.forbid) then return false end
    -- the game itself forbids most dead vermin, so for those the flag does not mean that the player wants them left alone
    if flags.forbid and item:getType() ~= df.item_type.REMAINS then return false end
    -- an off-duty soldier drops assigned equipment on the floor and picks it up again when going on duty
    if dfhack.items.isSquadEquipment(item) then return false end
    -- a soldier going on duty does the same with off-duty clothes and tools, and takes them back when off duty
    if off_duty_gear[item.id] then return false end
    -- a minecart that rolls through a door is on_ground too
    return flags.on_ground and item:getVehicleID() < 0 and not (flags.in_job or flags.artifact or flags.trader or
        flags.dead_dwarf or flags.construction or flags.garbage_collect or flags.spider_web or flags.encased)
end

function dump_doorway_items()
    local count = 0
    local off_duty_gear
    for _, door in ipairs(df.global.world.buildings.other.DOOR) do
        -- a door that is only planned has no doorway to clear yet
        if door:getBuildStage() < door:getMaxBuildStage() then goto continue end
        local block = dfhack.maps.getTileBlock(door.x1, door.y1, door.z)
        -- this flag holds the door open; without it there is no need to search all items in the block
        if not block.occupancy[door.x1 % 16][door.y1 % 16].item then goto continue end
        off_duty_gear = off_duty_gear or get_off_duty_gear()
        for _, id in ipairs(block.items) do
            local item = df.item.find(id)
            if item and item.pos.x == door.x1 and item.pos.y == door.y1 and should_dump(item, off_duty_gear) then
                -- like cleanowned: take dropped clothing away from its owner so that it can be dumped
                if item.flags.owned then dfhack.items.setOwner(item, nil) end
                item.flags.forbid = false
                item.flags.dump = true
                count = count + 1
            end
        end
        ::continue::
    end
    return count
end

if dfhack_flags.module then return end

local help, quiet = false, false
local positionals = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() help = true end},
    {'q', 'quiet', handler=function() quiet = true end},
})

if help or #positionals > 0 then
    print(dfhack.script_help())
    return
end

if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
    qerror('This script requires a fortress map to be loaded')
end

local count = dump_doorway_items()
if count > 0 or not quiet then
    print(('Marked %d item(s) in doorways for dumping.'):format(count))
end
