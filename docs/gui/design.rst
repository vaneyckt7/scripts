
gui/design
==========

.. dfhack-tool::
    :summary: Design designation utility with shapes.
    :tags: fort design productivity interface map

This tool provides a point and click interface to make designating shapes
and patterns easier. Supports both digging designations and placing
constructions.

Usage
-----

::

    gui/design

Your settings, such as the priority, auto-commit, and the options of each shape
(line thickness, spacing, and so on), are saved when you close the window and
are used again the next time you open it, in any fort. They are stored in
:file:`dfhack-config/design.json`. To go back to the original defaults, exit the
game and delete that file.

Shapes
------

- Rectangle
    - They can be hollow or filled using 'h'.
    - When hollow line thickness can be increased/decreased using 'T'/'t'.
    - They can be inverted using 'i'.
- Ellipse
    - They can be hollow or filled using 'h'.
    - When hollow line thickness can be increased/decreased using 'T'/'t'.
    - They can be inverted using 'i'.
- Star
    - The default has 5 points, use 'B'/'b' to increase/decrease points.
    - They can be hollow or filled using 'h'.
    - When hollow line thickness can be increased/decreased using 'T'/'t'.
    - They can be inverted using 'i'.
    - The next-point offset can be increased/decreased using 'N'/'n' which
      particularly affects 7 point stars and above to make them spikier or
      smoother, but can also be used to decrease to 1 to make symmetrical
      polygons or increase to N which only paints the vertexes.
    - The orientation can be changed by adding a main axis point using 'v' and
      moving this to point in the desired direction.
- Rows
    - Vertical rows can be toggled using 'v'.
    - Horizontal rows can be toggled using 'h'.
    - Spacing can be increased/decreased using 'T'/'t'.
    - They can be inverted using 'i'.
- Diagonal
    - Direction can be reversed using 'R'.
    - Spacing can be increased/decreased using 'T'/'t'.
    - They can be inverted using 'i'.
- Line
    - Line thickness can be increased/decreased using 'T'/'t'.
    - Can be curved by adding one or more control points using 'v'.
- FreeForm
    - Can be toggled open multi-line sequence or closed polygon using 'y'
    - Line thickness can be increased/decreased using 'T'/'t'.

Dig or construct as needed
--------------------------

In the Stairs, Ramp, and Building modes, press :kbd:`c` to turn on
``Dig or construct as needed``. Each tile of the shape is then either dug or
constructed, so you can, for example, designate one staircase that goes through
rock, a cavern, and open air. This option is off when you open the tool.

- Stairs and ramps are dug where digging can make them, and constructed on open
  space, floors, and other tiles where it can't. An up/down stair on a floor is
  constructed, since digging there would only make a down stair.
- In Building mode, natural walls are dug out where you want a floor or a ramp.
  Natural floors and ramps that already have the shape you want stay as they
  are: turn the option off to construct on them.
- Miners can't dig trees, giant mushrooms, semi-molten rock, or slade (the rock
  of the underworld), so nothing happens on trunks, on the walls of mushroom
  caps, on semi-molten rock, and on slade walls. Slade walls can still be
  smoothed and carved into fortifications.
- Where you want a fortification, smooth natural walls are carved. Rough stone
  walls are smoothed first, and soil walls and tree roots are dug out first:
  once that is done, apply the shape again to carve or construct the
  fortifications.
- Undiscovered tiles are always designated for digging, except where you want
  walls or fortifications. Nothing happens on those. If they turn out to be
  open space, apply the shape again to construct the missing part.
- Constructing a stair doesn't uncover the tile below it, so the undiscovered
  rock below a constructed stair isn't dug right away. The game uncovers it the
  next time miners dig something nearby. If they have nothing else to dig, have
  them dig any other tile nearby once the stair is built.
- Draw a constructed staircase in one go. To extend it up or down later, first
  remove the planned or constructed stair where the parts meet (or channel it,
  if it was dug). Then draw the new part from that level, with that level's
  stair type set to ``UpDown``.

Digging uses the selected priority. Constructions use your current
`buildingplan` filters.

Overlay
-------

This tool also provides two overlays that are managed by the `overlay`
framework.

dimensions
~~~~~~~~~~

The ``gui/design.dimensions`` overlay shows the selected dimensions when
designating with vanilla tools, for example when painting a burrow or
designating digging. The dimensions show up in a tooltip that follows the mouse
cursor.

When this overlay is enabled, the vanilla dimensions display will be hidden.
When this overlay is disabled, the vanilla dimensions display will be unhidden.

rightclick
~~~~~~~~~~

The ``gui/design.rightclick`` overlay prevents the right mouse button and other
keys bound to "Leave screen" from exiting out of designation mode when drawing
a box with vanilla tools, instead making it cancel the designation first.
