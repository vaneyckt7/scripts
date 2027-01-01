local utils = require('utils')

-- unit thinks they own the item but the item doesn't hold the proper
-- ref that actually makes this true
local function clean_item_ownership()
    for _,unit in ipairs(dfhack.units.getCitizens()) do
        for index = #unit.owned_items-1, 0, -1 do
            local item_id = unit.owned_items[index]
            local item = df.item.find(item_id)
            if item then
                for _, ref in ipairs(item.general_refs) do
                    if df.general_ref_unit_itemownerst:is_instance(ref) then
                        -- make sure the ref belongs to unit
                        if ref.unit_id == unit.id then goto continue end
                    end
                end
            end
            print(('fix/ownership: Erasing invalid claim on item #%d for %s'):format(
                item_id, dfhack.df2console(dfhack.units.getReadableName(unit))))
            unit.owned_items:erase(index)
            ::continue::
        end
    end
end

local other = df.global.world.buildings.other
local zone_vecs = {
    other.ZONE_BEDROOM,
    other.ZONE_OFFICE,
    other.ZONE_DINING_HALL,
    other.ZONE_TOMB,
}

-- the parentheses drop the second result, the zone itself
local function owned_zone_index(unit, zone)
    return (utils.linear_index(unit.owned_buildings, zone.id, 'id'))
end

-- after a save is loaded, units that are away from the fort only exist as historical figures
local dead_figures
local function find_dead_figure(unit_id)
    if not dead_figures then
        dead_figures = {}
        for _,hf in ipairs(df.global.world.history.figures) do
            if hf.died_year ~= -1 then dead_figures[hf.unit_id] = hf end
        end
    end
    return dead_figures[unit_id]
end

-- returns the unit, or its historical figure if the unit is not loaded; nil if it is alive
local function find_dead(unit_id)
    local unit = df.unit.find(unit_id)
    if not unit then return find_dead_figure(unit_id) end
    if dfhack.units.isDead(unit) then return unit end
    -- a death away from the fort, such as on a raid, is only recorded in the historical figure
    local hf = df.historical_figure.find(unit.hist_figure_id)
    if hf and hf.died_year ~= -1 and not utils.linear_index(df.global.world.units.active, unit_id, 'id') then
        return unit
    end
end

-- the game does this itself when a unit dies, but it can miss some rooms
local function free_room_of_dead_owner(zone, owner)
    local spouse
    for _,unit in ipairs(df.global.world.units.all) do
        -- the game clears the spouse link of a unit that leaves the map, so a unit without a link can also be the spouse
        local spouse_id = unit.relationship_ids.Spouse
        if (spouse_id == zone.assigned_unit_id or spouse_id == -1 and not spouse) and
            owned_zone_index(unit, zone) and not find_dead(unit.id)
        then
            spouse = unit
        end
    end
    print(('fix/ownership: %s of dead owner %s %s'):format(
        df.civzone_type[zone:getSubtype()], dfhack.df2console(dfhack.units.getReadableName(owner)),
        spouse and 'now belongs to their spouse' or 'is now unassigned'))
    -- setOwner will add the room to this list again
    if spouse then spouse.owned_buildings:erase(owned_zone_index(spouse, zone)) end
    dfhack.buildings.setOwner(zone, spouse)
end

local function relink_zones()
    for _,zones in ipairs(zone_vecs) do
        for _,zone in ipairs(zones) do
            if zone.assigned_unit_id == -1 then goto continue end
            local dead_owner = zone:getSubtype() ~= df.civzone_type.Tomb and find_dead(zone.assigned_unit_id)
            if dead_owner then
                free_room_of_dead_owner(zone, dead_owner)
                goto continue
            end
            local unit = dfhack.buildings.getOwner(zone)
            if unit and not owned_zone_index(unit, zone) then
                print(('fix/ownership: Restoring %s ownership link for %s'):format(
                    df.civzone_type[zone:getSubtype()], dfhack.df2console(dfhack.units.getReadableName(unit))))
                dfhack.buildings.setOwner(zone, nil)
                dfhack.buildings.setOwner(zone, unit)
            end
            ::continue::
        end
    end
end

local args = {...}

if args[1] == "help" then
    print(dfhack.script_help())
    return
end

clean_item_ownership()
relink_zones()
