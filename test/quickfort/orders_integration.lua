config.mode = 'fortress'
config.target = 'quickfort'

local orders = reqscript('internal/quickfort/orders')

function test.bolt_thrower()
    local ctx = {}
    local db_entry = {label='Bolt Thrower', type=df.building_type.SiegeEngine, subtype=df.siegeengine_type.BoltThrower}
    orders.enqueue_building_orders({{db_entry=db_entry, cells={'A1'}}}, ctx)
    local ordered = {}
    for _,spec in pairs(ctx.order_specs) do
        ordered[df.job_type[spec.order.job_type]] = {wood=spec.order.material_category.wood, quantity=spec.quantity}
    end
    expect.table_eq({
        ConstructBoltThrowerParts={wood=true, quantity=1},
        ConstructBin={wood=true, quantity=1},
        ConstructMechanisms={wood=false, quantity=1},
        MakeChain={wood=false, quantity=1},
    }, ordered)
end
