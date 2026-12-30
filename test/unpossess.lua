config.target = 'unpossess'

local unpossess = reqscript('unpossess').unpossess

local mood_type = df.mood_type

function test.changes_only_possessed_moods()
    local possessed = {mood=mood_type.Possessed, mood_copy=mood_type.Possessed}
    local fey = {mood=mood_type.Fey, mood_copy=mood_type.Fey}
    -- mood_copy keeps its value after a mood ends
    local finished = {mood=mood_type.None, mood_copy=mood_type.Possessed}
    mock.patch({
        {dfhack.units, 'getCitizens', mock.func({possessed, fey, finished})},
        {dfhack.units, 'getReadableName', mock.func('Urist')},
    }, unpossess)
    expect.table_eq({mood=mood_type.Secretive, mood_copy=mood_type.Secretive}, possessed)
    expect.table_eq({mood=mood_type.Fey, mood_copy=mood_type.Fey}, fey)
    expect.table_eq({mood=mood_type.None, mood_copy=mood_type.Possessed}, finished)
end
