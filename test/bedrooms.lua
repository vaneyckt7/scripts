config.mode = 'fortress'
config.target = 'bedrooms'

local function with_planned_bed(fn)
    local _, _, zmax = dfhack.maps.getTileSize()
    local pos = xyz2pos(20, 20, zmax - 1) -- open sky: a planned bed needs no floor
    local bed = dfhack.buildings.constructBuilding{type=df.building_type.Bed, pos=pos}
    dfhack.with_finalize(function()
        for _, zone in ipairs(dfhack.buildings.findCivzonesAt(pos) or {}) do dfhack.buildings.deconstruct(zone) end
        bed:setBuildStage(0) -- a bed that is not built yet is removed at once
        dfhack.buildings.deconstruct(bed)
    end, function()
        mock.patch(df.global, 'window_z', pos.z, function() fn(bed, pos) end)
    end)
end

function test.zones_planned_bed_once()
    with_planned_bed(function(bed, pos)
        dfhack.run_script('bedrooms', '-zq')
        dfhack.run_script('bedrooms', '-zq')
        local zones = dfhack.buildings.findCivzonesAt(pos)
        expect.eq(1, #zones, 'the second run must skip the zoned bed')
        expect.eq(df.civzone_type.Bedroom, zones[1].type)
        expect.true_(zones[1].spec_sub_flag.active)
        expect.eq(zones[1], bed.relations[0])
    end)
end

function test.skips_bed_marked_for_removal()
    with_planned_bed(function(bed, pos)
        bed:setBuildStage(bed:getMaxBuildStage())
        dfhack.buildings.deconstruct(bed)
        expect.true_(dfhack.buildings.markedForRemoval(bed))
        dfhack.run_script('bedrooms', '-zq')
        expect.nil_(dfhack.buildings.findCivzonesAt(pos))
    end)
end

function test.extra_word_shows_help_instead_of_zoning()
    with_planned_bed(function(_, pos)
        mock.patch(dfhack, 'script_help', mock.func('help text'), function()
            dfhack.run_script('bedrooms', '-zq', 'help')
        end)
        expect.nil_(dfhack.buildings.findCivzonesAt(pos))
    end)
end
