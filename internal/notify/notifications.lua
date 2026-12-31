--@module = true

local dlg = require('gui.dialogs')
local gui = require('gui')
local json = require('json')
local utils = require('utils')
local list_agreements = reqscript('list-agreements')
local necronomicon = reqscript('necronomicon')
local repeat_util = require('repeat-util')
local stuck_squad = reqscript('fix/stuck-squad')
local warn_stranded = reqscript('warn-stranded')

-- may be nil if the autolabor plugin binary is not loaded
local ok, autolabor_plugin = pcall(require, 'plugins.autolabor')
if not ok or not autolabor_plugin.autolabor_getStarvingJobs then
    autolabor_plugin = nil
end

-- may be nil if the pathable plugin binary is not loaded
local pathable_plugin
ok, pathable_plugin = pcall(require, 'plugins.pathable')
if not ok or not pathable_plugin.getDepotAccessibleByAnimals then
    pathable_plugin = nil
end

local CONFIG_FILE = 'dfhack-config/notify.json'

local buildings = df.global.world.buildings
local caravans = df.global.plotinfo.caravans
local items = df.global.world.items
local units = df.global.world.units

-- TODO: Add a proper API and UI for notification configuration
-- this is global so one can use `:lua reqscript('internal/notify/notifications').save_time_threshold_mins=X` to change the threshold to X mins.
save_time_threshold_mins = save_time_threshold_mins or 15
-- the idle_citizens notification appears when at least this percentage of the adult citizens is idle
idle_threshold_percent = idle_threshold_percent or 50

function for_iter(vec, match_fn, action_fn, reverse)
    local offset = type(vec) == 'table' and 1 or 0
    local idx1 = reverse and #vec-1+offset or offset
    local idx2 = reverse and offset or #vec-1+offset
    local step = reverse and -1 or 1
    for idx=idx1,idx2,step do
        local elem = vec[idx]
        if match_fn(elem) then
            if action_fn(elem) then return end
        end
    end
end

