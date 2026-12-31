config.target = 'gui/mod-manager'

local mod_manager = reqscript('gui/mod-manager')

-- installed is a list of {id, numeric version, displayed version}
local function find_mod_updates(installed, modlist)
    local viewscreen = {
        base_available_id = {},
        base_available_numeric_version = {},
        base_available_displayed_version = {},
    }
    for _, mod in ipairs(installed) do
        table.insert(viewscreen.base_available_id, {value=mod[1]})
        table.insert(viewscreen.base_available_numeric_version, mod[2])
        table.insert(viewscreen.base_available_displayed_version, {value=mod[3]})
    end
    return mod_manager.find_mod_updates(viewscreen, modlist)
end

function test.find_mod_updates()
    local installed = {{'a', 9, '0.9'}, {'a', 10, '1.0'}, {'a', 2, '0.2'}, {'b', 3, '3'}, {'c', 4, '4'}}
    local modlist = {
        {id='c', version=5}, -- the saved version is no longer installed, only an older one
        {id='gone', version=1},
        {id='b', version=3},
        {id='a', version=9},
    }
    local updates, missing = find_mod_updates(installed, modlist)
    expect.table_eq({
        {mod=modlist[1], version=4, displayed_version='4'},
        {mod=modlist[4], version=10, displayed_version='1.0'},
    }, updates)
    expect.table_eq({'gone'}, missing)
end
