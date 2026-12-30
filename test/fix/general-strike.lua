config.target = 'fix/general-strike'

local general_strike = reqscript('fix/general-strike')

local LOCAL_SITE, OTHER_SITE, CIV = 1, 2, 3

local function fix_foreign_squads(units, squads, hf)
    local mock_df = {
        squad={find=function(id) return squads[id] end},
        historical_figure={find=function() return hf end},
        histfig_entity_link_positionst=df.histfig_entity_link_positionst,
        global={plotinfo={group_id=LOCAL_SITE, civ_id=CIV}},
    }
    local getCitizens = mock.func(units)
    local removeFromSquad = mock.func(true)
    mock.patch({
            {general_strike, 'df', mock_df},
            {general_strike, 'print', mock.func()},
            {dfhack.units, 'getCitizens', getCitizens},
            {dfhack.military, 'removeFromSquad', removeFromSquad},
        }, function() general_strike.fix_foreign_squads(true) end)
    expect.table_eq({{true, true}}, getCitizens.call_args, 'residents must keep their squads')
    return removeFromSquad.call_args
end

function test.removes_citizens_only_from_squads_from_elsewhere()
    local squads = {[10]={entity_id=LOCAL_SITE}, [20]={entity_id=OTHER_SITE}, [40]={entity_id=CIV}}
    local units = {
        {id=100, military={squad_id=-1, squad_position=-1}},
        {id=101, military={squad_id=10, squad_position=1}},
        {id=102, military={squad_id=20, squad_position=1}},
        {id=103, military={squad_id=30, squad_position=1}}, -- this squad no longer exists
        {id=104, military={squad_id=40, squad_position=0}}, -- a general keeps the position
        {id=105, military={squad_id=40, squad_position=1}},
    }
    expect.table_eq({{102}, {105}}, fix_foreign_squads(units, squads))
end

function test.commander_link_of_the_squad_comes_first()
    local squads = {[20]={entity_id=OTHER_SITE, leader_assignment=0}}
    local units = {{id=100, hist_figure_id=5, military={squad_id=20, squad_position=0}}}
    dfhack.with_temp_object(df.historical_figure:new(), function(hf)
        for _,ids in ipairs{{LOCAL_SITE, 0}, {OTHER_SITE, 3}, {OTHER_SITE, 0}} do
            hf.entity_links:insert('#', {new=df.histfig_entity_link_positionst, entity_id=ids[1], assignment_id=ids[2]})
        end
        expect.table_eq({{100}}, fix_foreign_squads(units, squads, hf))
        expect.eq(3, #hf.entity_links)
        expect.eq(OTHER_SITE, hf.entity_links[0].entity_id)
        expect.eq(0, hf.entity_links[0].assignment_id)
        for _,link in ipairs(hf.entity_links) do link:delete() end
        hf.entity_links:resize(0)
    end)
end
