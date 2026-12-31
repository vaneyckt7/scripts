config.target = 'gui/mass-remove'

local mass_remove = reqscript('gui/mass-remove')

local function make_building(use_mode, quality, artifact)
    return {contained_items={
        {use_mode=use_mode, item={flags={artifact=artifact}, getOverallQuality=function() return quality end}},
    }}
end

function test.has_masterwork_item()
    local role = df.building_item_role_type
    local quality = df.item_quality
    expect.false_(mass_remove.has_masterwork_item{contained_items={}})
    expect.false_(mass_remove.has_masterwork_item(make_building(role.PERM, quality.Exceptional, false)))
    expect.true_(mass_remove.has_masterwork_item(make_building(role.PERM, quality.Masterful, false)))
    expect.true_(mass_remove.has_masterwork_item(make_building(role.PERM, quality.Ordinary, true)))
    -- an item that is only stored in the building
    expect.false_(mass_remove.has_masterwork_item(make_building(role.TEMP, quality.Masterful, false)))
end

function test.has_masterwork_engraving()
    local tiletypes = {[5]=df.tiletype.ConstructedPillar, [6]=df.tiletype.ConstructedFloor}
    local top_of_wall = true
    local wall, floor = {flags={floor=false}}, {flags={floor=true}}
    local pos = xyz2pos(1, 2, 5)
    mock.patch({
        {dfhack.maps, 'getTileType', function(p) return tiletypes[p.z] end},
        {dfhack.constructions, 'findAtTile', function() return {flags={top_of_wall=top_of_wall}} end},
    }, function()
        local has_masterwork_engraving = mass_remove.has_masterwork_engraving
        expect.false_(has_masterwork_engraving({}, pos))
        expect.true_(has_masterwork_engraving({[5]={[2]={[1]=wall}}}, pos))
        expect.false_(has_masterwork_engraving({[5]={[2]={[1]=floor}}}, pos), 'floor engraving left under a wall')
        expect.true_(has_masterwork_engraving({[6]={[2]={[1]=floor}}}, pos))
        top_of_wall = false
        expect.false_(has_masterwork_engraving({[6]={[2]={[1]=floor}}}, pos), 'separately built floor above')
    end)
end

-- a masterwork table at x=1 and a constructed wall with an engraving at x=2: returns how many of each commit() processes
local function commit(remove, protect, engraving_quality)
    local bld_fn, constr_fn, noop = mock.func(), mock.func(), function() end
    local function value(v) return {getOptionValue=function() return v end} end
    local item = {flags={}, getOverallQuality=function() return df.item_quality.Masterful end}
    local bld = {getType=function() return df.building_type.Table end,
        contained_items={{use_mode=df.building_item_role_type.PERM, item=item}}}
    local engravings = df.global.world.event.engravings
    engravings:insert('#', {new=true, pos=xyz2pos(2, 1, 1), quality=engraving_quality, flags={north=true}})
    dfhack.with_finalize(function() engravings:erase(#engravings-1) end, mock.patch, {
        {dfhack.buildings, 'findAtTile', function(pos) return pos.x == 1 and bld or nil end},
        {dfhack.maps, 'getTileType', function(pos) return pos.x == 2 and df.tiletype.ConstructedPillar or nil end},
    }, function()
        mass_remove.MassRemove.commit({grid={}, refresh_grid=noop, subviews={
            buildings=value(bld_fn), constructions=value(constr_fn), stockpiles=value(noop), zones=value(noop),
            remove=value(remove), protect_masterwork=value(protect)}}, {x1=1, x2=2, y1=1, y2=1, z1=1, z2=1})
    end)
    return {bld_fn.call_count, constr_fn.call_count}
end

function test.commit_protects_masterwork()
    local quality = df.item_quality
    expect.table_eq({0, 0}, commit(true, true, quality.Masterful))
    expect.table_eq({0, 1}, commit(true, true, quality.Exceptional))
    expect.table_eq({1, 1}, commit(true, false, quality.Masterful))
    expect.table_eq({1, 1}, commit(false, true, quality.Masterful), 'cancel ignores the toggle')
end
