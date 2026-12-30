config.target = 'modtools/reaction-trigger'

local reaction_trigger = reqscript('modtools/reaction-trigger')

local function test_wrapper(test_fn)
    mock.patch(reaction_trigger, 'reactionHooks', {}, function()
        dfhack.run_script('modtools/reaction-trigger', '-reactionName', 'A', '-command', '[', 'a1', ']')
        dfhack.run_script('modtools/reaction-trigger', '-reactionName', 'A', '-command', '[', 'a2', ']')
        dfhack.run_script('modtools/reaction-trigger', '-reactionName', 'B', '-command', '[', 'b', ']')
        test_fn()
    end)
end
config.wrapper = test_wrapper

local function get_commands()
    local commands = {}
    for reaction_name, hooks in pairs(reaction_trigger.reactionHooks) do
        commands[reaction_name] = {}
        for _, hook in ipairs(hooks) do
            table.insert(commands[reaction_name], hook.command[1])
        end
    end
    return commands
end

function test.clear_all()
    dfhack.run_script('modtools/reaction-trigger', '-clear')
    expect.table_eq({}, get_commands())
end

function test.clear_one_reaction()
    dfhack.run_script('modtools/reaction-trigger', '-clear', '-reactionName', 'A')
    expect.table_eq({B={'b'}}, get_commands())
end

function test.clear_all_then_register()
    dfhack.run_script('modtools/reaction-trigger', '-clear', '-reactionName', 'A', '-command', '[', 'a3', ']')
    expect.table_eq({A={'a3'}}, get_commands())
end

function test.clear_all_then_reject_unknown_syndrome()
    expect.error_match('Could not find syndrome', function()
        dfhack.run_script('modtools/reaction-trigger', '-clear', '-reactionName', 'A', '-syndrome', 'none')
    end)
    expect.nil_(reaction_trigger.reactionHooks.B)
end
