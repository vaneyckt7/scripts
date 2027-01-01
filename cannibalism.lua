local function unmark(item)
    item.flags.dead_dwarf = false
    for _, contained_item in ipairs(dfhack.items.getContainedItems(item)) do
        unmark(contained_item)
    end
end

-- in fort mode, clearing dead_dwarf would keep the dead from being buried
local adventurer = dfhack.world.getAdventurer() or qerror('This script can only be used in adventure mode!')
local item = dfhack.gui.getSelectedItem(true)
if item then
    unmark(item)
else
    for _, entry in ipairs(adventurer.inventory) do
        unmark(entry.item)
    end
end
