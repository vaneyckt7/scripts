--@ module=true

local argparse = require('argparse')

-- sometimes, planted seeds lose their 'in_building' flag. This causes massive
-- amounts of job cancellation spam as everyone tries, then fails, to re-plant
-- the seeds.
local function fix_seeds(quiet)
    local count = 0
    for _,v in ipairs(df.global.world.items.other.SEEDS) do
        if (not v.flags.in_job) and (not v.flags.in_building) then
            local bld = dfhack.items.getHolderBuilding(v)
            if bld and bld:isFarmPlot() then
                v.flags.in_building = true
                for _,i in ipairs(bld.contained_items) do
                    if i.item.id == v.id then
                        i.use_mode = df.building_item_role_type.PERM
                    end
                end
                count = count + 1
            end
        end
    end
    if not quiet or count > 0 then
        print(('fix/general-strike fixed %d mislabeled seed(s)'):format(count))
    end
end

-- removeFromSquad takes away a commander's first position link that has the squad's entity or the same assignment id. Ids
-- repeat between entities, so that link can be for a local noble position unless the squad's own link comes first.
-- Not needed any more once remove_officer_entity_link in Military.cpp compares both ids.
local function move_commander_link_first(unit, squad)
    local hf = df.historical_figure.find(unit.hist_figure_id)
    for i,link in ipairs(hf.entity_links) do
        if df.histfig_entity_link_positionst:is_instance(link) and link.entity_id == squad.entity_id and
            link.assignment_id == squad.leader_assignment
        then
            hf.entity_links:erase(i)
            hf.entity_links:insert(0, link)
            return
        end
    end
end

-- migrants can arrive as members of a squad from their previous site, which can stop them from working. Mercenaries stay in
-- their company's squad when they are granted citizenship, and the game does not let its leader join a squad of the fort.
-- Residents are left alone: they are still with their company. So are leaders of the civilization's squads, like generals: they
-- would lose that position.
function fix_foreign_squads(quiet)
    local plotinfo = df.global.plotinfo
    local count = 0
    for _,unit in ipairs(dfhack.units.getCitizens(true, true)) do
        local squad = df.squad.find(unit.military.squad_id)
        local is_leader = unit.military.squad_position == 0
        if squad and squad.entity_id ~= plotinfo.group_id and not (is_leader and squad.entity_id == plotinfo.civ_id) then
            if is_leader then
                move_commander_link_first(unit, squad)
            end
            if dfhack.military.removeFromSquad(unit.id) then
                count = count + 1
            end
        end
    end
    if not quiet or count > 0 then
        print(('fix/general-strike removed %d citizen(s) from squads that come from elsewhere'):format(count))
    end
end

local function main(args)
    local help = false
    local quiet = false
    local positionals = argparse.processArgsGetopt(args, {
        {'h', 'help', handler=function() help = true end},
        {'q', 'quiet', handler=function() quiet = true end},
    })

    if help or positionals[1] == 'help' then
        print(dfhack.script_help())
        return
    end

    fix_seeds(quiet)
    fix_foreign_squads(quiet)
end

if dfhack_flags.module then
    return
end

main{...}
