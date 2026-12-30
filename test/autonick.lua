config.mode = 'fortress'
config.target = 'autonick'

local utils = require('utils')

local UNITS = {
    {label='nicknamed dwarf', sex=1, race='DWARF', nickname='A'},
    {label='male dwarf', sex=1, race='DWARF'},
    {label='female dwarf', sex=0, race='DWARF'},
    {label='male human', sex=1, race='HUMAN'},
    {label='sexless dwarf', sex=-1, race='DWARF'},
}

-- runs autonick with the names A to D, and returns the file path and the labels of the units that got a new name
local function run_autonick(...)
    local args, units, labels, path = {'all', '--quiet', ...}, {}, {}, nil
    for i, data in ipairs(UNITS) do
        units[i] = df.unit:new()
        units[i].sex = data.sex
        units[i].race = utils.linear_index(df.global.world.raws.creatures.all, data.race, 'creature_id')
        units[i].name.nickname = data.nickname or ''
    end
    dfhack.with_finalize(function() for _, unit in ipairs(units) do unit:delete() end end, function()
        mock.patch({
            {dfhack.units, 'getCitizens', mock.func(units)},
            {dfhack.units, 'setNickname', function(unit, name) unit.name.nickname = name end},
            {dfhack.filesystem, 'isfile', mock.func(true)},
            {io, 'lines', function(p) path = p return ('ABCD'):gmatch('.') end},
        }, function() dfhack.run_script('autonick', table.unpack(args)) end)
        for i, unit in ipairs(units) do
            if unit.name.nickname ~= (UNITS[i].nickname or '') then table.insert(labels, UNITS[i].label) end
        end
    end)
    return path, table.concat(labels, ', ')
end

function test.filters()
    for args, expected in pairs{
        ['--quiet']='male dwarf, female dwarf, male human', -- A is taken, so there is no name left for the last one
        ['--male']='male dwarf, male human',
        ['--female']='female dwarf',
        ['--race DWARF']='male dwarf, female dwarf, sexless dwarf',
        ['--race human']='male human',
        ['--race HUMAN --female']='',
    } do
        local _, labels = run_autonick(table.unpack(args:split(' +')))
        expect.eq(expected, labels, args)
    end
end

function test.file()
    expect.eq('dfhack-config/autonick.txt', (run_autonick()))
    expect.eq('dfhack-config/women.txt', (run_autonick('--file', 'women.txt')))
end

function test.bad_options()
    expect.error_match('cannot be used together', curry(dfhack.run_script, 'autonick', 'all', '--male', '--female'))
    expect.error_match('race not found', curry(dfhack.run_script, 'autonick', 'all', '--race', 'NOT_A_RACE'))
    expect.error_match('cannot open file: ', curry(dfhack.run_script, 'autonick', 'all', '--file', '.'))
end
