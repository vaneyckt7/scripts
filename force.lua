local argparse = require('argparse')
local wildlife = reqscript('fix/wildlife')

local function findCiv(civ)
    if civ == 'player' then return df.historical_entity.find(df.global.plotinfo.civ_id) end
    if tonumber(civ) then return df.historical_entity.find(tonumber(civ)) end
    civ = string.lower(tostring(civ))
    for _,entity in ipairs(df.global.world.entities.all) do
        if string.lower(entity.entity_raw.code) == civ then return entity end
    end
end

local opts = {}
local args = argparse.processArgsGetopt({...}, {
    {nil, 'force', handler=function() opts.force = true end},
})
if #args < 1 then qerror('missing event type') end
if args[1]:find('help') then
    print(dfhack.script_help())
    return
end

local eventType = args[1]:upper()

-- handle synthetic events
if eventType == 'WILDLIFE' then
    wildlife.free_all_wildlife(args[2] == 'all')
    return
end

-- handle native events
for _, type in ipairs(df.timed_event_type) do
    if type:lower() == args[1]:lower() then
        eventType = type
    end
end
if not df.timed_event_type[eventType] then
    qerror('unknown event type: ' .. args[1])
end
if eventType == 'FeatureAttack' then
    qerror('Event type: FeatureAttack is not currently supported')
end

local civ

if eventType == 'Caravan' or eventType == 'Diplomat' then
    civ = findCiv(args[2] or 'player')
    if not civ then
        qerror('unable to find civilization: '..tostring(civ))
    end
    if eventType == 'Caravan' and not opts.force then
        for _, caravan in ipairs(df.global.plotinfo.caravans) do
            if caravan.entity == civ.id then
                qerror('a caravan from this civilization is already active; use --force to send another anyway')
            end
        end
    end
elseif eventType == 'Migrants' then
    civ = findCiv('player')
    -- the game sizes a wave by the report that a leaving caravan brings home: one migrant for each 1000 of wealth beyond
    -- the population. Until the first caravan leaves (last_report_year is still 1), nobody would come, so report the
    -- fort as it is now, with enough wealth for 8 migrants, the most that the game adds by itself in the first year.
    if civ and civ.last_report_year <= 1 then
        local tasks = df.global.plotinfo.tasks
        civ.activity_stats = civ.activity_stats or {new=true}
        civ.activity_stats:assign(tasks)
        -- deaths and unhappy citizens in the report make a wave smaller, or empty
        for _, field in ipairs{'death_history', 'insanity_history', 'execution_history', 'happiness_number'} do
            for i in ipairs(civ.activity_stats[field]) do civ.activity_stats[field][i] = 0 end
        end
        civ.activity_stats.wealth.total = math.max(tasks.wealth.total, (tasks.population + 8) * 1000)
    end
end

df.global.timed_events:insert('#', {
    new=true,
    type=df.timed_event_type[eventType],
    season=df.global.cur_season,
    season_ticks=df.global.cur_season_tick,
    entity=civ,
    feature_ind=-1,
})
