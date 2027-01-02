config = {
    mode = 'fortress',
    target = 'gui/autodump',
}

local function with_filled_barrel(fn)
    local unit = dfhack.units.getCitizens(true)[1]
    local wood = dfhack.matinfo.find('PLANT:TOWER_CAP:WOOD') or dfhack.matinfo.find('INORGANIC:IRON')
    local function create(item_type)
        return dfhack.items.createItem(unit, item_type, -1, wood.type, wood.index)[1]
    end
    local barrel, content = create(df.item_type.BARREL), create(df.item_type.BLOCKS)
    local last_content = create(df.item_type.BLOCKS)
    local toad_race = dfhack.matinfo.find('CREATURE:TOAD:MUSCLE').index
    local vermin = dfhack.items.createItem(unit, df.item_type.VERMIN, -1, toad_race, 0, true)[1]
    vermin.flags.removed = true -- not created on the ground, where it would escape; moveToContainer needs this and clears it
    local job = df.job:new()
    dfhack.job.linkIntoWorld(job, true)
    local was_paused = dfhack.world.ReadPauseState()
    local _, env = dfhack.run_script('gui/autodump')
    local view = env.view -- cleared when the screen is dismissed
    dfhack.with_finalize(function()
        view:dismiss()
        barrel.world_data_id, last_content.world_data_id = -1, -1
        dfhack.job.removeJob(job)
        for _,item in ipairs{content, vermin, last_content, barrel} do
            if not item.flags.removed then dfhack.items.remove(item) end
        end
        dfhack.world.SetPauseState(was_paused)
    end, function()
        expect.true_(dfhack.items.moveToContainer(content, barrel))
        expect.true_(dfhack.items.moveToContainer(vermin, barrel))
        expect.true_(dfhack.items.moveToContainer(last_content, barrel))
        expect.true_(dfhack.job.attachJobItem(job, content, df.job_role_type.Reagent, -1, -1))
        view.window.selected_items.list = {barrel}
        fn(view, barrel, content, vermin, last_content)
    end)
end

function test.destroy_container_keeps_contents()
    with_filled_barrel(function(view, barrel, content)
        local pos = copyall(barrel.pos)
        view.window:do_destroy()
        expect.true_(view.force_pause)
        view:dismiss()
        expect.true_(barrel.flags.removed)
        expect.false_(content.flags.removed)
        expect.true_(content.flags.on_ground)
        expect.table_eq(pos, copyall(content.pos))
        expect.eq(nil, dfhack.items.getContainer(content))
        -- a job that uses the contents is not canceled
        expect.ne(nil, dfhack.items.getSpecificRef(content, df.specific_ref_type.JOB))
        expect.true_(content.flags.in_job)
    end)
end

local function check_container_is_kept(view, barrel, content)
    view.window:do_destroy()
    view.window.selected_items.list = {barrel}
    view.window:do_destroy() -- must not save the hidden and forbidden flags that the first time has set
    expect.printerr_match('Could not destroy', function() view:dismiss() end)
    expect.false_(barrel.flags.removed)
    expect.false_(barrel.flags.hidden)
    expect.false_(barrel.flags.forbid)
    expect.eq(barrel, dfhack.items.getContainer(content))
    expect.true_(content.flags.in_job)
end

function test.keep_container_if_it_cannot_be_removed()
    with_filled_barrel(function(view, barrel, content, vermin)
        barrel.world_data_id = 0
        check_container_is_kept(view, barrel, content)
        expect.eq(barrel, dfhack.items.getContainer(vermin))
    end)
end

-- items that are moved to the ground at pos start to fall
local function without_floor(pos, fn)
    local x, y, old_tiletypes = pos.x % 16, pos.y % 16, {}
    for z=pos.z-1,pos.z do
        local tiletypes = dfhack.maps.getTileBlock(pos.x, pos.y, z).tiletype
        old_tiletypes[tiletypes] = tiletypes[x][y]
        tiletypes[x][y] = df.tiletype.OpenSpace
    end
    dfhack.with_finalize(function()
        for tiletypes,old_tiletype in pairs(old_tiletypes) do tiletypes[x][y] = old_tiletype end
    end, fn)
end

function test.put_contents_back_if_one_cannot_be_moved()
    with_filled_barrel(function(view, barrel, content, vermin, last_content)
        last_content.world_data_id = 0
        without_floor(copyall(barrel.pos), function() check_container_is_kept(view, barrel, content) end)
        expect.eq(barrel, dfhack.items.getContainer(last_content))
        expect.eq(nil, dfhack.items.getContainer(vermin))
    end)
end

function test.undone_destroy_keeps_item_when_window_closes()
    with_filled_barrel(function(view, barrel)
        view.window:do_destroy()
        view.window:undo_destroy()
        expect.false_(view.force_pause)
        view:dismiss()
        expect.false_(barrel.flags.removed)
        expect.false_(barrel.flags.hidden)
    end)
end

function test.skip_container_with_creature()
    with_filled_barrel(function(view, barrel)
        barrel.general_refs:insert('#', {new=df.general_ref_contains_unitst, unit_id=-1})
        expect.printerr_match('there is a creature inside', function() view.window:do_destroy() end)
        expect.false_(view.force_pause)
        view:dismiss()
        expect.false_(barrel.flags.removed)
        expect.false_(barrel.flags.hidden)
    end)
end