local function get_active_depot()
    for _, bld in ipairs(buildings.other.TRADE_DEPOT) do
        if bld:getBuildStage() == bld:getMaxBuildStage() and
            (#bld.jobs == 0 or bld.jobs[0].job_type ~= df.job_type.DestroyBuilding) and
            #bld.contained_items > 0 and not bld.contained_items[0].item.flags.forbid
        then
            return bld
        end
    end
end

local TICKS_PER_YEAR = 403200
-- how much of an 'improve trade' result still counts in each year after it
local IMPROVED_TRADE_SHARES = {1, 1, 1, 2/3, 1/2, 1/4}

-- the game's own sum: above 0, this civilization's caravans bring a wagon even to a fort without nobles
local function get_improved_trade(civ)
    local plotinfo = df.global.plotinfo
    local total = 0
    for _, state in ipairs(civ.relations.diplomacy.state) do
        if state.group_id ~= plotinfo.civ_id and state.group_id ~= plotinfo.group_id then goto next_state end
        for _, event_id in ipairs(state.historic_events) do
            local event = df.history_event.find(event_id)
            local made = df.history_event_topicagreement_madest:is_instance(event)
            if (made or df.history_event_topicagreement_rejectedst:is_instance(event)) and
                event.topic == df.meeting_topic.ImproveTrade
            then
                local negotiation = df.intrigue.find(event_id)
                negotiation = negotiation and negotiation.negotiation_result
                local magnitude = negotiation and negotiation.result_magnitude or 0
                -- the game counts 1 when an agreement has no positive, or a rejection no negative, magnitude
                if magnitude == 0 or made ~= (magnitude > 0) then magnitude = 1 end
                local ticks = (df.global.cur_year - event.year) * TICKS_PER_YEAR + df.global.cur_year_tick - event.seconds
                local years = ticks // TICKS_PER_YEAR
                total = total + math.modf(magnitude * (IMPROVED_TRADE_SHARES[years + 1] or 0))
            end
        end
        ::next_state::
    end
    return total
end

local function is_title_holder_here(assignment)
    local hf = assignment and df.historical_figure.find(assignment.histfig)
    local unit = hf and df.unit.find(hf.unit_id)
    return unit and dfhack.units.isActive(unit)
end

-- true for a metropolis where the monarch lives, and for a fort whose own baron (or count or duke) lives there
local function is_wagon_title_holder_here(civ)
    local plotinfo = df.global.plotinfo
    local assignments = civ.positions.assignments
    local _, monarch = utils.linear_index(civ.positions.own, 1, 'precedence')
    if monarch and plotinfo.fortress_rank >= 5 then
        local _, assignment = utils.linear_index(assignments, monarch.id, 'position_id')
        if is_title_holder_here(assignment) then return true end
    end
    local _, link = utils.linear_index(civ.site_links, plotinfo.site_id, 'target')
    if not link then return false end
    local _, assignment = utils.linear_index(assignments, link.position_profile_id, 'id')
    local _, title = utils.linear_index(civ.positions.own, assignment and assignment.position_id, 'id')
    return title and title.land_holder > 0 and is_title_holder_here(assignment)
end

-- the game plans the caravans of a season on its first day; they bring wagons for a title holder,
-- or after a messenger improved trade with their civilization
local function are_wagons_coming()
    local civ = df.historical_entity.find(df.global.plotinfo.civ_id)
    local has_title_holder = civ and is_wagon_title_holder_here(civ)
    for _, event in ipairs(df.global.timed_events) do
        if event.type == df.timed_event_type.Caravan then
            local animals = event.entity.resources.animals
            -- elves have no wagons, goblins have nothing to pull them
            if #animals.wagon_races > 0 and #animals.wagon_puller_races > 0 and
                (has_title_holder or get_improved_trade(event.entity) > 0)
            then
                return true
            end
        end
    end
    return false
end

-- finding the path is too slow for every update, so the result is kept until the next week
-- (a season starts with a new week)
local wagon_access_cache = {}

local function is_wagon_path_blocked(depot)
    local cache = wagon_access_cache
    local week = (df.global.cur_year * TICKS_PER_YEAR + df.global.cur_year_tick) // 8400
    if cache.week ~= week or cache.depot_id ~= depot.id then
        -- true clears the map edge tiles of earlier calls, which may be from another fort, but it visits every tile
        -- wagons can reach (50 ms or more); false stops at the first map edge tile
        cache.blocked = not pathable_plugin.getDepotAccessibleByWagons(not cache.edge_tiles_cleared)
        cache.week, cache.depot_id, cache.edge_tiles_cleared = week, depot.id, true
    end
    return cache.blocked
end

-- shortcut: the pathable plugin checks all depots, so a second depot with a path (even a planned one) hides the warning,
-- until the plugin can check a single depot
local function get_depot_access_warning()
    local depot = pathable_plugin and get_active_depot()
    if not depot then return end
    if not pathable_plugin.getDepotAccessibleByAnimals() then
        return {{text='merchants cannot reach the depot', pen=COLOR_LIGHTRED}}
    end
    if are_wagons_coming() and is_wagon_path_blocked(depot) then
        return {{text='wagons cannot reach the depot', pen=COLOR_YELLOW}}
    end
end

local function zoom_to_depot()
    local bld = get_active_depot()
    if bld then
        dfhack.gui.revealInDwarfmodeMap(
            xyz2pos(bld.centerx, bld.centery, bld.z), true, true)
    end
end

local function is_adv_unhidden(unit)
    local flags = dfhack.maps.getTileFlags(dfhack.units.getPosition(unit))
    return flags and not flags.hidden and flags.pile
end

local function for_agitated_creature(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            dfhack.units.isAgitated(unit)
    end, fn, reverse)
end

local function for_invader(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            dfhack.units.isInvader(unit) and
            not dfhack.units.isHidden(unit)
    end, fn, reverse)
end

local function for_hostile(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            not dfhack.units.isInvader(unit) and
            not dfhack.units.isFortControlled(unit) and
            not dfhack.units.isHidden(unit) and
            not dfhack.units.isAgitated(unit) and
            dfhack.units.isDanger(unit)
    end, fn, reverse)
end

local function is_in_dire_need(unit)
    return unit.counters2.hunger_timer > 75000 or
        unit.counters2.thirst_timer > 50000 or
        unit.counters2.sleepiness_timer > 150000
end

local function for_starving(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            dfhack.units.isSane(unit) and
            dfhack.units.isFortControlled(unit) and
            is_in_dire_need(unit)
    end, fn, reverse)
end

local function for_moody(fn, reverse)
    for_iter(dfhack.units.getCitizens(true), function(unit)
        local job = unit.job.current_job
        return job and df.job_type_class[df.job_type.attrs[job.job_type].type] == 'StrangeMood'
    end, fn, reverse)
end

local function is_stealer(unit)
    local casteFlags = dfhack.units.getCasteRaw(unit).flags
    if casteFlags.CURIOUS_BEAST_EATER or
        casteFlags.CURIOUS_BEAST_GUZZLER or
        casteFlags.CURIOUS_BEAST_ITEM
    then
        return true
    end
end

local function for_nuisance(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            (is_stealer(unit) or dfhack.units.isMischievous(unit)) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            not dfhack.units.isHidden(unit) and
            not dfhack.units.isFortControlled(unit) and
            not dfhack.units.isInvader(unit) and
            not dfhack.units.isAgitated(unit) and
            not dfhack.units.isDanger(unit)
    end, fn, reverse)
end

local function for_wildlife(fn, reverse)
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            dfhack.units.isWildlife(unit) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            not dfhack.units.isHidden(unit) and
            not dfhack.units.isDanger(unit) and
            not is_stealer(unit) and
            not dfhack.units.isMischievous(unit) and
            not dfhack.units.isVisitor(unit)
    end, fn, reverse)
end

local function for_wildlife_adv(fn, reverse)
    local adv_id = dfhack.world.getAdventurer().id
    for_iter(units.active, function(unit)
        return not dfhack.units.isDead(unit) and
            dfhack.units.isActive(unit) and
            dfhack.units.isWildlife(unit) and
            not unit.flags1.caged and
            not unit.flags1.chained and
            not dfhack.units.isHidden(unit) and
            unit.relationship_ids.GroupLeader ~= adv_id and
            unit.relationship_ids.PetOwner ~= adv_id and
            is_adv_unhidden(unit)
    end, fn, reverse)
end

local function for_injured(fn, reverse)
    for_iter(dfhack.units.getCitizens(true), function(unit)
        return unit.health and unit.health.flags.needs_healthcare
    end, fn, reverse)
end

