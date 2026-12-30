config.target = 'save-output'

local FILENAME = 'test-save-output-é.txt'

local function test_wrapper(test_fn)
    os.remove(FILENAME)
    dfhack.with_finalize(function() os.remove(FILENAME) end, test_fn)
end
config.wrapper = test_wrapper

local function read_file()
    local file = io.open(FILENAME)
    if not file then return end
    local text = file:read('a')
    file:close()
    return text
end

function test.saves_output()
    local _, status = dfhack.run_command_silent('save-output', FILENAME, 'lua', 'print("a  b") print("c")')
    expect.eq(CR_OK, status)
    expect.eq('a  b\nc\n', read_file())
end

function test.keeps_existing_file()
    dfhack.run_command_silent('save-output', FILENAME, 'lua', 'print("old")')
    expect.error_match('already exists', curry(dfhack.run_script, 'save-output', FILENAME, 'lua', 'print("new")'))
    expect.eq('old\n', read_file())
end

function test.failed_command_saves_nothing()
    expect.printerr_match('no%-such%-command is not a recognized command', function()
        expect.error_match('the command failed: no%-such%-command',
            curry(dfhack.run_script, 'save-output', FILENAME, 'no-such-command'))
    end)
    expect.nil_(read_file())
end

function test.bad_filename_does_not_run_command()
    expect.error_match('Could not create file', curry(dfhack.run_script, 'save-output', 'no-such-dir/a.txt',
        'save-output', FILENAME, 'ls'))
    expect.nil_(read_file())
end
