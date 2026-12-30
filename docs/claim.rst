claim
=====

.. dfhack-tool::
    :summary: Claim (unforbid) all items.
    :tags: fort productivity items

This tool quickly and easily claims all forbidden items, that is, it unforbids
them. This is especially useful after a siege to allow cleaning up the mess (or
dumping of caged prisoner's equipment with `stripcaged`).

The old name of this tool, `unforbid`, still works.

This tool quickly and easily unforbids all items. This is especially useful
after a siege to allow cleaning up the mess (or dumping of caged prisoner's
equipment with `stripcaged`). Items that foreigners (such as merchants or
invaders) wear or carry stay forbidden, unless the foreigner is caged or chained.

To have this done once a day whenever there is no siege, enable ``unforbid`` on
the Automation tab of `gui/control-panel`. Note that this also unforbids items
and buildings that you forbade yourself, and items in stockpiles that
`logistics` keeps forbidden (until its next check forbids them again).

Usage
-----

::

    claim all [<options>]

Options
-------

``-u``, ``--include-unreachable``
    Allows the tool to claim unreachable items.

``-s``, ``--no-siege``
    Do nothing while there are invaders on the map. Invaders that are caged,
    chained, or still undiscovered are ignored.

``-q``, ``--quiet``
    Suppress non-error console output.

``-X``, ``--include-worn``
    Include worn (X) and tattered (XX) items when claiming.
