config.target = 'uniform-unstick'
config.mode = 'fortress'

local uniform_unstick = reqscript('uniform-unstick')
local utils = require('utils')

local equipment = df.global.plotinfo.equipment
local squads = df.global.world.squads.all
local assigned, unassigned = equipment.items_assigned.SHOES, equipment.items_unassigned.SHOES

-- runs fn with shoes that are marked as assigned, and a temporary squad with one position
local function with_assigned_shoes(fn)
    local item_id = unassigned[0]
    unassigned:erase(0)
    utils.insert_sorted(assigned, item_id)
    local squad, position = df.squad:new(), df.squad_position:new()
    squad.entity_id = df.global.plotinfo.group_id
    squad.positions:insert('#', position)
    squads:insert('#', squad)
    dfhack.with_finalize(function()
        squads:erase(#squads - 1)
        position:delete()
        squad:delete()
        utils.erase_sorted(assigned, item_id)
        utils.insert_sorted(unassigned, item_id)
    end, fn, item_id, squad)
end

local function is_in(vector, item_id)
    return utils.linear_index(vector, item_id) ~= nil
end

function test.unclaimed_item_is_only_moved_with_free()
    with_assigned_shoes(function(item_id)
        uniform_unstick.check_unclaimed_items(false)
        expect.true_(is_in(assigned, item_id))
        expect.false_(is_in(unassigned, item_id))

        uniform_unstick.check_unclaimed_items(true)
        expect.false_(is_in(assigned, item_id))
        expect.true_(is_in(unassigned, item_id))
    end)
end

function test.claimed_item_stays_assigned()
    with_assigned_shoes(function(item_id, squad)
        squad.positions[0].equipment.assigned_items:insert('#', item_id)
        uniform_unstick.check_unclaimed_items(true)
        expect.true_(is_in(assigned, item_id))
        expect.false_(is_in(unassigned, item_id))

        -- squads of other sites do not count
        squad.entity_id = -1
        uniform_unstick.check_unclaimed_items(true)
        expect.false_(is_in(assigned, item_id))
        expect.true_(is_in(unassigned, item_id))
    end)
end

function test.training_weapon_stays_assigned()
    with_assigned_shoes(function(item_id, squad)
        squad.ammo.train_weapon_free:insert('#', item_id)
        uniform_unstick.check_unclaimed_items(true)
        expect.true_(is_in(assigned, item_id))
        expect.false_(is_in(unassigned, item_id))
    end)
end

function test.exact_item_goes_back_to_its_slot()
    with_assigned_shoes(function(item_id, squad)
        local position, spec = squad.positions[0], df.squad_uniform_spec:new()
        position.equipment.uniform.shoes:insert('#', spec)
        spec.item = item_id

        position.occupant = 0
        uniform_unstick.check_unclaimed_items(true)
        expect.true_(is_in(assigned, item_id))
        expect.true_(is_in(position.equipment.assigned_items, item_id))
        expect.true_(is_in(spec.assigned, item_id))

        -- nobody is in the position
        position.occupant = -1
        position.equipment.assigned_items:resize(0)
        spec.assigned:resize(0)
        uniform_unstick.check_unclaimed_items(true)
        expect.true_(is_in(unassigned, item_id))
        expect.eq(0, #spec.assigned)
        -- position:delete() does not free the uniform
        position.equipment.uniform.shoes:erase(0)
        spec:delete()
    end)
end
