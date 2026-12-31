config.mode = 'fortress'
config.target = 'gui/liquids'

local liquids = reqscript('gui/liquids')
local spawn_liquid = reqscript('modtools/spawn-liquid')

local WATER, MAGMA = df.tile_liquid.Water, df.tile_liquid.Magma
local REMOVE = 3

local pos

local function tiles_nearby()
    local tiles = {}
    for dz = -1, 1 do
        for dy = -2, 2 do
            for dx = -2, 2 do
                table.insert(tiles, xyz2pos(pos.x + dx, pos.y + dy, pos.z + dz))
            end
        end
    end
    return tiles
end

local function get_state(tile)
    local block, x, y = dfhack.maps.getTileBlock(tile), tile.x % 16, tile.y % 16
    return {
        designation=block.designation[x][y].whole,
        temperature_1=block.temperature_1[x][y],
        temperature_2=block.temperature_2[x][y],
    }
end

local function set_state(tile, state)
    local block, x, y = dfhack.maps.getTileBlock(tile), tile.x % 16, tile.y % 16
    block.designation[x][y].whole = state.designation
    block.temperature_1[x][y] = state.temperature_1
    block.temperature_2[x][y] = state.temperature_2
end

local function set_temperature(tile, temperature)
    local state = get_state(tile)
    state.temperature_1, state.temperature_2 = temperature, temperature
    set_state(tile, state)
end

config.wrapper = function(test_fn)
    -- test files load at the title screen, before there is a map
    pos = copyall(dfhack.units.getCitizens()[1].pos)
    local tiles, states = tiles_nearby(), {}
    for i, tile in ipairs(tiles) do states[i] = get_state(tile) end
    dfhack.with_finalize(
        function()
            for i, tile in ipairs(tiles) do set_state(tile, states[i]) end
        end,
        function()
            for _, tile in ipairs(tiles) do
                dfhack.maps.getTileFlags(tile).flow_size = 0
                set_temperature(tile, 10015)
            end
            test_fn()
        end)
end

local function remove(tile, brush, level)
    local window = liquids.SpawnLiquid{}
    window.type, window.mode, window.level = brush, REMOVE, level
    window:spawn(tile)
end

function test.remove_keeps_liquid_type()
    for _, liquid in ipairs{WATER, MAGMA} do
        for _, brush in ipairs{WATER, MAGMA} do
            spawn_liquid.spawnLiquid(pos, 7, liquid)
            remove(pos, brush, 1)
            local flags = dfhack.maps.getTileFlags(pos)
            expect.eq(6, flags.flow_size)
            expect.eq(liquid == MAGMA, flags.liquid_type)
            expect.eq(liquid == MAGMA and 12000 or 10015, get_state(pos).temperature_1)
        end
    end
end

function test.remove_magma_cools_tiles_around_it()
    local east = xyz2pos(pos.x + 1, pos.y, pos.z)
    local west = xyz2pos(pos.x - 1, pos.y, pos.z)
    local north_west = xyz2pos(pos.x - 1, pos.y - 1, pos.z)
    local south_west = xyz2pos(pos.x - 1, pos.y + 1, pos.z)
    local above = xyz2pos(pos.x, pos.y, pos.z + 1)
    local below = xyz2pos(pos.x, pos.y, pos.z - 1)
    local above_west = xyz2pos(pos.x - 1, pos.y, pos.z + 1)
    spawn_liquid.spawnLiquid(pos, 7, MAGMA)
    spawn_liquid.spawnLiquid(east, 7, MAGMA)
    for _, tile in ipairs{west, north_west, above, below, above_west} do set_temperature(tile, 10075) end
    set_temperature(south_west, 10040)

    remove(pos, MAGMA, 7)
    expect.eq(10075, get_state(pos).temperature_1, 'still next to magma')
    expect.eq(12000, get_state(east).temperature_1)
    for _, tile in ipairs{west, north_west, above, below} do
        expect.eq(10015, get_state(tile).temperature_1)
        expect.eq(10015, get_state(tile).temperature_2)
    end
    expect.eq(10075, get_state(above_west).temperature_1, 'magma does not warm diagonally up')
    expect.eq(10040, get_state(south_west).temperature_1, 'not warmed by magma')

    spawn_liquid.spawnLiquid(east, 0, MAGMA)
    expect.eq(10015, get_state(pos).temperature_1)
    expect.eq(10015, get_state(east).temperature_1)
end