-- the fort's inside is the set of burrows chosen in gui/civ-alert, which always uses the second alert in the list
local function get_inside_burrows()
    local alerts = df.global.plotinfo.alerts.list
    local burrows = {}
    if #alerts < 2 then return burrows end
    for _, id in ipairs(alerts[1].burrows) do
        table.insert(burrows, df.burrow.find(id)) -- no-op if the burrow no longer exists
    end
    return burrows
end

local function for_outside_fort(fn, reverse)
    local burrows = get_inside_burrows()
    for_iter(dfhack.units.getCitizens(), function(unit)
        local pos = xyz2pos(dfhack.units.getPosition(unit))
        for _, burrow in ipairs(burrows) do
            if dfhack.burrows.isAssignedTile(burrow, pos) then return false end
        end
        return true
    end, fn, reverse)
end

local function is_under_attack()
    for _, for_fn in ipairs{for_invader, for_hostile, for_agitated_creature} do
        local found = false
        for_fn(function() found = true return true end)
        if found then return true end
    end
    return false
end

local function is_idle(unit)
    return dfhack.units.isAdult(unit) and
        dfhack.units.isJobAvailable(unit) and
        -- isJobAvailable misses soldiers on a scheduled squad order (who have a military profession until it ends)
        -- and soldiers who train on their own
        not df.profession.attrs[unit.profession].military and
        #unit.individual_drills == 0 and
        unit.counters.unconscious <= 0 and
        -- tantruming, depressed and oblivious citizens take no jobs
        unit.counters.soldier_mood == df.soldier_mood_type.None and
        -- new migrants take no jobs for a while after they arrive
        not dfhack.units.getMiscTrait(unit, df.misc_trait_type.Migrant)
end

local function for_idle(fn, reverse)
    for_iter(dfhack.units.getCitizens(true), is_idle, fn, reverse)
end

local function get_idle_message()
    local num_idle, num_adults = 0, 0
    for_iter(dfhack.units.getCitizens(true), dfhack.units.isAdult, function(unit)
        num_adults = num_adults + 1
        if is_idle(unit) then num_idle = num_idle + 1 end
    end)
    if num_idle > 0 and num_idle * 100 >= num_adults * idle_threshold_percent then
        return ('%d of %d adult citizen%s idle'):format(num_idle, num_adults, num_adults == 1 and '' or 's')
    end
end

local function for_labor_conflict(fn, reverse)
    for_iter(dfhack.units.getCitizens(true), function(unit)
        local labors = unit.status.labors
        local num_conflicting = (labors.MINE and 1 or 0) + (labors.CUTWOOD and 1 or 0) + (labors.HUNT and 1 or 0)
        return num_conflicting > 1 or num_conflicting == 1 and unit.military.squad_id ~= -1
    end, fn, reverse)
end

local function is_displayed(item)
    return df.building_display_furniturest:is_instance(dfhack.items.getHolderBuilding(item))
end

-- don't give away ambushers, units that have not arrived yet, or undiscovered areas
local function is_item_visible(item)
    local ref = dfhack.items.getOuterContainerRef(item)
    if ref.type == df.specific_ref_type.UNIT and
        (not dfhack.units.isActive(ref.object) or dfhack.units.isHidden(ref.object))
    then
        return false
    end
    local x, y, z = dfhack.items.getPosition(item)
    return x and dfhack.maps.isTileVisible(x, y, z)
end

-- reading thousands of books and other tools can take 50 ms, so only look for new books once a day
local necromancy_book_cache = {}

local function get_necromancy_book_ids()
    local year, day = dfhack.world.ReadCurrentYear(), dfhack.world.ReadCurrentTick() // 1200
    if necromancy_book_cache.year ~= year or necromancy_book_cache.day ~= day then
        local ids = {}
        for _, vec in ipairs{items.other.BOOK, items.other.TOOL} do
            for _, item in ipairs(vec) do
                if #item.improvements > 0 and #select(2, necronomicon.get_book_interactions(item)) > 0 then
                    table.insert(ids, item.id)
                end
            end
        end
        necromancy_book_cache = {year=year, day=day, ids=ids}
    end
    return necromancy_book_cache.ids
end

local function for_necromancy_book(fn, reverse)
    local books = {}
    for _, id in ipairs(get_necromancy_book_ids()) do
        -- unlike df.item.find, this skips books that have left the map; inserting nil is a no-op
        table.insert(books, (utils.binsearch(items.other.IN_PLAY, id, 'id')))
    end
    for_iter(books, function(item)
        return not item.flags.forbid and
            not item.flags.trader and
            not item.flags.garbage_collect and
            not is_displayed(item) and
            is_item_visible(item)
    end, fn, reverse)
end

function count_units(for_fn, which)
    local count = 0
    for_fn(function() count = count + 1 end)
    if count > 0 then
        return ('%d %s%s'):format(
            count,
            which,
            count == 1 and '' or 's'
        )
    end
end

local function has_functional_hospital(site)
    for _,loc in ipairs(site.buildings) do
        if not df.abstract_building_hospitalst:is_instance(loc) or loc.flags.DOES_NOT_EXIST then
            goto continue
        end
        local diag, bone, surg = false, false, false
        for _,occ in ipairs(loc.occupations) do
            if df.unit.find(occ.unit_id) then
                if occ.type == df.occupation_type.DOCTOR or occ.type == df.occupation_type.DIAGNOSTICIAN then
                    diag = true
                end
                if occ.type == df.occupation_type.DOCTOR or occ.type == df.occupation_type.BONE_DOCTOR then
                    bone = true
                end
                if occ.type == df.occupation_type.DOCTOR or occ.type == df.occupation_type.SURGEON then
                    surg = true
                end
            end
        end
        if diag and bone and surg then
            return true
        end
        ::continue::
    end
