add-recipe
==========

.. dfhack-tool::
    :summary: Add crafting recipes to a civ.
    :tags: fort gameplay

Civilizations pick randomly from a pool of possible recipes, which means, for
example, not all civs get high boots. This script can help fix that. It supports
weapons, armor, tools, and instruments.

Every civ also has its own instruments. If your dwarves know music for the
instruments of another civ, you can add the recipes for those instruments one at
a time with ``add-recipe single``. ``all`` and ``native`` do not add instruments.
The `instruments` tool only knows your own civ's instruments, so order an added
instrument and its pieces from a workshop or the work orders screen instead.

Usage
-----

::

    add-recipe (all|native)
    add-recipe single <item token>
    add-recipe single INSTRUMENT:<name>

Examples
--------

``add-recipe native``
    Add all crafting recipes that your civ could have chosen from its pool, but
    did not.
``add-recipe all``
    Add *all* available weapons and armor, including exotic items like
    blowguns, two-handed swords, and capes.
``add-recipe single SHOES:ITEM_SHOES_BOOTS``
    Allow your civ to craft high boots.
``add-recipe single INSTRUMENT:sutar``
    Allow your fort to craft the instrument called "sutar" and all of its
    pieces. Type the name without accents. If several civs have an instrument
    with that name, all of them are added.
``add-recipe single "INSTRUMENT:ENT31 INP1"``
    Allow your fort to craft only the instrument with this token. The script
    prints the token when it adds an instrument. Tokens of instruments contain a
    space, so put quotes around them.
