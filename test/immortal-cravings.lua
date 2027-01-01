config.target = 'immortal-cravings'

local ic = reqscript('immortal-cravings')

local function with_visitor(fn)
    dfhack.with_temp_object(df.unit:new(), function(unit)
        unit.flags2.visitor = true
        fn(unit)
    end)
end

function test.only_invited_visitors_who_stay()
    with_visitor(function(unit)
        expect.true_(ic.is_invited_visitor(unit))
        for flags, names in pairs{
            flags1={'inactive', 'active_invader', 'marauder', 'forest'},
            flags2={'visitor_uninvited', 'killed'},
        } do
            for _, name in ipairs(names) do
                unit[flags][name] = true
                expect.false_(ic.is_invited_visitor(unit), name)
                unit[flags][name] = false
            end
        end
        unit.flags2.visitor = false
        expect.false_(ic.is_invited_visitor(unit))
    end)
end

function test.unmet_craving()
    with_visitor(function(unit)
        expect.false_(ic.has_unmet_craving(unit), 'a unit without a soul has no cravings')
        dfhack.with_temp_object(df.unit_soul:new(), function(soul)
            unit.status.current_soul = soul
            soul.personality.needs:insert('#', {new=true, id=df.need_type.EatGoodMeal, focus_level=-9000})
            expect.false_(ic.has_unmet_craving(unit))
            soul.personality.needs[0].focus_level = -9001
            expect.true_(ic.has_unmet_craving(unit))
            unit.counters2.stomach_content = 1
            expect.false_(ic.has_unmet_craving(unit), 'full stomach')
            unit.status.current_soul = nil
        end)
    end)
end

function test.map_unload_resets_settings()
    mock.patch({{ic, 'enabled', true}, {ic, 'visitors', true}}, function()
        dfhack.onStateChange['immortal-cravings'](SC_MAP_UNLOADED)
        expect.false_(ic.enabled)
        expect.false_(ic.visitors)
    end)
end
