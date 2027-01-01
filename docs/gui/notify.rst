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

Each notification can also raise an alert when it appears, or when something new
is added to it, like another invader. Select a notification and press :kbd:`a`
to choose its alert:

- ``pause``: pause the game
- ``zoom``: pause the game and do what clicking on the notification does: zoom the
  map to the new target or open the related screen
- ``popup``: pause the game and show the notification in a popup window

Nothing is alerted twice while it stays on the list, and what is already on the
list when you load a game or enable a notification does not raise an alert.
A notification does not raise another alert when only its text changes.
Alerts need the overlay below to be enabled. If something happens while another
game panel hides the overlay, or while a DFHack window keeps the game paused, the
alert is raised after you close it.
Adventure mode is turn-based, so alerts do not pause it: ``pause`` does nothing
there, and only ``popup`` works for the suffocation and bleeding bars.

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

The ``upcoming_events`` notification is disabled by default since it reveals
what the game has planned. It lists the days left until each event, soonest
first. The game schedules most events at the start of a season, so they show up
at most one season ahead. An event that is due may still come to nothing, for
example if no migrants want to come to your fort. A siege puts off migrants and
diplomats until the next season. A night creature whose day has come is not
listed while it waits for a full moon and for your fort to be big enough.
Wildlife is not listed, since there can be many such events each season. Armies
that are marching to your fort and ordinary visitors are not scheduled events,
so they are never listed.
The ``creatures_adv`` notification for adventure mode is disabled by default. It
lists all creatures in your line of sight, except for your companions and pets:
enemies first, then historical figures, then all others. Clicking on it zooms to
the next creature and moves the name of that creature to the front of the list.
A hostile creature counts as an enemy once it is in a fight with you or a
companion. Undead and megabeasts count right away.
