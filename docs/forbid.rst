forbid
======

.. dfhack-tool::
    :summary: Forbid and list forbidden items on the map.
    :tags: fort productivity items

List forbidden items, forbid all items on the map, or forbid unreachable items.
Forbidding unreachable items checks if any of your citizens can walk to the item.

Usage
-----

::

    forbid [list]
    forbid all
    forbid unreachable

``forbid`` and ``forbid list`` list the forbidden items on the map by type.

These commands act on the same items as `item`, plus owned items, artifacts and
items in buildings (``forbid unreachable`` still skips artifacts). They skip
items that are part of a construction, items that belong to hostiles or traders,
items on fire, and items on tiles you have not revealed. ``forbid all`` and
``forbid unreachable`` also skip items that are part of a building, since
dwarves will not take apart a building whose part is forbidden; items kept in a
building, such as the cage in a cage trap, are still forbidden. Use `item` to
choose items by type, material, quality, burrow and more, e.g.
``item forbid --unreachable -t boulder``.
