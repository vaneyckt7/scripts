config.target = 'quickfort'

local dig = reqscript('internal/quickfort/dig')
local quickfort_set = reqscript('internal/quickfort/set')
local warmdamp = require('plugins.dig')

-- applies the cell text to a mocked tile (a stone wall by default) and returns its auto dig mode, blueprint mode, priority,
-- and the warm and damp marks that were added, e.g. 'wd' for both
local function apply(text, opts)
    opts = opts or {}
    local block = {
        flags={},
        block_events={{
            getType=function() return df.block_square_event_type.designation_priority end,
            priority={[5]={[5]=2000}},
        }},
    }
    return dfhack.with_temp_object(df.tile_designation:new(), function(flags)
        return dfhack.with_temp_object(df.tile_occupancy:new(), function(occupancy)
            flags.hidden = opts.hidden or false
            if opts.dig_before or opts.auto_before then flags.dig = df.tile_dig_designation.Default end
            flags.smooth = opts.smooth_before and 1 or 0
            occupancy.dig_auto = opts.auto_before or false
            occupancy.dig_marked = opts.blueprint_before or false
            local ctx = {
                marker=opts.marker or {},
                priority=6,
                stats={invalid_keys={value=0}},
                bounds={is_on_map=function() return true end, is_on_map_edge=function() return false end},
                transform_fn=function(pos) return pos end,
            }
            local marks = ''
            mock.patch({
                {warmdamp, 'addTileWarmDig', function() marks = marks .. 'w' end},
                {warmdamp, 'addTileDampDig', function() marks = marks .. 'd' end},
                {dfhack.maps, 'getTileFlags', function() return flags, occupancy end},
                {dfhack.maps, 'getTileType', mock.func(opts.tiletype or df.tiletype.StoneWall)},
                {dfhack.maps, 'getTileBlock', mock.func(block)},
                {dfhack.job, 'checkDesignationsNow', mock.func()},
            }, function()
                dig[opts.undo and 'do_undo' or 'do_run'](0, {[5]={[5]={cell='A1', text=text}}}, ctx)
            end)
            expect.eq(0, ctx.stats.invalid_keys.value, text)
            return occupancy.dig_auto, occupancy.dig_marked, block.block_events[1].priority[5][5], marks
        end)
    end)
end

function test.auto_marker()
    expect.false_(apply('d'))
    expect.true_(apply('mad'))
    expect.true_(apply('ma3'))
    expect.true_(apply('mbmamwmdd'))
    expect.true_(apply('d', {marker={auto=true}}))
end

function test.auto_marker_applies_to_every_dig_type()
    for _, text in ipairs{'h', 'u', 'j', 'i', 'r'} do
        expect.true_(apply('ma' .. text), text)
        expect.true_(apply(text, {marker={auto=true}}), text)
    end
end

function test.auto_marker_ignored_without_dig_designation()
    expect.false_(apply('mas'))
    expect.false_(apply('maoh'))
end

function test.auto_marker_ignored_on_trees_shrubs_and_constructions()
    expect.false_(apply('mad', {tiletype=df.tiletype.TreeTrunkPillar}))
    expect.false_(apply('map', {tiletype=df.tiletype.Shrub}))
    expect.false_(apply('man', {tiletype=df.tiletype.ConstructedFloor}))
end

function test.auto_marker_does_not_reveal_hidden_tiles()
    for _, name in ipairs{'StoneWall', 'StoneFloor1', 'TreeTrunkPillar', 'Shrub', 'ConstructedFloor'} do
        expect.true_(apply('mad', {tiletype=df.tiletype[name], hidden=true}), name)
    end
end

function test.auto_marker_is_replaced()
    expect.false_(apply('d', {auto_before=true}))
    expect.false_(apply('i', {auto_before=true}))
    expect.false_(apply('x', {auto_before=true}))
    expect.false_(apply('d', {auto_before=true, undo=true}))
end

function test.auto_marker_survives_unrelated_changes()
    expect.true_(apply('oh', {auto_before=true}))
    expect.true_(apply('M', {auto_before=true}))
    -- nothing to chop, gather, or remove on a wall
    for _, text in ipairs{'t', 'p', 'z'} do
        expect.true_(apply(text, {auto_before=true}), text)
        expect.true_(apply(text, {auto_before=true, undo=true}), 'undo ' .. text)
        expect.false_(apply(text, {marker={auto=true}, dig_before=true}), 'auto ' .. text)
    end
    -- smoothing and carving do not change the dig designation
    for text, tiletype in pairs{s='StoneWall', e='StoneFloorSmooth', F='StoneWallSmoothLRUD', trackN='StoneFloor1'} do
        expect.true_(apply(text, {auto_before=true, tiletype=df.tiletype[tiletype]}), text)
        expect.true_(apply(text, {auto_before=true, undo=true, tiletype=df.tiletype[tiletype]}), 'undo ' .. text)
    end
end

function test.auto_marker_on_tile_designated_for_smoothing()
    expect.true_(apply('mad', {smooth_before=true}))
    expect.false_(apply('d', {auto_before=true, smooth_before=true}))
    expect.false_(apply('mad', {auto_before=true, smooth_before=true, undo=true}))
end

function test.blueprint_mode_and_priority_survive_unrelated_changes()
    for _, text in ipairs{'t', 'p', 'z', 'oh'} do
        local _, blueprint, priority = apply(text, {dig_before=true, blueprint_before=true})
        expect.true_(blueprint, text)
        expect.eq(2000, priority, text)
    end
end

function test.undo_keeps_blueprint_mode_and_priority_of_remaining_designation()
    for _, text in ipairs{'s', 'd'} do
        local _, blueprint, priority = apply(text, {dig_before=true, blueprint_before=true, smooth_before=true, undo=true})
        expect.true_(blueprint, text)
        expect.eq(2000, priority, text)
    end
end

function test.blueprint_mode_priority_and_marks_are_set()
    local function check(text, marker, expected_marks)
        local _, blueprint, priority, marks = apply(text, {marker=marker})
        expect.true_(blueprint, text)
        expect.eq(5000, priority, text)
        expect.eq(expected_marks, marks, text)
    end
    check('mbmw3', {}, 'w')
    check('mbmdd3', {}, 'd')
    check('d3', {blueprint=true, warm=true}, 'w')
    check('d3', {blueprint=true, damp=true}, 'd')
    check('mbs3', {warm=true, damp=true}, '')
    mock.patch(quickfort_set, 'get_setting', mock.func(true), function() check('d3', {}, '') end)
end

function test.warm_and_damp_marks_only_added_by_dig_codes()
    local marker = {warm=true, damp=true}
    local function get_marks(text, undo)
        return (select(4, apply(text, {marker=marker, dig_before=true, smooth_before=true, undo=undo})))
    end
    expect.eq('wd', get_marks('d'))
    expect.eq('', get_marks('d', true), 'undo')
    for _, text in ipairs{'t', 's', 'oh', 'M'} do
        expect.eq('', get_marks(text), text)
    end
end
