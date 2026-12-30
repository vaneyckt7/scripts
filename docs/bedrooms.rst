bedrooms
========

.. dfhack-tool::
    :summary: Create bedroom zones for unzoned beds.
    :tags: fort productivity buildings

Creates a 1x1 bedroom zone for each bed that isn't already contained in a zone,
so that dwarves can claim it. This includes beds that are still waiting to be
built. Beds in a zone of any kind, such as a dormitory, a barracks, or a
hospital, and beds that are marked for removal are left alone.

To do this automatically, enable ``bedrooms`` on the "Automation" tab of
`gui/control-panel`. New beds are then zoned once per day, so create any larger
zone (bedroom, dormitory, barracks, or hospital) before you place its beds.

Usage
-----

    ``bedrooms [<options>]``

Examples
--------

``bedrooms``
    Create a bedroom for every unzoned bed on the map.

``bedrooms -z``
    Create bedrooms only on the current zlevel.

Options
-------

``-z``, ``--cur-zlevel``
    Only create bedrooms on the current zlevel.

``-q``, ``--quiet``
    Don't print the number of bedrooms created.
