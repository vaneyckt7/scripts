config.target = 'repeat'

local repeatUtil = require('repeat-util')

local NAME = 'test-repeat'

-- returns the line that repeat --list prints for NAME, or nil if there is none
local function list_line()
    for _,line in ipairs(dfhack.run_command_silent('repeat', '--list'):split('\n')) do
        if line:startswith(NAME) then return line end
    end
end

config.wrapper = function(test_fn)
    dfhack.with_finalize(function() repeatUtil.cancel(NAME) end, test_fn)
end

local function register(time)
    -- multicmd with only separators does nothing
    dfhack.run_command('repeat', '--name', NAME, '--time', time, '--timeUnits', 'frames', '--command', '[', 'multicmd', ';', ';', ']')
end

function test.list_shows_details()
    register('100000')
    expect.eq(NAME .. ' (every 100000 frames: multicmd ; ;)', list_line())
    register('200000')
    expect.eq(NAME .. ' (every 200000 frames: multicmd ; ;)', list_line())
    dfhack.run_command('repeat', '--cancel', NAME)
    expect.nil_(list_line())
end

function test.details_stay_after_a_run()
    register('1')
    delay(5)
    expect.eq(NAME .. ' (every 1 frames: multicmd ; ;)', list_line())
end

function test.name_taken_over_by_other_tool()
    register('100000')
    repeatUtil.scheduleEvery(NAME, 100000, 'frames', function() end)
    expect.eq(NAME, list_line())
end
