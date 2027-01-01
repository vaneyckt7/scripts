config.mode = 'fortress'
config.target = 'quickfort'
-- do_run prints an error if buildingplan is off, and a printed error fails the test
config.wrapper = function(fn) mock.patch(require('plugins.buildingplan'), 'isEnabled', function() return true end, fn) end

local quickfort = reqscript('quickfort')

local MUD = df.builtin_mats.MUD

-- returns whether quickfort would put a farm plot on the tile
local function can_farm(pos)
    return quickfort.apply_blueprint{mode='build', data='p', pos=pos, dry_run=true}.build_designated.value == 1
end

function test.farm_plot_on_stone_needs_mud_on_the_tile()
    local pos = copyall(dfhack.units.getCitizens()[1].pos)
    local other_pos = xyz2pos(pos.x + (pos.x % 16 == 0 and 1 or -1), pos.y, pos.z)
    local block = dfhack.maps.getTileBlock(pos)
    local bx, by = pos.x % 16, pos.y % 16
    local tiletype, building, hidden = block.tiletype[bx][by], block.occupancy[bx][by].building, block.designation[bx][by].hidden
    local old_events = {}
    for _, bev in ipairs(block.block_events) do table.insert(old_events, bev) end

    dfhack.with_finalize(
        function()
            block.tiletype[bx][by] = tiletype
            block.occupancy[bx][by].building = building
            block.designation[bx][by].hidden = hidden
            for i = #block.block_events - 1, 0, -1 do
                block.block_events[i]:delete()
            end
            block.block_events:resize(0)
            for _, bev in ipairs(old_events) do block.block_events:insert('#', bev) end
        end,
        function()
            block.tiletype[bx][by] = df.tiletype.StoneFloor1
            block.occupancy[bx][by].building = df.tile_building_occ.None
            block.block_events:resize(0)
            expect.false_(can_farm(pos), 'bare stone')
            dfhack.maps.addMaterialSpatter(other_pos, MUD, -1, df.matter_state.Solid, 25)
            expect.false_(can_farm(pos), 'mud on another tile of the map block')
            dfhack.maps.addMaterialSpatter(pos, MUD, -1, df.matter_state.Solid, 1)
            expect.true_(can_farm(pos), 'mud on the tile')
            block.tiletype[bx][by] = df.tiletype.BrookTop1
            expect.true_(can_farm(pos), 'mud on the top of a brook')
            block.tiletype[bx][by] = df.tiletype.TreeTrunkBranchN
            expect.false_(can_farm(pos), 'mud on a tree trunk branch')
            block.tiletype[bx][by] = df.tiletype.StoneFloor1
            block.designation[bx][by].hidden = true
            expect.false_(can_farm(pos), 'hidden')
            block.designation[bx][by].hidden = false
            block.occupancy[bx][by].building = df.tile_building_occ.Planned
            expect.false_(can_farm(pos), 'occupied by a building')
        end)
end
