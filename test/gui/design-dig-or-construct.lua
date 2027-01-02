config.target = 'gui/design'

local design = reqscript('gui/design')
local quickfort = reqscript('quickfort')
local tile_material = require('tile-material')
local Point = reqscript('internal/design/util').Point

local function expect_choice(mode, key, desig, tiletype, hidden, undiggable)
    mock.patch({
        {dfhack.maps, 'getTileFlags', mock.func({hidden=hidden or false})},
        {dfhack.maps, 'getTileType', mock.func(df.tiletype[tiletype])},
        {tile_material, 'GetTileMatSpec', mock.func{material={flags={UNDIGGABLE=undiggable or false}}}},
    }, function()
        expect.table_eq({mode, key}, {design.choose_dig_or_construct(desig, xyz2pos(1, 1, 1))},
            ('%s on %s'):format(desig, tiletype))
    end)
end

function test.stairs_and_ramps()
    for desig, construction in pairs{u='Cu', j='Cd', i='Cx', r='Cr'} do
        expect_choice('dig', desig, desig, 'StoneWall')
        expect_choice('dig', desig, desig, 'OpenSpace', true)
        expect_choice('build', construction, desig, 'OpenSpace')
        expect_choice('build', construction, desig, 'ConstructedFloor')
    end
    expect_choice('dig', 'j', 'j', 'StoneFloor1')
    expect_choice('build', 'Cu', 'u', 'StoneFloor1')
    expect_choice('build', 'Cx', 'i', 'StoneFloor1')
    expect_choice('build', 'Cr', 'r', 'StoneFloor1')
    expect_choice('dig', 'i', 'i', 'StoneStairU')
    expect_choice('build', 'Cx', 'i', 'UnderworldGateStairU')
    expect_choice('dig', 'r', 'r', 'StoneRamp')
end

function test.buildings()
    expect_choice('dig', 'd', 'Cf', 'StoneWall')
    expect_choice('dig', 'r', 'Cr', 'StoneWall')
    expect_choice('dig', 's', 'CF', 'StoneWall')
    expect_choice('dig', 'F', 'CF', 'StoneWallSmoothLRUD')
    expect_choice('dig', 'd', 'CF', 'SoilWall')
    expect_choice('dig', 'd', 'CF', 'TreeRoots')
    expect_choice('build', 'CF', 'CF', 'SoilWall', true)
    for _, desig in ipairs{'Cf', 'Cr', 'CF'} do
        expect_choice('build', desig, desig, 'TreeTrunkPillar')
        expect_choice('build', desig, desig, 'TreeCapPillar')
        expect_choice('build', desig, desig, 'SemiMoltenRock')
        expect_choice('build', desig, desig, 'GlowingBarrier')
        expect_choice('build', desig, desig, 'BurningTreeTrunk')
    end
    expect_choice('dig', 'd', 'Cf', 'StoneFloor1')
    expect_choice('dig', 'd', 'Cf', 'Fire')
    expect_choice('build', 'Cf', 'Cf', 'OpenSpace')
    for _, desig in ipairs{'Cr', 'CF', 'Cw'} do
        expect_choice('build', desig, desig, 'StoneFloor1')
    end
    expect_choice('build', 'Cw', 'Cw', 'StoneWall')
end

function test.slade()
    expect_choice('dig', 'u', 'u', 'FeatureWall')
    for desig, construction in pairs{u='Cu', i='Cx', Cf='Cf', Cr='Cr'} do
        expect_choice('build', construction, desig, 'FeatureWall', false, true)
    end
    expect_choice('dig', 's', 'CF', 'FeatureWall', false, true)
    expect_choice('dig', 'F', 'CF', 'FeaturePillar', false, true)
    expect_choice('build', 'Cd', 'j', 'FeatureFloor1', false, true)
    expect_choice('dig', 'd', 'Cf', 'FeatureFloor1', false, true)
    expect_choice('dig', 'r', 'r', 'FeatureRamp', false, true)
    expect_choice('dig', 'u', 'u', 'FeatureWall', true, true)
end

function test.feature_rock()
    local slade = {_type=df.feature_init_underworld_from_layerst, UNDIGGABLE=true}
    local adamantine = {_type=df.feature_init_deep_special_tubest, UNDIGGABLE=false}
    local cavern = {_type=df.feature_init_subterranean_from_layerst}
    -- the same feature number stands for something else in each world tile
    local local_features, global_features = {{slade}, {adamantine}}, {slade, cavern}
    for _, case in ipairs{
        {'feature_local', 1, 'build', 'Cu'},
        {'feature_local', 2, 'dig', 'u'},
        {'feature_global', 1, 'build', 'Cu'},
        {'feature_global', 2, 'dig', 'u'},
    } do
        local flag, number, mode, key = table.unpack(case)
        mock.patch({
            {dfhack.maps, 'getTileFlags', mock.func({[flag]=true})},
            {dfhack.maps, 'getTileType', mock.func(df.tiletype.FeatureWall)},
            {dfhack.maps, 'getTileBlock', mock.func({region_pos=number, local_feature=1, global_feature=number})},
            {dfhack.maps, 'getLocalInitFeature', function(region_pos, index) return local_features[region_pos][index] end},
            {dfhack.maps, 'getGlobalInitFeature', function(index) return global_features[index] end},
            {dfhack.matinfo, 'decode', function(feature)
                if not feature._type._fields.mat_type then error('this feature has no rock') end
                return {material={flags=feature}}
            end},
        }, function() expect.table_eq({mode, key}, {design.choose_dig_or_construct('u', xyz2pos(1, 1, 1))}) end)
    end
end

function test.commit_splits_dig_and_build()
    local window, applied = design.Design{}, {}
    window.subviews.mode:setOption(2) -- Stairs
    window.subviews.dig_or_construct:setOption(true)
    window.marks = {Point{x=1, y=1, z=1}, Point{x=3, y=1, z=1}}
    window.subviews.shape:getOptionValue():update(window.marks, {})
    -- rock, open space, and a missing map block
    local tiletypes = {df.tiletype.StoneWall, df.tiletype.OpenSpace}
    mock.patch({
        {dfhack.gui, 'getMousePos', mock.func()},
        {dfhack.maps, 'getTileFlags', function(pos) return tiletypes[pos.x] and {hidden=false} end},
        {dfhack.maps, 'getTileType', function(pos) return tiletypes[pos.x] end},
        {tile_material, 'GetTileMatSpec', mock.func()},
        {quickfort, 'apply_blueprint', function(params) table.insert(applied, {params.mode, params.data}) end},
    }, function() window:commit() end)
    expect.table_eq({{'dig', {[0]={[0]={[0]='u4'}}}}, {'build', {[0]={[0]={[1]='Cu', [2]='Cu'}}}}}, applied)
end
