load-save
=========

.. dfhack-tool::
    :summary: Load a savegame or the object testing arena.
    :tags: dfhack productivity

When run on the Dwarf Fortress title screen, this script will load the save with
the given folder name, or open the object testing arena, without requiring
interaction.
Note that inactive saves (i.e. worlds under the "Start new game in existing
world" menu that have gone through world generation but have not had a fort or
adventure game started in them yet) cannot be loaded by this script.

If a DFHack window such as `gui/launcher` is open, the load waits until you
close it.

Usage
-----

::

    load-save <save directory name>
    load-save --arena

Examples
--------

``load-save region1``
    Load the savegame in the ``save/region1`` directory.
``load-save --arena``
    Open the object testing arena with the arena and mods the game preselects.

Autoloading a game on DF start
------------------------------

It is useful to run this script from the commandline when starting Dwarf
Fortress. For example, on Linux you could start Dwarf Fortress with::

    ./dfhack +load-save region1

Similarly, on Windows, you could run::

    "Dwarf Fortress.exe" +load-save region1

Use ``+load-save --arena`` to start in the object testing arena instead.
