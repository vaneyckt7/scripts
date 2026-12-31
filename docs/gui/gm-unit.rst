gui/gm-unit
===========

.. dfhack-tool::
    :summary: Inspect and edit unit attributes.
    :tags: dfhack armok inspection animals units

This tool provides an editor for unit attributes. Select a unit in-game before
running this command or pass a target unit ID on the commandline.

Usage
-----

::

    gui/gm-unit [unit id]

Syndromes
---------

The syndromes editor lists every syndrome in the world, with its ID. Syndromes
that the unit has are marked with ``*`` and listed first. Select a syndrome to
add it at full strength, or to remove it if the unit already has it. To see what
a syndrome does, open it in `gui/unit-syndromes`, which also shows the ID.

Removing a syndrome does not undo what it already did. For example, a citizen who
became a zombie does not become a citizen again.

Effects on specific body parts, such as the pain and swelling of a bee sting, do
nothing when a syndrome is added here: the game only applies them to the body
parts that it chose during a real infection.
