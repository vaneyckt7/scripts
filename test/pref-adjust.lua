config.mode = 'fortress'
config.target = 'pref-adjust'

-- runs the script on a temporary citizen that only likes iron
local function with_citizen(fn)
    dfhack.with_temp_object(df.unit_soul:new(), function(soul)
        local prefs = soul.preferences
        prefs:insert('#', {new=true, type=df.unitpref_type.LikeMaterial, mattype=0, matindex=0})
        mock.patch({
            {dfhack.units, 'getCitizens', mock.func({{status={current_soul=soul}}})},
            {dfhack.units, 'getReadableName', mock.func('test citizen')},
        }, curry(fn, prefs))
        for _, pref in ipairs(prefs) do pref:delete() end
        prefs:resize(0)
    end)
end

function test.all_sets_preferences()
    with_citizen(function(prefs)
        dfhack.run_script('pref-adjust', 'all')
        expect.lt(10, #prefs)
        for _, pref in ipairs(prefs) do expect.true_(pref.flags.visible) end
        expect.eq(df.item_type.WEAPON, prefs[2].item_type)
    end)
end

function test.error_keeps_preferences()
    local _, troll = require('utils').linear_index(df.global.world.raws.creatures.all, 'TROLL', 'creature_id')
    with_citizen(function(prefs)
        mock.patch(troll, 'creature_id', '', function()
            expect.error_match('HateCreature', curry(dfhack.run_script, 'pref-adjust', 'all'))
        end)
        expect.eq(1, #prefs)
    end)
end

function test.goth_without_demon_description()
    local function creature(id)
        return select(2, require('utils').linear_index(df.global.world.raws.creatures.all, id, 'creature_id'))
    end
    -- wagons have no prefstring, like some of the generated demons
    mock.patch({
        {creature('DEMON_1'), 'creature_id', ''},
        {creature('EQUIPMENT_WAGON'), 'creature_id', 'DEMON_1'},
    }, curry(with_citizen, function(prefs)
        dfhack.run_script('pref-adjust', 'goth_all')
        expect.lt(10, #prefs)
    end))
end
