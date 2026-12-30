-- Wakes up the sleeping

local addEmotionToUnit = reqscript('add-thought').addEmotionToUnit

local args = {...}
local burrows = {} --as:df.burrow[]
local bnames = {} --as:string[]

if not dfhack.isMapLoaded() then
    qerror('Map is not loaded.')
end

for _,v in ipairs(args) do
    local b = dfhack.burrows.findByName(v)
    if not b then
        qerror('Unknown burrow: '..v)
    end
    table.insert(bnames, v)
    table.insert(burrows, b)
end

local in_siege = false

function is_in_burrows(pos)
    if #burrows == 0 then
        return true
    end
    for _,v in ipairs(burrows) do
        if dfhack.burrows.isAssignedTile(v, pos) then
            return true
        end
    end
end

function wake_unit(unit)
    local job = unit.job.current_job
    if not job or job.job_type ~= df.job_type.Sleep then
        return
    end

    if job.completion_timer > 0 then
        unit.counters.unconscious = 0
        addEmotionToUnit(unit, df.unit_thought_type.Drowsy, df.emotion_type.GROUCHINESS, 0, 1, 0)
    elseif job.completion_timer < 0 then
        addEmotionToUnit(unit, df.unit_thought_type.Drowsy, df.emotion_type.GRUMPINESS, 0, 1, 0)
    end

    job.pos:assign(unit.pos)

    job.completion_timer = 0

    unit.path.dest:assign(unit.pos)
    unit.path.path.x:resize(0)
    unit.path.path.y:resize(0)
    unit.path.path.z:resize(0)

    unit.counters.job_counter = 0
end

-- Check siege for thought purpose
for _,v in ipairs(df.global.plotinfo.invasions.list) do
    if v.flags.siege and v.flags.active then
        in_siege = true
        break
    end
end

-- Stop rest
for _,v in ipairs(dfhack.units.getCitizens()) do
    local x,y,z = dfhack.units.getPosition(v)
    if x and is_in_burrows(xyz2pos(x,y,z)) then
        if not in_siege and v.military.squad_id < 0 then
            addEmotionToUnit(v, df.unit_thought_type.LackProtection, df.emotion_type.NERVOUSNESS, 0, 1, 0)
        end
        wake_unit(v)
    end
end

local place = 'the halls and tunnels'
if #bnames > 0 then
    if #bnames == 1 then
        place = bnames[1]
    else
        place = table.concat(bnames,', ',1,#bnames-1)..' and '..bnames[#bnames]
    end
end
dfhack.gui.showAnnouncement(
    'A loud siren sounds throughout '..place..', waking the sleeping and startling the awake.',
    COLOR_BROWN, true
)
