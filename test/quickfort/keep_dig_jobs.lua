config.mode = 'fortress'
config.target = 'quickfort'

local quickfort = reqscript('quickfort')
local quickfort_map = reqscript('internal/quickfort/map')
local utils = require('utils')

-- traffic, item, and toggle engraving codes
local OTHER_CODES = {'oh', 'on', 'ol', 'or', 'bc', 'bf', 'bm', 'bM', 'bd', 'bD', 'bh', 'bH', 'v'}

local function apply(pos, text, command)
    quickfort.apply_blueprint{mode='dig', data=text, pos=pos, command=command}
end

local function get_dig_job(pos)
    for _, job in utils.listpairs(df.global.world.jobs.list) do
        if df.job_type.attrs[job.job_type].is_designation and same_xyz(job.pos, pos) then return job end
    end
end

local function get_priority(pos)
    for _, event in ipairs(dfhack.maps.getTileBlock(pos).block_events) do
        if df.block_square_event_designation_priorityst:is_instance(event) then
            return event.priority[pos.x % 16][pos.y % 16]
        end
    end
end

-- calls fn with an item that lies on a floor, engraved for this test, where a channel can be designated, then puts all back
local function with_channel_tile(fn)
    local bounds = quickfort_map.MapBoundsChecker{}
    for _, item in ipairs(df.global.world.items.other.IN_PLAY) do
        local pos = xyz2pos(dfhack.items.getPosition(item))
        local flags, occupancy = dfhack.maps.getTileFlags(pos)
        local tiletype = dfhack.maps.getTileType(pos)
        local attrs = flags and df.tiletype.attrs[tiletype]
        if flags and item.flags.on_ground and not flags.hidden and flags.dig == 0 and flags.smooth == 0 and
            occupancy.building == 0 and attrs.shape == df.tiletype_shape.FLOOR and
            attrs.material ~= df.tiletype_material.CONSTRUCTION and not bounds:is_on_map_edge(pos) and not get_dig_job(pos)
        then
            local traffic, item_flags = flags.traffic, {}
            local block, engravings = dfhack.maps.getTileBlock(pos), df.global.world.event.engravings
            block.tiletype[pos.x % 16][pos.y % 16] = df.tiletype.StoneFloorSmooth
            engravings:insert('#', {new=true, pos=pos})
            for _, id in ipairs(block.items) do item_flags[id] = df.item.find(id).flags.whole end
            return dfhack.with_finalize(function()
                apply(pos, 'h', 'undo')
                local job = get_dig_job(pos)
                if job then dfhack.job.removeJob(job) end
                flags.dig, flags.traffic = 0, traffic
                engravings[#engravings-1]:delete()
                engravings:erase(#engravings-1)
                block.tiletype[pos.x % 16][pos.y % 16] = tiletype
                for id, whole in pairs(item_flags) do df.item.find(id).flags.whole = whole end
            end, curry(fn, pos, item, flags, occupancy))
        end
    end
    expect.fail('needs an item on a natural floor')
end

function test.other_codes_keep_designation()
    with_channel_tile(function(pos, item, flags, occupancy)
        apply(pos, 'mbh2')
        for _, code in ipairs(OTHER_CODES) do
            for _, command in ipairs{'run', 'undo'} do
                apply(pos, code, command)
                local desc = command .. ' ' .. code
                expect.eq(df.tile_dig_designation.Channel, flags.dig, desc)
                expect.true_(occupancy.dig_marked, desc)
                expect.eq(2000, get_priority(pos), desc)
                if code == 'or' then expect.eq(command == 'run' and 3 or 0, flags.traffic) end
                if code == 'bf' then expect.eq(command == 'run', item.flags.forbid) end
            end
        end
    end)
end

function test.other_codes_keep_job()
    with_channel_tile(function(pos, _, flags)
        apply(pos, 'h2')
        -- the game creates the job and clears the designation in its next unpaused tick; do the same here
        flags.dig = df.tile_dig_designation.No
        local job = dfhack.job.createLinked()
        job.job_type = df.job_type.DigChannel
        job.pos = pos
        for _, code in ipairs(OTHER_CODES) do
            for _, command in ipairs{'run', 'undo'} do
                apply(pos, code, command)
                expect.true_(get_dig_job(pos), command .. ' ' .. code)
                expect.eq(2000, get_priority(pos), command .. ' ' .. code)
            end
        end
        -- a new dig code still replaces the job
        apply(pos, 'h5')
        expect.nil_(get_dig_job(pos))
        expect.eq(df.tile_dig_designation.Channel, flags.dig)
        expect.eq(5000, get_priority(pos))
    end)
end
