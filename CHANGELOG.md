# Changelog

All notable changes to Classic Fishing Companion will be documented in this file.

## [1.2.15] - 2026-12-01

### Added
- **Forever: Camper's Lure (+60), "Secret" Bait (+25) and the Wide-Brimmed Fishing Hat (+25)** on the Lure tab, the HUD's Apply Lure button and Easy Cast. Camper's Lure puts enchant 8773 on the pole, which CFC didn't know, so the HUD showed `Lure: None` and no skill badge while it was on. IDs come from Forever's game data (build 1.60.1.71139)
- **Forever:** the hat is used from your head slot, so it has to be worn. Easy Cast skips it while its 10 minute cooldown is running instead of trying to put it on every cast

### Changed
- **Forever:** lures that share an enchant (263: Shiny Bauble, "Secret" Bait, the hat; 264: Nightcrawlers, Fish Lens; 265: Bright Baubles, Flesh Eating Worm) are named after your selected lure, the same way TBC already told the Sharpened Fish Hook from the Fish Attractor. Before, the Fish Lens always counted as Nightcrawlers and the Flesh Eating Worm as Bright Baubles in Lures Used
- **Forever:** lure macros use `/use item:<id>` instead of the item name, so `"Secret" Bait`'s quotes don't break the macro
- **Forever:** a lure put back on with 250+ seconds more time counts as a new use (was 500, which missed every Camper's Lure reapply since it only lasts 5 minutes)
- **Forever:** one lure list (`CFC.LURES` in `Forever/Core.lua`) feeds the Lure tab, HUD and Easy Cast, replacing six copies
- **Fish/Hour warm-up:** the HUD shows the rate once the session has 5 fish or 10 minutes, whichever comes first (was a flat 5 minutes). On a fast pool the number shows up sooner, and at a slow 30/hour pace it waits for more than 2 or 3 fish. Classic, TBC and Forever

### Fixed
- **Fish/Hour after a loading screen:** every loading screen (dungeon, boat, zeppelin, tram) reset the session start time but kept the session's catches, so Fish/Hour jumped way up and its `--` warm-up started over. The session now only starts at login and `/reload`. This also stops loading screens from cutting time out of Total Fishing Time. Classic, TBC and Forever

### Removed
- **Forever: Time Left bar** under the Lure line. The time is now on the Lure line itself (`Lure: Camper's Lure  4:32`), the same way the Food line shows it: green, yellow under 2 minutes, red in the last minute. The HUD is one line shorter with a lure on. `Textures/roundbar.tga` was only used by the bar and is gone too

## [1.2.14] - 2026-11-25

### Fixed
- **HUD width:** the HUD was never narrower than 200, so with a short Skill line there was empty space on the right. It now sizes to its widest visible line, the title, the lure bar and the enabled buttons (120 to 260). The Lure line and goals wrap at that width instead of a fixed 180. The Skill line's width is measured with inline icons stripped and each icon's size added, since `GetStringWidth` overcounts `|T` icons. Classic, TBC and Forever
- **HUD height:** fixed base heights left about 16 extra at the bottom, and about 18 above the buttons. Now 100/127 on Forever and 98/125 on Classic and TBC (no buttons/buttons)
- **HUD buttons:** with only Swap turned on, it stayed anchored right of the hidden Apply Lure button and hung off the side of the narrower HUD. It now takes Apply Lure's spot. Classic, TBC and Forever
- **Forever: Time Left bar** starts at the same left edge as the Lure line, sits 2 lower, is raised 1 against its text so the time looks centered, and has rounded corners (`Textures/roundbar.tga` mask, with a rounded dark edge in place of the square border)
- **Fish/Hour** on the HUD shows `--` for the first 5 minutes of a session; one early catch used to read as 100+ an hour. Classic, TBC and Forever

## [1.2.13] - 2026-11-23

### Added
- **Forever: Fishing Guide.** The Zones tab has two views, My Catches (the old Zones list) and Fishing Guide. The guide covers 52 zones, 11 fishing pools and the special catches (Nat Pagle's quest fish, the Stranglethorn Fishing Extravaganza, night/day and summer/winter fish). Each zone shows the skill needed to fish there and the skill where nothing gets away, and lists its fish by water (lakes and rivers, coast, named sub-zones) with approximate catch chance, any time or season condition, and how many you've caught. Zone names are colored against your current skill including pole and lure bonuses
- **Forever:** search box for the guide. It matches fish, zone, sub-zone, pool and continent names and expands every match. Clicking a fish searches for it, and hovering shows the item tooltip even for fish you've never caught
- Guide data is in `Forever/FishingGuide.lua`. Zone loot comes from the Classic 1.12 database, which Forever kept. Item IDs were checked against Wowhead Classic. Whimsyfin (new in Forever, Redridge) has no confirmed item ID yet, so it shows a question-mark icon

### Changed
- **Forever:** the Community callout at the top of What's New is one line instead of two

## [1.2.12] - 2026-11-18

### Added
- **Forever:** the load message in chat has a clickable [Join the CFC Community] link that opens the invite in Guild & Communities (J). Hidden in Quiet Mode, like the rest of the load message

### Fixed
- Rumsey Rum Dark, Light and Black Label no longer show up as fish. The game lists them as Food & Drink, which the fish check counts as fish, so `rumsey` is now a Miscellaneous keyword. Applies to the Catch List, Zones tab and dropdowns on Classic, TBC and Forever

## [1.2.11] - 2026-11-14

### Added
- **Forever: fishing food on the HUD.** Forever's fishing foods (Loch Frenzy Delight +3 up to Filet of Redgill and Spinefin Halibut +18) add their bonus through the Well Fed buff (spell 1249521). The bonus is only in the buff's tooltip, so the HUD reads the tooltip. The bonus gets its own skill badge with the food icon; before, it was added into the gear bonus and shown with the helmet icon
- **Forever:** a Food line under the lure shows the bonus and time left, turning yellow under 2 minutes and red under 1
- **Forever:** on-screen warning when fishing food wears off while you're in fishing gear, once per meal. Cancelling the buff early doesn't warn. Toggle: Settings > Announcements > Warn When Fishing Food Wears Off (on by default)
- **Forever: CFC Community.** About has a Community section, and What's New opens with a Community callout. Their Join Community button posts a clickable invite link in chat that opens the community in Guild & Communities (J), and opens a box with the `https://blizzard.com/invite/zejV2yLfvvG` link selected for copying into the Battle.net app. Addons can't join a community for the player (`C_Club.RedeemTicket` is restricted), so the player clicks Join

### Removed
- **Forever:** Captain Rumsey's Lager support (auto-drink, its Easy Cast button and Cast & Loot key step). The item doesn't exist in WoW: Forever. Mr. Pinchy is also gone from Forever's rare fish list

### Changed
- README no longer calls Forever support a beta; WoW: Forever is live

## [1.2.10] - 2026-11-11

### Fixed
- **Forever:** milestone and max skill announcements set to Say caused an `ADDON_ACTION_BLOCKED` error, and ones set to Emote were silently dropped. The client only lets addons post to Say from a key press or click, and announcements fire when you loot; tested in game, Emote from a loot event never posts. Say and Emote are no longer offered on Forever, and anyone who had either is moved to Guild. Guild and Party are unchanged

## [1.2.9] - 2026-11-10

### Added
- **Forever:** Cast & Loot key for Easy Cast. In Settings → Easy Cast, choose "Cast with: Cast & Loot Key" instead of Double Right-Click and pick a key (keyboard key, middle/side mouse button, or modifier + right-click). Only the chosen trigger is active; existing users stay on Double Right-Click. With the line in it casts (drinking Rumsey's or applying your lure first when needed). While the line is out it becomes Interact With Mouseover, so the same key loots the bobber under your cursor. In combat, without a fishing pole, or with Easy Cast off, the key goes back to its normal binding

### Changed
- **Forever:** the Easy Cast checkbox is now "Enable Easy Cast", with a "Cast with:" choice of Double Right-Click or Cast & Loot Key underneath
- **Forever:** Auto-Swap Combat Weapons moved out of Easy Cast into its own Combat section in Settings

## [1.2.8] - 2026-11-07

### Fixed
- Fish whose names contain a junk word inside a longer word (Rain**bow**, Albac**ore**, Darksh**ore**) no longer land under Miscellaneous. Junk words like `bow`, `ore` and `ring` now only count at the start of a word. Affected: Raw Rainbow Fin Albacore, Bloated Albacore, Darkshore Grouper
- Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer are recognized as fish by name, so they no longer depend on the item type the client reports

### Changed
- **Forever:** skill and milestone chat announcements use the character's full name with surname (e.g. Relyk Rageroot) instead of the first name only

## [1.2.7] - 2026-11-05

### Changed
- The login message now credits Relyk Rageroot RP-PVP NA

## [1.2.6] - 2026-10-18

### Added
- **Enhance Bobber Splash** setting, in a new Audio section of Settings (off by default). While you fish, it turns the game's sound on even if muted, sets master and effects volume to the Splash Volume setting, and turns off music, ambience, dialog, pet, emote and error-speech sounds, so the bobber splash is easy to hear. Your sound settings come back 10 seconds after you stop fishing; recasting within that time keeps the boost on, so music doesn't restart between casts. Your settings are saved before the change, so a crash or logout mid-cast still gets them back on the next login. Spells, mobs and footsteps share the splash's sound channel and still play
- **Splash Volume** slider (10% to 100%) for the master and effects volume used by Enhance Bobber Splash. Moving it while fishing applies right away

### Fixed
- The HUD Scale slider's colored fill now ends at the slider knob instead of short of it

## [1.2.5] - 2026-10-02

This release only corrects a note for the WoW: Forever version. Classic Era and TBC are unchanged apart from the version number.

### Changed
- **Forever:** the 1.2.4 What's New warned that the Forever beta doesn't load addon saved data after a restart. Blizzard has fixed that, so catches and settings carry over. The warning is gone from What's New and the README

## [1.2.4] - 2026-10-02

This release only changes the WoW: Forever version. Classic Era and TBC are unchanged apart from the version number.

### Changed
- **Forever:** the HUD lure timer uses the game's own cast bar art, the same green bar as the Fishing cast. It turns yellow under 2 minutes and red in the last minute. Time Left is shown in white over the bar
- **Forever:** the Statistics tab's hourly, daily and weekly bars use the same cast bar art (yellow, green and blue)
- **Forever:** the "No Fishing Lure!" warning shows just above the HUD, like the Release notice, instead of as a raid warning. It goes away as soon as you apply a lure. With the HUD hidden you still get the raid warning

## [1.2.3] - 2026-09-29

Most of this release is for the WoW: Forever version. Classic Era and TBC get the Easy Cast fix below and a colored name in the AddOns list.

### Changed
- **Forever:** the main window's tabs are icons down its right edge instead of two rows of buttons, and each shows its name when you hover it. Tab contents get the freed-up height
- **Forever:** the window title is larger, with the WoW: Forever logo after it
- The AddOns list shows the addon name in color. The Forever entry is now "Classic Fishing Companion - Forever", and its description no longer mentions the beta
- **Forever:** gear sets now use the game's Equipment Manager instead of the addon's own saved sets. Your fishing set is the equipment set named "Fishing". Make it with the Gear Sets tab's Save Fishing Set button, which saves what you're wearing, or build it yourself in the game's Equipment Manager. Before each swap to fishing, your current gear is saved to a set called "CFC Normal", and swapping back equips it. Equipment sets are stored by the server, so they survive the Forever beta bug that wipes addon settings on restart. Sets saved in the addon before this version aren't carried over; save your fishing set once more
- **Forever:** the Gear Sets tab has a "Swap back to" dropdown listing your equipment sets. Pick your own set and swapping out of fishing equips it (and "CFC Normal" is no longer saved). The default is "CFC Normal (automatic)", which is also used if the picked set is deleted or renamed
- **Forever:** sets the addon saves get icons: a fishing pole for the fishing set (only when it has no icon or the question mark) and gauntlets for "CFC Normal". The Gear Sets tab shows each set's icon
- **Forever:** the Gear Sets tab's Clear All button is gone, since the sets now belong to the Equipment Manager. Edit them from your character window's Equipment Manager tab

### Fixed
- Easy Cast no longer arms when you right-click a mob, NPC, player or corpse. Double right-clicking a mob to attack it could apply your lure or cast Fishing instead. On Forever this also blocked the combat weapon swap
- **Forever:** no more "Interface action failed because of an AddOn" when the combat weapon swap runs. The HUD resized itself to fit the Skill line mid-combat, which the game blocks because the HUD holds the secure Apply Lure button. The HUD now waits for combat to end before resizing, and showing or hiding the HUD in combat prints a message instead of failing
- **Forever:** the HUD no longer leaves an empty gap above its buttons when no lure is active. That space was kept for the Time Left line

## [1.2.2] - 2026-09-29

This release only changes the WoW: Forever version. Classic Era and TBC are unchanged apart from the version number.

### Changed
- **Forever:** Recent Catches on the Overview tab is now a list of rows with each catch's icon, its name in quality color, where you caught it, and how long ago. Hover a row for the item tooltip
- **Forever:** item icons in the Catch List, Zones, Goals and Release tabs get a thin border in the item's quality color (green, blue, purple) so uncommon catches stand out
- **Forever:** Statistics and Goals progress bars use a glossy status-bar fill with a gold border. Goals in progress fill gold and turn green when complete
- **Forever:** the HUD shows a lure countdown bar behind the Time Left line. It drains as the lure runs down and turns red in the last minute (hidden in text-only mode)
- **Forever:** dropdowns on the Goals, Release and Settings tabs use the modern game dropdown. Long fish lists scroll
- **Forever:** scrollable lists use the modern thin scrollbar instead of the old grey arrow buttons
- **Forever:** the HUD Skill line shows fishing bonus from gear other than your pole and lure (a hat, boots or glove enchant) as its own "+N" badge

### Fixed
- **Forever:** the Catch List and Zones tab now use the same fish rules as the Goals and Release dropdowns, and recognize raw fish by their item category (Trade Goods > Cooking). A Forever fish whose name doesn't contain a known fish word no longer lands under Miscellaneous or goes missing from the Zones tab. This only changes where items are listed; no catches are changed or removed
- **Forever:** the Zones tab no longer stops with a Lua error ("attempt to call global 'GetItemInfo'") when a catch has no fish word in its name and no saved item type. Forever's client doesn't have the old `GetItemInfo` global
- **Forever:** the Statistics tab no longer scrolls far past its last line. Its scroll area was a fixed height instead of fitting the content

## [1.2.1] - 2026-09-28

### Changed
- The HUD's swap button now shows gauntlets instead of a sword when it will swap you back to your normal gear, since not everyone's normal set is a weapon set
- **Forever:** the HUD and every window now use gold and bronze to match the Forever action bar, replacing the grey borders and red buttons. The selected tab and gear set are highlighted in brighter gold

### Added
- **Forever:** Classic Fishing Companion is listed in the addon compartment next to the minimap. Left-click opens the window, right-click toggles the HUD. If you'd rather not have both, untick Settings > Show Minimap Icon; the compartment entry stays
- **Forever:** an Esc > Options > AddOns page with buttons to open the main window or its Settings tab

### Fixed
- **Forever:** the HUD's Apply Lure button now applies your lure. Modern clients only run a button's action on mouse-down by default, and the button was only listening for mouse-up

## [1.2.0] - 2026-09-22

### Added
- **World of Warcraft: Forever support (beta testing).** This build is for testing on the Forever beta; expect rough edges, and fixes will follow as the beta changes. Forever runs on the modern game API, so it gets its own copy of the addon (`Forever/`, loaded by `ClassicFishingCompanion_Camelot.toc`). Classic Era and TBC files are unchanged by the port
- The HUD **Setup** button now opens the Gear Sets tab when no fishing set is saved, instead of printing a chat tip
- Your normal gear is remembered automatically on first setup. If you put your fishing gear on before saving the fishing set, the addon rebuilds your normal set from what you were wearing earlier in the session, so the first swap back works

### Fixed
- Easy Cast no longer activates without a fishing pole equipped. Double right-clicking in a combat gear set tried to cast Fishing and the game answered "Must have a Fishing Pole equipped"
- The HUD gear button no longer gets out of sync after logging out mid-swap. On login the addon checks your main hand and sets fishing or normal mode to match
- Saving your fishing set while wearing it now updates the HUD immediately. Previously it kept offering "Swap to fishing", and clicking it saved your fishing gear as your normal set
- Fishing pole detection for gear swaps now uses the item's type instead of its name text, so it works before item details have loaded

### Known Issues
- **Forever beta:** the client writes addon SavedVariables on exit but doesn't load them back, so catches and settings reset after a restart. This is a Blizzard client bug ([forum report](https://eu.forums.blizzard.com/en/wow/t/wow-forever-game-not-save-any-addons-settings/629470)); the addon will keep your data normally once it's fixed

## [1.1.13] - 2026-08-18

### Fixed
- Fishing totals no longer count loot from other sources. Any item looted while a fishing pole was equipped — mob loot, gathering nodes, or containers opened from your bags (Inscribed Scrollcase, Curious Crate) — was recorded as a catch. Loot is now identified with the client's own `IsFishingLoot()` check instead of being inferred from your equipped gear and recent cast timing ([#19](https://github.com/DigitalPenguin1/ClassicFishingCompanion/issues/19))
- Fishing pole cast counts are no longer inflated by the same non-fishing loot
- Catches are now tracked correctly with fast auto-loot addons, which can skip the `LOOT_OPENED` event entirely

### Changed
- Updated interface version for the latest game client
  - Classic Era: 1.15.9

### Added
- Right-click any item in the Catch List to purge it from your database, without typing the name
- **Recalculate Totals** button in Settings recounts your total and per-item catch counts from your catch history. Repairs totals left inflated by this bug. Also available as `/cfc recalc` — your catches are not deleted

### Note
- This release stops incorrect catches from accumulating, but does not remove ones already recorded. Right-click any wrong entry in the Catch List to purge it, then use Recalculate Totals. Fishing pole cast counts cannot be repaired automatically, as nothing recorded which casts were miscounted

## [1.1.12] - 2026-07-15

### Fixed
- **TBC** - Sharpened Fish Hook now displays by name on the HUD instead of always showing as "Aquadynamic Fish Attractor". Both lures apply the same weapon enchant (ID 266) and produce an identical pole tooltip, so nothing on the equipped pole can distinguish them — the HUD now names the active +100 lure from your selected lure in the addon
- HUD no longer overflows its frame: it grows taller when a long lure name (e.g. "Aquadynamic Fish Attractor") wraps to a second line, keeping the lure timer inside the border
- HUD now grows wider when the Captain Rumsey's Lager +10 bonus is active, so the skill line's bonuses no longer run off the right edge

## [1.1.11] - 2026-07-08

### Changed
- Updated interface versions for the latest game clients
  - Classic Era: 1.15.8
  - TBC Classic: 2.5.6

### Fixed
- **TBC** - Sharpened Fish Hook now shows correctly on the HUD as an active lure (was reported as "None", omitting its +100 from the skill readout)
- **TBC** - Corrected the "Announce Max Skill" setting label to 375 (was showing the Classic Era cap of 300)
- **TBC** - Fixed the per-character "Start Fresh?" prompt showing a literal "%d" instead of your account catch count

## [1.1.10] - 2026-03-26

### Changed
- **Auto-Save Current Gear** - Your equipped gear is now automatically saved before each fishing swap
  - No more manually saving a "combat" gear set — just save your fishing gear and go
  - Supports multiple specs (healer, DPS, tank) without re-saving between spec changes
  - Gear Sets tab renamed "Combat" to "Current" — shows auto-saved gear as read-only
  - `/cfc savecombat` removed (shows migration notice if used)
  - Existing combat gear set data automatically migrates to the new format

### Fixed
- Misc bug fixes
- Added missing Sharpened Fish Hook lure to TBC Lure tab
- Lure tab now scrollable to accommodate all lures
- Restored Captain Rumsey's Lager auto-drink checkbox and HUD icon toggle on TBC Lure tab
- Fixed Rumsey icon flickering in Text Only HUD mode

## [1.1.7] - 2026-03-16

### Added
- Text Only HUD mode — floating text with no background or border, hover to reveal controls
- Quiet Mode — suppress all chat messages except errors and warnings (under Announcements in Settings)

## [1.1.6] - 2026-03-03

### Added
- Captain Rumsey's Lager auto-drink support (TBC) — Easy Cast automatically drinks before casting when the buff isn't active
- Rumsey toggle icon on HUD (top-right) — click to enable/disable, tooltip shows bag count
- Rumsey +10 fishing bonus displays on the Skill line when the buff is active
- Auto-drink checkbox on the Lure tab for Captain Rumsey's Lager
- Show/hide Rumsey icon option in HUD Settings

## [1.1.5] - 2026-02-25

### Milestone
- 10,000 downloads! Thank you to the Classic fishing community for your support!

## [1.1.4] - 2026-02-21

### Improved
- Tooltip flicker eliminated — shift-comparing items in bags no longer causes the equipped item tooltip to flash every second while HUD is visible
- Lure statistics now show proper lure names (e.g. "Bright Baubles") instead of generic "Fishing Lure +75" — existing stats are automatically merged on update
- Minimap icon background now matches the addon logo
- Catch & Release notifications now appear as a brief HUD indicator instead of chat messages
- Welcome message displays after a short delay on login/reload
- Easy Cast now allows recasting while your line is already out — useful for repositioning your lure in fish pools

## [1.1.3] - 2026-02-20

### Improved
- Gear Sets tab redesigned with toggle view — switch between combat and fishing sets with full-width item display instead of cramped side-by-side columns
- Gear swap no longer corrupts saved sets — removed auto-save that was overwriting gear data with partially-swapped equipment
- Fishing pole validation — swapping to fishing gear is blocked if your fishing pole is missing from bags and equipment, preventing incomplete swaps
- HUD no longer toggles when gear swap fails — if auto-swap on HUD is enabled and the swap is blocked, the HUD stays in its current state
- Easy Cast camera handling — binding is no longer set during active fishing channel, preventing brief camera lock when clicking swap button during combat
- Easy Cast pre-combat detection — binding clears before combat lockdown using UnitAffectingCombat check
- Quick recast after missed fish — double right-click now works immediately after a missed catch instead of requiring an extra click

## [1.1.2] - 2026-02-18

### Fixed
- Fixed tooltip flashing when swapping to fishing gear — lure detection now uses enchant ID lookup instead of tooltip scanning, eliminating the once-per-second tooltip refresh that caused flickering
- Added console warning when Easy Cast cannot apply a lure because you're out of stock — shown at most once every 10 minutes to avoid spam

## [1.1.1] - 2026-02-17

### Fixed
- Fixed Sharpened Fish Hook ID and Easy Cast support — lure now applies correctly via Easy Cast
- Fixed HUD showing wrong lure name for same-bonus lures (e.g. Sharpened Fish Hook showing as Aquadynamic Fish Attractor)

## [1.1.0] - 2026-02-17

### Fixed
- Fixed Sharpened Fish Hook ID (was 3486, corrected to 34861) — lure now properly applies with Easy Cast and detected on fishing pole
- Fixed HUD showing wrong lure name for same-bonus lures (e.g. Sharpened Fish Hook showing as Aquadynamic Fish Attractor) — HUD now uses selected lure as source of truth when bonus matches
- Fixed Easy Cast not recognizing Sharpened Fish Hook — added to lure name table so macro builds correctly

## [1.0.18] - 2026-02-16

### Added
- **Goals Tab** - Set session-based catch goals for specific fish
  - Pick a fish from the dropdown, set a target count, and track progress with visual progress bars
  - Active goals display on the HUD with color-coded progress (yellow at 75%, green on completion)
  - Goals reset each session (login/reload) so you can set fresh targets every time you fish
  - Up to 3 goals shown on HUD simultaneously
- **Catch & Release Tab** - Mark fish for deletion via keybind
  - Select fish to add to your release list
  - When you catch a fish on the list, press your Release Fish keybind to delete it from bags
  - Catches still count in your statistics
  - Keybind setup: ESC > Settings > Key Bindings > Classic Fishing Companion > Release Fish
- **Release Fish keybind** in Key Bindings menu
- **Two-row tab layout** to accommodate new Goals and Release tabs

### Improved
- Fish dropdowns in Goals and Release tabs sorted alphabetically
- Smarter fish detection — non-fish items (Discarded Nutriment, Glowcap) filtered from catch lists and dropdowns
- HUD dynamically scales height based on active goal count
- Loot detection now requires a recent Fishing cast — looting ground objects with a pole equipped no longer creates false catches

### Fixed
- Fixed HUD backdrop rendering on top of text and buttons (frame level ordering)
- Fixed non-fish items appearing in the Fish section of the catch list

## [1.0.17] - 2026-02-10

### Improved
- Reduced debug output noise for cleaner logging, Updated minimap icon to match curseforge page logo. 

## [1.0.16] - 2026-02-09

### Added
- **Keybinding Support** - Bind keys to Toggle Fishing HUD and Toggle Fishing UI
  - Custom "Classic Fishing Companion" section in WoW Key Bindings menu
  - Toggle HUD keybind includes auto-swap gear if enabled
- **`/cfc hud` command** - Toggle the Stats HUD from chat (includes gear swap if enabled)
- **TBC Fish Detection** - Added keywords for TBC fish: crawdad, darter, feltail, crocolisk
- **Nat Pagle Quest Fish Detection** - Added keywords: ahi, striker, sailfin
- **Addon Icon** - Fishing icon now shows in TBC addon list

### Fixed
- Fixed Barbed Gill Trout showing as misc instead of fish ("bar" in miscKeywords matched "Barbed")
- Fixed What's New dialog crash from unescaped %% in SetFormattedText

## [1.0.15] - 2026-02-05
- Bug Fixes for TBC.

## [1.0.14] - 2026-02-03

### Added
- **Zones Tab** - Redesigned History tab into a zone-based collapsible view
  - Click any zone to expand and see all fish caught there with icons and counts
  - Zone headers show total fish, unique species, and % of total catches
  - Fish entries show catch count and % of zone catches
  - Zone tooltip: first/last visit dates, top fish, and best fishing hour
  - Fish tooltip: total caught, caught in zone, first/last date, best hour, top 5 locations
  - Only fish are shown (chests, lockboxes, gear, etc. are filtered out)
- **Best Hour statistics** on all fish tooltips across Zones and Catch List tabs
  - Shows the hour of day when you've caught the most of each fish
  - Helps identify AM vs PM fish spawns

## [1.0.13] - 2026-01-27

### Added
- **Auto-Swap Combat Weapons** - Automatically swap to combat weapons when attacked while fishing!
  - If not casting when combat starts, weapons swap instantly
  - If actively fishing, a "COMBAT! Click to Swap" button appears
  - When combat ends, automatically swaps back to your fishing pole
  - Enable in Settings under the Easy Cast section
  - Requires gear sets to be saved (current gear auto-saves as of v1.1.8)

## [1.0.12] - 2026-01-21

### Fixed
- Fixed gear swapper not equipping both weapons when dual-wielding identical one-handed weapons
  - Main hand is now always processed before off-hand
  - Tracks used bag slots to prevent picking the same item twice

## [1.0.11] - 2026-01-19

### Added
- **Easy Cast - Double-click fishing with automatic lure application**
  - Double right-click to cast with fishing pole equipped
  - Automatically applies selected lure when needed (no buff or buff expired)
  - No more macros needed - Easy Cast handles everything
  - Works safely with combat (clears binding state when entering/leaving combat)
  - Blocked when loot windows or confirmation dialogs are open
- **Rare fish sound notification**
  - Plays a sound when catching rare fish (Brownell's Blue Striped Racer, Dezian Queenfish, Keefer's Angelfish, Mr. Pinchy, Feralas Ahi, Misty Reed Mahi Mahi, Sar'theris Striker, Savage Coast Blue Sailfin)
  - Test with `/cfc testsound` command
- **Easy Cast status indicator on Lure tab**
  - Shows "Enabled" (green) or "Disabled" (red) with helpful hints
- **Settings tab reorganized into sections**
  - General, Announcements, HUD Settings, Easy Cast, Advanced, Data Management
  - Easier navigation with section headers and separator lines

### Fixed
- Fixed mob loot being tracked as fish catches during combat
  - Combat now resets the fishing cast timer to prevent false tracking
- Fixed Easy Cast interfering with combat actions
  - Binding state is cleared when entering combat and after leaving combat
- Loot windows now properly block Easy Cast recasting
  - Prevents accidental casts when BoP confirmation dialogs are open
- Purge button now works with lure usage statistics (case-insensitive matching)

## [1.0.10] - 2026-01-15

### Added
- **Auto-Swap Gear on HUD Toggle**
  - New option in Settings to automatically swap gear when toggling the HUD via minimap right-click
  - Right-click minimap to show HUD → automatically equips fishing gear
  - Right-click minimap to hide HUD → automatically equips combat gear
  - Shows warning if gear sets are not configured

## [1.0.9] - 2026-01-08

### Added
- **Full TBC (The Burning Crusade) support**
  - Separate TBC-specific UI and HUD files loaded via ClassicFishingCompanion_TBC.toc
  - Macro-based lure application system for TBC (workaround for Blizzard's API restrictions)
  - "Update CFC_ApplyLure Macro" button in Lure Manager creates/updates a macro for lure application
  - Dynamic lure icon on HUD button that changes based on selected lure
  - Max fishing skill announcement updated to 375 for TBC
  - All v1.0.8 features (Catch List, tooltips, per-character stats, gear swap) work in both Classic Era and TBC

### Fixed
- Fixed lure detection not working in TBC
  - Updated tooltip pattern matching to support TBC's format: "Fishing Lure (+25 Fishing Skill) (10 min)"
  - Classic Era format still supported: "Fishing Lure +25"
  - Applied fix to both HUD lure display and missing lure warnings
- Fixed per-character mode "Cancel" button doing nothing in TBC
  - Now properly shows "Start Fresh?" confirmation dialog when clicked
- Fixed missing lure warnings showing even when lure is applied in TBC
- Fixed Statistics tab layout overlapping in TBC
  - "Fishing Poles Used" and other sections were overlapping with the graph bars
  - Created properly positioned text area below the graph containers

### Changed
- Shared Core.lua, Database.lua, and Minimap.lua files work across both Classic Era and TBC
- Version detection added to Core.lua (WOW_PROJECT_ID: 2 = Classic Era, 5 = TBC)
- SavedVariables automatically transfer from Classic Era to TBC when characters move

## [1.0.8] - 2025-12-15

### Added
- **Renamed Fish List to Catch List**
  - Better reflects that it tracks all catches, not just fish
  - Separated fish from miscellaneous catches (lockboxes, gear, potions, etc.)
  - Two sections: "Fish" and "Miscellaneous" on same page
- **Rich tooltips on catches**
  - Hover over any catch to see detailed statistics
  - Shows total caught, locations where caught, first/last catch dates
  - Works in Catch List, Overview recent catches, and History tabs
- **Per-Character Statistics mode**
  - Optional mode to track each character's fishing separately
  - Enable in Settings tab with choice to copy account-wide data or start fresh
  - Account-wide mode remains default for seamless multi-character experience
  - Can switch back to account-wide mode at any time
- **Smart fish categorization**
  - Uses item type, subtype, and keyword matching
  - Properly categorizes edge cases (potions, gems, crafting materials)
  - Miscellaneous section includes: lockboxes, chests, gear, potions, gems, scrolls, recipes

### Fixed
- Improved catch categorization logic to handle non-fish items correctly
- Better handling of items that don't fit typical fish patterns
- Fixed miscellaneous items appearing in fish section

## [1.0.7] - 2025-12-08

### Added
- **Configurable lure warning interval**
  - New dropdown in Settings to choose warning frequency: 30, 60, or 90 seconds
  - Replaces the hardcoded 30-second interval
  - Setting persists across sessions

### Changed
- Renamed "Buff" to "Lure" throughout the addon for clarity
  - Raid warning now says "No Fishing Lure!" instead of "No Fishing Pole Buff!"
  - Settings checkbox now says "Warn When Fishing Without Lure"
  - Statistics tab now shows "Fishing Lures Used" instead of "Fishing Buffs Used"
  - Clear stats dialog updated to reference "Lure usage tracking"

### Fixed
- Fixed "Unknown Lure (ID: XXX)" appearing in lure statistics
  - Non-fishing weapon enchants (sharpening stones, weightstones, etc.) were being incorrectly tracked as lures
  - Addon now only tracks enchants that are confirmed fishing lures (by enchant ID or tooltip text)
  - Unknown enchants are now ignored instead of creating erroneous entries
- Fixed purge function not removing items from lure usage statistics
  - Purge Item now also checks the lure/buff usage table
  - Can now properly remove incorrectly tracked lures like "Unknown Lure (ID: 625)"

## [1.0.6] - 2025-12-05

### Added
- **Refresh Icons** button in Fish List tab
  - Scans your bags for fish and updates their icons in the database
  - Useful for updating icons of fish caught before v1.0.6
  - Shows how many icons were found and updated
  - Icons are saved permanently once refreshed
- **Automatic background icon refresh**
  - Runs silently every 5 minutes to update fish icons from bags
  - Only updates missing or default icons (non-intrusive)
  - Automatically keeps your fish icons up-to-date
- **"What's New" dialog**
  - Shows version highlights when opening UI after update
  - Can be dismissed permanently or acknowledged for future updates
  - Helps users discover new features and fixes
  - Dynamic content system - easy to update for new versions
- **Automatic database migration** v1.0.6
  - Detects when upgrading from older version
  - Notifies users about improved icon caching
  - Reminds users to use Refresh Icons button if they have fish in bags
- **Centralized version management**
  - Single version constant (CFC.VERSION) used throughout addon
  - Easier version updates and maintenance
- **Statistics Tab enhancements**
  - Hourly productivity analysis showing catches by hour of day
  - Weekly breakdown showing last 7 days of fishing activity
  - Monthly breakdown showing last 4 weeks of fishing activity
  - Visual bar graphs for hourly, daily, and weekly statistics
  - Peak fishing period detection (morning, afternoon, evening, night)
- **Fish rarity color coding**
  - Fish names now display in their item quality color (gray/white/green/blue/purple/orange)
  - Applied throughout Overview, Fish List, History, and Statistics tabs
- **Catch milestone notifications**
  - Celebrates fishing milestones: 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000 catches
  - On-screen notification and sound effect when reaching milestones
- **Max fishing skill announcement**
  - Optional announcement when reaching maximum fishing skill (300)
  - Configurable channel: Off, Say, Party, Guild, or Emote
  - Setting available in Settings tab
- **Centralized color codes and constants**
  - CFC.COLORS table for consistent color usage across addon
  - CFC.CONSTANTS table for slots, bags, intervals, lure IDs, enchant IDs, and milestones

### Fixed
- Fixed lure statistics incorrectly incrementing when using `/reload` command
  - Addon now detects existing lures on load/reload and doesn't count them as new applications
  - Only genuine new lure applications are tracked in statistics
  - Prevents inflation of lure usage counts from UI reloads
- Improved Fish List icon loading reliability
  - Now uses item links (more reliable) when caching fish icons at catch time
  - Tries multiple methods to retrieve icons: cached data, item link, item name, bag scanning
  - Better handling of WoW API item data caching delays
  - New fish caught going forward will have more reliable icon caching
- Fixed debug spam in Apply Lure function
  - Wrapped 30+ debug print statements in conditional checks
  - Only user-facing messages now display during normal operation
- Added nil checks to catch history loops
  - Prevents "nil" appearing in output if catch data is incomplete
  - Fallback values for missing itemName, zone, and date fields
- Improved gear swap error messages
  - Added cursor validation after item pickup
  - User-friendly error messages instead of silent failures
- Locale-independent lure detection
  - Now uses weapon enchant IDs instead of tooltip text parsing
  - Works correctly regardless of game language setting
  - Fallback to tooltip parsing if enchant ID not recognized

## [1.0.5] - 2025-11-30

### Added
- Fishing pole and lure bonus display on HUD skill line
  - Shows fishing pole inherent bonus in green with pole icon (e.g., "+25")
  - Shows active lure bonus in yellow with lure icon (e.g., "+75")
  - Dynamic icon fetching displays actual equipped pole and selected lure icons
  - Supports all lure types: +25 (Shiny Bauble), +50 (Nightcrawlers, Aquadynamic Fish Lens), +75 (Bright Baubles, Flesh Eating Worm), +100 (Aquadynamic Fish Attractor)
  - Example display: "Skill: 150/300 +25 [pole icon] +75 [lure icon]"
- Casting protection for gear swapper
  - Prevents gear swaps while casting or channeling any spell
  - Shows warning message when attempting to swap during cast
  - Uses UnitCastingInfo and UnitChannelInfo for comprehensive protection
- Configurable announcement settings
  - New setting to enable/disable buff warning messages (enabled by default)
  - New setting to enable/disable fishing skill increase announcements (enabled by default)
  - Both settings available in Settings tab with clear descriptions
- Data import/export functionality
  - Export all fishing data for backup or transfer between characters
  - Import data from exported files to restore or merge statistics
- Automatic backup system
  - Internal backups created every 24 hours (stored in SavedVariables: `WTF\Account\[ACCOUNT_NAME]\[RandomNumberString]\SavedVariables\ClassicFishingCompanion.lua.bak`)
  - Export reminder shown every 7 days of play time
  - "Enable Automatic Backups" setting to toggle automatic backups (enabled by default)
  - "Restore from Backup" button to restore from most recent automatic backup
  - Backup timestamp displayed in Settings tab
  - Session data preserved when restoring from backup
  - Confirmation dialog when restoring backup

### Changed
- Performance optimizations
  - Moved lure mapping tables to module-level constants to prevent recreation on every HUD update
  - Eliminated duplicate GetCurrentFishingBuff() call (was called twice per update)
  - Consolidated multiple time() calls in fishing state checks to single variable
  - Removed redundant conditional checks

### Fixed
- Fixed Fish List icon loading for Anniversary Classic
  - Updated to use C_Container API (Anniversary Classic uses modernized container system)
  - Searches player bags using C_Container.GetContainerItemInfo to get icon textures
  - Maintains backward compatibility with older Classic versions
  - Falls back to default fish icon for items not in bags
  - Provides better visual consistency for caught fish no longer in inventory
- Fixed Fish List showing wrong icons for fish no longer in bags
  - Icons are now cached when fish are first caught and stored in database
  - Cached icons are used first, eliminating dependency on item cache or bag contents
  - Icons automatically update when found via GetItemInfo or bag scanning
  - Ensures correct icons display even for fish caught long ago or sold/banked
- Fixed tooltip pollution causing item data caching issues
  - Moved tooltip creation to module-level for reuse in GetFishingPoleBonus() and GetCurrentFishingBuff()
  - Prevents excessive tooltip creation impacting item icon loading
- Improved code efficiency by removing unnecessary operations
- Optimized HUD update cycle for better performance

## [1.0.3] - 2024-11-23

### Added
- Gear Sets system for quick equipment swapping
  - Save fishing and combat gear sets with one click
  - Swap between gear sets instantly with HUD button or slash commands
  - New "Gear Sets" tab in main UI for managing saved equipment
  - Visual display of all saved items in each gear set
  - Quick swap button on Stats HUD showing current mode (🎣 Fishing / ⚔️ Combat)
  - Slash commands: `/cfc savefishing`, `/cfc savecombat`, `/cfc swap`
  - Combat lockdown protection prevents gear swaps during combat
  - Automatic detection of gear configuration status
- Lure Manager system for quick lure application
  - New "Lure" tab in main UI for selecting preferred fishing lures
  - "Apply Lure" button on HUD to instantly apply selected lure to fishing pole
  - Support for all common fishing lures (Shiny Bauble, Nightcrawlers, Bright Baubles, Flesh Eating Worm, Aquadynamic Fish Attractor, Aquadynamic Fish Lens)
  - Corrected lure icons to match actual Classic WoW items
  - Inventory check warns when attempting to apply lure not in bags
  - Warning message when attempting to apply lure while in combat gear

### Changed
- HUD now displays "Lure:" instead of "Buff:" for better clarity
- Simplified HUD gear swap button text to prevent overlap ("Swap to" + icon)
- Renamed "Lure Manager" tab to "Lure" for cleaner interface

### Fixed
- Fixed lure tracking false positives when buying lures from vendors
  - Increased detection threshold from 5 to 500 seconds to prevent false counts
  - Only genuine lure applications are now tracked
- Fixed lure statistics tracking incorrect data
  - Now reads actual lure from fishing pole tooltip instead of trusting UI selection
  - Prevents false statistics when clicking Apply Lure for items not in inventory
- Fixed lure statistics showing duplicate entries with different time formats
  - Improved regex pattern to strip both minute and second formats from lure names
  - Ensures consistent lure names in statistics regardless of time remaining
- Fixed raid warnings triggering when not in fishing gear mode
  - Warnings now only appear when in fishing gear mode, not combat gear
  - Added gear mode check to prevent false warnings after swapping to combat gear
- Fixed combat loot being tracked as fish catches
  - Addon now only tracks loot from actual fishing casts, not combat kills
  - Uses UnitIsDead check to distinguish fishing loot from mob loot
  - Prevents mob loot from being tracked when you have a fishing pole equipped
- Fixed missing buff warnings not triggering consistently when actively fishing
  - Removed overly restrictive time-since-last-cast check
  - Warning now triggers reliably every 30 seconds (reduced from 60) when fishing without a lure
  - Warning only requires fishing pole equipped and fishing gear mode active
- Fixed "Clear All Statistics" button not clearing fishing pole usage and sessions data
- Fixed lure selection not updating the Apply Lure button macro
- Improved macro handling for lure application

## [1.0.2] - 2024-11-22

### Added
- Clickable lock icon on HUD for instant lock/unlock toggle
- Hover tooltips on lock icon showing current state and instructions
- Native WoW padlock icons for professional appearance

## [1.0.1] - 2024-11-22

### Added
- Missing buff warning system
  - On-screen warnings every 60 seconds when fishing without a lure/buff
  - Displays prominently in center of screen for 10 seconds
  - HUD shows "None" in red when no buff is active
  - Warning enabled by default, can be toggled in Settings

### Changed
- Updated settings UI with clearer descriptions

### Fixed
- Bug where cooked/crafted fish were incorrectly tracked as caught fish
  - Addon now only tracks items from "You receive loot:" messages (fishing)
  - Ignores "You create:" messages from cooking and other professions

## [1.0.0] - 2024-11-21

### Added
- Initial release with comprehensive fishing tracking
- Stats HUD with real-time display
- Buff timer with color-coded countdown
- Fishing skill progression tracking
- Buff and pole usage statistics
- Customizable settings
- Minimap button with quick actions
- Full Classic WoW compatibility
