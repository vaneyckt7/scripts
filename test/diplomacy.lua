config.mode = 'fortress'
config.target = 'diplomacy'

-- a site government has its own relations, and belongs to the civ in its PARENT link
local function get_civ_id(entity)
    if entity.type == df.historical_entity_type.Civilization then return entity.id end
    if entity.type ~= df.historical_entity_type.SiteGovernment then return end
    for _, link in ipairs(entity.entity_links) do
        if link.type == df.entity_entity_link_type.PARENT then return link.target end
    end
end

function test.others_changes_only_relations_between_other_civs()
    local player_civ_id = df.global.plotinfo.civ_id
    local states = {}
    for _, entity in ipairs(df.global.world.entities.all) do
        local civ_id = get_civ_id(entity)
        for _, state in ipairs(entity.relations.diplomacy.state) do
            local other = df.historical_entity.find(state.group_id)
            local other_civ_id = other and get_civ_id(other)
            table.insert(states, {
                state=state,
                relation=state.relation,
                expected=state.relation,
                others=civ_id and other_civ_id and civ_id ~= player_civ_id and other_civ_id ~= player_civ_id,
                same_civ=civ_id == other_civ_id,
            })
        end
    end

    local wrong, changed = 0, 0
    dfhack.with_finalize(
        function() for _, s in ipairs(states) do s.state.relation = s.relation end end,
        function()
            for name, relation in pairs{war=df.diplomacy_state_type.TotalWar, peace=df.diplomacy_state_type.Peace} do
                dfhack.run_command_silent('diplomacy', 'others', name)
                for _, s in ipairs(states) do
                    -- war must not start between site governments of the same civ
                    local changes = s.others and (name == 'peace' or not s.same_civ)
                    if changes then changed = changed + 1 end
                    s.expected = changes and relation or s.expected
                    if s.state.relation ~= s.expected then wrong = wrong + 1 end
                end
            end
        end)
    expect.lt(0, changed, 'needs a world with civs that know each other')
    expect.eq(0, wrong)
end
