-- Save the description of a selected unit or item in Markdown file in UTF-8
-- This script extracts the description of a selected unit or item and saves it
-- as a Markdown file encoded in UTF-8 in the root game directory.

local gui = require('gui')
local argparse = require('argparse')

-- Get world name for default filename
local worldName = dfhack.df2utf(dfhack.translation.translateName(df.global.world.world_data.name)):gsub(" ", "_")

local help, overwrite, filenameArg = false, false, nil
local positionals = argparse.processArgsGetopt({ ... }, {
    {'o', 'overwrite', handler=function() overwrite = true end},
    {'h', 'help',      handler=function() help = true end},
})

-- Extract non-option arguments (filename)
filenameArg = positionals[1]

if help then
    print(dfhack.script_help())
    return
end

-- Determine write mode and filename
local writemode = overwrite and 'w' or 'a'
local filename = 'markdown_' .. (filenameArg or worldName) .. '.md'

-- Utility functions
local function getFileHandle()
    local handle, error = io.open(filename, writemode)
    if not handle then
        qerror("Error opening file: " .. filename .. ". " .. error)
    end
    return handle
end

local function closeFileHandle(handle)
    handle:write('\n---\n\n')
    handle:close()
    if writemode == 'a' then
        print('\nData appended to "' .. 'Dwarf Fortress/' .. filename .. '"')
    elseif writemode == 'w' then
        print('\nData overwritten in "' .. 'Dwarf Fortress/' .. filename .. '"')
    end
end

local function reformat(str)
    -- [B] tags seem to indicate a new paragraph
    -- [R] tags seem to indicate a sub-blocks of text.Treat them as paragraphs.
    -- [P] tags seem to be redundant
    -- [C] tags indicate color. Remove all color information
    return str:gsub('%[B%]', '\n\n')
        :gsub('%[R%]', '\n\n')
        :gsub('%[P%]', '')
        :gsub('%[C:%d+:%d+:%d+%]', '')
        :gsub('\n\n+', '\n\n')
end

local function getNameRaceAgeProf(unit)
    --%s is a placeholder for a string, and %d is a placeholder for a number.
    return string.format("%s, %d years old %s.", dfhack.units.getReadableName(unit), df.global.cur_year - unit
        .birth_year, dfhack.units.getProfessionName(unit))
end

-- Main logic for item and unit processing
local item = dfhack.gui.getSelectedItem(true)
local unit = dfhack.gui.getSelectedUnit(true)

if not item and not unit then
    dfhack.printerr([[
Error: No unit or item is currently selected.
- To select a unit, click on it.
- For items that are installed as buildings (like statues or beds),
open the building's interface and click the magnifying glass icon.
Please select a valid target and try running the script again.]])
    -- Early return to avoid proceeding further if no unit or item is selected
    return
end

local log = getFileHandle()

local gps = df.global.gps
local mi = df.global.game.main_interface

-- Click the first tab label drawn on screen at or below row min_y, and return its row.
-- DF fills the sheet text only when a tab is clicked, and does not expose where the tabs are.
local function clickLabel(label, min_y)
    local w, h = dfhack.screen.getWindowSize()
    for y = min_y or 0, h - 1 do
        local row = {}
        for x = 0, w - 1 do
            local pen = dfhack.screen.readTile(x, y)
            row[#row + 1] = string.char(pen and pen.ch or 32)
        end
        local x = table.concat(row):find('%f[%w]' .. label .. '%f[%W]')
        if x then
            gps.mouse_x, gps.mouse_y = x, y -- one tile into the label
            gui.simulateInput(dfhack.gui.getDFViewscreen(), '_MOUSE_L')
            return y
        end
    end
end

if item then
    -- Item processing
    local itemRawName = dfhack.items.getDescription(item, 0, true)
    local itemRawDescription = mi.view_sheets.raw_description
    log:write('### ' ..
        dfhack.df2utf(itemRawName) .. '\n\n#### Description: \n' .. reformat(dfhack.df2utf(itemRawDescription)) .. '\n')
    print('Exporting description of the ' .. itemRawName)
    closeFileHandle(log)
elseif unit then
    -- Unit processing
    local vs = mi.view_sheets
    local function sheetOpen()
        return vs.open and vs.active_sheet == df.view_sheet_type.UNIT and vs.active_id == unit.id
    end
    local function writeUnit(unit_description_raw, unit_personality_raw)
        log:write('### ' ..
            dfhack.df2utf(getNameRaceAgeProf(unit)) ..
            '\n\n#### Description: \n' .. reformat(dfhack.df2utf(unit_description_raw)) .. '\n')
        if #unit_personality_raw > 0 then
            log:write('\n#### Personality: \n')
            for _, unit_personality in ipairs(unit_personality_raw) do
                log:write(reformat(dfhack.df2utf(unit_personality.value)) .. '\n')
            end
        end
        closeFileHandle(log)
    end
    print('Exporting Health/Description & Personality/Traits data for: \n' ..
        dfhack.df2console(getNameRaceAgeProf(unit)) .. '\nto "Dwarf Fortress/' .. filename .. '"')
    if not sheetOpen() then
        dfhack.printerr('The unit sheet is not open for this unit, so only its name is exported.')
        writeUnit('', {})
        return
    end
    -- Reads the tab labels off DF's own screen, drawn without DFHack windows such as gui/launcher on it.
    -- This runs in a screen's render, the one place where drawing DF's screen is safe.
    local TabReader = defclass(nil, gui.Screen)
    function TabReader:onRender()
        local function drawDF() dfhack.gui.getDFViewscreen(true):render(dfhack.getTickCount()) end
        drawDF()
        local health_y = sheetOpen() and clickLabel('Health')
        if health_y and vs.unit_health_active_tab == 4 then
            drawDF()
            clickLabel('Status', health_y + 1) -- a click on the subtab already shown does not reload its text
        end
        local desc = false
        if health_y and vs.unit_health_active_tab ~= 4 then
            drawDF() -- the Description subtab is drawn only after the Health tab has been shown
            desc = clickLabel('Description', health_y + 1) and vs.unit_health_active_tab == 4
        end
        local personality = desc and clickLabel('Personality') and vs.active_sub_tab == 10
        self:renderParent()
        -- a popup such as the DFHack logo menu, or an overlay, may cover a tab for a while
        self.tries = (self.tries or 0) + 1
        local want_personality = unit.status.current_soul ~= nil -- personality lives in the soul
        if not (desc and (personality or not want_personality)) and self.tries < 10 then return end
        self:dismiss()
        local unit_description_raw = desc and #vs.unit_health_raw_str > 0 and vs.unit_health_raw_str[0].value or ''
        if unit_description_raw == '' then
            dfhack.printerr('Could not load the description; keep the unit sheet open while the script runs.')
        elseif want_personality and not personality then
            dfhack.printerr('Could not load the personality; keep the Personality tab visible while the script runs.')
        end
        writeUnit(unit_description_raw, personality and vs.personality_raw_str or {})
    end
    -- a frame later, so gui/launcher does not take this screen for one the user is meant to use and close
    dfhack.timeout(1, 'frames', function() TabReader{}:show() end)
end
