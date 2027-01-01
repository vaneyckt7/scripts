config.target = 'fix/dead-units'

local dead_units = reqscript('fix/dead-units')
local utils = require('utils')

local function scrub(args)
    return dfhack.with_temp_object(df.burrow:new(), function(burrow)
        burrow.units:assign(args.burrow_unit_ids)
        local mock_df = {
            global = {plotinfo = {
                main = {fortress_entity = {hist_figures = args.members or {}, squads = {5}}},
                burrows = {list = {burrow}},
            }},
            unit = {find = function(id) return args.units[id] end},
            squad = {find = function() return {positions = {{occupant = -1}, {occupant = 77}}} end},
            historical_figure = {find = function(id) return id == 77 and args.squad_member or nil end},
        }
        mock.patch({
            {dead_units, 'df', mock_df},
            {dfhack.units, 'isDead', function(unit) return unit.dead end},
            {dfhack.burrows, 'isAssignedUnit', function(_, unit) return unit.assigned end},
            {dfhack.burrows, 'setAssignedUnit', function(_, unit) utils.erase_sorted(burrow.units, unit.id) end},
        }, dead_units.scrub_burrows)
        return utils.clone(burrow.units)
    end)
end

function test.scrub_burrows_removes_dead_and_departed()
    expect.table_eq({1, 4}, scrub{
        burrow_unit_ids = {1, 2, 3, 4, 5, 6},
        units = {
            {id = 1, assigned = true},
            {id = 2, assigned = true, dead = true},
            {id = 3},
            {id = 4, assigned = true},
            {id = 5, dead = true},
        },
    })
end

function test.scrub_burrows_keeps_those_who_may_return()
    expect.table_eq({1, 2, 4}, scrub{
        burrow_unit_ids = {1, 2, 3, 4},
        units = {{id = 1}},
        members = {{unit_id = 1, died_year = -1}, {unit_id = 2, died_year = -1}, {unit_id = 3, died_year = 50}},
        squad_member = {unit_id = 4, died_year = -1},
    })
end
