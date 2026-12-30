fix/general-strike
==================

.. dfhack-tool::
    :summary: Prevent dwarves from getting stuck and refusing to work.
    :tags: fort bugfix

This script attempts to fix known causes of the "general strike bug", where
dwarves just stop accepting work and stand around with "No job". It currently fixes:

- planted seeds that everyone tries, and fails, to plant again
- citizens who still belong to a squad from elsewhere, like migrants from another
  site or mercenaries who were granted citizenship, which also makes them harder
  to recruit; they are removed from that squad, and a leader loses that position (leaders of
  the civilization's own squads, like generals, are left alone)

This script is set to run periodically by default in `gui/control-panel`.

Usage
-----

::

    fix/general-strike [<options>]

Options
-------

``-q``, ``--quiet``
    Only output status when something was actually fixed.
