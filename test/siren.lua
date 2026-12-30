config.mode = 'fortress'
config.target = 'siren'

function test.wakes_sleeping_citizen()
    local unit = dfhack.units.getCitizens(true)[1]
    local emotions = unit.status.current_soul.personality.emotions
    local num_emotions, old_job = #emotions, unit.job.current_job
    local job = df.job:new()
    job.job_type = df.job_type.Sleep
    job.completion_timer = 50
    dfhack.with_finalize(function()
        unit.job.current_job = old_job
        job:delete()
        for i = #emotions-1, num_emotions, -1 do
            emotions[i]:delete()
            emotions:erase(i)
        end
    end, function()
        unit.job.current_job = job
        -- only this citizen, so that the others do not keep an extra thought
        mock.patch(dfhack.units, 'getCitizens', mock.func({unit}), curry(dfhack.run_script, 'siren'))
        expect.eq(0, job.completion_timer)
        expect.lt(num_emotions, #emotions)
        expect.eq(df.unit_thought_type.Drowsy, emotions[#emotions-1].thought)
        expect.eq(df.emotion_type.GROUCHINESS, emotions[#emotions-1].type)
    end)
end
