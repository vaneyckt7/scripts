config.mode = 'fortress'
config.target = 'pref-adjust'

local function add_pref(prefs, pref_type, id)
    prefs:insert('#', {new=true, type=pref_type, poetic_form_id=id, item_subtype=3, mattype=-1, matindex=-1})
end

function test.stop_mandates()
    local unit = dfhack.units.getCitizens(true)[1]
    local prefs = unit.status.current_soul.preferences
    local num_prefs = #prefs
    -- hide the unit's own liked items so that they are not replaced
    local own_item_prefs = {}
    for _, pref in ipairs(prefs) do
        if pref.type == df.unitpref_type.LikeItem then
            pref.type = df.unitpref_type.NONE
            table.insert(own_item_prefs, pref)
        end
    end
    -- NONE (-1) is not a valid color, so the test fails if the color is not set
    add_pref(prefs, df.unitpref_type.LikeItem, df.item_type.NONE)
    add_pref(prefs, df.unitpref_type.LikeCreature, 5)
    local item_pref, creature_pref = prefs[num_prefs], prefs[num_prefs + 1]

    dfhack.with_finalize(function()
        while #prefs > num_prefs do
            prefs[#prefs - 1]:delete()
            prefs:erase(#prefs - 1)
        end
        for _, pref in ipairs(own_item_prefs) do
            pref.type = df.unitpref_type.LikeItem
        end
    end, function()
        -- the script only sees the unit under test, so that no real noble is changed
        local entity, position = {id=df.global.plotinfo.group_id}, {mandate_max=0}
        mock.patch({
            {dfhack.units, 'getCitizens', function(exclude_residents) return exclude_residents and {} or {unit} end},
            {dfhack.units, 'getNoblePositions', function() return {{entity=entity, position=position}} end},
        }, function()
            dfhack.run_script('pref-adjust', 'stop_mandates')
            expect.eq(df.unitpref_type.LikeItem, item_pref.type)

            position.mandate_max = 1
            entity.id = -1
            dfhack.run_script('pref-adjust', 'stop_mandates')
            expect.eq(df.unitpref_type.LikeItem, item_pref.type)

            entity.id = df.global.plotinfo.group_id
            dfhack.run_script('pref-adjust', 'stop_mandates')
            expect.eq(df.unitpref_type.LikeColor, item_pref.type)
            expect.true_(df.global.world.raws.descriptors.colors[item_pref.color_id])
            expect.eq(-1, item_pref.item_subtype)
            expect.eq(df.unitpref_type.LikeCreature, creature_pref.type)
            expect.eq(5, creature_pref.creature_id)

            -- monarchs and barons hold their position in the civilization
            item_pref.type = df.unitpref_type.LikeItem
            entity.id = df.global.plotinfo.civ_id
            dfhack.run_script('pref-adjust', 'stop_mandates')
            expect.eq(df.unitpref_type.LikeColor, item_pref.type)
        end)
    end)
end
