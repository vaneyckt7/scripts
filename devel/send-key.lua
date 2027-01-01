-- Send keys, one after another, to the current screen or a parent
local gui = require('gui')

local args = {...}
local depth = tonumber(args[#args])
if depth then table.remove(args) end
if #args == 0 then qerror('No key specified') end
for _, key in ipairs(args) do
    if not df.interface_key[key] then qerror('Unrecognized key: ' .. key) end
end

local function send_key(i)
    local scr = dfhack.gui.getCurViewscreen(true)
    for _ = 1, depth or 0 do
        scr = scr.parent
        if not scr then qerror('No screen at depth ' .. depth) end
    end
    gui.simulateInput(scr, args[i])
    if not args[i + 1] then return end
    -- DF ignores some keys until the screen has run a frame after the previous key. A closing screen, such as the menu that ran
    -- this command, takes over the frame that removes it, so wait until the same open screen is on top two frames in a row.
    local function send_next_key(last_top)
        local top = dfhack.gui.getCurViewscreen()
        if top == last_top and not dfhack.screen.isDismissed(top) then
            send_key(i + 1)
        else
            dfhack.timeout(1, 'frames', function() send_next_key(top) end)
        end
    end
    dfhack.timeout(1, 'frames', send_next_key)
end

send_key(1)

-- gui/launcher hides itself only while it runs this command: close it so that it does not come back and take the other keys
if args[2] then
    local launcher = reqscript('gui/launcher').view
    if launcher and not launcher._native.parent then launcher:dismiss() end
end
