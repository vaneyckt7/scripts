fix/reanimated-corpses
======================

.. dfhack-tool::
    :summary: Allow corpses that were reanimated to be buried.
    :tags: fort bugfix items

When a corpse or body part is reanimated and then struck down again, the game no
longer marks the remains as something to bury. Your dwarves still haul them to
the tomb, but they put them down on top of the coffin instead of inside it, and
then keep hauling them over and over.

This fix marks all remains of citizens and adopted pets that have a tomb for
burial again. If a pet was butchered after it was struck down again, this
includes the meat, bones, and other products, since dwarves haul those to the
tomb too. The fix can be run before or after the remains are hauled, and dwarves
will then put them in the coffin.

This fix will run automatically if it is enabled in the ``Bugfixes`` tab in
`gui/control-panel`. If it is disabled there, you can still run it as needed.

To bury the remains of a unit that the game doesn't give a tomb, see `entomb`.

Usage
-----

::

    fix/reanimated-corpses [<options>]

Options
-------

``-q``, ``--quiet``
    Don't print the number of affected body parts if it's zero. Intended for
    automatic use.
