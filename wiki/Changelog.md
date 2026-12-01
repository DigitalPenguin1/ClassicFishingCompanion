# Changelog

For the full detailed changelog, see [CHANGELOG.md](https://github.com/DigitalPenguin1/ClassicFishingCompanion/blob/main/CHANGELOG.md) on GitHub.

---

## Recent Versions

### v1.2.15
- **Forever: new lures** - Camper's Lure (+60), "Secret" Bait (+25) and the Wide-Brimmed Fishing Hat (+25) are on the Lure tab and work with Apply Lure and Easy Cast. Camper's Lure now shows on the HUD instead of Lure: None
- **Forever:** the lure's time left is on the Lure line, like the Food line. The Time Left bar is gone
- **Fish/Hour** shows once you have 5 fish or 10 minutes, whichever comes first, and no longer jumps after a loading screen

### v1.2.14
- **HUD fixes** - The HUD sizes itself to fit what's on it, with less empty space on the right, at the bottom and above the buttons. The Swap button no longer hangs off the side when it's the only button. Fish/Hour shows -- for the first 5 minutes of a session
- **Forever:** the Time Left bar lines up with the Lure line and has rounded corners

### v1.2.13
- **Forever: Fishing Guide** - Zones > Fishing Guide shows where every fish is caught: each zone's fish, pools and special catches, and the skill needed to fish there. Search by fish, zone or pool, and click a fish to see everywhere it's caught

### v1.2.12
- **Forever:** the load message has a clickable link to join the CFC Community
- **Fish sorting fix** - Rumsey Rum Dark, Light and Black Label show under Miscellaneous instead of with your fish

### v1.2.11
- **Forever: fishing food on the HUD** - The fishing skill from food like Bristle Whisker Catfish shows as its own badge with the food icon, plus a Food line with the time left
- **Forever:** warning when your fishing food wears off (Settings > Announcements)
- **Forever: CFC Community** - Join Community in About and What's New posts a clickable invite in chat that opens Guild & Communities (J), and gives you the link to copy for the Battle.net app
- **Forever:** Captain Rumsey's Lager support removed; the item isn't in WoW: Forever

### v1.2.10
- **Forever:** milestone and max skill announcements set to Say errored and ones set to Emote never posted. WoW: Forever blocks addons from posting to either automatically, so both are gone from the list and anyone who had them now uses Guild

### v1.2.9
- **Forever: Cast & Loot Key** - One key casts your line (drinking Rumsey's or applying your lure first). While the line is out, the same key loots the bobber under your cursor. Choose it under Settings > Easy Cast > Cast with
- **Forever:** Easy Cast settings now pick one trigger, Double Right-Click or Cast & Loot Key
- **Forever:** Auto-Swap Combat Weapons has its own Combat section in Settings

### v1.2.8
- **Fish sorting fix** - Raw Rainbow Fin Albacore, Bloated Albacore and Darkshore Grouper no longer show under Miscellaneous
- **More fish recognized** - Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer always count as fish
- **Forever:** skill and milestone announcements use your full name with surname

### v1.2.7
- The login message now credits Relyk Rageroot RP-PVP NA

### v1.2.6
- **Enhance Bobber Splash** - New Audio setting: while fishing, turns game sound on (even if muted) and silences music, ambience, dialog, pet, emote and error-speech sounds so you can hear the splash. Settings come back 10 seconds after you stop
- **Splash Volume** - Slider for the master and effects volume used while the splash boost is on
- HUD Scale slider fill lines up with the knob

### v1.2.5
Forever-only; Classic Era and TBC are unchanged.
- **Forever** - Removed the out-of-date warning about the beta resetting addon data on restart; Blizzard has fixed it

### v1.2.4
Forever-only update; Classic Era and TBC are unchanged.
- **Forever** - HUD lure timer uses the game's cast bar: green, yellow under 2 minutes, red in the last minute
- **Forever** - Statistics bars use the same cast bar style
- **Forever** - "No Fishing Lure!" shows above the HUD instead of as a raid warning (raid warning when the HUD is hidden)

### v1.2.3
Mostly a Forever update. Classic Era and TBC get the Easy Cast fix and a colored name in the AddOns list.
- Double right-clicking a mob no longer applies your lure or casts Fishing instead of attacking
- **Forever** - Tabs are icons down the right side of the window, with the tab name on hover
- **Forever** - Gear sets use the game's Equipment Manager (a set named "Fishing"), stored by the server so restarts can't wipe them
- **Forever** - Pick which set to swap back to; the default "CFC Normal" is saved from what you're wearing each time you swap to fishing
- **Forever** - Larger window title with the Forever logo; AddOns list name is now "Classic Fishing Companion - Forever"
- **Forever** - The combat weapon swap no longer triggers "Interface action failed"
- **Forever** - HUD no longer leaves a gap above its buttons when no lure is active

### v1.2.2
Forever-only update; Classic Era and TBC are unchanged.
- **Forever** - HUD Skill line shows fishing bonus from gear other than your pole and lure as its own +N badge
- **Forever** - HUD lure countdown bar behind Time Left, red in the last minute
- **Forever** - Recent Catches rows with icon, zone and time ago; quality-colored icon borders; new progress bar look; modern dropdowns and scrollbars
- **Forever** - Fish without a known fish word in the name now sort under Fish in the Catch List and show in the Zones tab
- **Forever** - Fixed a Lua error on the Zones tab and the Statistics tab scrolling past its content

### v1.2.1
- HUD swap button shows gauntlets instead of a sword when swapping back to your normal gear, since your normal set might be healing or caster gear
- **Forever** - HUD and all windows now use gold and bronze to match the Forever action bar
- **Forever** - Classic Fishing Companion is listed in the addon list next to the minimap (left-click opens the window, right-click toggles the HUD). Hide the minimap icon in Settings if you only want one
- **Forever** - New page under Esc > Options > AddOns to open the main window or its Settings
- **Forever** - HUD Apply Lure button now applies your lure

### v1.2.0
- **World of Warcraft: Forever support (beta testing)** - loaded by its own TOC; Classic Era and TBC are unchanged
- HUD **Setup** button opens the Gear Sets tab when no fishing set is saved
- Your normal gear is remembered automatically when you save a fishing set while already wearing it
- Double right-click no longer tries to cast Fishing without a fishing pole equipped
- HUD gear button matches the gear you're wearing at login, even after logging out mid-swap
- Saving your fishing set while wearing it updates the HUD right away
- **Forever beta known issue:** the client doesn't load addon saved data after a restart, so catches and settings reset. This is a Blizzard bug

### v1.1.13
- Fishing totals no longer count loot from other sources — mob loot, gathering, and containers opened from your bags are no longer recorded as catches ([#19](https://github.com/DigitalPenguin1/ClassicFishingCompanion/issues/19))
- Fishing pole cast counts are no longer inflated by non-fishing loot
- Catches now track correctly with fast auto-loot addons
- Right-click any item in the Catch List to purge it from your database
- New **Recalculate Totals** button in Settings (`/cfc recalc`) recounts your totals from your catch history
- Updated for Classic Era 1.15.9

### v1.1.12
- **TBC** - Sharpened Fish Hook now shows by name on the HUD (named from your selected lure) instead of always as Aquadynamic Fish Attractor — both share the same +100 weapon enchant and an identical pole tooltip
- HUD grows taller when a long lure name wraps to a second line, so the lure timer no longer falls outside the frame
- HUD grows wider when the Captain Rumsey's Lager +10 bonus is shown, so the skill line no longer runs off the edge

### v1.1.2
- Fixed tooltip flickering when swapping to fishing gear — lure detection now uses enchant ID lookup instead of tooltip scanning
- Added console warning when Easy Cast cannot apply a lure due to being out of stock (shown max once per 10 minutes)

### v1.1.1
- Fixed Sharpened Fish Hook ID and Easy Cast support
- Fixed HUD showing wrong lure name for same-bonus lures

### v1.1.0
- Fixed Sharpened Fish Hook ID (corrected to 34861)
- Fixed HUD wrong lure name for same-bonus lures
- Fixed Easy Cast not recognizing Sharpened Fish Hook

### v1.0.18
- Added **Goals Tab** — session-based catch goals with HUD progress tracking
- Added **Catch & Release Tab** — delete unwanted fish via keybind
- Added **Release Fish keybind** in Key Bindings menu
- Two-row tab layout to fit new tabs
- Fish dropdowns sorted alphabetically
- Smarter fish detection — non-fish items filtered from lists
- HUD dynamically scales height based on active goals
- Loot detection now requires a recent fishing cast

### v1.0.17
- Reduced debug output noise
- Updated minimap icon

### v1.0.16
- Added **Keybinding Support** — Toggle HUD and Toggle UI keybinds
- Added `/cfc hud` command
- Added TBC fish detection (crawdad, darter, feltail, crocolisk)
- Added Nat Pagle quest fish detection (ahi, striker, sailfin)
- Added addon icon for TBC addon list

---

*View the full history on [GitHub](https://github.com/DigitalPenguin1/ClassicFishingCompanion/blob/main/CHANGELOG.md)*

*Back to [[Home]]*
