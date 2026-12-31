config = {
    target = 'gui/sitemap',
    mode = 'fortress',
}

local sitemap = reqscript('gui/sitemap')

local function has_group(choices, group_id)
    for _, choice in ipairs(choices) do
        if choice.data.group_id == group_id then return true end
    end
    return false
end

function test.group_choices_list_only_current_members()
    local unit = dfhack.units.getCitizens(true)[1]
    local links = df.historical_figure.find(unit.hist_figure_id).entity_links
    local unit_choices = {{data={unit_id=unit.id}}}

    local group_id
    for _, he in ipairs(df.global.world.entities.all) do
        if not has_group(sitemap.get_group_choices(unit_choices), he.id) then
            group_id = he.id
            break
        end
    end

    -- a unit without a historical figure only has its civ
    mock.patch(unit, 'civ_id', group_id, function()
        expect.true_(has_group(sitemap.get_group_choices(unit_choices), group_id))
    end)

    for link_type, expected in pairs{
        histfig_entity_link_memberst=true,
        histfig_entity_link_positionst=true,
        histfig_entity_link_former_memberst=false,
        histfig_entity_link_enemyst=false,
    } do
        links:insert('#', {new=df[link_type], entity_id=group_id})
        local link = links[#links-1]
        dfhack.with_finalize(function()
            links:erase(#links-1)
            link:delete()
        end, function()
            local choices = sitemap.get_group_choices(unit_choices)
            expect.eq(expected, has_group(choices, group_id), link_type)
            expect.eq(unit_choices[1], choices[1].data.unit_choices[1])
        end)
    end
end
