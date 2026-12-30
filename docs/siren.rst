siren
=====

.. dfhack-tool::
    :summary: Wake up sleeping units.
    :tags: fort armok units

Sound the alarm! This tool can shake your sleeping units awake so they can
address a siege.

Note that this is not without consequences. Affected dwarves will receive
negative thoughts about tiredness and lack of protection. Dwarves who are
still very tired will soon go back to sleep.

Usage
-----

::

    siren [<burrow> ...]

Examples
--------

``siren``
    Wake up the whole fort!
``siren barracks tavern``
    Just affect dwarves that are within the bounds of the ``barracks`` and
    ``tavern`` burrows (note that the dwarves do not need to be *assigned* to
    those burrows).
