-- Removes waiting popup announcements that repeat one that is already in the queue
--@ enable = true
--@ module = true

timer = timer or nil

local popups = df.global.world.status.popups

function isEnabled()
    return timer ~= nil
end

function remove_duplicates()
    if #popups < 2 then return end
    local seen, i = {}, 0
    -- the first popup is the one on screen; it can't repeat an earlier one, so it always stays
    while i < #popups do
        local popup = popups[i]
        local key = popup.portrait_hfid .. ' ' .. popup.text
        if seen[key] then
            popups:erase(i)
            popup:delete()
        else
            seen[key] = true
            i = i + 1
        end
    end
end

-- counts frames, not ticks, since popups pause the game
local function check_every_frame()
    remove_duplicates()
    timer = dfhack.timeout(1, 'frames', check_every_frame)
end

if dfhack_flags.module then
    return
end

if not dfhack_flags.enable then
    remove_duplicates()
    return
end

if timer then
    dfhack.timeout_active(timer, nil)
    timer = nil
end
if dfhack_flags.enable_state then
    check_every_frame()
end
