fix/corrupt-jobs
================

.. dfhack-tool::
    :summary: Removes corrupted jobs and fixes hauling jobs that lost their worker.
    :tags: fort bugfix

This fix removes jobs with an id of -1 from units, so they don't cause crashes.

In fort mode, it also fixes hauling jobs that are still assigned to a unit that is dead, gone, or no longer doing the
job. Nobody else can take such a job, so the item would never be hauled. The job is cancelled, so the item is free to be
hauled again. Jobs that bring an item to the trade depot are kept and offered to other haulers, so the item stays marked
for trade.

It runs automatically on fort load. If you notice items that nobody hauls while you play, you can also run it manually.

Usage
-----

::

    fix/corrupt-jobs
