config.target = 'gui/gm-unit'

local editor_syndromes = reqscript('internal/gm-unit/editor_syndromes')

function test.toggle_syndromes()
    local all = df.global.world.raws.mat_table.syndromes.all
    local first_id = #all
    dfhack.with_finalize(function()
        while #all > first_id do
            local syndrome = all[first_id]
            all:erase(first_id)
            for _, effect in ipairs(syndrome.ce) do effect:delete() end
            syndrome:delete()
        end
    end, function()
        for i, name in ipairs{'test itch', ''} do
            all:insert('#', {new=true, id=first_id+i-1, syn_name=name})
            all[#all-1].ce:insert('#', {new=df.creature_interaction_effect_dizzinessst})
        end
        dfhack.with_temp_object(df.unit:new(), function(unit)
            local editor = editor_syndromes.Editor_Syndromes{target_unit=unit}
            local list = editor.subviews.syndromes
            local function toggle(name)
                list:setFilter(name)
                expect.eq(1, #list:getVisibleChoices())
                list:submit()
            end
            editor:onOpen()
            expect.eq('  ', list:getChoices()[1].text[1].text())

            toggle(('mystery dizziness %d'):format(first_id + 1))
            local active = unit.syndromes.active
            expect.eq(1, #active)
            expect.eq(first_id + 1, active[0].type)
            expect.eq(1000, active[0].symptoms[0].quantity)

            -- active syndromes are listed first, and the page opens at the top
            list:setFilter('')
            list.list:setSelected(2)
            editor:onOpen()
            expect.eq(1, (list:getSelected()))
            expect.eq(first_id + 1, list:getChoices()[1].syndrome.id)
            expect.eq('* ', list:getChoices()[1].text[1].text())

            toggle('test itch')
            expect.eq(2, #active)
            toggle(('mystery dizziness %d'):format(first_id + 1))
            expect.eq(1, #active)
            expect.eq(first_id, active[0].type)
            toggle('test itch')
            expect.eq(0, #active)
        end)
    end)
end
