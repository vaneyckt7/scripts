-- A gui-based item creation script.
-- author Putnam
-- edited by expwnent

local argparse = require('argparse')
local createitem = reqscript('modtools/create-item')
local eventful = require('plugins.eventful')
local script = require('gui.script')
local widgets = require('gui.widgets')

local function getGenderString(gender)
    local sym = df.pronoun_type.attrs[gender].symbol
    if not sym then return '' end
    return '(' .. sym .. ')'
end

local function usesCreature(itemtype)
    local typesThatUseCreatures = {
        REMAINS = true,
        FISH = true,
        FISH_RAW = true,
        VERMIN = true,
        PET = true,
        EGG = true,
        CORPSE = true,
        CORPSEPIECE = true,
    }
    return typesThatUseCreatures[df.item_type[itemtype]]
end

local function getCreatureList()
    local crList = {}
    for k, cr in ipairs(df.global.world.raws.creatures.alphabetic) do
        for kk, ca in ipairs(cr.caste) do
            local str = ca.caste_name[0]
            str = str .. ' ' .. getGenderString(ca.sex)
            table.insert(crList, { str, nil, ca })
        end
    end
    return crList
end

local function getCreaturePartList(creatureID, casteID)
    local crpList = { { 'generic' } }
    for k, crp in ipairs(df.global.world.raws.creatures.all[creatureID].caste[casteID].body_info.body_parts) do
        local str = crp.name_singular[0][0]
        table.insert(crpList, { str })
    end
    return crpList
end

local function getCreaturePartLayerList(creatureID, casteID, partID)
    local crplList = { { 'whole' } }
    for k, crpl in ipairs(df.global.world.raws.creatures.all[creatureID].caste[casteID].body_info.body_parts[partID].layers) do
        local str = crpl.layer_name
        table.insert(crplList, { str })
    end
    return crplList
end

local function getCreatureMaterialList(creatureID, casteID)
    local crmList = {}
    for k, crm in ipairs(df.global.world.raws.creatures.all[creatureID].material) do
        local str = crm.id
        table.insert(crmList, { str })
    end
    return crmList
end

local function getCreatureRaceAndCaste(caste)
    return df.global.world.raws.creatures.list_creature[caste.index],
        df.global.world.raws.creatures.list_caste[caste.index]
end

local function getRestrictiveMatFilter(itemType, opts)
    if opts.unrestricted then return nil end
    local itemTypes = {
        WEAPON = function(mat, parent, typ, idx)
            return (mat.flags.ITEMS_WEAPON or mat.flags.ITEMS_WEAPON_RANGED)
        end,
        AMMO = function(mat, parent, typ, idx)
            return (mat.flags.ITEMS_AMMO)
        end,
        ARMOR = function(mat, parent, typ, idx)
            return (mat.flags.ITEMS_ARMOR or mat.flags.LEATHER)
        end,
        INSTRUMENT = function(mat, parent, typ, idx)
            return (mat.flags.ITEMS_HARD)
        end,
        AMULET = function(mat, parent, typ, idx)
            return (mat.flags.ITEMS_SOFT or mat.flags.ITEMS_HARD)
        end,
        ROCK = function(mat, parent, typ, idx)
            return (mat.flags.IS_STONE)
        end,
        BAR = function(mat, parent, typ, idx)
            return (mat.flags.IS_METAL or mat.flags.SOAP or mat.id == 'COAL' or
                mat.id == 'POTASH' or mat.id == 'ASH' or mat.id == 'PEARLASH')
        end,
        BLOCKS = function(mat, parent, typ, idx)
            return mat.flags.IS_STONE or mat.flags.IS_METAL or mat.flags.IS_GLASS or mat.flags.WOOD
        end,
        BAG = function(mat, parent, typ, idx)
            return mat.flags.SILK or mat.flags.THREAD_PLANT or mat.flags.YARN
        end,
    }
    for k, v in ipairs { 'GOBLET', 'FLASK', 'TOY', 'RING', 'CROWN', 'SCEPTER', 'FIGURINE', 'TOOL' } do
        itemTypes[v] = itemTypes.INSTRUMENT
    end
    for k, v in ipairs { 'SHIELD', 'HELM' } do
        itemTypes[v] = itemTypes.ARMOR
    end
    for k, v in ipairs { 'SHOES', 'GLOVES' } do
        itemTypes[v] = function(mat, parent, typ, idx)
            return itemTypes.ARMOR(mat, parent, typ, idx) or itemTypes.BAG(mat, parent, typ, idx)
        end
    end
    for k, v in ipairs { 'EARRING', 'BRACELET' } do
        itemTypes[v] = itemTypes.AMULET
    end
    itemTypes.BOULDER = itemTypes.ROCK
    return itemTypes[df.item_type[itemType]]
end

