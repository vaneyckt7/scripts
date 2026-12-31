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