end

local function injured_units(for_fn, which)
    local message = count_units(for_fn, which)
    if message then
        if not has_functional_hospital(dfhack.world.getCurrentSite()) then
            message = message .. '; no functional hospital!'
        end
        return message
    end
end

local function summarize_units(for_fn)
    local counts = {}
    for_fn(function(unit)
        local names = dfhack.units.getCasteRaw(unit).caste_name
        local record = ensure_key(counts, names[0], {count=0, plural=names[1]})
        record.count = record.count + 1
    end)
    if not next(counts) then return end
    local strs = {}
    for singular,record in pairs(counts) do
        table.insert(strs, ('%d %s'):format(record.count, record.count > 1 and record.plural or singular))
    end
    return ('Wildlife: %s'):format(table.concat(strs, ', '))
end

-- get_position is only needed if for_fn does not iterate over units
function zoom_to_next(for_fn, state, reverse, get_position)
    get_position = get_position or dfhack.units.getPosition
    local first_found, ret
    for_fn(function(unit)
        if not first_found then
            first_found = unit
        end
        if not state then
            dfhack.gui.revealInDwarfmodeMap(
                xyz2pos(get_position(unit)), true, true)
            ret = unit.id
            return true
        elseif unit.id == state then
            state = nil
        end
    end, reverse)
    if ret then return ret end
    if first_found then
        dfhack.gui.revealInDwarfmodeMap(
            xyz2pos(get_position(first_found)), true, true)
        return first_found.id
    end
end

local function get_stranded_message()
    local count = #warn_stranded.getStrandedGroups()
    if count > 0 then
        return ('%d group%s of citizens %s stranded'):format(
            count,
            count == 1 and '' or 's',
            count == 1 and 'is' or 'are'
        )
    end
end

local function get_blood()
    return dfhack.world.getAdventurer().body.blood_count
end

local function get_max_blood()
    return dfhack.world.getAdventurer().body.blood_max
end

local function get_max_breath()
    local adventurer = dfhack.world.getAdventurer()
    local toughness = dfhack.units.getPhysicalAttrValue(adventurer, df.physical_attribute_type.TOUGHNESS)
    local endurance = dfhack.units.getPhysicalAttrValue(adventurer, df.physical_attribute_type.ENDURANCE)
    local base_ticks = 200

    return math.floor((endurance + toughness) / 4) + base_ticks
end

local function get_breath()
    return get_max_breath() - dfhack.world.getAdventurer().counters.suffocation
end

local function get_bar(get_fn, get_max_fn, text, color)
    if get_fn() < get_max_fn() then
        local label_text = {}
        table.insert(label_text, {text=text, pen=color, width=6})

        local bar_width = 16
        local percentage = get_fn() / get_max_fn()
        local barstop = math.floor((bar_width * percentage) + 0.5)
        for idx = 0, bar_width-1 do
            local bar_color = color
            local char = 219
            if idx >= barstop then
                -- offset it to the hollow graphic
                bar_color = COLOR_DARKGRAY
                char = 177
            end
            table.insert(label_text, {width=1, tile={ch=char, fg=bar_color}})
        end
        return label_text
    end
    return nil
end

local function get_save_alert()
    local mins_since_save = dfhack.persistent.getUnsavedSeconds()//60
    local pen = COLOR_LIGHTCYAN
    if mins_since_save < save_time_threshold_mins then return end
    if mins_since_save >= 4*save_time_threshold_mins then
        pen = COLOR_LIGHTRED
    elseif mins_since_save >= 2*save_time_threshold_mins then
        pen = COLOR_YELLOW
    end
    return {
        {text='Last save: ', pen=COLOR_WHITE},
        {text=dfhack.formatInt(mins_since_save) ..' mins ago', pen=pen},
    }
end

local function save_popup()
    local mins_since_save = dfhack.persistent.getUnsavedSeconds()//60
    local message = 'It has been ' .. dfhack.formatInt(mins_since_save) .. ' minutes since your last save.'
    if dfhack.world.isFortressMode() then
        message = message .. '\n\nWould you like to save now? (Note: You can also close this reminder and save manually)'
        dlg.showYesNoPrompt('Save now?', message, nil, function() dfhack.run_script('quicksave') end)
    else
        message = message .. '\n\nClose this popup to open the options menu and select "Save and continue playing"'
        dlg.showMessage('Save reminder', message, COLOR_WHITE, function() gui.simulateInput(dfhack.gui.getDFViewscreen(true), 'OPTIONS') end)
    end
end

---@return df.unit.id[]
local function _get_active_unit_ids_with_missing_nemesis_records()
    local list = {}
    for _, unit in ipairs(units.active) do
        local ref = dfhack.units.getGeneralRef(unit, df.general_ref_type.IS_NEMESIS)
        if ref then
            local nrec = ref:getNemesis()
            if nrec == nil then
                table.insert(list, unit.id)
            end
        end
    end
    return list
end

