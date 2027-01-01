config.target = 'quickfort'
-- do_run prints an error if buildingplan is off, and a printed error fails the test
config.wrapper = function(fn) mock.patch(require('plugins.buildingplan'), 'isEnabled', function() return true end, fn) end

local quickfort_build = reqscript('internal/quickfort/build')
local quickfort_command = reqscript('internal/quickfort/command')
local quickfort_map = reqscript('internal/quickfort/map')

local function count_walls_on_ramp(flags, building)
    local ctx = quickfort_command.init_ctx{command='run', blueprint_name='test', cursor=xyz2pos(1, 1, 1), dry_run=true}
    ctx.bounds = quickfort_map.MapBoundsChecker{dims={x=3, y=3, z=3}}
    mock.patch({
        {dfhack.maps, 'getTileFlags', function() return flags, {building=building} end},
        {dfhack.maps, 'getTileType', mock.func(flags and df.tiletype.StoneRamp)},
    }, function()
        quickfort_build.do_run(1, {[1]={[1]={cell='A1', text='Cw'}}}, ctx)
    end)
    return ctx.stats.build_designated.value
end

function test.construct_only_on_usable_ramps()
    expect.eq(1, count_walls_on_ramp({hidden=false, flow_size=0}, 0), 'usable')
    expect.eq(0, count_walls_on_ramp({hidden=true, flow_size=0}, 0), 'hidden')
    expect.eq(0, count_walls_on_ramp({hidden=false, flow_size=7}, 0), 'deep water')
    expect.eq(0, count_walls_on_ramp({hidden=false, flow_size=0}, 1), 'has a building')
    expect.eq(0, count_walls_on_ramp(nil, 0), 'missing map block')
end
