config.target = 'remove-wear'

function test.quiet_removes_wear_without_output()
    local item = {wear=2}
    function item:setWear(wear) self.wear = wear end
    local printfn = mock.func()
    mock.patch({
        {df.item, 'find', function() return item end},
        {dfhack.BASE_G, 'print', printfn},
    }, function()
        dfhack.run_script('remove-wear', '1', '-q')
        expect.eq(0, item.wear)
        expect.eq(0, printfn.call_count)
        dfhack.run_script('remove-wear', '1')
        expect.eq(1, printfn.call_count)
    end)
end

function test.help_after_item_id_keeps_wear()
    local item = {wear=2}
    function item:setWear(wear) self.wear = wear end
    local printfn = mock.func()
    mock.patch({
        {df.item, 'find', function() return item end},
        {dfhack.BASE_G, 'print', printfn},
    }, function()
        dfhack.run_script('remove-wear', '1', '-h')
        expect.eq(2, item.wear)
        expect.eq(1, printfn.call_count)
    end)
end
