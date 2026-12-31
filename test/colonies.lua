config.mode = 'fortress'
config.target = 'colonies'

local cursor = df.global.cursor
local vermin = df.global.world.event.vermin

local function spawn_on_tile(tiletype, walkable_group, ...)
    local args = {...}
    mock.patch({
        {cursor, 'x', 1}, {cursor, 'y', 1}, {cursor, 'z', 1},
        {dfhack.maps, 'getTileType', mock.func(tiletype)},
        {dfhack.maps, 'getWalkableGroup', mock.func(walkable_group)},
    }, function()
        dfhack.run_script('colonies', 'spawn', table.unpack(args))
    end)
end

function test.spawn()
    local before, colonies = #vermin, #df.global.world.event.vermin_colonies
    dfhack.with_finalize(
        function()
            while #vermin > before do
                local verm = vermin[#vermin-1]
                vermin:erase(#vermin-1)
                verm:delete()
            end
        end,
        function()
            -- the ratios are 10000 workers, 5 drones and 1 queen, so the highest roll is a queen
            mock.patch(math, 'random', mock.func(10006), function()
                spawn_on_tile(df.tiletype.StoneFortification, 0, 'HONEY_BEE', '3')
            end)
            expect.eq(before + 3, #vermin)
            expect.eq(colonies, #df.global.world.event.vermin_colonies)
            for i = before, #vermin - 1 do
                local verm = vermin[i]
                expect.eq('HONEY_BEE', df.creature_raw.find(verm.race).creature_id)
                expect.eq(2, verm.caste)
                expect.eq(-1, verm.population.region_x)
                expect.eq(-1, verm.population.region_y)
                expect.eq(-1, verm.population.population_idx)
                expect.table_eq(xyz2pos(1, 1, 1), verm.pos)
                expect.false_(verm.flags.is_colony)
                expect.true_(verm.flags.is_roaming_colony)
            end
            -- a bridge over a hole
            spawn_on_tile(df.tiletype.OpenSpace, 1, 'RAT')
            expect.eq(before + 4, #vermin)
        end)
end

function test.spawn_rejects_bad_input()
    local before = #vermin
    local grass = df.tiletype.GrassLightFloor1
    expect.error_match('not a vermin', function() spawn_on_tile(grass, 1, 'CAT') end)
    expect.error_match('No vermin found', function() spawn_on_tile(grass, 1, 'NOPE') end)
    expect.error_match('positive integer', function() spawn_on_tile(grass, 1, 'RAT', '0') end)
    expect.error_match('not a wall', function() spawn_on_tile(df.tiletype.StoneWall, 0, 'RAT') end)
    expect.error_match('cannot fly', function() spawn_on_tile(df.tiletype.OpenSpace, 0, 'RAT') end)
    expect.eq(before, #vermin)
end
