-- repeatedly call a lua script
-- author expwnent
-- vaguely based on a script by Putnam

local repeatUtil = require 'repeat-util'
local utils = require 'utils'

-- keyed by timer callback, not by name, so another tool that takes over a name never shows our old details
details = details or setmetatable({}, {__mode='k'})

local function getTimerCallback(name)
 return dfhack.timeout_active(repeatUtil.repeating[name])
end

local validArgs = utils.invert({
 'help',
 'cancel',
 'name',
 'time',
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

 if not args.name then
  args.name = args.command[1]
 end

 if not args.timeUnits then
  args.timeUnits = 'ticks'
 end

 local callCommand = function()
  dfhack.run_command(table.unpack(args.command))
 end

 repeatUtil.scheduleEvery(args.name,time,args.timeUnits,callCommand)
 -- there is no timer if the command canceled itself, or if no world is loaded and the units are not frames
 local callback = getTimerCallback(args.name)
 if callback then
  details[callback] = ('%s (every %s %s: %s)'):format(args.name,args.time,args.timeUnits,table.concat(args.command,' '))
 end
end

if args.list then
 for _,name in ipairs(repeatUtil.listScheduled()) do
  print(details[getTimerCallback(name)] or name)
 end
 return
end
