-- load a save or the arena non-interactively - intended to be run on startup

local gui = require('gui')
local script = require('gui.script')
local utils = require('utils')

local folder_name = ({...})[1] or qerror("No folder name given")

local title = dfhack.gui.getViewscreenByType(df.viewscreen_titlest, 0) or
    qerror("Can't find the title screen")
-- the clicks below would land in Settings, Mods or a screen opened from the menu
local top = dfhack.gui.getDFViewscreen(true)
if not dfhack.gui.matchFocusString('title/Default', top) then
    qerror(("Close %s first"):format(dfhack.gui.getFocusStrings(top)[1]))
end
-- the focus string does not show these prompts
if title.deleting_savegame_game or title.deleting_savegame_world or title.deleting_region then
    qerror("Close the delete prompt first")
end

local function find_save(headers)
    for idx, header in ipairs(headers) do
        if header.filename_noext == folder_name then return idx, header end
    end
end

local function wait_for(what, done)
    local deadline = dfhack.getTickCount() + 10000
    while not done() do
        if dfhack.getTickCount() > deadline then
            qerror("load-save: timed out waiting for " .. what)
        end
        script.sleep(1, 'frames')
    end
end

local function in_mode(mode)
    return function() return title.mode == mode end
end

local function loading()
    return dfhack.gui.getViewscreenByType(df.viewscreen_loadgamest, 0)
end

local function click(screen, x, y)
    local gps = df.global.gps
    gps.mouse_x, gps.mouse_y = x, y
    gps.precise_mouse_x = gps.mouse_x * gps.tile_pixel_x
    gps.precise_mouse_y = gps.mouse_y * gps.tile_pixel_y
    gui.simulateInput(screen, '_MOUSE_L')
end

-- The title screen takes only mouse clicks. Its menu and lists start on the same
-- row and their entries are 3 rows tall with no gap between them. Entry 0 is the
-- top one; a list is scrolled to bring its entry there. The menu and lists start one
-- row higher for each menu entry after the sixth (e.g. 2 rows with 8 entries).
local function click_entry(entry, what, done)
    local sw, sh = dfhack.screen.getWindowSize()
    local top = (sh < 60 and 25 or (sh // 2) + 3) - math.max(0, #title.menu_line_id - 6)
    click(title, sw // 2, top + 3 * entry)
    wait_for(what, done)
end

-- errors raised in the functions below are printed without the script name, so they add it
local function go_to_main_menu()
    while title.mode ~= df.title_mode_type.MAIN_MENU do
        local mode = title.mode
        gui.simulateInput(title, 'LEAVESCREEN')
        wait_for("the main menu", function() return title.mode ~= mode end)
    end
end

local function arena_screen()
    return dfhack.gui.getViewscreenByType(df.viewscreen_new_arenast, 0)
end

local function has_installed_mods()
    for _, mod in ipairs(df.global.game.mod_manager.mod_header) do
        if not mod.flags.vanilla then return true end
    end
    return false
end

local function load_arena()
    -- with a DFHack window between the title and arena screens, DF unloads the arena again after loading it
    if dfhack.gui.getCurViewscreen() ~= title then
        print("Close the DFHack window to load the arena")
    end
    while true do
        -- checked first: a title screen that is closing can be on top for a moment
        if dfhack.gui.getDFViewscreen(true) ~= title then
            qerror("load-save: the title screen was left before the arena could load")
        end
        if dfhack.gui.getCurViewscreen() == title then break end
        script.sleep(1, 'frames')
    end
    go_to_main_menu()
    local entry = utils.linear_index(title.menu_line_id, df.main_choice_type.TestingArena) or
        qerror("load-save: can't find the 'Object testing arena' option")
    click_entry(entry, "the arena screen", arena_screen)

    -- the "Create arena" button keeps its distance to the bottom right corner of the interface,
    -- which is narrower than the window when DF's interface width setting is below 100%
    local rect = gui.get_interface_rect()
    -- with mods installed, two more buttons are to the right of it
    click(arena_screen(), rect.x2 - (has_installed_mods() and 62 or 35), rect.y2 - 3)
    wait_for("the arena to start loading", function()
        local arena = arena_screen()
        return arena and arena.raw_load
    end)
    print("Loading the object testing arena")

    while arena_screen() do script.sleep(1, 'frames') end
    if not dfhack.world.isArena() then
        dfhack.printerr("load-save: the object testing arena did not load")
    end
end

local function load_save(id1, id2)
    go_to_main_menu()
    if title.menu_line_id[0] ~= df.main_choice_type.Continue then
        qerror("load-save: can't find the 'Continue active game' option")
    end
    click_entry(0, "the world list", in_mode(df.title_mode_type.CONTINUE_ACTIVE_WORLD))

    local world_idx
    for idx, world in ipairs(title.savegame_header_world) do
        if world.world_header.id1 == id1 and world.world_header.id2 == id2 then
            world_idx = idx
            break
        end
    end
    if not world_idx then qerror("load-save: can't find the world of save: " .. folder_name) end
    title.scroll_position_world_choice = world_idx
    click_entry(0, "the save list", in_mode(df.title_mode_type.CONTINUE_ACTIVE))

    local save_idx = find_save(title.savegame_header_game) or
        qerror("load-save: can't find save " .. folder_name .. " in its world")
    title.scroll_position_game_choice = save_idx
    click_entry(0, "the save to start loading", loading)
    print("Loading save: " .. folder_name)

    -- a wrong click would load another save, and a failed load ends without any other warning
    while loading() do script.sleep(1, 'frames') end
    local loaded = df.global.world.cur_savegame.save_dir
    if not dfhack.isWorldLoaded() then
        dfhack.printerr("load-save: " .. folder_name .. " did not load")
    elseif loaded ~= folder_name then
        dfhack.printerr(("load-save: loaded %s instead of %s"):format(loaded, folder_name))
    end
end

if folder_name == '--arena' then
    script.start(load_arena)
    return
end

local _, save = find_save(title.savegame_header)
if not save then qerror("Can't find save: " .. folder_name) end
-- pass the world's ids, not the header: the title screen may rebuild its lists
script.start(load_save, save.world_header.id1, save.world_header.id2)
