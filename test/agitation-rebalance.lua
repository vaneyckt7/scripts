config.mode = 'fortress'
config.target = 'agitation-rebalance'

local agitation_rebalance = reqscript('agitation-rebalance')
local exterminate = reqscript('exterminate')
local repeatUtil = require('repeat-util')

local GLOBAL_KEY = 'agitation-rebalance'
local TICKS_PER_YEAR = 403200
local TICKS_PER_SEASON = TICKS_PER_YEAR // 4

local invasions = df.global.plotinfo.invasions
local custom_difficulty = df.global.plotinfo.main.custom_difficulty

local function add_invasion(age)
    local created = df.global.cur_year * TICKS_PER_YEAR + df.global.cur_year_tick - age
    local id = invasions.next_id
    invasions.next_id = id + 1
    invasions.list:insert('#', {
        new=true,
        id=id,
        created_year=created // TICKS_PER_YEAR,
        created_season_count=created % TICKS_PER_YEAR,
        origin_master_army_controller_id=-1,
    })
    return id
end

local function get_stand_ins()
    local units = {}
    for _, unit in ipairs(df.global.world.units.active) do
        if unit.invasion_id == -1 and dfhack.units.isActive(unit) and not dfhack.units.isTame(unit) and
            not unit.flags1.caged and not unit.flags1.chained and unit.relationship_ids.Dragger == -1 and
            unit.animal.vanish_countdown <= 0
        then
            table.insert(units, unit)
            if #units == 3 then return units end
        end
    end
    qerror('needs three units that can stand in for invaders')
end

-- Turns three units into invaders with setup_fn(units), loads the tool as if the map was just loaded, and returns the ids of
-- the units that the tool vaporizes. Enabling the script instead would use a second copy of exterminate, which the mock does
-- not reach.
local function get_vaporized(max_attackers, cap_invaders, setup_fn)
    local saved_state = dfhack.persistent.getSiteData(GLOBAL_KEY)
    local next_id, num_invasions = invasions.next_id, #invasions.list
    local old_max = custom_difficulty.cavern_dweller_max_attackers
    local units = get_stand_ins()
    local vaporized = {}
    dfhack.with_finalize(function()
        for _, unit in ipairs(units) do
            unit.invasion_id = -1
            unit.flags1.caged = false
            unit.flags1.chained = false
            unit.relationship_ids.Dragger = -1
        end
        while #invasions.list > num_invasions do
            invasions.list[#invasions.list-1]:delete()
            invasions.list:erase(#invasions.list-1)
        end
        invasions.next_id = next_id
        custom_difficulty.cavern_dweller_max_attackers = old_max
        dfhack.onStateChange[GLOBAL_KEY](SC_MAP_UNLOADED)
        expect.false_(repeatUtil.isScheduled(GLOBAL_KEY))
        if saved_state then
            dfhack.persistent.saveSiteData(GLOBAL_KEY, saved_state)
        else
            dfhack.persistent.deleteSiteData(GLOBAL_KEY)
        end
        dfhack.onStateChange[GLOBAL_KEY](SC_MAP_LOADED)
    end, function()
        custom_difficulty.cavern_dweller_max_attackers = max_attackers
        dfhack.persistent.saveSiteData(GLOBAL_KEY, {
            enabled=true,
            features={auto_preset=false, surface=false, cavern=false, cap_invaders=cap_invaders},
        })
        setup_fn(units)
        mock.patch(exterminate, 'killUnit', function(unit) table.insert(vaporized, unit.id) end, function()
            dfhack.onStateChange[GLOBAL_KEY](SC_MAP_LOADED)
            expect.true_(repeatUtil.isScheduled(GLOBAL_KEY))
        end)
    end)
    return vaporized
end

function test.vaporizes_invaders_older_than_a_season()
    local old_id
    local vaporized = get_vaporized(2, true, function(units)
        old_id = units[1].id
        units[1].invasion_id = add_invasion(TICKS_PER_SEASON + 1)
        units[2].invasion_id = add_invasion(TICKS_PER_SEASON)
        units[3].invasion_id = add_invasion(0)
        invasions.list[#invasions.list-1].created_year = -1 -- arrival not recorded
    end)
    expect.table_eq({old_id}, vaporized)
end

function test.keeps_captives()
    expect.table_eq({}, get_vaporized(0, true, function(units)
        units[1].invasion_id = add_invasion(TICKS_PER_YEAR)
        units[1].flags1.caged = true
        units[2].invasion_id = add_invasion(TICKS_PER_YEAR)
        units[2].flags1.chained = true
        units[3].invasion_id = add_invasion(TICKS_PER_YEAR)
        units[3].relationship_ids.Dragger = units[1].id -- being led to a chain
    end))
end

function test.keeps_invaders_without_cap_invaders()
    expect.table_eq({}, get_vaporized(0, false, function(units)
        units[1].invasion_id = add_invasion(TICKS_PER_YEAR)
    end))
end

function test.accepts_feature_names_from_the_docs()
    local features = agitation_rebalance.state.features
    mock.patch({
        {features, 'auto_preset', true},
        {features, 'cap_invaders', true},
        {dfhack.persistent, 'saveSiteData', mock.func()},
    }, function()
        dfhack.run_script('agitation-rebalance', 'disable', 'auto-preset')
        dfhack.run_script('agitation-rebalance', 'disable', 'cap-invaders')
        expect.false_(features.auto_preset)
        expect.false_(features.cap_invaders)
    end)
end
