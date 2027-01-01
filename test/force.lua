config.target = 'force'
config.mode = 'fortress'

-- runs `force Migrants` with an old report in place and passes the report that the civ has afterwards to check_report
local function force_migrants(last_report_year, check_report)
    local civ = df.historical_entity.find(df.global.plotinfo.civ_id)
    local old_year, old_report = civ.last_report_year, civ.activity_stats
    local events = df.global.timed_events
    local num_events = #events
    dfhack.with_finalize(function()
        civ.last_report_year = old_year
        civ.activity_stats:delete()
        civ.activity_stats = old_report
        while #events > num_events do
            events[#events-1]:delete()
            events:erase(#events-1)
        end
    end, function()
        civ.last_report_year = last_report_year
        civ.activity_stats = nil
        civ.activity_stats = {new=true, wealth={total=5}, migrant_wave_idx=2}
        dfhack.run_script('force', 'Migrants')
        expect.eq(num_events + 1, #events)
        expect.eq(df.timed_event_type.Migrants, events[#events-1].type)
        check_report(civ.activity_stats)
    end)
end

function test.migrants_before_first_caravan_replaces_report()
    local tasks = df.global.plotinfo.tasks
    local old_deaths = tasks.death_history[0]
    dfhack.with_finalize(function() tasks.death_history[0] = old_deaths end, function()
        tasks.death_history[0] = 9
        force_migrants(1, function(report)
            expect.eq(math.max(tasks.wealth.total, (tasks.population + 8) * 1000), report.wealth.total)
            expect.eq(tasks.population, report.population)
            expect.eq(0, report.migrant_wave_idx)
            expect.eq(0, report.death_history[0])
            expect.eq(9, tasks.death_history[0])
        end)
    end)
end

function test.migrants_after_first_caravan_keeps_its_report()
    force_migrants(df.global.cur_year, function(report)
        expect.eq(5, report.wealth.total)
        expect.eq(2, report.migrant_wave_idx)
    end)
end
