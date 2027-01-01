config.mode = 'fortress'
config.target = 'modtools/spawn-liquid'

local spawn_liquid = reqscript('modtools/spawn-liquid')

function test.spawnLiquid_turns_on_flow_updates()
    -- the last block is above z-level 0, whose flags are the first in z_level_flags
    local pos = copyall(df.global.world.map.map_blocks[#df.global.world.map.map_blocks - 1].map_pos)
    local block = dfhack.maps.getTileBlock(pos)
    local level_flags = df.global.world.map_extras.z_level_flags:_displace(pos.z)
    local designation = block.designation[0][0].whole
    local temperature_1, temperature_2 = block.temperature_1[0][0], block.temperature_2[0][0]

    block.flags.update_liquid = false
    block.flags.update_liquid_twice = false
    level_flags.update = false
    level_flags.update_twice = false

    dfhack.with_finalize(
        function()
            block.designation[0][0].whole = designation
            block.temperature_1[0][0] = temperature_1
            block.temperature_2[0][0] = temperature_2
        end,
        function()
            spawn_liquid.spawnLiquid(pos, 1, df.tile_liquid.Water)
            expect.true_(block.flags.update_liquid)
            expect.true_(block.flags.update_liquid_twice)
            expect.true_(level_flags.update)
            expect.true_(level_flags.update_twice)
        end)
end
