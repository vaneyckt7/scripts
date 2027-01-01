config.target = 'squads'

local squads_overlay = reqscript('squads')

local interface = df.global.game.main_interface.squads
local all_squads = df.global.world.squads.all

-- runs fn(widget, squad) with one selected squad that has an order and a selected member with an order
local function with_selection(fn)
    local squad = df.squad:new()
    squad.id = 1000000
    squad.orders:insert('#', df.squad_order_trainst:new())
    squad.positions:insert('#', df.squad_position:new())
    squad.positions[0].occupant = 1000001
    squad.positions[0].orders:insert('#', df.squad_order_trainst:new())
    local saved = df.squads_interfacest:new()
    saved:assign(interface)
    dfhack.with_finalize(function()
        interface:assign(saved)
        saved:delete()
        all_squads:erase(#all_squads - 1)
        squad:delete()
    end, function()
        all_squads:insert('#', squad)
        interface.squad_id = {squad.id}
        interface.squad_selected = {true}
        interface.squad_hfid_selected = {1000001}
        fn(squads_overlay.DeselectOverlay{}, squad)
    end)
end

local function replace_order(orders)
    orders[0]:delete()
    orders[0] = df.squad_order_trainst:new()
end

local function expect_selected(selected)
    expect.eq(selected, interface.squad_selected[0])
    expect.eq(selected and 1 or 0, #interface.squad_hfid_selected)
end

function test.keep_selection_without_new_order()
    with_selection(function(widget, squad)
        widget:onInput{}
        widget:deselect_if_ordered()
        expect_selected(true)
        expect.eq(0, squad.orders[0].flags.whole)
        expect.eq(0, squad.positions[0].orders[0].flags.whole)
    end)
end

function test.keep_selection_when_orders_are_cancelled()
    with_selection(function(widget, squad)
        widget:onInput{}
        squad.orders[0]:delete()
        squad.orders:erase(0)
        widget:deselect_if_ordered()
        expect_selected(true)
    end)
end

function test.deselect_after_squad_order()
    with_selection(function(widget, squad)
        widget:onInput{}
        replace_order(squad.orders)
        -- the next input may come before the frame ends
        widget:onInput{}
        expect_selected(false)
        expect.eq(0, squad.orders[0].flags.whole)
    end)
end

function test.deselect_after_member_order()
    with_selection(function(widget, squad)
        widget:onInput{}
        replace_order(squad.positions[0].orders)
        -- the overlay's own timer does the work here
        delay(2)
        expect_selected(false)
    end)
end
