config.target = 'gui/quickfort'

local q = reqscript('gui/quickfort')
local command = reqscript('internal/quickfort/command')
local quickfort_map = reqscript('internal/quickfort/map')
local preview = reqscript('internal/quickfort/preview')

local gui = require('gui')
local guidm = require('gui.dwarfmode')
local widgets = require('gui.widgets')
local buildingplan = require('plugins.buildingplan')

local BOUNDS = {
    [5]={x1=3, x2=4, y1=6, y2=9},
    [7]={x1=1, x2=3, y1=8, y2=12},
}

function test.get_total_bounds()
    expect.nil_(preview.get_total_bounds({}))
    expect.table_eq({x1=1, x2=4, y1=6, y2=12, z1=5, z2=7}, preview.get_total_bounds(BOUNDS))
end

function test.bounds_include_tiles_off_the_map()
    for mode,text in pairs{dig='d(5x3)', burrow='a(5x3)', build='Cf(5x3)', place='a(5x3)', zone='m(5x3)'} do
        local ctx = command.init_ctx{command='run', blueprint_name='test', cursor=xyz2pos(8, 1, 0), dry_run=true, preview=true}
        ctx.bounds = quickfort_map.MapBoundsChecker{dims={x=3, y=3, z=1}}
        -- build mode prints a warning when buildingplan is not enabled
        mock.patch(buildingplan, 'isEnabled', function() return true end, function()
            command.do_command_raw(mode, 0, {[1]={[8]={cell='A1', text=text}}}, ctx)
        end)
        expect.table_eq({[0]={x1=8, x2=12, y1=1, y2=3}}, ctx.preview.bounds, mode)
        expect.eq(0, ctx.preview.total_tiles, mode)
        expect.eq(15, ctx.stats.out_of_bounds.value, mode)
    end
end

function test.get_dimensions()
    local window = q.Quickfort{}
    expect.eq('0x0x0', window:get_dimensions())
    window.total_bounds = preview.get_total_bounds(BOUNDS)
    expect.eq('4x7x3', window:get_dimensions())
end

-- returns the character painted on each screen tile when the 10x10 viewport shows level z from map tile 1, 1
-- the blueprint is locked to level 5 and the mouse is not over the map
local function get_painted(z, blueprint_preview)
    local window, painted = q.Quickfort{}, {}
    window.blueprint_name, window.cursor_locked, window.saved_cursor = 'test', true, xyz2pos(1, 1, 5)
    window.run_quickfort_command = function() return {preview=blueprint_preview, stats={}} end
    window.dirty = true
    mock.patch({
            {widgets.Window, 'onRenderFrame', function() end},
            {gui, 'blink_visible', function() return true end},
            {dfhack.gui, 'getMousePos', function() end},
            {df.global, 'window_z', z},
            {guidm.Viewport, 'get', function() return guidm.Viewport.make({width=10, height=10}, 1, 1, z) end},
            {dfhack.screen, 'paintTile', function(pen, x, y) painted[x..','..y] = string.char(pen.ch) end},
        },
        function() window:onRenderFrame() end)
    return painted
end

function test.render_corners()
    local blueprint_preview = {tiles={}, bounds=BOUNDS}
    expect.table_eq({}, get_painted(6, {tiles={}, bounds={}}))
    expect.table_eq({}, get_painted(4, blueprint_preview))
    expect.table_eq({}, get_painted(8, blueprint_preview))
    -- level 6 has no blueprint tiles, but is between levels that do. the bottom corners are below the viewport.
    expect.table_eq({['0,5']='+', ['3,5']='+'}, get_painted(6, blueprint_preview))
end

function test.render_tiles_of_level_on_screen()
    local blueprint_preview = {
        tiles={[5]={[1]={[1]=true}}, [6]={[3]={[4]=true}}},
        bounds={[5]={x1=1, x2=1, y1=1, y2=1}, [6]={x1=4, x2=4, y1=3, y2=3}},
    }
    -- the blueprint tile is drawn over the bottom right corner
    expect.table_eq({['0,0']='+', ['3,0']='+', ['0,2']='+', ['3,2']='x'}, get_painted(6, blueprint_preview))
end
