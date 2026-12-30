-- Stop traders bringing blood, ichor, goo, sweat, tears, or venom
--author Urist Da Vinci; edited by expwnent, scamtank
--@ module = true

local utils = require('utils')

-- giant cave spider venom has the material id POISON
local UNUSABLE_IDS = utils.invert{'BLOOD', 'ICHOR', 'GOO', 'SWEAT', 'TEARS', 'VENOM', 'POISON'}

-- returns the number of removed extracts
function remove_unusable_extracts(extracts)
    local count = 0
    for i = #extracts.mat_index - 1, 0, -1 do
        local mat = dfhack.matinfo.decode(extracts.mat_type[i], extracts.mat_index[i])
        -- extracts without a material are "LIQUID" barrels
        if not mat or UNUSABLE_IDS[mat.material.id] then
            extracts.mat_type:erase(i)
            extracts.mat_index:erase(i)
            count = count + 1
        end
    end
    return count
end

if dfhack_flags.module then
    return
end

local count = 0
for _, entity in ipairs(df.global.world.entities.all) do
    count = count + remove_unusable_extracts(entity.resources.misc_mat.extracts)
end

if count > 0 then
    print(('removed %d types of unusable trade goods'):format(count))
end
