-- List, create, or change wild colonies (eg honey bees)
-- By PeridexisErrant and Warmist

local argparse = require('argparse')
local guidm = require('gui.dwarfmode')
local weightedChoice = reqscript('idle-crafting').weightedChoice

function findVermin(target_verm)
    for k,v in ipairs(df.global.world.raws.creatures.all) do
        if v.creature_id == target_verm then
            return k
        end
    end
    qerror("No vermin found with name: "..target_verm)
end

function list_colonies()
    for idx, col in pairs(df.global.world.event.vermin_colonies) do
        local race = df.global.world.raws.creatures.all[col.race].creature_id
        print(race..'    at  '..col.pos.x..', '..col.pos.y..', '..col.pos.z)
    end
end

function convert_vermin_to(target_verm)
    local vermin_id = findVermin(target_verm)
    local changed = 0
    for _, verm in pairs(df.global.world.event.vermin_colonies) do
        verm.race = vermin_id
        verm.caste = -1 -- check for queen bee?
        verm.amount = 18826
        verm.visible = true
        changed = changed + 1
    end
    print('Converted '..changed..' colonies to '..target_verm)
end

function place_vermin(target_verm)
    local pos = guidm.getCursorPos()
    if not pos then
        qerror("Cursor must be pointing somewhere")
    end
    local verm = df.vermin:new()
    verm.race = findVermin(target_verm)
    verm.flags.is_colony = true
    verm.caste = -1 -- check for queen bee?
    verm.amount = 18826
    verm.visible = true
    verm.pos:assign(pos)
    df.global.world.event.vermin_colonies:insert("#", verm)
    df.global.world.event.vermin:insert("#", verm)
end

function spawn_vermin(target_verm, amount)
    local pos = guidm.getCursorPos()
    if not pos then
        qerror("Cursor must be pointing somewhere")
    end
    local race = findVermin(target_verm)
    local creature = df.global.world.raws.creatures.all[race]
    if not creature.flags.SMALL_RACE then
        qerror(target_verm.." is not a vermin creature")
    end
    local tiletype = dfhack.maps.getTileType(pos)
    -- vermin inside solid rock never get out; they do leave fortifications and brook beds, which are basic_shape Wall too
    if not tiletype or df.tiletype.attrs[tiletype].shape == df.tiletype_shape.WALL then
        qerror("Cursor must be on a map tile that is not a wall")
    end
    -- vermin that cannot fly hang in open air forever if they are two or more levels above the ground;
    -- the tile under a bridge, grate or hatch cover is still open air, but it can be walked on
    if df.tiletype.attrs[tiletype].shape == df.tiletype_shape.EMPTY and dfhack.maps.getWalkableGroup(pos) == 0 then
        for _, caste in ipairs(creature.caste) do
            if not caste.flags.FLIER then
                qerror(target_verm.." cannot fly, so the cursor must not be in open air")
            end
        end
    end
    for _ = 1, amount do
        local verm = df.vermin:new()
        verm.race = race
        -- weighted, so honey bees are nearly all workers; nil if a modded creature has only zero ratios
        verm.caste = weightedChoice(creature.pop_ratio) or 0
        verm.amount = 1
        verm.visible = true
        -- without this they count toward the game's limit on wild vermin, and new wild ones stop appearing
        verm.flags.is_roaming_colony = true
        verm.category = df.vermin_category.Grounder
        verm.pos:assign(pos)
        -- the default of 0 is a real wild population, which these vermin do not belong to
        verm.population.region_x = -1
        verm.population.region_y = -1
        verm.population.population_idx = -1
        df.global.world.event.vermin:insert("#", verm)
    end
    print(('Spawned %d %s'):format(amount, target_verm))
end

local args = {...}
local target_verm = args[2] or "HONEY_BEE"

if args[1] == 'help' or args[1] == '?' then
    print(dfhack.script_help())
elseif args[1] == 'convert' then
    convert_vermin_to(target_verm)
elseif args[1] == 'place' then
    place_vermin(target_verm)
elseif args[1] == 'spawn' then
    spawn_vermin(target_verm, argparse.positiveInt(args[3] or 1, 'amount'))
else
    if #df.global.world.event.vermin_colonies < 1 then
        dfhack.printerr('There are no colonies on the map.')
    end
    list_colonies()
end
