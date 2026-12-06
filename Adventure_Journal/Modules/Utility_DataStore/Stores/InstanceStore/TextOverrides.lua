-- ============================================================================
-- Utility_DataStore - Stores/InstanceStore/TextOverrides.lua
-- Hand-kept text and hint fixes; sync scripts never touch this file (Texts.lua
-- is generated). Each entry names exactly what it changes:
--   { key = <key>, text = "description", value = "...", type = "correction", note = "<why>" }
--   { key = <key>, hint = "<field>", value = "...", type = "correction" | "addition", note = "<why>" }
-- A hint correction replaces every hint on that field; an addition adds one.
-- Optional: faction = "Alliance" | "Horde", from (default "manual").
-- ============================================================================
local addonName, ns = ...

ns.DataStore.InstanceStore:SetTextOverrides({
    { key = 249, text = "description", type = "correction",
      note = "Blizzard's Forever raid overview (news 24303009), trimmed",
      value = "Deep in Dustwallow Marsh, Onyxia, a dragon of the Black Dragonflight and the younger sister of "
          .. "Nefarian, guards her brood while working to manipulate Azeroth's mortal races." },
    { key = "hyjal_summit", text = "description", type = "correction",
      note = "Blizzard's Forever raid overview (news 24303009), trimmed",
      value = "At the peak of Mount Hyjal near the World Tree Nordrassil, raid groups choose from multiple paths "
          .. "across the mountain, exploring ruins above and below ground as they confront the forces threatening "
          .. "Hyjal." },
    { key = "barrow_deeps", text = "description", type = "correction",
      note = "Blizzard's Forever raid overview (news 24303009), trimmed",
      value = "Hidden beneath Kalimdor, the prison that held Illidan Stormrage for 10,000 years has been opened. "
          .. "Players descend to learn what became of those left behind and how the wardens plan to contain the "
          .. "danger below." },
})
