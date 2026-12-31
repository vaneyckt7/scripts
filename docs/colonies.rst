colonies
========

.. dfhack-tool::
    :summary: Manipulate vermin colonies and hives, or spawn vermin.
    :tags: adventure fort armok map

Usage
-----

``colonies``
    List all vermin colonies on the map.
``colonies place [<type>]``
    Place a colony under the cursor.
``colonies convert [<type>]``
    Convert all existing colonies to the specified type.
``colonies spawn [<type> [<amount>]]``
    Spawn individual vermin (not a colony) under the cursor. Spawns one if no
    amount is given. Unlike wild vermin, they do not disappear after a while,
    but they can still be killed. Pick a tile where the creature can live: fish
    on dry land and land vermin in deep water stay where they are.

The ``place``, ``convert``, and ``spawn`` subcommands use honey bees by default.

Examples
--------

``colonies place``
    Place a honey bee colony.
``colonies place ANT``
    Place an ant hive.
``colonies convert TERMITE``
    End your beekeeping industry by converting all colonies to termite mounds.
``colonies spawn RAT 5``
    Spawn five rats.
