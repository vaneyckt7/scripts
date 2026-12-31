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

People outside the fort
-----------------------

The ``outside_fort`` notification is disabled by default. While there are
visible invaders, other hostiles, or agitated animals on the map, it shows how
many of your citizens and residents (including soldiers) are outside your fort.
Click on it to zoom to each of them in turn.

"Inside" is every tile of the burrows that you select in `gui/civ-alert`. The
civilian alert itself does not need to be active. If no burrow is selected
there, everyone counts as outside.

Idle citizens
-------------

The ``idle_citizens`` notification is disabled by default. It appears when at
least half of your adult citizens are idle. Citizens count as idle if they have
no job and could take one, even if they are socializing in the meantime.
Children, residents, soldiers who are training or following orders, migrants
who have only just arrived, and citizens who are unconscious, depressed,
oblivious, or throwing a tantrum do not count as idle.

To use a different percentage, for example 75%, run::

    :lua reqscript('internal/notify/notifications').idle_threshold_percent=75

The change lasts until you quit the game. To keep it, add that line to your
``dfhack-config/init/onMapLoad.init`` file.

Labor conflicts
---------------

Miners, woodcutters, hunters, and soldiers each need their own equipment, so a
citizen who has more than one of these roles can drop or fail to pick up what
they need. The ``labor_conflict`` notification counts these citizens. Click on
it to zoom to each of them in turn, then remove them from the squad or from work
details until they have only one of these roles. While `autolabor` or
`labormanager` is enabled, it can give a labor back after you remove it. If that
happens, remove the citizen from the squad, or from the work detail that you
assigned them to yourself.

Necromancy books
----------------

The ``necromancy_books`` notification counts the books and scrolls in your fort
that contain the secrets of life and death. Anyone who reads one can become a
necromancer. Books that are forbidden, on display on a pedestal or in a display
case, or owned by merchants are not counted. The game forbids what visitors
carry, so their books only count once they are no longer forbidden. New books
are noticed within a day of game time. Run `necronomicon` to see the titles.
