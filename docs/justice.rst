justice
=======

.. dfhack-tool::
    :summary: Mess with the justice system.
    :tags: fort armok units

This tool allows control over aspects of the justice system, such as the
ability to pardon criminals.

Usage
-----

::

    enable justice
    justice [list]
    justice pardon [--unit <id>]
    justice pardon --legendary

Pardon the selected unit or the one specified by unit id (if provided). This
cancels prison time, beatings, and hammerings. If a beating or hammering has
already started, a blow that is already being struck can still land.

When enabled, the tool pardons legendary citizens and residents as soon as they
are sentenced, as if you ran ``justice pardon --legendary`` every tick.

Examples
--------

``enable justice``
    Automatically pardon citizens and residents who have a legendary skill.
``justice``
    List the convicts currently serving sentences.
``justice pardon``
    Commutes the sentence of the currently selected convict.
``justice pardon --legendary``
    Pardon every sentenced citizen and resident who has a legendary skill.

Options
-------

``-u``, ``--unit <id>``
    Specifies a specific unit instead of using a selected unit.
``--legendary``
    Pardon all citizens and residents who have at least one skill at legendary
    level or higher. Cannot be combined with ``--unit``.
