-- ============================================================================
-- Utility_DataStore - Stores/RaceStore/Overrides.lua
-- Hand-kept fixes and additions; sync scripts never touch this file. Each entry
-- names exactly what it changes:
--   { key = <key>, field = "<field>", value = <value>, type = "correction" | "addition" | "faction",
--     faction = "Alliance" | "Horde" (faction type only), note = "<why>" }
-- Leave out field to add or replace a whole record (value is the record).
-- A newly playable race needs one entry here: its home zones (capital first, then its starting zone).
-- ============================================================================
local addonName, ns = ...

ns.DataStore.RaceStore:SetOverrides({
    -- Home zones: where the race's class trainers stand (the race's capital and starting zone)
    { key = 1, field = "homeZones", value = { 1453, 1429 }, type = "addition",
      note = "Human: Stormwind City, Elwynn Forest." },
    { key = 2, field = "homeZones", value = { 1454, 1411 }, type = "addition",
      note = "Orc: Orgrimmar, Durotar." },
    { key = 3, field = "homeZones", value = { 1455, 1426 }, type = "addition",
      note = "Dwarf: Ironforge, Dun Morogh." },
    { key = 4, field = "homeZones", value = { 1457, 1438 }, type = "addition",
      note = "Night Elf: Darnassus, Teldrassil." },
    { key = 5, field = "homeZones", value = { 1458, 1420 }, type = "addition",
      note = "Undead: Undercity, Tirisfal Glades." },
    { key = 6, field = "homeZones", value = { 1456, 1412 }, type = "addition",
      note = "Tauren: Thunder Bluff, Mulgore." },
    { key = 7, field = "homeZones", value = { 1455, 1426 }, type = "addition",
      note = "Gnome: Ironforge, Dun Morogh." },
    { key = 8, field = "homeZones", value = { 1454, 1411 }, type = "addition",
      note = "Troll: Orgrimmar, Durotar." },

    -- Home factions: the reputation a race's mount vendor asks of the faction's other races (Exalted), from
    -- warcraft.wiki.gg's Racial mount page; not yet seen in game
    { key = 1, field = "homeFactionID", value = 72, type = "addition", note = "Human: Stormwind." },
    { key = 2, field = "homeFactionID", value = 76, type = "addition", note = "Orc: Orgrimmar." },
    { key = 3, field = "homeFactionID", value = 47, type = "addition", note = "Dwarf: Ironforge." },
    { key = 4, field = "homeFactionID", value = 69, type = "addition", note = "Night Elf: Darnassus." },
    { key = 5, field = "homeFactionID", value = 68, type = "addition", note = "Undead: Undercity." },
    { key = 6, field = "homeFactionID", value = 81, type = "addition", note = "Tauren: Thunder Bluff." },
    { key = 7, field = "homeFactionID", value = 54, type = "addition", note = "Gnome: Gnomeregan Exiles." },
    { key = 8, field = "homeFactionID", value = 530, type = "addition", note = "Troll: Darkspear Trolls." },
})
