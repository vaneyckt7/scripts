config.target = 'add-recipe'
config.mode = 'fortress'

local utils = require('utils')

local itemdefs = df.global.world.raws.itemdefs

-- the recipe must land in the given known list, once
local function check_single_adds_once(list, item_type, itemdefs, id)
    local known = df.historical_entity.find(df.global.plotinfo.civ_id).resources[list]
    local saved = utils.clone(known)
    dfhack.with_finalize(function() known:assign(saved) end, function()
        known:resize(0)
        local run = curry(dfhack.run_command_silent, 'add-recipe', 'single', item_type .. ':' .. id)
        expect.str_find('Added recipe', (run()))
        expect.str_find('already known', (run()))
        expect.eq(1, #known)
        expect.eq(id, itemdefs[known[0]].id)
    end)
end

function test.single_adds_recipe_once()
    check_single_adds_once('shoes_type', 'SHOES', itemdefs.shoes, 'ITEM_SHOES_BOOTS')
end

function test.single_adds_pick_to_diggers()
    check_single_adds_once('digger_type', 'WEAPON', itemdefs.weapons, 'ITEM_WEAPON_PICK')
end

function test.single_adds_training_weapon_to_training_weapons()
    check_single_adds_once('training_weapon_type', 'WEAPON', itemdefs.weapons, 'ITEM_WEAPON_AXE_TRAINING')
end

-- like a modded training pick; the fort's civ has picks as a digging tool in its raws
function test.single_adds_training_pick_to_diggers()
    local _, pick = utils.linear_index(itemdefs.weapons, 'ITEM_WEAPON_PICK', 'id')
    dfhack.with_finalize(function() pick.flags.TRAINING = false end, function()
        pick.flags.TRAINING = true
        check_single_adds_once('digger_type', 'WEAPON', itemdefs.weapons, 'ITEM_WEAPON_PICK')
    end)
end

-- like a mod that lists a pick as a weapon, not as a digging tool, in the civ's raws
function test.single_adds_pick_listed_as_weapon_to_weapons()
    local equipment = df.historical_entity.find(df.global.plotinfo.civ_id).entity_raw.equipment
    local saved_digger_id, saved_weapon_id = utils.clone(equipment.digger_id), utils.clone(equipment.weapon_id)
    local _, pick = utils.linear_index(itemdefs.weapons, 'ITEM_WEAPON_PICK', 'id')
    dfhack.with_finalize(function()
        equipment.digger_id:assign(saved_digger_id)
        equipment.weapon_id:assign(saved_weapon_id)
    end, function()
        equipment.digger_id:resize(0)
        equipment.weapon_id:insert('#', pick.subtype)
        check_single_adds_once('weapon_type', 'WEAPON', itemdefs.weapons, 'ITEM_WEAPON_PICK')
    end)
end

function test.refuses_outside_fortress_mode()
    mock.patch(dfhack.world, 'isFortressMode', mock.func(false), function()
        expect.error_match('only works in fortress mode', function() dfhack.run_script('add-recipe', 'native') end)
    end)
end
