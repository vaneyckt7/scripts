config.target = 'quickfort'
-- do_run prints an error if buildingplan is off, and a printed error fails the test
config.wrapper = function(fn) mock.patch(require('plugins.buildingplan'), 'isEnabled', function() return true end, fn) end

local quickfort = reqscript('quickfort')
local quickfort_map = reqscript('internal/quickfort/map')
local bounds = quickfort_map.MapBoundsChecker{dims={x=5, y=5, z=5}}

-- returns whether a 3x3 building centered at (2, 2) can be placed when the tile at tile_pos has the given tiletype
-- (nil: map block not allocated) and every other tile is a stone floor
local function can_place(token, tile_pos, tiletype)
    return mock.patch({
            {quickfort_map, 'MapBoundsChecker', mock.func(bounds)},
            {dfhack.maps, 'getTileType', function(pos)
                if same_xy(pos, tile_pos) then return tiletype end
                return df.tiletype.StoneFloor1
            end},
            {dfhack.maps, 'getTileFlags', function(pos)
                if same_xy(pos, tile_pos) and not tiletype then return nil end
                return {hidden=false, flow_size=0, liquid_type=false}, {building=0}
            end},
        },
        function()
            local stats = quickfort.apply_blueprint{mode='build', data=token, pos=xyz2pos(2, 2, 2), dry_run=true}
            return stats.build_designated.value == 1
        end)
end

function test.magma_buildings_over_channels_pits_ramps_and_stairs()
    local edge, side, center = xy2pos(2, 1), xy2pos(1, 2), xy2pos(2, 2)
    for _,token in ipairs{'wv', 'el', 'ea', 'en'} do
        for _,name in ipairs{'OpenSpace', 'EeriePit', 'RampTop', 'StoneRamp', 'StoneStairD'} do
            local tiletype = df.tiletype[name]
            expect.true_(can_place(token, edge, tiletype), token .. ' edge ' .. name)
            expect.true_(can_place(token, side, tiletype), token .. ' side ' .. name)
            expect.false_(can_place(token, center, tiletype), token .. ' center ' .. name)
        end
        expect.true_(can_place(token, center, df.tiletype.StoneFloor1), token .. ' all floor')
        expect.false_(can_place(token, edge, df.tiletype.StoneWall), token .. ' edge wall')
        expect.false_(can_place(token, edge, nil), token .. ' edge not allocated')
    end
end

function test.non_magma_buildings_need_floor_everywhere()
    for _,token in ipairs{'wf', 'es', 'eg', 'ek'} do
        expect.false_(can_place(token, xy2pos(2, 1), df.tiletype.OpenSpace), token)
    end
end
