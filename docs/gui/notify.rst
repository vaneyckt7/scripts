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
