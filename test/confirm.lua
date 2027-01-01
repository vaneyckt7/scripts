config.mode = 'title'
config.target = 'confirm'

local gui = require('gui')
local specs = reqscript('internal/confirm/specs')

function test.worldgen_unsaved_params()
    local params = {dim_x=257, dim_y=257, seed='a'}
    local scr = {
        worldgen_presets={[0]=params, params}, sel_param=0, params_need_save=0, last_loaded_tc=1, last_saved_tc=0,
        doing_params=1, doing_simple_params=0, raw_load=false,
        entering_value_str=false, value_str='88', editing_seed=false, enter_seed='b', member={1},
    }
    local ir = gui.get_interface_rect()
    local mouse = {}
    local function click(x, y)
        mouse = {x=x, y=y}
        return specs.REGISTRY['worldgen-unsaved-params'].predicate()
    end
    local function click_create() return click(ir.x2 - 60, ir.y2 - 3) end

    mock.patch({
        {dfhack.gui, 'getDFViewscreen', function() return scr end},
        {dfhack.screen, 'getMousePos', function() return mouse.x, mouse.y end},
    }, function()
        expect.false_(click_create(), 'nothing changed')

        scr.params_need_save = 1
        expect.true_(click_create(), 'changed parameter')
        expect.false_(click(ir.x2 - 54, ir.y2 - 3), 'the next button')
        expect.false_(click(nil, nil), 'mouse outside of the window')

        scr.params_need_save, scr.last_loaded_tc, scr.last_saved_tc = 0, 0, 2
        expect.false_(click(0, 0), 'first click after saving, on the size buttons')
        params.dim_x = 129
        expect.true_(click_create(), 'changed size, which DF does not flag')

        scr.doing_params = 0
        expect.false_(click_create(), 'world generation is running')
        scr.doing_simple_params = 1
        expect.true_(click_create(), 'basic options, opened after a change')
        scr.raw_load = true
        expect.false_(click_create(), 'world generation is loading')
        scr.doing_params, scr.doing_simple_params, scr.raw_load = 1, 0, false

        scr.last_loaded_tc, scr.last_saved_tc = 3, 0
        expect.false_(click_create(), 'reloaded')

        scr.entering_value_str = true
        expect.true_(click_create(), 'typed value without Enter')
        scr.value_str = ''
        expect.false_(click_create(), 'opened a value box without typing')
        scr.entering_value_str, scr.editing_seed = false, true
        expect.true_(click_create(), 'typed seed without Enter')
        scr.enter_seed = 'a'
        expect.false_(click_create(), 'opened the seed box without typing')
        scr.enter_seed = ''
        expect.true_(click_create(), 'erased seed without Enter')
        scr.doing_params, scr.doing_simple_params = 0, 1
        expect.true_(click_create(), 'erased seed, then basic options')
        scr.member = {}
        expect.false_(click_create(), 'basic options, detailed screen never opened')
    end)
end
