config.mode = 'fortress'
config.target = 'justice'

local repeatutil = require('repeat-util')

local function sentence(unit, punishment)
    punishment.new = true
    punishment.criminal = unit.id
    punishment.officer = -1
    punishment.chain = -1
    df.global.plotinfo.punishments:insert('#', punishment)
    return df.global.plotinfo.punishments[#df.global.plotinfo.punishments - 1]
end

local function expect_punishment(prison, beating, hammer, punishment)
    expect.eq(prison, punishment.prison_counter)
    expect.eq(beating, punishment.beating)
    expect.eq(hammer, punishment.hammer_strikes)
end

-- runs fn with one legendary unit and one that is not, then undoes all changes
local function with_units(fn)
    local units = {}
    for _,unit in ipairs(dfhack.units.getCitizens(true)) do
        local soul = unit.status.current_soul
        if soul and #soul.skills > 0 then table.insert(units, unit) end
    end
    local legendary, other = units[1], units[2]
    local punishments = df.global.plotinfo.punishments
    local num_before = #punishments
    local ratings = {}
    dfhack.with_finalize(function()
        for i = #punishments - 1, num_before, -1 do punishments:erase(i) end
        for _,saved in ipairs(ratings) do saved.skill.rating = saved.rating end
        legendary.flags2.visitor = false
    end, function()
        for _,unit in ipairs{legendary, other} do
            for _,skill in ipairs(unit.status.current_soul.skills) do
                table.insert(ratings, {skill=skill, rating=skill.rating})
                skill.rating = df.skill_rating.Proficient
            end
        end
        legendary.status.current_soul.skills[0].rating = df.skill_rating.Legendary
        fn(legendary, other)
    end)
end

function test.pardon_legendary()
    with_units(function(legendary, other)
        local prison = sentence(legendary, {prison_counter=500})
        local beating = sentence(legendary, {beating=5})
        local hammering = sentence(legendary, {hammer_strikes=5})
        local kept = sentence(other, {prison_counter=500, beating=5, hammer_strikes=5})
        dfhack.run_script('justice', 'pardon', '--legendary')
        expect_punishment(0, 0, 0, prison)
        expect_punishment(0, 0, 0, beating)
        expect_punishment(0, 0, 0, hammering)
        expect_punishment(500, 5, 5, kept)
    end)
end

function test.pardon_legendary_skips_visitors()
    with_units(function(legendary)
        local kept = sentence(legendary, {beating=5})
        legendary.flags2.visitor = true
        dfhack.run_script('justice', 'pardon', '--legendary')
        expect_punishment(0, 5, 0, kept)
    end)
end

local function enabled_state()
    return dfhack.run_command_silent('enable'):match('%sjustice:%s+(%a+)')
end

function test.enable()
    with_units(function(legendary)
        local state_before = enabled_state()
        local pardoned = sentence(legendary, {beating=5})
        dfhack.run_command('enable', 'justice')
        expect.eq('on', enabled_state())
        expect.true_(repeatutil.isScheduled('justice'))
        expect_punishment(0, 0, 0, pardoned)
        dfhack.run_command('disable', 'justice')
        expect.eq('off', enabled_state())
        expect.false_(repeatutil.isScheduled('justice'))
        if state_before == 'on' then dfhack.run_command('enable', 'justice') end
    end)
end

function test.pardon_unit()
    with_units(function(legendary, other)
        local kept = sentence(legendary, {beating=5})
        local pardoned = sentence(other, {prison_counter=500, beating=5, hammer_strikes=5})
        dfhack.run_script('justice', 'pardon', '--unit', tostring(other.id))
        expect_punishment(0, 0, 0, pardoned)
        expect_punishment(0, 5, 0, kept)
        expect.error_match('not currently serving', function()
            dfhack.run_script('justice', 'pardon', '--unit', tostring(other.id))
        end)
    end)
end

function test.legendary_needs_pardon_without_unit()
    expect.error_match('--legendary only works', function() dfhack.run_script('justice', '--legendary') end)
    expect.error_match('--legendary only works', function()
        dfhack.run_script('justice', 'pardon', '--legendary', '--unit', '0')
    end)
end
