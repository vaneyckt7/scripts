-- Thoughts editor module for gui/gm-unit.
--@ module = true

local widgets = require('gui.widgets')
local base_editor = reqscript("internal/gm-unit/base_editor")

Editor_Thoughts = defclass(Editor_Thoughts, base_editor.Editor)
Editor_Thoughts.ATTRS{
    frame_title = "Thoughts editor",
}

local function get_choices(unit)
    local choices = {}
    local soul = unit.status.current_soul
    if not soul then return choices end

    -- thought is a personality_moodst or a unit_emotion_memory
    local function add_choice(kind, thought, remove)
        -- the game blanks most thoughts older than a season, and later reuses the blank entry for a new thought
        if thought.thought == df.unit_thought_type.None then return end
        local emotion = thought.type == df.emotion_type.ANYTHING and 'no emotion' or
            (df.emotion_type[thought.type] or tostring(thought.type)):lower():gsub('_', ' ')
        table.insert(choices, {
            text=('%s: %s (%s)'):format(kind, df.unit_thought_type[thought.thought] or thought.thought, emotion),
            thought=thought,
            remove=remove,
        })
    end

    local function add_slots(kind, slots)
        for _, thought in ipairs(slots) do
            add_choice(kind, thought, function()
                thought.type = df.emotion_type.ANYTHING
                thought.thought = df.unit_thought_type.None
            end)
        end
    end

    add_slots('Thought', soul.personality.emotions)
    local memories = soul.personality.memories
    if memories then
        add_slots('Short-term', memories.shortterm)
        add_slots('Long-term', memories.longterm)
        for i, core in ipairs(memories.core_memories) do
            add_choice('Core', core.memory, function()
                memories.core_memories:erase(i)
                core:delete()
            end)
        end
    end
    return choices
end

function Editor_Thoughts:update_choices()
    local list = self.subviews.thoughts
    local choices = get_choices(self.target_unit)
    -- after removing the last thought, select the new last one: setChoices would wrap to the first
    list:setChoices(choices, math.min(list:getSelected() or 1, #choices))
end

function Editor_Thoughts:remove_selected()
    local _, selected = self.subviews.thoughts:getSelected()
    if not selected then return end
    -- the game may have removed or replaced the listed thought since the list was made
    for _, choice in ipairs(get_choices(self.target_unit)) do
        if choice.thought == selected.thought and choice.text == selected.text then
            choice.remove()
            break
        end
    end
    self:update_choices()
end

function Editor_Thoughts:onOpen()
    self:update_choices()
end

function Editor_Thoughts:init()
    self:addviews{
        widgets.List{
            view_id='thoughts',
            frame={t=0, b=2, l=0},
        },
        widgets.HotkeyLabel{
            frame={b=0, l=0},
            label='remove thought or memory',
            key='STRING_A045', -- '-'
            on_activate=self:callback('remove_selected'),
        },
    }
end
