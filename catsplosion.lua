--@module = true

local utils = require('utils')

local world = df.global.world

local TICKS_PER_DAY = 1200
local TICKS_PER_YEAR = 403200
ADVENTURE_TICKS_PER_TICK = 144

-- When the mother is off the map, DF ignores the timer. Once a day, at about tick 410 of 1200, it goes through that day's
-- births list instead and runs the births that match the due date on the mother's historical figure. A birth on the map
-- does not take her off the list, so a mother who gives birth and leaves the map before that tick gives birth again.
-- ticks: calendar ticks until the birth. If that is a day or more, the birth moves to just after DF has read the list of
-- its day, so that she gives birth exactly once, on or off the map.
function set_pregnancy_timer(unit, ticks)
    if ticks >= TICKS_PER_DAY then
        ticks = ticks + 411 - (df.global.cur_year_tick + ticks) % TICKS_PER_DAY
    end
    -- in adventure mode the timer counts adventure ticks
    -- shortcut: DF does not convert the timer when the player changes mode, so set it again after a change
    unit.pregnancy_timer = dfhack.world.isAdventureMode() and ticks * ADVENTURE_TICKS_PER_TICK or ticks
    local hf = df.historical_figure.find(unit.hist_figure_id)
    if not hf then return end
    hf.info = hf.info or df.historical_figure_info:new()
    if not hf.info.wounds then
        hf.info.wounds = df.body_profilest:new()
        hf.info.wounds.status:resize(#dfhack.units.getCasteRaw(hf.race, hf.caste).body_info.body_parts)
    end
    local due = df.global.cur_year_tick + ticks
    hf.info.wounds.childbirth_year = df.global.cur_year + due // TICKS_PER_YEAR
    hf.info.wounds.childbirth_tick = due % TICKS_PER_YEAR
    local births = world.daily_events.births[hf.info.wounds.childbirth_tick // TICKS_PER_DAY]
    if hf.nemesis_id >= 0 and not utils.linear_index(births, hf.nemesis_id) then
        births:insert('#', hf.nemesis_id)
    end
end

if dfhack_flags.module then
    return
end

if not dfhack.isWorldLoaded() then
    qerror('World not loaded.')
end

local args = {...}
local list_only = false
local creatures = {}

if #args > 0 then
    for _, arg in pairs(args) do
        if arg == 'list' then
            list_only = true
        else
            creatures[arg:upper()] = true
        end
    end
else
    creatures.CAT = true
end

local total = 0
local total_changed = 0
local total_created = 0

local males = {} --as:df.unit[][]
local females = {} --as:df.unit[][]

for _, unit in pairs(world.units.active) do
    if not dfhack.units.isActive(unit) or
        dfhack.units.isDead(unit) or
        dfhack.units.isBaby(unit) or
        dfhack.units.isChild(unit)
    then
        goto continue
    end
    local id = world.raws.creatures.all[unit.race].creature_id
    males[id] = males[id] or {}
    females[id] = females[id] or {}
    table.insert((dfhack.units.isFemale(unit) and females or males)[id], unit)
    ::continue::
end

if list_only then
    print("Type                   Male # Female #")
    -- sort IDs alphabetically
    local ids = {} --as:string[]
    for id in pairs(males) do
        table.insert(ids, id)
    end
    table.sort(ids)
    for _, id in pairs(ids) do
        print(("%22s %6d %8d"):format(id, #males[id], #females[id]))
    end
    return
end

for id in pairs(creatures) do
    local female_list = females[id] or {}
    total = total + #female_list
    for _, female in pairs(female_list) do
        if female.pregnancy_timer ~= 0 then
            set_pregnancy_timer(female, math.random(1, 100))
            total_changed = total_changed + 1
        elseif not female.pregnancy_genes then
            local preg = df.unit_genes:new()
            preg.appearance:assign(female.appearance.genes.appearance)
            preg.colors:assign(female.appearance.genes.colors)
            female.pregnancy_genes = preg
            set_pregnancy_timer(female, math.random(1, 100))
            female.pregnancy_caste = female.caste  -- To handle female only species
            total_created = total_created + 1
        end
    end
end

if total_changed ~= 0 then
    print(("%d pregnancies accelerated."):format(total_changed))
end
if total_created ~= 0 then
    print(("%d pregnancies created."):format(total_created))
end
if total == 0 then
    qerror("No creatures matched.")
end
print(("Total creatures checked: %d"):format(total))
