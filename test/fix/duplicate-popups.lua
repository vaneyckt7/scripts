config.target = 'fix/duplicate-popups'

local duplicate_popups = reqscript('fix/duplicate-popups')

local popups = df.global.world.status.popups

local function clear_popups()
    for _,popup in ipairs(popups) do
        popup:delete()
    end
    popups:resize(0)
end

config.wrapper = function(test_fn)
    dfhack.with_finalize(clear_popups, test_fn)
end

local function add_popup(text, portrait_hfid)
    popups:insert('#', {new=true, text=text, portrait_hfid=portrait_hfid or -1})
end

local function get_texts()
    local texts = {}
    for _,popup in ipairs(popups) do
        table.insert(texts, popup.text)
    end
    return texts
end

function test.no_popups()
    duplicate_popups.remove_duplicates()
    expect.eq(0, #popups)
end

function test.keeps_first_of_each_text_in_order()
    for _,text in ipairs{'a', 'a', 'b', 'a', 'c', 'b', 'b'} do
        add_popup(text)
    end
    local first = popups[0]
    duplicate_popups.remove_duplicates()
    expect.table_eq({'a', 'b', 'c'}, get_texts())
    expect.eq(first, popups[0])
end

function test.keeps_same_text_with_other_portrait()
    add_popup('a', 1)
    add_popup('a', 2)
    add_popup('a', 1)
    duplicate_popups.remove_duplicates()
    expect.table_eq({'a', 'a'}, get_texts())
end
