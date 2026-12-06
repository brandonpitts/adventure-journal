-- ============================================================================
-- Utility_DataStore - Stores/AbilityStore/Overrides.lua
-- Hand-kept fixes and additions; sync scripts never touch this file. Each entry
-- names exactly what it changes:
--   { key = <key>, field = "<field>", value = <value>, type = "correction" | "addition" | "faction",
--     faction = "Alliance" | "Horde" (faction type only), note = "<why>" }
-- Leave out field to add or replace a whole record (value is the record).
-- ============================================================================
local addonName, ns = ...

ns.DataStore.AbilityStore:SetOverrides({
    -- Forever's SkillLineAbility has no row for Master Angler (the Stranglethorn Fishing Extravaganza's reward)
    { key = 1299323, field = "professionID", value = 356, type = "addition",
      note = "Fishing's skill line: Nat Pagle's Master Angler quest (8193) teaches it." },
    { key = 1299323, field = "professionTraining", value = true, type = "addition",
      note = "A Fishing rank, as the other Fishing training spells are." },
})
