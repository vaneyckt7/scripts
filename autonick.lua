-- gives dwarves unique nicknames

local argparse = require('argparse')
local utils = require('utils')

local options = {file='autonick.txt'}

local commands = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() options.help = true end},
    {'q', 'quiet', handler=function() options.quiet = true end},
    {nil, 'male', handler=function() options.male = true end},
    {nil, 'female', handler=function() options.female = true end},
    {nil, 'race', hasArg=true, handler=function(arg) options.race = arg end},
    {nil, 'file', hasArg=true, handler=function(arg) options.file = arg end},
})

if #commands ~= 1 or commands[1] ~= "all" then
    options.help = true
end

if options.help == true then
    print(dfhack.script_help())
    return
end

if options.male and options.female then
    qerror('--male and --female cannot be used together')
end

local race
if options.race then
    local creatures = df.global.world.raws.creatures.all
    race = utils.linear_index(creatures, options.race, 'creature_id')
        or utils.linear_index(creatures, options.race:upper(), 'creature_id')
    if not race then
        qerror('race not found in this world: ' .. options.race)
    end
end

local file = 'dfhack-config/' .. options.file
local ok, lines = pcall(io.lines, file)
if not ok or not dfhack.filesystem.isfile(file) then
    qerror('cannot open file: ' .. file)
end

local function needs_nickname(unit)
    return unit.name.nickname == ""
        and (not options.male or dfhack.units.isMale(unit))
        and (not options.female or dfhack.units.isFemale(unit))
        and (not race or unit.race == race)
end

local seen = {}
--check current nicknames
for _,unit in ipairs(dfhack.units.getCitizens()) do
    if unit.name.nickname ~= "" then
        seen[unit.name.nickname] = true
    end
end

local names = {}
-- grab list, put in array
for line in lines do
    line = line:gsub('^\xEF\xBB\xBF', ''):trim() -- ignore UTF-8 BOM
    if (line ~= "")
    and (not line:startswith('#'))
    and (not seen[line]) then
        table.insert(names, line)
        seen[line] = true
    end
end

--assign names
local count = 0
for _,unit in ipairs(dfhack.units.getCitizens()) do
    if needs_nickname(unit) then
        if #names == 0 then
            if options.quiet ~= true then
                print("not enough unique names in " .. file)
            end
            break
        end
        local newnameIndex = math.random(#names)
        dfhack.units.setNickname(unit, names[newnameIndex])
        table.remove(names, newnameIndex)
        count = count + 1
    end
end

if options.quiet ~= true then
    print(("gave nicknames to %s units."):format(count))
end
