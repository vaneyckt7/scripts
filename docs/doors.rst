doors
=====

.. dfhack-tool::
    :summary: Lock or unlock all doors and hatches at once.
    :tags: fort productivity buildings

This tool does the same as clicking the lock button of every door or hatch.
Like in the game itself, some of them cannot be changed: those that are linked
to a lever or pressure plate, those that intruders have used or taken over, and,
when locking, those that are open right now. The tool tells you how many it
skipped. Run it again to lock the ones that have closed since.

Usage
-----

::

    doors lock [doors|hatches|all] [<options>]
    doors unlock [doors|hatches|all] [<options>]

If you don't say which buildings to change, only doors are changed.

Examples
--------

``doors lock``
    Lock all doors on the map.
``doors unlock all``
    Unlock all doors and hatches on the map.
``doors lock --burrow Inside``
    Lock the doors that are in the burrow named "Inside".

Options
-------

``-b``, ``--burrow <name>``
    Only change the doors or hatches that are in the given burrow.
