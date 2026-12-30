config.target = 'gui/notify'

local notifications = reqscript('internal/notify/notifications')

-- returns the characters and colors of the bar that the notification draws for the given adventurer
-- all attributes are 1200, so the adventurer can hold their breath for 800 ticks: 50 per character of the bar
local function get_bar(name, adventurer)
    local label
    mock.patch({
        {dfhack.world, 'getAdventurer', mock.func(adventurer)},
        {dfhack.units, 'getPhysicalAttrValue', mock.func(1200)},
    }, function() label = notifications.NOTIFICATIONS_BY_NAME[name].adv_fn() end)
    if not label then return end
    local chars, colors = {}, {}
    for i = 2, #label do
        table.insert(chars, string.char(label[i].tile.ch))
        table.insert(colors, label[i].tile.fg)
    end
    return table.concat(chars), colors
end

local function get_air_bar(suffocation)
    return get_bar('suffocation_adv', {counters={suffocation=suffocation}})
end

function test.air_bar()
    local FULL, SMALL, EMPTY = string.char(9), string.char(248), string.char(250)
    expect.nil_(get_air_bar(0))
    expect.eq(FULL:rep(16), (get_air_bar(1)))
    expect.eq(FULL:rep(16), (get_air_bar(25)))
    expect.eq(FULL:rep(15)..SMALL, (get_air_bar(26)))
    expect.eq(FULL:rep(15)..EMPTY, (get_air_bar(50)))
    expect.eq(SMALL..EMPTY:rep(15), (get_air_bar(799)))
    expect.eq(EMPTY:rep(16), (get_air_bar(800)))
    expect.eq(EMPTY:rep(16), (get_air_bar(900)))

    local _, colors = get_air_bar(726)
    expect.eq(COLOR_LIGHTCYAN, colors[1])
    expect.eq(COLOR_LIGHTCYAN, colors[2], 'the small bubble has the color of the full ones')
    expect.eq(COLOR_DARKGRAY, colors[3])
end

function test.blood_bar_is_blocks()
    local chars, colors = get_bar('bleeding_adv', {body={blood_count=126, blood_max=1600}})
    expect.eq(string.char(219)..string.char(177):rep(15), chars)
    expect.eq(COLOR_RED, colors[1])
    expect.eq(COLOR_DARKGRAY, colors[2])
end
