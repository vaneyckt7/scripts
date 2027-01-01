immortal-cravings
=================

.. dfhack-tool::
    :summary: Allow immortals to satisfy their cravings for food and drink.
    :tags: fort gameplay

When enabled, this script watches your fort for units that have no physiological
need to eat or drink but are still alcohol dependent or have personality needs
that can only be satisfied by eating or drinking (e.g. necromancers or goblins).
This enables those units to help themselves to a drink or a meal when they crave
one and are not otherwise occupied.

It can also watch visitors, such as guests at your tavern. Visitors get neither
hungry nor thirsty and rarely satisfy these needs by themselves, so they become
haggard over time. Since they take food and drinks from your stocks, this is off
until you turn it on. Only invited guests are served: uninvited guests, invaders,
merchants, and visitors who are leaving are ignored.

Usage
-----

::

    enable immortal-cravings
    immortal-cravings [status]
    immortal-cravings visitors (yes|no)

The ``visitors`` setting is saved with your fort. It has no effect while the tool
is disabled.

Example
-------

``immortal-cravings visitors yes``
    Let visitors help themselves to food and drinks as well.
