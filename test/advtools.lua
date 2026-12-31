config.target = 'advtools'

local gui = require('gui')
local party = reqscript('internal/advtools/party')

function test.party_button_position()
    -- interface width -> left edge of the centered companions menu, as seen in game
    for width, menu_left in pairs{[115]=12, [150]=29, [215]=62} do
        local widget = party.AdvPartyOverlay{frame={l=0, h=1}}
        widget:updateLayout(gui.ViewRect{rect=gui.mkdims_wh(0, 0, width, 50)})
        expect.eq(menu_left + 2, widget.subviews[1].frame_body.x1, 'interface width ' .. width)
    end
end

function test.party_button_needs_living_extra_member()
    local extra_members = df.global.adventure.interactions.party_extra_members
    local button = party.AdvPartyOverlay{}.subviews[1]
    local unit = {flags2={killed=false}}
    local old_ids = {}
    for _, id in ipairs(extra_members) do table.insert(old_ids, id) end
    dfhack.with_finalize(function() extra_members:assign(old_ids) end, function()
        extra_members:resize(0)
        expect.false_(button.visible(), 'no extra members')
        extra_members:insert('#', 1)
        mock.patch({
            {df.historical_figure, 'find', function() return {nemesis_id=1, unit_id=1} end},
            {df.nemesis_record, 'find', function() return {} end},
            {df.unit, 'find', function() return unit end},
            {dfhack.units, 'getReadableName', function() return 'Urist' end},
        }, function()
            expect.true_(button.visible(), 'alive')
            unit.flags2.killed = true
            expect.false_(button.visible(), 'dead')
            unit = nil
            expect.false_(button.visible(), 'unit not loaded')
        end)
    end)
end

function test.picked_member_joins_open_companions_menu()
    local nemesis = {flags={}, figure={id=7, unit_id=1, nemesis_id=1, name={has_name=true}}}
    local unit = {flags2={killed=false}}
    local menu = {companion={false, unit}}
    local mock_df = {
        global={
            adventure={interactions={party_core_members={insert=mock.func()}, party_extra_members={7, erase=mock.func()}}},
            game={main_interface={adventure={companions=menu}}},
        },
        historical_figure={find=function() return nemesis.figure end},
        nemesis_record={find=function() return nemesis end},
        unit={find=function() return unit end},
    }
    mock.patch({
        {party, 'df', mock_df},
        {dfhack.units, 'getReadableName', function() return 'Urist' end},
        {reqscript('makeown'), 'name_unit', function() end},
        {require('gui.dialogs'), 'showListPrompt', function(_, _, _, choices, on_select) on_select(1, choices[1]) end},
    }, function()
        for _, open in ipairs{false, true} do
            menu.open, menu.companion_party_nem = open, {}
            party.run()
            expect.eq(open and nemesis or nil, menu.companion_party_nem[2], 'menu open: ' .. tostring(open))
        end
    end)
end
