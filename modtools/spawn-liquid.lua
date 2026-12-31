-- Spawn liquid on specified tile.
--@ module = true

local argparse = require('argparse')

local MAGMA_TEMPERATURE = 12000
local WARM_TEMPERATURE = 10075
local DEFAULT_TEMPERATURE = 10015

-- offsets of the tiles that DF warms around magma
-- gui/liquids clears an area left to right, top to bottom, so the sides that still have magma come first
local WARMED_TILES = {
  {1, 1, 0}, {0, 1, 0}, {-1, 1, 0},
  {1, 0, 0}, {-1, 0, 0},
  {1, -1, 0}, {0, -1, 0}, {-1, -1, 0},
  {0, 0, -1}, {0, 0, 1},
}

local function hasMagma(x, y, z)
  local tile = dfhack.maps.getTileFlags(x, y, z)
  -- tile.liquid_type reads as a boolean; true is Magma
  return tile and tile.liquid_type and tile.flow_size > 0
end

local function setTemperature(x, y, z, temperature)
  local map_block = dfhack.maps.getTileBlock(x, y, z)
  map_block.temperature_1[x % 16][y % 16] = temperature
  map_block.temperature_2[x % 16][y % 16] = temperature
end

local function getTemperatureWithoutMagma(x, y, z)
  for _, offset in ipairs(WARMED_TILES) do
    if hasMagma(x + offset[1], y + offset[2], z + offset[3]) then
      return WARM_TEMPERATURE
    end
  end
  return DEFAULT_TEMPERATURE
end

function resetTemperature(position)
  local x, y, z = pos2xyz(position)
  if hasMagma(x, y, z) then
    setTemperature(x, y, z, MAGMA_TEMPERATURE)
    return
  end

  setTemperature(x, y, z, getTemperatureWithoutMagma(x, y, z))

  -- DF leaves the tiles that the removed magma warmed at that temperature
  for _, offset in ipairs(WARMED_TILES) do
    local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
    local map_block = dfhack.maps.getTileBlock(nx, ny, nz)
    if map_block and map_block.temperature_2[nx % 16][ny % 16] == WARM_TEMPERATURE and not hasMagma(nx, ny, nz) then
      setTemperature(nx, ny, nz, getTemperatureWithoutMagma(nx, ny, nz))
    end
  end
end

function spawnLiquid(position, liquid_level, liquid_type)
  local map_block = dfhack.maps.getTileBlock(position)
  local tile = dfhack.maps.getTileFlags(position)

  if liquid_level == 0 then
    liquid_type = df.tile_liquid.Water
  end

  tile.flow_size = liquid_level or 3
  tile.liquid_type = liquid_type
  tile.flow_forbid = liquid_type == df.tile_liquid.Magma or liquid_level >= 4
  tile.liquid_static = false

  map_block.flags.update_liquid = true
  map_block.flags.update_liquid_twice = true

  -- TODO: Water seems to get "stuck" for multiple seconds in air.
  local z_level = df.global.world.map_extras.z_level_flags
  z_level.update = true
  z_level.update_twice = true

  df.global.world.reindex_pathfinding = true

  resetTemperature(position)
end

local options, args = {
  type = nil,
  level = nil,
  position = nil,
}, {...}

local positionals = argparse.processArgsGetopt(args, {
  {'h', 'help', handler=function() options.help = true end},
  {'t', 'type', handler=function(arg) options.type = arg end, hasArg = true},
  {'l', 'level', handler=function(arg)
    options.level = argparse.positiveInt(arg, "level")
  end, hasArg = true},
  {'p', 'position', handler=function(arg)
    options.position = argparse.coords(arg, "position")
  end, hasArg = true},
})

local function main()
  if positionals[1] == "help" or options.help then
    print(dfhack.script_help())
  end

  if options.type and df.tile_liquid[options.type] then
    options.type = df.tile_liquid[options.type]
  elseif options.type then
    qerror(([[%s is an unrecognized liquid type. Types available: Water Magma]]):format(options.type))
  else
    qerror("No liquid type specified. Use `--type <type>`")
  end

  if options.level and options.level > 7 then
    qerror("Invalid liquid level specified. Minimum of 1 and maximum of 7.")
  elseif not options.level then
    qerror("No liquid level specified. Use `--level <level>`")
  end

  if not options.position then
    qerror("No position specified. Use `--position [ <x> <y> <z> ]")
  end

  spawnLiquid(options.position, options.level, options.type)
end

if not dfhack_flags.module then
  main()
end
