local _, ns = ...

-------------------------------------------------------
-- Teleport database
--
-- One line per teleport:
--   { toy = itemID | item = itemID | spell = spellID, map = uiMapID }
--
--   map     destination uiMapID (zone names come from the game, so they
--           are localized for free). Use a table for faction-dependent
--           destinations: map = { Alliance = 582, Horde = 590 }.
--           A plain list means several destinations: map = { 2599, 2600 }.
--           HOME = goes to your hearthstone location.
--           ANY  = destination you choose / changes every time.
--           nil  = unknown yet: ZonePorts learns it the first time you use it.
--   portal  mage portal (for groups); can be hidden in options.
--   random  lands on a random spot of the map's continent (wormholes).
--
-- IDs verified against the game data (wago.tools) for 12.1.5.
-- Find new teleports after a patch with: python tools/zp_tool.py new
-------------------------------------------------------
local HOME, ANY = "HOME", "ANY"
ns.HOME, ns.ANY = HOME, ANY

ns.DATA = {
    ---------------------------------------------------
    -- Home: hearthstone and its decorative variants
    ---------------------------------------------------
    { item = 6948,   map = HOME }, -- Hearthstone
    { spell = 556,   map = HOME }, -- Astral Recall (shaman)
    { item = 28585,  map = HOME }, -- Ruby Slippers
    { item = 142298, map = HOME }, -- Astonishingly Scarlet Slippers
    { item = 37118,  map = HOME }, -- Scroll of Recall
    { item = 44314,  map = HOME }, -- Scroll of Recall II
    { item = 44315,  map = HOME }, -- Scroll of Recall III
    { item = 68808,  map = HOME }, -- Hero's Hearthstone
    { item = 68809,  map = HOME }, -- Veteran's Hearthstone
    { item = 92510,  map = HOME }, -- Vol'jin's Hearthstone
    { item = 201957, map = HOME }, -- Thrall's Hearthstone
    { item = 250411, map = HOME }, -- Timerunner's Hearthstone
    { toy = 54452,   map = HOME }, -- Ethereal Portal
    { toy = 64488,   map = HOME }, -- The Innkeeper's Daughter
    { toy = 93672,   map = HOME }, -- Dark Portal
    { toy = 142542,  map = HOME }, -- Tome of Town Portal
    { toy = 162973,  map = HOME }, -- Greatfather Winter's Hearthstone
    { toy = 163045,  map = HOME }, -- Headless Horseman's Hearthstone
    { toy = 165669,  map = HOME }, -- Lunar Elder's Hearthstone
    { toy = 165670,  map = HOME }, -- Peddlefeet's Lovely Hearthstone
    { toy = 165802,  map = HOME }, -- Noble Gardener's Hearthstone
    { toy = 166746,  map = HOME }, -- Fire Eater's Hearthstone
    { toy = 166747,  map = HOME }, -- Brewfest Reveler's Hearthstone
    { toy = 168907,  map = HOME }, -- Holographic Digitalization Hearthstone
    { toy = 172179,  map = HOME }, -- Eternal Traveler's Hearthstone
    { toy = 180290,  map = HOME }, -- Night Fae Hearthstone
    { toy = 182773,  map = HOME }, -- Necrolord Hearthstone
    { toy = 183716,  map = HOME }, -- Venthyr Sinstone
    { toy = 184353,  map = HOME }, -- Kyrian Hearthstone
    { toy = 188952,  map = HOME }, -- Dominated Hearthstone
    { toy = 190196,  map = HOME }, -- Enlightened Hearthstone
    { toy = 190237,  map = HOME }, -- Broker Translocation Matrix
    { toy = 193588,  map = HOME }, -- Timewalker's Hearthstone
    { toy = 200630,  map = HOME }, -- Ohn'ir Windsage's Hearthstone
    { toy = 205255,  map = HOME }, -- Niffen Diggin' Mitts
    { toy = 206195,  map = HOME }, -- Path of the Naaru
    { toy = 208704,  map = HOME }, -- Deepdweller's Earthen Hearthstone
    { toy = 209035,  map = HOME }, -- Hearthstone of the Flame
    { toy = 210455,  map = HOME }, -- Draenic Hologem
    { toy = 211788,  map = HOME }, -- Tess's Peacebloom
    { toy = 212337,  map = HOME }, -- Stone of the Hearth
    { toy = 228940,  map = HOME }, -- Notorious Thread's Hearthstone
    { toy = 235016,  map = HOME }, -- Redeployment Module
    { toy = 236687,  map = HOME }, -- Explosive Hearthstone
    { toy = 245970,  map = HOME }, -- P.O.S.T. Master's Express Hearthstone
    { toy = 246565,  map = HOME }, -- Cosmic Hearthstone
    { toy = 257736,  map = HOME }, -- Lightcalled Hearthstone
    { toy = 263489,  map = HOME }, -- Naaru's Enfold
    { toy = 263933,  map = HOME }, -- Preyseeker's Hearthstone
    { toy = 264367,  map = HOME }, -- Mycomancer's Hearthspore
    { toy = 265100,  map = HOME }, -- Corewarden's Hearthstone
    { toy = 276370,  map = HOME }, -- Lightveil Hearth Beacon
    { toy = 281136,  map = HOME }, -- Hiveborne Hearthstone
    { toy = 281615,  map = HOME }, -- Shadeweaver's Hearthstone
    { toy = 288912,  map = HOME }, -- Wood-Cursed Hearthstone

    ---------------------------------------------------
    -- Variable destination
    ---------------------------------------------------
    { spell = 1233637, map = ANY }, -- Teleport Home (player housing)
    { spell = 312372,  map = ANY }, -- Return to Camp (vulpera)
    { spell = 265225,  map = ANY }, -- Mole Machine (dark iron dwarf)
    { toy = 141605,  map = ANY }, -- Flight Master's Whistle (nearest flight master)
    { toy = 230850,  map = ANY }, -- Delve-O-Bot 7001 (random Bountiful Delve)
    { toy = 136849,  map = ANY }, -- Nature's Beacon (random natural location)
    { toy = 64457,   map = ANY }, -- The Last Relic of Argus (random)
    { toy = 153004,  map = ANY }, -- Unstable Portal Emitter (random)

    ---------------------------------------------------
    -- Mage teleports and portals
    ---------------------------------------------------
    { spell = 3561,   map = 84 },                -- Teleport: Stormwind
    { spell = 10059,  map = 84, portal = true }, -- Portal: Stormwind
    { spell = 3562,   map = 87 },                -- Teleport: Ironforge
    { spell = 11416,  map = 87, portal = true }, -- Portal: Ironforge
    { spell = 3565,   map = 89 },                -- Teleport: Darnassus
    { spell = 11419,  map = 89, portal = true }, -- Portal: Darnassus
    { spell = 32271,  map = 103 },               -- Teleport: Exodar
    { spell = 32266,  map = 103, portal = true },-- Portal: Exodar
    { spell = 49359,  map = 70 },                -- Teleport: Theramore
    { spell = 49360,  map = 70, portal = true }, -- Portal: Theramore
    { spell = 3567,   map = 85 },                -- Teleport: Orgrimmar
    { spell = 11417,  map = 85, portal = true }, -- Portal: Orgrimmar
    { spell = 3563,   map = 90 },                -- Teleport: Undercity
    { spell = 11418,  map = 90, portal = true }, -- Portal: Undercity
    { spell = 3566,   map = 88 },                -- Teleport: Thunder Bluff
    { spell = 11420,  map = 88, portal = true }, -- Portal: Thunder Bluff
    { spell = 32272,  map = 110 },               -- Teleport: Silvermoon (Burning Crusade)
    { spell = 32267,  map = 110, portal = true },-- Portal: Silvermoon (Burning Crusade)
    { spell = 49358,  map = 51 },                -- Teleport: Stonard
    { spell = 49361,  map = 51, portal = true }, -- Portal: Stonard
    { spell = 33690,  map = 111 },               -- Teleport: Shattrath (Alliance)
    { spell = 33691,  map = 111, portal = true },-- Portal: Shattrath (Alliance)
    { spell = 35715,  map = 111 },               -- Teleport: Shattrath (Horde)
    { spell = 35717,  map = 111, portal = true },-- Portal: Shattrath (Horde)
    { spell = 53140,  map = 125 },               -- Teleport: Dalaran - Northrend
    { spell = 53142,  map = 125, portal = true },-- Portal: Dalaran - Northrend
    { spell = 120145, map = 25 },                -- Ancient Teleport: Dalaran (Hillsbrad crater)
    { spell = 120146, map = 25, portal = true }, -- Ancient Portal: Dalaran
    { spell = 88342,  map = 245 },               -- Teleport: Tol Barad (Alliance)
    { spell = 88345,  map = 245, portal = true },-- Portal: Tol Barad (Alliance)
    { spell = 88344,  map = 245 },               -- Teleport: Tol Barad (Horde)
    { spell = 88346,  map = 245, portal = true },-- Portal: Tol Barad (Horde)
    { spell = 132621, map = 390 },               -- Teleport: Vale of Eternal Blossoms (Alliance)
    { spell = 132620, map = 390, portal = true },-- Portal: Vale of Eternal Blossoms (Alliance)
    { spell = 132627, map = 390 },               -- Teleport: Vale of Eternal Blossoms (Horde)
    { spell = 132626, map = 390, portal = true },-- Portal: Vale of Eternal Blossoms (Horde)
    { spell = 176248, map = 622 },               -- Teleport: Stormshield
    { spell = 176246, map = 622, portal = true },-- Portal: Stormshield
    { spell = 176242, map = 624 },               -- Teleport: Warspear
    { spell = 176244, map = 624, portal = true },-- Portal: Warspear
    { spell = 224869, map = 627 },               -- Teleport: Dalaran - Broken Isles
    { spell = 224871, map = 627, portal = true },-- Portal: Dalaran - Broken Isles
    { spell = 193759, map = 734 },               -- Teleport: Hall of the Guardian
    { spell = 281403, map = 1161 },              -- Teleport: Boralus
    { spell = 281400, map = 1161, portal = true },-- Portal: Boralus
    { spell = 281404, map = 1165 },              -- Teleport: Dazar'alor
    { spell = 281402, map = 1165, portal = true },-- Portal: Dazar'alor
    { spell = 344587, map = 1670 },              -- Teleport: Oribos
    { spell = 344597, map = 1670, portal = true },-- Portal: Oribos
    { spell = 395277, map = 2112 },              -- Teleport: Valdrakken
    { spell = 395289, map = 2112, portal = true },-- Portal: Valdrakken
    { spell = 446540, map = 2339 },              -- Teleport: Dornogal
    { spell = 446534, map = 2339, portal = true },-- Portal: Dornogal
    { spell = 1259190, map = 2393 },             -- Teleport: Silvermoon City
    { spell = 1259194, map = 2393, portal = true },-- Portal: Silvermoon City

    ---------------------------------------------------
    -- Other class spells
    ---------------------------------------------------
    { spell = 50977,  map = 647 }, -- Death Gate (Acherus)
    { spell = 193753, map = 715 }, -- Dreamwalk (Emerald Dreamway)
    { spell = 18960,  map = 80 },  -- Teleport: Moonglade
    { spell = 126892, map = 709 }, -- Zen Pilgrimage (Peak of Serenity)

    ---------------------------------------------------
    -- Toys
    ---------------------------------------------------
    { toy = 110560, map = { Alliance = 582, Horde = 590 } }, -- Garrison Hearthstone
    { toy = 140192, map = 627 },  -- Dalaran Hearthstone
    { toy = 43824,  map = 125 },  -- The Schools of Arcane Magic - Mastery
    { toy = 151016, map = 104 },  -- Fractured Necrolyte Skull (Black Temple)
    { toy = 18984,  map = 83 },   -- Dimensional Ripper - Everlook
    { toy = 18986,  map = 71 },   -- Ultrasafe Transporter: Gadgetzan
    { toy = 30542,  map = 109 },  -- Dimensional Ripper - Area 52
    { toy = 30544,  map = 105 },  -- Ultrasafe Transporter: Toshley's Station
    { toy = 48933,  map = 113,  random = true }, -- Wormhole Generator: Northrend
    { toy = 87215,  map = 424,  random = true }, -- Wormhole Generator: Pandaria
    { toy = 112059, map = 572,  random = true }, -- Wormhole Centrifuge (Draenor)
    { toy = 151652, map = 905,  random = true }, -- Wormhole Generator: Argus
    { toy = 168807, map = 876,  random = true }, -- Wormhole Generator: Kul Tiras
    { toy = 168808, map = 875,  random = true }, -- Wormhole Generator: Zandalar
    { toy = 172924, map = 1550, random = true }, -- Wormhole Generator: Shadowlands
    { toy = 198156, map = 1978, random = true }, -- Wyrmhole Generator: Dragon Isles
    { toy = 221966, map = 2274, random = true }, -- Wormhole Generator: Khaz Algar
    { toy = 248485, map = 2537, random = true }, -- Wormhole Generator: Quel'Thalas
    { toy = 266370, map = 2537, random = true }, -- Dundun's Abundant Travel Method (current Abundant location)
    { toy = 276371, map = { 2599, 2600 } },      -- Lightveil Recall Beacon (Umbral Base Camp in Naigtal or Val)
    { toy = 286643, map = { 2647, 2648 } },      -- Kinduru's Spiriting Quill (Labyrinth of Kindo'jan treasure room)
    { toy = 243056, map = 2339 },  -- Delver's Mana-Bound Ethergate (Dornogal)
    { toy = 253629, map = 2393 },  -- Personal Key to the Arcantina
    { toy = 95567,  map = 504 },   -- Kirin Tor Beacon (Isle of Thunder only)
    { toy = 95568,  map = 504 },   -- Sunreaver Beacon (Isle of Thunder only)
    { toy = 140324, map = 680 },   -- Mobile Telemancy Beacon (Shal'aran, Suramar only)
    { toy = 169297, map = 91 },    -- Stormpike Insignia (Alterac Valley only)
    { toy = 169298, map = 91 },    -- Frostwolf Insignia (Alterac Valley only)

    ---------------------------------------------------
    -- Items (equippable ones are equipped automatically)
    ---------------------------------------------------
    { item = 40585,  map = 125 }, -- Signet of the Kirin Tor
    { item = 40586,  map = 125 }, -- Band of the Kirin Tor
    { item = 44934,  map = 125 }, -- Loop of the Kirin Tor
    { item = 44935,  map = 125 }, -- Ring of the Kirin Tor
    { item = 45688,  map = 125 }, -- Inscribed Band of the Kirin Tor
    { item = 45689,  map = 125 }, -- Inscribed Loop of the Kirin Tor
    { item = 45690,  map = 125 }, -- Inscribed Ring of the Kirin Tor
    { item = 45691,  map = 125 }, -- Inscribed Signet of the Kirin Tor
    { item = 48954,  map = 125 }, -- Etched Band of the Kirin Tor
    { item = 48955,  map = 125 }, -- Etched Loop of the Kirin Tor
    { item = 48956,  map = 125 }, -- Etched Ring of the Kirin Tor
    { item = 48957,  map = 125 }, -- Etched Signet of the Kirin Tor
    { item = 51557,  map = 125 }, -- Runed Signet of the Kirin Tor
    { item = 51558,  map = 125 }, -- Runed Loop of the Kirin Tor
    { item = 51559,  map = 125 }, -- Runed Ring of the Kirin Tor
    { item = 51560,  map = 125 }, -- Runed Band of the Kirin Tor
    { item = 52251,  map = 125 }, -- Jaina's Locket
    { item = 139599, map = 627 }, -- Empowered Ring of the Kirin Tor
    { item = 223988, map = 627 }, -- Dalaran Hearthstone
    { item = 247894, map = 627 }, -- Dalaran Hearthstone
    { item = 46874,  map = 118 }, -- Argent Crusader's Tabard (Icecrown)
    { item = 50287,  map = 210 }, -- Boots of the Bay (Booty Bay)
    { item = 32757,  map = 104 }, -- Blessed Medallion of Karabor
    { item = 22589,  map = 42 },  -- Atiesh, Greatstaff of the Guardian (Karazhan)
    { item = 22630,  map = 42 },  -- Atiesh, Greatstaff of the Guardian
    { item = 22631,  map = 42 },  -- Atiesh, Greatstaff of the Guardian
    { item = 22632,  map = 42 },  -- Atiesh, Greatstaff of the Guardian
    { item = 142469, map = 42 },  -- Violet Seal of the Grand Magus (Karazhan)
    { item = 21711,  map = 80 },  -- Lunar Festival Invitation (Moonglade)
    { item = 37863,  map = 35 },  -- Direbrew's Remote (Blackrock Mountain)
    { item = 58487,  map = 207 }, -- Potion of Deepholm
    { item = 63206,  map = 84 },  -- Wrap of Unity (Alliance)
    { item = 63352,  map = 84 },  -- Shroud of Cooperation (Alliance)
    { item = 65360,  map = 84 },  -- Cloak of Coordination (Alliance)
    { item = 63207,  map = 85 },  -- Wrap of Unity (Horde)
    { item = 63353,  map = 85 },  -- Shroud of Cooperation (Horde)
    { item = 65274,  map = 85 },  -- Cloak of Coordination (Horde)
    { item = 132120, map = 84 },  -- Stormwind Portal Stone
    { item = 132119, map = 85 },  -- Orgrimmar Portal Stone
    { item = 146796, map = 627 }, -- Dalaran Portal Stone
    { item = 159671, map = 81 },  -- Silithus Portal Stone
    { item = 249229, map = 104 }, -- Black Temple Scroll
    { item = 129276, map = 630 }, -- Beginner's Guide to Dimensional Rifting (Azsuna)
    { item = 138448, map = 627 }, -- Emblem of Margoss
    { item = 202046, map = 942 }, -- Lucky Tortollan Charm (Stormsong Valley)
    { item = 128353 },            -- Admiral's Compass (garrison shipyard)
    { item = 63379,  map = 245 }, -- Baradin's Wardens Tabard
    { item = 63378,  map = 245 }, -- Hellscream's Reach Tabard
    { item = 95051,  map = 84 },  -- The Brassiest Knuckle (Bizmo's Brewpub)
    { item = 118907, map = 84 },  -- Pit Fighter's Punching Ring (Bizmo's Brewpub)
    { item = 144391, map = 84 },  -- Pugilist's Powerful Punching Ring (Bizmo's Brewpub)
    { item = 95050,  map = 85 },  -- The Brassiest Knuckle (Brawl'gar Arena)
    { item = 118908, map = 85 },  -- Pit Fighter's Punching Ring (Brawl'gar Arena)
    { item = 144392, map = 85 },  -- Pugilist's Powerful Punching Ring (Brawl'gar Arena)
    { item = 103678, map = 554 }, -- Time-Lost Artifact (Timeless Isle)
    { item = 219222, map = 554 }, -- Time-Lost Artifact
    { item = 118662, map = 525 }, -- Bladespire Relic (Frostfire Ridge)
    { item = 118663, map = 539 }, -- Relic of Karabor (Shadowmoon Valley)
    { item = 139590, map = 25 },  -- Scroll of Teleport: Ravenholdt
    { item = 141013, map = 680 }, -- Scroll of Town Portal: Shala'nir
    { item = 141014, map = 680 }, -- Scroll of Town Portal: Sashj'tar
    { item = 141015, map = 680 }, -- Scroll of Town Portal: Kal'delar
    { item = 141016, map = 680 }, -- Scroll of Town Portal: Faronaar
    { item = 141017, map = 680 }, -- Scroll of Town Portal: Lian'tril
    { item = 166560, map = 1161 },-- Captain's Signet of Command (Boralus)
    { item = 166559, map = 1165 },-- Commander's Signet of Battle (Dazar'alor)
    { item = 167075, map = 1462 },-- Ultrasafe Transporter: Mechagon
    { item = 184504, map = 1670 },-- Attendant's Pocket Portal: Oribos
    { item = 184500, map = 1533 },-- Attendant's Pocket Portal: Bastion
    { item = 184502, map = 1536 },-- Attendant's Pocket Portal: Maldraxxus
    { item = 184503, map = 1565 },-- Attendant's Pocket Portal: Ardenweald
    { item = 184501, map = 1525 },-- Attendant's Pocket Portal: Revendreth
    { item = 234389, map = 2346 },-- Gallagio Loyalty Rewards Card: Silver
    { item = 234390, map = 2346 },-- Gallagio Loyalty Rewards Card: Gold
    { item = 234391, map = 2346 },-- Gallagio Loyalty Rewards Card: Platinum
    { item = 234392, map = 2346 },-- Gallagio Loyalty Rewards Card: Black
    { item = 234393, map = 2346 },-- Gallagio Loyalty Rewards Card: Diamond
    { item = 234394, map = 2346 },-- Gallagio Loyalty Rewards Card: Legendary

    ---------------------------------------------------
    -- Dungeon and raid teleports (Hero's Path),
    -- mapped to the zone of the entrance
    ---------------------------------------------------
    -- Mists of Pandaria
    { spell = 131204, map = 371 }, -- Path of the Jade Serpent
    { spell = 131205, map = 376 }, -- Path of the Stout Brew
    { spell = 131206, map = 379 }, -- Path of the Shado-Pan
    { spell = 131222, map = 390 }, -- Path of the Mogu King
    { spell = 131225, map = 390 }, -- Path of the Setting Sun
    { spell = 131228, map = 388 }, -- Path of the Black Ox
    { spell = 131229, map = 18 },  -- Path of the Scarlet Mitre
    { spell = 131231, map = 18 },  -- Path of the Scarlet Blade
    { spell = 131232, map = 22 },  -- Path of the Necromancer
    -- Warlords of Draenor
    { spell = 159895, map = 525 }, -- Path of the Bloodmaul
    { spell = 159896, map = 543 }, -- Path of the Iron Prow
    { spell = 159897, map = 535 }, -- Path of the Vigilant
    { spell = 159898, map = 542 }, -- Path of the Skies
    { spell = 159899, map = 539 }, -- Path of the Crescent Moon
    { spell = 159900, map = 543 }, -- Path of the Dark Rail
    { spell = 159901, map = 543 }, -- Path of the Verdant
    { spell = 159902, map = 36 },  -- Path of the Burning Mountain
    -- Legion
    { spell = 393764, map = 634 }, -- Path of Proven Worth (Halls of Valor)
    { spell = 393766, map = 680 }, -- Path of the Grand Magistrix (Court of Stars)
    { spell = 410078, map = 650 }, -- Path of the Earth-Warder (Neltharion's Lair)
    { spell = 424153, map = 641 }, -- Path of Ancient Horrors (Black Rook Hold)
    { spell = 424163, map = 641 }, -- Path of the Nightmare Lord (Darkheart Thicket)
    { spell = 373262, map = 42 },  -- Path of the Fallen Guardian (Karazhan)
    -- Battle for Azeroth
    { spell = 410071, map = 895 }, -- Path of the Freebooter (Freehold)
    { spell = 410074, map = 863 }, -- Path of Festering Rot (The Underrot)
    { spell = 424167, map = 896 }, -- Path of Heart's Bane (Waycrest Manor)
    { spell = 424187, map = 862 }, -- Path of the Golden Tomb (Atal'Dazar)
    { spell = 445418, map = 895 }, -- Path of the Besieged Harbor (Siege of Boralus)
    { spell = 464256, map = 895 }, -- Path of the Besieged Harbor (Siege of Boralus)
    { spell = 373274, map = 1462 },-- Path of the Scrappy Prince (Operation: Mechagon)
    { spell = 467553, map = 862 }, -- Path of the Azerite Refinery (The MOTHERLODE!!, Alliance)
    { spell = 467555, map = 862 }, -- Path of the Azerite Refinery (The MOTHERLODE!!, Horde)
    { spell = 1286828, map = 864 },-- Path of the Sacred Temple (Temple of Sethraliss)
    { spell = 1286831, map = 862 },-- Path of the Slumbering Conqueror (Kings' Rest)
    -- Cataclysm
    { spell = 410080, map = 249 }, -- Path of Wind's Domain (Vortex Pinnacle)
    { spell = 424142, map = 204 }, -- Path of the Tidehunter (Throne of the Tides)
    { spell = 445424, map = 241 }, -- Path of the Twilight Fortress (Grim Batol)
    -- Shadowlands
    { spell = 354462, map = 1533 },-- Path of the Courageous (The Necrotic Wake)
    { spell = 354466, map = 1533 },-- Path of the Ascendant (Spires of Ascension)
    { spell = 354463, map = 1536 },-- Path of the Plagued (Plaguefall)
    { spell = 354467, map = 1536 },-- Path of the Undefeated (Theater of Pain)
    { spell = 354464, map = 1565 },-- Path of the Misty Forest (Mists of Tirna Scithe)
    { spell = 354468, map = 1565 },-- Path of the Scheming Loa (De Other Side)
    { spell = 354465, map = 1525 },-- Path of the Sinful Soul (Halls of Atonement)
    { spell = 354469, map = 1525 },-- Path of the Stone Warden (Sanguine Depths)
    { spell = 367416 },            -- Path of the Streetwise Merchant (Tazavesh)
    { spell = 373190, map = 1525 },-- Path of the Sire (Castle Nathria)
    { spell = 373191, map = 1543 },-- Path of the Tormented Soul (Sanctum of Domination)
    { spell = 373192, map = 1970 },-- Path of the First Ones (Sepulcher of the First Ones)
    -- Dragonflight
    { spell = 393222, map = 15 },  -- Path of the Watcher's Legacy (Uldaman)
    { spell = 393256, map = 2022 },-- Path of the Clutch Defender (Ruby Life Pools)
    { spell = 393276, map = 2022 },-- Path of the Obsidian Hoard (Neltharus)
    { spell = 393262, map = 2023 },-- Path of the Windswept Plains (The Nokhud Offensive)
    { spell = 393267, map = 2024 },-- Path of the Rotting Woods (Brackenhide Hollow)
    { spell = 393279, map = 2024 },-- Path of Arcane Secrets (The Azure Vault)
    { spell = 393273, map = 2025 },-- Path of the Draconic Diploma (Algeth'ar Academy)
    { spell = 393283, map = 2025 },-- Path of the Titanic Reservoir (Halls of Infusion)
    { spell = 424197, map = 2025 },-- Path of Twisted Time (Dawn of the Infinite)
    { spell = 432254, map = 2025 },-- Path of the Primal Prison (Vault of the Incarnates)
    { spell = 432257, map = 2133 },-- Path of the Bitter Legacy (Aberrus)
    { spell = 432258, map = 2200 },-- Path of the Scorching Dream (Amirdrassil)
    -- The War Within
    { spell = 445440, map = 2248 },-- Path of the Flaming Brewery (Cinderbrew Meadery)
    { spell = 445443, map = 2248 },-- Path of the Fallen Stormriders (The Rookery)
    { spell = 445269, map = 2214 },-- Path of the Corrupted Foundry (The Stonevault)
    { spell = 445441, map = 2214 },-- Path of the Warding Candles (Darkflame Cleft)
    { spell = 467546 },            -- Path of the Waterworks
    { spell = 445414, map = 2215 },-- Path of the Arathi Flagship (The Dawnbreaker)
    { spell = 445444, map = 2215 },-- Path of the Light's Reverence (Priory of the Sacred Flame)
    { spell = 445416, map = 2255 },-- Path of Nerubian Ascension (City of Threads)
    { spell = 445417, map = 2255 },-- Path of the Ruined City (Ara-Kara)
    { spell = 1216786, map = 2214 },-- Path of the Circuit Breaker (Operation: Floodgate)
    { spell = 1226482, map = 2346 },-- Path of the Full House (Liberation of Undermine)
    { spell = 1237215, map = 2371 },-- Path of the Eco-Dome (Eco-Dome Al'dani)
    { spell = 1239155, map = 2371 },-- Path of the All-Devouring (Manaforge Omega)
    -- Midnight (destinations learned in game when unsure)
    { spell = 1254400, map = 2395 },-- Path of the Windrunners (Windrunner Spire)
    { spell = 1254559, map = 2437 },-- Path of Cavernous Depths (Maisara Caverns)
    { spell = 1254563, map = 2405 },-- Path of the Fractured Core (Nexus-Point Xenas)
    { spell = 1254572 },           -- Path of Devoted Magistry (Magisters' Terrace, Isle of Quel'Danas)
    { spell = 1254551, map = 882 },-- Path of Dark Dereliction (Seat of the Triumvirate)
    { spell = 1254555, map = 118 },-- Path of Unyielding Blight (Pit of Saron)
    { spell = 1254557, map = 542 },-- Path of the Crowning Pinnacle (Skyreach)
    { spell = 1286801 },           -- Path of the Blooming Verdure (Blinding Vale)
    { spell = 1286804, map = 2405 },-- Path of the Brutal Combatant (Voidscar Arena)
    { spell = 1286807, map = 2437 },-- Path of the Worthy Aspirant (Den of Nalorak)
    { spell = 1286809, map = 2393 },-- Path of the Devious Smuggler (Murder Row)
    { spell = 1286812 },           -- Path of Venomous Evolution (Altar of Fangs)
}

-- Continents in expansion order (unknown continents go last, alphabetically)
ns.CONTINENT_ORDER = {
    12,   -- Kalimdor
    13,   -- Eastern Kingdoms
    101,  -- Outland
    113,  -- Northrend
    948,  -- The Maelstrom
    424,  -- Pandaria
    572,  -- Draenor
    619,  -- Broken Isles
    905,  -- Argus
    875,  -- Zandalar
    876,  -- Kul Tiras
    1550, -- Shadowlands
    1978, -- Dragon Isles
    2274, -- Khaz Algar
    2537, -- Quel'Thalas
}

-- Toys/items whose description mentions teleporting but don't take you
-- anywhere useful (skipped by the in-game auto-detection)
ns.NOT_TELEPORT = {
    [130199] = true, -- Legion Pocket Portal (opens a portal for others)
}
