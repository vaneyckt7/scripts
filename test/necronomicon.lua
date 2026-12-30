config.target = 'necronomicon'

local necronomicon = reqscript('necronomicon')

function test.get_interaction_names()
    local interactions = {
        {str={{value='[IS_NAME:the secrets of life and death]'}}},
        {str={{value='[CDI:ADV_NAME:Raise fetid corpse]'}, {value='[CDI:TARGET:A:LINE_OF_SIGHT]'},
            {value='[CDI:ADV_NAME:Drain life]'}}},
    }
    expect.table_eq({'Raise fetid corpse', 'Drain life'}, necronomicon.get_interaction_names(interactions))
    expect.table_eq({}, necronomicon.get_interaction_names({}))
end
