config.mode = 'fortress'
config.target = 'item'

local itemtools = reqscript('item')

function test.condition_economic()
    local economic, non_economic = {}, {}
    itemtools.condition_economic(economic)
    itemtools.condition_economic(non_economic, { negate = true })
    local function check(expected, mat_type, mat_index, comment)
        dfhack.with_temp_object(df.item_boulderst:new(), function(boulder)
            boulder.mat_type, boulder.mat_index = mat_type, mat_index
            expect.eq(expected, not not economic[1](boulder), comment)
            expect.eq(not expected, non_economic[1](boulder), comment)
        end)
    end
    for id, expected in pairs{
        HEMATITE=true, -- ore
        MARBLE=true, -- used in reactions
        RAW_ADAMANTINE=true, -- gives metal thread
        OBSIDIAN=true, -- used for swords
        GRANITE=false,
        IRON=false, -- used in reactions, but not a stone
    } do
        local matinfo = dfhack.matinfo.find('INORGANIC:' .. id)
        check(expected, matinfo.type, matinfo.index, id)
    end
    check(false, 0, -1, 'any stone')
    check(false, -1, -1, 'no material')
end

function test.economic_options_split_stone()
    local function count(...)
        return tonumber(dfhack.run_command_silent('item', 'count', ...):match('%d+'))
    end
    expect.eq(count('--mat-category', 'stone'), count('--economic') + count('--non-economic'))
end

function test.condition_matcat_without_material()
    local stone, not_stone = {}, {}
    itemtools.condition_matcat(stone, 'stone')
    itemtools.condition_matcat(not_stone, 'stone', { negate = true })
    dfhack.with_temp_object(df.item_boulderst:new(), function(boulder)
        boulder.mat_type = -1
        expect.false_(stone[1](boulder))
        expect.true_(not_stone[1](boulder))
    end)
end

function test.condition_material()
    local granite, not_granite = {}, {}
    itemtools.condition_material(granite, 'granite')
    itemtools.condition_material(not_granite, 'granite', { negate = true })
    dfhack.with_temp_object(df.item_boulderst:new(), function(boulder)
        boulder.mat_type = -1
        expect.false_(granite[1](boulder))
        expect.true_(not_granite[1](boulder))
        local matinfo = dfhack.matinfo.find('INORGANIC:GRANITE')
        boulder.mat_type, boulder.mat_index = matinfo.type, matinfo.index
        expect.true_(granite[1](boulder))
        expect.false_(not_granite[1](boulder))
        boulder.mat_index = dfhack.matinfo.find('INORGANIC:IRON').index
        expect.false_(granite[1](boulder))
    end)
end
