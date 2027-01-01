--@ module=true

local overlay = require('plugins.overlay')
local utils = require('utils')

local squads = df.global.game.main_interface.squads

-- a bit of squad_order.flags that DF does not use, so a new order never has it
local OLD_ORDER = 0x80000000

-- returns the order lists of the given squads and squad members (historical figures)
local function get_order_lists(squad_ids, hfids)
    local lists = {}
    for _, id in ipairs(squad_ids) do
        local squad = df.squad.find(id)
        if squad then table.insert(lists, squad.orders) end
    end
    if #hfids == 0 then return lists end
    local is_member = utils.invert(hfids)
    for _, id in ipairs(squads.squad_id) do
        local squad = df.squad.find(id)
        for _, position in ipairs(squad and squad.positions or {}) do
            if is_member[position.occupant] then table.insert(lists, position.orders) end
        end
    end
    return lists
end

DeselectOverlay = defclass(DeselectOverlay, overlay.OverlayWidget)
DeselectOverlay.ATTRS{
    desc='Deselects squads and squad members after you give them an order.',
    viewscreens='dwarfmode/Squads',
    fullscreen=true,
}

-- DF replaces the order even if the new one is identical, and often at the same address in the same tick, so
-- comparing orders is not enough. Mark the orders that are there before DF handles the input and look for unmarked
-- ones after.
function DeselectOverlay:onInput()
    self:deselect_if_ordered()
    local squad_ids, hfids = {}, {}
    for i, id in ipairs(squads.squad_id) do
        if squads.squad_selected[i] then table.insert(squad_ids, id) end
    end
    for _, hfid in ipairs(squads.squad_hfid_selected) do
        table.insert(hfids, hfid)
    end
    if #squad_ids + #hfids == 0 then return end
    for _, orders in ipairs(get_order_lists(squad_ids, hfids)) do
        for _, order in ipairs(orders) do
            order.flags.whole = order.flags.whole | OLD_ORDER
        end
    end
    self.selected = {squad_ids=squad_ids, hfids=hfids}
    -- not in render(), since the input may close the squads panel
    dfhack.timeout(1, 'frames', self:callback('deselect_if_ordered'))
end

function DeselectOverlay:deselect_if_ordered()
    if not self.selected then return end
    local ordered = false
    for _, orders in ipairs(get_order_lists(self.selected.squad_ids, self.selected.hfids)) do
        for _, order in ipairs(orders) do
            if order.flags.whole & OLD_ORDER == 0 then ordered = true end
            order.flags.whole = order.flags.whole & ~OLD_ORDER
        end
    end
    self.selected = nil
    if not ordered then return end
    for i in ipairs(squads.squad_selected) do
        squads.squad_selected[i] = false
    end
    squads.squad_hfid_selected:resize(0)
end

OVERLAY_WIDGETS = {deselect=DeselectOverlay}

if dfhack_flags.module then
    return
end

print(dfhack.script_help())
