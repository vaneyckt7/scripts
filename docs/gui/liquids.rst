gui/liquids
===========

.. dfhack-tool::
    :summary: Interactively paint liquids or mud onto the map.
    :tags: fort armok map

This tool is a gui for spawning water, magma, river sources, and mud on the map,
allowing you to click and paint them onto the map. It can optionally clean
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

Mud
---

Choose the ``Mud`` brush to make floors, ramps, and stairs muddy, so you can farm on
stone floors without flooding them. Each tile gets as much mud as flowing water
leaves. The ``Remove`` mode takes mud away, except under farm plots, which need it.
