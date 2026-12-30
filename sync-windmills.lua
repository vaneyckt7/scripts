local argparse = require('argparse')

local function process_windmills(rotate_fn, timer_fn)
    for _, bld in ipairs(df.global.world.buildings.other.WINDMILL) do
        if bld.is_working ~= 0 then
            bld.rotation = rotate_fn(bld)
            bld.rotate_timer = timer_fn(bld)
        end
    end
end

-- position in the turning cycle: two polarities of 75 timer steps each
-- it grows by 10 per tile towards where the windmill faces, so the wave travels away from there: with the wind
local function get_wave_phase(bld)
    return (bld.centerx * bld.orient_x + bld.centery * bld.orient_y) * 10 % 150
end

local opts = {}
argparse.processArgsGetopt({...}, {
    { 'h', 'help', handler = function() opts.help = true end },
    { 'q', 'quiet', handler = function() opts.quiet = true end },
    { 'r', 'randomize', handler = function() opts.randomize = true end },
    { 't', 'timing-only', handler = function() opts.timing = true end },
    { 'w', 'wave', handler = function() opts.wave = true end },
})

if opts.help then
    print(dfhack.script_help())
    return
end

if opts.wave and (opts.randomize or opts.timing) then
    qerror('--wave cannot be combined with --randomize or --timing-only')
end

process_windmills(
    opts.wave and
        function(bld) return get_wave_phase(bld) // 75 end or
    (opts.randomize or opts.timing) and
        function() return math.random(0, 1) end or
        function() return 0 end,
    opts.wave and
        function(bld) return get_wave_phase(bld) % 75 end or
    opts.randomize and not opts.timing and
        function() return math.random(0, 74) end or
        function() return 0 end)

if not opts.quiet then
    print(('%d windmills %s'):format(
        #df.global.world.buildings.other.WINDMILL,
        opts.wave and 'set to turn in a wave' or opts.randomize and 'randomized' or 'synchronized'))
end
