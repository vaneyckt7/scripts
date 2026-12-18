-- Show or hide the details of all engravings on the map.

local mode = ...
if mode == 'help' or mode == '-h' or mode == '--help' then
    print(dfhack.script_help())
    return
end
if mode and mode ~= 'show' and mode ~= 'hide' then
    qerror(('Unknown argument: %s. Use "show" or "hide".'):format(mode))
end
if not dfhack.isMapLoaded() then
    qerror('This script requires a map to be loaded.')
end

-- like quickfort's v designation, leave engravings on unrevealed tiles alone
local engravings = {}
for _, engraving in ipairs(df.global.world.event.engravings) do
    local flags = dfhack.maps.getTileFlags(engraving.pos)
    if flags and not flags.hidden then table.insert(engravings, engraving) end
end
if not mode then
    mode = 'show'
    for _, engraving in ipairs(engravings) do
        if not engraving.flags.hidden then
            mode = 'hide'
            break
        end
    end
end

local hide, changed = mode == 'hide', 0
for _, engraving in ipairs(engravings) do
    if engraving.flags.hidden ~= hide then
        engraving.flags.hidden = hide
        changed = changed + 1
    end
end
print(('%s %d engraving(s); %d revealed on the map in total.'):format(hide and 'Hid' or 'Showed', changed, #engravings))
