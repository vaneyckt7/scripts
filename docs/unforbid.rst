unforbid
========

.. dfhack-tool::
    :summary: Unforbid all items.
    :tags: fort productivity items

This tool quickly and easily unforbids all items. This is especially useful
after a siege to allow cleaning up the mess (or dumping of caged prisoner's
equipment with `stripcaged`).

It acts on the same items as `item`, plus items that are part of a building: it
skips items that are part of a construction, items carried by hostiles or
traders, items on fire, and items on tiles you have not revealed. Use
``item unforbid`` to choose items by type, material, quality, burrow and more.

Usage
-----

::

    unforbid all [<options>]

Options
-------

``-u``, ``--include-unreachable``
    Allows the tool to unforbid unreachable items.

``-q``, ``--quiet``
    Suppress non-error console output.

``-X``, ``--include-worn``
    Include worn (X) and tattered (XX) items when unforbidding.
