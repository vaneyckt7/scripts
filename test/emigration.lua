config.target = 'emigration'

local emigration = reqscript('emigration')
local unit_link_utils = reqscript('internal/emigration/unit-link-utils')

-- the walkable group of each tile is its z level
local function with_map(callback)
    mock.patch({
        {dfhack.maps, 'getTileSize', mock.func(48, 48, 10)},
        {dfhack.maps, 'getWalkableGroup', function(pos) return pos.z end},
        {unit_link_utils, 'df', {global={plotinfo={map_edge={
            surface_x={0, 47, 5, 5, 5, 0},
            surface_y={5, 5, 0, 47, 5, 6},
            surface_z={1, 2, 3, 4, 5, 0},
            layer_x={{0}, {47}}, layer_y={{5}, {5}}, layer_z={{6}, {7}},
        }}}}},
        {dfhack.units, 'isActive', mock.func(true)},
    }, callback)
end

local function make_unit(z, flags, civ_id)
    return {pos=xyz2pos(9, 9, z), flags1=flags or {}, civ_id=civ_id, status={current_soul={}}, military={squad_id=-1}}
end

function test.edge_walk_groups()
    with_map(function()
        -- 5 is not on the edge of the map, 0 is not walkable
        expect.table_eq({true, true, true, true, [6]=true, [7]=true}, unit_link_utils.getEdgeWalkGroups())
        expect.table_eq({true, true, true, true}, unit_link_utils.getEdgeWalkGroups(true))
    end)
end

function test.leave_only_if_free_in_walk_groups()
    with_map(function()
        mock.patch({
            {dfhack.units, 'isCitizen', mock.func(true)},
            {dfhack.units, 'getNoblePositions', mock.func()},
            {dfhack.units, 'isBaby', mock.func(false)},
            {dfhack.units, 'isChild', mock.func(false)},
        }, function()
            expect.true_(emigration.canLeave(make_unit(1), {true}))
            expect.false_(emigration.canLeave(make_unit(2), {true}))
            expect.false_(emigration.canLeave(make_unit(0), {true}))
            expect.false_(emigration.canLeave(make_unit(1, {caged=true}), {true}))
            expect.false_(emigration.canLeave(make_unit(1, {chained=true}), {true}))
        end)
    end)
end

local function check_migration(...)
    local check = mock.func()
    local units = {...}
    -- DF vectors start at index 0
    local active = setmetatable({}, {__index=function(_, i) return units[i+1] end, __len=function() return #units end})
    with_map(function()
        mock.patch({
            {dfhack.units, 'isSane', mock.func(true)},
            {dfhack.units, 'isOpposedToLife', mock.func(false)},
            {emigration, 'checkForDeserters', check},
            {emigration, 'state', {}},
            {emigration, 'df', {global={
                world={units={active=active}},
                plotinfo={main={fortress_entity={entity_links={[0]={target=7}}}}},
            }}},
        }, emigration.checkmigrationnow)
    end)
    return check.call_args
end

function test.leave_alone_from_any_edge()
    expect.table_eq({{'wild', 7, {true, true, true, true, [6]=true, [7]=true}}}, check_migration(make_unit(1)))
end

function test.leave_alone_only_if_no_merchant_is_reachable()
    expect.table_eq({{'merchant', 20, {[2]=true}}, {'wild', 7, {true, [3]=true, [4]=true, [6]=true, [7]=true}}},
        check_migration(make_unit(2, {merchant=true}, 20)))
end

function test.ignore_merchants_who_cannot_leave()
    -- 6 is only on the edge underground
    expect.table_eq({{'wild', 7, {true, true, true, true, [6]=true, [7]=true}}},
        check_migration(make_unit(5, {merchant=true}, 30), make_unit(6, {merchant=true}, 30)))
end

function test.wait_until_walk_groups_are_updated()
    local check, timeout = mock.func(), mock.func()
    mock.patch({
        {dfhack, 'timeout', timeout},
        {emigration, 'checkmigrationnow', check},
        {emigration, 'state', {enabled=true, last_cycle_tick=0}},
        {emigration, 'df', {global={world={reindex_pathfinding=true}}}},
    }, emigration.event_loop)
    expect.eq(0, check.call_count)
    expect.table_eq({{1, 'ticks', emigration.event_loop}}, timeout.call_args)
end
