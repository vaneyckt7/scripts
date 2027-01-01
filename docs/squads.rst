squads
======

.. dfhack-tool::
    :summary: Deselect squads after you give them an order.
    :tags: fort interface military

This tool provides an overlay for the squads panel that is managed by the
`overlay` framework. It is disabled by default. You can turn it on in the "UI
Overlays" tab of `gui/control-panel`, or by running
``overlay enable squads.deselect``.

Usage
-----

::

    squads

Shows this help text.

Overlay
-------

**squads.deselect**

After you give the selected squads or squad members an order (kill, station,
patrol, defend burrows, or train), they are deselected. This way, you don't
accidentally replace their order with one that you meant for another squad.

The selection stays as it is if you back out of giving an order or if you cancel
the squad's current orders.
