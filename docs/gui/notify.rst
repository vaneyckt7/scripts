gui/notify
==========

.. dfhack-tool::
    :summary: Show notifications for important events.
    :tags: adventure fort interface

This tool is the configuration interface for the provided overlay. It allows
you to select which notifications to enable for the overlay display. See the
descriptions in the `gui/notify` list for more details on what each
notification is for. Adventure mode and fort mode have different notifications
that can be enabled.

Usage
-----

::

    gui/notify

Overlay
-------

This script provides an overlay that shows the currently enabled notifications
(when applicable). If you click on an active notification in the list, it will
bring up a screen where you can do something about it or will zoom the map to
the target. If there are multiple targets, each successive click on the
notification (or press of the :kbd:`Enter` key) will zoom to the next target.
You can also shift click (or press :kbd:`Shift`:kbd:`Enter`) to zoom to the
previous target.

Beds
----

The ``need_beds`` notification is disabled by default. It appears when there are
not enough beds for all citizens to sleep in, and shows how many more would be
enough. Married couples share a bed. A child sleeps with a parent, but not with
another child, so a family needs as many beds as it has children. If the parents
are not married to each other, the child can sleep with either. Babies need
none, and neither do citizens who never sleep, like vampires and necromancers.
Clicking the notification zooms to the citizens who have neither a bed in a room
of their family nor a bed in the barracks of their squad.

Only beds that your citizens can use are counted:

- A bedroom counts for its owner and their spouse and children. If nobody owns
  it yet, it counts as one bed, no matter how many beds it has. A bed in an
  office or dining hall with an owner is used in the same way. A bed that is in
  such a room and also in a tomb does not count.
- The game reserves each bed in a barracks for one position in a squad. It
  counts only for the soldier in that position, even if it is in a bedroom too.
  The game can take a week to reserve the beds of a new barracks. Until then,
  they do not count.
- Unless the squad schedule lets soldiers sleep anywhere, no other bed counts
  for them, not even in their own bedroom, and not even if the squad has no
  barracks.
- Beds in a hospital, dungeon, assigned tomb, or paused zone do not count.
- Beds that are forbidden, out of reach, not built yet, or about to be removed
  do not count.
- Any other bed counts for one citizen or couple, even if it is not in a zone.
  Beds in a meeting area or tavern count too, but citizens cannot sleep in them
  while somebody else is in the way.
