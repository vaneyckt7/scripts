-- repeatedly call a lua script
-- author expwnent
-- vaguely based on a script by Putnam

local argparse = require 'argparse'
local repeatUtil = require 'repeat-util'
local utils = require 'utils'

local validArgs = utils.invert({
 'help',
 'cancel',
 'name',
 'time',
 'initialDelay',
 'timeUnits',
 'command',
 'list'
})

local args = utils.processArgs({...}, validArgs)

if args.help then
 print(usage)
 return
end

if args.cancel then
 repeatUtil.cancel(args.cancel)
 if args.name then
  repeatUtil.cancel(args.name)
 end
elseif args.command then
 local time = tonumber(args.time)
 local initialDelay = argparse.nonnegativeInt(args.initialDelay or 0, 'initialDelay')

 if not args.name then
  args.name = args.command[1]
 end

 if not args.timeUnits then
  args.timeUnits = 'ticks'
 end

 local skipRun = initialDelay > 0
 local callCommand = function()
  if not skipRun then dfhack.run_command(table.unpack(args.command)) end
 end

 repeatUtil.scheduleEvery(args.name,time,args.timeUnits,callCommand)

 if skipRun then
  skipRun = false
  -- scheduleEvery calls callCommand right away, which skips that run, and sets a timer for the next one: replace that timer
  local timerCallback = dfhack.timeout_active(repeatUtil.repeating[args.name])
  repeatUtil.cancel(args.name)
  if not timerCallback then
   qerror(('cannot wait %s %s: no world is loaded'):format(args.initialDelay, args.timeUnits))
  end
  repeatUtil.repeating[args.name] = dfhack.timeout(initialDelay, args.timeUnits, timerCallback)
 end
end

if args.list then
 for _,name in ipairs(repeatUtil.listScheduled()) do
  print(name)
 end
 return
end
