gui/mass-remove
===============

.. dfhack-tool::
    :summary: Mass select things to remove.
    :tags: fort design productivity buildings stockpile

This tool lets you remove buildings, constructions, stockpiles, and/or zones
using a mouse-driven box selection. You can choose which you want to remove
with the given filters, then box select to apply to the map.

Planned buildings, constructions, stockpiles, and zones will be removed
immediately. Built buildings and constructions will be designated for
deconstruction.

Turn on Protect masterwork to keep constructions that have a masterwork
engraving (on the construction itself or on the floor on top of a constructed
wall) and buildings and furniture that are made with an artifact, a masterwork
item, or an item with a masterwork decoration.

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
