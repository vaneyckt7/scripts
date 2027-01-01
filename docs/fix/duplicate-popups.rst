fix/duplicate-popups
====================

.. dfhack-tool::
    :summary: Show identical popup announcements only once.
    :tags: adventure fort bugfix interface

When several identical popup announcements appear at once, for example when you
discover multiple squads of cavern invaders at the same time, you have to
dismiss each of them. This tool keeps the first one and removes the repeats.
Popups that differ in their text or portrait are all still shown.

The announcement log is not changed.

Usage
-----

``enable fix/duplicate-popups``
    Keep removing repeated popups as they appear. This is a system-wide setting
    that applies to all forts and adventures. It is enabled by default; you can
    turn it off in the "Bug Fixes" tab of `gui/control-panel`.

``fix/duplicate-popups``
    Remove the repeated popups that are waiting right now.
