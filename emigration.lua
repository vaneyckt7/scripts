--@module = true
--@enable = true

local utils = require('utils')

local nobles = reqscript('internal/emigration/emigrate-nobles')
local unit_link_utils = reqscript('internal/emigration/unit-link-utils')

local GLOBAL_KEY = 'emigration' -- used for state change hooks and persistence

local function get_default_state()
    return {
        enabled=false,
        last_cycle_tick=0
    }
end

state = state or get_default_state()

function isEnabled()
    return state.enabled
end

local function persist_state()
    dfhack.persistent.saveSiteData(GLOBAL_KEY, state)
end

local TICKS_PER_MONTH = 33600
local TICKS_PER_YEAR = 12 * TICKS_PER_MONTH

function desireToStay(unit,method,civ_id)
    -- on a percentage scale
    local value = 100 - unit.status.current_soul.personality.stress / 5000
    if method == 'merchant' then
        if civ_id ~= unit.civ_id then value = value*2 end end
    if method == 'wild' then
        value = value*5 end
    return value
end

function desert(u,method,civ)
    u.following = nil
    local line = dfhack.units.getReadableName(u) .. " has "
    if method == 'merchant' then
        line = line.."joined the merchants"
        unit_link_utils.markUnitForEmigration(u, civ, false)
    else
        line = line.."abandoned the settlement in search of a better life."
        unit_link_utils.markUnitForEmigration(u, civ, true)
    end

    local hf = df.historical_figure.find(u.hist_figure_id)
    local fort_ent = df.global.plotinfo.main.fortress_entity
    local civ_ent = df.historical_entity.find(hf.civ_id)
    local newent_id = -1
    local newsite_id = -1

    unit_link_utils.removeUnitAssociations(u)
    unit_link_utils.removeHistFigFromEntity(hf, fort_ent)

    -- try to find a new entity for the unit to join
    for _,entity_link in ipairs(civ_ent.entity_links) do
        if entity_link.type == df.entity_entity_link_type.CHILD and entity_link.target ~= fort_ent.id then
            newent_id = entity_link.target
            break
        end
    end

    if newent_id > -1 then
        -- try to find a new site for the unit to join
        for _,site_link in ipairs(df.global.world.entities.all[hf.civ_id].site_links) do
            local site_id = df.global.plotinfo.site_id
            if site_link.type == df.entity_site_link_type.Claim and site_link.target ~= site_id then
                newsite_id = site_link.target
                break
            end
        end
        local newent = df.historical_entity.find(newent_id)
        unit_link_utils.addHistFigToSite(hf, newsite_id, newent)
    end
    print(dfhack.df2console(line))
    dfhack.gui.showAnnouncement(line, COLOR_WHITE)
end

-- walk_groups: the walkable groups from which the unit can leave
function canLeave(unit, walk_groups)
    if not unit.status.current_soul then
        return false
    end

    return dfhack.units.isActive(unit) and
        dfhack.units.isCitizen(unit) and
        not dfhack.units.getNoblePositions(unit) and
        unit_link_utils.isFreeInWalkGroups(unit, walk_groups) and
        unit.military.squad_id == -1 and
        not dfhack.units.isBaby(unit) and
        not dfhack.units.isChild(unit)
end

function checkForDeserters(method,civ_id,walk_groups)
    local allUnits = df.global.world.units.active
    for i=#allUnits-1,0,-1 do   -- search list in reverse
        local u = allUnits[i]
        if canLeave(u, walk_groups) and math.random(100) > desireToStay(u,method,civ_id) then
            desert(u,method,civ_id)
        end
    end
end

function checkmigrationnow()
    local edge_groups = unit_link_utils.getEdgeWalkGroups()
    local surface_edge_groups = unit_link_utils.getEdgeWalkGroups(true)
    local merchants = {} --as:df.unit[]
    local allUnits = df.global.world.units.active
    for i=0, #allUnits-1 do
        local unit = allUnits[i]
        if dfhack.units.isSane(unit)
        and dfhack.units.isActive(unit)
        and not dfhack.units.isOpposedToLife(unit)
        and not unit.flags1.tame
        and unit_link_utils.isFreeInWalkGroups(unit, surface_edge_groups)
        then
            if unit.flags1.merchant then table.insert(merchants, unit) end
        end
    end

    for _, merchant in ipairs(merchants) do
        -- emigrants must be able to reach the merchant
        local merchant_group = dfhack.maps.getWalkableGroup(merchant.pos)
        checkForDeserters('merchant', merchant.civ_id, {[merchant_group]=true})
        edge_groups[merchant_group] = nil -- dwarves who can reach merchants do not leave alone
    end
    checkForDeserters('wild', df.global.plotinfo.main.fortress_entity.entity_links[0].target, edge_groups)

    state.last_cycle_tick = dfhack.world.ReadCurrentTick() + TICKS_PER_YEAR * dfhack.world.ReadCurrentYear()
end

function event_loop()
    if not state.enabled then return end

    if df.global.world.reindex_pathfinding then
        -- e.g. a door was locked while paused: the walkable groups are out of date until the game runs again
        dfhack.timeout(1, 'ticks', event_loop)
        return
    end

    local current_tick = dfhack.world.ReadCurrentTick() + TICKS_PER_YEAR * dfhack.world.ReadCurrentYear()
    if current_tick - state.last_cycle_tick < TICKS_PER_MONTH then
        local timeout_ticks = state.last_cycle_tick - current_tick + TICKS_PER_MONTH
        dfhack.timeout(timeout_ticks, 'ticks', event_loop)
    else
        checkmigrationnow()
        persist_state()
        dfhack.timeout(1, 'months', event_loop)
    end
end

dfhack.onStateChange[GLOBAL_KEY] = function(sc)
    if sc == SC_MAP_UNLOADED then
        state.enabled = false
        return
    end

    if sc ~= SC_MAP_LOADED or df.global.gamemode ~= df.game_mode.DWARF then
        return
    end

    state = get_default_state()
    utils.assign(state, dfhack.persistent.getSiteData(GLOBAL_KEY, state))

    event_loop()
end

if dfhack_flags.module then
    return
end

if df.global.gamemode ~= df.game_mode.DWARF or not dfhack.isMapLoaded() then
    dfhack.printerr('emigration needs a loaded fortress map to work')
    return
end

local args = {...}
if dfhack_flags and dfhack_flags.enable then
    args = {dfhack_flags.enable_state and 'enable' or 'disable'}
end

if args[1] == "enable" then
    state.enabled = true
elseif args[1] == "disable" then
    state.enabled = false
elseif args[1] == "nobles" then
    table.remove(args, 1)
    nobles.run(args)
else
    print('emigration is ' .. (state.enabled and 'enabled' or 'not enabled'))
    return
end

event_loop()
persist_state()
