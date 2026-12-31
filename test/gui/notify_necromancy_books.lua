local notifications = reqscript('internal/notify/notifications')

config = {
    target = 'gui/notify',
    mode = 'fortress',
}

function test.necromancy_books()
    local notification = notifications.NOTIFICATIONS_BY_NAME.necromancy_books
    local all_contents = df.global.world.written_contents.all
    local tools = df.global.world.items.other.TOOL
    local in_play = df.global.world.items.other.IN_PLAY
    local num_contents, num_tools = #all_contents, #tools
    local citizen = dfhack.units.getCitizens(true)[1]
    local x, y, z = dfhack.units.getPosition(citizen)

    local content = df.written_content:new()
    content.id = df.global.written_content_next_id
    content.refs:insert('#', {new=df.general_ref_interactionst,
        interaction_id=df.global.world.raws.interactions.all[0].id})
    local books = {}
    for i = 1, 2 do
        books[i] = df.item_toolst:new()
        books[i].id = -103 + i
        books[i].pos:assign{x=x, y=y, z=z}
        books[i].improvements:insert('#', {new=df.itemimprovement_pagesst, contents={content.id}})
    end
    local book = books[1]
    local year = -10 -- the notification looks for new books when the date changes

    local function expect_not_counted(comment)
        expect.eq('1 necromancy book', notification.dwarf_fn(), comment)
    end

    dfhack.with_finalize(function()
        while in_play[0].id < -100 do in_play:erase(0) end
        tools:resize(num_tools)
        all_contents:resize(num_contents)
        for _, b in ipairs(books) do b:delete() end
        content:delete()
    end, curry(mock.patch, dfhack.world, 'ReadCurrentYear', function() return year end, function()
        for i, b in ipairs(books) do
            in_play:insert(i-1, b)
            tools:insert('#', b)
        end
        expect.nil_(notification.dwarf_fn(), 'nothing about secrets is written in them')
        all_contents:insert('#', content)
        expect.nil_(notification.dwarf_fn(), 'still the same day')
        year = year - 1
        expect.eq('2 necromancy books', notification.dwarf_fn())

        for _, flag in ipairs{'forbid', 'trader', 'garbage_collect', 'removed'} do
            book.flags[flag] = true
            expect_not_counted(flag)
            book.flags[flag] = false
        end

        book.general_refs:insert('#', {new=df.general_ref_building_display_furniturest, building_id=-1})
        expect.eq('2 necromancy books', notification.dwarf_fn(), 'assigned to a pedestal, but not there yet')
        dfhack.with_temp_object(df.building_display_furniturest:new(), function(pedestal)
            mock.patch(dfhack.items, 'getHolderBuilding', function(item) return item == book and pedestal or nil end, function()
                expect_not_counted('on display')
            end)
        end)

        mock.patch(dfhack.maps, 'isTileVisible', mock.func(false), function()
            expect.nil_(notification.dwarf_fn(), 'undiscovered')
        end)

        book.flags.in_inventory = true
        book.general_refs:insert('#', {new=df.general_ref_unit_holderst, unit_id=citizen.id})
        expect.eq('2 necromancy books', notification.dwarf_fn(), 'carried')
        mock.patch(dfhack.units, 'isHidden', mock.func(true), function()
            expect_not_counted('carried by an ambusher')
        end)
        mock.patch(dfhack.units, 'isActive', mock.func(false), function()
            expect_not_counted('carried by a unit that has not arrived yet')
        end)

        in_play:erase(0)
        expect_not_counted('left the map since the last search')
        in_play:insert(0, book)

        local zoomed_to = mock.func()
        mock.patch(dfhack.gui, 'revealInDwarfmodeMap', zoomed_to, function()
            local state = notification.on_click(nil, false)
            expect.eq(books[1].id, state)
            state = notification.on_click(state, false)
            expect.eq(books[2].id, state)
            expect.eq(books[1].id, notification.on_click(state, true))
            expect.table_eq({x=x, y=y, z=z}, zoomed_to.call_args[1][1])
        end)
    end))
end
