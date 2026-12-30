gui/liquids
===========

.. dfhack-tool::
    :summary: Interactively paint liquids onto the map.
    :tags: fort armok map

This tool is a gui for spawning water, magma, and river sources on the map,
allowing you to click and paint liquid onto the map. It can optionally clean
existing liquids on the map from salt or being stagnant.

Water painted on a dry floor, ramp, or stair leaves mud, as flowing water does, so
you can irrigate stone floors for farming. Removing the water leaves the mud.

.. warning::

    There is **no undo support**. Be sure you know what you are doing before
    spawning any liquid, especially river sources!

Usage
-----

::

    gui/liquids