---@generic T
---@param vector `T`[]         # a df vector or array, or a Lua list (not tested yet).
---@param field string?        # nil, or the field name to sort on.
---@param comparator fun(a:T, b:T):integer|nil
---     # an optional comparator that returns -1,0,1 per utils.compare_* .
---     # nil falls back to utils.compare or utils.compare_field.
---     # if a comparator is given, the field parameter is ignored.
---@return boolean
local function verify_vector_is_sorted(vector, field, comparator)
    assert(type(vector) == 'table' or utils.is_container(vector))
    assert(type(field) == 'string' or field == nil)
    assert(type(comparator) == 'function' or comparator == nil)
    comparator = comparator or utils.compare_field(field)
    local lo, hi
    if type(vector) == 'table' then
        lo, hi = 1, #vector
    else
        lo, hi = 0, #vector-1
    end
    local sorted = true
    for i = lo, hi-1 do
        if comparator(vector[i], vector[i+1]) ~= -1 then
            sorted = false
            break
        end
    end
    return sorted
end

local Cache_nemesis_all = defclass(Cache_nemesis_all, nil)  -- singleton, don't need to instantiate.
Cache_nemesis_all.ATTRS{}

function Cache_nemesis_all:invalidate()
    self.ATTRS.cached_on_year = -1
end

---@param force boolean?  # true to force updating the cached data
function Cache_nemesis_all:populate(force)
    local recheck_after = (self.ATTRS.cached_on_tick or 0) + 1200
    if  force ~= true
        and dfhack.world.ReadCurrentYear() == self.ATTRS.cached_on_year
        and dfhack.world.ReadCurrentTick() < recheck_after
        and self.ATTRS.nemesis_all_length  == #df.global.world.nemesis.all
        and self.ATTRS.units_active_length == #df.global.world.units.active
    then
        return
    end
    self.ATTRS.cached_on_year = dfhack.world.ReadCurrentYear()
    self.ATTRS.cached_on_tick = dfhack.world.ReadCurrentTick()
    self.ATTRS.nemesis_all_length = #df.global.world.nemesis.all
    self.ATTRS.units_active_length = #df.global.world.units.active
    self.ATTRS.nemesis_all_is_sorted = verify_vector_is_sorted(df.global.world.nemesis.all, 'id')
    self.ATTRS.affected_unit_ids = _get_active_unit_ids_with_missing_nemesis_records()
end

function Cache_nemesis_all:init()
    self:invalidate()
end

---@return boolean
function Cache_nemesis_all:is_sorted()
    self:populate()
    return self.ATTRS.nemesis_all_is_sorted
end

---@return df.unit[]
function Cache_nemesis_all:get_affected_unit_ids()
    self:populate()
    return self.ATTRS.affected_unit_ids
end

-- migrant waves, caravans, and diplomats are deferred while an announced
-- (siege), underway (active) invasion from a non-layer-linked civ exists
local function invasion_defers_arrivals(invasion)
    if not invasion.flags.active or not invasion.flags.siege then
        return false
    end
    if invasion.civ_id < 0 then return false end
    local entity = df.historical_entity.find(invasion.civ_id)
    if not entity or not entity.entity_raw then return false end
    return not entity.entity_raw.flags[df.entity_raw_flags.LAYER_LINKED]
end

local stuck_invasion_cache = {
    year = -1,
    tick = -1,
    stuck = {},
}

local function invalidate_stuck_invasion_cache()
    stuck_invasion_cache.year = -1
    stuck_invasion_cache.tick = -1
    stuck_invasion_cache.stuck = {}
end

-- detect announced invasions whose units are all stuck off the map. units
-- that are on the map but merely hidden from the player (e.g. ambushers)
-- are not inactive, so they correctly suppress this notification. the scan
-- is throttled since world.units.all can be large.
local function scan_stuck_invasions()
    local year = dfhack.world.ReadCurrentYear()
    local tick = dfhack.world.ReadCurrentTick()
    if year == stuck_invasion_cache.year and tick < stuck_invasion_cache.tick + 200 then
        return stuck_invasion_cache.stuck
    end
    invalidate_stuck_invasion_cache()
    stuck_invasion_cache.year = year
    stuck_invasion_cache.tick = tick
    local blocking = {}
    for _, invasion in ipairs(df.global.plotinfo.invasions.list) do
        if invasion_defers_arrivals(invasion) then
            blocking[invasion.id] = true
        end
    end
    if next(blocking) then
        local inv_has_onmap = {}
        for _, unit in ipairs(df.global.world.units.all) do
            if unit.invasion_id >= 0 and blocking[unit.invasion_id] and
                not unit.flags1.inactive and not unit.flags1.dead
            then
                inv_has_onmap[unit.invasion_id] = true
            end
        end
        for invasion_id in pairs(blocking) do
            if not inv_has_onmap[invasion_id] then
                table.insert(stuck_invasion_cache.stuck, invasion_id)
            end
        end
    end
    return stuck_invasion_cache.stuck
end

