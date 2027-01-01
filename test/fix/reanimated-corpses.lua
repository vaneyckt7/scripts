config.target = 'fix/reanimated-corpses'

local function make_item(dead_dwarf)
    return {flags={dead_dwarf=dead_dwarf}}
end

function test.marks_all_remains_of_units_with_a_tomb()
    local corpse, reanimated_hand, other_corpse = make_item(true), make_item(false), make_item(false)
    -- item 3 no longer exists
    local items = {[1]=corpse, [2]=reanimated_hand, [4]=other_corpse}
    local units = {[10]={corpse_parts={1, 2, 3}}, [11]={corpse_parts={4}}}
    local tombs = {{assigned_unit_id=-1}, {assigned_unit_id=10}}
    local mock_print = mock.func()
    local env = {
        df={
            global={world={buildings={other={ZONE_TOMB=tombs}}}},
            unit={find=function(id) return units[id] end},
            item={find=function(id) return items[id] end},
        },
        print=mock_print,
    }

    dfhack.run_script_with_env(env, 'fix/reanimated-corpses', {scripts={}})
    expect.true_(corpse.flags.dead_dwarf)
    expect.true_(reanimated_hand.flags.dead_dwarf)
    expect.false_(other_corpse.flags.dead_dwarf, 'a unit without a tomb is left alone')
    expect.str_find('Allowed 1 body part', mock_print.call_args[1][1])

    dfhack.run_script_with_env(env, 'fix/reanimated-corpses', {scripts={}}, '-q')
    expect.eq(1, mock_print.call_count, 'nothing left to mark')
end
