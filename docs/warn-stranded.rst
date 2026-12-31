warn-stranded
=============

.. dfhack-tool::
    :summary: Reports citizens who can't reach any other citizens.
    :tags: fort units

If any groups of sane fort citizens are stranded from the main (largest) group,
you'll get a warning dialog telling you which citizens are isolated. This gives
you a chance to rescue them before they get overly stressed or starve.

There is a command line interface that can print status of citizens without
pausing or bringing up a window.

If there are citizens that you are ok with stranding (say, you have isolated a
potential werebeast or vampire), you can mark them as ignored so they won't
trigger a warning.

Sometimes DF's walkability map is wrong after a building is constructed, and
citizens are stranded for no visible reason. Click ``Recompute pathing`` in the
dialog and unpause to make DF recompute that map. The list of stranded citizens
is then refreshed, and the dialog closes if nobody is stranded anymore.

This tool is integrated with `gui/notify` to automatically show notifications
when a stranded unit is detected. Since DF's walkability map is sometimes wrong,
the notification also makes DF recompute that map, at most once every 5 days of
game time. If the map was the only problem, the notification then goes away by
itself. Recomputing freezes the game for a moment, so mark citizens that you
stranded on purpose as ignored.

Usage
-----

::

    warn-stranded
    warn-stranded status
    warn-stranded clear
    warn-stranded (ignore|unignore) <unit id>
    warn-stranded (ignoregroup|unignoregroup) <group id>

Examples
--------

``warn-stranded``
    Standard command that checks citizens and pops up a warning if any are
    stranded. Does nothing when there are no unignored stranded citizens.

``warn-stranded status``
    List all groups of stranded citizens and all ignored citizens. Also shows
    individual unit ids.

``warn-stranded clear``
    Clear (unignore) all ignored citizens.

``warn-stranded ignore 15343``
    Ignore citizen with unit id 15343.

``warn-stranded ignoregroup 2``
    Ignore stranded citizen group 2.
