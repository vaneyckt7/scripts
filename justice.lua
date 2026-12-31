--@enable=true
--@module=true

local argparse = require('argparse')
local repeatutil = require('repeat-util')

local GLOBAL_KEY = 'justice'

local TICKS_PER_SEASON_TICK = 10
local TICKS_PER_DAY = 1200

enabled = enabled or false

function isEnabled()
    return enabled
end

local function has_sentence(punishment)
    return punishment.prison_counter > 0 or punishment.beating > 0 or punishment.hammer_strikes > 0
end

local function describe_sentence(punishment)
    local parts = {}
    if punishment.prison_counter > 0 then
        table.insert(parts, ('%d day(s)'):format(math.ceil((punishment.prison_counter * TICKS_PER_SEASON_TICK) / TICKS_PER_DAY)))
    end
    if punishment.beating > 0 then table.insert(parts, ('%d blow(s)'):format(punishment.beating)) end
    if punishment.hammer_strikes > 0 then table.insert(parts, ('%d hammer strike(s)'):format(punishment.hammer_strikes)) end
    return table.concat(parts, ', ')
end

local function list_convicts()
    local found = false
    for _,punishment in ipairs(df.global.plotinfo.punishments) do
        local unit = df.unit.find(punishment.criminal)
        if unit and has_sentence(punishment) then
            found = true
            print(('%s (id: %d): serving a sentence of %s'):format(
                dfhack.df2console(dfhack.units.getReadableName(unit)), unit.id, describe_sentence(punishment)))
        end
    end
    if not found then
        print('No criminals currently serving sentences.')
    end
end

local function cancel_sentence(punishment)
    punishment.prison_counter = 0
    punishment.beating = 0
    punishment.hammer_strikes = 0
end

local function pardon_unit(unit)
    local pardoned = false
    for _,punishment in ipairs(df.global.plotinfo.punishments) do
        if punishment.criminal == unit.id and has_sentence(punishment) then
            cancel_sentence(punishment)
            pardoned = true
        end
    end
    if not pardoned then
        qerror('Unit is not currently serving a sentence!')
    end
end

local function is_legendary(unit)
    local soul = unit.status.current_soul
    if not soul then return false end
    for _,skill in ipairs(soul.skills) do
        if skill.rating >= df.skill_rating.Legendary then return true end
    end
    return false
end

local function pardon_legendary()
    for _,punishment in ipairs(df.global.plotinfo.punishments) do
        local unit = has_sentence(punishment) and df.unit.find(punishment.criminal)
        if unit and (dfhack.units.isCitizen(unit, true) or dfhack.units.isResident(unit, true)) and is_legendary(unit) then
            cancel_sentence(punishment)
            print(('Pardoned %s (id: %d)'):format(dfhack.df2console(dfhack.units.getReadableName(unit)), unit.id))
        end
    end
end

-- an officer standing next to the criminal can strike a few ticks after the sentence, so check every tick
local function start()
    repeatutil.scheduleEvery(GLOBAL_KEY, 1, 'ticks', pardon_legendary)
end

local function command_pardon(unit_id)
    local unit = nil
    if not unit_id then
        unit = dfhack.gui.getSelectedUnit(true)
        if not unit then qerror('No unit selected!') end
    else
        unit = df.unit.find(unit_id)
        if not unit then qerror(('No unit with id %d'):format(unit_id)) end
    end
    pardon_unit(unit)
end

dfhack.onStateChange[GLOBAL_KEY] = function(sc)
    if sc == SC_MAP_UNLOADED then
        enabled = false -- repeat-util stops the checks
    elseif sc == SC_MAP_LOADED and df.global.gamemode == df.game_mode.DWARF then
        enabled = dfhack.persistent.getSiteData(GLOBAL_KEY, {enabled=false}).enabled
        if enabled then start() end
    end
end

if dfhack_flags.module then
    return
end

if dfhack_flags.enable then
    if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then
        qerror('justice can only be enabled in a loaded fortress')
    end
    enabled = dfhack_flags.enable_state
    dfhack.persistent.saveSiteData(GLOBAL_KEY, {enabled=enabled})
    if enabled then start() else repeatutil.cancel(GLOBAL_KEY) end
    return
end

local unit_id = nil
local legendary = false

local positionals = argparse.processArgsGetopt({...},
    {
        {'u', 'unit', hasArg=true,
            handler=function(optarg) unit_id = argparse.nonnegativeInt(optarg, 'unit') end},
        {nil, 'legendary', handler=function() legendary = true end},
    }
)

local command = positionals[1]

if legendary and (command ~= 'pardon' or unit_id) then
    qerror('--legendary only works with "pardon", and not together with --unit')
elseif command == 'pardon' and legendary then
    pardon_legendary()
elseif command == 'pardon' then
    command_pardon(unit_id)
elseif not command or command == 'list' then
    list_convicts()
else
    qerror(('Unrecognised command: %s'):format(command))
end
