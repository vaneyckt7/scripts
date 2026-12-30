autonick
========

.. dfhack-tool::
    :summary: Give dwarves random unique nicknames.
    :tags: fort productivity units

Names are chosen randomly from the ``dfhack-config/autonick.txt`` config file,
which you can edit with your own preferred names, if you like.

Dwarves who already have nicknames will keep the nicknames they have, and no
other dwarf will be assigned that nickname.

If there are fewer available nicknames than dwarves, the remaining
dwarves will go un-nicknamed.

Usage
-----

::

    autonick all [<options>]

You may wish to use this script with the "repeat" command so that new migrants
automatically get nicknamed::

    repeat -name autonick -time 3 -timeUnits months -command [ autonick all ]

To use separate name lists, run the script once for each list instead of using
the command above. Give each "repeat" command its own name::

    repeat -name autonick-male -time 3 -timeUnits months -command [ autonick all --male --race DWARF --file autonick-male.txt ]
    repeat -name autonick-female -time 3 -timeUnits months -command [ autonick all --female --race DWARF --file autonick-female.txt ]

Options
-------

``-q``, ``--quiet``
    Do not report how many units were given nicknames.
``--male``
    Only give nicknames to males.
``--female``
    Only give nicknames to females.
``--race <race>``
    Only give nicknames to units of this race. Use the race's raw name,
    like ``DWARF``, ``HUMAN``, or ``GOBLIN``. Lower case works too.
``--file <filename>``
    Choose names from this file in the ``dfhack-config`` folder instead of
    ``autonick.txt``.

Config file format
------------------

The ``dfhack-config/autonick.txt`` config file and any file given with
``--file`` have a simple format:

- One nickname per line
- Empty lines, lines beginning with ``#``, and repeat entries are discarded

You can add any nicknames you like!
