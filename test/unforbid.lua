config.mode = 'fortress'
config.target = 'unforbid'

local itemtools = reqscript('item')

local function find_item(is_held)
    local wgroups = itemtools.citizenWalkabilityGroups()
    for _, item in ipairs(df.global.world.items.other.IN_PLAY) do
        local held = dfhack.items.getOuterContainerRef(item).type == df.specific_ref_type.UNIT
        if held == is_held and not item.flags.forbid and item.wear < 2 and itemtools.fastReachable(item, wgroups) then
            return item
        end
    end
end

-- returns whether unforbid changed the item, which is forbidden for this check, while the units function returns the value
local function unforbids_item(item, units_fn, value)
    local forbidden = {}
    for _, it in ipairs(df.global.world.items.other.IN_PLAY) do
        if it.flags.forbid then table.insert(forbidden, it) end
    end
    item.flags.forbid = true
    return dfhack.with_finalize(function()
        item.flags.forbid = false
        for _, it in ipairs(forbidden) do it.flags.forbid = true end
    end, function()
        mock.patch(dfhack.units, units_fn, mock.func(value), function()
            dfhack.run_script('unforbid', 'all', '--no-siege', '--quiet')
        end)
        return not item.flags.forbid
    end)
end

function test.no_siege_skips_when_invaders_are_on_the_map()
    expect.false_(unforbids_item(find_item(false), 'isInvader', true))
end

function test.no_siege_unforbids_without_invaders()
    expect.true_(unforbids_item(find_item(false), 'isInvader', false))
end

function test.skips_items_held_by_foreigners()
    local item = find_item(true)
    expect.false_(unforbids_item(item, 'isFortControlled', false))
    expect.true_(unforbids_item(item, 'isFortControlled', true))
    local flags = dfhack.items.getOuterContainerRef(item).object.flags1
    dfhack.with_finalize(function() flags.chained = false end, function()
        flags.chained = true
        expect.true_(unforbids_item(item, 'isFortControlled', false), 'chained prisoner')
    end)
end
