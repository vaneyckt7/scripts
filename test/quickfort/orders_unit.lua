config.target = 'quickfort'

local orders = reqscript('internal/quickfort/orders')

function test.traction_bench_waits_for_its_parts()
    local all = df.global.world.manager_orders.all
    local num_orders = #all
    local order = df.manager_order:new()
    dfhack.with_finalize(
        function()
            order:delete()
            while #all > num_orders do
                local created = all[#all-1]
                all:erase(#all-1)
                created:delete()
            end
        end,
        function()
            -- the larger order is created first
            orders.create_orders{stats={}, order_specs={
                ['traction bench']={order=order, quantity=2},
                table={order=order, quantity=1},
            }}
            expect.eq(0, #all[num_orders+1].item_conditions)
            local item_types = {}
            for _,condition in ipairs(all[num_orders].item_conditions) do
                expect.eq(df.logic_condition_type.AtLeast, condition.compare_type)
                expect.eq(2, condition.compare_val)
                table.insert(item_types, df.item_type[condition.item_type])
            end
            expect.table_eq({'TABLE', 'TRAPPARTS', 'CHAIN'}, item_types)
        end)
end
