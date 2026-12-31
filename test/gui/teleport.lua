config = {
    mode = 'fortress',
    target = 'gui/teleport',
}

-- runs fn(window, rider, mount, target) with two citizens linked as rider and mount, and a tile that is not the mount's
local function with_rider(fn)
    local citizens = dfhack.units.getCitizens(true)
    table.sort(citizens, function(a, b) return a.id < b.id end)
    -- the rider has the lower id, so it comes before its mount in the selection
    local rider, mount = citizens[1], citizens[2]
    local rider_pos, mount_pos = copyall(rider.pos), copyall(mount.pos)
    local target
    for _, unit in ipairs(citizens) do
        if not same_xyz(unit.pos, mount_pos) then target = copyall(unit.pos) break end
    end
    local riders = df.global.world.units.other.ANY_RIDER
    local _, env = dfhack.run_script_with_env(nil, 'gui/teleport')
    local view = env.view
    dfhack.with_finalize(function()
        view:dismiss()
        rider.flags1.rider = false
        rider.relationship_ids.RiderMount = -1
        mount.flags1.ridden = false
        for i = #riders - 1, 0, -1 do
            if riders[i] == rider then riders:erase(i) end
        end
        dfhack.units.teleport(rider, rider_pos)
        dfhack.units.teleport(mount, mount_pos)
    end, function()
        dfhack.units.teleport(rider, mount.pos)
        rider.flags1.rider = true
        rider.relationship_ids.RiderMount = mount.id
        mount.flags1.ridden = true
        riders:insert('#', rider)
        fn(view.subviews[1], rider, mount, target)
    end)
end

function test.rider_stays_mounted_when_mount_is_selected()
    with_rider(function(window, rider, mount, target)
        window:reset_selected_state()
        window:add_unit(rider)
        window:add_unit(mount)
        expect.eq(2, #window.selected_units.list)
        window:do_teleport(target)
        expect.table_eq(target, mount.pos)
        expect.table_eq(target, rider.pos)
        expect.true_(rider.flags1.rider)
        expect.eq(mount.id, rider.relationship_ids.RiderMount)
    end)
end

function test.wagon_rider_is_not_selected()
    with_rider(function(window, rider, mount)
        local raw_flags = df.creature_raw.find(mount.race).flags
        window:reset_selected_state()
        dfhack.with_finalize(function() raw_flags.EQUIPMENT_WAGON = false end, function()
            raw_flags.EQUIPMENT_WAGON = true
            window:add_unit(rider)
            window:add_unit(mount)
        end)
        expect.eq(1, #window.selected_units.list)
        expect.eq(mount.id, window.selected_units.list[1].id)
    end)
end
