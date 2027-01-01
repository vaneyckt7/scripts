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

-- the fort must learn the reaction that makes the instrument and the ones that make its pieces
function test.single_adds_instrument_reactions_once()
    local instrument
    for _, candidate in ipairs(itemdefs.instruments) do
        if #candidate.pieces > 0 then instrument = candidate break end
    end
    local civ = df.historical_entity.find(df.global.plotinfo.civ_id).resources
    local fort = df.historical_entity.find(df.global.plotinfo.group_id).resources
    local lists = {civ.instrument_type, civ.reaction_idx, fort.reaction_idx}
    local saved = {}
    for i, list in ipairs(lists) do saved[i] = utils.clone(list) end
    local saved_name = instrument.name
    dfhack.with_finalize(function()
        instrument.name = saved_name
        for i, list in ipairs(lists) do list:assign(saved[i]) end
    end, function()
        for _, list in ipairs(lists) do list:resize(0) end
        -- a name that no other instrument has, with an accent (138 is an e with a grave accent)
        instrument.name = 't\138st name'
        expect.str_find('Added recipe ' .. instrument.id, (dfhack.run_command_silent('add-recipe', 'single', 'INSTRUMENT:test name')))
        expect.str_find('already known', (dfhack.run_command_silent('add-recipe', 'single', 'INSTRUMENT:' .. instrument.id)))
        for _, known in ipairs{civ.reaction_idx, fort.reaction_idx} do
            expect.eq(#instrument.pieces + 1, #known)
            for _, id in ipairs(known) do
                expect.str_find(instrument.id, df.reaction.find(id).code)
            end
        end
        -- like another fort of the same civ: the civ knows the instrument, the fort does not know the reactions
        fort.reaction_idx:resize(0)
        expect.str_find('Added recipe', (dfhack.run_command_silent('add-recipe', 'single', 'INSTRUMENT:' .. instrument.id)))
    end)
end

function test.refuses_outside_fortress_mode()
    mock.patch(dfhack.world, 'isFortressMode', mock.func(false), function()
        expect.error_match('only works in fortress mode', function() dfhack.run_script('add-recipe', 'native') end)
    end)
end
