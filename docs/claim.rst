claim
=====

.. dfhack-tool::
    :summary: Claim (unforbid) all items.
    :tags: fort productivity items

This tool quickly and easily claims all forbidden items, that is, it unforbids
them. This is especially useful after a siege to allow cleaning up the mess (or
dumping of caged prisoner's equipment with `stripcaged`).

The old name of this tool, `unforbid`, still works.

Usage
-----

::

    claim all [<options>]

Options
-------

``-u``, ``--include-unreachable``
    Allows the tool to claim unreachable items.

``-q``, ``--quiet``
    Suppress non-error console output.

``-X``, ``--include-worn``
    Include worn (X) and tattered (XX) items when claiming.
