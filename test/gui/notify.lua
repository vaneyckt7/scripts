config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')

local get_message = notifications.get_upcoming_events_message
local types = df.timed_event_type

function test.no_upcoming_events()
    expect.nil_(get_message({}, 0, 0))
    expect.nil_(get_message({{type=types.NONE, season=0, season_ticks=500}}, 0, 0))
end

function test.upcoming_events_soonest_first()
    expect.eq('Upcoming: 0d diplomat, 1d migrants, 12d caravan', get_message({
        {type=types.Caravan, season=2, season_ticks=1440},
        {type=types.Migrants, season=2, season_ticks=120},
        {type=types.Diplomat, season=2, season_ticks=119},
    }, 2, 0))
end

function test.upcoming_event_next_season()
    expect.eq('Upcoming: 2d megabeast',
        get_message({{type=types.Megabeast, season=0, season_ticks=130, layer_id=-1}}, 3, 10079))
end

function test.cavern_megabeast_is_forgotten_beast()
    expect.eq('Upcoming: 2d forgotten beast',
        get_message({{type=types.Megabeast, season=1, season_ticks=240, layer_id=5}}, 1, 0))
end

function test.waiting_night_creature_not_listed()
    expect.nil_(get_message({{type=types.NightCreature, season=1, season_ticks=0}}, 1, 5000))
end

function test.wildlife_not_listed()
    expect.nil_(get_message({{type=types.WildlifeCurious, season=0, season_ticks=500}}, 0, 0))
end
