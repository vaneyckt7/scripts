config.mode = 'fortress'
config.target = 'modtools/create-item'

local function with_created_bags(material, count, fn)
    local first_id = df.global.item_next_id
    dfhack.with_finalize(
        function()
            for id = first_id, df.global.item_next_id - 1 do
                local item = df.item.find(id)
                if item then dfhack.items.remove(item) end
            end
        end,
        function()
            dfhack.run_script('modtools/create-item', '-i', 'POWDER_MISC:NONE', '-m', material, '-c', tostring(count))
            local bags = {}
            for id = first_id, df.global.item_next_id - 1 do
                local item = df.item.find(id)
                if df.item_bagst:is_instance(item) then table.insert(bags, item) end
            end
            fn(bags)
        end)
end

function test.one_bag_per_sand()
    with_created_bags('INORGANIC:SAND_TAN', 3, function(bags)
        expect.eq(3, #bags)
        for _, bag in ipairs(bags) do
            expect.true_(bag:isSandBearing())
            local contents = dfhack.items.getContainedItems(bag)
            expect.eq(1, #contents)
            expect.eq(1, contents[1].stack_size)
        end
    end)
end

function test.other_powder_is_stacked_in_one_bag()
    with_created_bags('PLANT_MAT:MUSHROOM_CUP_DIMPLE:MILL', 3, function(bags)
        expect.eq(1, #bags)
        local contents = dfhack.items.getContainedItems(bags[1])
        expect.eq(1, #contents)
        expect.eq(3, contents[1].stack_size)
    end)
end
