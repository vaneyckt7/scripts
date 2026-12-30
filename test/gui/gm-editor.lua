config.target = 'gui/gm-editor'

local gm_editor = reqscript('gui/gm-editor')

local function get_text(target, field)
    return gm_editor.GmEditorUi.getStringValue({helpers=true}, {target=target}, field)
end

function test.one_byte_numbers_show_their_character()
    dfhack.with_temp_object(df.burrow:new(), function(burrow)
        burrow.tile = 43
        expect.eq('43 (+)', get_text(burrow, 'tile'))
        burrow.tile = 219
        expect.eq('219 (\219)', get_text(burrow, 'tile'))
        burrow.tile = 0
        expect.eq('0', get_text(burrow, 'tile'))
        burrow.id = 43
        expect.eq('43', get_text(burrow, 'id'))
    end)
end

function test.negative_number_shows_the_character_of_its_byte()
    dfhack.with_temp_object(df.activity_info:new(), function(meeting)
        meeting.worstroomrank = -37
        expect.eq('-37 (\219)', get_text(meeting, 'worstroomrank'))
    end)
end

function test.globals_show_what_their_number_means()
    local gametype = df.global.gametype
    expect.eq(('%d (%s)'):format(gametype, df.game_type[gametype]), get_text(df.global, 'gametype'))
end
