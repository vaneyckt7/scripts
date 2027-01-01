local args = {...}

-- player civ references:
local p_civ_id = df.global.plotinfo.civ_id
local p_civ = df.historical_entity.find(df.global.plotinfo.civ_id)

-- get list of civs:
function get_civ_list()
    local civ_list = {}
    for _, entity in ipairs(p_civ.relations.diplomacy.state) do
        local cur_civ_id = entity.group_id
        local cur_civ = df.historical_entity.find(cur_civ_id)
        if cur_civ.type == 0 then
            -- if true then
            rel_str = ""
            if entity.relation == 0 then
                rel_str = "Peace"
            elseif entity.relation == 1 then
                rel_str = "War"
            end
            matched = "No"
            for _, entity2 in ipairs(cur_civ.relations.diplomacy.state) do
                if entity2.group_id == p_civ_id and entity2.relation == entity.relation then
                    matched = "Yes"
                end
            end
            table.insert(civ_list, {
                cur_civ_id,
                rel_str,
                matched,
                dfhack.translation.translateName(cur_civ.name, true)
            })
        end
    end
    return civ_list
end

-- output civ list:
function output_civ_list()
    local civ_list = get_civ_list()
    if not next(civ_list) then
        print("Your civilisation has no diplomatic relations! This means something is going wrong, as it should have at least a relation to itself.")
    else
        print(([[%4s %12s %8s %30s]]):format("ID", "Relation", "Mutual", "Name"))
        for _, civ in pairs(civ_list) do
            print(([[%4s %12s %8s %30s]]):format(civ[1], civ[2], civ[3], civ[4]))
        end
    end
end

-- change relation:
function change_relation(civ_id, relation)
    print("Changing relation with " .. civ_id .. " to " .. (relation == 0 and "Peace" or "War"))
    for _, entity in ipairs(p_civ.relations.diplomacy.state) do
        local cur_civ_id = entity.group_id
        local cur_civ = df.historical_entity.find(cur_civ_id)
        if cur_civ.type == 0 and cur_civ_id == civ_id then
            entity.relation = relation
            for _, entity2 in pairs(cur_civ.relations.diplomacy.state) do
                if entity2.group_id == p_civ_id then
                    entity2.relation = relation
                end
            end
        end
    end
end

-- get the civ that a civ or site government belongs to:
function get_civ_id(entity)
    if entity.type == df.historical_entity_type.Civilization then return entity.id end
    if entity.type ~= df.historical_entity_type.SiteGovernment then return end
    for _, link in ipairs(entity.entity_links) do
        if link.type == df.entity_entity_link_type.PARENT then return link.target end
    end
end

-- change relations between all civs other than the player's, including civs the player has not met.
-- their site governments have their own relations, and can be at war while the civs are at peace.
-- peace also ends wars between site governments of the same civ, but war never starts one:
function change_other_relations(relation)
    print("Changing relations between all other civilizations to " .. (relation == 0 and "Peace" or "War") ..
        ". Your own relations do not change:")
    for _, entity in ipairs(df.global.world.entities.all) do
        local civ_id = get_civ_id(entity)
        if civ_id and civ_id ~= p_civ_id then
            for _, state in ipairs(entity.relations.diplomacy.state) do
                local other = df.historical_entity.find(state.group_id)
                local other_civ_id = other and get_civ_id(other)
                if other_civ_id and other_civ_id ~= p_civ_id and (relation == 0 or other_civ_id ~= civ_id) then
                    state.relation = relation
                end
            end
        end
    end
end

-- parse relation string args:
function relation_parse(rel_str)
    if rel_str == "0"  or rel_str:lower() == "peace" then
        return 0
    elseif rel_str == "1" or rel_str:lower() == "war" then
        return 1
    else
        print(dfhack.script_help())
        qerror("Cannot parse relation: " .. rel_str)
    end
end

-- handle 'all' and 'others' civ arguments:
function handle_all(arg1, arg2)
    if arg1:lower() == "all" then
        local civ_list = get_civ_list()
        for _, civ in pairs(civ_list) do
            if civ[1] ~= p_civ_id then
                change_relation(civ[1], arg2)
            end
        end
    elseif arg1:lower() == "others" then
        change_other_relations(arg2)
    else
        change_relation(tonumber(arg1), arg2)
    end
end

-- if no civ ID is entered, just output list of civs:
if not args[1] then
    output_civ_list()
    return
end

-- make sure that there is a relation to change to:
if not args[2] then
    print(dfhack.script_help())
    qerror("Please specify 'peace' or 'war'")
end

-- change relation(s) according to args:
handle_all(args[1], relation_parse(args[2]))
output_civ_list()
