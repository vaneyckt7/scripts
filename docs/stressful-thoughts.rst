stressful-thoughts
==================

.. dfhack-tool::
    :summary: Summarize the thoughts that are stressing your fort.
    :tags: fort inspection units

Lists the recent thoughts that raise the stress of your sane citizens and
residents, with the percentage and the number of units that have each thought.
The most common thoughts are at the bottom of the list.

Units can react to the same thing with different emotions, and each emotion has
its own line. Something that causes several emotions can therefore bother more
units than any one of its lines shows.

Thoughts marked ``(relived)`` are memories that a unit is reliving. What caused
them may already be fixed.

Usage
-----

::

    stressful-thoughts [<number>]

Examples
--------

``stressful-thoughts``
    List all stressful thoughts.
``stressful-thoughts 10``
    List only the 10 most common stressful thoughts.

A line of the output looks like this::

    100% (7) annoyance after having a drink without using a goblet, cup or mug
