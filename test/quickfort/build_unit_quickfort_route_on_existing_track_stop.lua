config.target = 'quickfort'
-- do_run prints an error if buildingplan is off, and a printed error fails the test
config.wrapper = function(fn) mock.patch(require('plugins.buildingplan'), 'isEnabled', function() return true end, fn) end

local build = reqscript('internal/quickfort/build')
local quickfort_command = reqscript('internal/quickfort/command')
local quickfort_map = reqscript('internal/quickfort/map')

local routes = df.global.plotinfo.hauling.routes

function test.route_on_existing_trackstop()
    local pos = xyz2pos(1, 2, 3)
    local bld_type, subtype, marked = df.building_type.Trap, df.trap_type.TrackStop, false
    local bld = {
        getType=function() return bld_type end,
        getSubtype=function() return subtype end,
        centerx=pos.x, centery=pos.y, z=pos.z,
    }
    local function expect_stops(stops, text, comment, real_run)
        local ctx = quickfort_command.init_ctx{command='run', blueprint_name='test', cursor=pos, dry_run=not real_run}
        ctx.bounds = quickfort_map.MapBoundsChecker{dims={x=10, y=10, z=10}}
        build.do_run(pos.z, {[pos.y]={[pos.x]={cell='A1', text=text}}}, ctx)
        expect.eq(stops, ctx.stats.build_route_stops.value, comment)
        expect.eq(1 - stops, ctx.stats.build_unsuitable.value, comment)
    end

    mock.patch({
        {dfhack.buildings, 'findAtTile', function() return bld end},
        {dfhack.buildings, 'markedForRemoval', function() return marked end},
    }, function()
        expect_stops(0, 'trackstop', 'track stop without a route')

        local num_routes = #routes
        dfhack.with_finalize(function()
            while #routes > num_routes do
                local route = routes[#routes-1]
                for _,stop in ipairs(route.stops) do stop:delete() end
                routes:erase(#routes-1)
                route:delete()
            end
        end, function()
            expect_stops(1, 'trackstop{route=First}', 'dry run')
            expect.eq(num_routes, #routes, 'a dry run adds no route')
            expect_stops(1, 'trackstop{route=First}', 'real run', true)
            expect.eq(num_routes + 1, #routes)
            expect_stops(0, 'trackstop{route=first}', 'named route already stops here')
            expect_stops(0, 'trackstop{take_from=pile}', 'some route already stops here')
            expect_stops(1, 'trackstop{route=second}')
            pos.x = 2
            expect_stops(1, 'trackstop{route=first}', 'named route only stops on another tile')
        end)

        marked = true
        expect_stops(0, 'trackstop{route=first}', 'track stop queued for removal')
        marked = false
        bld_type = df.building_type.Workshop
        expect_stops(0, 'trackstop{route=first}', 'workshop with the same subtype number')
        bld_type, subtype = df.building_type.Trap, df.trap_type.Lever
        expect_stops(0, 'trackstop{route=first}', 'lever')
    end)
end
