config.target = 'doors'

local doors = reqscript('doors')
local occ = df.tile_building_occ

local function with_building(bld_type, fn)
    dfhack.with_temp_object(bld_type:new(), function(bld)
        local occupancy = {building=occ.Dynamic}
        mock.patch({
            {dfhack.maps, 'getTileFlags', mock.func({}, occupancy)},
            {df.global.world, 'reindex_pathfinding', false},
        }, function() fn(bld, occupancy) end)
    end)
end

function test.door()
    with_building(df.building_doorst, function(bld, occupancy)
        bld.door_flags.closed = true
        expect.true_(doors.set_locked(bld, true))
        expect.true_(bld.door_flags.forbidden)
        expect.eq(occ.Impassable, occupancy.building)
        expect.true_(df.global.world.reindex_pathfinding)
        expect.true_(doors.set_locked(bld, false))
        expect.false_(bld.door_flags.forbidden)
        expect.eq(occ.Dynamic, occupancy.building)
    end)
end

function test.hatch_keeps_occupancy()
    with_building(df.building_hatchst, function(bld, occupancy)
        bld.door_flags.closed = true
        expect.true_(doors.set_locked(bld, true))
        expect.true_(bld.door_flags.forbidden)
        expect.eq(occ.Dynamic, occupancy.building)
    end)
end

function test.open_door_can_only_be_unlocked()
    with_building(df.building_doorst, function(bld)
        bld.door_flags.closed = false
        expect.false_(doors.set_locked(bld, true))
        expect.false_(bld.door_flags.forbidden)
        bld.door_flags.forbidden = true
        expect.true_(doors.set_locked(bld, false))
        expect.false_(bld.door_flags.forbidden)
    end)
end

function test.not_under_player_control()
    for _, flag in ipairs{'operated_by_mechanisms', 'taken_by_invaders', 'used_by_intruder'} do
        with_building(df.building_doorst, function(bld)
            bld.door_flags.closed = true
            bld.door_flags[flag] = true
            expect.false_(doors.set_locked(bld, true), flag)
            expect.false_(bld.door_flags.forbidden, flag)
        end)
    end
end

function test.bad_arguments()
    expect.error_match('Unknown command: foo', curry(dfhack.run_script, 'doors', 'foo'))
    expect.error_match('Expected one of', curry(dfhack.run_script, 'doors', 'lock', 'foo'))
end
