pref-adjust
===========

.. dfhack-tool::
    :summary: See the preferences of a dwarf or set them to a designated profile.
    :tags: fort armok units

This tool replaces a dwarf's preferences with an "ideal" set which is easy to
satisfy::

    ... likes iron, steel, weapons, armor, shields/bucklers and plump helmets
    for their rounded tops.  When possible, she prefers to consume dwarven
    wine, plump helmets, and prepared meals (quarry bush). She absolutely
    detests trolls, buzzards, vultures and crundles.

Usage
-----

``pref-adjust list``
    List all types of preferences. No changes will be made to any units.
``pref-adjust show``
    Show the preferences of the selected unit.
``pref-adjust all|goth_all|clear_all``
    Changes/clears preferences for all citizens.
``pref-adjust one|goth|clear``
    Changes/clears preferences for the currently selected dwarf.
``pref-adjust stop_mandates``
    Stop nobles from making new mandates. Nobles only mandate items that they
    like, so every item preference of a noble who can make mandates is replaced
    with a preference for a random color. Other preferences stay as they are.
    Mandates that were already made are not removed, and nobles still demand
    furniture for their rooms. To also cover nobles who are appointed or arrive
    later, enable ``stop-mandates`` in `gui/control-panel`, which runs this
    command once a week.

Examples
--------

``pref-adjust all``
    Change preferences for all citizens to an ideal.

Goth mode
---------

If you select goth mode, this tool will apply the following set of preferences
instead of the easy-to-satisfy ideal defaults::

    ... likes dwarf skin, corpses, body parts, remains, coffins, the color
    black, crosses, glumprongs for their living shadows and snow demons for
    their horrifying features.  When possible, she prefers to consume sewer
    brew, gutter cruor and bloated tubers.  She absolutely detests elves,
    humans and dwarves.
