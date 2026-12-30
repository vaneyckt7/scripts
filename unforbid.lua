-- Unforbid all items

local argparse = require('argparse')
local itemtools = reqscript('item')
local notifications = reqscript('internal/notify/notifications')

local function has_visible_invader()
    local found = false
    notifications.for_invader(function() found = true; return true end)
    return found
end

-- The game forbids the gear of merchants and invaders, so nobody fetches it when they die. Prisoners do not count, so that
-- they can be stripped. The outer container of what a caged one holds is the cage.
local function is_held_by_foreigner(item)
    local outer = dfhack.items.getOuterContainerRef(item)
    return outer.type == df.specific_ref_type.UNIT and not outer.object.flags1.chained and
        not dfhack.units.isFortControlled(outer.object)
end

local function unforbid_all(include_unreachable, quiet, include_worn)
    local p
    if quiet then p=function(s) return end; else p=function(s) return print(s) end; end
    p('Unforbidding all items...')

    local wgroups = itemtools.citizenWalkabilityGroups()
    local count = 0
    for _, item in pairs(df.global.world.items.other.IN_PLAY) do
        if item.flags.forbid then
            if not include_unreachable and not itemtools.fastReachable(item, wgroups) then
                p(('  unreachable: %s (skipping)'):format(item))
                goto skipitem
            end

            if is_held_by_foreigner(item) then
                p(('  held by a foreigner: %s (skipping)'):format(item))
                goto skipitem
            end

            if ((not include_worn) and item.wear >= 2) then
                p(('  worn: %s (skipping)'):format(item))
                goto skipitem
            end

            p(('  unforbid: %s'):format(item))
            item.flags.forbid = false
            count = count + 1

            ::skipitem::
        end
    end

    p(('%d items unforbidden'):format(count))
end

-- let the common --help parameter work, even though it's undocumented
local options, args = {
    help = false,
    no_siege = false,
    quiet = false,
    include_unreachable = false,
    include_worn = false
}, {...}

local positionals = argparse.processArgsGetopt(args, {
    { 'h', 'help', handler = function() options.help = true end },
    { 's', 'no-siege', handler = function() options.no_siege = true end },
    { 'q', 'quiet', handler = function() options.quiet = true end },
    { 'X', 'include-worn', handler = function() options.include_worn = true end},
    { 'u', 'include-unreachable', handler = function() options.include_unreachable = true end },
})

if positionals[1] == nil or positionals[1] == 'help' or options.help then
    print(dfhack.script_help())
    return
end

if positionals[1] == 'all' then
    if options.no_siege and has_visible_invader() then
        if not options.quiet then print('Invaders are on the map: not unforbidding any items') end
        return
    end
    unforbid_all(options.include_unreachable, options.quiet, options.include_worn)
end
