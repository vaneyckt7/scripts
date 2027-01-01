trackstop
=========

.. dfhack-tool::
    :summary: Change built track stops and rollers, and zoom to hauling stops.
    :tags: fort buildings interface

This script provides 3 overlays that are managed by the `overlay` framework.
The script does nothing when executed.
Pressure plates and gear assemblies are handled by `machine-toggle`.

The ``trackstop`` overlay allows the player to change the friction and dump
direction of a selected track stop after it has been constructed.

The ``rollers`` overlay allows the player to change the roller direction and
speed of a selected roller after it has been constructed.

The ``hauling`` overlay lets you click the name of a stop in the vanilla list of
hauling routes to move the map to that stop. The name lights up when the mouse
is over it.
