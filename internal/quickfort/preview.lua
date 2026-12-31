-- preview data structure management for the quickfort script
--@ module = true

if not dfhack_flags.module then
    qerror('this script cannot be called directly')
end

-- expands the preview bounds of the level to include the given area. pos is the upper left corner of the area.
-- must be called for every area of the blueprint, including tiles that are skipped and don't get a preview tile
function expand_bounds(ctx, pos, width, height)
    local preview = ctx.preview
    if not preview then return end
    local x2, y2 = pos.x + width - 1, pos.y + height - 1
    local bounds = ensure_key(preview.bounds, pos.z, {x1=pos.x, x2=x2, y1=pos.y, y2=y2})
    bounds.x1 = math.min(bounds.x1, pos.x)
    bounds.x2 = math.max(bounds.x2, x2)
    bounds.y1 = math.min(bounds.y1, pos.y)
    bounds.y2 = math.max(bounds.y2, y2)
end

-- sets the given preview position to the given value if it is not already set
-- if override is true, ignores whether the tile was previously set
-- returns whether the tile was set
function set_preview_tile(ctx, pos, is_valid_tile, override)
    local preview = ctx.preview
    if not preview then return false end
    local preview_row = ensure_keys(ctx.preview.tiles, pos.z, pos.y)
    if preview_row[pos.x] == nil then
        preview.total_tiles = preview.total_tiles + 1
    end
    if not override and preview_row[pos.x] ~= nil then
        return false
    end
    if not is_valid_tile and preview_row[pos.x] ~= is_valid_tile then
        preview.invalid_tiles = preview.invalid_tiles + 1
    end
    preview_row[pos.x] = is_valid_tile
    return true
end

-- merges the per-level bounds into a single box that spans all levels
-- returns nil if there are no bounds
function get_total_bounds(bounds)
    local total
    for z,b in pairs(bounds) do
        total = total or {x1=b.x1, x2=b.x2, y1=b.y1, y2=b.y2, z1=z, z2=z}
        total.x1, total.x2 = math.min(total.x1, b.x1), math.max(total.x2, b.x2)
        total.y1, total.y2 = math.min(total.y1, b.y1), math.max(total.y2, b.y2)
        total.z1, total.z2 = math.min(total.z1, z), math.max(total.z2, z)
    end
    return total
end

-- returns true if the tile is on the blueprint and will be correctly applied
-- returns false if the tile is on the blueprint and is an invalid tile
-- returns nil if the tile is not on the blueprint
function get_preview_tile(tiles, pos)
    return safe_index(tiles, pos.z, pos.y, pos.x)
end
