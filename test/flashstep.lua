config = {
    target = 'flashstep',
    mode = 'fortress',
}

-- a walkable tile with walkable tiles all around it and no units nearby
local function find_open_pos(start_pos)
    for x = start_pos.x-40, start_pos.x+40 do
        for y = start_pos.y-40, start_pos.y+40 do
            local free = true
            for dx = -1, 1 do
                for dy = -1, 1 do
                    local pos = xyz2pos(x+dx, y+dy, start_pos.z)
                    local designation, occupancy = dfhack.maps.getTileFlags(pos)
                    free = free and dfhack.maps.canWalkBetween(start_pos, pos) and not designation.hidden and
                        not occupancy.unit and not occupancy.unit_grounded and occupancy.building == 0
                end
            end
            if free then return xyz2pos(x, y, start_pos.z) end
        end
    end
end

local function set_tiletype(pos, tiletype)
    dfhack.maps.getTileBlock(pos).tiletype[pos.x%16][pos.y%16] = tiletype
end

function test.party_lands_around_adventurer()
    local units = {}
    for _, unit in ipairs(dfhack.units.getCitizens(true)) do
        if not unit.flags1.rider and not unit.flags1.ridden and not unit.flags1.on_ground then
            table.insert(units, unit)
        end
    end
    local adventurer, companion, pet, dead, mount = table.unpack(units)
    local old_positions = {}
    for _, unit in ipairs{adventurer, companion, pet, dead, mount} do
        old_positions[unit] = copyall(unit.pos)
    end
    local target = find_open_pos(adventurer.pos)
    local door_pos = xyz2pos(target.x-1, target.y-1, target.z)
    local fire_pos = xyz2pos(target.x, target.y-1, target.z)
    local fire_pos_tiletype = dfhack.maps.getTileType(fire_pos)
    local target_flags = dfhack.maps.getTileFlags(target)
    local old_liquid_type, old_flow_size = target_flags.liquid_type, target_flags.flow_size
    local real_teleport = dfhack.units.teleport

    local party = df.global.adventure.interactions
    mock.patch({
        {dfhack.world, 'getAdventurer', mock.func(adventurer)},
        {dfhack.gui, 'getMousePos', mock.func(target)},
        -- like a closed door: walkable, but refuses units
        {dfhack.units, 'teleport', function(unit, pos) return not same_xyz(pos, door_pos) and real_teleport(unit, pos) end},
    }, function()
        dfhack.with_finalize(function()
            party.party_core_members:resize(0)
            party.party_pets:resize(0)
            dead.flags2.killed = false
            target_flags.liquid_type, target_flags.flow_size = old_liquid_type, old_flow_size
            set_tiletype(fire_pos, fire_pos_tiletype)
            dfhack.maps.getTileFlags(old_positions[companion]).hidden = false
            -- this also makes the pet dismount
            for unit, pos in pairs(old_positions) do
                if not same_xyz(unit.pos, pos) then dfhack.units.teleport(unit, pos) end
            end
        end, function()
            party.party_core_members:insert('#', adventurer.hist_figure_id)
            party.party_core_members:insert('#', companion.hist_figure_id)
            party.party_core_members:insert('#', dead.hist_figure_id)
            party.party_pets:insert('#', pet.hist_figure_id)
            dead.flags2.killed = true
            dfhack.maps.getTileFlags(companion.pos).hidden = true
            set_tiletype(fire_pos, df.tiletype.Fire)
            pet.flags1.rider, pet.relationship_ids.RiderMount, mount.flags1.ridden = true, mount.id, true
            df.global.world.units.other.ANY_RIDER:insert('#', pet)
            dfhack.units.teleport(pet, mount.pos)
            dfhack.run_script('flashstep')

            expect.table_eq(target, adventurer.pos)
            for _, unit in ipairs{companion, pet} do
                expect.eq(1, math.max(math.abs(unit.pos.x - target.x), math.abs(unit.pos.y - target.y)))
                expect.eq(target.z, unit.pos.z)
                expect.false_(unit.flags1.on_ground)
                expect.false_(same_xyz(unit.pos, fire_pos), 'nobody lands in the fire')
            end
            expect.false_(same_xyz(companion.pos, pet.pos))
            expect.table_eq(old_positions[dead], dead.pos)
            expect.true_(pet.flags1.rider, 'the pet is still riding')
            expect.table_eq(mount.pos, pet.pos)

            pet.relationship_ids.RiderMount = adventurer.id
            dfhack.run_script('flashstep')
            expect.table_eq(target, adventurer.pos, 'a pet riding the adventurer does not move them off the target')

            -- the companion now carries the pet, like a mother carries her baby
            mount.flags1.ridden, companion.flags4.carrying_somebody = false, true
            pet.relationship_ids.RiderMount = companion.id
            dfhack.units.teleport(pet, companion.pos)
            local companion_pos = copyall(companion.pos)
            -- like a dead end: the companion's own tile is the only one next to the target
            party.party_pets:resize(0)
            mock.patch(dfhack.maps, 'canWalkBetween', function(_, pos) return same_xyz(pos, companion_pos) end,
                function() dfhack.run_script('flashstep') end)
            expect.table_eq(companion_pos, companion.pos, 'a companion already next to the target stays there')
            expect.false_(companion.flags1.on_ground, 'a companion who carries someone does not lie down on their own tile')

            mock.patch(dfhack.maps, 'getWalkableGroup', mock.func(0), function() dfhack.run_script('flashstep') end)
            expect.table_eq(companion_pos, companion.pos, 'the party stays behind when the target is not walkable')

            target_flags.liquid_type, target_flags.flow_size = true, 3
            dfhack.run_script('flashstep')
            expect.table_eq(companion_pos, companion.pos, 'the party stays behind when the target is in magma')
        end)
    end)
end
