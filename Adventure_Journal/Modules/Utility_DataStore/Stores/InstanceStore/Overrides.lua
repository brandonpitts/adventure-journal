-- ============================================================================
-- Utility_DataStore - Stores/InstanceStore/Overrides.lua
-- Hand-kept fixes and additions; sync scripts never touch this file. Each entry
-- names exactly what it changes:
--   { key = <key>, field = "<field>", value = <value>, type = "correction" | "addition" | "faction",
--     faction = "Alliance" | "Horde" (faction type only), note = "<why>" }
-- Leave out field to add or replace a whole record (value is the record).
-- ============================================================================
local addonName, ns = ...

ns.DataStore.InstanceStore:SetOverrides({
    -- Onyxia's Lair: Blizzard's Forever raid overview; not yet confirmed by the client
    { key = 249, field = "minLevel", value = 60, type = "addition", note = "Blizzard's raid overview: level 60." },
    { key = 249, field = "maxLevel", value = 60, type = "addition", note = "Blizzard's raid overview: level 60." },
    { key = 249, field = "lockoutDays", value = 7, type = "addition",
      note = "Blizzard's raid overview: every raid resets weekly." },
    { key = 249, field = "attunement", value = { itemID = 16309, questIDs = { 6502, 6602 } }, type = "addition",
      note = "Blizzard's raid overview: every member carries the Drakefire Amulet (needn't be equipped), the reward "
          .. "of \"Drakefire Amulet\" (Alliance, 6502) and \"Blood of the Black Dragon Champion\" (Horde, 6602)." },
    -- Dungeon keys: the quests that award them (QuestStore rewards)
    { key = 289, field = "attunement", value = { itemID = 13704, questIDs = { 5505, 5511 } }, type = "addition",
      note = "The Skeleton Key opens Scholomance's gate: the reward of \"The Key to Scholomance\" (Alliance, 5505; "
          .. "Horde, 5511)." },
    { key = "upper_blackrock_spire", field = "attunement", value = { itemID = 12344, questIDs = { 4743 } },
      type = "addition",
      note = "The Seal of Ascension opens Upper Blackrock Spire: the reward of \"Seal of Ascension\" (4743)." },
    { key = 230, field = "attunement", value = { itemID = 11000, questIDs = { 3802 } }, type = "addition",
      note = "The Shadowforge Key opens Blackrock Depths' Shadowforge gates: the reward of \"Dark Iron Legacy\" "
          .. "(3802)." },
    -- Hyjal Summit and The Barrow Deeps: Blizzard's raid overview; not in the client yet (no map ID). When the
    -- client ships their maps, these move to map-ID keys and the client's values replace these.
    { key = "hyjal_summit", field = "maxPlayers", value = 20, type = "addition",
      note = "Blizzard's raid overview: 20 players." },
    { key = "hyjal_summit", field = "minLevel", value = 60, type = "addition",
      note = "Blizzard's raid overview: level 60." },
    { key = "hyjal_summit", field = "maxLevel", value = 60, type = "addition",
      note = "Blizzard's raid overview: level 60." },
    { key = "hyjal_summit", field = "lockoutDays", value = 7, type = "addition",
      note = "Blizzard's raid overview: every raid resets weekly." },
    { key = "barrow_deeps", field = "maxPlayers", value = 10, type = "addition",
      note = "Blizzard's raid overview: 10 players." },
    { key = "barrow_deeps", field = "minLevel", value = 60, type = "addition",
      note = "Blizzard's raid overview: level 60." },
    { key = "barrow_deeps", field = "maxLevel", value = 60, type = "addition",
      note = "Blizzard's raid overview: level 60." },
    { key = "barrow_deeps", field = "lockoutDays", value = 7, type = "addition",
      note = "Blizzard's raid overview: every raid resets weekly." },
    -- Blackrock Spire: one game map (229), listed as two separate entries, Lower on the Dungeons tab and Upper
    -- on the Raids tab. The map's own loot list was its two halves' lists combined.
    { key = "lower_blackrock_spire", field = "type", value = "dungeon", type = "addition",
      note = "Listed as its own dungeon, not a wing of Blackrock Spire." },
    { key = "upper_blackrock_spire", field = "type", value = "raid", type = "addition",
      note = "Listed as its own raid, not a wing of Blackrock Spire." },
    { key = "upper_blackrock_spire", field = "tier", value = 0, type = "addition",
      note = "Before Forever's first raid tier." },
    { key = 229, field = "itemIDs", value = nil, type = "correction",
      note = "Every item here is already on Lower or Upper Blackrock Spire; kept here, each would show the other's "
          .. "drops." },
    { key = "stratholme_living", field = "aliases", value = { "strat live", "strat living", "living", "balnazzar" },
      type = "addition", note = "The wing's old name (Living) still finds it in search." },
    { key = "stratholme_undead", field = "aliases", value = { "strat ud", "strat undead", "undead", "rivendare" },
      type = "addition", note = "The wing's old name (Undead) still finds it in search." },
})
