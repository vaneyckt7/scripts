config.mode = 'fortress'
config.target = 'ban-cooking'

local utils = require('utils')
local ban_cooking = reqscript('ban-cooking')

local kitchen = df.global.plotinfo.kitchen

-- runs each test without any exclusions, then puts the fort's own ones back
config.wrapper = function(test_fn)
    local saved = utils.clone(kitchen, true)
    dfhack.with_finalize(function() kitchen:assign(saved) end, function()
        for _, vector in pairs(kitchen) do vector:resize(0) end
        test_fn()
    end)
end

local function count_banned()
    local meat, other = 0, 0
    for _, item_type in ipairs(kitchen.item_types) do
        if item_type == df.item_type.MEAT then meat = meat + 1 else other = other + 1 end
    end
    return meat, other
end

function test.all_leaves_meat_alone()
    dfhack.run_script('ban-cooking', 'all')
    local meat, other = count_banned()
    expect.eq(0, meat)
    expect.lt(0, other)
end

function test.all_with_meat_bans_both()
    dfhack.run_script('ban-cooking', 'all', 'meat')
    local meat, other = count_banned()
    expect.lt(0, meat)
    expect.lt(0, other)
end

function test.meat_of_historical_figure()
    local unit = dfhack.units.getCitizens(true)[1]
    local meat = dfhack.items.createItem(unit, df.item_type.MEAT, -1, df.builtin_mats.HIST_FIG_1, unit.hist_figure_id)[1]
    local function find_ban()
        return dfhack.kitchen.findExclusion({Cook=true}, df.item_type.MEAT, -1, df.builtin_mats.HIST_FIG_1, unit.hist_figure_id)
    end

    dfhack.with_finalize(function() dfhack.items.remove(meat) end, function()
        dfhack.run_script('ban-cooking', 'meat')
        expect.le(0, find_ban())
    end)

    -- the ban can be lifted after the meat is gone
    dfhack.run_script('ban-cooking', '--unban', 'meat')
    expect.eq(-1, find_ban())
end

function test.kitchen_overlay_bans_and_allows_meat()
    local kitchen_overlay = ban_cooking.KitchenOverlay{}
    expect.true_(kitchen_overlay:onInput{CUSTOM_CTRL_B=true})
    local meat, other = count_banned()
    expect.lt(0, meat)
    expect.eq(0, other)

    expect.true_(kitchen_overlay:onInput{CUSTOM_CTRL_A=true})
    expect.eq(0, #kitchen.item_types)
end
