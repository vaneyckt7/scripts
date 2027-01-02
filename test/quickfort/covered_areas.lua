config.target = 'quickfort'

local building = reqscript('internal/quickfort/building')

local DB = {
    pile={label='pile', has_extents=true, min_width=1, max_width=math.huge, min_height=1, max_height=math.huge},
    road={label='road', has_extents=true, min_width=1, max_width=3, min_height=1, max_height=3},
    bridge={label='bridge', min_width=1, max_width=3, min_height=1, max_height=3},
    shop={label='shop', min_width=3, max_width=3, min_height=3, max_height=3},
}

-- returns "label x,y WIDTHxHEIGHT tiles" for each building, and the number of printed errors
local function init(grid)
    local buildings, printerr = {}, mock.func()
    for y, row in pairs(grid) do
        for x, text in pairs(row) do
            row[x] = {cell=('%d,%d'):format(x, y), text=text}
        end
    end
    mock.patch(dfhack, 'printerr', printerr, function()
        building.init_buildings({transform_fn=function(pos) return pos end}, 0, grid, buildings, DB)
    end)
    local found = {}
    for _, b in ipairs(buildings) do
        local num_tiles = building.unit_test_hooks.count_extent_tiles(b.extent_grid, b.width, b.height)
        table.insert(found, ('%s %d,%d %dx%d %d'):format(b.db_entry.label, b.pos.x, b.pos.y, b.width, b.height, num_tiles))
    end
    table.sort(found)
    return found, printerr.call_count
end

function test.covered_area_is_skipped()
    local found, num_errors = init{{'pile(2x2)'}, [4]={[4]='road(-4x-4)'}}
    -- the road is larger than its maximum size, so it is split
    expect.table_eq({'road 1,1 3x3 9', 'road 1,4 3x1 3', 'road 4,1 1x3 3', 'road 4,4 1x1 1'}, found)
    expect.eq(1, num_errors)
end

function test.covered_area_larger_than_maximum_is_skipped()
    for _, covered in ipairs{'road(4x4)', 'bridge(4x4)'} do
        -- the second bridge is split after the covered area, so it also checks that the ids stay unique
        local found, num_errors = init{{covered}, [5]={[5]='pile(-5x-5)'}, [7]={'bridge(5x1)'}}
        expect.table_eq({'bridge 1,7 3x1 3', 'bridge 4,7 2x1 2', 'pile 1,1 5x5 25'}, found)
        expect.eq(1, num_errors)
    end
end

function test.covered_building_takes_no_free_tiles()
    for _, covered in ipairs{'shop', 'shop(4x1)'} do
        local found, num_errors = init{{covered, [5]='pile(-5x1)'}, [3]={[2]='shop'}}
        expect.table_eq({'pile 1,1 5x1 5', 'shop 1,2 3x3 9'}, found)
        expect.eq(1, num_errors)
    end
end

function test.blocked_building_takes_no_free_tiles()
    local found, num_errors = init{{'pile(5x1)'}, [2]={[2]='shop'}, [4]={[2]='shop'}}
    expect.table_eq({'pile 1,1 5x1 5', 'shop 1,3 3x3 9'}, found)
    expect.eq(1, num_errors)
end

function test.partly_covered_area_keeps_free_tiles()
    local found, num_errors = init{{'pile(4x1)'}, [2]={[2]='road(-2x-2)'}}
    expect.table_eq({'pile 1,1 4x1 2', 'road 1,1 2x2 4'}, found)
    expect.eq(0, num_errors)
end
