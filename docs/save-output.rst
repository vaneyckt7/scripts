save-output
===========

.. dfhack-tool::
    :summary: Save the output of a DFHack command to a text file.
    :tags: dfhack

This tool runs a DFHack command and writes what it prints to a new file instead
of to the console. Use it to keep a long listing, or to export the settings of
tools that can print them as commands. You can run the commands in the saved
file with `script`, for example in another fort.

Usage
-----

::

    save-output <filename> <command> [<arguments>]

A relative filename is relative to the DF game directory. A file that already
exists is never overwritten. If the command reports a failure, its output
is shown as an error and no file is saved. On Windows, `script` cannot open a
file saved under a name with accents.

Only text that is printed while the command runs is saved. Text that a tool
prints later, for example from a background task, still goes to the console.

Example
-------

``save-output autobutcher.txt autobutcher list_export``
    Export your `autobutcher` settings to ``autobutcher.txt``. To import them,
    load another fort and run ``script autobutcher.txt``.
