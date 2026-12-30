config.target = 'quickfort'

local build = reqscript('internal/quickfort/build')
local building = reqscript('internal/quickfort/building')
local b = build.unit_test_hooks

local function get_plate_entry(props)
    local db_entry = {type=df.building_type.Trap, subtype=df.trap_type.PressurePlate, props={}}
    b.do_pressure_plate_props(db_entry, props)
    return db_entry.props.plate_info, db_entry.filters[1].quantity
end

function test.do_pressure_plate_props()
    local props = {water='true', creatures='6000-7000', citizens='true', single_use='true'}
    local plate_info, num_mechanisms = get_plate_entry(props)
    expect.table_eq({
        water_min=1, water_max=7, unit_min=6000, unit_max=7000,
        flags={water=true, units=true, citizens=true, resets=false},
    }, plate_info)
    expect.eq(2, num_mechanisms)
    expect.table_eq({}, props)
end

function test.do_pressure_plate_props_no_triggers()
    local plate_info, num_mechanisms = get_plate_entry({})
    expect.table_eq({flags={}}, plate_info)
    expect.eq(1, num_mechanisms)
end

function test.do_pressure_plate_props_leaves_invalid_props()
    for name, val in pairs{water='1-8', magma='5-2', minecarts='50', creatures='false', citizens='true', single_use='maybe'} do
        local props = {[name]=val}
        local plate_info = get_plate_entry(props)
        expect.table_eq({flags={}}, plate_info)
        expect.table_eq({[name]=val}, props)
    end
end

function test.touching_plates_keep_their_own_props()
    local texts = {'Tp{water=4-7 magma=true single_use=true}', 'Tp{minecarts=1-50}', 'Tp'}
    local grid = {[1]={}}
    for x, text in ipairs(texts) do
        grid[1][x] = {cell=tostring(x), text=text}
    end
    local ctx = {transform_fn=function(pos) return pos end}
    local buildings = {}
    expect.eq(0, building.init_buildings(ctx, 0, grid, buildings, b.building_db))
    expect.eq(3, #buildings)
    local plates = {}
    for _, bld in ipairs(buildings) do
        plates[bld.pos.x] = {bld.db_entry.props.plate_info, bld.db_entry.filters[1].quantity}
    end
    expect.table_eq({
        {{water_min=4, water_max=7, magma_min=1, magma_max=7, flags={water=true, magma=true, resets=false}}, 2},
        {{track_min=1, track_max=50, flags={track=true}}, 1},
        {{flags={}}, 1},
    }, plates)
end
