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

function test.all_skips_buildings_and_constructions()
    local before = forbidden_ids()
    dfhack.run_command_silent('forbid', 'all')
    local loose, owned, fixed = 0, 0, 0
    for _, item in ipairs(restore(before)) do
        if item.flags.construction or item.flags.in_building then fixed = fixed + 1
        elseif item.flags.owned then owned = owned + 1
        else loose = loose + 1 end
    end
    expect.lt(0, loose, 'forbid all forbade no loose item')
    expect.lt(0, owned, 'forbid all forbade no owned item')
    expect.eq(0, fixed)
end

function test.unreachable_forbids_only_unreachable_items()
    local itemlib = reqscript('item')
    local before = forbidden_ids()
    dfhack.run_command_silent('forbid', 'unreachable')
    local cgroups = itemlib.citizenWalkabilityGroups()
    local reachable, unreachable = 0, 0
    for _, item in ipairs(restore(before)) do
        if itemlib.fastReachable(item, cgroups) then reachable = reachable + 1 else unreachable = unreachable + 1 end
    end
    expect.lt(0, unreachable, 'forbid unreachable forbade nothing')
    expect.eq(0, reachable)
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
