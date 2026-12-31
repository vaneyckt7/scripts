config.target = 'exportlegends'

local exportlegends = reqscript('exportlegends')

function test.race_in_raws()
    local raw = {name={[0]='b<e & r'}, creature_id='BEAR&CUB'}
    mock.patch(df.creature_raw, 'find', mock.func(raw), function()
        expect.eq('b&lt;e &amp; r', exportlegends.get_race_name_xml(5))
        expect.eq('bear&amp;cub', exportlegends.get_race_id_xml(5))
    end)
end

function test.race_missing_from_raws()
    local missing_race = #df.global.world.raws.creatures.all
    local expected = 'unknown creature ' .. missing_race
    expect.eq(expected, exportlegends.get_race_name_xml(missing_race))
    expect.eq(expected, exportlegends.get_race_id_xml(missing_race))
end
