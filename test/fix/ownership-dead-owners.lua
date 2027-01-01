config.target = 'fix/ownership'
config.mode = 'title' -- no units or buildings are loaded, so the test can add its own

local ZONE_LISTS = {
    Bedroom='ZONE_BEDROOM',
    Office='ZONE_OFFICE',
    DiningHall='ZONE_DINING_HALL',
    Tomb='ZONE_TOMB',
}

function test.frees_rooms_of_dead_owners()
    local all_units, buildings = df.global.world.units.all, df.global.world.buildings
    expect.eq(0, #all_units)
    expect.eq(0, #buildings.all)
    local active_units, all_figures = df.global.world.units.active, df.global.world.history.figures
    expect.eq(0, #active_units)
    expect.eq(0, #all_figures)

    local units, zones, figures = {}, {}, {}
    local function add_unit(killed, spouse_id)
        local unit = df.unit:new()
        unit.id = #units + 1
        unit.flags2.killed = killed
        unit.relationship_ids.Spouse = spouse_id
        table.insert(units, unit)
        return unit
    end
    local function add_figure(unit_id, died_year)
        local hf = df.historical_figure:new()
        hf.id = #figures + 1
        hf.unit_id = unit_id
        hf.died_year = died_year
        table.insert(figures, hf)
        return hf.id
    end
    local function add_zone(zone_type, owner_id)
        local zone = df.building_civzonest:new()
        zone.id = #zones + 1
        zone.type = df.civzone_type[zone_type]
        zone.assigned_unit_id = owner_id
        table.insert(zones, zone)
        return zone
    end

    local widowed = add_unit(false, 2)
    local dead_spouse = add_unit(true, 1)
    local dead = add_unit(true, 4)
    local dead_too = add_unit(true, 3)

    local own_room = add_zone('Bedroom', widowed.id)
    local shared_room = add_zone('Bedroom', dead_spouse.id)
    widowed.owned_buildings:insert('#', shared_room)
    local unshared_office = add_zone('Office', dead_spouse.id)
    local bedroom = add_zone('Bedroom', dead.id)
    dead.owned_buildings:insert('#', bedroom)
    dead_too.owned_buildings:insert('#', bedroom)
    local dining_hall = add_zone('DiningHall', dead.id)
    local tomb = add_zone('Tomb', dead.id)
    local married_to_other = add_unit(false, widowed.id)
    married_to_other.owned_buildings:insert('#', dining_hall)

    -- units that are away from the fort are not in the active list and are not marked as killed
    local died_away = add_unit(false, -1)
    died_away.hist_figure_id = add_figure(died_away.id, 50)
    local not_spouse = add_unit(false, -1)
    local widowed_at_home = add_unit(false, died_away.id)
    local away = add_unit(false, -1)
    away.hist_figure_id = add_figure(away.id, -1)
    local undead = add_unit(false, -1)
    undead.hist_figure_id = add_figure(undead.id, 50)
    local NOT_LOADED_DEAD, NOT_LOADED_ALIVE = 101, 102
    add_figure(NOT_LOADED_DEAD, 50)
    add_figure(NOT_LOADED_ALIVE, -1)

    local room_of_died_away = add_zone('Bedroom', died_away.id)
    widowed_at_home.owned_buildings:insert('#', room_of_died_away)
    -- out of date entries before and after the linked spouse, who must still get the room
    not_spouse.owned_buildings:insert('#', room_of_died_away)
    away.owned_buildings:insert('#', room_of_died_away)
    local office_of_died_away = add_zone('Office', died_away.id)
    away.owned_buildings:insert('#', office_of_died_away) -- a spouse who is also away has no link
    local room_of_away = add_zone('Bedroom', away.id)
    local room_of_undead = add_zone('Bedroom', undead.id)
    local room_of_not_loaded_dead = add_zone('Bedroom', NOT_LOADED_DEAD)
    local tomb_of_not_loaded_dead = add_zone('Tomb', NOT_LOADED_DEAD)
    local room_of_not_loaded_alive = add_zone('Bedroom', NOT_LOADED_ALIVE)

    dfhack.with_finalize(function()
        all_units:resize(0)
        active_units:resize(0)
        all_figures:resize(0)
        buildings.all:resize(0)
        for _, list in pairs(ZONE_LISTS) do buildings.other[list]:resize(0) end
        for _, unit in ipairs(units) do unit:delete() end
        for _, zone in ipairs(zones) do zone:delete() end
        for _, hf in ipairs(figures) do hf:delete() end
    end, function()
        for _, unit in ipairs(units) do all_units:insert('#', unit) end
        for _, hf in ipairs(figures) do all_figures:insert('#', hf) end
        active_units:insert('#', undead)
        for _, zone in ipairs(zones) do
            buildings.all:insert('#', zone)
            buildings.other[ZONE_LISTS[df.civzone_type[zone.type]]]:insert('#', zone)
        end

        dfhack.run_script('fix/ownership')

        expect.eq(widowed.id, own_room.assigned_unit_id)
        expect.eq(widowed.id, shared_room.assigned_unit_id)
        expect.eq(2, #widowed.owned_buildings)
        expect.eq(-1, unshared_office.assigned_unit_id)
        expect.eq(-1, bedroom.assigned_unit_id)
        expect.eq(0, #dead_too.owned_buildings)
        expect.eq(-1, dining_hall.assigned_unit_id)
        expect.eq(dead.id, tomb.assigned_unit_id)
        expect.eq(1, #dead.owned_buildings)

        expect.eq(widowed_at_home.id, room_of_died_away.assigned_unit_id)
        expect.eq(1, #widowed_at_home.owned_buildings)
        expect.eq(away.id, office_of_died_away.assigned_unit_id)
        expect.eq(away.id, room_of_away.assigned_unit_id)
        expect.eq(undead.id, room_of_undead.assigned_unit_id)
        expect.eq(-1, room_of_not_loaded_dead.assigned_unit_id)
        expect.eq(NOT_LOADED_DEAD, tomb_of_not_loaded_dead.assigned_unit_id)
        expect.eq(NOT_LOADED_ALIVE, room_of_not_loaded_alive.assigned_unit_id)
    end)
end
