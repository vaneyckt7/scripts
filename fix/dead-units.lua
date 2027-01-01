--@module = true

local argparse = require('argparse')

local units = df.global.world.units.active
local MONTH = 1200 * 28
local YEAR = MONTH * 12

local count = 0

local function scrub_active()
    for i=#units-1,0,-1 do
        local unit = units[i]
        if not dfhack.units.isDead(unit) or dfhack.units.isOwnRace(unit) then
            goto continue
        end
        local remove = false
        if dfhack.units.isMarkedForSlaughter(unit) then
            remove = true
        elseif unit.hist_figure_id == -1 then
            remove = true
        elseif not dfhack.units.isOwnCiv(unit) and
            not (dfhack.units.isMerchant(unit) or dfhack.units.isDiplomat(unit)) then
            remove = true
        end
        if remove and unit.counters.death_id ~= -1 then
            --  Keep recent deaths around for a month before culling them. It's
            --  annoying to have that rampaging FB just be gone from both the
            --  other and dead lists, and you may want to keep killed wildlife
            --  around for a while too. We don't have a time of death for
            --  slaughtered units, so they go the first time.
            local incident = df.incident.find(unit.counters.death_id)
            if incident then
                local incident_time = incident.event_year * YEAR + incident.event_time
                local now = df.global.cur_year * YEAR + df.global.cur_year_tick
                if now - incident_time < MONTH then
                    remove = false  --  Wait a while before culling it.
                end
            end
        end
        if remove then
            count = count + 1
            units:erase(i)
        end
        ::continue::
    end
end

-- Living fort members and squad members keep their burrows while they are away, e.g. on a mission
local function get_unit_ids_that_may_return(fort)
    local unit_ids = {}
    for _, histfig in ipairs(fort.hist_figures) do
        if histfig.died_year == -1 then
            unit_ids[histfig.unit_id] = true
        end
    end
    -- residents can be in a squad without being a member of the fort
    for _, squad_id in ipairs(fort.squads) do
        local squad = df.squad.find(squad_id)
        for _, position in ipairs(squad and squad.positions or {}) do
            local histfig = df.historical_figure.find(position.occupant)
            if histfig and histfig.died_year == -1 then
                unit_ids[histfig.unit_id] = true
            end
        end
    end
    return unit_ids
end

function scrub_burrows()
    local fort = df.global.plotinfo.main.fortress_entity
    if not fort then return end
    local may_return = get_unit_ids_that_may_return(fort)
    for _, burrow in ipairs(df.global.plotinfo.burrows.list) do
        for i=#burrow.units-1,0,-1 do
            local unit_id = burrow.units[i]
            local unit = df.unit.find(unit_id)
            -- when a unit leaves the map, the game clears the unit's own list of burrows, but not the burrow's list of units
            local has_left = not unit or not dfhack.burrows.isAssignedUnit(burrow, unit)
            if (unit and dfhack.units.isDead(unit)) or (has_left and not may_return[unit_id]) then
                if unit then
                    dfhack.burrows.setAssignedUnit(burrow, unit, false)
                else
                    burrow.units:erase(i)
                end
                count = count + 1
            end
        end
    end
end

if dfhack_flags.module then
    return
end

local args = {...}
if not args[1] then args[1] = '--active' end

local quiet = false

argparse.processArgsGetopt(args, {
    {nil, 'active', handler=scrub_active},
    {nil, 'burrow', handler=scrub_burrows},
    {nil, 'burrows', handler=scrub_burrows},
    {'q', 'quiet', handler=function() quiet = true end},
})

if count > 0 or not quiet then
    print('Units scrubbed: ' .. count)
end
