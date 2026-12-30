config.target = 'stressful-thoughts'

local function emotion(type, thought, subthought, flag, relative_strength)
    return {type=df.emotion_type[type], thought=df.unit_thought_type[thought], subthought=subthought or -1,
        relative_strength=relative_strength or 0, flags=flag and {[flag]=true} or {}}
end

local function relived_from_zero(type, thought)
    local relived = emotion(type, thought, -1, 'started_at_rel_zero')
    relived.flags.remembered_longterm = true
    return relived
end

local function unit(...)
    local debug = {
        total_circ_stress={[df.unit_thought_type.LackTables]=100, [df.unit_thought_type.NeedsUnfulfilled]=100},
        total_circ_memory_stress={[df.unit_thought_type.DrinkWithoutCup]=100},
    }
    return {status={current_soul={personality={emotions={...}, debug=debug}}}}
end

local function run(units, ...)
    local args = {...}
    return mock.patch({
        {dfhack.units, 'getCitizens', mock.func(units)},
        {dfhack.world, 'isFortressMode', mock.func(true)},
        {dfhack, 'isMapLoaded', mock.func(true)},
    }, function() return (dfhack.run_command_silent('stressful-thoughts', table.unpack(args))) end)
end

local units = {
    unit(emotion('ANNOYANCE', 'LackChairs'), emotion('ANNOYANCE', 'LackChairs'), emotion('SADNESS', 'NeedsUnfulfilled', 1),
        emotion('ANNOYANCE', 'LackChairs', -1, 'remembered_shortterm')),
    unit(emotion('ANNOYANCE', 'LackChairs'), emotion('FEAR', 'SleepNoise'),
        emotion('ANNOYANCE', 'AnnoyedVermin', -1, 'started_at_rel_zero', 1),
        emotion('ANNOYANCE', 'Complained'), emotion('ANNOYANCE', 'LackChairs', -1, 'remembered_longterm')),
    unit(emotion('ANNOYANCE', 'LackChairs', -1, 'started_at_rel_zero'), emotion('JOY', 'Bath'), emotion('VENGEFULNESS', 'Rain'),
        emotion('TERROR', 'LoveSeparated'), emotion('ANNOYANCE', 'LackChairs', -1, 'remembered_reflected_on')),
    -- no strength at first and none now: listed only if the thought itself has added stress since
    unit(emotion('ANNOYANCE', 'LackTables', -1, 'started_at_rel_zero'), relived_from_zero('ANNOYANCE', 'LackTables'),
        emotion('ANNOYANCE', 'DrinkWithoutCup', -1, 'started_at_rel_zero'), relived_from_zero('ANNOYANCE', 'DrinkWithoutCup'),
        emotion('LONELINESS', 'NeedsUnfulfilled', 7, 'started_at_rel_zero')),
    {status={}},
}

function test.counts_each_unit_once_most_common_last()
    expect.eq(' 20% (1) annoyance (complained)\n' ..
        ' 20% (1) annoyance after being accosted by vermin\n' ..
        ' 20% (1) annoyance after having a drink without using a goblet, cup or mug (relived)\n' ..
        ' 20% (1) annoyance at the lack of dining tables\n' ..
        ' 20% (1) fear (sleep noise)\n' ..
        ' 20% (1) sadness (unmet need: drink alcohol)\n' ..
        ' 40% (2) annoyance at the lack of chairs\n' ..
        ' 60% (3) annoyance at the lack of chairs (relived)\n', run(units))
end

function test.number_keeps_most_common()
    expect.eq(' 60% (3) annoyance at the lack of chairs (relived)\n', run(units, '1'))
    expect.eq(run(units), run(units, '10'))
end

function test.no_stressful_thoughts()
    expect.eq('No citizen or resident has recent stressful thoughts.\n', run({unit(emotion('JOY', 'Bath'))}))
end

function test.bad_number()
    expect.error_match('positive integer', curry(dfhack.run_script, 'stressful-thoughts', '0'))
end

function test.needs_loaded_map()
    mock.patch({
        {dfhack.world, 'isFortressMode', mock.func(true)},
        {dfhack, 'isMapLoaded', mock.func(false)},
    }, function()
        expect.error_match('loaded fortress map', curry(dfhack.run_script, 'stressful-thoughts'))
    end)
end
