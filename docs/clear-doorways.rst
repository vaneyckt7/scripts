clear-doorways
==============

.. dfhack-tool::
    :summary: Mark items that lie in doorways for dumping.
    :tags: fort auto buildings items

A door cannot close or be locked while something lies in the doorway, such as a
dead rat or a worn-out sock. This tool marks those items for dumping so that
your dwarves carry them away. Dropped clothing that still belongs to a dwarf is
confiscated first, and dead vermin, which the game often forbids by itself, are
unforbidden.

You need a garbage dump zone. The game forbids items when they arrive there, so
unforbid the ones you want to use again. For doorways that are outside, also turn
on the standing orders to gather refuse and vermin remains from outside.
Otherwise your dwarves ignore the marked items there.

Other forbidden items, artifacts, minecarts, squad equipment, the clothes and
work tools that squad members take back when they go off duty, merchants' goods,
webs, items that are already part of a job, and the remains of your dwarves
(which need a burial instead) are not marked.

To run this tool once a day, enable it in the "Gameplay" tab of
`gui/control-panel`. To run it at a different interval, use `repeat`.

If a door stays open even though nothing lies in the doorway, see
`fix/stuckdoors`.

Usage
-----

::

    clear-doorways [<options>]

Examples
--------

``clear-doorways``
    Mark the items in all doorways for dumping.
``repeat --name clear-doorways --time 100 --timeUnits ticks --command [ clear-doorways -q ]``
    Do the same every 100 ticks.

Options
-------

``-q``, ``--quiet``
    Don't print the number of marked items if it's zero. Intended for automatic
    use.
