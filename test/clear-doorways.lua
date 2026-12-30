config.target = 'clear-doorways'

local clear_doorways = reqscript('clear-doorways')

local function mock_item(x, flags, item_type, vehicle_id)
    flags.on_ground = flags.on_ground ~= false
    return {pos={x=x, y=5}, flags=flags, getType=function() return item_type or df.item_type.BLOCKS end,
        getVehicleID=function() return vehicle_id or -1 end}
end

local function mock_door(x, stage)
    return {x1=x, y1=5, z=0, getBuildStage=function() return stage end, getMaxBuildStage=function() return 1 end}
end

function test.dump_doorway_items()
    local items = {
        mock_item(3, {}),
        mock_item(3, {owned=true, dump=true}),
        mock_item(3, {forbid=true, dump=true}, df.item_type.REMAINS),
        mock_item(3, {on_ground=false, in_building=true}), -- the door itself
        mock_item(3, {forbid=true}),
        mock_item(3, {dead_dwarf=true}),
        mock_item(3, {}, df.item_type.TOOL, 0), -- a minecart
        mock_item(3, {}, df.item_type.WEAPON), -- squad equipment
        mock_item(3, {}, df.item_type.WEAPON), -- the pick of a miner who is on duty as a soldier
        mock_item(3, {}, df.item_type.WEAPON), -- the pick of a miner who is away on a mission
        mock_item(3, {}, df.item_type.WEAPON), -- the pick of a mercenary who is away on a mission
        mock_item(4, {}), -- next to the door
        mock_item(7, {}), -- where a door is only planned
    }
    for id, item in ipairs(items) do item.id = id end
    local function mock_unit(id, gear, squad_id)
        return {hist_figure_id=id, military={squad_id=squad_id or -1}, uniform={uniforms={CLOTHING={gear}}}}
    end
    local miner, away_miner = mock_unit(1, 9), mock_unit(2, 10)
    local away_mercenary = mock_unit(7, 11, 20) -- in a squad of the fort, but not a member of the fort's group
    local dead_soldier, invader = mock_unit(3, 1), mock_unit(4, 2, 21)
    local expelled, died_on_mission = mock_unit(5, 1), mock_unit(6, 2)
    mock.patch({
        {clear_doorways, 'df', {
            global={
                world={
                    buildings={other={DOOR={mock_door(3, 1), mock_door(7, 0)}}},
                    units={
                        active={miner, dead_soldier, invader},
                        all={miner, dead_soldier, invader, away_miner, away_mercenary, expelled, died_on_mission},
                    },
                },
                plotinfo={group_id=112},
            },
            squad={find=function(id) return ({[20]={entity_id=112}, [21]={entity_id=113}})[id] end},
            item_type=df.item_type,
            item={find=function(id) return items[id] end},
            historical_figure={find=function(id) return {died_year=(id == 3 or id == 6) and 50 or -1} end},
        }},
        {dfhack.maps, 'getTileBlock', function()
            return {items={1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13}, occupancy={[3]={[5]={item=true}}}}
        end},
        {dfhack.units, 'isDead', function(unit) return unit == dead_soldier end},
        {dfhack.units, 'isInvader', function(unit) return unit == invader end},
        {dfhack.units, 'isOwnGroup', function(unit)
            return unit ~= invader and unit ~= expelled and unit ~= away_mercenary
        end},
        {dfhack.items, 'isSquadEquipment', function(item) return item == items[8] end},
        {dfhack.items, 'setOwner', function(item) item.flags.owned = false end},
    }, function()
        expect.eq(3, clear_doorways.dump_doorway_items())
        expect.eq(0, clear_doorways.dump_doorway_items(), 'marked items are not counted again')
    end)
    for i, item in ipairs(items) do
        expect.eq(i <= 3, item.flags.dump or false, 'item ' .. i)
    end
    expect.false_(items[3].flags.forbid)
    expect.false_(items[2].flags.owned)
end
