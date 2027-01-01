-- Overlays for track stops, rollers, and the stops of hauling routes
--@ module = true

if not dfhack_flags.module then
  qerror('trackstop cannot be called directly')
end

local gui = require('gui')
local widgets = require('gui.widgets')
local overlay = require('plugins.overlay')
local utils = require('utils')

local getBuild = dfhack.gui.getSelectedBuilding

local NORTH = 'North '..string.char(24)
local EAST = 'East '..string.char(26)
local SOUTH = 'South '..string.char(25)
local WEST = 'West '..string.char(27)

local LOW = 'Low'
local MEDIUM = 'Medium'
local HIGH = 'High'
local HIGHER = 'Higher'
local MAX = 'Max'

local NONE = 'None'

local FRICTION_MAP = {
  [NONE] = 10,
  [LOW] = 50,
  [MEDIUM] = 500,
  [HIGH] = 10000,
  [MAX] = 50000,
}
local FRICTION_MAP_REVERSE = utils.invert(FRICTION_MAP)

local SPEED_MAP = {
  [LOW] = 10000,
  [MEDIUM] = 20000,
  [HIGH] = 30000,
  [HIGHER] = 40000,
  [MAX] = 50000,
}
local SPEED_MAP_REVERSE = utils.invert(SPEED_MAP)

local DIRECTION_MAP = {
  [NORTH] = df.screw_pump_direction.FromSouth,
  [EAST] = df.screw_pump_direction.FromWest,
  [SOUTH] = df.screw_pump_direction.FromNorth,
  [WEST] = df.screw_pump_direction.FromEast,
}
local DIRECTION_MAP_REVERSE = utils.invert(DIRECTION_MAP)

TrackStopOverlay = defclass(TrackStopOverlay, overlay.OverlayWidget)
TrackStopOverlay.ATTRS{
  desc='Adds widgets for reconfiguring trackstops after construction.',
  default_pos={x=-73, y=32},
  version=2,
  default_enabled=true,
  viewscreens='dwarfmode/ViewSheets/BUILDING/Trap/TrackStop',
  frame={w=25, h=4},
  frame_style=gui.MEDIUM_FRAME,
  frame_background=gui.CLEAR_PEN,
}

function TrackStopOverlay:setFriction(friction)
  getBuild().track_stop_info.friction = FRICTION_MAP[friction]
end

function TrackStopOverlay:getDumpDirection()
  local info = getBuild().track_stop_info
  local x = info.dump_x_shift
  local y = info.dump_y_shift

  if not info.track_flags.use_dump then
    return NONE
  else
    if x == 0 and y == -1 then
      return NORTH
    elseif x == 1 and y == 0 then
      return EAST
    elseif x == 0 and y == 1 then
      return SOUTH
    elseif x == -1 and y == 0 then
      return WEST
    end
  end
end

function TrackStopOverlay:setDumpDirection(direction)
  local info = getBuild().track_stop_info

  if direction == NONE then
    info.track_flags.use_dump = false
    info.dump_x_shift = 0
    info.dump_y_shift = 0
  elseif direction == NORTH then
    info.track_flags.use_dump = true
    info.dump_x_shift = 0
    info.dump_y_shift = -1
  elseif direction == EAST then
    info.track_flags.use_dump = true
    info.dump_x_shift = 1
    info.dump_y_shift = 0
  elseif direction == SOUTH then
    info.track_flags.use_dump = true
    info.dump_x_shift = 0
    info.dump_y_shift = 1
  elseif direction == WEST then
    info.track_flags.use_dump = true
    info.dump_x_shift = -1
    info.dump_y_shift = 0
  end
end

function TrackStopOverlay:render(dc)
  local f = getBuild().track_stop_info.friction
  self.subviews.friction:setOption(FRICTION_MAP_REVERSE[f])
  self.subviews.dump_direction:setOption(self:getDumpDirection())

  TrackStopOverlay.super.render(self, dc)
end

function TrackStopOverlay:init()
  self:addviews{
    widgets.CycleHotkeyLabel{
      frame={t=0, l=0},
      label='Dump',
      key='CUSTOM_CTRL_X',
      options={
        {label=NONE, value=NONE, pen=COLOR_BLUE},
        NORTH,
        EAST,
        SOUTH,
        WEST,
      },
      view_id='dump_direction',
      on_change=self:callback('setDumpDirection'),
    },
    widgets.CycleHotkeyLabel{
      label='Friction',
      frame={t=1, l=0},
      key='CUSTOM_CTRL_F',
      options={
        {label=NONE, value=NONE, pen=COLOR_BLUE},
        {label=LOW, value=LOW, pen=COLOR_GREEN},
        {label=MEDIUM, value=MEDIUM, pen=COLOR_YELLOW},
        {label=HIGH, value=HIGH, pen=COLOR_LIGHTRED},
        {label=MAX, value=MAX, pen=COLOR_RED},
      },
      view_id='friction',
      on_change=self:callback('setFriction'),
    },
  }
