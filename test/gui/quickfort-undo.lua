config.target = 'gui/quickfort'

local q = reqscript('gui/quickfort')
local quickfort_command = reqscript('internal/quickfort/command')
local quickfort_list = reqscript('internal/quickfort/list')

local HERE, THERE = xyz2pos(5, 5, 5), xyz2pos(9, 9, 5)

-- calls fn with a window and a function that undoes and returns the position and repeat count used
local function with_window(fn)
    local do_command_section = mock.func()
    mock.patch({
            {q, 'print', mock.func()},
            {q, 'repeat_dir', false},
            {q, 'repetitions', 1},
            {q, 'transform', false},
            {quickfort_command, 'do_command_section', do_command_section},
            {quickfort_list, 'get_aliases', function() return {} end},
        },
        function()
            local window = q.Quickfort{}
            window.blueprint_name, window.section_name = 'bp.csv', '/dig'
            window.saved_cursor = HERE
            fn(window, function()
                window:do_command('undo')
                local ctx, _, modifiers = table.unpack(do_command_section.call_args[do_command_section.call_count])
                expect.eq('undo', ctx.command)
                return ctx.cursor, modifiers.repeat_count
            end)
        end)
end

function test.undo_last_placement_then_current_position()
    with_window(function(window, undo)
        q.repeat_dir, q.repetitions = '>', 3
        window:commit()
        window.saved_cursor = THERE
        q.repetitions = 1
        local pos, repeat_count = undo()
        expect.table_eq(HERE, pos)
        expect.eq(3, repeat_count)
        pos, repeat_count = undo()
        expect.table_eq(THERE, pos)
        expect.eq(1, repeat_count)
    end)
end

function test.locked_position_takes_precedence()
    with_window(function(window, undo)
        window:commit()
        window.saved_cursor, window.cursor_locked = THERE, true
        expect.table_eq(THERE, undo())
        window.saved_cursor = HERE
        q.repeat_dir, q.repetitions = '>', 3
        local pos, repeat_count = undo()
        expect.table_eq(HERE, pos)
        expect.eq(1, repeat_count)
    end)
end

function test.each_blueprint_has_its_own_last_placement()
    with_window(function(window, undo)
        window:commit()
        window.saved_cursor = THERE
        window.section_name = '/build'
        expect.table_eq(THERE, undo())
        window:commit()
        window.blueprint_name, window.section_name = 'other.csv', '/dig'
        expect.table_eq(THERE, undo())
        window.blueprint_name = 'bp.csv'
        expect.table_eq(HERE, undo())
    end)
end

function test.failed_run_can_be_undone()
    with_window(function(window, undo)
        window:commit()
        window.saved_cursor = THERE
        mock.patch(quickfort_command, 'do_command_section', function() error('halfway') end,
            function() expect.error_match('halfway', function() window:commit() end) end)
        window.saved_cursor = HERE
        expect.table_eq(THERE, undo())
    end)
end

function test.failed_undo_forgets_the_placement()
    with_window(function(window, undo)
        window:commit()
        window.saved_cursor = THERE
        mock.patch(quickfort_command, 'do_command_section', function() error('halfway') end,
            function() expect.error_match('halfway', function() window:do_command('undo') end) end)
        expect.table_eq(THERE, undo())
    end)
end
