split-stack
===========

.. dfhack-tool::
    :summary: Split a stack of items into smaller stacks.
    :tags: fort productivity items

Select a stack of items in the UI, then run this tool to split it. The new
stacks stay where the old stack is: on the same tile or in the same container
or building. A stack that is held directly by a unit, on display, or in use by
a building cannot be split. Piles of body parts, such as bones, cannot be split
either.

New stacks are not marked for dumping or melting, even if the old stack is. If
you split ammo that is assigned to a squad, only the old stack stays assigned,
so a soldier who carries the new stacks will drop them.

See `combine` for the opposite: merging small stacks into larger ones.

Usage
-----

::

    split-stack <size>
    split-stack --each <size>
    split-stack --stacks <count>

Examples
--------

``split-stack 5``
    Split off one new stack of 5 items. The rest stays in the old stack.
``split-stack --each 5``
    Split everything into stacks of 5 items. If the items don't divide evenly,
    the last stack is smaller.
``split-stack --stacks 3``
    Split into 3 stacks of equal size. If the items don't divide evenly, some
    stacks have one more item than the others.

Options
-------

``-e``, ``--each <size>``
    Split into stacks of the given size.
``-s``, ``--stacks <count>``
    Split into the given number of stacks.
