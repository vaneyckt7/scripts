config.mode = 'fortress'
config.target = 'gui/autobutcher'

local gui = require('gui')
local plugin = require('plugins.autobutcher')

local function press(key)
    gui.simulateInput(dfhack.gui.getCurViewscreen(true), key)
end

-- types text into a prompt of the "ONLY NEW RACES" row and returns the targets sent to the plugin, or nil if none were sent
local function enter_target(prompt_key, text)
    local set_targets = mock.func()
    local _, env = dfhack.run_script('gui/autobutcher') -- before the patch: in a test, the script reloads the plugin module
    env.view.subviews.list:setSelected(2)
    mock.patch(plugin, 'autobutcher_setDefaultTargetNew', set_targets, function()
        press(prompt_key)
        for c in text:gmatch('.') do press(('STRING_A%03d'):format(c:byte())) end
        press('SELECT')
    end)
    while dfhack.gui.getCurFocus(true)[1]:startswith('dfhack/') do press('LEAVESCREEN') end
    return set_targets.call_args[1]
end

function test.large_target_is_capped()
    local max = 0x7fffffff
    expect.table_eq({max, max, max, max}, enter_target('CUSTOM_SHIFT_R', '4294967296'))
    expect.eq(max, enter_target('CUSTOM_F', '4294967296')[1])
end

function test.only_whole_decimal_targets_are_accepted()
    for _, prompt_key in ipairs{'CUSTOM_F', 'CUSTOM_SHIFT_R'} do
        expect.nil_(enter_target(prompt_key, '3.5'))
    end
    expect.nil_(enter_target('CUSTOM_SHIFT_R', '0x10000000000000000'))
    expect.table_eq({5, 5, 5, 5}, enter_target('CUSTOM_SHIFT_R', '5'))
end
