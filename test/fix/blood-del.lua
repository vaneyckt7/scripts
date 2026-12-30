config.target = 'fix/blood-del'

local blood_del = reqscript('fix/blood-del')

function test.remove_unusable_extracts()
    -- mat_index is the position in this list, and 0 has no material
    local ids = {'BLOOD', 'VENOM', 'MILK', 'POISON', 'EXTRACT', 'TEARS'}
    local function decode(_, mat_index)
        return ids[mat_index] and {material={id=ids[mat_index]}}
    end

    local extracts = df.material_vec_ref:new()
    dfhack.with_finalize(function() extracts:delete() end, function()
        for mat_index = 0, #ids do
            extracts.mat_type:insert('#', 100 + mat_index)
            extracts.mat_index:insert('#', mat_index)
        end

        mock.patch(dfhack.matinfo, 'decode', decode, function()
            expect.eq(5, blood_del.remove_unusable_extracts(extracts))
            expect.eq(0, blood_del.remove_unusable_extracts(extracts))
        end)

        expect.table_eq({103, 105}, {extracts.mat_type[0], extracts.mat_type[1]})
        expect.table_eq({3, 5}, {extracts.mat_index[0], extracts.mat_index[1]})
        expect.eq(2, #extracts.mat_type)
        expect.eq(2, #extracts.mat_index)
    end)
end