end

RollerOverlay = defclass(RollerOverlay, overlay.OverlayWidget)
RollerOverlay.ATTRS{
  desc='Adds widgets for reconfiguring rollers after construction.',
  default_pos={x=-71, y=32},
  version=2,
  default_enabled=true,
  viewscreens='dwarfmode/ViewSheets/BUILDING/Rollers',
  frame={w=27, h=4},
  frame_style=gui.MEDIUM_FRAME,
  frame_background=gui.CLEAR_PEN,
}

function RollerOverlay:setDirection(direction)
  getBuild().direction = DIRECTION_MAP[direction]
end

function RollerOverlay:setSpeed(speed)
  getBuild().speed = SPEED_MAP[speed]
end

function RollerOverlay:render(dc)
  local b = getBuild()
  self.subviews.direction:setOption(DIRECTION_MAP_REVERSE[b.direction])
  self.subviews.speed:setOption(SPEED_MAP_REVERSE[b.speed])

  RollerOverlay.super.render(self, dc)
end

function RollerOverlay:init()
  self:addviews{
    widgets.CycleHotkeyLabel{
      label='Direction',
      frame={t=0, l=0},
      key='CUSTOM_CTRL_X',
      options={NORTH, EAST, SOUTH, WEST},
      view_id='direction',
      on_change=self:callback('setDirection'),
    },
    widgets.CycleHotkeyLabel{
      label='Speed',
      frame={t=1, l=0},
      key='CUSTOM_CTRL_F',
      options={
        {label=LOW, value=LOW, pen=COLOR_BLUE},
        {label=MEDIUM, value=MEDIUM, pen=COLOR_GREEN},
        {label=HIGH, value=HIGH, pen=COLOR_YELLOW},
        {label=HIGHER, value=HIGHER, pen=COLOR_LIGHTRED},
        {label=MAX, value=MAX, pen=COLOR_RED},
      },
      view_id='speed',
      on_change=self:callback('setSpeed'),
    },
  }
end

local STOP_HEIGHT = 3

-- covers the names in the vanilla route list
HaulingStopOverlay = defclass(HaulingStopOverlay, overlay.OverlayWidget)
HaulingStopOverlay.ATTRS{
  desc='Zooms to a hauling stop when you click its name in the route list.',
  default_pos={x=8, y=11},
  default_enabled=true,
  full_interface=true, -- not player-repositionable
  viewscreens='dwarfmode/Hauling',
  frame={w=16, h=STOP_HEIGHT},
  visible=function()
    -- the squads panel is beside the list; other windows, such as help and announcements, can cover it
    local vs = dfhack.gui.getDFViewscreen(true)
    return #dfhack.gui.getFocusStrings(vs) == (dfhack.gui.matchFocusString('dwarfmode/Squads/Default', vs) and 2 or 1) and
      not (df.global.game.main_interface.custom_stockpile.open or df.global.game.main_interface.stockpile_link.open)
  end,
}

function HaulingStopOverlay:preUpdateLayout(parent_rect)
  -- the list has 10 rows above it and 5 below it, and only shows whole entries
  self.frame.h = (parent_rect.height - 15) // STOP_HEIGHT * STOP_HEIGHT
end

function HaulingStopOverlay:getHoveredStop()
  local _, y = self:getMousePos()
  if not y then return end
  local hauling = df.global.plotinfo.hauling
  local row = y // STOP_HEIGHT
  local idx = hauling.scroll_position + row
  -- the entry of a route itself has no stop
  if idx < #hauling.view_stops then return hauling.view_stops[idx], row end
end

function HaulingStopOverlay:render(dc)
  HaulingStopOverlay.super.render(self, dc)
  local stop, row = self:getHoveredStop()
  if not stop then return end
  local rect = self.frame_body
  local y = rect.y1 + row * STOP_HEIGHT + 1
  for x=rect.x1,rect.x2 do
    local pen = dfhack.screen.readTile(x, y)
    if pen then
      dfhack.screen.paintString({fg=COLOR_YELLOW, bg=COLOR_BLACK}, x, y, string.char(pen.ch))
    end
  end
end

function HaulingStopOverlay:onInput(keys)
  local stop = keys._MOUSE_L and self:getHoveredStop()
  if stop then
    dfhack.gui.revealInDwarfmodeMap(stop.pos, true, true)
    -- halfway between the list and the squads panel is 16 columns right of the screen's center
    local dims = dfhack.gui.getDwarfmodeViewDims()
    local map_width = dims.map_x2 - dims.map_x1 + 1
    df.global.window_x = df.global.window_x - math.floor(16 * map_width / dfhack.screen.getWindowSize())
    return true
  end
end

OVERLAY_WIDGETS = {
  trackstop=TrackStopOverlay,
  rollers=RollerOverlay,
  hauling=HaulingStopOverlay,
}