local function getMatFilter(itemtype, opts)
    local itemTypes = {
        SEEDS = function(mat, parent, typ, idx)
            return mat.flags.SEED_MAT
        end,
        PLANT = function(mat, parent, typ, idx)
            return mat.flags.STRUCTURAL_PLANT_MAT
        end,
        LEAVES = function(mat, parent, typ, idx)
            return mat.flags.STOCKPILE_PLANT_GROWTH
        end,
        MEAT = function(mat, parent, typ, idx)
            return mat.flags.MEAT
        end,
        CHEESE = function(mat, parent, typ, idx)
            return (mat.flags.CHEESE_PLANT or mat.flags.CHEESE_CREATURE)
        end,
        LIQUID_MISC = function(mat, parent, typ, idx)
            return mat.id == 'WATER' or mat.id == 'LYE' or mat.flags.LIQUID_MISC_PLANT or
                mat.flags.LIQUID_MISC_CREATURE or mat.flags.LIQUID_MISC_OTHER
        end,
        POWDER_MISC = function(mat, parent, typ, idx)
            return (mat.flags.POWDER_MISC_PLANT or mat.flags.POWDER_MISC_CREATURE)
        end,
        DRINK = function(mat, parent, typ, idx)
            return (mat.flags.ALCOHOL_PLANT or mat.flags.ALCOHOL_CREATURE)
        end,
        GLOB = function(mat, parent, typ, idx)
            return (mat.flags.STOCKPILE_GLOB)
        end,
        WOOD = function(mat, parent, typ, idx)
            return (mat.flags.WOOD)
        end,
        THREAD = function(mat, parent, typ, idx)
            return (mat.flags.THREAD_PLANT or mat.flags.SILK or mat.flags.YARN or mat.flags.STOCKPILE_THREAD_METAL)
        end,
        LEATHER = function(mat, parent, typ, idx)
            return (mat.flags.LEATHER)
        end,
    }
    return itemTypes[df.item_type[itemtype]] or getRestrictiveMatFilter(itemtype, opts)
end

local function qualityTable()
    -- number the options 0-5 to match the item_quality enum
    return { { 'None', key='STRING_A048' },
        { '-Well-crafted-', key='STRING_A049' },
        { '+Finely-crafted+', key='STRING_A050' },
        { '*Superior*', key='STRING_A051' },
        { string.char(240) .. 'Exceptional' .. string.char(240), key='STRING_A052' },
        { string.char(15) .. 'Masterwork' .. string.char(15), key='STRING_A053' },
    }
end

-- the answers given so far, for each running wish. Going back drops the last answer and runs the wish again; prompts that
-- still have an answer are then not shown.
local wishes = setmetatable({}, { __mode = 'k' })

