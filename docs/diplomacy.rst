diplomacy
=========

.. dfhack-tool::
    :summary: View or alter diplomatic relationships.
    :tags: fort armok inspection military

This tool can report on or modify the diplomatic relationships (i.e. war vs.
peace) you have with other contacted civilizations. Note that a civilization
is only at peace if **both** you are at peace with them **and** they are at
peace with you. It can also set the relationships that all other civilizations
have with each other.

Usage
-----

::

    diplomacy
    diplomacy all <RELATIONSHIP>
    diplomacy others <RELATIONSHIP>
    diplomacy <CIV_ID> <RELATIONSHIP>

Examples
--------

``diplomacy``
    See current diplomatic relationships between you and all other contacted
    civs.
``diplomacy 224 peace``
    Changes both your stance towards civilization 224 and their stance towards
    you to peace.
``diplomacy all war``
    Induce the entire world to declare war on your civilization.
``diplomacy others peace``
    Make all other civilizations that know each other, and their site
    governments, be at peace with each other. This includes civilizations you
    have not contacted. Your own relationships do not change. Run this and
    ``diplomacy all war`` to be at war with a world that is at peace with itself.
    New wars can still start later, for example when an army is already on its
    way to attack. Run the command again to end them.
