config = {
    mode = 'fortress',
    target = 'full-heal',
}

local full_heal = reqscript('full-heal')

function test.clears_historical_wounds_but_keeps_due_date_until_birth()
    local unit = dfhack.units.getCitizens(true)[1]
    local info = df.historical_figure.find(unit.hist_figure_id).info
    dfhack.with_temp_object(df.body_profilest:new(), function(wounds)
        wounds.events:insert('#', 0)
        wounds.status:resize(#unit.body.components.body_part_status)
        wounds.status[1] = true
        wounds.flag.gelded = true
        wounds.childbirth_year = df.global.cur_year
        wounds.childbirth_tick = df.global.cur_year_tick
        mock.patch({{info, 'wounds', wounds}, {unit, 'pregnancy_timer', 1}}, function()
            full_heal.heal(unit)
            expect.true_(info.wounds)
            expect.eq(0, #wounds.events)
            expect.eq(#unit.body.components.body_part_status, #wounds.status)
            expect.false_(wounds.status[1])
            expect.false_(wounds.flag.gelded)
            expect.eq(df.global.cur_year, wounds.childbirth_year)
            expect.eq(df.global.cur_year_tick, wounds.childbirth_tick)

            -- the timer is 0 after the birth
            unit.pregnancy_timer = 0
            full_heal.heal(unit)
            expect.eq(-1, wounds.childbirth_year)
            expect.eq(-1, wounds.childbirth_tick)
        end)
    end)
end
