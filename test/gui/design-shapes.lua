config.target = 'gui/design'

local shapes = reqscript('internal/design/shapes')

local function draw(shape)
    shape:update{{x=0, y=0}, {x=5, y=2}}
    local rows = {}
    for y = 0, 2 do
        local row = ''
        for x = 0, 5 do
            row = row .. (shape:get_point(x, y) and '#' or '.')
        end
        table.insert(rows, row)
    end
    return rows
end

function test.diagonal_line_thickness()
    local diag = shapes.Diag{}
    diag.options.spacing.value = 4
    expect.table_eq({'#...#.', '...#..', '..#...'}, draw(diag))

    diag.options.thickness.value = 2
    expect.table_eq({'##..##', '#..##.', '..##..'}, draw(diag))

    diag.options.reverse.value = true
    expect.table_eq({'##..##', '.##..#', '..##..'}, draw(diag))
end
