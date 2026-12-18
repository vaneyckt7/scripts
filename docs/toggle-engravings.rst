toggle-engravings
=================

.. dfhack-tool::
    :summary: Show or hide the details of all engravings on the map.
    :tags: fort productivity graphics map

DF no longer has the designation that toggles whether an engraving's image is
drawn on the map. This tool shows or hides the images of all engravings at once.
Engravings on tiles you haven't revealed yet are left alone. Hidden engravings
are drawn as plain smoothed walls and floors. Whether an engraving is shown is
saved with the game.

New engravings start shown, unless DF's "Obscure engravings by default" setting
(``ENGRAVINGS_START_OBSCURED``, also in `gui/settings-manager`) is on. Run the
tool again after more engraving to match them to the rest.

This only changes the classic ASCII tileset. With premium graphics, engravings
look the same whether they are shown or hidden.

To toggle the engravings in an area only, use the ``v`` designation in a
`quickfort` ``#dig`` blueprint.

Usage
-----

::

    toggle-engravings [show|hide]

Examples
--------

``toggle-engravings``
    Hide all engravings if any of them is shown. Otherwise, show them all.
``toggle-engravings show``
    Show all engravings.
``toggle-engravings hide``
    Hide all engravings.
