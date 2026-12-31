local helpdb = require('helpdb')
local launcher = reqscript('gui/launcher')

config = {
    mode = 'none',
    target = 'gui/launcher',
}

local NAME = 'RemoteFortressReader_version'

local function get_options(view)
    local names = {}
    for _,choice in ipairs(view.subviews.autocomplete_list:getChoices()) do
        table.insert(names, choice.text)
    end
    return names
end

local function with_launcher(fn)
    -- the default filter hides the tool, because it is tagged "dev"
    mock.patch(launcher, '_tag_filter', {includes={}, excludes={}}, function()
        local view = launcher.LauncherUI{}:show()
        dfhack.with_finalize(function() view:dismiss() end, function() fn(view) end)
    end)
end

function test.finds_name_in_any_casing()
    with_launcher(function(view)
        for text,name in pairs{[NAME]=NAME, [NAME:lower()]=NAME, [NAME:upper()..' arg']=NAME, [':'..NAME]=NAME,
                ['GUI/Launcher']='gui/launcher'} do
            view:on_edit_input('')
            view:on_edit_input(text)
            expect.eq(name, view.subviews.help.cur_entry, text)
            expect.eq(name, get_options(view)[1], text)
        end
    end)
end

function test.lists_name_with_capitals_for_partial_word()
    with_launcher(function(view)
        for _,text in ipairs{'RemoteFortressReader_v', 'remotefortressreader_v', 'READER_V'} do
            view:on_edit_input(text)
            expect.table_eq({NAME}, get_options(view), text)
        end
    end)
end

function test.tag_wins_over_same_name_with_capitals()
    with_launcher(function(view)
        mock.patch(helpdb, 'is_tag', function(str) return str == NAME:lower() end, function()
            view:on_edit_input(NAME:lower())
            expect.eq('Tagged tools', view.subviews.autocomplete_label.text[1].text)
            view:on_edit_input(NAME)
            expect.eq(NAME, get_options(view)[1])
        end)
    end)
end

function test.selecting_an_option_corrects_the_casing()
    with_launcher(function(view)
        view.subviews.edit:set_text(NAME:lower())
        view:onInput{CHANGETAB=true}
        expect.eq(NAME..' ', view.subviews.editfield.text)
    end)
end

function test.run_counts_the_real_name_and_lists_names_with_capitals_again()
    with_launcher(function(view)
        local data = {}
        mock.patch({
            {launcher, 'history', {}},
            {launcher, 'user_freq', {data=data, write=function() end}},
            {dfhack, 'addCommandToHistory', function() end},
            {dfhack, 'run_command_silent', function() launcher.names_with_capitals = {} return '' end},
        }, function() view:run_command(true, NAME:lower()) end)
        expect.table_eq({[NAME]=1}, data)
        view:on_edit_input('reader_v')
        expect.table_eq({NAME}, get_options(view))
    end)
end

function test.open_launcher_lists_names_with_capitals_again_after_a_world_loads()
    local function world_loaded() dfhack.onStateChange['gui/launcher'](SC_WORLD_LOADED) end
    with_launcher(function(view)
        local main = view.subviews.main
        view.subviews.edit:set_text('reader_v')
        mock.patch(helpdb, 'search_entries', function() return {} end, function()
            world_loaded()
            main:refresh_autocomplete()
        end)
        -- the open launcher keeps functions from before this run, so both must use the same list
        mock.patch(launcher, 'view', view, function() dfhack.run_script('gui/launcher', '--minimal') end)
        launcher.names_with_capitals = {}
        world_loaded()
        main:refresh_autocomplete()
        expect.table_eq({NAME}, get_options(view))
    end)
end
