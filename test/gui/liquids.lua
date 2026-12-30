config.mode = 'fortress'
config.target = 'gui/liquids'

local liquids = reqscript('gui/liquids')

local MUD = df.builtin_mats.MUD
local pos, bx, by, block

local function get_mud()
    local amount = 0
    for _, bev in ipairs(block.block_events) do
        if bev:getType() == df.block_square_event_type.material_spatter and bev.mat_type == MUD then
            amount = amount + bev.amount[bx][by]
        end
    end
    return amount
end

local function make_window(brush, mode)
    local window = liquids.SpawnLiquid{}
    window.subviews.brush:setOption(brush, true)
    if mode then window.subviews.mode2:setOption(mode, true) end
    return window
end

config.wrapper = function(test_fn)
    -- test files load at the title screen, before there is a map
    pos = copyall(dfhack.units.getCitizens()[1].pos)
    bx, by = pos.x % 16, pos.y % 16
    block = dfhack.maps.getTileBlock(pos)
    local tiletype, mud = block.tiletype[bx][by], get_mud()
    dfhack.with_finalize(
        function()
            block.tiletype[bx][by] = df.tiletype.StoneFloor1
            make_window(MUD, 3):spawn(pos)
            block.tiletype[bx][by] = tiletype
            dfhack.maps.addMaterialSpatter(pos, MUD, -1, df.matter_state.Solid, mud)
        end,
        function()
            block.tiletype[bx][by] = df.tiletype.StoneFloor1
            make_window(MUD, 3):spawn(pos)
            test_fn()
        end)
end

function test.place_and_remove_mud()
    expect.eq(0, get_mud())
    make_window(MUD):spawn(pos)
    expect.eq(25, get_mud())
    make_window(MUD):spawn(pos)
    expect.eq(25, get_mud(), 'painting a tile again adds no mud')
    make_window(MUD, 3):spawn(pos)
    expect.eq(0, get_mud())
end

function test.remove_keeps_mud_under_farm_plots()
    make_window(MUD):spawn(pos)
    local plot = df.building_farmplotst:new()
    dfhack.with_temp_object(plot, function()
        mock.patch(dfhack.buildings, 'findAtTile', mock.func(plot), function()
            make_window(MUD, 3):spawn(pos)
        end)
    end)
    expect.eq(25, get_mud())
end

function test.mud_by_tiletype()
    for name, mud in pairs{StoneRamp=25, StoneStairUD=25, OpenSpace=0, StoneWall=0} do
        make_window(MUD, 3):spawn(pos)
        block.tiletype[bx][by] = df.tiletype[name]
        make_window(MUD):spawn(pos)
        expect.eq(mud, get_mud(), name)
    end
end

function test.shown_mode_is_used_mode()
    for _, brush in ipairs{df.tiletype.RiverSource, MUD} do
        for mode = 1, 4 do
            local window = liquids.SpawnLiquid{}
            window.subviews.mode1:setOption(mode, true)
            window.subviews.brush:setOption(brush, true)
            expect.eq(mode == 3 and 3 or 1, window.mode)
            expect.eq(window.mode, window.subviews.mode2:getOptionValue())
            window.subviews.brush:setOption(df.tile_liquid.Water, true)
            expect.eq(mode, window.mode, 'water gets its mode back')
        end
    end
end
