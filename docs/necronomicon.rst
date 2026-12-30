necronomicon
============

.. dfhack-tool::
    :summary: Find books that contain the secrets of life and death.
    :tags: fort inspection items

Lists all books in the fortress (or world) that contain the secrets to life and
death. To zoom to the books in fortress mode, go to the ``Artifacts`` tab in
`gui/sitemap` and click on their names. Slabs are not listed by default since
dwarves cannot read secrets from a slab in fort mode.

Usage
-----

::

    necronomicon [<options>]

Options
-------

``-s``, ``--include-slabs``
    Also list slabs that contain the secrets of life and death. Note that
    dwarves cannot read the secrets from a slab in fort mode.

``-w``, ``--world``
    Lists ALL secret-containing items across the entire world, not just your
    fortress.

API
---

Other scripts can call these functions from the return value of
``reqscript('necronomicon')``:

* ``get_book_interactions(item)``

Returns the title of the given book or scroll and a list of the interactions
(``df.interaction``) that it teaches. The title is ``nil`` if nothing is written
on the item. The list is empty if the item contains no secrets.

* ``get_interaction_names(interactions)``

Returns a list of the names of the powers that the given interactions grant,
e.g. ``Raise fetid corpse``.

* ``check_slab_secrets(item)``

Returns whether the given slab contains secrets.

* ``get_item_artifact(item)``

Returns the artifact record of the given item, or ``nil`` if it is not an
artifact.

API usage example::

    local necronomicon = reqscript('necronomicon')

    for _, vec in ipairs{df.global.world.items.other.BOOK, df.global.world.items.other.TOOL} do
        for _, item in ipairs(vec) do
            local title, interactions = necronomicon.get_book_interactions(item)
            if #interactions > 0 then
                local names = necronomicon.get_interaction_names(interactions)
                print(dfhack.df2console(title), table.concat(names, ', '))
            end
        end
    end
