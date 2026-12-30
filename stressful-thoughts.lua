-- Summarizes the recent thoughts that raise the stress of citizens and residents.

local argparse = require('argparse')

local help = false
local positionals = argparse.processArgsGetopt({...}, {
    {'h', 'help', handler=function() help = true end},
})

if help or positionals[1] == 'help' then
    print(dfhack.script_help())
    return
end

local max_lines = positionals[1] and argparse.positiveInt(positionals[1], 'number') or math.huge

if not dfhack.world.isFortressMode() or not dfhack.isMapLoaded() then
    qerror('needs a loaded fortress map to work')
end

-- DF shows these as "terrified reliving the lack of chairs". They add stress too, but the cause may already be fixed.
local function is_relived(emotion)
    local flags = emotion.flags
    return flags.remembered_shortterm or flags.remembered_longterm or flags.remembered_reflected_on
end

local function raises_stress(emotion, debug)
    if emotion.flags.started_at_rel_zero and emotion.relative_strength == 0 then
        -- The unit felt nothing at first, but may have felt the thought when it came back. DF's total stress from the thought
        -- tells, unless there is a subthought: all needs share one total, and so do arguments with different units. Happy
        -- feelings about the same thing lower the total, so a thought that caused both can still be missed.
        if emotion.subthought ~= -1 then return false end
        local totals = is_relived(emotion) and debug.total_circ_memory_stress or debug.total_circ_stress
        if (safe_index(totals, emotion.thought) or 0) <= 0 then return false end
    end
    -- DF adds no stress for these, although their emotion has a positive divider
    if emotion.type == df.emotion_type.VENGEFULNESS or emotion.thought == df.unit_thought_type.LoveSeparated then return false end
    return df.emotion_type.attrs[emotion.type].divider > 0
end

-- 'DrinkAlcohol' -> 'drink alcohol'
local function split_words(name)
    return name:gsub('(%l)(%u)', '%1 %2'):lower()
end

local function describe(emotion)
    local feeling = df.emotion_type[emotion.type]:lower():gsub('_', ' ')
    if emotion.thought == df.unit_thought_type.NeedsUnfulfilled and df.need_type[emotion.subthought] then
        return ('%s (unmet need: %s)'):format(feeling, split_words(df.need_type[emotion.subthought]))
    end
    local caption = df.unit_thought_type.attrs[emotion.thought].caption or ''
    if caption == '' or caption:find('[multiple]', 1, true) or caption:find('[varying]', 1, true) then
        return ('%s (%s)'):format(feeling, split_words(df.unit_thought_type[emotion.thought] or 'unknown thought'))
    end
    -- 'near a [quality] [building]' -> 'near a quality building'
    return ('%s %s'):format(feeling, (caption:gsub('[%[%]]', '')))
end

local units = dfhack.units.getCitizens()
local unit_counts = {}
for _, unit in ipairs(units) do
    local seen = {}
    local personality = safe_index(unit, 'status', 'current_soul', 'personality')
    for _, emotion in ipairs(personality and personality.emotions or {}) do
        local text = raises_stress(emotion, personality.debug) and
            describe(emotion) .. (is_relived(emotion) and ' (relived)' or '')
        if text and not seen[text] then
            seen[text] = true
            unit_counts[text] = (unit_counts[text] or 0) + 1
        end
    end
end

local thoughts = {}
for text, count in pairs(unit_counts) do
    table.insert(thoughts, {text=text, count=count})
end
if #thoughts == 0 then
    print('No citizen or resident has recent stressful thoughts.')
    return
end
table.sort(thoughts, function(a, b)
    if a.count ~= b.count then return a.count < b.count end
    return a.text < b.text
end)

for i = math.max(1, #thoughts - max_lines + 1), #thoughts do
    local thought = thoughts[i]
    print(('%3d%% (%d) %s'):format(thought.count * 100 // #units, thought.count, thought.text))
end
