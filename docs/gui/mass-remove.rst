gui/mass-remove
===============

.. dfhack-tool::
    :summary: Mass select things to remove.
    :tags: fort design productivity buildings stockpile

This tool lets you remove buildings, constructions, stockpiles, and/or zones
using a mouse-driven box selection. You can choose which you want to remove
with the given filters, then box select to apply to the map.

Walls, floors, ramps, stairs, fortifications, and tracks that you place from the
build menu are "constructions", even while they are still planned. Everything
else that you build, like workshops, doors, and bridges, is a "building". By
default, only buildings are affected. To remove walls and other constructions,
change the ``Constructions`` filter from ``Leave alone`` to one of the
``Affect`` options.

Planned buildings, constructions, stockpiles, and zones will be removed
immediately. Built buildings and constructions will be designated for
deconstruction.

Usage
-----

::

    gui/mass-remove

Overlay
-------

This tool also provides one overlay that is managed by the `overlay`
framework.

gui/mass-remove.toolbar
~~~~~~~~~~~~~~~~~~~~~~~

The ``gui/mass-remove.toolbar`` overlay adds a button to the toolbar at the
bottom of the screen when eraser mode is active. It allows you to conveniently
open the ``gui/mass-remove`` interface.
