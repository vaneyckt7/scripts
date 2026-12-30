config.mode = 'fortress'
config.target = 'modtools/spawn-liquid'

local spawnLiquid = reqscript('modtools/spawn-liquid').spawnLiquid

local WATER, MAGMA = df.tile_liquid.Water, df.tile_liquid.Magma

local pos

local function get_mud_event()
    for _, bev in ipairs(dfhack.maps.getTileBlock(pos).block_events) do
        if bev:getType() == df.block_square_event_type.material_spatter and
            bev.mat_type == df.builtin_mats.MUD and bev.mat_state == df.matter_state.Solid
        then
            return bev
        end
    end
end

local function get_mud()
    local bev = get_mud_event()
    return bev and bev.amount[0][0] or 0
end

local function set_mud(amount)
    local bev = get_mud_event()
    if bev then bev.amount[0][0] = amount end
end

-- makes the tile a dry one of the given type, without mud
local function reset_tile(tiletype)
    dfhack.maps.getTileBlock(pos).tiletype[0][0] = tiletype
    spawnLiquid(pos, 0, WATER)
    set_mud(0)
end

config.wrapper = function(test_fn)
    -- the fort is not loaded yet when this file is; map_pos is the block's tile [0][0]
    pos = copyall(df.global.world.map.map_blocks[0].map_pos)
    local tiletype, mud = dfhack.maps.getTileType(pos), get_mud()
    dfhack.with_finalize(
        function()
            reset_tile(tiletype)
            set_mud(mud)
        end,
        test_fn)
end

function test.mud_only_when_dry_tile_gets_water()
    reset_tile(df.tiletype.StoneFloor1)
    spawnLiquid(pos, 3, WATER)
    expect.eq(25, get_mud())
    spawnLiquid(pos, 7, WATER)
    expect.eq(25, get_mud(), 'the tile already had water')
    spawnLiquid(pos, 0, WATER)
    expect.eq(25, get_mud(), 'removing water leaves the mud')
    spawnLiquid(pos, 1, WATER)
    expect.eq(50, get_mud())
end

function test.magma_leaves_no_mud()
    reset_tile(df.tiletype.StoneFloor1)
    spawnLiquid(pos, 7, MAGMA)
    expect.eq(0, get_mud())
    spawnLiquid(pos, 7, WATER)
    expect.eq(25, get_mud(), 'the tile had magma, not water')
end

function test.mud_by_tiletype()
    for name, mud in pairs{
        StoneRamp=25, StoneStairUD=25, OpenSpace=0,
        MagmaFlow=0, MurkyPool=0, RiverSource=0, TreeCapFloor1=0, TreeRootSloping=0, TreeTrunkSloping=0,
    } do
        reset_tile(df.tiletype[name])
        spawnLiquid(pos, 7, WATER)
        expect.eq(mud, get_mud(), name)
    end
end
