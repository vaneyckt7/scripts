config.mode = 'fortress'
config.target = 'quickfort'
-- do_run prints an error if buildingplan is off, and a printed error fails the test
config.wrapper = function(fn) mock.patch(require('plugins.buildingplan'), 'isEnabled', function() return true end, fn) end

local quickfort = reqscript('quickfort')

-- returns the number of buildings that quickfort placed
local function build(data, pos, dry_run)
    return quickfort.apply_blueprint{mode='build', data=data, pos=pos, dry_run=dry_run}.build_designated.value
end

local function find_free_pos()
    for _, unit in ipairs(dfhack.units.getCitizens()) do
        local flags, occupancy = dfhack.maps.getTileFlags(unit.pos)
        if flags and occupancy.building == df.tile_building_occ.None and flags.flow_size == 0 then return copyall(unit.pos) end
    end
end

function test.ramps_and_stairs()
    local pos = find_free_pos()
    local block = dfhack.maps.getTileBlock(pos)
    local bx, by = pos.x % 16, pos.y % 16
    local designation = block.designation[bx][by]
    local old_tiletype = block.tiletype[bx][by]
    dfhack.with_finalize(
        function()
            local bld = dfhack.buildings.findAtTile(pos)
            if bld then dfhack.buildings.deconstruct(bld) end
            block.tiletype[bx][by] = old_tiletype
            designation.hidden = false
            designation.flow_size = 0
        end,
        function()
            for tiletype, keys in pairs{
                [df.tiletype.StoneRamp]={'Cw', 'Cr', 'Cf', 'Mg', 'Mh', 'Mv', 'Mr', 'gs'},
                [df.tiletype.StoneStairUD]={'Mg', 'Mh', 'Mv', 'Mr', 'gs', 'H'},
            } do
                block.tiletype[bx][by] = tiletype
                for _, key in ipairs(keys) do
                    local name = ('%s on %s'):format(key, df.tiletype[tiletype])
                    designation.hidden = true
                    expect.eq(0, build(key, pos, true), name .. ', hidden')
                    designation.hidden = false
                    designation.flow_size = 7
                    expect.eq(0, build(key, pos, true), name .. ', flooded')
                    designation.flow_size = 0
                    expect.eq(1, build(key, pos), name .. ', first time')
                    expect.eq(0, build(key, pos), name .. ', second time')
                    dfhack.buildings.deconstruct(dfhack.buildings.findAtTile(pos))
                end
            end
        end)
end

function test.unallocated_map_block()
    local pos = find_free_pos()
    mock.patch({
            {dfhack.maps, 'getTileFlags', mock.func()},
            {dfhack.maps, 'getTileType', mock.func()},
        },
        function()
            for _, key in ipairs{'Cw', 'Mg', 'gs', 'gw', 'p', 'O', 'l', 'H', 'b', 'd', 'S'} do
                expect.eq(0, build(key, pos, true), key)
            end
        end)
end
