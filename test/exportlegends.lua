config.target = 'exportlegends'

local exportlegends = reqscript('exportlegends')

-- returns what is written between the event and the reason
local function get_circumstance_xml(type, id)
    return dfhack.with_temp_object(df.relationship_event_supplement:new(), function(supplement)
        supplement.event = 5
        supplement.circumstance = type
        supplement.circumstance_id.Death = id -- all fields of the union share this memory
        supplement.reason = df.history_event_reason.none
        local xml = ''
        exportlegends.write_relationship_supplement({write=function(_, text) xml = xml .. text end}, supplement)
        return xml:gsub('%s', ''):match('<event>5</event>(.*)<reason>%-1</reason>')
    end)
end

function test.circumstance_with_id()
    expect.eq('<circumstance><type>prayer</type><prayer>12</prayer></circumstance>',
        get_circumstance_xml(df.unit_thought_type.Prayer, 12))
    expect.eq('<circumstance><type>abducted</type><after_abducting>12</after_abducting></circumstance>',
        get_circumstance_xml(df.unit_thought_type.Abducted, 12))
end

function test.circumstance_at_site()
    expect.eq('<circumstance><type>siteperformance</type></circumstance><site>12</site>',
        get_circumstance_xml(df.unit_thought_type.SitePerformance, 12))
    expect.eq('<circumstance><type>sitelecture</type></circumstance><site>12</site>',
        get_circumstance_xml(df.unit_thought_type.SiteLecture, 12))
end

function test.circumstance_without_id()
    expect.eq('<circumstance><type>conflict</type></circumstance>', get_circumstance_xml(df.unit_thought_type.Conflict, 12))
    expect.eq('<circumstance><type>prayer</type></circumstance>', get_circumstance_xml(df.unit_thought_type.Prayer, -1))
    expect.eq('', get_circumstance_xml(df.unit_thought_type.None, 12))
end
