-- Script to add unknown crafting recipes to the player's civ.

local itemDefs = df.global.world.raws.itemdefs
--outside fortress mode, civ_id does not point to the player's civ
local entity = dfhack.world.isFortressMode() and df.historical_entity.find(df.global.plotinfo.civ_id)
if (not entity) then
  qerror("Could not find the player's civilization. This script only works in fortress mode.")
end

local resources = entity.resources
local civ = entity.entity_raw
if (civ == nil) then
  qerror("Could not find civilization type!")
end

--array that categorises the various containers we need to access per type
--each type is represented by an array with the following elements:
  --1: the currently known recipes to the player civ
  --2: the native (non-exotic) recipes to the player civ
  --3: all possible recipes including exotic
local categories = { --as:{1:'number[]',2:'number[]',3:'df.itemdef[]'}[]
  weapon = {resources.weapon_type, civ.equipment.weapon_id, itemDefs.weapons },
  shield = {resources.shield_type, civ.equipment.shield_id, itemDefs.shields },
  ammo = {resources.ammo_type, civ.equipment.ammo_id, itemDefs.ammo },
  armor = {resources.armor_type, civ.equipment.armor_id, itemDefs.armor },
  gloves = {resources.gloves_type, civ.equipment.gloves_id, itemDefs.gloves },
  shoes = {resources.shoes_type, civ.equipment.shoes_id, itemDefs.shoes },
  helm = {resources.helm_type, civ.equipment.helm_id, itemDefs.helms },
  pants = {resources.pants_type, civ.equipment.pants_id, itemDefs.pants },
  tool = {resources.tool_type, civ.equipment.tool_id, itemDefs.tools},
  instrument = {resources.instrument_type, civ.equipment.instrument_id, itemDefs.instruments}
}

function getKnownAndNative(category, item)
  --returns the lists of known and native recipes that the given item belongs in
  --digging implements are separate from weapons in entity resources and in the civ's raws
  --known training weapons also have their own list, which keeps them wooden, but the raws list them as weapons
  --the civ's raws decide first, as in the game itself: a mod can list a pick as a weapon
  if (df.itemdef_weaponst:is_instance(item)) then
    local digger_id, weapon_id = civ.equipment.digger_id, civ.equipment.weapon_id
    if (checkNative(digger_id, item.subtype)) then
      return resources.digger_type, digger_id
    elseif (item.flags.TRAINING) then
      return resources.training_weapon_type, weapon_id
    elseif (item.skill_melee == df.job_skill.MINING and not checkNative(weapon_id, item.subtype)) then
      return resources.digger_type, digger_id
    end
  end
  return category[1], category[2]
end

function checkKnown(known, itemType)
  --checks if the item with the given subtype is already known to the civ
  --params:
    --known: the resources field for the civ
    --itemType: the item subtype we're checking
  for _, id in ipairs(known) do
    if id == itemType then
      return true
    end
  end
  return false
end

function checkNative(native, itemType)
  --checks if the given itemtype is native to the player's civ
  --params:
    --native: the list of native item types
    --itemType: the item subtype we're checking
  for _, id in ipairs(native) do
    if id == itemType then
      return true
    end
  end
  return false
end

function addItems(category, exotic)
  --makes all available recipes of the given category known to the player's civ
  --params:
    --category: the category of items we're adding
    --exotic: whether to add exotic items
  --returns: list of item objects that were added
  local all = category[3]
  local added = {} --as:df.itemdef[]

  for _, item in ipairs(all) do
    local item = item --as:df.itemdef_weaponst
    local subtype = item.subtype
    local itemOk = false
    local known, native = getKnownAndNative(category, item)

    --excludes procedural items, eg: "wavy spears" for divine origins
    --nor do we want known items
    if (not item.base_flags.GENERATED and not checkKnown(known, subtype)) then
      itemOk = true
    end

    if (not exotic and not checkNative(native, subtype)) then
      itemOk = false
    end

    if (itemOk) then
      known:insert('#', subtype)
      table.insert(added, item)
    end
  end

  return added
end

function printItems(itemList)
  for _, v in ipairs(itemList) do
    local v = v --as:df.itemdef_weaponst
    print("Added recipe " .. v.id .. " (" .. v.name .. ")")
  end
end

function addAllItems(exotic)
  printItems(addItems(categories.weapon, exotic))
  printItems(addItems(categories.shield, exotic))
  printItems(addItems(categories.ammo, exotic))
  printItems(addItems(categories.armor, exotic))
  printItems(addItems(categories.gloves, exotic))
  printItems(addItems(categories.shoes, exotic))
  printItems(addItems(categories.helm, exotic))
  printItems(addItems(categories.pants, exotic))
  printItems(addItems(categories.tool, exotic))
end

function addInstrumentReactions(instrument)
  --instruments and their pieces are made by reactions
  --workshops offer the reactions that the fort's own group knows, not the ones that the civ knows
  --returns: whether a reaction was added
  local added = false
  local pieces = {}
  for _, piece in ipairs(instrument.pieces) do
    pieces[piece.index] = true
  end
  local fort = df.historical_entity.find(df.global.plotinfo.group_id)
  for _, reaction in ipairs(df.global.world.raws.reactions.reactions) do
    for _, product in ipairs(reaction.products) do
      if (df.reaction_product_itemst:is_instance(product) and
          (product.item_type == df.item_type.INSTRUMENT and product.item_subtype == instrument.subtype or
           product.item_type == df.item_type.TOOL and pieces[product.item_subtype])) then
        for _, known in ipairs({resources.reaction_idx, fort.resources.reaction_idx}) do
          if (not checkKnown(known, reaction.index)) then
            known:insert('#', reaction.index)
            added = true
          end
        end
      end
    end
  end
  return added
end

function addSingleItem(itemstring)
  local itemType = nil  --The category of the item, the word before the ":"
  local itemId = nil    --The item within that category, what goes after the ":"

  if (itemstring ~= nil) then
    itemType, itemId = string.match(itemstring, "(.*):(.*)")
  else
    print("Usage: add-recipe single <item name> | Example: add-recipe single SHOES:ITEM_SHOES_BOOTS")
    return
  end
  if (itemType == nil or itemId == nil) then
    print("Usage: add-recipe single <item name> | Example: add-recipe single SHOES:ITEM_SHOES_BOOTS")
    return
  end
  local category = categories[string.lower(itemType)]
  if (category == nil) then return end

  --the tokens of generated instruments are not shown in the game, so also accept the name
  local instrumentName = category == categories.instrument and dfhack.toSearchNormalized(itemId)
  local found = false
  --assume the user knows what they're doing, so exotic, training and generated items are allowed
  --there is no break after a match: instruments of different civs can have the same name
  for _, item in ipairs(category[3]) do
    if (item.id == itemId or instrumentName and dfhack.toSearchNormalized(item.name) == instrumentName) then
      found = true
      --the civ can know an instrument that this fort has no reactions for
      local added = instrumentName and addInstrumentReactions(item)
      local known = getKnownAndNative(category, item)
      if (not checkKnown(known, item.subtype)) then
        known:insert('#', item.subtype)
        added = true
      end
      print((added and "Added recipe " or "Recipe already known: ") .. item.id .. " (" .. dfhack.df2console(item.name) .. ")")
    end
  end

  if (not found) then
    print("Could not add recipe: invalid item name")
  end
end

local args = {...}
local cmd = args[1]

if (cmd == "all") then
  addAllItems(true)
elseif (cmd == "native") then
  addAllItems(false)
elseif (cmd == "single") then
  addSingleItem(args[2])
else
  print(dfhack.script_help())
end
