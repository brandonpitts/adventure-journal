-- ============================================================================
-- Utility_DataStore - Stores/QuestStore/Overrides.lua
-- Hand-kept fixes and additions; sync scripts never touch this file. Each entry
-- names exactly what it changes:
--   { key = <key>, field = "<field>", value = <value>, type = "correction" | "addition" | "faction",
--     faction = "Alliance" | "Horde" (faction type only), note = "<why>" }
-- Leave out field to add or replace a whole record (value is the record).
-- ============================================================================
local addonName, ns = ...

ns.DataStore.QuestStore:SetOverrides({
    -- This Must Be The Place (the Cozy Sleeping Bag) is for both factions: the client marks it Alliance, but a
    -- Horde character completed it (seen in game). The rest of its questline has no faction.
    { key = 79976, field = "faction", value = nil, type = "correction",
      note = "Both factions: completed on a Horde character (seen in game)." },
    -- An Unfortunate End has two copies on the same dead Night Watch Guard (271866) in Duskwood: 99267 for the
    -- Alliance and 98372 for both factions. Both give the Night Watchman's Torch; the client lists no reward on 98372.
    { key = 98372, field = "rewardItemIDs", value = { 280612 }, type = "addition",
      note = "The Night Watchman's Torch: offered on a Horde character (seen in game)." },
    -- An Imp's Request (8419) and Hot and Itchy (8420) are alternatives: the same Felcloth delivery from two
    -- givers, either one leading to The Wrong Stuff (8421). Neither requires the other.
    { key = 8419, field = "requires", value = nil, type = "correction",
      note = "Alternative to Hot and Itchy (8420), not a step after it." },
    { key = 8420, field = "requires", value = nil, type = "correction",
      note = "Alternative to An Imp's Request (8419), not a step after it." },
    -- Agamaggan's Blood is done outside Razorfen Downs, though its data and objective text name the dungeon.
    { key = 93604, field = "instanceIDs", value = nil, type = "correction",
      note = "Not a dungeon quest: the Virulent Blood of Agamaggan is outside Razorfen Downs." },
    -- Dire Maul's class books: each turns in a class book for that class's reward
    { key = 7498, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Rogue)." },
    { key = 7499, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Warrior)." },
    { key = 7500, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Mage)." },
    { key = 7501, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Paladin)." },
    { key = 7502, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Warlock)." },
    { key = 7503, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Hunter)." },
    { key = 7504, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Priest)." },
    { key = 7505, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Shaman)." },
    { key = 7506, field = "tags", value = { "book" }, type = "addition", note = "Dire Maul class book (Druid)." },
    { key = 545, field = "requires", value = { { questID = 544 } }, type = "correction",
      note = "Dalaran Patrols completes without Now We're Cooking (92433), a side quest from the same giver. Prison "
          .. "Break In as its prerequisite is unconfirmed." },
    -- Titles: the reward spell grants a character title
    { key = 4621, field = "tags", value = { "title" }, type = "addition", note = "Grants Bloodsail Admiral." },
    { key = 4621, field = "rewardTitle", value = { titleID = 144, label = "Bloodsail Admiral %s" }, type = "addition",
      note = "CharTitles 144 (its reward spell 1308836 is the Bloodsail Admiral Title)." },
    { key = 93128, field = "tags", value = { "title" }, type = "addition", note = "Grants a character title." },
    { key = 93196, field = "tags", value = { "title" }, type = "addition", note = "Grants a character title." },
    -- The two Khan Jehn quests take opposite sides, one title each. 93128 kills Khan Jehn, the Magram's khan, for
    -- Uthek the Wise of the Gelkis; 93196 is turned in to Khan Jehn himself.
    { key = 93128, field = "rewardTitle", value = { titleID = 1018, label = "%s of the Gelkis" }, type = "addition",
      note = "CharTitles 1018: turned in to Uthek the Wise (Gelkis)." },
    { key = 93196, field = "rewardTitle", value = { titleID = 1017, label = "%s of the Magram" }, type = "addition",
      note = "CharTitles 1017: turned in to Khan Jehn (Magram)." },
    -- Mount choices: the player picks one of the race's mounts. Forever counts each one done for every race once one
    -- is (97446 was completed on an Undead who picked a skeletal horse; seen in game by the user), so it can't say
    -- which mount was chosen
    { key = 95511, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Feline Friend." },
    { key = 96982, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Riding Kodo." },
    { key = 96989, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Riding Raptor." },
    { key = 96994, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Riding Wolf." },
    { key = 96996, field = "tags", value = { "mount-choice" }, type = "addition",
      note = "Your First Riding Galestrider." },
    { key = 96997, field = "tags", value = { "mount-choice" }, type = "addition",
      note = "A Steed in Death as They Were in Life." },
    { key = 97017, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Riding Ram." },
    { key = 97045, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Horse." },
    { key = 97046, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Mechanostrider." },
    { key = 97171, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Horse." },
    { key = 97446, field = "tags", value = { "mount-choice" }, type = "addition",
      note = "Your First Riding Kodo (lists the Lavender Kodo, 277960)." },
    { key = 98166, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Horse." },
    { key = 99326, field = "tags", value = { "mount-choice" }, type = "addition", note = "Your First Horse." },
    { key = 99210, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Dwarf)." },
    { key = 99211, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Undead)." },
    { key = 99212, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Gnome)." },
    { key = 99213, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Human)." },
    { key = 99214, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Night Elf)." },
    { key = 99215, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Orc)." },
    { key = 99216, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Skyborne)." },
    { key = 99217, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Tauren)." },
    { key = 99218, field = "tags", value = { "mount-choice" }, type = "addition", note = "An Epic Ride (Troll)." },
})
