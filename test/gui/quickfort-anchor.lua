config.target = 'gui/quickfort'

local q = reqscript('gui/quickfort')

local gui = require('gui')
local guidm = require('gui.dwarfmode')

-- returns the pen characters drawn on the map tiles of level view_z (default 5) when the anchor is at 5, 5, 5
local function get_drawn(preview, anchor_visible, view_z, mode)
    local anchor, drawn = xyz2pos(5, 5, 5), {}
    local window = q.Quickfort{}
    window.blueprint_name, window.mode = 'bp.csv', mode or 'dig'
    window.saved_cursor, window.saved_preview, window.dirty = anchor, preview, false
    local function render_map_overlay(get_pen, bounds)
        for y = bounds.y1, bounds.y2 do
            for x = bounds.x1, bounds.x2 do
                local pen = get_pen(xyz2pos(x, y, view_z or 5))
                if pen then drawn[x..','..y] = string.char(pen.ch) end
            end
        end
    end
    mock.patch({
            {q.Quickfort.super, 'onRenderFrame', function() end},
            {dfhack.gui, 'getMousePos', function() return anchor end},
            {gui, 'blink_visible', function(delay) return delay == 500 or anchor_visible end},
            {guidm, 'renderMapOverlay', render_map_overlay},
        },
        function() window:onRenderFrame() end)
    return drawn
end

function test.anchor_alternates_with_its_preview_tile()
    local preview = {tiles={[5]={[5]={[5]=false, [6]=true}}}, total_tiles=2,
                     bounds={[5]={x1=5, x2=6, y1=5, y2=5}}}
    expect.table_eq({['5,5']='o', ['6,5']='x'}, get_drawn(preview, true))
    expect.table_eq({['5,5']='X', ['6,5']='x'}, get_drawn(preview, false))
end

function test.anchor_outside_of_blueprint_tiles()
    local preview = {tiles={[5]={[5]={[7]=true}}}, total_tiles=1,
                     bounds={[5]={x1=7, x2=7, y1=5, y2=5}}}
    expect.table_eq({['5,5']='o', ['7,5']='x'}, get_drawn(preview, true))
    expect.table_eq({['7,5']='x'}, get_drawn(preview, false))
end

function test.anchor_on_level_without_blueprint_tiles()
    local preview = {tiles={[4]={[5]={[5]=true}}}, total_tiles=1,
                     bounds={[4]={x1=5, x2=5, y1=5, y2=5}}}
    expect.table_eq({['5,5']='o'}, get_drawn(preview, true))
    -- the player can look at another level while the blueprint position is locked
    expect.table_eq({}, get_drawn(preview, true, 6))
end

function test.anchor_shown_when_all_blueprint_tiles_are_skipped()
    -- for example, a dig blueprint skips tiles that have a building on them
    expect.table_eq({['5,5']='o'}, get_drawn({tiles={}, bounds={}, total_tiles=0}, true))
end

function test.no_anchor_for_help_text_blueprint()
    expect.table_eq({}, get_drawn({tiles={}, bounds={}, total_tiles=0}, true, 5, 'notes'))
end