-- the order of this list controls the order the notifications will appear in the overlay
NOTIFICATIONS_BY_IDX = {
    {
        name='missing_nemesis',
        desc='Reports missing nemesis records, indicating savegame corruption.',
        default=true,
        fn = function()
            if not Cache_nemesis_all:is_sorted() then
                return { {
                    pen = COLOR_LIGHTRED,
                    text = 'nemesis vector not sorted'
                } }
            end
            local count = df.global.nemesis_next_id - #df.global.world.nemesis.all
            if count == 0 then return end
            return { {
                pen = #Cache_nemesis_all:get_affected_unit_ids() > 0
                    and COLOR_LIGHTRED or COLOR_YELLOW,
                text = ('missing %d nemesis record%s'):format(count, count == 1 and '' or 's')
            } }
        end,
        on_click=function()
            if not Cache_nemesis_all:is_sorted() then
                local message =
                    'This save game is corrupt.\n\nThe world.nemesis.global vector\n' ..
                    'of this savegame is not sorted.\n\nSome attempts to lookup the\n' ..
                    'nemesis record for a unit or\nhistorical figure will fail.\n\n' ..
                    'This should be reported to\nBay 12 Games as a bug.\n'
                dlg.showMessage('nemesis vector not sorted', message, COLOR_RED)
                return
            end
            local list = Cache_nemesis_all:get_affected_unit_ids()
            local message = {
                { pen = COLOR_RED,   text = 'This save game may be corrupt.' }, NEWLINE,
                NEWLINE,
                { pen = COLOR_WHITE, text = 'This save game contains units which are missing' }, NEWLINE,
                { pen = COLOR_WHITE, text = 'their assigned nemesis records.' }, NEWLINE,
                NEWLINE,
                { pen = COLOR_WHITE, text = 'Missing nemesis records have been known to cause' }, NEWLINE,
                { pen = COLOR_WHITE, text = 'crashes during game save and when retiring forts.' }, NEWLINE,
                NEWLINE,
                { pen = COLOR_WHITE, text = 'Units with missing nemesis records will' }, NEWLINE,
                { pen = #list > 0 and COLOR_RED or COLOR_WHITE,
                                     text = 'permanently disappear' },
                { pen = COLOR_WHITE, text =                      ' if they leave the map or' }, NEWLINE,
                { pen = COLOR_WHITE, text = 'if the fort is retired.' }, NEWLINE,
                NEWLINE,
            }
            if #list > 0 then
                table.insert(message, { pen = COLOR_RED,
                    text = 'These units on the map are missing their nemesis records:' })
                table.insert(message, NEWLINE)
                for _, unit_id in ipairs(list) do
                    local unit = df.unit.find(unit_id)
                    local text = unit and dfhack.units.getReadableName(unit)
                        or "missing unit for unit id " .. unit_id
                    if #text > 55 then text = dfhack.units.getReadableName(unit, true); end
                    table.insert(message, { pen = COLOR_LIGHTRED, text = text })
                    table.insert(message, NEWLINE)
                end
            else
                table.insert(message, { pen = COLOR_YELLOW,
                    text = 'No units on the map are missing their nemesis records.' })
                table.insert(message, NEWLINE)
            end
            dlg.showMessage((#list > 0 and 'Units on the map are' or 'This world is')
                .. ' missing nemesis records', message, COLOR_WHITE)
        end,
    },
    {
        name='stuck_squad',
        desc='Notifies when a squad is stuck on the world map.',
        default=true,
        dwarf_fn=function()
            local stuck_armies, outbound_army, returning_army = stuck_squad.scan_fort_armies()
            if #stuck_armies == 0 then return end
            if repeat_util.isScheduled('control-panel/fix/stuck-squad') and (outbound_army or returning_army) then
                return
            end
            return ('%d squad%s need%s rescue'):format(
                #stuck_armies,
                #stuck_armies == 1 and '' or 's',
                #stuck_armies == 1 and 's' or ''
            )
        end,
        on_click=function()
            local message = 'A squad is lost on the world map and needs rescue!\n\n' ..
                'Please send a messenger to a holding or a squad out on a mission\n' ..
                'that will return to the fort (e.g. a Demand one-time tribute mission,\n' ..
                'but not a Conquer and occupy mission). They will rescue the stuck\n' ..
                'squad on their way home.'
            if not repeat_util.isScheduled('control-panel/fix/stuck-squad') then
                message = message .. '\n\n' ..
                    'Please enable fix/stuck-squad in the DFHack control panel to enable\n'..
                    'missions to rescue stuck squads.'
            end
            dlg.showMessage('Rescue stuck squads', message, COLOR_WHITE)
        end,
    },
    {
        name='stuck_invasion',
        desc='Notifies when an invasion is stuck off the map, blocking migrants and caravans.',
        default=true,
        dwarf_fn=function()
            local stuck = scan_stuck_invasions()
            if #stuck == 0 then return end
            local text = #stuck == 1 and 'stuck invasion blocking arrivals'
                or ('%d stuck invasions blocking arrivals'):format(#stuck)
            return {{pen=COLOR_LIGHTRED, text=text}}
        end,
        on_click=function()
            local message =
                'An invasion is stuck: all of its remaining units are trapped off\n' ..
                'the edge of the map and cannot enter or leave. Since the invasion\n' ..
                'cannot end, the game keeps deferring migrant waves, caravans, and\n' ..
                'diplomats, and your fort will stop receiving them.\n\n' ..
                'Running fix/retrieve-units retrieves units that are stuck off the\n' ..
                'map so that the invasion can be fought and resolved.\n\n' ..
                'Would you like to run fix/retrieve-units now?'
            dlg.showYesNoPrompt('Stuck invasion blocking arrivals', message, COLOR_WHITE,
                function()
                    dfhack.run_command('fix/retrieve-units')
                    invalidate_stuck_invasion_cache()
                end)
        end,
    },
    {
        name='auto_train',
        desc='Notifies when there are no squads set up for training',
        default=true,
        dwarf_fn=function()
            local at = reqscript('autotraining')
            if (at.isEnabled() and at.checkSquads() == nil) then
                return {{text="autotraining: no squads selected",pen=COLOR_LIGHTRED}}
            end
        end,
        on_click=function()
            local message =
            "You have no squads selected for training.\n"..
            "You should have a squad set up to be constantly training with about 8 units needed for training.\n"..
            "Then you can select that squad for training in the config.\n\nWould you like to open the config? Alternatively, simply close this popup to go create a squad."
            dlg.showYesNoPrompt('Training Squads not configured', message, COLOR_WHITE, function () dfhack.run_command('gui/autotraining') end)
        end,
    },
    {
        name='traders_ready',
        desc='Notifies when traders are ready to trade at the depot.',
        default=true,
        dwarf_fn=function()
            if #caravans == 0 then return end
            local num_ready = 0
            for _, car in ipairs(caravans) do
                if car.trade_state ~= df.caravan_state.T_trade_state.AtDepot then
                    goto skip
                end
                local car_civ = car.entity
                for _, unit in ipairs(df.global.world.units.active) do
                    if unit.civ_id ~= car_civ or not dfhack.units.isMerchant(unit) then
                        goto continue
                    end
                    for _, inv_item in ipairs(unit.inventory) do
                        if inv_item.item.flags.trader then
                            goto skip
                        end
                    end
                    ::continue::
                end
                num_ready = num_ready + 1
                ::skip::
            end
            if num_ready > 0 then
                return ('%d trader%s %s ready to trade'):format(
                    num_ready,
                    num_ready == 1 and '' or 's',
                    num_ready == 1 and 'is' or 'are'
                )
            end
        end,
        on_click=zoom_to_depot,
    },
    {
        name='depot_access',
        desc='Warns when merchants, or wagons of a coming caravan, have no path to your trade depot.',
        default=true,
        dwarf_fn=get_depot_access_warning,
        on_click=function()
            wagon_access_cache = {} -- check again, in case the player just cleared the path
            zoom_to_depot()
        end,
    },
    {
        name='mandates_expiring',
        desc='Notifies when a production mandate is within 1 month of expiring.',
        default=true,
        dwarf_fn=function()
            local count = 0
            for _, mandate in ipairs(df.global.world.mandates.all) do
                if mandate.mode == df.mandate_type.Make and
                    mandate.timeout_limit - mandate.timeout_counter < 2500
                then
                    count = count + 1
                end
            end
            if count > 0 then
                return ('%d production mandate%s near deadline'):format(
                    count,
                    count == 1 and '' or 's'
                )
            end
        end,
        on_click=function()
            gui.simulateInput(dfhack.gui.getDFViewscreen(), 'D_NOBLES')
        end,
    },
    {
        name='petitions_agreed',
        desc='Notifies when you have agreed to build (but have not yet built) a guildhall or temple.',
        default=true,
        dwarf_fn=function()
            local t_agr, g_agr = list_agreements.get_fort_agreements(true)
            local sum = #t_agr + #g_agr
            if sum > 0 then
                return ('%d petition%s outstanding'):format(
                    sum, sum == 1 and '' or 's')
            end
        end,
        on_click=function() dfhack.run_script('gui/petitions') end,
    },
    {
        name='moody_status',
        desc='Describes the status of the current moody dwarf: gathering materials, working, or stuck',
        default=true,
        dwarf_fn=function()
            local message
            for_moody(function(unit)
                local job = unit.job.current_job
                local bld = dfhack.job.getHolder(job)
                if not bld then
                    if dfhack.buildings.findAtTile(unit.path.dest) then
                        message = 'moody dwarf is claiming a workshop'
                    else
                        message = {{text='moody dwarf can\'t find needed workshop!', pen=COLOR_LIGHTRED}}
                    end
                elseif job.flags.fetching or job.flags.bringing or
                    unit.path.goal == df.unit_path_goal.None
                then
                    message = 'moody dwarf is gathering items'
                elseif job.flags.working then
                    message = 'moody dwarf is working'
                else
                    message = {{text='moody dwarf can\'t find needed item!', pen=COLOR_LIGHTRED}}
                end
                return true
            end)
            return message
        end,
        on_click=curry(zoom_to_next, for_moody),
    },
    {
        name='warn_starving',
        desc='Reports units that are dangerously hungry, thirsty, or drowsy.',
        default=true,
        dwarf_fn=curry(count_units, for_starving, 'starving, dehydrated, or drowsy unit'),
        on_click=curry(zoom_to_next, for_starving),
    },
    {
        name='agitated_count',
        desc='Notifies when there are agitated animals on the map.',
        default=true,
        dwarf_fn=curry(count_units, for_agitated_creature, 'agitated animal'),
        on_click=curry(zoom_to_next, for_agitated_creature),
    },
    {
        name='invader_count',
        desc='Notifies when there are active invaders on the map.',
        default=true,
        dwarf_fn=curry(count_units, for_invader, 'invader'),
        on_click=curry(zoom_to_next, for_invader),
    },
    {
        name='hostile_count',
        desc='Notifies when there are non-invader hostiles (e.g. megabeasts) on the map.',
        default=true,
        dwarf_fn=curry(count_units, for_hostile, 'hostile'),
        on_click=curry(zoom_to_next, for_hostile),
    },
    {
        name='outside_fort',
        desc='Counts your people outside the gui/civ-alert burrows while enemies are on the map.',
        default=false,
        dwarf_fn=function()
            if not is_under_attack() then return end
            local count = 0
            for_outside_fort(function() count = count + 1 end)
            if count > 0 then
                return ('%d %s outside the fort'):format(count, count == 1 and 'person' or 'people')
            end
        end,
        on_click=curry(zoom_to_next, for_outside_fort),
    },
    {
        name='warn_nuisance',
        desc='Notifies when thieving or mischievous creatures are on the map.',
        default=true,
        dwarf_fn=curry(count_units, for_nuisance, 'thieving or mischievous creature'),
        on_click=curry(zoom_to_next, for_nuisance),
    },
    {
        name='warn_stranded',
        desc='Notifies when units are stranded from the main group.',
        default=true,
        dwarf_fn=get_stranded_message,
        on_click=function() dfhack.run_script('warn-stranded') end,
    },
    {
        name='wildlife',
        desc='Gives a summary of visible wildlife on the map.',
        default=false,
        dwarf_fn=curry(summarize_units, for_wildlife),
        on_click=curry(zoom_to_next, for_wildlife),
    },
    {
        name='wildlife_adv',
        desc='Gives a summary of visible wildlife on the map.',
        default=false,
        adv_fn=curry(summarize_units, for_wildlife_adv),
        on_click=curry(zoom_to_next, for_wildlife_adv),
    },
    {
        name='injured',
        desc='Shows number of injured citizens and a warning if there is no functional hospital.',
        default=true,
        dwarf_fn=curry(injured_units, for_injured, 'injured citizen'),
        on_click=curry(zoom_to_next, for_injured),
    },
    {
        name='idle_citizens',
        desc='Notifies when many of your adult citizens have no job and are free to take one.',
        default=false,
        dwarf_fn=get_idle_message,
        on_click=curry(zoom_to_next, for_idle),
    },
    {
        name='labor_conflict',
        desc='Counts citizens with two or more of: mining, woodcutting, hunting, squad membership.',
        default=true,
        dwarf_fn=curry(count_units, for_labor_conflict, 'labor conflict'),
        on_click=curry(zoom_to_next, for_labor_conflict),
    },
    {
        name='necromancy_books',
        desc='Counts books with the secrets of life and death that are not forbidden or on display.',
        default=true,
        dwarf_fn=curry(count_units, for_necromancy_book, 'necromancy book'),
        on_click=function(state, reverse)
            return zoom_to_next(for_necromancy_book, state, reverse, dfhack.items.getPosition)
        end,
    },
    {
        name='labor_starvation',
        desc='Warns when job postings stay unclaimed for more than a day while labormanager (or monitor mode) is active.',
        default=true,
        dwarf_fn=function()
            if not autolabor_plugin then return end
            local count, job, ticks = autolabor_plugin.autolabor_getStarvingJobs()
            if count > 0 then
                local msg = ('task starvation: %d unclaimed job%s'):format(
                    count, count == 1 and '' or 's')
                if job then
                    msg = ('%s (oldest: %s, %d ticks)'):format(msg, job, ticks)
                end
                return {{text=msg, pen=COLOR_LIGHTRED}}
            end
        end,
        on_click=function()
            if not autolabor_plugin then return end
            local count, _, _, x, y, z = autolabor_plugin.autolabor_getStarvingJobs()
            if count > 0 and x then
                dfhack.gui.revealInDwarfmodeMap(xyz2pos(x, y, z), true)
            end
        end,
    },
    {
        name='suffocation_adv',
        desc='Shows a suffocation bar when you are drowning or breathless.',
        default=true,
        critical=true,
        adv_fn=curry(get_bar, get_breath, get_max_breath, "Air", COLOR_LIGHTCYAN),
        on_click=nil,
    },
    {
        name='bleeding_adv',
        desc='Shows a bleeding bar when you are losing blood.',
        default=true,
        critical=true,
        adv_fn=curry(get_bar, get_blood, get_max_blood, "Blood", COLOR_RED),
        on_click=nil,
    },
    {
        name='save-reminder',
        desc=('Shows a reminder if it has been more than %d minute%s since your last save.'):format(save_time_threshold_mins, save_time_threshold_mins == 1 and '' or 's'),
        default=true,
        fn=get_save_alert,
        on_click=save_popup,
    },
}

NOTIFICATIONS_BY_NAME = {}
for _, v in ipairs(NOTIFICATIONS_BY_IDX) do
    NOTIFICATIONS_BY_NAME[v.name] = v
end

local function get_config()
    local f = json.open(CONFIG_FILE)
    local updated = false
    if f.exists then
        -- remove unknown or out of date entries from the loaded config
        for k, v in pairs(f.data) do
            if not NOTIFICATIONS_BY_NAME[k] or NOTIFICATIONS_BY_NAME[k].version ~= v.version then
                updated = true
                f.data[k] = nil
            end
        end
    end
    for k, v in pairs(NOTIFICATIONS_BY_NAME) do
        if not f.data[k] or f.data[k].version ~= v.version then
            f.data[k] = {enabled=v.default, version=v.version}
            updated = true
        end
    end
    if updated then
        f:write()
    end
    return f
end

config = get_config()

dfhack.onStateChange['internal/notify/notifications'] = function(event)
    if event == SC_WORLD_LOADED or event == SC_WORLD_UNLOADED
        or event == SC_MAP_LOADED or event == SC_MAP_UNLOADED
    then
        Cache_nemesis_all:invalidate()
        invalidate_stuck_invasion_cache()
        wagon_access_cache = {}
        necromancy_book_cache = {}
    end
end
