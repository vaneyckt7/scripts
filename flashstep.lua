local function reveal_tile(pos)
    local block = dfhack.maps.getTileBlock(pos)
    if not block then return end  -- off the edge of the map
    local des = block.designation[pos.x%16][pos.y%16]
    des.hidden = false
    des.pile = true  -- reveal the tile on the map
end

-- moves the mount if the unit is riding one, which brings the rider along; moving the rider would dismount it
local function teleport(unit, pos)
    local mount = unit.flags1.rider and df.unit.find(unit.relationship_ids.RiderMount) or unit
    -- a unit carrying someone (a rider or a baby) lies down if teleported to its own tile, because both take up that tile
    if (mount.flags1.ridden or mount.flags4.carrying_somebody) and same_xyz(mount.pos, pos) then return true end
    return dfhack.units.teleport(mount, pos)
end

-- both count as walkable, but hurt anyone who stands there
local function is_fire_or_magma(pos)
    local designation = dfhack.maps.getTileFlags(pos)
    return designation.liquid_type and designation.flow_size > 0 or
        df.tiletype.attrs[dfhack.maps.getTileType(pos)].material == df.tiletype_material.FIRE
end

-- puts the unit on a free tile next to pos; if there is none, a unit already next to pos stays there, others land on pos
local function teleport_next_to(unit, pos)
    local last_resort_pos = pos
    for dy = -1, 1 do
        for dx = -1, 1 do
            local landing_pos = xyz2pos(pos.x+dx, pos.y+dy, pos.z)
            if dfhack.maps.canWalkBetween(pos, landing_pos) and not is_fire_or_magma(landing_pos) then
                local _, occupancy = dfhack.maps.getTileFlags(landing_pos)
                -- closed doors count as walkable, but a unit can't be teleported onto one
                if not occupancy.unit and not occupancy.unit_grounded and teleport(unit, landing_pos) then return end
                if same_xyz(unit.pos, landing_pos) then last_resort_pos = landing_pos end
            end
        end
    end
    teleport(unit, last_resort_pos)
end

local function teleport_party(adventurer, pos)
    -- don't drop the party into deep water, open air, fire or magma
    if dfhack.maps.getWalkableGroup(pos) == 0 or is_fire_or_magma(pos) then return end
    local party = df.global.adventure.interactions
    for _, members in ipairs{party.party_core_members, party.party_extra_members, party.party_pets, party.party_extra_pets} do
        for _, histfig_id in ipairs(members) do
            local histfig = df.historical_figure.find(histfig_id)
            local unit = histfig and df.unit.find(histfig.unit_id)
            -- ridden mounts move with their riders, and anyone riding the adventurer has already come along
            if unit and unit ~= adventurer and not unit.flags1.ridden and
                not (unit.flags1.rider and unit.relationship_ids.RiderMount == adventurer.id) and
                dfhack.units.isActive(unit) and not dfhack.units.isDead(unit)
            then
                reveal_tile(unit.pos)  -- a unit on a hidden tile can't be teleported
                teleport_next_to(unit, pos)
            end
        end
    end
end

local function flashstep()
    local unit = dfhack.world.getAdventurer()
    if not unit then return end
    local pos = dfhack.gui.getMousePos()
    if not pos then return end
    if teleport(unit, pos) then
        reveal_tile(xyz2pos(pos.x-1, pos.y-1, pos.z))
        reveal_tile(xyz2pos(pos.x,   pos.y-1, pos.z))
        reveal_tile(xyz2pos(pos.x+1, pos.y-1, pos.z))
        reveal_tile(xyz2pos(pos.x-1, pos.y,   pos.z))
        reveal_tile(pos)
        reveal_tile(xyz2pos(pos.x+1, pos.y,   pos.z))
        reveal_tile(xyz2pos(pos.x-1, pos.y+1, pos.z))
        reveal_tile(xyz2pos(pos.x,   pos.y+1, pos.z))
        reveal_tile(xyz2pos(pos.x+1, pos.y+1, pos.z))
        teleport_party(unit, pos)
    end
end

flashstep()
