-- ============================================================================
-- Utility_DataStore - Stores/NpcStore/Overrides.lua
-- Hand-kept fixes and additions; sync scripts never touch this file. Each entry
-- names exactly what it changes:
--   { key = <key>, field = "<field>", value = <value>, type = "correction" | "addition" | "faction",
--     faction = "Alliance" | "Horde" (faction type only), note = "<why>" }
-- Leave out field to add or replace a whole record (value is the record).
-- ============================================================================
local addonName, ns = ...

ns.DataStore.NpcStore:SetOverrides({
    -- The dead Night Watch Guard (An Unfortunate End: the Night Watchman's Torch) moves between ten spots in
    -- Duskwood, one at a time. From Wowhead's guide "How to Acquire the Night Watchman's Torch" (WoW: Forever),
    -- whose players' comments confirm most of them; not yet seen in game.
    { key = 271866, field = "spawns", type = "addition",
      note = "Duskwood spots from Wowhead's Night Watchman's Torch guide (WoW: Forever); not yet seen in game.",
      value = {
          { uiMapID = 1431, x = 0.210, y = 0.320 }, -- Raven Hill Cemetery
          { uiMapID = 1431, x = 0.209, y = 0.344 }, -- Raven Hill Cemetery
          { uiMapID = 1431, x = 0.237, y = 0.334 }, -- Raven Hill Cemetery
          { uiMapID = 1431, x = 0.170, y = 0.540 }, -- Raven Hill
          { uiMapID = 1431, x = 0.218, y = 0.726 }, -- inside a barn
          { uiMapID = 1431, x = 0.300, y = 0.674 }, -- Vul'Gol Ogre Mound
          { uiMapID = 1431, x = 0.478, y = 0.594 },
          { uiMapID = 1431, x = 0.459, y = 0.783 }, -- southern Duskwood
          { uiMapID = 1431, x = 0.661, y = 0.341 },
          { uiMapID = 1431, x = 0.688, y = 0.697 }, -- by Tranquil Gardens Cemetery
      } },

    -- Racial mount vendors: each sells to its race at any standing, to the faction's other races only at Exalted
    -- with the race's home faction (RaceStore homeFactionID), swift mounts too. From warcraft.wiki.gg's Racial mount
    -- page and Merideth Carlson's; the client's data doesn't hold it. Not yet seen in game.
    { key = 384, field = "vendorRaceID", value = 1, type = "addition", note = "Katie Hunter: Human (wiki)." },
    { key = 2357, field = "vendorRaceID", value = 1, type = "addition", note = "Merideth Carlson: Human (wiki)." },
    { key = 1261, field = "vendorRaceID", value = 3, type = "addition", note = "Veron Amberstill: Dwarf (wiki)." },
    { key = 4730, field = "vendorRaceID", value = 4, type = "addition", note = "Lelanai: Night Elf (wiki)." },
    { key = 7955, field = "vendorRaceID", value = 7, type = "addition", note = "Milli Featherwhistle: Gnome (wiki)." },
    { key = 3362, field = "vendorRaceID", value = 2, type = "addition", note = "Ogunaro Wolfrunner: Orc (wiki)." },
    { key = 4731, field = "vendorRaceID", value = 5, type = "addition", note = "Zachariah Post: Undead (wiki)." },
    { key = 3685, field = "vendorRaceID", value = 6, type = "addition", note = "Harb Clawhoof: Tauren (wiki)." },
    { key = 7952, field = "vendorRaceID", value = 8, type = "addition", note = "Zjolnir: Troll (wiki)." },
})
