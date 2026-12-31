config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')
local warn_stranded = reqscript('warn-stranded')

function test.stranded_reindex_cooldown()
    local groups, running_timer_id = {}, nil

    -- returns whether checking for stranded citizens asks DF to recompute the walkability map
    local function reindexes()
        df.global.world.reindex_pathfinding = false
        notifications.NOTIFICATIONS_BY_NAME.warn_stranded.dwarf_fn()
        return df.global.world.reindex_pathfinding
    end

    mock.patch({
        {notifications, 'reindex_cooldown_id', nil},
        {df.global.world, 'reindex_pathfinding', false},
        {warn_stranded, 'getStrandedGroups', function() return groups end},
        {dfhack, 'timeout', function() running_timer_id = 7 return running_timer_id end},
        {dfhack, 'timeout_active', function(id) return id and id == running_timer_id end},
    }, function()
        expect.false_(reindexes(), 'nobody is stranded')
        groups = {{}}
        expect.true_(reindexes())
        expect.false_(reindexes(), 'still in the cooldown')
        running_timer_id = nil
        expect.true_(reindexes(), 'the cooldown is over')
    end)
end
