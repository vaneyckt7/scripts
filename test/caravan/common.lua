config.target = 'caravan'

local common = reqscript('internal/caravan/common')
local mock = require('test_util.mock')
local dialogs = require('gui.dialogs')

local function find_details_button(banned_items, risky_items)
    local widget_list = common.get_info_widgets(
        {banned_items=banned_items, risky_items=risky_items, animal_ethics=false, wood_ethics=false},
        {}, false, {name='test'})
    for _, panel in ipairs(widget_list) do
        for _, widget in ipairs(panel.subviews) do
            if widget.key == 'CUSTOM_SHIFT_M' then return widget end
        end
    end
end

function test.mandate_details_lists_all_items()
    local banned_items = {
        [df.item_type.PANTS]={[0]=true, [1]=true, [2]=true},
        [df.item_type.CROWN]={[-1]=true},
        [df.item_type.TOY]={[3]=true},
    }
    local itemdefs = {[0]={name='skirt', adjective=''}, {name='skirt', adjective='long'}, {name='skirt', adjective=''},
        -- reading a field that a DF structure does not have is an error
        setmetatable({name='toy boat'}, {__index=function() error('not found') end})}
    mock.patch({
        {dfhack.items, 'getSubtypeDef', function(_, subtype) return itemdefs[subtype] end},
        {dialogs, 'showMessage', mock.func()},
    }, function()
        local button = find_details_button(banned_items, {})
        expect.true_(button.visible)
        button.on_activate()
        expect.eq(table.concat({
            'Banned by export mandates:',
            '  crown',
            '  long skirt',
            '  skirt',
            '  toy boat',
            '',
            'Additional items at risk of mandates:',
            '  None',
        }, '\n'), dialogs.showMessage.call_args[1][2])
    end)
end

function test.mandate_details_hidden_when_no_items()
    expect.false_(find_details_button({}, {}).visible)
end
