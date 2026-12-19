config.mode = 'fortress'
config.target = 'forbid'

local function forbidden_ids()
    local ids, unforbidden = {}, 0
    for _, item in ipairs(df.global.world.items.other.IN_PLAY) do
        if item.flags.forbid then ids[item.id] = true else unforbidden = unforbidden + 1 end
    end
    return ids, unforbidden
end

function test.no_command_lists()
    local list_output, list_status = dfhack.run_command_silent('forbid', 'list')
    expect.eq(CR_OK, list_status)
    expect.ne('', list_output)
    local output, status = dfhack.run_command_silent('forbid')
    expect.eq(CR_OK, status)
    expect.eq(list_output, output)
end

function test.unknown_command()
    expect.error_match('Unknown command: foo', curry(dfhack.run_script, 'forbid', 'foo'))
    expect.error_match('Unknown command: foo', curry(dfhack.run_script, 'forbid', 'foo', 'rock'))
end

-- puts back the forbid flags from forbidden_ids() and returns the items that had changed
local function restore(before)
    local changed = {}
    for _, item in ipairs(df.global.world.items.other.IN_PLAY) do
        local was = before[item.id] or false
        if item.flags.forbid ~= was then
            item.flags.forbid = was
            table.insert(changed, item)
        end
    end
    return changed
end

function test.help_forbids_nothing()
    local before, unforbidden = forbidden_ids()
    expect.lt(0, unforbidden, 'needs an item that is not forbidden')
    dfhack.run_command_silent('forbid', 'all', '-h')
    expect.eq(0, #restore(before))
end

function test.extra_words_are_an_error()
    local before = forbidden_ids()
    expect.error_match('Unknown argument: rock', curry(dfhack.run_script, 'forbid', 'all', 'rock'))
    expect.eq(0, #restore(before), 'forbid all rock changed items')
end

-- ids of the items built into a building, as opposed to items kept in one, such as a cage in a cage trap
local function building_part_ids()
    local ids = {}
    for _, bld in ipairs(df.global.world.buildings.all) do
        if df.building_actual:is_instance(bld) then
            for _, ci in ipairs(bld.contained_items) do
                if ci.use_mode == df.building_item_role_type.PERM then ids[ci.item.id] = true end
            end
        end
    end
    return ids
end

function test.all_skips_buildings_and_constructions()
    local before, parts = forbidden_ids(), building_part_ids()
    dfhack.run_command_silent('forbid', 'all')
    local loose, owned, artifacts, kept, fixed = 0, 0, 0, 0, 0
    for _, item in ipairs(restore(before)) do
        if item.flags.construction or parts[item.id] then fixed = fixed + 1
        elseif item.flags.in_building then kept = kept + 1
        elseif item.flags.artifact then artifacts = artifacts + 1
        elseif item.flags.owned then owned = owned + 1
        else loose = loose + 1 end
    end
    expect.lt(0, loose, 'forbid all forbade no loose item')
    expect.lt(0, owned, 'forbid all forbade no owned item')
    expect.lt(0, artifacts, 'forbid all forbade no artifact')
    expect.lt(0, kept, 'forbid all forbade no item kept in a building')
    expect.eq(0, fixed)
end

function test.unreachable_forbids_only_unreachable_items()
    local itemlib = reqscript('item')
    local before, parts = forbidden_ids(), building_part_ids()
    dfhack.run_command_silent('forbid', 'unreachable')
    local cgroups = itemlib.citizenWalkabilityGroups()
    local reachable, unreachable, fixed = 0, 0, 0
    for _, item in ipairs(restore(before)) do
        if itemlib.fastReachable(item, cgroups) then reachable = reachable + 1 else unreachable = unreachable + 1 end
        if parts[item.id] then fixed = fixed + 1 end
    end
    expect.lt(0, unreachable, 'forbid unreachable forbade nothing')
    expect.eq(0, reachable)
    expect.eq(0, fixed, 'forbid unreachable forbade a building part')
end

-- the CI save has no unreachable owned item or artifact, so this flags two for the length of the test
function test.unreachable_forbids_owned_items_but_not_artifacts()
    local before = forbidden_ids()
    dfhack.run_command_silent('forbid', 'unreachable')
    local changed = restore(before)
    expect.lt(1, #changed, 'needs two items that forbid unreachable forbids')
    local owned, artifact = changed[1], changed[2]
    if not artifact then return end
    local was_owned, was_artifact = owned.flags.owned, artifact.flags.artifact
    dfhack.with_finalize(function()
        owned.flags.owned, artifact.flags.artifact = was_owned, was_artifact
        restore(before)
    end, function()
        owned.flags.owned, artifact.flags.artifact = true, true
        dfhack.run_command_silent('forbid', 'unreachable')
        expect.true_(owned.flags.forbid, 'forbid unreachable skipped an owned item')
        expect.false_(artifact.flags.forbid, 'forbid unreachable forbade an artifact')
    end)
end

function test.list_counts_building_parts()
    local _, items = reqscript('item').execute('count', {}, {artifact=true, owned=true, in_building=true}, true)
    local part
    for _, item in ipairs(items) do
        if item.flags.in_building and not item.flags.forbid then part = item break end
    end
    expect.ne(nil, part, 'needs a building part that is not forbidden')
    if not part then return end
    local function listed()
        return tonumber(dfhack.run_command_silent('forbid', 'list'):match('^(%d+)%s+items matched'))
    end
    local count = listed()
    part.flags.forbid = true
    dfhack.with_finalize(function() part.flags.forbid = false end, function()
        expect.eq(count + 1, listed())
    end)
end
