config.target = 'assign-dining-rooms'
config.mode = 'title' -- no units or buildings are loaded, so the test can add its own

local assign_dining_rooms = reqscript('assign-dining-rooms').assign_dining_rooms

-- Owners by bedroom letter. A and S are married, K was killed, L has left the map, and U is an unclaimed bedroom.
local UNIT_IDS = {A=1, B=2, S=3, K=4, L=5, U=-1}

-- Draws rooms and returns the id of the unit that the dining room is assigned to. '#' is a wall, '.' is floor outside of
-- any zone, 'D' is the dining room, and other letters are bedrooms. Lowercase letters are walls that are part of the zone.
-- The bedroom with the letter unlisted is left out of buildings.all. If door is passed, every tile has that door.
-- change_zones can edit the zones, which are listed by letter, before the script runs.
local function get_assigned_id(rows, unlisted, door, change_zones)
    local units, active_units, buildings = df.global.world.units.all, df.global.world.units.active, df.global.world.buildings
    expect.eq(0, #units)
    expect.eq(0, #active_units)
    expect.eq(0, #buildings.all)
    expect.eq(0, #buildings.other.ZONE_BEDROOM)

    local zones, objects = {}, {}
    for y, row in ipairs(rows) do
        for x = 1, #row do
            local letter = row:sub(x, x):upper()
            if letter:match('%a') then
                local zone = zones[letter]
                if not zone then
                    zone = df.building_civzonest:new()
                    zone.type = letter == 'D' and df.civzone_type.DiningHall or df.civzone_type.Bedroom
                    zone.assigned_unit_id = UNIT_IDS[letter] or -1
                    zone.location_id = -1
                    zone.spec_sub_flag.active = true
                    zone.x1, zone.x2, zone.y1, zone.z = x, x, y, 0
                    zones[letter] = zone
                    table.insert(objects, zone)
                end
                zone.x1, zone.x2, zone.y2 = math.min(zone.x1, x), math.max(zone.x2, x), y
            end
        end
    end
    if change_zones then change_zones(zones) end
    local function get_walkable_group(pos)
        local char = pos.x > 0 and (rows[pos.y] or ''):sub(pos.x, pos.x) or ''
        return char:match('[%u.]') and 1 or 0
    end

    return dfhack.with_finalize(function()
        units:resize(0)
        active_units:resize(0)
        buildings.all:resize(0)
        buildings.other.ZONE_BEDROOM:resize(0)
        for _, obj in ipairs(objects) do obj:delete() end
    end, function()
        for id = 1, 5 do
            local unit = df.unit:new()
            table.insert(objects, unit)
            unit.id = id
            unit.flags2.killed = id == UNIT_IDS.K
            unit.relationship_ids.Spouse = ({[UNIT_IDS.A]=UNIT_IDS.S, [UNIT_IDS.S]=UNIT_IDS.A})[id] or -1
            units:insert('#', unit)
            if id ~= UNIT_IDS.L then active_units:insert('#', unit) end
        end
        for letter, zone in pairs(zones) do
            if letter ~= 'D' then buildings.other.ZONE_BEDROOM:insert('#', zone) end
            if letter ~= unlisted then buildings.all:insert('#', zone) end
        end
        mock.patch({
            {dfhack.maps, 'getWalkableGroup', get_walkable_group},
            {dfhack.buildings, 'findAtTile', function() return door end},
        }, assign_dining_rooms)
        return zones.D.assigned_unit_id
    end)
end

function test.adjoining()
    expect.eq(1, get_assigned_id{'AADD', 'AADD'})
    expect.eq(1, get_assigned_id{'AA#DD', 'AA.DD', 'AA#DD'})
    expect.eq(1, get_assigned_id{'DD#AA', 'DD.AA', 'DD#AA'})
    expect.eq(1, get_assigned_id{'AAA', '#.#', 'DDD'})
    expect.eq(1, get_assigned_id{'DDD', '#.#', 'AAA'})
end

function test.not_adjoining()
    expect.eq(-1, get_assigned_id{'AA#DD'})
    expect.eq(-1, get_assigned_id{'AadDD'})
    expect.eq(-1, get_assigned_id{'##.##', 'AA.DD', '##.##'})
    expect.eq(-1, get_assigned_id{'AA..DD'})
    expect.eq(-1, get_assigned_id{'A#', '#D'})
end

function test.double_door()
    local rows = {'AA.DD', 'AA.DD'}
    expect.eq(-1, get_assigned_id(rows))
    local door = df.building_doorst:new()
    dfhack.with_finalize(function() door:delete() end, function()
        expect.eq(1, get_assigned_id(rows, nil, door))
    end)
end

function test.other_bedroom()
    expect.eq(-1, get_assigned_id{'AADDUU'})
    expect.eq(1, get_assigned_id{'AADD#UU'})
    expect.eq(-1, get_assigned_id{'AADDBB'})
    expect.ne(-1, get_assigned_id{'AADDSS'})
    expect.eq(-1, get_assigned_id({'AADDUU'}, nil, nil, function(zones) zones.U.type = df.civzone_type.Dormitory end))
end

function test.dead_or_away_owner()
    expect.eq(-1, get_assigned_id{'KKDD'})
    expect.eq(-1, get_assigned_id{'LLDD'})
end

function test.zones_to_leave_alone()
    local function get_id_after(change_zones) return get_assigned_id({'AADD'}, nil, nil, change_zones) end
    expect.eq(-1, get_id_after(function(zones) zones.D.type = df.civzone_type.Office end))
    expect.eq(2, get_id_after(function(zones) zones.D.assigned_unit_id = UNIT_IDS.B end))
    expect.eq(-1, get_id_after(function(zones) zones.D.z = 1 end))
    expect.eq(-1, get_id_after(function(zones) zones.D.location_id = 1 end))
    expect.eq(-1, get_id_after(function(zones) zones.D.spec_sub_flag.active = false end))
    expect.eq(-1, get_id_after(function(zones) zones.A.location_id = 1 end))
end

function test.zone_missing_from_buildings_all()
    -- stands in for a deleted zone: a really deleted one would crash the tests instead of failing this one
    expect.eq(-1, get_assigned_id({'AADD'}, 'A'))
end
