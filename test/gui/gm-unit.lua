config.target = 'gui/gm-unit'

local editor_thoughts = reqscript('internal/gm-unit/editor_thoughts')

local function get_text(editor)
    local text = {}
    for _, choice in ipairs(editor.subviews.thoughts:getChoices()) do
        table.insert(text, choice.text)
    end
    return text
end

function test.remove_thoughts()
    local horror, trauma = df.emotion_type.HORROR, df.unit_thought_type.Trauma
    dfhack.with_temp_object(df.unit_soul:new(), function(soul)
        local personality = soul.personality
        personality.memories = df.personality_memory_handlerst:new()
        local memories = personality.memories
        personality.emotions:insert('#', {new=true, type=df.emotion_type.ANYTHING, thought=df.unit_thought_type.Talked})
        personality.emotions:insert('#', {new=true}) -- blank, like a thought older than a season
        personality.emotions:insert('#', {new=true, type=horror, thought=trauma})
        memories.longterm[3].type, memories.longterm[3].thought = horror, trauma
        memories.core_memories:insert('#', {new=true, memory={type=horror, thought=trauma}})

        local editor = editor_thoughts.Editor_Thoughts{target_unit={status={current_soul=soul}}}
        editor:onOpen()
        local list = editor.subviews.thoughts
        expect.table_eq({
            'Thought: Talked (no emotion)',
            'Thought: Trauma (horror)',
            'Long-term: Trauma (horror)',
            'Core: Trauma (horror)',
        }, get_text(editor))

        list:setSelected(3)
        editor:remove_selected()
        expect.eq(df.unit_thought_type.None, memories.longterm[3].thought)
        editor:remove_selected()
        expect.eq(0, #memories.core_memories)
        editor:remove_selected()
        expect.table_eq({'Thought: Talked (no emotion)'}, get_text(editor))

        -- the game replaced the listed thought: only refresh the list
        personality.emotions[0].thought = trauma
        editor:remove_selected()
        expect.table_eq({'Thought: Trauma (no emotion)'}, get_text(editor))

        editor:remove_selected()
        expect.table_eq({}, get_text(editor))
        editor:remove_selected() -- nothing selected

        for _, thought in ipairs(personality.emotions) do thought:delete() end
        memories:delete()
        personality.memories = nil
    end)
end

function test.no_soul()
    local editor = editor_thoughts.Editor_Thoughts{target_unit={status={}}}
    editor:onOpen()
    expect.table_eq({}, get_text(editor))
end
