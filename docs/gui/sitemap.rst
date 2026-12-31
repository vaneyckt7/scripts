gui/sitemap
===========

.. dfhack-tool::
    :summary: List and zoom to people, locations, or artifacts.
    :tags: adventure fort inspection

This simple UI gives you searchable lists of people, locations (temples,
guildhalls, hospitals, taverns, and libraries), and artifacts in the local area.
Clicking on a list item will zoom the map to the target. In fort mode,
shift-clicking will zoom to the unit or artifact and lock the camera to the
target with follow mode. If you are zooming to a location and the location has
multiple zones attached to it, clicking again will zoom to each component zone
in turn.

On the ``Creatures`` tab, click on ``Group`` (or hit :kbd:`Ctrl`:kbd:`F`) to
choose from the civilizations, religions, guilds, and other groups that the
listed units belong to and show only the members of that group.

Locations are attached to a site, so if you're in adventure mode, you must
enter a site before searching for locations. For worldgen sites, many locations
are not attached to a zone, so it does not have a specific map location and
click to zoom will have no effect.

Usage
-----

::

    gui/sitemap

Overlays
--------

This tool also provides two overlays that are managed by the `overlay`
framework.

gui/sitemap.toolbar
~~~~~~~~~~~~~~~~~~~

The ``gui/sitemap.toolbar`` overlay adds a button to the toolbar at the bottom left corner of the
screen with the other menu buttons. It allows you to conveniently open the ``gui/sitemap``
interface.

gui/sitemap.adv_toolbar
~~~~~~~~~~~~~~~~~~~~~~~

The ``gui/sitemap.adv_toolbar`` overlay adds the same button to adventure mode, just to the left of
the toolbar at the bottom of the screen.
