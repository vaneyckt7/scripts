devel/send-key
==============

.. dfhack-tool::
    :summary: Deliver key input to a viewscreen.
    :tags: dev interface

This tool can send one or more keys to the current screen or to a parent screen.
Bind it to a hotkey with `keybinding` to press a whole sequence of keys at once.

Note that if you are trying to dismiss a screen, `devel/pop-screen` may be more
useful, particularly if the screen is unresponsive to :kbd:`Esc`.

Usage
-----

::

    devel/send-key <key> [<key> ...] [<depth>]

Each key is the name of an ``interface_key`` (see valid values by running
``:lua @df.interface_key``, looking in ``data/init/interface.txt``, or by
checking ``df.keybindings.xml`` in the df-structures repository).

The keys are sent in order, at most one per frame, so that the game can react to each key
before it gets the next one. The command itself returns after the first key, so
put the whole sequence in one ``devel/send-key`` command.

You can optionally specify the depth of the screen that you want to send the keys
to. ``1`` corresponds to the current screen's parent.

Example
-------

``keybinding add Ctrl-Shift-W@dwarfmode/Default "devel/send-key D_BUILDING HOTKEY_BUILDING_WORKSHOP HOTKEY_BUILDING_WORKSHOP_CARPENTER"``
    Start placing a carpenter's workshop when you press :kbd:`Ctrl`:kbd:`Shift`:kbd:`W`.
