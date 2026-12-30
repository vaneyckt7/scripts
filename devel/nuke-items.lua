-- Delete ALL items not held by units, buildings or jobs

local count = 0

local items = df.global.world.items.other.IN_PLAY
for i=#items-1,0,-1 do -- backwards, since removing an item takes it out of this list
    local v = items[i]
    if not (v.flags.in_building or v.flags.construction or v.flags.in_job
            or dfhack.items.getGeneralRef(v,df.general_ref_type.UNIT_HOLDER)) then
        count = count + 1
        dfhack.items.remove(v)
    end
end

print('Deletion requested: '..count)
