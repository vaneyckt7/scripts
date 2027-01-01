config.mode = 'fortress'
config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')

function test.need_beds()
    local notification = notifications.NOTIFICATIONS_BY_NAME.need_beds
    local bed_vec = df.global.world.buildings.other.BED
    local num_beds = #bed_vec
    local objs = {}
    local NEW_BED_ID, SQUAD_ID, HOSPITAL_ID = 2000000001, 2000000001, 1

    local function new_zone(zone_type, owner_id)
        local zone = df.building_civzonest:new()
        table.insert(objs, zone)
        zone.id = #objs
        zone.type = zone_type
        zone.assigned_unit_id = owner_id or -1
        zone.location_id = -1
        zone.spec_sub_flag.active = true
        return zone
    end
    local function add_bed(...)
        local bed, item = df.building_bedst:new(), df.item_bedst:new()
        table.insert(objs, bed)
        table.insert(objs, item)
        bed.id = NEW_BED_ID
        bed.x1 = 1
        bed.contained_items:insert('#', {new=true, item=item})
        bed.construction_stage = bed:getMaxBuildStage()
        for _, zone in ipairs{...} do bed.relations:insert('#', zone) end
        bed_vec:insert('#', bed)
        return bed
    end

    -- 1 and 2 are a couple with child 11; 3 and 4 are a couple, 12 and 13 are children of 4; 5 and 6 have positions 0 and 1
    -- in a squad; 9 is a baby; 10 is a vampire who lives somewhere else
    local units = {}
    local mothers = {[11]=2, [12]=4, [13]=4}
    for id, spouse_id in ipairs{2, 1, 4, 3, -1, -1, -1, -1, -1, -1, -1, -1, -1} do
        local in_squad = id == 5 or id == 6
        units[id] = {id=id, race=0, caste=0, pos={x=id == 10 and 2 or 1},
            relationship_ids={Spouse=spouse_id, Mother=mothers[id] or -1, Father=-1},
            military={squad_id=in_squad and SQUAD_ID or -1, squad_position=in_squad and id - 5 or -1},
            uwss_add_caste_flag={NO_SLEEP=id == 10}, uwss_remove_caste_flag={}}
    end

    local hospital = df.abstract_building_hospitalst:new()
    local tavern = df.abstract_building_inn_tavernst:new()
    table.insert(objs, hospital)
    table.insert(objs, tavern)
    hospital.id, tavern.id = HOSPITAL_ID, HOSPITAL_ID + 1

    local squad_vec = df.global.world.squads.all
    local num_squads = #squad_vec
    local squad, routine = df.squad:new(), df.squad_routine_schedulest:new()
    table.insert(objs, squad)
    squad.id = SQUAD_ID
    squad.cur_routine_idx = 0
    squad.schedule.routine:insert('#', routine)
    squad_vec:insert('#', squad)
    local function set_sleep_mode(mode)
        for _, month in ipairs(routine.month) do month.sleep_mode = df.squad_sleep_option_type[mode] end
    end
    set_sleep_mode('AnywhereAtWill')

    dfhack.with_finalize(function()
        bed_vec:resize(num_beds)
        squad_vec:resize(num_squads)
        for _, obj in ipairs(objs) do obj:delete() end
    end, function()
        mock.patch({
            {dfhack.units, 'getCitizens', mock.func(units)},
            {dfhack.units, 'isBaby', function(unit) return unit.id == 9 end},
            {dfhack.units, 'isChild', function(unit) return mothers[unit.id] end},
            {dfhack.units, 'casteFlagSet', mock.func(false)},
            {dfhack.units, 'getPosition', function(unit) return unit.id, 0, 0 end},
            {dfhack.maps, 'getWalkableGroup', function(pos) return pos.x end},
            {dfhack.gui, 'revealInDwarfmodeMap', mock.func()},
            {dfhack.world, 'getCurrentSite', mock.func({buildings={hospital, tavern}})},
            -- leaves out the beds that the fort already has
            {dfhack.buildings, 'markedForRemoval', function(bed) return bed.id ~= NEW_BED_ID end},
        }, function()
            expect.eq('7 more beds needed', notification.dwarf_fn())

            add_bed().construction_stage = 0
            add_bed().id = 0 -- marked for removal
            add_bed().contained_items[0].item.flags.forbid = true
            add_bed().x1 = 2 -- only the vampire can reach it
            add_bed().x1 = 3 -- out of reach
            local dormitory = new_zone(df.civzone_type.Dormitory)
            add_bed(dormitory, new_zone(df.civzone_type.Dungeon))
            add_bed(new_zone(df.civzone_type.Tomb, 7))
            for _, owner in ipairs{7, -1} do
                add_bed(new_zone(df.civzone_type.Bedroom, owner), new_zone(df.civzone_type.Tomb))
            end
            local paused = new_zone(df.civzone_type.DiningHall)
            paused.spec_sub_flag.active = false
            add_bed(new_zone(df.civzone_type.Bedroom), paused)
            for _, type_name in ipairs{'Bedroom', 'MeetingHall'} do
                local zone = new_zone(df.civzone_type[type_name])
                zone.location_id = HOSPITAL_ID
                add_bed(zone)
            end
            local barracks = new_zone(df.civzone_type.Barracks)
            add_bed(barracks, dormitory)
            expect.eq('7 more beds needed', notification.dwarf_fn(), 'none of these beds is usable')

            local squad_bed = add_bed(barracks, new_zone(df.civzone_type.Bedroom, 7))
            squad_bed.relations:insert('#', new_zone(df.civzone_type.Tomb, 7)) -- does not matter to the soldier
            squad_bed.specific_squad, squad_bed.specific_position = SQUAD_ID, 2
            expect.eq('7 more beds needed', notification.dwarf_fn(), 'barracks bed for an empty position')
            squad_bed.specific_position = 1
            expect.eq('6 more beds needed', notification.dwarf_fn(), 'barracks bed for 6')

            add_bed(new_zone(df.civzone_type.Office, 1), new_zone(df.civzone_type.Bedroom))
            expect.eq('5 more beds needed', notification.dwarf_fn(), 'office of a couple with one child')
            add_bed(new_zone(df.civzone_type.Bedroom), new_zone(df.civzone_type.Office, 3))
            expect.eq('4 more beds needed', notification.dwarf_fn(), 'office of a couple with two children')

            local state
            for _, id in ipairs{5, 7, 8, 13, 5} do
                state = notification.on_click(state, false)
                expect.eq(id, state)
            end
            expect.eq(13, notification.on_click(state, true))

            local bedroom = new_zone(df.civzone_type.Bedroom)
            bedroom.location_id = HOSPITAL_ID + 1
            add_bed(bedroom)
            add_bed(bedroom)
            expect.eq('3 more beds needed', notification.dwarf_fn(), 'only one household per bedroom, also in a tavern')

            add_bed(dormitory)
            expect.eq('2 more beds needed', notification.dwarf_fn(), 'dormitory')
            add_bed()
            expect.eq('1 more bed needed', notification.dwarf_fn(), 'bed without a zone')
            local tavern_hall = new_zone(df.civzone_type.MeetingHall)
            tavern_hall.location_id = HOSPITAL_ID + 1
            add_bed(tavern_hall)
            expect.nil_(notification.dwarf_fn())
            units[3].relationship_ids.Spouse, units[4].relationship_ids.Spouse = -1, -1
            for mother, father in pairs{[3]=4, [4]=3} do
                for _, id in ipairs{12, 13} do
                    units[id].relationship_ids.Mother, units[id].relationship_ids.Father = mother, father
                end
                expect.nil_(notification.dwarf_fn(), 'one child sleeps in the office of 3, the other one shares the bed of 4')
                -- 13 has only one parent here, so 12 has to sleep with the other one
                for _, parent in ipairs{mother, father} do
                    units[13].relationship_ids.Mother, units[13].relationship_ids.Father = parent, -1
                    expect.nil_(notification.dwarf_fn(), '13 sleeps with ' .. parent)
                end
                units[13].relationship_ids.Mother = -1
                expect.ne(12, notification.on_click(13, false), '12 sleeps in the office of 3')
            end
            units[12].relationship_ids.Mother, units[12].relationship_ids.Father = 4, 3
            units[13].relationship_ids.Mother = 4

            add_bed()
            for _, mode in ipairs{'None', 'InBarracksAtNeed'} do
                set_sleep_mode(mode)
                expect.eq('1 more bed needed', notification.dwarf_fn(), '5 has to sleep in the barracks: ' .. mode)
            end
            squad.cur_routine_idx = 1
            expect.nil_(notification.dwarf_fn(), 'the squad has no such routine')
        end)
    end)
end
