config = {
    target = 'gui/unit-syndromes',
    mode = 'fortress',
}

local function get_syndrome_types()
    local types = {}
    for _, syndrome in ipairs(df.global.world.raws.mat_table.syndromes.all) do
        if #syndrome.ce > 0 then table.insert(types, syndrome.id) end
        if #types == 2 then return types end
    end
end

function test.selected_unit_active_and_past_syndromes()
    local active_type, past_type = table.unpack(get_syndrome_types())
    local unit = df.unit:new()
    unit.syndromes.active:insert('#', {new=true, type=active_type})
    unit.syndromes.reinfection_type:insert('#', active_type)
    unit.syndromes.reinfection_count:insert('#', 1)
    unit.syndromes.reinfection_type:insert('#', past_type)
    unit.syndromes.reinfection_count:insert('#', 3)

    local selected_unit = unit
    local view
    dfhack.with_finalize(function()
        if view then view:dismiss() end
        unit.syndromes.active[0]:delete()
        unit:delete()
    end, function()
        mock.patch({
            {dfhack.gui, 'getSelectedUnit', function() return selected_unit end},
            {df.unit, 'find', function() return selected_unit end},
        }, function()
            local _, env = dfhack.run_script('gui/unit-syndromes')
            view = env.view
            local subviews = view.subviews
            local window = subviews.unit_syndromes_window

            local choices = subviews.unit_syndromes:getChoices()
            expect.eq(2, #choices)
            expect.eq(active_type, choices[1].syndrome_type)
            expect.nil_(choices[1].text:find('past', 1, true))
            expect.str_find('exposed 1 time', choices[1].text)
            expect.eq(past_type, choices[2].syndrome_type)
            expect.str_find('past, exposed 3 time', choices[2].text)

            -- running the tool again from a deeper page starts over with the selected unit
            window:showSyndromeEffects(1, choices[1])
            dfhack.run_script('gui/unit-syndromes')
            expect.eq(3, subviews.pages:getSelected())
            window:previous_page()
            expect.eq(1, subviews.pages:getSelected())

            window:showUnits(1, {text='', get_choices=function() return {unit} end})
            expect.str_find('1 syndrome%(s%), 1 past', subviews.units:getChoices()[1].text)
            window:previous_page()

            -- without a selected unit, the open page stays
            selected_unit = nil
            dfhack.run_script('gui/unit-syndromes')
            expect.eq(1, subviews.pages:getSelected())

            -- a unit that left the game while the list was open
            window:showUnitSyndromes(1, {unit_id=unit.id})
            expect.eq(1, subviews.pages:getSelected())
        end)
    end)
end
