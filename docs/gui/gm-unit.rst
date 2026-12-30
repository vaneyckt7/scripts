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

The thoughts editor lists the unit's recent thoughts and its short-term,
long-term, and core memories. To fully remove a traumatic event, remove both the
thoughts and the memories about it, or the unit may remember it again later.
Removing a thought does not undo the stress or the personality changes that it
already caused. Use `remove-stress` for the stress.
