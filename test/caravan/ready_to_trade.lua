config.target = 'caravan'

local common = reqscript('internal/caravan/common')
local mock = require('test_util.mock')

local T_trade_state = df.caravan_state.T_trade_state

local function make_unit(civ_id, merchant, carries_trade_good)
    return {
        civ_id=civ_id,
        flags1={merchant=merchant},
        inventory={{item={flags={trader=false}}}, {item={flags={trader=carries_trade_good}}}},
    }
end

local function is_ready(trade_state, units)
    local fake_df = {caravan_state=df.caravan_state, global={world={units={active=units}}}}
    return mock.patch({
        {common, 'df', fake_df},
        {dfhack.units, 'isMerchant', function(unit) return unit.flags1.merchant end},
    }, function() return common.is_ready_to_trade{entity=1, trade_state=trade_state} end)
end

function test.not_ready_while_a_merchant_carries_goods()
    expect.false_(is_ready(T_trade_state.AtDepot, {make_unit(1, true, false), make_unit(1, true, true)}))
end

function test.ready_when_goods_are_unloaded()
    expect.true_(is_ready(T_trade_state.AtDepot, {make_unit(1, true, false)}))
end

function test.other_units_do_not_matter()
    expect.true_(is_ready(T_trade_state.AtDepot, {make_unit(2, true, true), make_unit(1, false, true)}))
end

function test.not_ready_away_from_depot()
    for _, state in ipairs{'None', 'Approaching', 'Leaving', 'Stuck'} do
        expect.false_(is_ready(T_trade_state[state], {}), state)
    end
end
