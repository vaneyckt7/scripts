config = {
    mode = 'fortress',
    target = 'gui/create-item',
}

local eventful = require('plugins.eventful')
local gui = require('gui')

local prompt -- the prompt that was shown last

config.wrapper = function(test_fn)
    local show = gui.Screen.show
    mock.patch(gui.Screen, 'show', function(self, ...)
        prompt = self
        return show(self, ...)
    end, test_fn)
end

local function press(key)
    gui.simulateInput(dfhack.gui.getCurViewscreen(true), key)
end

local function choose(name)
    prompt.subviews.list:setFilter(name)
    press('SELECT')
end

local function enter(text)
    prompt.subviews.edit:setText(text)
    press('SELECT')
end

local function expect_prompt(title, text)
    expect.eq(title, prompt.frame_title)
    expect.str_find(text, prompt.prompt or prompt.subviews.label.text)
end

function test.cancel_goes_back_one_prompt()
    local focus = dfhack.gui.getCurFocus(true)[1]
    local first_new_id = df.global.item_next_id

    dfhack.run_script('gui/create-item')
    expect_prompt('Wish', 'What item')
    choose('slab')
    expect_prompt('Wish: slab', 'what material')
    choose('green glass')
    expect_prompt('Wish: slab, green glass', 'What quality')
    press('LEAVESCREEN')
    expect_prompt('Wish: slab', 'what material')
    choose('inorganic')
    press('LEAVESCREEN')
    expect_prompt('Wish: slab', 'what material')
    press('LEAVESCREEN')
    expect_prompt('Wish', 'What item')
    choose('slab')
    press('_MOUSE_R')
    expect_prompt('Wish', 'What item')
    press('LEAVESCREEN')
    expect.eq(focus, dfhack.gui.getCurFocus(true)[1], 'cancelling the first prompt closes the tool')
    expect.eq(first_new_id, df.global.item_next_id)
end

function test.cancel_goes_back_between_corpse_piece_prompts()
    dfhack.run_script('gui/create-item')
    choose('body part')
    choose('bronze colossus')
    expect_prompt('Wish: body part, bronze colossus', 'What body part')
    choose('head')
    expect_prompt('Wish: body part, bronze colossus, head', 'What tissue layer')
    press('LEAVESCREEN')
    expect_prompt('Wish: body part, bronze colossus', 'What body part')
    press('LEAVESCREEN')
    expect_prompt('Wish: body part', 'What creature')
    press('LEAVESCREEN')
    press('LEAVESCREEN')
end

function test.create_after_going_back()
    local units = dfhack.units.getCitizens(true)
    local creator = units[#units]
    -- the selected unit is not visible to the script anymore while a prompt closes
    mock.patch(dfhack.gui, 'getSelectedUnit', mock.func(creator), function()
        dfhack.run_script('gui/create-item')
    end)
    choose('slab')
    press('LEAVESCREEN')
    choose('slab')
    choose('green glass')
    press('STRING_A050')
    expect_prompt('Wish: slab, green glass, +Finely-crafted+', 'What should the slab say')
    enter('a text that is too long to show in a title')
    enter('not a number')
    expect_prompt('Wish: slab, green glass, +Finely-crafted+, "a text that is too long t...', 'How many')
    press('LEAVESCREEN')
    expect_prompt('Wish: slab, green glass, +Finely-crafted+', 'What should the slab say')
    enter('hello')

    local id = df.global.item_next_id
    enter('1')
    expect.eq(id + 1, df.global.item_next_id)
    local slab = df.item.find(id)
    expect.eq(df.item_type.SLAB, slab:getType())
    expect.eq('green glass', dfhack.matinfo.decode(slab):toString())
    expect.eq(df.item_quality.FinelyCrafted, slab:getQuality())
    expect.eq('hello', slab.description)
    expect.table_eq(copyall(creator.pos), copyall(slab.pos))
    dfhack.items.remove(slab)
end

function test.reaction_unit_is_creator()
    local units = dfhack.units.getCitizens(true)
    local creator = units[#units]
    dfhack.run_script('gui/create-item', '--startup')
    eventful.onReactionComplete.hackWishP({ code = 'DFHACK_WISH' }, nil, creator)
    -- a reaction with two products opens two wishes
    local first_wish_prompt = prompt
    eventful.onReactionComplete.hackWishP({ code = 'DFHACK_WISH' }, nil, creator)
    eventful.onReactionComplete.hackWishP = nil
    choose('door')
    choose('green glass')

    local id = df.global.item_next_id
    press('STRING_A048')
    expect.eq(id + 1, df.global.item_next_id)
    local door = df.item.find(id)
    expect.table_eq(copyall(creator.pos), copyall(door.pos))
    dfhack.items.remove(door)

    prompt = first_wish_prompt
    choose('door')
    expect_prompt('Wish: door', 'what material')
    press('LEAVESCREEN')
    press('LEAVESCREEN')
end
