config.mode = 'fortress'
config.target = 'item'

local itemtools = reqscript('item')

local function haul(item, options)
    return itemtools.execute('haul', {function(i) return i.id == item.id end}, options or {})
end

function test.haul()
    local _, items = itemtools.execute('count', {}, {}, true)
    local item = items[1]
    expect.true_(item, 'needs an item')
    local countdown, delay = item.stockpile_countdown, item.stockpile_delay
    dfhack.with_finalize(function()
        item.stockpile_countdown, item.stockpile_delay = countdown, delay
    end, function()
        item.stockpile_countdown, item.stockpile_delay = 70, 80

        expect.eq(1, haul(item, {dryrun=true}))
        expect.eq(70, item.stockpile_countdown)

        expect.eq(1, haul(item))
        expect.eq(0, item.stockpile_countdown)
        expect.eq(0, item.stockpile_delay)
        expect.eq(0, haul(item), 'nothing left to reset')
    end)
end
