config.mode = 'title' -- a loaded fort runs its own repeats, which the fake run_command would count
config.target = 'repeat'

local repeatUtil = require('repeat-util')

local NAME = 'test-repeat'
local run_command

config.wrapper = function(test_fn)
    run_command = mock.func()
    dfhack.with_finalize(
        function() repeatUtil.cancel(NAME) end,
        function() mock.patch(dfhack, 'run_command', run_command, test_fn) end)
end

local function run_repeat(...)
    dfhack.run_script('repeat', '--name', NAME, '--time', '2', '--timeUnits', 'frames', '--command', '[', 'fake', ']', ...)
end

-- returns how many frames after the script ran each of the first two runs of the command came
local function get_run_frames(...)
    run_repeat(...)
    local frames = {}
    for frame = 0, 20 do
        while #frames < run_command.call_count do table.insert(frames, frame) end
        if #frames >= 2 then break end
        delay(1)
    end
    return frames
end

function test.no_initial_delay()
    local frames = get_run_frames()
    expect.eq(0, frames[1])
    expect.eq(2, frames[2] - frames[1])
end

function test.zero_initial_delay()
    expect.eq(0, get_run_frames('--initialDelay', '0')[1])
end

function test.initial_delay()
    local frames = get_run_frames('--initialDelay', '7')
    expect.eq(7, frames[1])
    expect.eq(2, frames[2] - frames[1])
end

function test.cancel_during_initial_delay()
    run_repeat('--initialDelay', '3')
    expect.true_(repeatUtil.isScheduled(NAME))
    dfhack.run_script('repeat', '--cancel', NAME)
    expect.false_(repeatUtil.isScheduled(NAME))
    delay(6)
    expect.eq(0, run_command.call_count)
end

function test.bad_initial_delay()
    for _, value in ipairs{'x', '1.5'} do
        expect.error_match('expected non%-negative integer', function() run_repeat('--initialDelay', value) end)
    end
    expect.false_(repeatUtil.isScheduled(NAME))
    expect.eq(0, run_command.call_count)
end

function test.too_large_initial_delay()
    expect.error_match('Invalid timeout', function() run_repeat('--initialDelay', '3000000000') end)
    expect.false_(repeatUtil.isScheduled(NAME))
end

function test.no_world_loaded()
    expect.error_match('cannot wait 1e20 ticks: no world is loaded', function()
        dfhack.run_script('repeat', '--name', NAME, '--time', '2', '--initialDelay', '1e20', '--command', '[', 'fake', ']')
    end)
end
