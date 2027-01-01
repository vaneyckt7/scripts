assign-dining-rooms
===================

.. dfhack-tool::
    :summary: Give dining rooms to the owners of the adjoining bedrooms.
    :tags: fort productivity buildings

Dwarves claim bedrooms on their own, but not dining rooms. This tool assigns
each free dining room to the dwarf that owns the adjoining bedroom.

A bedroom and a dining room adjoin if they are on the same z-level and you can
walk from one zone into the other, either directly or through a single doorway
(a door, or an opening that is one tile wide) that is in neither zone. Rooms
with only a wall or a corridor between them do not adjoin, and neither do rooms
that only touch diagonally.

A dining room is left alone if:

- it already has an owner, even if that dwarf has moved to another bedroom
- it is suspended or belongs to a location, such as a tavern
- it adjoins a dormitory or the bedrooms of different dwarves (other than
  spouses)
- it adjoins a bedroom that nobody has claimed yet, whose owner is dead or away
  from the map, or that belongs to a location

If a dining hall that is meant for everyone adjoins just one bedroom, make it
part of a location so that it isn't given to the owner of that bedroom.

To do this automatically once per day, enable ``assign-dining-rooms`` on the
"Automation" tab of `gui/control-panel`.

Usage
-----

::

    assign-dining-rooms [-q|--quiet]

Add ``-q`` or ``--quiet`` to print only the assignments that were made, and
nothing if there were none.
