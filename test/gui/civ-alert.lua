config.target = 'gui/civ-alert'

local civ_alert = reqscript('gui/civ-alert')

local BURROW = {id=1000001}
local DELETED_BURROW_ID = 1000002

local function make_unit(id, x, squad_id, profession)
    return {id=id, x=x, military={squad_id=squad_id or -1}, profession=df.profession[profession or 'MINER']}
end

-- tiles with x < 10 are in the burrow
local function with_units(units, fn)
    dfhack.with_finalize(function()
        civ_alert.remove_civalert_burrow(BURROW.id)
        civ_alert.remove_civalert_burrow(DELETED_BURROW_ID)
    end, function()
        civ_alert.add_civalert_burrow(BURROW.id)
        civ_alert.add_civalert_burrow(DELETED_BURROW_ID)
        mock.patch({
            {df.burrow, 'find', function(id) return id == BURROW.id and BURROW or nil end},
            {dfhack.units, 'getCitizens', function() return units end},
            {dfhack.units, 'getPosition', function(unit) return unit.x, 0, 0 end},
            {dfhack.burrows, 'isAssignedTile', function(burrow, pos) return burrow.id == BURROW.id and pos.x < 10 end},
        }, fn)
    end)
end

function test.get_units_outside()
    local outside = make_unit(1, 20)
    local off_duty = make_unit(2, 20, 5)
    local mercenary = make_unit(3, 20, -1, 'AXEMAN')
    local units = {outside, make_unit(4, 5), off_duty, make_unit(5, 20, 5, 'RECRUIT'), mercenary}
    with_units(units, function()
        expect.table_eq({outside, off_duty, mercenary}, civ_alert.get_units_outside())
    end)
end

function test.zoom_to_each_unit_outside_in_turn()
    local units = {make_unit(7, 27), make_unit(3, 23), make_unit(5, 25)}
    local reveal = mock.func()
    local widget = civ_alert.CivalertOverlay{}
    with_units(units, function()
        mock.patch(dfhack.gui, 'revealInDwarfmodeMap', reveal, function()
            for _=1,2 do widget:zoom_to_next_unit_outside() end
            units[3].x = 5 -- the unit shown last reaches the burrow
            for _=1,2 do widget:zoom_to_next_unit_outside() end
            units[1].x, units[2].x = 5, 5
            widget:zoom_to_next_unit_outside()
        end)
    end)
    local xs = {}
    for _,args in ipairs(reveal.call_args) do table.insert(xs, args[1].x) end
    expect.table_eq({23, 25, 27, 23}, xs)
end
