config.mode = 'fortress'
config.target = 'modtools/create-item'

local function with_created_items(args, fn)
    local first_id = df.global.item_next_id
    dfhack.with_finalize(
        function()
            for id = first_id, df.global.item_next_id - 1 do
                local item = df.item.find(id)
                if item then dfhack.items.remove(item) end
            end
        end,
        function()
            dfhack.run_script('modtools/create-item', table.unpack(args))
            local items = {}
            for id = first_id, df.global.item_next_id - 1 do
                table.insert(items, df.item.find(id))
            end
            fn(items)
        end)
end

function test.grown()
    for _, grown in ipairs{false, true} do
        local args = {'-i', 'WOOD:NONE', '-m', 'PLANT_MAT:OAK:WOOD', '-c', '2'}
        if grown then table.insert(args, '--grown') end
        with_created_items(args, function(items)
            expect.eq(2, #items)
            for _, item in ipairs(items) do
                expect.eq(grown, item.flags2.grown)
            end
        end)
    end
end

function test.grown_container_and_contents()
    for _, args in ipairs{
        {'-i', 'DRINK:NONE', '-m', 'PLANT_MAT:MUSHROOM_HELMET_PLUMP:DRINK', '-g'},
        {'-i', 'LIQUID_MISC:NONE', '-m', 'LYE', '-g'},
    } do
        with_created_items(args, function(items)
            expect.eq(2, #items)
            for _, item in ipairs(items) do
                expect.true_(item.flags2.grown)
            end
        end)
    end
end

function test.pos_moves_stackable_items()
    local pos = xyz2pos(dfhack.units.getPosition(dfhack.units.getCitizens(true)[1]))
    -- any other tile of the same map block will do, the items are removed again
    pos.x = pos.x % 16 == 15 and pos.x - 1 or pos.x + 1
    local pos_arg = ('%d,%d,%d'):format(pos.x, pos.y, pos.z)
    with_created_items({'-i', 'DRINK:NONE', '-m', 'PLANT_MAT:MUSHROOM_HELMET_PLUMP:DRINK', '-c', '7', '-p', pos_arg}, function(items)
        expect.eq(2, #items)
        for _, item in ipairs(items) do
            expect.table_eq(pos, xyz2pos(dfhack.items.getPosition(item)))
            if df.item_drinkst:is_instance(item) then expect.eq(7, item.stack_size) end
        end
    end)
end
