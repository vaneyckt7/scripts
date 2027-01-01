config = {
    target = 'gui/sandbox',
    mode = 'fortress'
}

function test.lists_conditions()
    dfhack.run_script('gui/sandbox')
    local listed = {}
    for _, effect in ipairs(df.global.world.arena.interactions) do
        listed[effect.arena_name] = true
    end
    dfhack.screen.dismiss(dfhack.gui.getCurViewscreen(true))
    -- the sandbox restores the game type one frame after it is dismissed
    delay_until(function() return df.global.gametype ~= df.game_type.DWARF_ARENA end)

    for _, name in ipairs{'Vampire', 'Necromancer', 'Werebeast', 'Cursed', 'Animated corpse'} do
        expect.true_(listed[name], name .. ' is not listed')
    end
    -- raised by a disturbed tomb: worlds made by older DF versions have no arena name for it
    expect.true_(listed['Disturbed dead'] or listed.Mummy, 'mummies are not listed')
end
