config.target = 'exterminate'

local exterminate = reqscript('exterminate')

function test.disintegrate_keeps_stuck_items()
    local unit = df.unit:new()
    local carried, stuck = df.item_weaponst:new(), df.item_weaponst:new()
    carried.id, stuck.id = 1, 2
    unit.inventory:insert('#', {new=true, item=carried, mode=df.inv_item_role_type.Weapon})
    unit.inventory:insert('#', {new=true, item=stuck, mode=df.inv_item_role_type.StuckIn})
    local removed = {}
    dfhack.with_finalize(function()
        for _, inv_item in ipairs(unit.inventory) do inv_item:delete() end
        unit.inventory:resize(0)
        unit:delete()
        carried:delete()
        stuck:delete()
    end, function()
        mock.patch(dfhack.items, 'remove', function(item) table.insert(removed, item.id) end, function()
            exterminate.killUnit(unit, exterminate.killMethod.DISINTEGRATE)
        end)
    end)
    expect.table_eq({1}, removed)
end
