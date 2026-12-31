config.mode = 'fortress'
config.target = 'warn-stranded'

local warn_stranded = reqscript('warn-stranded')

function test.recompute_pathing()
    local world = df.global.world
    local units = dfhack.units.getCitizens(true)
    expect.lt(1, #units, 'needs two citizens')
    local stranded = {{units={units[1], units[2]}, walkGroup=1}}
    world.reindex_pathfinding = false -- it is still set after loading a fort
    local screen = warn_stranded.WarningScreen{groups=stranded}:show()
    local list = screen.subviews.list
    dfhack.with_finalize(function() screen:dismiss() end, function()
        local move_camera = mock.func()
        mock.patch({
            {warn_stranded, 'getStrandedGroups', function() return stranded, {}, 2 end},
            {dfhack.gui, 'revealInDwarfmodeMap', move_camera},
        }, function()
            list:setSelected(2)
            screen:onInput{CUSTOM_R=true}
            expect.true_(world.reindex_pathfinding)
            stranded = {{units={units[2], units[1]}, walkGroup=1}}
            screen:onRender()
            expect.eq(units[1].id, list:getChoices()[1].data.unit.id, 'must wait for the game')

            world.reindex_pathfinding = false
            screen:onRender()
            local row, choice = list:getSelected()
            expect.eq(1, row)
            expect.eq(units[2].id, choice.data.unit.id, 'the same citizen stays selected')
            expect.eq(1, move_camera.call_count, 'only the player moves the camera')

            screen:onInput{CUSTOM_R=true}
            stranded = {}
            world.reindex_pathfinding = false -- an unpaused game can do this before the next frame is drawn
            screen:onRender()
            expect.true_(screen:isDismissed())
        end)
        world.reindex_pathfinding = true -- the test cleared it, so let the game do the real work
    end)
end

function test.recompute_from_elsewhere()
    local world = df.global.world
    mock.patch(world, 'reindex_pathfinding', false, function()
        local stranded = {{units={dfhack.units.getCitizens(true)[1]}, walkGroup=1}}
        local screen = warn_stranded.WarningScreen{groups=stranded}:show()
        screen.saved_pause_state = false -- as if the game ran before the dialog paused it
        screen.raise = function() screen.raised = not screen:isDismissed() end
        dfhack.with_finalize(function() screen:dismiss() end, function()
            mock.patch(warn_stranded, 'getStrandedGroups', function() return {}, {} end, function()
                screen:onRender()
                world.reindex_pathfinding = true
                screen:onRender()
                expect.false_(screen:isDismissed(), 'must wait for the game')
                world.reindex_pathfinding = false
                screen:onRender()
                expect.true_(screen:isDismissed())
                expect.true_(df.global.pause_state, 'closing by itself must not unpause the game')
                expect.true_(screen.raised, 'the game freezes if a dismissed screen is not on top')
            end)
        end)
    end)
end
