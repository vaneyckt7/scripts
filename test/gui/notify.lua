config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')

local ADVENTURER_ID = 1000000

local party_pets = df.global.adventure.interactions.party_pets

local function with_units(fn)
    local active = df.global.world.units.active
    local activities = df.global.world.activities.all
    local names = {}

    local function add_unit(name, histfig_id)
        local unit = df.unit:new()
        unit.id = ADVENTURER_ID + #names
        unit.hist_figure_id = histfig_id or -1
        table.insert(names, name)
        active:insert('#', unit)
        return unit
    end

    local function name_of(unit) return names[unit.id - ADVENTURER_ID + 1] end

    local function add_conflict(unit1, unit2, conflict_level)
        local activity = df.activity_entry:new()
        activity.id = 1000000 + unit2.id
        local event = df.activity_event_conflictst:new()
        activity.events:insert('#', event)
        for i, unit in ipairs{unit1, unit2} do
            event.sides:insert('#', {new=true, id=i})
            local side = event.sides[i-1]
            side.unit_ids:insert('#', unit.id)
            side.enemies:insert('#', {new=true, id=3-i, conflict_level=conflict_level})
            unit.activities:insert('#', activity.id)
        end
        activities:insert('#', activity)
    end

    local num_active, num_activities, num_pets = #active, #activities, #party_pets
    local adventurer = add_unit('adventurer')
    return dfhack.with_finalize(function()
        while #active > num_active do
            active[#active-1]:delete()
            active:erase(#active-1)
        end
        while #activities > num_activities do
            local activity = activities[#activities-1]
            activity.events[0]:delete()
            activity:delete()
            activities:erase(#activities-1)
        end
        party_pets:resize(num_pets)
    end, function()
        mock.patch({
            {dfhack.world, 'getAdventurer', function() return adventurer end},
            {dfhack.units, 'isActive', function(unit) return name_of(unit) ~= nil and name_of(unit) ~= 'departed' end},
            {dfhack.units, 'isKilled', function(unit) return name_of(unit) == 'corpse' end},
            {dfhack.units, 'isHidden', function(unit) return name_of(unit) == 'ambusher' end},
            {dfhack.units, 'isDanger', function(unit) return name_of(unit) == 'demon' end},
            {dfhack.units, 'getPosition', function(unit) return name_of(unit) ~= 'off the map' and name_of(unit) or nil end},
            {dfhack.units, 'getReadableName', name_of},
            {dfhack.maps, 'getTileFlags', function(name) return {hidden=false, pile=name ~= 'unseen'} end},
        }, function() fn(adventurer, add_unit, add_conflict) end)
    end)
end

function test.creatures_in_sight()
    local creatures_adv = notifications.NOTIFICATIONS_BY_NAME.creatures_adv
    with_units(function(adventurer, add_unit, add_conflict)
        expect.nil_(creatures_adv.adv_fn())

        local companion = add_unit('companion')
        companion.relationship_ids.GroupLeader = adventurer.id
        party_pets:insert('#', add_unit('pet of the companion', ADVENTURER_ID).hist_figure_id)
        add_unit('pet of the adventurer').relationship_ids.PetOwner = adventurer.id
        add_unit('unseen')
        add_unit('off the map')
        add_unit('departed')
        add_unit('corpse')
        add_unit('ambusher')
        add_unit('cat')
        add_unit('king', 5)
        add_conflict(adventurer, add_unit('sparring partner'), df.conflict_level.Training)
        add_conflict(companion, add_unit('wolf'), df.conflict_level.NoQuarter)
        add_unit('demon')

        expect.eq('5 in sight: wolf; demon; king; cat; sparring partner', creatures_adv.adv_fn())
    end)
end

function test.zoomed_creature_is_first()
    local creatures_adv = notifications.NOTIFICATIONS_BY_NAME.creatures_adv
    with_units(function(_, add_unit)
        add_unit('cat')
        local dog = add_unit('dog')
        expect.eq('2 in sight: dog; cat', creatures_adv.adv_fn(dog.id))
    end)
end

function test.click_updates_text()
    local function text(state) return 'state ' .. tostring(state) end
    local notification = {name='test', fn=text, on_click=function() return 7 end}
    mock.patch({
        {notifications, 'NOTIFICATIONS_BY_IDX', {notification}},
        {notifications.config.data, 'test', {enabled=true}},
    }, function()
        local overlay = reqscript('gui/notify').AdvNotifyOverlay{}
        overlay:click(notification, false)
        expect.eq('state 7', overlay.subviews.list:getChoices()[1].text)
    end)
end
