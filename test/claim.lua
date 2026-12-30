config.mode = 'fortress'
config.target = 'claim'

local function check_claims(command)
    local item
    for _, v in ipairs(df.global.world.items.other.IN_PLAY) do
        if v.wear < 2 and not v.flags.forbid then item = v break end
    end
    expect.true_(item, 'needs an item that is not forbidden or worn')
    -- keep the items that were forbidden before the test forbidden after it
    local forbidden = {}
    for _, v in ipairs(df.global.world.items.other.IN_PLAY) do
        if v.flags.forbid then table.insert(forbidden, v) end
    end

    dfhack.with_finalize(function()
        item.flags.forbid = false
        for _, v in ipairs(forbidden) do v.flags.forbid = true end
    end, function()
        item.flags.forbid = true
        local _, status = dfhack.run_command_silent(command, 'all', '--quiet', '--include-unreachable')
        expect.eq(CR_OK, status)
        expect.false_(item.flags.forbid)
    end)
end

function test.claim_all()
    check_claims('claim')
end

function test.old_name_claims_all()
    check_claims('unforbid')
end
