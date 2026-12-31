local notifications = reqscript('internal/notify/notifications')
local pathable = require('plugins.pathable')
local utils = require('utils')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

local plotinfo = df.global.plotinfo
local history = df.global.world.history

function test.depot_access()
    local notification = notifications.NOTIFICATIONS_BY_NAME.depot_access
    local depots = df.global.world.buildings.other.TRADE_DEPOT
    local old_depots = {}
    for _, bld in ipairs(depots) do table.insert(old_depots, bld) end
    local unit = dfhack.units.getCitizens(true)[1]
    local civ = df.historical_entity.find(plotinfo.civ_id)
    local states = civ.relations.diplomacy.state
    local pullers = civ.resources.animals.wagon_puller_races
    local old_pullers = {}
    for _, race in ipairs(pullers) do table.insert(old_pullers, race) end
    local _, link = utils.linear_index(civ.site_links, plotinfo.site_id, 'target')
    local _, monarch = utils.linear_index(civ.positions.own, 1, 'precedence')
    local _, title = utils.linear_index(civ.positions.assignments, monarch.id, 'position_id')
    local old_rank, old_title_id, old_histfig = plotinfo.fortress_rank, link.position_profile_id, title.histfig
    local old_land_holder, old_year, num_states = monarch.land_holder, df.global.cur_year, #states
    local animals, wagons, wagon_calls = false, false, {}

    -- a new depot id makes the notification check the wagon path again
    local depot = df.building_tradedepotst:new()
    depot.id = -100
    depot.construction_stage = depot:getMaxBuildStage()
    local item = df.item_boulderst:new()
    depot.contained_items:insert('#', {new=true, item=item})
    local function get_warning()
        depot.id = depot.id - 1
        local warning = notification.dwarf_fn()
        return warning and warning[1].text
    end

    local event = df.history_event_topicagreement_madest:new()
    event.id = history.events[#history.events-1].id + 1
    event.topic = df.meeting_topic.ImproveTrade
    history.events:insert('#', event)
    local timed_events = df.global.timed_events
    local old_timed_events = {}
    for _, timed_event in ipairs(timed_events) do table.insert(old_timed_events, timed_event) end
    local caravan = df.timed_event:new()
    caravan.type, caravan.entity = df.timed_event_type.Diplomat, civ

    dfhack.with_finalize(function()
        depots:resize(0)
        depots:assign(old_depots)
        pullers:assign(old_pullers)
        plotinfo.fortress_rank = old_rank
        link.position_profile_id = old_title_id
        title.histfig = old_histfig
        monarch.land_holder = old_land_holder
        df.global.cur_year = old_year
        unit.flags1.inactive = false
        if #states > num_states then
            states[#states-1]:delete()
            states:erase(#states-1)
        end
        history.events:erase(#history.events-1)
        event:delete()
        timed_events:assign(old_timed_events)
        caravan:delete()
        depot.contained_items[0]:delete()
        depot.contained_items:resize(0)
        depot:delete()
        item:delete()
    end, function()
        mock.patch({
            {pathable, 'getDepotAccessibleByAnimals', function() return animals end},
            {pathable, 'getDepotAccessibleByWagons', function(all) table.insert(wagon_calls, all) return wagons end},
            {dfhack.gui, 'revealInDwarfmodeMap', mock.func()},
        }, function()
            df.global.cur_year = old_year + 6 -- the save's own trade agreements no longer count
            timed_events:resize(0)
            plotinfo.fortress_rank = 0
            link.position_profile_id = -1
            title.histfig = unit.hist_figure_id
            monarch.land_holder = 0
            depots:resize(0)
            expect.nil_(get_warning(), 'no depot')

            depots:insert('#', depot)
            expect.eq('merchants cannot reach the depot', get_warning())
            animals = true
            plotinfo.fortress_rank = 5
            timed_events:insert('#', caravan)
            expect.nil_(get_warning(), 'a diplomat brings no wagons')
            caravan.type = df.timed_event_type.Caravan
            plotinfo.fortress_rank = 0
            expect.nil_(get_warning(), 'the monarch brings no wagons before the fort is a metropolis')

            plotinfo.fortress_rank = 5
            notification.on_click()
            expect.eq('wagons cannot reach the depot', get_warning())
            wagons = true
            expect.eq('wagons cannot reach the depot', notification.dwarf_fn()[1].text, 'checked once a week')
            caravan.type = df.timed_event_type.Diplomat
            expect.nil_(notification.dwarf_fn(), 'the caravan arrived')
            caravan.type = df.timed_event_type.Caravan
            df.global.cur_year = df.global.cur_year + 1
            expect.nil_(notification.dwarf_fn(), 'the path is open in the same week of the next year')
            expect.table_eq({true, false}, wagon_calls, 'only the first check visits every tile')
            wagons = false
            expect.eq('wagons cannot reach the depot', get_warning())
            wagons = true
            notification.on_click()
            expect.nil_(notification.dwarf_fn(), 'clicking checks again')
            wagons = false
            plotinfo.fortress_rank = 0

            link.position_profile_id = title.id
            expect.nil_(get_warning(), 'the title comes without land')
            monarch.land_holder = 1
            expect.eq('wagons cannot reach the depot', get_warning(), 'the land holder lives here')
            unit.flags1.inactive = true
            expect.nil_(get_warning(), 'the land holder is away')
            unit.flags1.inactive = false
            title.histfig = -1
            expect.nil_(get_warning(), 'the title has no holder')

            states:insert('#', {new=true, group_id=plotinfo.group_id})
            states[#states-1].historic_events:insert('#', event.id)
            event.year, event.seconds = df.global.cur_year - 2, df.global.cur_year_tick
            expect.eq('wagons cannot reach the depot', get_warning(), 'trade was improved')
            pullers:resize(0)
            expect.nil_(get_warning(), 'the civilization has nothing to pull its wagons')
            pullers:assign(old_pullers)

            event.year = df.global.cur_year - 3
            expect.nil_(get_warning(), 'trade was improved too long ago')

            item.flags.forbid = true
            animals = false
            expect.nil_(get_warning(), 'merchants do not use a forbidden depot')
        end)
    end)
end