-- show(title) shows a prompt and returns true and the selected values, false if the player cancelled, or nil if the prompt
-- was closed in another way. get_label turns the selected values into the text that later prompts show in their title.
local function ask(show, get_label)
    local wish = wishes[coroutine.running()]
    wish.step = wish.step + 1
    local answer = wish.answers[wish.step]
    if not answer then
        local labels = {}
        for _, previous in ipairs(wish.answers) do table.insert(labels, previous.label) end
        answer = table.pack(show(#labels > 0 and 'Wish: ' .. table.concat(labels, ', ') or 'Wish'))
        if not answer[1] then
            wish.go_back = answer[1] == false and table.remove(wish.answers) ~= nil
            return false
        end
        local label = get_label(table.unpack(answer, 2, answer.n)):trim()
        -- with labels of up to 29 characters, the longest title still fits in the smallest DF window (114 columns)
        answer.label = #label > 29 and label:sub(1, 26) .. '...' or label
        wish.answers[wish.step] = answer
    end
    return table.unpack(answer, 1, answer.n)
end

local function showListPrompt(text, get_choices, filter)
    return ask(function(title)
        return script.showListPrompt(title, text, COLOR_LIGHTGREEN, get_choices(), nil, filter)
    end, function(_, choice) return choice.text end)
end

local function showItemPrompt(text, item_filter, hide_none)
    local dialog
    return ask(function(title)
        dialog = require('gui.materials').ItemTypeDialog {
            frame_title = title,
            prompt = text,
            item_filter = item_filter,
            hide_none = hide_none,
            on_select = script.mkresume(true),
            on_cancel = script.mkresume(false),
            on_close = script.qresume(nil),
        }
        dialog:show()
        return script.wait()
    end, function()
        local _, choice = dialog.subviews.list:getSelected()
        return choice.text
    end)
end

local function showMaterialPrompt(title, prompt, filter, inorganic, creature, plant)
    local dialog = require('gui.materials').MaterialDialog {
        frame_title = title,
        prompt = prompt,
        mat_filter = filter,
        use_inorganic = inorganic,
        use_creature = creature,
        use_plant = plant,
        on_select = script.mkresume(true),
        on_cancel = script.mkresume(false),
        on_close = script.qresume(nil),
    }
    -- MaterialDialog itself ignores Esc while it shows its first menu
    dialog:addviews {
        widgets.HotkeyLabel {
            frame = { r = 0, b = 0 },
            key = 'LEAVESCREEN',
            label = 'Back',
            auto_width = true,
            visible = function() return not dialog.subviews.back.visible end,
            on_activate = dialog:callback('onEsc'),
        },
    }
    dialog:show()
    return script.wait()
end

local default_accessors = {
    get_item_type = function()
        return showItemPrompt('What item do you want?',
            function(itype) return df.item_type[itype] ~= 'FOOD' end, true)
    end,
    get_mat = function(itype, opts)
        if not usesCreature(itype) then
            return ask(function(title)
                return showMaterialPrompt(title, 'And what material should it be made of?',
                    not opts.unrestricted and getMatFilter(itype, opts) or nil)
            end, function(mat_type, mat_index)
                local matinfo = dfhack.matinfo.decode(mat_type, mat_index)
                return matinfo and matinfo:toString() or 'none'
            end)
        end
        local creatureok, _, creatureTable = showListPrompt('What creature should it be?', getCreatureList, true)
        if not creatureok then return false end
        local raceId, casteId = getCreatureRaceAndCaste(creatureTable[3])
        if df.item_type[itype] ~= 'CORPSEPIECE' then
            return true, -1, raceId, casteId, -1
        end
        local bodpartok, bodypart = showListPrompt('What body part should it be?',
            curry(getCreaturePartList, raceId, casteId), true)
        if not bodpartok then return false end
        local corpsepieceGeneric = false
        local partlayerok, partlayerID
        if bodypart == 1 then
            corpsepieceGeneric = true
            partlayerok, partlayerID = showListPrompt('What creature material should it be?',
                curry(getCreatureMaterialList, raceId, casteId), true)
        else
            --the offsets here are because indexes in lua are wonky (some start at 0, some start at 1), so we adjust for that,
            --as well as the index offset created by inserting the "generic" option at the start of the body part selection prompt
            bodypart = bodypart - 2
            partlayerok, partlayerID = showListPrompt('What tissue layer should it be?',
                curry(getCreaturePartLayerList, raceId, casteId, bodypart), true)
        end
        if not partlayerok then return false end
        if not corpsepieceGeneric then partlayerID = partlayerID - 1 end
        return true, -1, raceId, casteId, bodypart, partlayerID - 1, corpsepieceGeneric
    end,
    get_quality = function()
        return showListPrompt('What quality should it be?', qualityTable)
    end,
    get_description = function()
        return ask(function(title)
            return script.showInputPrompt(title, 'What should the slab say?', COLOR_WHITE)
        end, function(text) return '"' .. text .. '"' end)
    end,
    get_count = function()
        return ask(function(title)
            local ok, amount
            repeat
                ok, amount = script.showInputPrompt(title, 'How many do you want?', COLOR_LIGHTGREEN)
            until not ok or tonumber(amount)
            return ok, amount
        end, tostring)
    end,
}

local function startWish(unit, opts)
    local accessors = copyall(default_accessors)
    accessors.get_unit = function() return unit end
    script.start(function()
        local wish = { answers = {} }
        wishes[coroutine.running()] = wish
        repeat
            wish.step, wish.go_back = 0, false
            createitem.hackWish(accessors, opts)
        until not wish.go_back
    end)
end

if not dfhack.isMapLoaded() then
    qerror('create-item needs a loaded map to work')
end

local opts = {}
local positionals = argparse.processArgsGetopt({ ... }, {
    { nil, 'startup',      handler = function() opts.startup = true end },
    { 'f', 'unrestricted', handler = function() opts.unrestricted = true end },
    { 'h', 'help',         handler = function() opts.help = true end },
    {
        'u',
        'unit',
        hasArg = true,
        handler = function(arg) opts.unit = argparse.nonnegativeInt(arg, 'unit') end,
    },
    {
        'c',
        'count',
        hasArg = true,
        handler = function(arg) opts.count = argparse.nonnegativeInt(arg, 'count') end,
    },
    {
        'p',
        'pos',
        hasArg = true,
        handler = function(arg) opts.pos = argparse.coords(arg, 'pos') end,
    },
})

if positionals[1] == 'help' then opts.help = true end
if opts.help then
    print(dfhack.script_help())
    return
end

if opts.startup then
    eventful.onReactionComplete.hackWishP = function(reaction, _, unit)
        if not reaction.code:find('DFHACK_WISH') then return end
        startWish(unit, { count = 1 })
    end
    return
end

startWish(opts.unit and df.unit.find(opts.unit) or dfhack.gui.getSelectedUnit(true), opts)
