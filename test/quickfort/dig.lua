config.mode = 'fortress'
config.target = 'quickfort'

local quickfort = reqscript('quickfort')
local utils = require('utils')

local function get_priority(pos)
    for _, event in ipairs(dfhack.maps.getTileBlock(pos).block_events) do
        if df.block_square_event_designation_priorityst:is_instance(event) then
            return event.priority[pos.x % 16][pos.y % 16]
        end
    end
end

-- returns a visible tile of the tree that has the given shape, one level above the base of the tree
local function find_tile_above_base(plant, shape)
    local info, pos = plant.tree_info, plant.pos
    for x = pos.x - info.dim_x // 2, pos.x + info.dim_x // 2 do
        for y = pos.y - info.dim_y // 2, pos.y + info.dim_y // 2 do
            local tile = xyz2pos(x, y, pos.z + 1)
            local flags = dfhack.maps.getTileFlags(tile)
            if flags and not flags.hidden and dfhack.maps.getPlantAtTile(tile) == plant then
                local attrs = df.tiletype.attrs[dfhack.maps.getTileType(tile)]
                if attrs.material == df.tiletype_material.TREE and attrs.shape == shape then return tile end
            end
        end
    end
end

-- returns an unmarked tree, a trunk tile above its base, and a branch tile
local function find_tree()
    for _, plant in ipairs(df.global.world.plants.all) do
        if plant.tree_info and dfhack.designations.canMarkPlant(plant) then
            local trunk = find_tile_above_base(plant, df.tiletype_shape.WALL)
            local branch = find_tile_above_base(plant, df.tiletype_shape.BRANCH)
            if trunk and branch then return plant, trunk, branch end
        end
    end
end

local function add_job(pos, job_type)
    local job = df.job:new()
    job.job_type, job.pos = job_type, pos
    dfhack.job.linkIntoWorld(job, true)
    return job
end

local function has_job(pos, job_type)
    for _, job in utils.listpairs(df.global.world.jobs.list) do
        if job.job_type == job_type and same_xyz(job.pos, pos) then return true end
    end
    return false
end

function test.chop_and_remove_designations()
    local plant, trunk, branch = find_tree()
    if not plant then
        print('no tree to chop on this map, skipping')
        return
    end
    local base = xyz2pos(dfhack.designations.getPlantDesignationTile(plant))
    local trunk_flags, trunk_occupancy = dfhack.maps.getTileFlags(trunk)
    local function run(pos, data, command)
        quickfort.apply_blueprint{mode='dig', pos=pos, data=data, command=command}
    end

    dfhack.with_finalize(function()
        trunk_flags.dig = df.tile_dig_designation.No
        trunk_occupancy.building = df.tile_building_occ.None
        trunk_occupancy.dig_marked = false
        dfhack.designations.unmarkPlant(plant)
    end, function()
        run(branch, 't')
        expect.false_(dfhack.designations.isPlantMarked(plant), 'branches do not count')

        for _, priority in ipairs{2, 6} do
            -- the player can designate any trunk tile. that must not lead to a second job
            trunk_flags.dig = df.tile_dig_designation.Default
            trunk_occupancy.dig_marked = true
            run(trunk, 't' .. priority)
            expect.eq(df.tile_dig_designation.No, trunk_flags.dig)
            expect.false_(trunk_occupancy.dig_marked)
            expect.true_(dfhack.designations.isPlantMarked(plant))
            expect.eq(priority * 1000, get_priority(base))
        end
        -- gathering plants has nothing to do on a tree, so the chop designation keeps its priority
        run(base, 'p3')
        expect.true_(dfhack.designations.isPlantMarked(plant))
        expect.eq(6000, get_priority(base))

        trunk_flags.dig = df.tile_dig_designation.Default
        run(trunk, 't', 'undo')
        expect.eq(df.tile_dig_designation.No, trunk_flags.dig)
        expect.false_(dfhack.designations.isPlantMarked(plant))

        -- each cell covers the trunk tile, so its waiting job must be removed only once
        for _, pos in ipairs{trunk, base} do
            add_job(pos, df.job_type.FellTree)
            run(trunk, {[0]={[0]={[0]='t(2x1)', [1]='t(-2x1)'}}})
            expect.false_(has_job(pos, df.job_type.FellTree))
        end

        -- removing designations only affects the tiles in the blueprint, not the rest of the tree
        run(trunk, 'x')
        expect.true_(dfhack.designations.isPlantMarked(plant))
        run(base, 'x')
        expect.false_(dfhack.designations.isPlantMarked(plant))
        add_job(trunk, df.job_type.FellTree)
        run(trunk, 'p')
        expect.true_(has_job(trunk, df.job_type.FellTree), 'gathering plants has nothing to do here')

        -- a tile can have several waiting jobs, also under furniture
        add_job(trunk, df.job_type.CarveTrack)
        trunk_occupancy.building = df.tile_building_occ.Passable
        run(trunk, 'x')
        expect.false_(has_job(trunk, df.job_type.FellTree))
        expect.false_(has_job(trunk, df.job_type.CarveTrack))

        add_job(trunk, df.job_type.CarveTrack)
        run(trunk, 'on')
        expect.true_(has_job(trunk, df.job_type.CarveTrack), 'only removing designations cancels a track')
        local gather_flags = add_job(trunk, df.job_type.GatherPlants).specflag.gather_flags
        gather_flags.FROM_ZONE = true
        run(trunk, 'x')
        expect.true_(has_job(trunk, df.job_type.GatherPlants), 'jobs of gather zones are not designations')
        gather_flags.FROM_ZONE = false
        run(trunk, 'x')
        expect.false_(has_job(trunk, df.job_type.GatherPlants))
    end)
end
