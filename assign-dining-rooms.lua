--@module = true

local argparse = require('argparse')
local utils = require('utils')

-- unlike the tile type, this also knows about windows, statues, and other buildings that block the way
local function is_walkable(x, y, z)
    return dfhack.maps.getWalkableGroup(xyz2pos(x, y, z)) ~= 0
end

-- dx, dy is the direction of travel through the tile. An opening one tile wide counts as a doorway even without a door.
-- A tile of a corridor that runs between two rooms does not, since the corridor continues to its sides.
local function is_doorway(x, y, z, dx, dy)
    return is_walkable(x, y, z) and (
        df.building_doorst:is_instance(dfhack.buildings.findAtTile(x, y, z)) or
        not is_walkable(x + dy, y + dx, z) and not is_walkable(x - dy, y - dx, z))
end

local directions = {{0, -1}, {0, 1}, {-1, 0}, {1, 0}}

-- every free dining room is compared with every bedroom, and reading these fields from the zone each time is slow
local function get_room(zone)
    return {zone=zone, x1=zone.x1, x2=zone.x2, y1=zone.y1, y2=zone.y2, z=zone.z}
end

-- whether you can walk from one zone into the other directly or through one doorway
local function is_adjoining(bedroom, dining_room)
    local z = bedroom.z
    if z ~= dining_room.z or
        bedroom.x1 > dining_room.x2 + 2 or bedroom.x2 < dining_room.x1 - 2 or
        bedroom.y1 > dining_room.y2 + 2 or bedroom.y2 < dining_room.y1 - 2
    then
        return false
    end
    -- zones can include walls, which must not connect the rooms on either side of them
    local function has_floor(room, x, y)
        return dfhack.buildings.containsTile(room.zone, x, y) and is_walkable(x, y, z)
    end
    for x = bedroom.x1, bedroom.x2 do
        for y = bedroom.y1, bedroom.y2 do
            if not has_floor(bedroom, x, y) then goto continue end
            for _, dir in ipairs(directions) do
                local dx, dy = dir[1], dir[2]
                if has_floor(dining_room, x + dx, y + dy) or
                    has_floor(dining_room, x + 2*dx, y + 2*dy) and is_doorway(x + dx, y + dy, z, dx, dy)
                then
                    return true
                end
            end
            ::continue::
        end
    end
    return false
end

-- Returns nil if there is no adjoining bedroom, or if the dining room could be meant for more than one household:
-- it adjoins a dormitory, or an adjoining bedroom is unclaimed, rented out by a tavern, or owned by someone who
-- is dead, away from the map, or not the owner's spouse.
local function get_adjoining_bedroom_owner(dining_room, bedrooms)
    local owner
    for _, bedroom in ipairs(bedrooms) do
        if is_adjoining(bedroom, dining_room) then
            local bedroom_owner = bedroom.zone.location_id == -1 and dfhack.buildings.getOwner(bedroom.zone)
            -- An owner who is away may never return: expelled, captured, or killed on a raid, which isDead does not report.
            -- isActive is no help, since it stays true for an expelled unit.
            if not bedroom_owner or dfhack.units.isDead(bedroom_owner) or
                not utils.linear_index(df.global.world.units.active, bedroom_owner.id, 'id')
            then
                return
            end
            owner = owner or bedroom_owner
            if owner ~= bedroom_owner and owner.relationship_ids.Spouse ~= bedroom_owner.id then return end
        end
    end
    return owner
end

-- returns the number of dining rooms that were assigned
function assign_dining_rooms()
    local bedrooms, dining_rooms = {}, {}
    -- don't loop over buildings.other.ZONE_BEDROOM etc.: they can still list a deleted zone, and reading it crashes
    for _, zone in ipairs(df.global.world.buildings.all) do
        if not df.building_civzonest:is_instance(zone) then goto continue end
        -- a dormitory never has an owner, so it counts as an unclaimed bedroom
        if zone.type == df.civzone_type.Bedroom or zone.type == df.civzone_type.Dormitory then
            table.insert(bedrooms, get_room(zone))
        -- preserve-rooms suspends the rooms that it reserves
        elseif zone.type == df.civzone_type.DiningHall and
            zone.assigned_unit_id == -1 and zone.location_id == -1 and zone.spec_sub_flag.active
        then
            table.insert(dining_rooms, get_room(zone))
        end
        ::continue::
    end
    local assigned_count = 0
    for _, dining_room in ipairs(dining_rooms) do
        local owner = get_adjoining_bedroom_owner(dining_room, bedrooms)
        if owner then
            dfhack.buildings.setOwner(dining_room.zone, owner)
            assigned_count = assigned_count + 1
            print(('Assigned a dining room to %s'):format(dfhack.df2console(dfhack.units.getReadableName(owner))))
        end
    end
    return assigned_count
end

if dfhack_flags.module then
    return
end

local quiet = false
local positionals = argparse.processArgsGetopt({...}, {
    {'q', 'quiet', handler=function() quiet = true end},
})
if #positionals > 0 then
    print(dfhack.script_help())
    return
end

if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
    qerror('assign-dining-rooms needs a fortress map to be loaded')
end

local assigned_count = assign_dining_rooms()
if not quiet then
    print(('Assigned %d dining room(s).'):format(assigned_count))
end
