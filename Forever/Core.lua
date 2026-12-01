-- Classic Fishing Companion - Core Module
-- Handles initialization, event handling, and core functionality

local addonName, addon = ...
CFC = LibStub("AceAddon-3.0"):NewAddon("ClassicFishingCompanion", "AceEvent-3.0", "AceConsole-3.0") or {}

-- Create namespace if Ace3 not available
if not CFC.RegisterEvent then
    CFC = {
        events = {},
        db = {}
    }
end

-- Local references
local CFC = CFC

-- Classic API names mapped to modern equivalents on Forever (see Compat.lua)
local GetItemInfo = CFCCompat.GetItemInfo
local GetItemCount = CFCCompat.GetItemCount
local GetSpellInfo = CFCCompat.GetSpellInfo
local UnitBuff = CFCCompat.UnitBuff
local GetItemInfoInstant = CFCCompat.GetItemInfoInstant

-- Version constant (single source of truth)
CFC.VERSION = "1.2.15"
CFC.COMMUNITY_TICKET_ID = "zejV2yLfvvG"  -- in-game CFC Community invite (clubTicket link)

-- Centralized color codes for consistent styling
CFC.COLORS = {
    SUCCESS = "|cff00ff00",   -- Green - success messages, positive values
    ERROR = "|cffff0000",     -- Red - error messages, critical warnings
    WARNING = "|cffffff00",   -- Yellow - warnings, caution
    DEBUG = "|cffff8800",     -- Orange - debug messages
    TIP = "|cffffcc00",       -- Gold - tips, hints
    INFO = "|cffaaaaaa",      -- Gray - secondary info
    HEADER = "|cffffd700",    -- Gold - section headers
    RESET = "|r",             -- Reset color
    -- Item quality colors (WoW standard)
    QUALITY = {
        [0] = "|cff9d9d9d",   -- Poor (gray)
        [1] = "|cffffffff",   -- Common (white)
        [2] = "|cff1eff00",   -- Uncommon (green)
        [3] = "|cff0070dd",   -- Rare (blue)
        [4] = "|cffa335ee",   -- Epic (purple)
        [5] = "|cffff8000",   -- Legendary (orange)
        [6] = "|cffe6cc80",   -- Artifact (light gold)
        [7] = "|cff00ccff",   -- Heirloom (light blue)
    },
}

-- Centralized constants to avoid magic numbers
CFC.CONSTANTS = {
    -- Equipment slot IDs
    SLOTS = {
        MAIN_HAND = 16,
        OFF_HAND = 17,
        TABARD = 19,
    },
    -- Bag indices
    BAGS = {
        FIRST = 0,
        LAST = 4,
    },
    -- Timing intervals (seconds)
    INTERVALS = {
        CAST_TIMEOUT = 2,
        BUFF_CHECK = 60,
        ICON_REFRESH = 300,
        AUTO_BACKUP = 86400,      -- 24 hours
        EXPORT_REMINDER = 604800, -- 7 days
    },
    -- Weapon enchant IDs for fishing lures (locale-independent detection)
    -- Classic Era uses IDs 2603-2608, TBC uses different IDs (e.g. 265 for Bright Baubles)
    LURE_ENCHANT_IDS = {
        -- Classic Era enchant IDs
        [2603] = "Shiny Bauble",           -- +25 fishing
        [2604] = "Nightcrawlers",          -- +50 fishing
        [2605] = "Bright Baubles",         -- +75 fishing
        [2606] = "Aquadynamic Fish Attractor", -- +100 fishing
        [2607] = "Flesh Eating Worm",      -- +75 fishing
        [2608] = "Aquadynamic Fish Lens",  -- +50 fishing (Engineering)
        -- TBC enchant IDs
        [263] = "Shiny Bauble",            -- +25 fishing (TBC)
        [264] = "Nightcrawlers",           -- +50 fishing (TBC)
        [265] = "Bright Baubles",          -- +75 fishing (TBC)
        [266] = "Aquadynamic Fish Attractor", -- +100 fishing (TBC) -- shared with Sharpened Fish Hook in TBC
        [267] = "Flesh Eating Worm",       -- +75 fishing (TBC)
        [268] = "Aquadynamic Fish Lens",   -- +50 fishing (TBC)
        -- NOTE: The Sharpened Fish Hook (item 34861) has NO enchant ID of its own.
        -- Confirmed via /dump GetWeaponEnchantInfo(): it reports enchant ID 266 -- the
        -- SAME temporary weapon enchant as the Aquadynamic Fish Attractor (both +100) --
        -- and both show an identical "Fishing Lure +100" line on the pole tooltip. They
        -- can't be told apart from the pole at all, so there is no [34861] entry here;
        -- CFC:ResolveLureName() names the active one from the selected lure.
        -- Forever enchant IDs (game data, build 1.60.1.71139). Forever reuses 263-266
        -- for the Classic lures; see CFC.LURES for which lures share an ID.
        [8773] = "Camper's Lure",          -- +60 fishing (Forever)
    },
    -- Catch milestones for notifications
    MILESTONES = {
        100, 250, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000, 250000, 500000, 1000000
    },
    -- Rare fish item IDs (for sound notification)
    RARE_FISH = {
        [19803] = "Brownell's Blue Striped Racer",
        [19806] = "Dezian Queenfish",
        [8221] = "Keefer's Angelfish",
        [16967] = "Feralas Ahi",
        [16970] = "Misty Reed Mahi Mahi",
        [16968] = "Sar'theris Striker",
        [16969] = "Savage Coast Blue Sailfin",
    },
    -- Sound ID for rare fish catch (Classic-compatible)
    RARE_FISH_SOUND = 2689,
}

-- Every lure Forever has, in Lure tab order. The Lure tab, HUD and Easy Cast all
-- read this list. IDs come from Forever's game data (build 1.60.1.71139: ItemEffect,
-- SpellEffect, SpellItemEnchantment). `enchant` is the temporary pole enchant the
-- lure applies; several lures share one (see CFC:ResolveLureName). `icon` is left out
-- for Forever-only items and read from the game with GetItemIcon instead.
-- `wornSlot` marks a lure you wear (the hat): it's used from that slot, not your bags.
CFC.LURES = {
    { id = 6529,   name = "Shiny Bauble",               bonus = 25,  enchant = 263,  icon = "INV_Misc_Orb_03" },
    { id = 268880, name = "\"Secret\" Bait",            bonus = 25,  enchant = 263 },
    { id = 259846, name = "Wide-Brimmed Fishing Hat",   bonus = 25,  enchant = 263,  wornSlot = 1 },
    { id = 6530,   name = "Nightcrawlers",              bonus = 50,  enchant = 264,  icon = "INV_Misc_MonsterTail_03" },
    { id = 6811,   name = "Aquadynamic Fish Lens",      bonus = 50,  enchant = 264,  icon = "INV_Misc_Spyglass_01", faction = "Alliance" },
    { id = 291005, name = "Camper's Lure",              bonus = 60,  enchant = 8773 },
    { id = 6532,   name = "Bright Baubles",             bonus = 75,  enchant = 265,  icon = "INV_Misc_Gem_Variety_02" },
    { id = 7307,   name = "Flesh Eating Worm",          bonus = 75,  enchant = 265,  icon = "INV_Misc_MonsterTail_03" },
    { id = 6533,   name = "Aquadynamic Fish Attractor", bonus = 100, enchant = 266,  icon = "INV_Misc_Food_26" },
}
CFC.LURES_BY_ID = {}
CFC.LURES_BY_NAME = {}
for _, lure in ipairs(CFC.LURES) do
    CFC.LURES_BY_ID[lure.id] = lure
    CFC.LURES_BY_NAME[lure.name] = lure
end

-- Icon texture for a lure: its fixed icon path, or the game's icon for the item
function CFC:GetLureIcon(lure)
    if lure.icon then
        return "Interface\\Icons\\" .. lure.icon
    end
    return CFCCompat.GetItemIcon(lure.id) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- "|T...|t Name (+bonus)" with the Alliance badge where it applies
function CFC:GetLureLabel(lure, iconSize)
    local text = "|T" .. self:GetLureIcon(lure) .. ":" .. (iconSize or 20) .. "|t " .. lure.name .. " (+" .. lure.bonus .. ")"
    if lure.faction == "Alliance" then
        text = text .. " |TInterface\\PVPFrame\\PVP-Currency-Alliance:16|t"
    end
    return text
end

-- Macro lines that put the lure on the pole. By item ID so names with quotes
-- ("Secret" Bait) and other locales work; the hat is used from its slot.
function CFC:GetLureUseMacro(lure, conditional)
    local prefix = "/use " .. (conditional and (conditional .. " ") or "")
    local target = lure.wornSlot and tostring(lure.wornSlot) or ("item:" .. lure.id)
    return prefix .. target .. "\n" .. prefix .. "16"
end

-- Can this lure be put on right now? Returns ok, reason ("missing", "notworn", "cooldown")
function CFC:IsLureReady(lure)
    if lure.wornSlot then
        if GetInventoryItemID("player", lure.wornSlot) ~= lure.id then
            return false, "notworn"
        end
        local start, duration = GetInventoryItemCooldown("player", lure.wornSlot)
        if start and start > 0 and duration and duration > 1.5 then
            return false, "cooldown"
        end
        return true
    end
    if GetItemCount(lure.id) == 0 then
        return false, "missing"
    end
    return true
end

-- Chat text for a lure that isn't ready
function CFC:GetLureNotReadyText(lure, reason)
    if reason == "notworn" then
        return "Put on your " .. lure.name .. " to use its lure!"
    elseif reason == "cooldown" then
        return lure.name .. " is on cooldown."
    end
    return "You don't have any " .. lure.name .. " in your bags!"
end

-- Default database structure
local defaults = {
    profile = {
        minimap = {
            hide = false,  -- Show by default
            minimapPos = 220,
        },
        settings = {
            perCharacterMode = false,  -- Use per-character statistics instead of account-wide (disabled by default)
            announceLures = true,  -- Warn when fishing without lure (enabled by default)
            lureWarningInterval = 30,  -- Interval in seconds for lure warning (30, 60, or 90)
            warnFoodExpired = true,  -- Warn when a fishing food buff (Well Fed +Fishing) wears off
            announceCatches = false,  -- Announce fish catches in chat
            announceSkillUps = true,  -- Announce fishing skill increases (enabled by default)
            maxSkillAnnounceEnabled = false,  -- Enable/disable max skill announcements (disabled by default)
            maxSkillAnnounce = "GUILD",  -- Channel to announce max fishing skill: PARTY, GUILD (Say and Emote are blocked for addons on Forever)
            milestonesAnnounceEnabled = false,  -- Enable/disable milestone announcements (disabled by default)
            milestonesAnnounce = "GUILD",  -- Channel to announce milestones: PARTY, GUILD (Say and Emote are blocked for addons on Forever)
            autoSwapOnHUD = false,  -- Auto-swap to fishing gear when showing HUD via minimap right-click
            autoSwapCombatWeapons = false,  -- Auto-swap to combat weapons when entering combat while fishing (disabled by default)
            easyCast = false,  -- Easy Cast on/off
            easyCastMode = "doubleclick",  -- Easy Cast trigger: "doubleclick" or "key" (Cast & Loot key)
            easyCastKey = nil,  -- Key that casts, or loots the bobber under the cursor while the line is out (e.g. "NUMPADMINUS")
            rareFishSound = true,  -- Play sound when catching rare fish (enabled by default)
            enhanceSplash = false,  -- Boost effects and mute music while fishing so the bobber splash stands out (disabled by default)
            splashVolume = 1.0,  -- Master and effects volume used by Enhance Bobber Splash (0.1 to 1.0)
            minimalHUD = false,  -- Minimal HUD mode: no border, more translucent background (disabled by default)
            textOnlyHUD = false,  -- Text-only HUD mode: no background or border, hover to reveal (disabled by default)
            quietMode = false,  -- Suppress all chat messages except errors and warnings
            hudShowLureButton = true,  -- Show lure button on HUD (enabled by default)
            hudShowSwapButton = true,  -- Show gear swap button on HUD (enabled by default)
        },
        hud = {
            show = true,  -- Show stats HUD by default
            locked = false,  -- HUD is unlocked by default (can be dragged)
            scale = 1.0,  -- HUD scale factor (0.75 to 1.5)
            point = "CENTER",
            relativeTo = "UIParent",
            relativePoint = "CENTER",
            xOffset = 0,
            yOffset = 200,
        },
        catches = {},  -- Stores all fish catches
        statistics = {
            totalCatches = 0,
            sessionCatches = 0,
            sessionStartTime = 0,
            totalFishingTime = 0,
            currentSkill = 0,
            maxSkill = 0,
        },
        fishData = {},  -- Stores data per fish type
        sessions = {},  -- Stores fishing session data
        buffUsage = {},  -- Tracks fishing buff usage (lures, bobbers, etc)
        skillLevels = {},  -- Tracks fishing skill level ups
        poleUsage = {},  -- Tracks fishing pole usage
        gearSets = {
            fishing = {},   -- Fishing gear set (saved item links)
            current = {},   -- Current gear set (auto-saved before fishing swap)
            currentMode = "current",  -- Current gear mode: "fishing" or "current"
        },
        backup = {
            enabled = true,  -- Enable automatic backups (enabled by default)
            lastBackupTime = 0,  -- Timestamp of last backup (total play time in seconds)
            lastExportReminder = 0,  -- Timestamp of last export reminder (total play time in seconds)
            data = nil,  -- Backup snapshot of fishing data
        },
        goals = {},        -- Active fishing goals: { fishName, targetCount, sessionCatches }
        releaseList = {},  -- Catch & Release: { ["Fish Name"] = true }
    }
}

-- Initialize database
function CFC:OnInitialize()
    -- Initialize saved variables (both account-wide and per-character)
    if not ClassicFishingCompanionDB then
        ClassicFishingCompanionDB = {}
    end
    if not ClassicFishingCompanionCharDB then
        ClassicFishingCompanionCharDB = {}
    end

    -- Initialize account-wide database first (to get settings)
    if not ClassicFishingCompanionDB.profile then
        ClassicFishingCompanionDB.profile = {}
    end

    -- Ensure settings exist in account-wide DB (settings are always account-wide)
    if not ClassicFishingCompanionDB.profile.settings then
        ClassicFishingCompanionDB.profile.settings = {}
    end
    for k, v in pairs(defaults.profile.settings) do
        if ClassicFishingCompanionDB.profile.settings[k] == nil then
            ClassicFishingCompanionDB.profile.settings[k] = v
        end
    end

    -- Say and Emote can't be sent from an event on Forever (see SendAnnouncement).
    -- Move anyone who picked them to Guild.
    local movedChannel = false
    for _, key in ipairs({ "maxSkillAnnounce", "milestonesAnnounce" }) do
        local channel = ClassicFishingCompanionDB.profile.settings[key]
        if channel == "SAY" or channel == "EMOTE" then
            ClassicFishingCompanionDB.profile.settings[key] = "GUILD"
            movedChannel = true
        end
    end
    if movedChannel then
        C_Timer.After(8, function()
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Announcements set to Say or Emote now go to Guild. WoW: Forever blocks addons from posting to Say and Emote automatically. You can pick Party instead in Settings > Announcements.")
        end)
    end

    -- Choose which database to use based on perCharacterMode setting
    local usePerCharacter = ClassicFishingCompanionDB.profile.settings.perCharacterMode
    if usePerCharacter then
        self.db = ClassicFishingCompanionCharDB
    else
        self.db = ClassicFishingCompanionDB
    end

    -- Set defaults if not exist
    if not self.db.profile then
        self.db.profile = {}
    end

    -- Ensure all default structures exist
    for key, value in pairs(defaults.profile) do
        if self.db.profile[key] == nil then
            -- Deep copy for nested tables
            if type(value) == "table" then
                self.db.profile[key] = {}
                for k, v in pairs(value) do
                    if type(v) == "table" then
                        self.db.profile[key][k] = {}
                        for kk, vv in pairs(v) do
                            self.db.profile[key][k][kk] = vv
                        end
                    else
                        self.db.profile[key][k] = v
                    end
                end
            else
                self.db.profile[key] = value
            end
        end
    end

    -- Database migration system
    if not self.db.profile.dbVersion or self.db.profile.dbVersion < 2 then
        -- Mark database version immediately
        self.db.profile.dbVersion = 2

        -- Schedule migration message after 30 seconds to allow item cache to load
        C_Timer.After(30, function()
            -- Check if user has any fish data
            local fishCount = 0
            for _ in pairs(self.db.profile.fishData) do
                fishCount = fishCount + 1
            end

            if fishCount > 0 then
                CFC:Print("|cffffcc00Classic Fishing Companion:|r Database upgraded to v" .. CFC.VERSION .. "!")
                CFC:Print("|cffffcc00Tip:|r Fish icons will now cache reliably. Use 'Refresh Icons' button in Fish List if you have fish in your bags.")
            end
        end)
    end

    -- Migrate generic lure names to proper lure names (v1.1.3)
    if self.db.profile.buffUsage then
        local lureNameMap = {
            -- Classic Era format: "Fishing Lure +XX"
            ["Fishing Lure +25"] = "Shiny Bauble",
            ["Fishing Lure +50"] = "Nightcrawlers",
            ["Fishing Lure +75"] = "Bright Baubles",
            ["Fishing Lure +100"] = "Aquadynamic Fish Attractor",
            -- TBC format: "Fishing Lure (+XX Fishing Skill)"
            ["Fishing Lure (+25 Fishing Skill)"] = "Shiny Bauble",
            ["Fishing Lure (+50 Fishing Skill)"] = "Nightcrawlers",
            ["Fishing Lure (+75 Fishing Skill)"] = "Bright Baubles",
            ["Fishing Lure (+100 Fishing Skill)"] = "Aquadynamic Fish Attractor",
        }

        for oldName, newName in pairs(lureNameMap) do
            if self.db.profile.buffUsage[oldName] then
                local oldData = self.db.profile.buffUsage[oldName]
                if self.db.profile.buffUsage[newName] then
                    -- Merge: add counts, keep latest lastUsed
                    self.db.profile.buffUsage[newName].count = self.db.profile.buffUsage[newName].count + oldData.count
                    if oldData.lastUsed > self.db.profile.buffUsage[newName].lastUsed then
                        self.db.profile.buffUsage[newName].lastUsed = oldData.lastUsed
                    end
                else
                    -- Rename: move data to new key
                    self.db.profile.buffUsage[newName] = oldData
                end
                self.db.profile.buffUsage[oldName] = nil
            end
        end
    end

    -- Migrate gear sets: rename "combat" to "current" (v1.1.8)
    if self.db.profile.gearSets then
        if self.db.profile.gearSets.combat and not self.db.profile.gearSets.current then
            self.db.profile.gearSets.current = self.db.profile.gearSets.combat
        end
        self.db.profile.gearSets.combat = nil
        if self.db.profile.gearSets.currentMode == "combat" then
            self.db.profile.gearSets.currentMode = "current"
        end
    end

    -- Reset session statistics on login
    self.db.profile.statistics.sessionCatches = 0
    self.db.profile.statistics.sessionStartTime = time()

    -- Reset goal session progress
    if self.db.profile.goals then
        for _, goal in ipairs(self.db.profile.goals) do
            goal.sessionCatches = 0
        end
    end

    C_Timer.After(3, function()
        CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion" .. CFC.COLORS.RESET .. " loaded! v" .. CFC.VERSION .. " by Relyk Rageroot RP-PVP NA. Type " .. CFC.COLORS.DEBUG .. "/cfc" .. CFC.COLORS.RESET .. " to open or use the minimap button.")
        CFC:Print(CFC.COLORS.TIP .. "Tip:" .. CFC.COLORS.RESET .. " Always export your fishing data from Settings for backup!")
        -- Clicking a clubTicket link runs Blizzard's own handler, which opens
        -- the Communities window (J) on the invite. Safe from addon code.
        CFC:Print(CFC.COLORS.TIP .. "Community:" .. CFC.COLORS.RESET .. " Fish with other players in the in-game CFC Community. Click |cff66bbff|HclubTicket:" .. CFC.COMMUNITY_TICKET_ID .. "|h[Join the CFC Community]|h|r to open the invite.")
    end)
end

-- Print helper: suppressed by Quiet Mode
function CFC:Print(msg)
    if not self.db or not self.db.profile.settings.quietMode then
        print(msg)
    end
end

-- Handle addon loading
function CFC:OnEnable()
    -- Initialize spell tracking variables
    self.lastSpellCast = nil
    self.lastSpellTime = 0
    self.fishingStartTime = 0
    self.isFishing = false
    self.lastSkillCheck = 0
    self.currentLootIsFishing = false  -- True while the open loot window is confirmed fishing loot
    self.lastFishingLootTime = 0  -- GetTime() when the last fishing loot window closed
    self.lootWindowMarkedTime = 0  -- GetTime() when the open window was confirmed as fishing
    self.lastBuffWarningTime = 0  -- Track when we last warned about missing buff
    self.currentTrackedBuff = nil  -- Track currently active buff to detect changes
    self.currentBuffExpiration = 0  -- Track buff expiration time to detect reapplications
    self.currentTrackedPole = nil  -- Track current pole to detect changes
    self.lastPoleTrackTime = 0  -- Track last time we counted a pole cast
    self.lastBuffTrackTime = 0  -- Track last time we counted a buff application
    self.addonJustLoaded = true  -- Flag to prevent counting existing lures on first check after load/reload
    self.easyCastLootClosedTime = 0  -- Track when loot window closed for Easy Cast
    self.easyCastChannelStopTime = 0  -- Track when fishing channel stopped (for quick re-cast after miss)
    self.lastFishingCastTime = 0  -- Track when player last cast Fishing spell (for fallback detection)
    self.autoSwappedCombatWeapons = false  -- Track if we auto-swapped to combat weapons during combat
    self.isFishingChannelActive = false  -- Track if we're currently channeling fishing
    self.combatStopBindingActive = false  -- Track if combat stop binding is set
    self.lastNoLureWarningTime = 0  -- Track when we last warned about being out of lures

    -- Create scanning tooltip for lure detection
    if not CFC_ScanTooltip then
        CFC_ScanTooltip = CreateFrame("GameTooltip", "CFC_ScanTooltip", nil, "GameTooltipTemplate")
        CFC_ScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    end

    -- Put sound settings back if the last session ended mid-cast with the splash boost on
    self:RestoreSplashBoost()

    -- Start automatic background icon refresh (runs every 5 minutes)
    self:ScheduleBackgroundIconRefresh()

    -- Register events
    self:RegisterEvent("CHAT_MSG_LOOT", "OnLootReceived")
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerEntering")
    self:RegisterEvent("PLAYER_LOGOUT", "OnLogout")
    self:RegisterEvent("CHAT_MSG_SKILL", "OnSkillUpdate")

    -- Register fishing detection events
    self:RegisterEvent("LOOT_READY", "OnLootReady")
    self:RegisterEvent("LOOT_OPENED", "OnLootOpened")
    self:RegisterEvent("LOOT_CLOSED", "OnLootClosed")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START", "OnSpellChannelStart")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", "OnSpellChannelStop")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnCombatStart")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnCombatEnd")
    self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "OnEquipmentChanged")
    self:RegisterEvent("EQUIPMENT_SETS_CHANGED", "OnEquipmentSetsChanged")

    -- Initialize Easy Cast system (double right-click to cast fishing)
    -- Called after event registration to ensure fishing detection works even if Easy Cast fails
    self:InitializeEasyCast()

    -- Create frame for periodic checking (Classic WoW compatible)
    -- Check every 2 seconds for fishing state and lure changes
    self.updateFrame = CreateFrame("Frame")
    self.updateFrame.timeSinceLastUpdate = 0
    self.updateFrame.timeSinceLastBackupCheck = 0
    self.updateFrame:SetScript("OnUpdate", function(self, elapsed)
        self.timeSinceLastUpdate = self.timeSinceLastUpdate + elapsed
        self.timeSinceLastBackupCheck = self.timeSinceLastBackupCheck + elapsed

        if self.timeSinceLastUpdate >= 2 then
            CFC:CheckFishingState()
            CFC:CheckLureChanges()
            self.timeSinceLastUpdate = 0
        end

        -- Check backup/reminder needs every 60 seconds
        if self.timeSinceLastBackupCheck >= 60 then
            CFC:CheckBackupNeeded()
            self.timeSinceLastBackupCheck = 0
        end
    end)

    -- Initialize UI
    if CFC.InitializeUI then
        CFC:InitializeUI()
    end

    -- Initialize Minimap button
    if CFC.InitializeMinimap then
        CFC:InitializeMinimap()
    end

    -- Initialize HUD
    if CFC.InitializeHUD then
        CFC:InitializeHUD()
    end
end

-- Handle player entering world
function CFC:OnPlayerEntering()
    -- Don't touch the session start here. This fires on every loading screen
    -- (dungeons, boats, the tram), not just login, and resetting the time while
    -- keeping the catch count sent Fish/Hour sky high and restarted its 5 minute
    -- warm-up. The session starts when the addon loads (login and /reload).

    -- Update fishing skill
    self:UpdateFishingSkill()

    -- The saved gear mode can be stale (e.g. logged out mid-swap), so match it
    -- to what's actually equipped. Re-check shortly after in case equipment
    -- wasn't fully loaded yet.
    self:SyncGearModeWithEquipped()
    C_Timer.After(2, function()
        self:SyncGearModeWithEquipped()
        if self.HUD and self.HUD.Update then
            self.HUD:Update()
        end
    end)
end

-- Update fishing skill from character info
function CFC:UpdateFishingSkill()
    local skillName, skillLevel, skillMaxLevel = CFCCompat.GetFishingSkill()
    if not skillName then
        return
    end

    local oldSkill = self.db.profile.statistics.currentSkill or 0
    self.db.profile.statistics.currentSkill = skillLevel
    self.db.profile.statistics.maxSkill = skillMaxLevel

    -- Track skill level up
    if oldSkill > 0 and skillLevel > oldSkill then
        table.insert(self.db.profile.skillLevels, {
            timestamp = time(),
            oldLevel = oldSkill,
            newLevel = skillLevel,
            date = date("%Y-%m-%d %H:%M:%S", time()),
        })
        if self.db.profile.settings.announceSkillUps then
            CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " Fishing skill increased to " .. skillLevel .. "!")
        end

        -- Check if just hit max skill (300 in Classic)
        if skillLevel >= skillMaxLevel and oldSkill < skillMaxLevel then
            self:AnnounceMaxSkill(skillLevel)
        end
    end
end

-- Handle skill updates
function CFC:OnSkillUpdate()
    self:UpdateFishingSkill()
end

-- Check fishing state (called every second via OnUpdate - Classic WoW compatible)
function CFC:CheckFishingState()
    -- Check if player has fishing pole equipped
    local mainHandLink = GetInventoryItemLink("player", 16)
    if not mainHandLink then
        -- No fishing pole, clear fishing state
        if self.isFishing then
            self.isFishing = false
            self.currentTrackedPole = nil
            if self.debug then
                print("|cffff0000[CFC Debug]|r Fishing ended (no pole)")
            end
        end
        return
    end

    -- Check if it's a valid item (assume any item in slot 16 is a fishing pole)
    local itemName = GetItemInfo(mainHandLink)
    if not itemName then
        if self.isFishing then
            self.isFishing = false
            self.currentTrackedPole = nil
        end
        return
    end

    -- We have a fishing pole equipped
    local currentTime = time()

    -- Check if fishing cast timed out (30 seconds since last cast)
    if self.isFishing and currentTime - self.lastSpellTime > 30 then
        -- Cast timed out, reset for next cast
        self.isFishing = false
        self.currentTrackedPole = nil
        if self.debug then
            print("|cffff0000[CFC Debug]|r Fishing cast timed out - ready for next cast")
        end
    end

    -- Update fishing skill periodically
    if currentTime - self.lastSkillCheck > 30 then
        self:UpdateFishingSkill()
        self.lastSkillCheck = currentTime
    end

    -- Check for missing lure warning when we have pole equipped
    if self.db.profile.settings.announceLures then
        local warningInterval = self.db.profile.settings.lureWarningInterval or 30
        if currentTime - self.lastBuffWarningTime >= warningInterval then
            if not self:HasFishingBuff() then
                -- Only warn if in fishing gear mode (we already know pole is equipped since we're in CheckFishingState)
                local currentMode = self:GetCurrentGearMode()
                if currentMode == "fishing" then
                    -- Above the HUD like the release notice; raid warning if the HUD is hidden
                    if not (self.HUD and self.HUD:ShowNoLureWarning()) then
                        RaidNotice_AddMessage(RaidWarningFrame, "No Fishing Lure!", ChatTypeInfo["RAID_WARNING"], 10)
                    end
                    self.lastBuffWarningTime = currentTime
                    if self.debug then
                        print("|cffff8800[CFC Debug]|r Warning: Fishing without lure!")
                    end
                end
            else
                -- Reset timer when lure is active to restart the countdown
                self.lastBuffWarningTime = currentTime
            end
        end
    end

    self:CheckFishingFood()
end

-- Warn once when a fishing food buff (Forever: Well Fed with +Fishing skill)
-- runs out. Auras can't be read in combat, so nothing is checked then; the
-- warning only fires if the buff disappears at its own end time.
function CFC:CheckFishingFood()
    if self.db.profile.settings.warnFoodExpired == false then
        self.fishingFoodExpires = nil
        return
    end
    if InCombatLockdown() or not (self.HUD and self.HUD.GetFishingFoodBuff) then
        return
    end

    local now = GetTime()
    local food = self.HUD:GetFishingFoodBuff()
    if food then
        self.fishingFoodExpires = now + food.expirationSeconds
        return
    end

    -- Gone well before its end time means it was cancelled: stay quiet
    if self.fishingFoodExpires then
        local ranOut = now >= self.fishingFoodExpires - 3
        self.fishingFoodExpires = nil
        if ranOut and self:GetCurrentGearMode() == "fishing" then
            if not self.HUD:ShowNotification("|cffffcc00Fishing food wore off!|r", 5, "nofood") then
                RaidNotice_AddMessage(RaidWarningFrame, "Fishing food wore off!", ChatTypeInfo["RAID_WARNING"], 10)
            end
        end
    end
end

-- Name the lure on the pole from its enchant ID. Forever gives several lures the
-- same enchant (263: Shiny Bauble, "Secret" Bait and the Wide-Brimmed Fishing Hat;
-- 264: Nightcrawlers and the Fish Lens; 265: Bright Baubles and the Flesh Eating Worm)
-- and the pole tooltip can't tell them apart either. When the selected lure uses this
-- enchant, name it, since that's the one the player normally puts on (Easy Cast and
-- the Apply Lure button both use it). Otherwise fall back to the table name.
function CFC:ResolveLureName(enchantID)
    local name = enchantID and CFC.CONSTANTS.LURE_ENCHANT_IDS[enchantID]
    if not name then
        return nil
    end
    local selectedID = CFC.db and CFC.db.profile and CFC.db.profile.selectedLure
    local selected = selectedID and CFC.LURES_BY_ID[selectedID]
    if selected and selected.enchant == enchantID then
        return selected.name
    end
    return name
end

-- Check for lure changes (called every 2 seconds)
function CFC:CheckLureChanges()
    -- Check if player has fishing pole equipped
    local mainHandLink = GetInventoryItemLink("player", 16)
    if not mainHandLink then
        self.currentTrackedBuff = nil
        self.currentBuffExpiration = 0
        return
    end

    -- Check weapon enchantment
    local hasMainHandEnchant, mainHandExpiration, mainHandCharges, mainHandEnchantID = GetWeaponEnchantInfo()

    if hasMainHandEnchant then
        -- Convert expiration from milliseconds to seconds
        local expirationSeconds = math.floor(mainHandExpiration / 1000)

        -- Detect lure by enchant ID (locale-independent, no tooltip scan needed)
        -- (several lures share an enchant ID; the selected lure decides which one it is)
        local lureName = CFC:ResolveLureName(mainHandEnchantID)

        -- Check session cache for previously scanned unknown enchant IDs
        if not lureName and mainHandEnchantID then
            if self.enchantIdCache and self.enchantIdCache[mainHandEnchantID] ~= nil then
                if self.enchantIdCache[mainHandEnchantID] == false then
                    lureName = nil  -- cached as not-a-lure
                else
                    lureName = self.enchantIdCache[mainHandEnchantID]
                end
            else
                -- One-time tooltip scan for unknown enchant ID
                if not self.enchantIdCache then self.enchantIdCache = {} end
                CFC_ScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
                CFC_ScanTooltip:ClearLines()
                CFC_ScanTooltip:SetInventoryItem("player", CFC.CONSTANTS.SLOTS.MAIN_HAND)

                for i = 1, CFC_ScanTooltip:NumLines() do
                    local line = _G["CFC_ScanTooltipTextLeft" .. i]
                    if line then
                        local text = line:GetText()
                        if text and (string.find(text, "Lure") or string.find(text, "Increased Fishing") or string.find(text, "Fishing Skill")) then
                            local bonus = string.match(text, "%+(%d+)")
                            if bonus then
                                lureName = "Fishing Lure +" .. bonus
                            else
                                lureName = string.gsub(text, "%s*%(%d+%s*%w+%)%s*$", "")
                            end
                            break
                        end
                    end
                end

                -- Cache result so we never scan this enchant ID again
                self.enchantIdCache[mainHandEnchantID] = lureName or false
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Cached enchant ID " .. mainHandEnchantID .. " as: " .. tostring(lureName or "not a lure"))
                end
            end
        end

        if lureName then
            -- Detect lure application by checking:
            -- 1. Different lure than currently tracked, OR
            -- 2. Expiration time increased significantly (fresh lure application)
            --    Most lures last 10 minutes, Camper's Lure only 5 (300s), so require a jump of at least 250s
            local isNewApplication = false

            if self.currentTrackedBuff ~= lureName then
                -- Different lure
                isNewApplication = true
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Different lure: " .. tostring(self.currentTrackedBuff) .. " -> " .. lureName)
                end
            elseif expirationSeconds > self.currentBuffExpiration + 250 then
                -- Same lure but expiration time jumped significantly (fresh application)
                -- 250+ second increase indicates a new lure was applied
                isNewApplication = true
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Same lure reapplied: " .. lureName .. " (" .. self.currentBuffExpiration .. "s -> " .. expirationSeconds .. "s)")
                end
            end

            if isNewApplication then
                -- Check if this is just the first detection after addon load/reload
                -- Don't count it if the addon just loaded - we're just detecting an existing lure
                if self.addonJustLoaded then
                    -- Just start tracking, don't increment count
                    self.currentTrackedBuff = lureName
                    self.currentBuffExpiration = expirationSeconds
                    self.addonJustLoaded = false  -- Clear the flag

                    if self.debug then
                        print("|cffff8800[CFC Debug]|r Detected existing lure after addon load: " .. lureName .. " (not counting)")
                    end
                else
                    -- This is a genuine new lure application, count it
                    -- Initialize tracking for this lure if needed
                    if not self.db.profile.buffUsage[lureName] then
                        self.db.profile.buffUsage[lureName] = {
                            name = lureName,
                            count = 0,
                            firstUsed = time(),
                            lastUsed = time(),
                        }
                    end

                    -- Increment count
                    self.db.profile.buffUsage[lureName].count = self.db.profile.buffUsage[lureName].count + 1
                    self.db.profile.buffUsage[lureName].lastUsed = time()
                    self.currentTrackedBuff = lureName
                    self.currentBuffExpiration = expirationSeconds

                    if self.debug then
                        print("|cffff8800[CFC Debug]|r NEW lure applied: " .. lureName .. " (Total: " .. self.db.profile.buffUsage[lureName].count .. ")")
                    end
                end
            else
                -- Just update the expiration time for tracking (time naturally decreases)
                self.currentBuffExpiration = expirationSeconds
            end
        end
    else
        -- No enchantment, reset tracked buff
        if self.currentTrackedBuff ~= nil then
            if self.debug then
                print("|cffff8800[CFC Debug]|r Lure expired or removed")
            end
            self.currentTrackedBuff = nil
            self.currentBuffExpiration = 0
        end

        -- Clear the "just loaded" flag if no lure is present
        -- This handles the case where player reloads without a lure active
        if self.addonJustLoaded then
            self.addonJustLoaded = false
            if self.debug then
                print("|cffff8800[CFC Debug]|r Addon loaded with no lure active - ready to track new lures")
            end
        end
    end
end

-- Check if backup or export reminder is needed (called every 60 seconds)
function CFC:CheckBackupNeeded()
    if not self.db or not self.db.profile or not self.db.profile.backup then
        return
    end

    -- Skip if backup is disabled
    if not self.db.profile.backup.enabled then
        return
    end

    -- Get current time
    local currentTime = time()

    -- Check if this is the first time (no backup exists)
    -- Treat nil lastBackupTime as 0 to ensure initial backup is created
    if not self.db.profile.backup.data or (self.db.profile.backup.lastBackupTime or 0) == 0 then
        -- Create initial backup immediately
        local success = self:CreateBackup()
        if success then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Initial backup created")
        end
        return
    end

    -- Check if 24 hours (86400 seconds) have passed since last backup
    local timeSinceLastBackup = currentTime - (self.db.profile.backup.lastBackupTime or 0)
    if timeSinceLastBackup >= 86400 then  -- 24 hours = 86400 seconds
        -- Create automatic backup
        local success = self:CreateBackup()
        if success then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Automatic backup created (24 hours elapsed)")
        end
    end

    -- Calculate total play time for export reminder
    local totalPlayTime = (self.db.profile.statistics.totalFishingTime or 0) + (time() - self.db.profile.statistics.sessionStartTime)

    -- Check if 7 days (604800 seconds) have passed since last export reminder
    local timeSinceLastReminder = totalPlayTime - (self.db.profile.backup.lastExportReminder or 0)
    if timeSinceLastReminder >= 604800 then  -- 7 days = 604800 seconds
        -- Show export reminder
        CFC:Print("|cffffcc00Classic Fishing Companion:|r Reminder: Consider exporting your fishing data for backup!")
        CFC:Print("|cffffcc00Tip:|r Open Settings and click 'Export Data' to save your data externally.")
        self.db.profile.backup.lastExportReminder = totalPlayTime
    end
end

-- Track fishing pole cast (called when Fishing spell is cast)
function CFC:TrackFishingPoleCast()
    -- Get the main hand item (fishing pole)
    local itemLink = GetInventoryItemLink("player", 16)

    if itemLink then
        local itemName = GetItemInfo(itemLink)

        if itemName then
            -- Initialize pole data if needed
            if not self.db.profile.poleUsage[itemName] then
                self.db.profile.poleUsage[itemName] = {
                    name = itemName,
                    count = 0,
                    firstUsed = time(),
                    lastUsed = time(),
                }
            end

            -- Only increment if this is a different pole from the currently tracked one
            -- currentTrackedPole is reset to nil when fishing ends, so each new cast is counted
            if self.currentTrackedPole ~= itemName then
                self.db.profile.poleUsage[itemName].count = self.db.profile.poleUsage[itemName].count + 1
                self.db.profile.poleUsage[itemName].lastUsed = time()
                self.currentTrackedPole = itemName
                self.lastPoleTrackTime = time()

                if self.debug then
                    print("|cffff8800[CFC Debug]|r Tracked fishing pole cast: " .. itemName .. " (Total: " .. self.db.profile.poleUsage[itemName].count .. ")")
                end
            else
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Skipping duplicate pole cast (already tracked this cast)")
                end
            end

            return itemName
        end
    end

    return nil
end

-- Check if player currently has a fishing buff/lure active
function CFC:HasFishingBuff()
    -- Check weapon enchantment (lures applied to fishing pole)
    local hasMainHandEnchant, mainHandExpiration, mainHandCharges, mainHandEnchantId = GetWeaponEnchantInfo()

    if hasMainHandEnchant and mainHandEnchantId then
        -- Check if it's a fishing lure by enchant ID (no tooltip scan needed)
        if CFC.CONSTANTS.LURE_ENCHANT_IDS[mainHandEnchantId] then
            return true
        end
        -- Check session cache (for TBC enchant IDs discovered via one-time tooltip scan)
        if self.enchantIdCache and self.enchantIdCache[mainHandEnchantId] and self.enchantIdCache[mainHandEnchantId] ~= false then
            return true
        end
    end

    -- Check for fishing-related buffs
    local fishingBuffs = {
        "lure", "aquadynamic", "bright baubles", "nightcrawlers",
        "shiny bauble", "flesh eating worm", "attractor", "bait"
    }

    for i = 1, 40 do
        local buffName = UnitBuff("player", i)
        if buffName then
            local buffLower = string.lower(buffName)
            for _, buffPattern in ipairs(fishingBuffs) do
                if string.find(buffLower, buffPattern) then
                    return true
                end
            end
        end
    end

    return false
end

-- Grace period for CHAT_MSG_LOOT messages that arrive after LOOT_CLOSED
local FISHING_LOOT_GRACE = 2.0

-- How long after the fishing channel ends a loot window can still be credited
-- to fishing. Only used on clients without IsFishingLoot().
local FISHING_CHANNEL_GRACE = 3.0

-- Safety bound on an open fishing loot window. LOOT_CLOSED clears the flag, but
-- if a client ever fails to fire it this stops the flag sticking indefinitely
-- and crediting later loot to fishing.
local FISHING_LOOT_WINDOW_MAX = 300

-- Ask the client whether the open loot window is fishing loot.
-- Returns true or false, or nil when the API is unavailable on this client.
function CFC:QueryFishingLoot()
    if type(IsFishingLoot) ~= "function" then
        return nil
    end

    local ok, result = pcall(IsFishingLoot)
    if not ok then
        return nil
    end

    return result and true or false
end

-- Heuristic source detection, used only when IsFishingLoot() is unavailable.
-- Fishing loot always follows the channel ending, so this keys off the channel
-- stop rather than a wide window from the cast start.
function CFC:GuessFishingLoot()
    local mainHandLink = GetInventoryItemLink("player", 16)
    if not mainHandLink then
        return false
    end

    local itemName, _, _, _, _, _, itemSubType = GetItemInfo(mainHandLink)
    if not itemName or not itemSubType then
        return false
    end

    local isFishingPole = string.find(string.lower(itemSubType), "fishing") ~= nil
    local hasDeadTarget = UnitExists("target") and UnitIsDead("target")
    local justFinishedChannel = (GetTime() - self.easyCastChannelStopTime) < FISHING_CHANNEL_GRACE

    return isFishingPole and not hasDeadTarget and justFinishedChannel
end

-- Shared handler for LOOT_READY and LOOT_OPENED.
-- Either event can confirm fishing loot and a confirmation from one is never
-- undone by the other, because fast auto-loot means only one may fire.
function CFC:EvaluateLootWindow(source)
    if self.currentLootIsFishing then
        if self.debug then
            print("|cffff8800[CFC Debug]|r " .. source .. ": already confirmed as fishing loot")
        end
        return
    end

    local native = self:QueryFishingLoot()
    local isFishingLoot
    if native ~= nil then
        isFishingLoot = native
    else
        isFishingLoot = self:GuessFishingLoot()
    end

    if self.debug then
        print("|cffff8800[CFC Debug]|r " .. source .. ": IsFishingLoot=" .. tostring(native) ..
            " fishingLoot=" .. tostring(isFishingLoot) ..
            (native == nil and " (heuristic fallback)" or ""))
    end

    if not isFishingLoot then
        -- A new loot window that is definitively not fishing cancels any pending
        -- grace from the previous window, so loot taken moments after a catch is
        -- not credited to fishing
        if native ~= nil then
            self.lastFishingLootTime = 0
        end
        return
    end

    self.currentLootIsFishing = true
    self.lootWindowMarkedTime = GetTime()
    self.isFishing = true
    self.lastSpellTime = time()

    -- Track the fishing pole cast
    self:TrackFishingPoleCast()
end

-- Handle loot becoming available (fires even when auto-loot skips LOOT_OPENED)
function CFC:OnLootReady()
    self:EvaluateLootWindow("LOOT_READY")
end

-- Handle loot window opening
function CFC:OnLootOpened()
    self:EvaluateLootWindow("LOOT_OPENED")
end

-- Handle loot window closing
function CFC:OnLootClosed()
    -- Reset tracked pole so next cast will count
    self.currentTrackedPole = nil
    self.isFishing = false

    -- CHAT_MSG_LOOT can arrive after LOOT_CLOSED, so stamp the close time and let
    -- OnLootReceived credit messages that land within FISHING_LOOT_GRACE
    if self.currentLootIsFishing then
        self.lastFishingLootTime = GetTime()
    end
    self.currentLootIsFishing = false

    -- Mark loot closed time for Easy Cast (allows quick re-cast)
    self.easyCastLootClosedTime = GetTime()

    if self.debug then
        print("|cffff8800[CFC Debug]|r Loot closed - ready for next cast")
    end
end

-- Handle spell channel start (for detecting Fishing casts)
function CFC:OnSpellChannelStart(event, unit, _, spellID)
    if unit ~= "player" then return end

    -- Get spell name from ID
    local spellName = GetSpellInfo(spellID)

    if self.debug then
        print("|cffff8800[CFC Debug]|r OnSpellChannelStart: unit=" .. tostring(unit) .. " spellID=" .. tostring(spellID) .. " spellName=" .. tostring(spellName))
    end

    -- Check if it's the Fishing spell (works across locales by checking spell ID or name)
    -- Fishing spell ID is 7620 in Classic, but name check is more reliable
    if spellName and string.lower(spellName) == "fishing" then
        self.lastFishingCastTime = GetTime()
        self.isFishingChannelActive = true

        if self.debug then
            print("|cffff8800[CFC Debug]|r Fishing started - isFishingChannelActive = true")
        end

        self:StartSplashBoost()
        self:RefreshEasyCastKey()
    end
end

-- Handle spell channel stop
function CFC:OnSpellChannelStop(event, unit, _, spellID)
    if unit ~= "player" then return end

    if self.debug then
        print("|cffff8800[CFC Debug]|r OnSpellChannelStop")
    end

    -- Mark fishing as no longer active
    self.isFishingChannelActive = false

    -- Set channel stop time so Easy Cast can bypass bobber check after a miss
    self.easyCastChannelStopTime = GetTime()

    self:ScheduleSplashRestore()
    self:RefreshEasyCastKey()
end

-- =============================================
-- ENHANCE BOBBER SPLASH
-- =============================================
-- The game has no event for the bite, so we can't swap in our own sound.
-- Instead, while fishing, force game sound on, push effects to full volume and
-- silence music, ambience and dialog so the splash is the loudest thing playing.
-- The user's values are saved to SavedVariables before the first change, so a
-- crash mid-cast still gets them restored on the next login.
-- Ordered: turning all sound on restarts the sound system, so it goes first.
-- Volumes are zeroed as well as the toggles in case a toggle doesn't take.
-- "volume" is replaced with the Splash Volume setting when applied.
local SPLASH_CVARS = {
    { "Sound_EnableAllSound", "1" },
    { "Sound_MasterVolume", "volume" },
    { "Sound_EnableSFX", "1" },
    { "Sound_SFXVolume", "volume" },
    { "Sound_EnableMusic", "0" },
    { "Sound_MusicVolume", "0" },
    { "Sound_EnableAmbience", "0" },
    { "Sound_AmbienceVolume", "0" },
    { "Sound_EnableDialog", "0" },
    { "Sound_DialogVolume", "0" },
    { "Sound_EnablePetSounds", "0" },
    { "Sound_EnableEmoteSounds", "0" },
    { "Sound_EnableErrorSpeech", "0" },
    { "Sound_EnableSoundWhenGameIsInBG", "1" },
}

-- Seconds to keep the boost after a cast ends, so music doesn't restart on every recast
local SPLASH_RESTORE_DELAY = 10

local GetCVarValue = (C_CVar and C_CVar.GetCVar) or GetCVar
local SetCVarValue = (C_CVar and C_CVar.SetCVar) or SetCVar

function CFC:StartSplashBoost()
    if not self.db.profile.settings.enhanceSplash then return end

    -- Cancel any pending restore from the previous cast
    self.splashRestoreToken = (self.splashRestoreToken or 0) + 1

    -- Only snapshot when nothing is saved yet, otherwise we'd save our own boosted values
    if not ClassicFishingCompanionDB.splashCVarBackup then
        local backup = {}
        for _, entry in ipairs(SPLASH_CVARS) do
            local cvar = entry[1]
            local value = GetCVarValue(cvar)
            if value ~= nil then
                backup[cvar] = value
            end
        end
        ClassicFishingCompanionDB.splashCVarBackup = backup
    end

    self:ApplySplashCVars()

    -- Apply again next frame in case the sound system restart dropped any of them
    local token = self.splashRestoreToken
    C_Timer.After(0, function()
        if self.splashRestoreToken == token and ClassicFishingCompanionDB.splashCVarBackup then
            self:ApplySplashCVars(self.debug)
        end
    end)
end

function CFC:ApplySplashCVars(report)
    local backup = ClassicFishingCompanionDB.splashCVarBackup
    for _, entry in ipairs(SPLASH_CVARS) do
        local cvar, value = entry[1], entry[2]
        if value == "volume" then
            value = tostring(self.db.profile.settings.splashVolume or 1.0)
        end
        -- Skip CVars this client doesn't have
        if backup[cvar] ~= nil then
            SetCVarValue(cvar, value)
        end
        if report then
            print("|cffff8800[CFC Debug]|r Splash " .. cvar .. ": " .. tostring(backup[cvar]) .. " -> " .. tostring(GetCVarValue(cvar)) .. " (wanted " .. value .. ")")
        end
    end
end

-- Re-apply after the Splash Volume slider moves, if the boost is on right now
function CFC:UpdateSplashVolume()
    if ClassicFishingCompanionDB.splashCVarBackup then
        self:ApplySplashCVars()
    end
end

function CFC:ScheduleSplashRestore()
    if not ClassicFishingCompanionDB.splashCVarBackup then return end

    self.splashRestoreToken = (self.splashRestoreToken or 0) + 1
    local token = self.splashRestoreToken
    C_Timer.After(SPLASH_RESTORE_DELAY, function()
        if self.splashRestoreToken == token and not self.isFishingChannelActive then
            self:RestoreSplashBoost()
        end
    end)
end

-- keepBackup is for logout: the CVar writes may not reach Config.wtf, so keep the
-- snapshot and let the next login restore from it again
function CFC:RestoreSplashBoost(keepBackup)
    local backup = ClassicFishingCompanionDB.splashCVarBackup
    if not backup then return end

    -- Reverse order, so all sound is switched back off last
    for i = #SPLASH_CVARS, 1, -1 do
        local cvar = SPLASH_CVARS[i][1]
        if backup[cvar] ~= nil then
            SetCVarValue(cvar, backup[cvar])
        end
    end

    if not keepBackup then
        ClassicFishingCompanionDB.splashCVarBackup = nil
    end
    self.splashRestoreToken = (self.splashRestoreToken or 0) + 1

    if self.debug then
        print("|cffff8800[CFC Debug]|r Splash boost off, sound settings restored")
    end
end

-- Create the combat weapon swap button (must be created before combat)
function CFC:CreateCombatSwapButton()
    if self.combatSwapButton then
        return self.combatSwapButton
    end

    local btn = CreateFrame("Button", "CFCCombatSwapButton", UIParent, "SecureActionButtonTemplate,BackdropTemplate")
    btn:SetSize(220, 50)
    btn:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
    btn:SetFrameStrata("DIALOG")
    btn:SetFrameLevel(100)
    btn:SetAttribute("type", "macro")
    btn:SetAttribute("macrotext", "")  -- Set by UpdateCombatSwapMacro
    btn:EnableMouse(true)
    btn:RegisterForClicks("AnyUp", "AnyDown")

    -- Visual styling
    btn:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    btn:SetBackdropColor(CFCTheme.Color(CFCTheme.BRONZE_DARK, 0.95))
    btn:SetBackdropBorderColor(CFCTheme.Color(CFCTheme.GOLD))

    -- Text
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("CENTER", 0, 0)
    text:SetText("|cffFF0000COMBAT! Click to Swap|r")
    btn.text = text

    -- Highlight
    btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

    -- Track when clicked and hide button
    btn:SetScript("PostClick", function()
        if CFC.debug then
            print("|cff00ff00[CFC Debug]|r Combat swap button clicked!")
        end
        CFC.autoSwappedCombatWeapons = true
        -- Can't Hide() during combat, but can make invisible
        btn:SetAlpha(0)
    end)

    btn:Hide()
    self.combatSwapButton = btn

    if self.debug then
        print("|cff00ff00[CFC Debug]|r Combat swap button created")
    end

    return btn
end

-- Update the combat swap button macro with combat weapon names
-- MUST be called outside of combat (e.g., when entering fishing mode)
function CFC:UpdateCombatSwapMacro()
    if InCombatLockdown() then
        if self.debug then
            print("|cffff0000[CFC Debug]|r Cannot update combat swap macro during combat!")
        end
        return false
    end

    local btn = self:CreateCombatSwapButton()

    local combatGear = self:GetEquipmentSetItemIDs("current")
    if not combatGear then
        if self.debug then
            print("|cffff0000[CFC Debug]|r No normal gear set for swap macro")
        end
        return false
    end

    local macroLines = {"/stopcasting"}  -- Always stop fishing first

    -- Main hand (slot 16)
    local mainHand = combatGear[16] and C_Item.GetItemNameByID(combatGear[16])
    if mainHand then
        table.insert(macroLines, "/equip " .. mainHand)
        if self.debug then
            print("|cff00ff00[CFC Debug]|r Combat swap macro - Main hand: " .. mainHand)
        end
    end

    -- Off-hand (slot 17)
    local offHand = combatGear[17] and C_Item.GetItemNameByID(combatGear[17])
    if offHand then
        table.insert(macroLines, "/equipslot 17 " .. offHand)
        if self.debug then
            print("|cff00ff00[CFC Debug]|r Combat swap macro - Off-hand: " .. offHand)
        end
    end

    local macroText = table.concat(macroLines, "\n")
    btn:SetAttribute("macrotext", macroText)

    if self.debug then
        print("|cff00ff00[CFC Debug]|r Combat swap macro updated:")
        print(macroText)
    end

    return true
end

-- Show the combat swap button
function CFC:ShowCombatSwapButton()
    if self.combatSwapButton then
        self.combatSwapButton:SetAlpha(1)  -- Reset alpha in case it was hidden
        self.combatSwapButton:Show()
        if self.debug then
            print("|cff00ff00[CFC Debug]|r Combat swap button shown")
        end
    end
end

-- Handle entering combat
function CFC:OnCombatStart()
    self.lastFishingCastTime = 0

    -- Clear Easy Cast binding immediately (before InCombatLockdown() returns true)
    -- This prevents the override binding from capturing right-clicks during combat
    self:ClearEasyCastBinding()
    -- Hand the Easy Cast key back to its normal binding for the fight
    self:ClearEasyCastKey()

    if self.debug then
        print("|cffff8800[CFC Debug]|r === OnCombatStart ===")
        print("|cffff8800[CFC Debug]|r   currentMode = " .. tostring(self.db and self.db.profile.gearSets and self.db.profile.gearSets.currentMode))
        print("|cffff8800[CFC Debug]|r   isFishingChannelActive = " .. tostring(self.isFishingChannelActive))
    end

    -- Auto-swap to combat weapons if enabled and in fishing mode
    if self.db and self.db.profile.settings.autoSwapCombatWeapons then
        local currentMode = self.db.profile.gearSets and self.db.profile.gearSets.currentMode
        if currentMode == "fishing" then
            if self.isFishingChannelActive then
                -- Currently fishing - show button to stop cast and swap
                self:ShowCombatSwapButton()
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Currently fishing - showing swap button")
                end
            else
                -- Not fishing - try to swap immediately (before combat lockdown kicks in)
                if self:SwapWeaponsOnly("current") then
                    self.autoSwappedCombatWeapons = true
                    CFC:Print("|cff00ff00Classic Fishing Companion:|r Swapped to current weapons!")
                else
                    -- Swap failed, show button as fallback
                    self:ShowCombatSwapButton()
                end
                if self.debug then
                    print("|cffff8800[CFC Debug]|r Not fishing - attempted immediate swap")
                end
            end
        end
    end
end

-- Create secure button for combat stop casting (hidden, used for override binding)
function CFC:CreateCombatStopButton()
    if not self.combatStopButton then
        local btn = CreateFrame("Button", "CFCCombatStopButton", UIParent, "SecureActionButtonTemplate")
        btn:SetSize(1, 1)
        btn:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", "/stopcasting")
        btn:Hide()
        self.combatStopButton = btn
    end
    return self.combatStopButton
end

-- Set up override binding to stop casting on next left-click (used to attack)
function CFC:SetupCombatStopBinding()
    local btn = self:CreateCombatStopButton()

    -- Set override binding - next left-click will stop casting
    -- Using BUTTON1 (left-click) since you'll left-click to attack anyway
    SetOverrideBindingClick(btn, true, "BUTTON1", "CFCCombatStopButton")
    self.combatStopBindingActive = true

    if self.debug then
        print("|cffff8800[CFC Debug]|r Combat stop binding set - next left-click will stop fishing")
    end
end

-- Clear the combat stop binding
function CFC:ClearCombatStopBinding()
    if self.combatStopButton and self.combatStopBindingActive then
        ClearOverrideBindings(self.combatStopButton)
        self.combatStopBindingActive = false

        if self.debug then
            print("|cffff8800[CFC Debug]|r Combat stop binding cleared")
        end
    end
end

-- Handle leaving combat (clear any Easy Cast bindings that might be stuck)
function CFC:OnCombatEnd()
    -- Clear any Easy Cast bindings that might have been stuck during combat
    self:ClearEasyCastBinding()
    if self.debug then
        print("|cffff8800[CFC Debug]|r Combat ended")
    end

    -- Hide the combat swap button (safe to do outside combat)
    if self.combatSwapButton then
        self.combatSwapButton:Hide()
    end

    -- Auto-swap back to fishing weapons if we swapped to combat weapons
    if self.autoSwappedCombatWeapons then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Auto-swapping back to fishing weapons...")
        end
        if self:SwapWeaponsOnly("fishing") then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Combat ended - swapped back to fishing pole!")
        end
        self.autoSwappedCombatWeapons = false
    end
end

-- Handle equipment changes (detect manual weapon swaps to keep currentMode in sync)
function CFC:OnEquipmentChanged(event, slot)
    -- Refresh the Gear Sets tab's available/missing marks
    if self.UI and self.UI.UpdateGearSetsTab then
        self.UI:UpdateGearSetsTab()
    end

    -- Only the main hand decides the gear mode
    if slot ~= 16 then return end

    self:SyncGearModeWithEquipped()
end

-- A set was created, renamed, saved or deleted in the Equipment Manager
function CFC:OnEquipmentSetsChanged()
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end
    if self.UI and self.UI.UpdateGearSetsTab then
        self.UI:UpdateGearSetsTab()
    end
    -- The normal set's weapons feed the combat swap macro
    if self.db and self.db.profile.settings.autoSwapCombatWeapons and self:IsFishingPoleEquipped() then
        self:UpdateCombatSwapMacro()
    end
end

-- Set currentMode from whether a fishing pole is in the main hand
function CFC:SyncGearModeWithEquipped()
    -- Don't process if gear sets aren't configured
    if not self.db or not self.db.profile or not self.db.profile.gearSets then return end

    local isFishingPole = self:IsFishingPoleEquipped()
    local currentMode = self.db.profile.gearSets.currentMode or "current"

    -- Update mode if it's out of sync
    if isFishingPole and currentMode ~= "fishing" then
        self.db.profile.gearSets.currentMode = "fishing"
        if self.debug then
            print("|cffff8800[CFC Debug]|r Detected fishing pole equipped - mode set to 'fishing'")
        end
        -- Prepare combat swap button macro
        if self.db.profile.settings.autoSwapCombatWeapons then
            self:UpdateCombatSwapMacro()
        end
    elseif not isFishingPole and currentMode == "fishing" then
        self.db.profile.gearSets.currentMode = "current"
        if self.debug then
            print("|cffff8800[CFC Debug]|r Detected non-fishing weapon equipped - mode set to 'current'")
        end
    else
        return
    end

    -- Equipment sets equip over the next few frames, so the HUD's swap
    -- button updates here rather than right after the swap call
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end
end

-- Handle logout
function CFC:OnLogout()
    self:RestoreSplashBoost(true)

    -- Save session data
    local sessionTime = time() - self.db.profile.statistics.sessionStartTime
    self.db.profile.statistics.totalFishingTime = self.db.profile.statistics.totalFishingTime + sessionTime
end

-- Check if item is a fishing lure or buff item (should not be tracked as a catch)
function CFC:IsFishingLure(itemName)
    if not itemName then return false end

    local nameLower = string.lower(itemName)

    -- List of specific fishing lures and buff items that should NOT be tracked as catches
    -- Using exact matches or very specific patterns to avoid false positives
    local lureNames = {
        "aquadynamic fish attractor",
        "bright baubles",
        "nightcrawlers",
        "shiny bauble",
        "flesh eating worm",
        "aquadynamic fish lens",
        "camper's lure",
        "\"secret\" bait",
    }

    -- Check for exact matches
    for _, lureName in ipairs(lureNames) do
        if nameLower == lureName then
            return true
        end
    end

    -- Only check for "lure" keyword if it appears with "fishing"
    if string.find(nameLower, "fishing") and string.find(nameLower, "lure") then
        return true
    end

    return false
end

-- Parse loot message to detect items caught while fishing
function CFC:OnLootReceived(event, message)
    -- Debug: /cfc testannounce <channel> loot sends here, inside the loot
    -- event, the same place a milestone announcement is sent from
    if self.testAnnounceOnLoot then
        local channel = self.testAnnounceOnLoot
        self.testAnnounceOnLoot = nil
        self:SendTestAnnouncement(channel, "loot event")
    end

    -- Debug: Print all loot messages
    if self.debug then
        print("|cffff8800[CFC Debug]|r LOOT: " .. tostring(message))
    end

    -- Only process "You receive loot:" messages, NOT "You create:" (from cooking/crafting)
    if not string.find(message, "You receive loot:") then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Skipping non-loot message (probably crafting/cooking)")
        end
        return
    end

    -- Pattern for loot: "You receive loot: [Item Name]."
    -- Extract full item link. Modern clients color links by quality tag
    -- (|cnIQ2:) rather than hex (|cff1eff00), so accept anything up to the |H
    local itemLink = string.match(message, "(|c[^|]*|Hitem:.-|h%[.-%]|h|r)")
    local itemName = string.match(message, "|c[^|]*|Hitem:.-|h%[(.-)%]|h|r")

    if not itemLink or not itemName then
        return
    end

    -- Skip fishing lures and bait items
    if self:IsFishingLure(itemName) then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Skipping fishing lure: " .. itemName)
        end
        return
    end

    -- Check whether this loot came from a fishing loot window.
    -- currentLootIsFishing covers a window that is still open (manual looting),
    -- lastFishingLootTime covers messages arriving just after LOOT_CLOSED.
    local sinceFishingLoot = GetTime() - (self.lastFishingLootTime or 0)
    local windowOpen = self.currentLootIsFishing
        and (GetTime() - (self.lootWindowMarkedTime or 0)) < FISHING_LOOT_WINDOW_MAX
    local wasFishing = windowOpen or sinceFishingLoot < FISHING_LOOT_GRACE

    -- Last resort for clients without IsFishingLoot(): if no loot window event
    -- confirmed the source, fall back to channel-timing detection
    if not wasFishing and self:QueryFishingLoot() == nil and self:GuessFishingLoot() then
        wasFishing = true
        -- Track the fishing pole cast (since no loot window event fired)
        self:TrackFishingPoleCast()
        if self.debug then
            print("|cffff8800[CFC Debug]|r Heuristic fallback: credited to fishing (no IsFishingLoot on this client)")
        end
    end

    -- Debug output
    if self.debug then
        print("|cffff8800[CFC Debug]|r Found item: " .. itemName)
        print("|cffff8800[CFC Debug]|r Was fishing: " .. tostring(wasFishing))
        print("|cffff8800[CFC Debug]|r currentLootIsFishing: " .. tostring(self.currentLootIsFishing))
        if (self.lastFishingLootTime or 0) == 0 then
            print("|cffff8800[CFC Debug]|r Since fishing loot closed: n/a (no pending fishing loot)")
        else
            print(string.format("|cffff8800[CFC Debug]|r Since fishing loot closed: %.2fs (grace %.1fs)", sinceFishingLoot, FISHING_LOOT_GRACE))
        end
    end

    if wasFishing then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Recording catch from fishing")
            print("|cffff8800[CFC Debug]|r Item link: " .. tostring(itemLink))
        end
        self:RecordFishCatch(itemName, itemLink)
    else
        if self.debug then
            print("|cffff8800[CFC Debug]|r Skipping - not from fishing")
        end
    end
end

-- Record a fish catch
-- Items to never track as catches
local ignoredCatches = { "glowcap", "nutriment" }

function CFC:RecordFishCatch(itemName, itemLink)
    -- Skip ignored items entirely
    local nameLower = string.lower(itemName)
    for _, keyword in ipairs(ignoredCatches) do
        if string.find(nameLower, keyword) then
            if self.debug then
                print("|cffff8800[CFC Debug]|r Skipping ignored item: " .. itemName)
            end
            return
        end
    end

    local timestamp = time()
    local zone = GetRealZoneText() or "Unknown"
    local subzone = GetSubZoneText() or ""
    local position = self:GetPlayerPosition()

    -- Create catch record
    local catch = {
        itemName = itemName,
        timestamp = timestamp,
        zone = zone,
        subzone = subzone,
        x = position.x,
        y = position.y,
        date = date("%Y-%m-%d %H:%M:%S", timestamp),
    }

    -- Add to catches table
    table.insert(self.db.profile.catches, catch)

    -- Update statistics
    self.db.profile.statistics.totalCatches = self.db.profile.statistics.totalCatches + 1
    self.db.profile.statistics.sessionCatches = self.db.profile.statistics.sessionCatches + 1

    -- Check for rare fish and play sound
    if self.db.profile.settings.rareFishSound and itemLink then
        local itemID = tonumber(itemLink:match("item:(%d+)"))
        if itemID and CFC.CONSTANTS.RARE_FISH[itemID] then
            PlaySound(CFC.CONSTANTS.RARE_FISH_SOUND, "Master")
            if self.debug then
                print("|cffff8800[CFC Debug]|r Rare fish caught! Playing sound for: " .. CFC.CONSTANTS.RARE_FISH[itemID])
            end
        end
    end

    -- Update fish-specific data
    if not self.db.profile.fishData[itemName] then
        -- Get item info when first catching this item
        -- Use itemLink if available (more reliable), otherwise fall back to itemName
        local itemTexture = nil
        local itemType = nil
        local itemSubType = nil

        if itemLink then
            local _, _, _, _, _, iType, iSubType, _, _, texture = GetItemInfo(itemLink)
            itemTexture = texture
            itemType = iType
            itemSubType = iSubType
            if self.debug and texture then
                print("|cffff8800[CFC Debug]|r Got icon from itemLink: " .. tostring(texture))
                print("|cffff8800[CFC Debug]|r itemType: " .. tostring(itemType) .. ", itemSubType: " .. tostring(itemSubType))
            end
        end

        -- Fallback to itemName if itemLink didn't work
        if not itemTexture then
            local _, _, _, _, _, iType, iSubType, _, _, texture = GetItemInfo(itemName)
            itemTexture = texture
            itemType = iType
            itemSubType = iSubType
            if self.debug and texture then
                print("|cffff8800[CFC Debug]|r Got icon from itemName: " .. tostring(texture))
                print("|cffff8800[CFC Debug]|r itemType: " .. tostring(itemType) .. ", itemSubType: " .. tostring(itemSubType))
            end
        end

        self.db.profile.fishData[itemName] = {
            count = 0,
            firstCatch = timestamp,
            lastCatch = timestamp,
            locations = {},
            icon = itemTexture,  -- Cache the icon texture (may be nil if item not cached yet)
            itemType = itemType,  -- Cache item type for categorization
            itemSubType = itemSubType,  -- Cache item subtype for categorization
        }

        if self.debug then
            print("|cffff8800[CFC Debug]|r Created fishData for: " .. itemName .. ", icon: " .. tostring(itemTexture))
        end
    end

    local fishData = self.db.profile.fishData[itemName]
    fishData.count = fishData.count + 1
    fishData.lastCatch = timestamp

    -- Update cached icon and item type info if we don't have them yet
    if (not fishData.icon or not fishData.itemType) and itemLink then
        local _, _, _, _, _, iType, iSubType, _, _, itemTexture = GetItemInfo(itemLink)
        if itemTexture and not fishData.icon then
            fishData.icon = itemTexture
            if self.debug then
                print("|cffff8800[CFC Debug]|r Updated icon for " .. itemName .. ": " .. tostring(itemTexture))
            end
        end
        if iType and not fishData.itemType then
            fishData.itemType = iType
            fishData.itemSubType = iSubType
            if self.debug then
                print("|cffff8800[CFC Debug]|r Updated itemType for " .. itemName .. ": " .. tostring(iType) .. ", " .. tostring(iSubType))
            end
        end
    end

    -- Add location if not already recorded
    local locationKey = zone .. ":" .. subzone
    if not fishData.locations[locationKey] then
        fishData.locations[locationKey] = {
            zone = zone,
            subzone = subzone,
            count = 0,
        }
    end
    fishData.locations[locationKey].count = fishData.locations[locationKey].count + 1

    -- Print notification if setting is enabled
    if self.db.profile.settings.announceCatches then
        CFC:Print("|cff00ff00Classic Fishing Companion Announcements:|r Caught " .. itemName .. " in " .. zone)
    end

    -- Check for milestone notifications
    self:CheckMilestone(self.db.profile.statistics.totalCatches)

    -- Check goal progress
    self:CheckGoalProgress(itemName)

    -- Check catch and release
    self:CheckCatchAndRelease(itemName)

    -- Update UI if open
    if CFC.UpdateUI then
        CFC:UpdateUI()
    end

    -- Update HUD
    if CFC.HUD and CFC.HUD.Update then
        CFC.HUD:Update()
    end
end

-- Get player position
function CFC:GetPlayerPosition()
    local y, x = UnitPosition("player")
    return { x = x or 0, y = y or 0 }
end

-- Calculate fish per hour
function CFC:GetFishPerHour()
    local sessionTime = time() - self.db.profile.statistics.sessionStartTime

    if sessionTime <= 0 then
        return 0
    end

    local hours = sessionTime / 3600
    return self.db.profile.statistics.sessionCatches / hours
end

-- Get total fishing time in hours
function CFC:GetTotalFishingTime()
    local sessionTime = time() - self.db.profile.statistics.sessionStartTime
    local totalSeconds = self.db.profile.statistics.totalFishingTime + sessionTime
    return totalSeconds / 3600
end

-- Get item name with quality color
function CFC:GetColoredItemName(itemName)
    if not itemName then return "Unknown" end

    -- Try to get item info
    local _, _, quality = GetItemInfo(itemName)

    -- Default to common (white) if quality not found
    quality = quality or 1

    local colorCode = CFC.COLORS.QUALITY[quality] or CFC.COLORS.QUALITY[1]
    return colorCode .. itemName .. CFC.COLORS.RESET
end

-- Name used in chat announcements. Forever characters have a surname, and
-- GetUnitName(unit, true) returns "First Surname" when the client shows surnames.
function CFC:GetPlayerDisplayName()
    local name = GetUnitName and GetUnitName("player", true)
    if not name or name == "" then
        name = UnitName("player")
    end
    return name
end

-- Announce max fishing skill to chosen channel
function CFC:AnnounceMaxSkill(skillLevel)
    local enabled = self.db.profile.settings.maxSkillAnnounceEnabled
    local channel = self.db.profile.settings.maxSkillAnnounce

    -- Local notification (respects quiet mode)
    CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " " .. CFC.COLORS.TIP .. "Congratulations! You've reached maximum fishing skill (" .. skillLevel .. ")!" .. CFC.COLORS.RESET)
    RaidNotice_AddMessage(RaidWarningFrame, "MAX FISHING SKILL REACHED!", ChatTypeInfo["RAID_WARNING"], 5)
    PlaySound(SOUNDKIT.UI_PLAYER_LEVEL_UP or 888)

    -- Send to chat channel if enabled
    if enabled and channel then
        local playerName = CFC:GetPlayerDisplayName()
        local message = "[Classic Fishing Companion]: " .. playerName .. " has reached Fishing skill (" .. skillLevel .. ")!"

        self:SendAnnouncement(message, channel)
    end
end

-- Chat types an addon may send to from an event on Forever. SAY, YELL and
-- CHANNEL have needed a hardware event outside instances since 8.2.5, and
-- Forever 1.60.1 Beta 4 (2026-10-08 blue post) added EMOTE to that list.
-- Tested in game 2026-11-11 from a loot event: GUILD posts, SAY raises
-- ADDON_ACTION_BLOCKED, EMOTE is dropped silently. Announcements fire from
-- loot and skill events, so only GUILD and PARTY are offered.
local ANNOUNCE_CHANNELS = { PARTY = true, GUILD = true }

-- The global SendChatMessage is a deprecation fallback on Forever, only
-- defined while the loadDeprecationFallbacks CVar is on. Prefer the real API.
local function SendChat(message, channel)
    if C_ChatInfo and C_ChatInfo.SendChatMessage then
        C_ChatInfo.SendChatMessage(message, channel)
    elseif SendChatMessage then
        SendChatMessage(message, channel)
    end
end

-- Send a milestone/skill announcement to an allowed channel
function CFC:SendAnnouncement(message, channel)
    if not ANNOUNCE_CHANNELS[channel] then
        return
    end
    -- Midnight API: addon chat is blocked during encounters, M+ and PvP
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        return
    end
    if channel == "PARTY" and not IsInGroup() then
        return
    end
    if channel == "GUILD" and not IsInGuild() then
        return
    end
    SendChat(message, channel)
end

-- Debug: raw send for /cfc testannounce (skips SendAnnouncement's channel list)
function CFC:SendTestAnnouncement(channel, source)
    local text = channel == "EMOTE" and ("is testing Classic Fishing Companion announcements (" .. source .. ")")
        or ("[Classic Fishing Companion]: announcement test (" .. source .. ")")
    SendChat(text, channel)
    print("|cffff8800[CFC Debug]|r testannounce: sent " .. channel .. " from " .. source .. " - check chat for the message")
end

-- Check if a catch count hits a milestone and notify
function CFC:CheckMilestone(catchCount)
    for _, milestone in ipairs(CFC.CONSTANTS.MILESTONES) do
        if catchCount == milestone then
            local enabled = self.db.profile.settings.milestonesAnnounceEnabled
            local channel = self.db.profile.settings.milestonesAnnounce

            -- Show milestone notification
            local message = "Milestone reached: " .. milestone .. " fish caught!"
            CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " " .. CFC.COLORS.TIP .. message .. CFC.COLORS.RESET)

            -- Show raid warning style notification
            RaidNotice_AddMessage(RaidWarningFrame, message, ChatTypeInfo["RAID_WARNING"], 5)

            -- Play a sound (level up fanfare)
            PlaySound(888)

            -- Send to chat channel if enabled
            if enabled and channel then
                local playerName = CFC:GetPlayerDisplayName()
                local chatMessage = "[Classic Fishing Companion]: " .. playerName .. " has caught " .. milestone .. " fish!"

                self:SendAnnouncement(chatMessage, channel)
            end

            return true
        end
    end
    return false
end

-- Check if a catch contributes to active goals
function CFC:CheckGoalProgress(fishName)
    if not self.db.profile.goals then return end

    for _, goal in ipairs(self.db.profile.goals) do
        if goal.fishName == fishName then
            goal.sessionCatches = (goal.sessionCatches or 0) + 1

            if goal.sessionCatches == goal.targetCount then
                local message = "Goal completed: " .. goal.targetCount .. " " .. fishName .. "!"
                CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " " .. CFC.COLORS.TIP .. message .. CFC.COLORS.RESET)
                RaidNotice_AddMessage(RaidWarningFrame, message, ChatTypeInfo["RAID_WARNING"], 5)
                PlaySound(888)
            end

            break
        end
    end
end

-- Auto-delete fish on the release list
-- Catch and Release: track pending fish for keybind deletion
CFC.pendingRelease = nil
CFC.releaseCatchCount = 0

function CFC:CountReleaseFishInBags()
    local count = 0
    if not self.db.profile.releaseList then return 0 end
    for bag = 0, 4 do
        local numSlots = C_Container and C_Container.GetContainerNumSlots(bag) or GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local itemInfo = C_Container and C_Container.GetContainerItemInfo(bag, slot) or nil
            local itemName = nil
            if itemInfo then
                itemName = itemInfo.itemName or (itemInfo.hyperlink and string.match(itemInfo.hyperlink, "%[(.-)%]"))
            elseif not C_Container then
                local texture, itemCount, locked, quality, readable, lootable, link = GetContainerItemInfo(bag, slot)
                if link then
                    itemName = string.match(link, "%[(.-)%]")
                end
            end
            if itemName and self.db.profile.releaseList[itemName] then
                count = count + 1
            end
        end
    end
    return count
end

function CFC:CheckCatchAndRelease(fishName)
    if not self.db.profile.releaseList or not self.db.profile.releaseList[fishName] then return end

    -- Store for keybind pickup+delete
    self.pendingRelease = fishName
    self.releaseCatchCount = (self.releaseCatchCount or 0) + 1

    -- Show release notification on HUD only (no chat spam)
    if CFC.HUD and CFC.HUD.ShowReleaseNotification then
        CFC.HUD:ShowReleaseNotification(fishName)
    end
end

-- Called by the keybind (hardware event) - picks up and deletes the fish
function CFC:ReleaseFishKeybind()
    local fishName = self.pendingRelease
    if not fishName then
        CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " No fish pending release.")
        return
    end

    local GetNumSlots, GetItemLink, PickupItem

    if C_Container and type(C_Container.GetContainerNumSlots) == "function" then
        GetNumSlots = C_Container.GetContainerNumSlots
        GetItemLink = C_Container.GetContainerItemLink
        PickupItem = C_Container.PickupContainerItem
    elseif _G.GetContainerNumSlots then
        GetNumSlots = _G.GetContainerNumSlots
        GetItemLink = _G.GetContainerItemLink
        PickupItem = _G.PickupContainerItem
    else
        return
    end

    for bag = 0, 4 do
        local numSlots = GetNumSlots(bag)
        for slot = 1, numSlots do
            local link = GetItemLink(bag, slot)
            if link then
                local name = GetItemInfo(link)
                if name == fishName then
                    ClearCursor()
                    PickupItem(bag, slot)
                    DeleteCursorItem()
                    CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " Released: " .. fishName)
                    self.pendingRelease = nil
                    return
                end
            end
        end
    end

    -- Fish not found (maybe already deleted or used)
    print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " " .. fishName .. " not found in bags.")
    self.pendingRelease = nil
end

-- ========================================
-- GEAR SWAP SYSTEM
-- ========================================

-- Gear sets live in the game's Equipment Manager, which the server stores, so
-- they survive the Forever SavedVariables bug. The fishing set is any set named
-- "Fishing" (any case). Swapping out of fishing equips the normal set:
-- the set the player picked on the Gear Sets tab, or by default "CFC Normal",
-- which is saved from what they're wearing before each swap to fishing.
local DEFAULT_FISHING_SET_NAME = "Fishing"
local NORMAL_SET_NAME = "CFC Normal"
local FISHING_SET_ICON = "Interface\\Icons\\INV_Fishingpole_02"
local NORMAL_SET_ICON = "Interface\\Icons\\INV_Gauntlets_19"
local QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Equipment sets store icons as file IDs
local function IconFileID(path)
    return (GetFileIDFromPath and GetFileIDFromPath(path)) or path
end

CFC.NORMAL_SET_NAME = NORMAL_SET_NAME

-- First equipment set whose name passes matches(name)
local function FindEquipmentSet(matches)
    if not C_EquipmentSet or not C_EquipmentSet.GetEquipmentSetIDs then
        return nil
    end
    for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if name and matches(name) then
            return setID, name
        end
    end
    return nil
end

local function IsFishingSetName(name)
    return string.lower(string.match(name, "^%s*(.-)%s*$")) == "fishing"
end

-- Name of an item for chat and macros, from the item cache
local function GetItemName(itemID)
    return (C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)) or CFCCompat.GetItemInfo(itemID)
end

-- The set the player picked to swap back to, if it still exists
local function FindChosenNormalSet()
    local gearSets = CFC.db and CFC.db.profile and CFC.db.profile.gearSets
    local chosen = gearSets and gearSets.normalSetName
    if not chosen then
        return nil
    end
    return FindEquipmentSet(function(name) return name == chosen end)
end

-- True when swapping back uses "CFC Normal" (nothing picked, or the pick is gone)
function CFC:UsesAutoNormalSet()
    return FindChosenNormalSet() == nil
end

-- Pick the set to swap back to by name; nil goes back to "CFC Normal"
function CFC:SetNormalSetName(name)
    self.db.profile.gearSets.normalSetName = name
    if self.db.profile.settings.autoSwapCombatWeapons and self:IsFishingPoleEquipped() then
        self:UpdateCombatSwapMacro()
    end
end

-- Sets the player can pick to swap back to: every set except the fishing set
-- and "CFC Normal". Returns { { setID = ..., name = ..., icon = ... }, ... }
function CFC:GetNormalSetCandidates()
    local candidates = {}
    if not C_EquipmentSet or not C_EquipmentSet.GetEquipmentSetIDs then
        return candidates
    end
    for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
        local name, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if name and not IsFishingSetName(name) and name ~= NORMAL_SET_NAME then
            table.insert(candidates, { setID = setID, name = name, icon = icon })
        end
    end
    table.sort(candidates, function(a, b) return a.name < b.name end)
    return candidates
end

-- setName is "fishing" or "current" (the normal set). Returns setID, set name.
function CFC:GetEquipmentSetID(setName)
    if setName == "fishing" then
        return FindEquipmentSet(IsFishingSetName)
    end
    local setID, name = FindChosenNormalSet()
    if setID then
        return setID, name
    end
    return FindEquipmentSet(function(name) return name == NORMAL_SET_NAME end)
end

-- Items in a set, as { [slotID] = itemID }. Nil when the set doesn't exist.
function CFC:GetEquipmentSetItemIDs(setName)
    local setID = self:GetEquipmentSetID(setName)
    if not setID then
        return nil
    end
    local items = {}
    for slotID, itemID in pairs(C_EquipmentSet.GetItemIDs(setID) or {}) do
        if type(itemID) == "number" and itemID > 0 then
            items[slotID] = itemID
        end
    end
    return items
end

-- The Equipment Manager can be unavailable (API missing or turned off for the character)
function CFC:CanUseEquipmentSets()
    if not C_EquipmentSet or not C_EquipmentSet.UseEquipmentSet then
        print("|cffff0000Classic Fishing Companion:|r The Equipment Manager isn't available in this client.")
        return false
    end
    if C_EquipmentSet.CanUseEquipmentSets and not C_EquipmentSet.CanUseEquipmentSets() then
        print("|cffff0000Classic Fishing Companion:|r The Equipment Manager isn't available on this character.")
        return false
    end
    return true
end

-- Save what's equipped into a set, creating it when setID is nil. An existing
-- set keeps its icon unless it has none (or the question mark) or forceIcon is set.
local function SaveEquippedToSet(setID, name, icon, forceIcon)
    local iconID = IconFileID(icon)
    if setID then
        local _, currentIcon = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if forceIcon or not currentIcon or currentIcon == IconFileID(QUESTION_MARK_ICON) then
            C_EquipmentSet.SaveEquipmentSet(setID, iconID)
        else
            C_EquipmentSet.SaveEquipmentSet(setID)
        end
        return true
    end

    local maxSets = _G.MAX_EQUIPMENT_SETS_PER_PLAYER
    if maxSets and C_EquipmentSet.GetNumEquipmentSets() >= maxSets then
        print("|cffff0000Classic Fishing Companion:|r Your Equipment Manager is full (" .. maxSets .. " sets). Delete a set to make room for '" .. name .. "'.")
        return false
    end
    C_EquipmentSet.CreateEquipmentSet(name, iconID)
    return true
end

-- Save the equipped gear as the fishing set. Updates the player's "Fishing"
-- set if they have one, otherwise creates it.
function CFC:SaveFishingSet()
    if not self:CanUseEquipmentSets() then
        return false
    end

    local setID, name = self:GetEquipmentSetID("fishing")
    name = name or DEFAULT_FISHING_SET_NAME
    if not SaveEquippedToSet(setID, name, FISHING_SET_ICON) then
        return false
    end

    CFC:Print("|cff00ff00Classic Fishing Companion:|r Saved your equipped gear to the '" .. name .. "' equipment set.")
    if not self:IsFishingPoleEquipped() then
        CFC:Print("|cffffcc00Classic Fishing Companion:|r No fishing pole is equipped, so this set won't put one on.")
    end
    return true
end

-- Save the equipped gear as "CFC Normal". Skipped while wearing a fishing pole,
-- so the normal set never ends up holding fishing gear, and when the player
-- picked their own set to swap back to.
function CFC:SaveNormalSet()
    if self:IsFishingPoleEquipped() or not self:UsesAutoNormalSet() then
        return false
    end
    local setID = FindEquipmentSet(function(name) return name == NORMAL_SET_NAME end)
    if SaveEquippedToSet(setID, NORMAL_SET_NAME, NORMAL_SET_ICON, true) then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Saved equipped gear to '" .. NORMAL_SET_NAME .. "'")
        end
        return true
    end
    return false
end

-- Equip a Blizzard set. label is the word used in chat ("fishing" or "normal").
local function EquipSet(setID, label)
    if C_EquipmentSet.EquipmentSetContainsLockedItems and C_EquipmentSet.EquipmentSetContainsLockedItems(setID) then
        print("|cffff0000Classic Fishing Companion:|r Can't swap gear right now - an item in the set is locked.")
        return false
    end
    if C_EquipmentSet.UseEquipmentSet(setID) == false then
        print("|cffff0000Classic Fishing Companion:|r Couldn't equip your " .. label .. " gear.")
        return false
    end
    CFC:Print("|cff00ff00Classic Fishing Companion:|r Swapped to " .. label .. " gear!")
    return true
end

-- Swap only weapons (main hand and off-hand) to a gear set
-- This can be done during combat since weapons are swappable in combat
function CFC:SwapWeaponsOnly(setName)
    if self.debug then
        print("|cffff8800[CFC Debug]|r === Swapping weapons to " .. setName .. " set ===")
    end

    local gearSet = self:GetEquipmentSetItemIDs(setName)
    if not gearSet then
        if self.debug then
            print("|cffff0000[CFC Debug]|r Gear set '" .. setName .. "' not found")
        end
        return false
    end

    local swappedCount = 0
    local usedBagSlots = {}

    -- Only swap weapon slots (16 = main hand, 17 = off-hand)
    -- Process main hand first for dual-wield handling
    local weaponSlots = {16, 17}

    for _, slotID in ipairs(weaponSlots) do
        local targetItemID = gearSet[slotID]
        if targetItemID then
            local currentItemID = GetInventoryItemID("player", slotID)
            local itemName = GetItemName(targetItemID) or ("item " .. targetItemID)

            if currentItemID ~= targetItemID then
                local bag, slot = self:FindItemInBags(targetItemID, usedBagSlots)

                if bag and slot then
                    usedBagSlots[bag .. ":" .. slot] = true

                    if self.debug then
                        print("|cff00ff00[CFC Debug]|r   Equipping weapon: " .. itemName .. " to slot " .. slotID)
                    end

                    ClearCursor()
                    C_Container.PickupContainerItem(bag, slot)

                    local cursorType = GetCursorInfo()
                    if cursorType == "item" then
                        PickupInventoryItem(slotID)
                        ClearCursor()
                        swappedCount = swappedCount + 1
                    else
                        ClearCursor()
                        usedBagSlots[bag .. ":" .. slot] = nil
                    end
                else
                    if self.debug then
                        print("|cffff0000[CFC Debug]|r   Weapon not in bags: " .. itemName)
                    end
                end
            else
                if self.debug then
                    print("|cff00ff00[CFC Debug]|r   Weapon already equipped: " .. itemName)
                end
            end
        end
    end

    if self.debug then
        print("|cffff8800[CFC Debug]|r Weapon swap complete: " .. swappedCount .. " weapons swapped")
    end

    return swappedCount > 0
end

-- Find item in bags by item ID
-- Optional usedBagSlots table to skip already-used slots (for handling duplicate items like dual-wield)
function CFC:FindItemInBags(itemID, usedBagSlots)
    if self.debug then
        print("|cffff8800[CFC Debug]|r Searching bags for item ID: " .. itemID)
    end

    usedBagSlots = usedBagSlots or {}

    -- Determine which bag API to use with explicit checks
    local GetNumSlots, GetItemID

    -- Try C_Container API first (Classic Anniversary / Retail)
    if C_Container and type(C_Container.GetContainerNumSlots) == "function" then
        GetNumSlots = function(bag) return C_Container.GetContainerNumSlots(bag) end
        GetItemID = function(bag, slot)
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            return itemInfo and itemInfo.itemID
        end
        if self.debug then
            print("|cffff8800[CFC Debug]|r Using C_Container API (Classic Anniversary)")
        end
    -- Fallback to old global API (Classic Era)
    elseif _G.GetContainerNumSlots and type(_G.GetContainerNumSlots) == "function" then
        GetNumSlots = _G.GetContainerNumSlots
        GetItemID = _G.GetContainerItemID
        if self.debug then
            print("|cffff8800[CFC Debug]|r Using legacy bag API (Classic Era)")
        end
    else
        print("|cffff0000Classic Fishing Companion:|r Unable to access bag contents. Please try /reload or restart WoW.")
        if self.debug then
            print("|cffff0000[CFC Debug]|r C_Container exists: " .. tostring(C_Container ~= nil))
            if C_Container then
                print("|cffff0000[CFC Debug]|r C_Container.GetContainerNumSlots: " .. tostring(C_Container.GetContainerNumSlots ~= nil))
                print("|cffff0000[CFC Debug]|r C_Container.GetContainerItemInfo: " .. tostring(C_Container.GetContainerItemInfo ~= nil))
            end
            print("|cffff0000[CFC Debug]|r _G.GetContainerNumSlots: " .. tostring(_G.GetContainerNumSlots ~= nil))
        end
        return nil, nil
    end

    for b = CFC.CONSTANTS.BAGS.FIRST, CFC.CONSTANTS.BAGS.LAST do
        local numSlots = GetNumSlots(b) or 0
        if self.debug then
            print("|cffff8800[CFC Debug]|r   Checking bag " .. b .. " (" .. numSlots .. " slots)")
        end

        if numSlots > 0 then
            for s = 1, numSlots do
                local slotKey = b .. ":" .. s
                -- Skip slots that have already been used (for handling duplicate items)
                if not usedBagSlots[slotKey] then
                    local containerItemID = GetItemID(b, s)
                    if self.debug and containerItemID then
                        print("|cffff8800[CFC Debug]|r     Bag " .. b .. " Slot " .. s .. ": Item " .. containerItemID)
                    end
                    if containerItemID and containerItemID == itemID then
                        if self.debug then
                            print("|cff00ff00[CFC Debug]|r   ✓ Found item " .. itemID .. " in bag " .. b .. ", slot " .. s)
                        end
                        return b, s
                    end
                end
            end
        end
    end

    if self.debug then
        print("|cffff0000[CFC Debug]|r   ✗ Item " .. itemID .. " not found in any bag")
    end

    return nil, nil
end

-- Validate a gear set: check which items are available (equipped or in bags)
-- Returns: { setName = name, available = count, missing = count, total = count,
--            items = { [slotID] = { name, texture, quality, available } } }
function CFC:ValidateGearSet(setName)
    local result = { available = 0, missing = 0, total = 0, items = {} }
    local setID, blizzardName = self:GetEquipmentSetID(setName)
    result.setName = blizzardName
    if setID then
        result.icon = select(2, C_EquipmentSet.GetEquipmentSetInfo(setID))
    end
    local gearSet = self:GetEquipmentSetItemIDs(setName)
    if not gearSet then
        return result
    end

    for slotID, itemID in pairs(gearSet) do
        local itemName, _, quality, _, _, _, _, _, _, texture = CFCCompat.GetItemInfo(itemID)
        itemName = itemName or GetItemName(itemID) or ("Item " .. itemID)
        texture = texture or (C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID))

        result.total = result.total + 1
        local isAvailable = GetInventoryItemID("player", slotID) == itemID
            or self:FindItemInBags(itemID, {}) ~= nil
        if isAvailable then
            result.available = result.available + 1
        else
            result.missing = result.missing + 1
        end
        result.items[slotID] = {
            name = itemName,
            texture = texture,
            quality = quality or 1,
            available = isAvailable,
        }
    end
    return result
end

-- Swap between fishing gear and the "CFC Normal" set
function CFC:SwapGear()
    if self.debug then
        print("|cffff8800[CFC Debug]|r ===== GEAR SWAP INITIATED =====")
    end

    -- Check if in combat
    if InCombatLockdown() then
        print("|cffff0000Classic Fishing Companion:|r Cannot swap gear while in combat!")
        return false
    end

    -- Check if casting or channeling
    if UnitCastingInfo("player") or UnitChannelInfo("player") then
        print("|cffff0000Classic Fishing Companion:|r Cannot swap gear while casting!")
        return false
    end

    if not self:CanUseEquipmentSets() then
        return false
    end

    local fishingID = self:GetEquipmentSetID("fishing")
    if not fishingID then
        print("|cffff0000Classic Fishing Companion:|r No fishing equipment set found!")
        print("|cffffcc00Tip:|r Equip your fishing gear, then click Save Fishing Set in the Gear Sets tab (or type |cffff8800/cfc savefishing|r). A set named 'Fishing' in the game's Equipment Manager works too.")
        return false
    end

    -- A fishing pole in the main hand means we're in fishing gear
    if self:IsFishingPoleEquipped() then
        local normalID = self:GetEquipmentSetID("current")
        if not normalID then
            print("|cffff0000Classic Fishing Companion:|r No '" .. NORMAL_SET_NAME .. "' equipment set yet.")
            print("|cffffcc00Tip:|r Put your normal gear back on by hand this once. It's saved to '" .. NORMAL_SET_NAME .. "' every time you swap to fishing.")
            return false
        end
        return EquipSet(normalID, "normal")
    end

    -- Make sure the set's fishing pole can actually be equipped
    local poleID = self:GetEquipmentSetItemIDs("fishing")[16]
    if poleID and GetInventoryItemID("player", 16) ~= poleID and not self:FindItemInBags(poleID) then
        local poleName = GetItemName(poleID) or "Fishing Pole"
        print("|cffff0000Classic Fishing Companion:|r Cannot swap to fishing gear - " .. poleName .. " not found!")
        return false
    end

    self:SaveNormalSet()
    return EquipSet(fishingID, "fishing")
end

-- Update lure macro (TBC only - API restrictions)
function CFC:UpdateLureMacro()
    -- Check if lure is selected
    local selectedLureID = self.db and self.db.profile and self.db.profile.selectedLure
    if not selectedLureID then
        print("|cffff0000Classic Fishing Companion:|r No lure selected! Go to Lure tab to select one.")
        return false
    end

    local lure = CFC.LURES_BY_ID[selectedLureID]
    if not lure then
        print("|cffff0000Classic Fishing Companion:|r Unknown lure selected!")
        return false
    end

    -- CreateMacro takes an icon name or file ID, not a full path
    local lureIcon = lure.icon or CFCCompat.GetItemIcon(lure.id) or "INV_Misc_QuestionMark"

    -- Build macro text
    local macroText = "#showtooltip\n" .. CFC:GetLureUseMacro(lure)
    local macroName = "CFC_ApplyLure"

    -- Check if macro exists
    local macroIndex = GetMacroIndexByName(macroName)

    if macroIndex and macroIndex > 0 then
        -- Macro exists, try to update it
        local success, err = pcall(function()
            EditMacro(macroIndex, macroName, lureIcon, macroText)
        end)

        if success then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Macro updated with " .. lure.name .. "!")
            return true
        else
            print("|cffff0000Classic Fishing Companion:|r Failed to update macro (protected by Blizzard)")
            print("|cffffcc00→|r Please update the macro manually with the text from the box above")
            return false
        end
    else
        -- Macro doesn't exist, try to create it
        local success, err = pcall(function()
            CreateMacro(macroName, lureIcon, macroText, nil)
        end)

        if success then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Macro created with " .. lure.name .. "!")
            return true
        else
            print("|cffff0000Classic Fishing Companion:|r Failed to create macro (protected by Blizzard)")
            print("|cffffcc00→|r Please create the macro manually with the text from the box above")
            return false
        end
    end
end

-- Check if a fishing equipment set exists
function CFC:HasGearSets()
    return self:GetEquipmentSetID("fishing") ~= nil
end

-- Get current gear mode
function CFC:GetCurrentGearMode()
    if not self.db or not self.db.profile or not self.db.profile.gearSets then
        if self.debug then
            print("|cffff8800[CFC Debug]|r GetCurrentGearMode: No database, defaulting to 'current'")
        end
        return "current"
    end

    local mode = self.db.profile.gearSets.currentMode or "current"
    return mode
end

-- ========================================
-- DATA IMPORT/EXPORT SYSTEM
-- ========================================

-- Serialize a table to a string (recursive)
local function SerializeTable(tbl, indent)
    indent = indent or 0
    local result = "{\n"
    local indentStr = string.rep("  ", indent + 1)

    for key, value in pairs(tbl) do
        -- Format the key
        local keyStr
        if type(key) == "string" then
            keyStr = string.format('[%q]', key)
        else
            keyStr = "[" .. tostring(key) .. "]"
        end

        -- Format the value
        local valueStr
        if type(value) == "table" then
            valueStr = SerializeTable(value, indent + 1)
        elseif type(value) == "string" then
            valueStr = string.format("%q", value)
        elseif type(value) == "boolean" then
            valueStr = tostring(value)
        elseif type(value) == "number" then
            valueStr = tostring(value)
        else
            valueStr = "nil"
        end

        result = result .. indentStr .. keyStr .. " = " .. valueStr .. ",\n"
    end

    result = result .. string.rep("  ", indent) .. "}"
    return result
end

-- Export all fishing data to a string
function CFC:ExportData()
    if not self.db or not self.db.profile then
        print("|cffff0000Classic Fishing Companion:|r No data to export!")
        return
    end

    -- Create export data structure (only fishing-related data)
    local exportData = {
        version = CFC.VERSION,
        catches = self.db.profile.catches,
        fishData = self.db.profile.fishData,
        statistics = self.db.profile.statistics,
        sessions = self.db.profile.sessions,
        buffUsage = self.db.profile.buffUsage,
        skillLevels = self.db.profile.skillLevels,
        poleUsage = self.db.profile.poleUsage,
    }

    -- Serialize to string
    local serialized = "return " .. SerializeTable(exportData)

    -- Show export dialog using the custom UI
    if CFC.UI and CFC.UI.ShowExportDialog then
        CFC.UI:ShowExportDialog(serialized)
    else
        print("|cffff0000Classic Fishing Companion:|r Export dialog not available!")
    end

    CFC:Print("|cff00ff00Classic Fishing Companion:|r Data exported successfully!")
end

-- Purge a specific item from the database
function CFC:PurgeItem(itemName)
    if not itemName or itemName == "" then
        print("|cffff0000Classic Fishing Companion:|r No item name provided!")
        return false
    end

    local removedCount = 0
    local foundInFishData = false
    local foundInPoleUsage = false
    local foundInLureUsage = false
    local itemNameLower = string.lower(itemName)

    -- Remove from catches array (case-insensitive)
    local newCatches = {}
    for _, catch in ipairs(self.db.profile.catches) do
        if string.lower(catch.itemName) ~= itemNameLower then
            table.insert(newCatches, catch)
        else
            removedCount = removedCount + 1
        end
    end
    self.db.profile.catches = newCatches

    -- Remove from fishData (case-insensitive)
    for key, _ in pairs(self.db.profile.fishData) do
        if string.lower(key) == itemNameLower then
            self.db.profile.fishData[key] = nil
            foundInFishData = true
            break
        end
    end

    -- Remove from poleUsage (case-insensitive)
    for key, _ in pairs(self.db.profile.poleUsage) do
        if string.lower(key) == itemNameLower then
            self.db.profile.poleUsage[key] = nil
            foundInPoleUsage = true
            break
        end
    end

    -- Remove from buffUsage (lures/buffs used) (case-insensitive)
    if self.db.profile.buffUsage then
        for key, _ in pairs(self.db.profile.buffUsage) do
            if string.lower(key) == itemNameLower then
                self.db.profile.buffUsage[key] = nil
                foundInLureUsage = true
                break
            end
        end
    end

    -- Update total catches count
    if removedCount > 0 then
        self.db.profile.statistics.totalCatches = math.max(0, self.db.profile.statistics.totalCatches - removedCount)
    end

    -- Update UI if open
    if self.UpdateUI then
        self:UpdateUI()
    end

    -- Update HUD
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end

    if removedCount > 0 or foundInFishData or foundInPoleUsage or foundInLureUsage then
        local message = "|cff00ff00Classic Fishing Companion:|r Removed '" .. itemName .. "' from database"
        if removedCount > 0 then
            message = message .. " (" .. removedCount .. " catches)"
        end
        if foundInPoleUsage then
            message = message .. " (pole usage)"
        end
        if foundInLureUsage then
            message = message .. " (lure usage)"
        end
        CFC:Print(message)
        return true
    else
        CFC:Print("|cffffcc00Classic Fishing Companion:|r Item '" .. itemName .. "' not found in database")
        return false
    end
end

-- Recalculate stored totals from the catch history.
-- The catches array is the source of truth: it is only ever appended to,
-- filtered by PurgeItem, or cleared wholesale, so counts derived from it are
-- authoritative. Repairs totals that drifted from miscounted catches.
function CFC:RecalculateTotals()
    if not self.db or not self.db.profile then
        return false
    end

    local catches = self.db.profile.catches or {}
    local stats = self.db.profile.statistics

    -- Recount total catches
    local oldTotal = stats.totalCatches or 0
    local newTotal = #catches
    stats.totalCatches = newTotal

    -- Recount per-item totals from the same source
    local tally = {}
    for _, catch in ipairs(catches) do
        if catch.itemName then
            tally[catch.itemName] = (tally[catch.itemName] or 0) + 1
        end
    end

    local itemsFixed, orphaned = 0, 0
    for itemName, data in pairs(self.db.profile.fishData or {}) do
        local counted = tally[itemName] or 0
        if data.count ~= counted then
            data.count = counted
            itemsFixed = itemsFixed + 1
        end
        if counted == 0 then
            orphaned = orphaned + 1
        end
    end

    -- Update UI if open
    if self.UpdateUI then
        self:UpdateUI()
    end

    -- Update HUD
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end

    if oldTotal == newTotal and itemsFixed == 0 then
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Totals already match catch history (" .. newTotal .. " catches). Nothing to fix.")
    else
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Totals recalculated: " ..
            oldTotal .. " -> " .. newTotal .. " catches" ..
            (itemsFixed > 0 and (", " .. itemsFixed .. " item count(s) corrected") or ""))
    end

    if orphaned > 0 then
        CFC:Print("|cffffcc00Classic Fishing Companion:|r " .. orphaned ..
            " item(s) have no remaining catches. Use Purge Item to remove them from your lists.")
    end

    return true
end

-- Import fishing data from a string
function CFC:ImportData(importString)
    if not importString or importString == "" then
        print("|cffff0000Classic Fishing Companion:|r Import failed - no data provided!")
        return
    end

    -- Try to deserialize the data
    local loadFunc, loadError = loadstring(importString)

    if not loadFunc then
        print("|cffff0000Classic Fishing Companion:|r Import failed - invalid data format!")
        print("|cffff0000Error:|r " .. tostring(loadError))
        return
    end

    -- Execute the function to get the data
    local success, importData = pcall(loadFunc)

    if not success or type(importData) ~= "table" then
        print("|cffff0000Classic Fishing Companion:|r Import failed - could not load data!")
        return
    end

    -- Validate version (optional, just for info)
    if importData.version then
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Importing data from version " .. importData.version)
    end

    -- Import the data
    if importData.catches then
        self.db.profile.catches = importData.catches
    end

    if importData.fishData then
        self.db.profile.fishData = importData.fishData
    end

    if importData.statistics then
        -- Preserve current session info but import totals
        local currentSessionCatches = self.db.profile.statistics.sessionCatches
        local currentSessionStart = self.db.profile.statistics.sessionStartTime

        self.db.profile.statistics = importData.statistics

        -- Restore current session info
        self.db.profile.statistics.sessionCatches = currentSessionCatches
        self.db.profile.statistics.sessionStartTime = currentSessionStart
    end

    if importData.sessions then
        self.db.profile.sessions = importData.sessions
    end

    if importData.buffUsage then
        self.db.profile.buffUsage = importData.buffUsage
    end

    if importData.skillLevels then
        self.db.profile.skillLevels = importData.skillLevels
    end

    if importData.poleUsage then
        self.db.profile.poleUsage = importData.poleUsage
    end

    CFC:Print("|cff00ff00Classic Fishing Companion:|r Data imported successfully!")

    -- Update UI if open
    if self.UpdateUI then
        self:UpdateUI()
    end

    -- Update HUD
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end
end

-- Create an internal backup of fishing data
function CFC:CreateBackup()
    if not self.db or not self.db.profile then
        if self.debug then
            print("|cffff8800[CFC Debug]|r Cannot create backup - no data")
        end
        return false
    end

    -- Create backup snapshot (deep copy of fishing data only)
    local backupData = {
        version = CFC.VERSION,
        timestamp = time(),
        catches = self:DeepCopy(self.db.profile.catches),
        fishData = self:DeepCopy(self.db.profile.fishData),
        statistics = self:DeepCopy(self.db.profile.statistics),
        sessions = self:DeepCopy(self.db.profile.sessions),
        buffUsage = self:DeepCopy(self.db.profile.buffUsage),
        skillLevels = self:DeepCopy(self.db.profile.skillLevels),
        poleUsage = self:DeepCopy(self.db.profile.poleUsage),
    }

    -- Store backup
    self.db.profile.backup.data = backupData

    -- Update last backup timestamp (real-world time)
    self.db.profile.backup.lastBackupTime = time()

    if self.debug then
        print("|cffff8800[CFC Debug]|r Backup created successfully at " .. date("%Y-%m-%d %H:%M:%S", backupData.timestamp))
    end

    return true
end

-- Restore fishing data from internal backup
function CFC:RestoreFromBackup()
    if not self.db or not self.db.profile or not self.db.profile.backup.data then
        print("|cffff0000Classic Fishing Companion:|r No backup data available to restore!")
        return false
    end

    local backupData = self.db.profile.backup.data

    -- Restore fishing data from backup
    if backupData.catches then
        self.db.profile.catches = self:DeepCopy(backupData.catches)
    end

    if backupData.fishData then
        self.db.profile.fishData = self:DeepCopy(backupData.fishData)
    end

    if backupData.statistics then
        -- Preserve session data, restore everything else
        local sessionCatches = self.db.profile.statistics.sessionCatches
        local sessionStartTime = self.db.profile.statistics.sessionStartTime

        self.db.profile.statistics = self:DeepCopy(backupData.statistics)

        -- Restore current session data
        self.db.profile.statistics.sessionCatches = sessionCatches
        self.db.profile.statistics.sessionStartTime = sessionStartTime
    end

    if backupData.sessions then
        self.db.profile.sessions = self:DeepCopy(backupData.sessions)
    end

    if backupData.buffUsage then
        self.db.profile.buffUsage = self:DeepCopy(backupData.buffUsage)
    end

    if backupData.skillLevels then
        self.db.profile.skillLevels = self:DeepCopy(backupData.skillLevels)
    end

    if backupData.poleUsage then
        self.db.profile.poleUsage = self:DeepCopy(backupData.poleUsage)
    end

    local backupDate = date("%Y-%m-%d %H:%M:%S", backupData.timestamp)
    CFC:Print("|cff00ff00Classic Fishing Companion:|r Data restored from backup created on " .. backupDate)

    -- Update UI if open
    if self.UpdateUI then
        self:UpdateUI()
    end

    -- Update HUD
    if self.HUD and self.HUD.Update then
        self.HUD:Update()
    end

    return true
end

-- Deep copy helper function
function CFC:DeepCopy(original)
    if type(original) ~= "table" then
        return original
    end

    local copy = {}
    for key, value in pairs(original) do
        if type(value) == "table" then
            copy[key] = self:DeepCopy(value)
        else
            copy[key] = value
        end
    end

    return copy
end

-- Slash command handler
SLASH_CFC1 = "/cfc"
SLASH_CFC2 = "/fishingcompanion"
SlashCmdList["CFC"] = function(msg)
    msg = string.lower(msg or "")

    if msg == "reset" then
        if CFC.db and CFC.db.profile then
            CFC.db.profile.catches = {}
            CFC.db.profile.fishData = {}
            CFC.db.profile.statistics.totalCatches = 0
            CFC.db.profile.statistics.sessionCatches = 0
            CFC:Print("|cff00ff00Classic Fishing Companion:|r All data has been reset.")
        end
    elseif msg == "recalc" or msg == "recalculate" then
        CFC:RecalculateTotals()
    elseif msg == "stats" then
        CFC:PrintStats()
    elseif msg == "debug" then
        CFC.debug = not CFC.debug
        if CFC.debug then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Debug mode |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Debug mode |cffff0000disabled|r")
        end
    elseif msg:match("^testannounce") then
        -- Debug only: send a test line from addon code one second later, with
        -- no key press behind it, the same way a milestone announcement fires.
        -- Bypasses SendAnnouncement's channel list so blocked channels can be checked.
        -- Add "loot" to send inside the next loot event instead (what milestones do).
        local channel = string.upper(msg:match("^testannounce%s+(%a+)") or "")
        local onLoot = msg:match("^testannounce%s+%a+%s+loot") ~= nil
        if not CFC.debug then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Turn on |cffffd100/cfc debug|r first.")
        elseif channel ~= "SAY" and channel ~= "EMOTE" and channel ~= "GUILD" and channel ~= "PARTY" then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Usage: /cfc testannounce say|emote|guild|party [loot]")
        elseif onLoot then
            CFC.testAnnounceOnLoot = channel
            CFC:Print("|cff00ff00Classic Fishing Companion:|r " .. channel .. " test armed - it sends when you next loot something.")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Sending a " .. channel .. " test in 1 second...")
            C_Timer.After(1, function()
                CFC:SendTestAnnouncement(channel, "timer")
            end)
        end
    elseif msg == "savefishing" then
        if CFC.debug then
            print("|cffff8800[CFC Debug]|r Slash command: savefishing")
        end
        CFC:SaveFishingSet()
    elseif msg == "savecombat" then
        -- Legacy command - inform user about the change
        CFC:Print("|cffffcc00Classic Fishing Companion:|r The savecombat command has been removed.")
        CFC:Print("|cffffcc00Info:|r Your normal gear is saved to the '" .. CFC.NORMAL_SET_NAME .. "' equipment set when you swap to fishing gear.")
    elseif msg == "swap" or msg == "gear" then
        if CFC.debug then
            print("|cffff8800[CFC Debug]|r Slash command: swap/gear")
        end
        CFC:SwapGear()
    elseif msg == "minimap" then
        print("|cff00ff00[CFC Debug]|r CFC.Minimap exists: " .. tostring(CFC.Minimap ~= nil))
        print("|cff00ff00[CFC Debug]|r CFC.minimapButton exists: " .. tostring(CFC.minimapButton ~= nil))

        if CFC.Minimap and CFC.Minimap.ToggleButton then
            CFC.Minimap:ToggleButton()
        elseif CFC.minimapButton then
            -- Try to toggle directly
            if CFC.minimapButton:IsShown() then
                CFC.minimapButton:Hide()
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimap button hidden.")
            else
                CFC.minimapButton:Show()
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimap button shown.")
            end
        else
            print("|cffff0000Classic Fishing Companion:|r Minimap module not loaded or button not created.")
            print("|cffff0000[CFC Debug]|r Try /reload to reinitialize the addon.")
        end
    elseif msg == "testsound" then
        PlaySound(CFC.CONSTANTS.RARE_FISH_SOUND, "Master")
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Playing rare fish sound (ID: " .. CFC.CONSTANTS.RARE_FISH_SOUND .. ")")
    elseif msg == "testmilestone" then
        local message = "Milestone reached: 1000 fish caught!"
        CFC:Print(CFC.COLORS.SUCCESS .. "Classic Fishing Companion:" .. CFC.COLORS.RESET .. " " .. CFC.COLORS.TIP .. message .. CFC.COLORS.RESET)
        RaidNotice_AddMessage(RaidWarningFrame, message, ChatTypeInfo["RAID_WARNING"], 5)
        PlaySound(888)
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Testing milestone notification (sound ID: 888)")
    elseif msg == "hud" then
        if CFC.HUD and CFC.HUD.ToggleShow then
            local swapBlocked = false
            -- Auto-swap gear if enabled
            if CFC.db.profile.settings.autoSwapOnHUD then
                if CFC:HasGearSets() then
                    local hudCurrentlyShown = CFC.db.profile.hud.show
                    local currentMode = CFC:GetCurrentGearMode()

                    if hudCurrentlyShown then
                        if currentMode ~= "current" and CFC.SwapGear then
                            if CFC:SwapGear() == false then
                                swapBlocked = true
                            end
                        end
                    else
                        if currentMode ~= "fishing" and CFC.SwapGear then
                            if CFC:SwapGear() == false then
                                swapBlocked = true
                            end
                        end
                    end
                else
                    CFC:Print("|cffff8800[CFC]|r Auto-swap enabled but no fishing equipment set found. Save one in the Gear Sets tab.")
                end
            end
            if not swapBlocked then
                CFC.HUD:ToggleShow()
            end
        else
            print("|cff00ff00Classic Fishing Companion:|r HUD module not loaded.")
        end
    else
        if CFC.ToggleUI then
            CFC:ToggleUI()
        end
    end
end

-- Print statistics to chat
function CFC:PrintStats()
    local fph = self:GetFishPerHour()
    local totalTime = self:GetTotalFishingTime()

    CFC:Print("|cff00ff00=== Classic Fishing Companion Statistics ===|r")
    CFC:Print("|cffffcc00Total Catches:|r " .. self.db.profile.statistics.totalCatches)
    CFC:Print("|cffffcc00Session Catches:|r " .. self.db.profile.statistics.sessionCatches)
    CFC:Print("|cffffcc00Fish Per Hour:|r " .. string.format("%.1f", fph))
    CFC:Print("|cffffcc00Total Fishing Time:|r " .. string.format("%.1f hours", totalTime))
    CFC:Print("|cffffcc00Unique Fish Types:|r " .. self:GetUniqueFishCount())
end

-- Get count of unique fish types
function CFC:GetUniqueFishCount()
    local count = 0
    for _ in pairs(self.db.profile.fishData) do
        count = count + 1
    end
    return count
end

-- Refresh fish icons by scanning bags
function CFC:RefreshFishIcons()
    CFC:Print("|cff00ff00Classic Fishing Companion:|r Scanning bags for fish icons...")

    local iconsFound = 0
    local iconsUpdated = 0

    -- Determine which bag API to use
    local GetNumSlots, GetItemLink, GetItemInfo_Bag

    -- Try C_Container API first (Anniversary Classic)
    if C_Container and C_Container.GetContainerNumSlots then
        GetNumSlots = function(bag) return C_Container.GetContainerNumSlots(bag) end
        GetItemLink = function(bag, slot) return C_Container.GetContainerItemLink(bag, slot) end
        GetItemInfo_Bag = function(bag, slot)
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            return itemInfo and itemInfo.iconFileID
        end
    -- Fallback to old API (Classic Era)
    elseif GetContainerNumSlots then
        GetNumSlots = GetContainerNumSlots
        GetItemLink = GetContainerItemLink
        GetItemInfo_Bag = function(bag, slot)
            local texture = GetContainerItemInfo(bag, slot)
            return texture
        end
    else
        print("|cffff0000Classic Fishing Companion:|r Error: Bag API not available!")
        return
    end

    -- Scan all bags
    for bag = 0, 4 do
        local numSlots = GetNumSlots(bag) or 0

        for slot = 1, numSlots do
            local itemLink = GetItemLink(bag, slot)

            if itemLink then
                local itemName = GetItemInfo(itemLink)

                -- Check if this item is in our fish database
                if itemName and self.db.profile.fishData[itemName] then
                    -- Get the icon from the bag
                    local iconTexture = GetItemInfo_Bag(bag, slot)

                    if iconTexture then
                        -- Update the cached icon
                        local oldIcon = self.db.profile.fishData[itemName].icon
                        self.db.profile.fishData[itemName].icon = iconTexture
                        iconsFound = iconsFound + 1

                        if not oldIcon or oldIcon == "Interface\\Icons\\INV_Misc_Fish_02" then
                            iconsUpdated = iconsUpdated + 1
                        end

                        if self.debug then
                            print("|cffff8800[CFC Debug]|r Updated icon for: " .. itemName .. " -> " .. tostring(iconTexture))
                        end
                    end
                end
            end
        end
    end

    -- Update the UI if open
    if CFC.UI and CFC.UI.UpdateFishList then
        CFC.UI:UpdateFishList()
    end

    if iconsUpdated > 0 then
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Found " .. iconsFound .. " fish in bags, updated " .. iconsUpdated .. " icons!")
    else
        CFC:Print("|cffffcc00Classic Fishing Companion:|r Found " .. iconsFound .. " fish in bags (all already had icons cached).")
    end
end

-- Background icon refresh (silent, runs every 5 minutes)
function CFC:RefreshFishIconsBackground()
    if not self.db or not self.db.profile or not self.db.profile.fishData then
        return
    end

    local iconsUpdated = 0

    -- Determine which bag API to use
    local GetNumSlots, GetItemLink, GetItemInfo_Bag

    -- Try C_Container API first (Anniversary Classic)
    if C_Container and C_Container.GetContainerNumSlots then
        GetNumSlots = function(bag) return C_Container.GetContainerNumSlots(bag) end
        GetItemLink = function(bag, slot) return C_Container.GetContainerItemLink(bag, slot) end
        GetItemInfo_Bag = function(bag, slot)
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            return itemInfo and itemInfo.iconFileID
        end
    -- Fallback to old API (Classic Era)
    elseif GetContainerNumSlots then
        GetNumSlots = GetContainerNumSlots
        GetItemLink = GetContainerItemLink
        GetItemInfo_Bag = function(bag, slot)
            local texture = GetContainerItemInfo(bag, slot)
            return texture
        end
    else
        return -- No bag API available
    end

    -- Scan all bags silently
    for bag = 0, 4 do
        local numSlots = GetNumSlots(bag) or 0

        for slot = 1, numSlots do
            local itemLink = GetItemLink(bag, slot)

            if itemLink then
                local itemName = GetItemInfo(itemLink)

                -- Check if this item is in our fish database and needs icon update
                if itemName and self.db.profile.fishData[itemName] then
                    local fishData = self.db.profile.fishData[itemName]

                    -- Only update if icon is missing or is the default
                    if not fishData.icon or fishData.icon == "Interface\\Icons\\INV_Misc_Fish_02" then
                        local iconTexture = GetItemInfo_Bag(bag, slot)

                        if iconTexture then
                            fishData.icon = iconTexture
                            iconsUpdated = iconsUpdated + 1

                            if self.debug then
                                print("|cffff8800[CFC Debug]|r Background refresh: Updated icon for " .. itemName)
                            end
                        end
                    end
                end
            end
        end
    end

    -- Update UI if open (silent refresh)
    if CFC.UI and CFC.UI.UpdateFishList and iconsUpdated > 0 then
        CFC.UI:UpdateFishList()
    end
end

-- Schedule background icon refresh
function CFC:ScheduleBackgroundIconRefresh()
    -- Run first refresh after 60 seconds (gives WoW time to cache items)
    C_Timer.After(60, function()
        self:RefreshFishIconsBackground()

        -- Then schedule recurring refresh every 5 minutes (300 seconds)
        C_Timer.NewTicker(300, function()
            self:RefreshFishIconsBackground()
        end)
    end)
end

-- ========================================
-- EASY CAST SYSTEM
-- Double right-click to cast fishing
-- ========================================

local EASYCAST_BUTTON_NAME = "CFCEasyCastButton"
local EASYCAST_LURE_BUTTON_NAME = "CFCEasyCastLureButton"
local EASYCAST_DOUBLE_CLICK_WINDOW = 0.4  -- Max time between clicks
local EASYCAST_MAX_TAP_DURATION = 0.2     -- Max hold time to count as a "tap" (not camera movement)
local EASYCAST_KEY_BUTTON_NAME = "CFCEasyCastKeyButton"
local EASYCAST_KEY_REFRESH = 0.2          -- Seconds between Easy Cast key state checks

-- Track state
CFC.easyCastBindingActive = false
CFC.easyCastBindingSetTime = 0
CFC.easyCastMouseDownTime = 0  -- When right mouse button was pressed
CFC.easyCastLastAction = nil   -- "fishing" or "lure" - tracks what the binding will do
CFC.easyCastLootClosedTime = 0 -- When loot window was last closed (for quick re-cast)

-- Get the fishing spell name (localized)
function CFC:GetFishingSpellName()
    -- Try to find by icon first (most reliable across locales)
    for i = 1, 500 do
        local name, _, icon = GetSpellInfo(i)
        if icon and string.find(icon, "Trade_Fishing") then
            return name
        end
    end
    -- Fallback to English name
    return "Fishing"
end

-- Check if cursor is over the fishing bobber
function CFC:IsOnFishingBobber()
    if GameTooltip:IsShown() then
        local tooltipText = GameTooltipTextLeft1:GetText()
        if tooltipText then
            -- Check for common bobber names (localized)
            local bobberNames = {"Fishing Bobber", "Bobber", "Schwimmer", "Bouchon", "Flotador"}
            for _, name in ipairs(bobberNames) do
                if string.find(tooltipText, name) then
                    return true
                end
            end
        end
    end
    return false
end

-- Check if cursor is over the minimap button
function CFC:IsOnMinimapButton()
    if GameTooltip:IsShown() then
        local tooltipText = GameTooltipTextLeft1:GetText()
        if tooltipText and string.find(tooltipText, "Classic Fishing") then
            return true
        end
    end
    return false
end

-- Check if cursor is over any interactable UI element
function CFC:IsOverUIElement()
    -- GetMouseFocus may not exist in Classic Era, use GetMouseFoci or fallback
    local focusFrame = nil
    if GetMouseFoci then
        local frames = GetMouseFoci()
        if frames and frames[1] then
            focusFrame = frames[1]
        end
    elseif GetMouseFocus then
        focusFrame = GetMouseFocus()
    end

    if focusFrame then
        local name = focusFrame:GetName() or ""
        -- Allow clicks on WorldFrame (the 3D world)
        if focusFrame == WorldFrame then
            return false
        end
        -- Block if over any named frame (UI element)
        if name ~= "" then
            return true
        end
    end
    return false
end

-- Create the secure action button for casting
function CFC:CreateEasyCastButton()
    if _G[EASYCAST_BUTTON_NAME] then
        return _G[EASYCAST_BUTTON_NAME]
    end

    local btn = CreateFrame("Button", EASYCAST_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    btn:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    btn:SetSize(1, 1)
    btn:SetFrameStrata("LOW")
    btn:EnableMouse(false)
    btn:RegisterForClicks("AnyDown")
    btn:Show()

    -- Set up to cast fishing
    local fishingName = self:GetFishingSpellName()
    btn:SetAttribute("type", "spell")
    btn:SetAttribute("spell", fishingName)

    -- After the button is clicked (fishing cast), clear the binding
    btn:SetScript("PostClick", function()
        if not InCombatLockdown() then
            ClearOverrideBindings(btn)
        end
        CFC.easyCastBindingActive = false
        CFC.easyCastBindingSetTime = 0
        CFC.easyCastLastAction = nil
        if CFC.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast: Fishing cast, binding cleared")
        end
    end)

    return btn
end

-- Create the secure action button for applying lures
function CFC:CreateEasyCastLureButton()
    if _G[EASYCAST_LURE_BUTTON_NAME] then
        return _G[EASYCAST_LURE_BUTTON_NAME]
    end

    local btn = CreateFrame("Button", EASYCAST_LURE_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    btn:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    btn:SetSize(1, 1)
    btn:SetFrameStrata("LOW")
    btn:EnableMouse(false)
    btn:RegisterForClicks("AnyDown")
    btn:Show()

    -- Set up as macro type (will be updated with lure macro)
    btn:SetAttribute("type", "macro")
    btn:SetAttribute("macrotext", "")  -- Will be set dynamically

    -- After the button is clicked (lure applied), clear the binding
    btn:SetScript("PostClick", function()
        if not InCombatLockdown() then
            ClearOverrideBindings(btn)
        end
        CFC.easyCastBindingActive = false
        CFC.easyCastBindingSetTime = 0
        CFC.easyCastLastAction = nil
        if CFC.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast: Lure applied, binding cleared")
        end
    end)

    return btn
end

-- Check if player has an active fishing lure
function CFC:HasActiveLure()
    local hasMainHandEnchant = GetWeaponEnchantInfo()
    return hasMainHandEnchant
end

-- Check if lure should be auto-applied
-- Returns: true if lure needed, false if should cast fishing
function CFC:ShouldApplyLure()
    -- If already have a lure active, don't apply another
    if self:HasActiveLure() then
        return false
    end

    -- Check if a lure is selected in settings
    local selectedLureID = self.db and self.db.profile and self.db.profile.selectedLure
    if not selectedLureID then
        return false  -- No lure selected, just cast fishing
    end

    local lure = CFC.LURES_BY_ID[selectedLureID]
    if not lure then
        return false
    end

    -- Check the lure can go on (in bags, or the hat worn and off cooldown)
    local ready, reason = self:IsLureReady(lure)
    if not ready then
        -- The hat's cooldown matches its lure, so it's ready again soon: stay quiet
        if reason ~= "cooldown" then
            local now = GetTime()
            if now - (self.lastNoLureWarningTime or 0) >= 600 then
                local why = reason == "notworn" and ("You're not wearing your " .. lure.name) or ("Out of " .. lure.name)
                print("|cffff0000Classic Fishing Companion:|r " .. why .. "! Casting without a lure.")
                self.lastNoLureWarningTime = now
            end
        end
        return false  -- Just cast fishing
    end

    -- All conditions met - should apply lure
    return true
end

-- Get the selected lure (an entry of CFC.LURES)
function CFC:GetSelectedLure()
    local selectedLureID = self.db and self.db.profile and self.db.profile.selectedLure
    return selectedLureID and CFC.LURES_BY_ID[selectedLureID] or nil
end

-- Clear the Easy Cast binding (both fishing and lure buttons)
function CFC:ClearEasyCastBinding()
    if not InCombatLockdown() then
        local fishBtn = _G[EASYCAST_BUTTON_NAME]
        if fishBtn then
            ClearOverrideBindings(fishBtn)
        end
        local lureBtn = _G[EASYCAST_LURE_BUTTON_NAME]
        if lureBtn then
            ClearOverrideBindings(lureBtn)
        end
    end
    self.easyCastBindingActive = false
    self.easyCastBindingSetTime = 0
    self.easyCastLastAction = nil
    self.easyCastMouseDownTime = 0
end

-- Set up binding for fishing cast
function CFC:SetupEasyCastFishingBinding()
    if InCombatLockdown() then
        return false
    end

    local btn = _G[EASYCAST_BUTTON_NAME]
    if not btn then
        btn = self:CreateEasyCastButton()
    end

    if btn then
        -- Update the spell name
        local fishingName = self:GetFishingSpellName()
        btn:SetAttribute("spell", fishingName)

        -- Set override binding - this redirects BUTTON2 (right-click) to our secure button
        SetOverrideBindingClick(btn, true, "BUTTON2", EASYCAST_BUTTON_NAME)
        self.easyCastBindingActive = true
        self.easyCastBindingSetTime = GetTime()
        self.easyCastLastAction = "fishing"

        if self.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast: Binding SET - next right-click will CAST " .. fishingName)
        end
        return true
    end
    return false
end

-- Set up binding for lure application
function CFC:SetupEasyCastLureBinding()
    if InCombatLockdown() then
        return false
    end

    local btn = _G[EASYCAST_LURE_BUTTON_NAME]
    if not btn then
        btn = self:CreateEasyCastLureButton()
    end

    local lure = self:GetSelectedLure()
    if not lure then
        if self.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast: No lure selected, falling back to fishing")
        end
        return self:SetupEasyCastFishingBinding()
    end

    if btn then
        -- Set up macro to apply lure: /use the lure, then /use 16 (mainhand slot)
        btn:SetAttribute("macrotext", self:GetLureUseMacro(lure))

        -- Set override binding
        SetOverrideBindingClick(btn, true, "BUTTON2", EASYCAST_LURE_BUTTON_NAME)
        self.easyCastBindingActive = true
        self.easyCastBindingSetTime = GetTime()
        self.easyCastLastAction = "lure"

        if self.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast: Binding SET - next right-click will APPLY " .. lure.name)
        end
        return true
    end
    return false
end

-- Set up binding after first click (catches second click)
-- Automatically chooses between lure application or fishing cast
function CFC:SetupEasyCastBinding()
    if InCombatLockdown() then
        return false
    end

    -- Allow recasting while already fishing (e.g. repositioning lure in a fish pool)
    -- Combat protection is handled by InCombatLockdown() check above and pre-combat detection

    -- Priority: Lure > Cast Fishing
    if self:ShouldApplyLure() then
        return self:SetupEasyCastLureBinding()
    else
        return self:SetupEasyCastFishingBinding()
    end
end

-- True when a fishing pole is in the main hand. Item class IDs are
-- locale-independent and available before the item cache has loaded.
function CFC:IsFishingPoleEquipped()
    local itemID = GetInventoryItemID("player", 16)
    if not itemID then
        return false
    end
    local _, _, _, _, _, classID, subclassID = GetItemInfoInstant(itemID)
    return classID == 2 and subclassID == 20  -- Weapon, Fishing Pole
end

-- Handle first right-click (sets up binding for second click)
function CFC:HandleFirstClick()
    if CFC.debug then
        print("|cff00ff00[CFC Debug]|r Easy Cast: HandleFirstClick called")
    end

    -- Check if feature is enabled
    if not self:IsEasyCastMode("doubleclick") then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Feature disabled, skipping") end
        return false
    end

    -- Only works when HUD is visible
    if not self.db.profile.hud.show then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: HUD not visible, skipping") end
        return false
    end

    -- Only works with a fishing pole equipped (not in a combat gear set)
    if not self:IsFishingPoleEquipped() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: No fishing pole equipped, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Check if we just finished fishing (looted or missed) - skip some checks for quick re-cast
    local justLooted = (GetTime() - self.easyCastLootClosedTime) < 2.0
    local justFinishedCast = (GetTime() - self.easyCastChannelStopTime) < 2.0
    local allowQuickRecast = justLooted or justFinishedCast

    if CFC.debug and allowQuickRecast then
        print("|cff00ff00[CFC Debug]|r Easy Cast: Just finished fishing, allowing quick re-cast")
    end

    -- Don't interfere if we're on the bobber (let normal click work)
    -- Skip this check briefly after fishing ends to allow quick re-cast
    if not allowQuickRecast and self:IsOnFishingBobber() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: On bobber, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't interfere with clicking a unit (attacking a mob, talking to an NPC,
    -- looting a corpse). A double right-click there would apply a lure or cast.
    if UnitExists("mouseover") then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Cursor on a unit, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't interfere if we're on the minimap button
    if self:IsOnMinimapButton() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: On minimap button, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't cast if loot window is open or has items
    if GetNumLootItems() > 0 then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Loot window has items, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't cast if LootFrame is visible (catches BoP confirmation scenarios)
    if LootFrame and LootFrame:IsVisible() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Loot frame visible, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't cast if a confirmation popup is open (e.g., BoP loot confirmation)
    for i = 1, STATICPOPUP_NUMDIALOGS or 4 do
        local popup = _G["StaticPopup" .. i]
        if popup and popup:IsVisible() then
            if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Popup dialog open, skipping") end
            self:ClearEasyCastBinding()
            return false
        end
    end

    -- Don't do anything in combat
    if InCombatLockdown() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: In combat, skipping") end
        return false
    end

    -- Don't activate while moving (prevents camera takeover while running/in PvP)
    if GetUnitSpeed("player") > 0 then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Player is moving, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- Don't set binding if over UI elements (skip this check briefly after looting)
    if not allowQuickRecast and self:IsOverUIElement() then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Over UI element, skipping") end
        self:ClearEasyCastBinding()
        return false
    end

    -- If binding not already active, set it up now
    -- The NEXT right-click will trigger the fishing cast
    if not self.easyCastBindingActive then
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Setting up binding...") end
        return self:SetupEasyCastBinding()
    else
        if CFC.debug then print("|cff00ff00[CFC Debug]|r Easy Cast: Binding already active") end
    end

    return false
end

-- ========================================
-- EASY CAST KEY
-- One key for the whole loop. With the line in, it does what a double
-- right-click would (apply the lure, or cast). While the line
-- is out it becomes Interact With Mouseover, so the same key loots the bobber
-- under the cursor. The key is an override binding owned by a hidden secure
-- button; when Easy Cast can't act (combat, no pole, loot open) the override is
-- removed and the key does whatever it is normally bound to.
-- ========================================

CFC.easyCastKeyState = nil  -- Signature of the override currently applied

-- Whether this client has the Interact With Mouseover binding command
function CFC:IsInteractMouseoverAvailable()
    if self.interactMouseoverAvailable == nil then
        self.interactMouseoverAvailable = false
        for i = 1, GetNumBindings() do
            if GetBinding(i) == "INTERACTMOUSEOVER" then
                self.interactMouseoverAvailable = true
                break
            end
        end
    end
    return self.interactMouseoverAvailable
end

-- True when Easy Cast is on and set to the given trigger ("doubleclick" or "key").
-- Older saved settings have no mode; they were double right-click.
function CFC:IsEasyCastMode(mode)
    local settings = self.db and self.db.profile.settings
    if not settings or not settings.easyCast then
        return false
    end
    return (settings.easyCastMode or "doubleclick") == mode
end

-- Hidden secure button the Easy Cast key clicks; also owns the key's override
function CFC:CreateEasyCastKeyButton()
    if _G[EASYCAST_KEY_BUTTON_NAME] then
        return _G[EASYCAST_KEY_BUTTON_NAME]
    end

    local btn = CreateFrame("Button", EASYCAST_KEY_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    btn:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    btn:SetSize(1, 1)
    btn:SetFrameStrata("LOW")
    btn:EnableMouse(false)
    btn:RegisterForClicks("AnyDown")
    btn:Show()
    btn:SetAttribute("type", "macro")
    btn:SetAttribute("macrotext", "")

    -- A pending double right-click would fire a second action; drop it
    btn:SetScript("PostClick", function()
        CFC:ClearEasyCastBinding()
    end)

    return btn
end

-- Macro for the key's next press when the line is in, or nil if nothing to do.
-- [nocombat] is a backstop: the override is normally gone before combat starts.
function CFC:GetEasyCastKeyMacro()
    if self:ShouldApplyLure() then
        local lure = self:GetSelectedLure()
        if lure then
            return self:GetLureUseMacro(lure, "[nocombat]")
        end
    end
    if not self.easyCastFishingSpell then
        local fishBtn = _G[EASYCAST_BUTTON_NAME]
        self.easyCastFishingSpell = (fishBtn and fishBtn:GetAttribute("spell")) or self:GetFishingSpellName()
    end
    return "/cast [nocombat] " .. self.easyCastFishingSpell
end

-- What the key should do right now: "interact", "cast" (plus macro), or nil
function CFC:GetEasyCastKeyMode()
    local settings = self.db and self.db.profile.settings
    if not self:IsEasyCastMode("key") or not settings.easyCastKey then
        return nil
    end
    if not self.db.profile.hud.show then
        return nil
    end
    if UnitAffectingCombat("player") or not self:IsFishingPoleEquipped() then
        return nil
    end

    if self.isFishingChannelActive then
        if self:IsInteractMouseoverAvailable() then
            return "interact"
        end
        return nil
    end

    -- Leave the key alone while loot or a confirmation (e.g. BoP) is up
    if GetNumLootItems() > 0 or (LootFrame and LootFrame:IsVisible()) then
        return nil
    end
    for i = 1, STATICPOPUP_NUMDIALOGS or 4 do
        local popup = _G["StaticPopup" .. i]
        if popup and popup:IsVisible() then
            return nil
        end
    end

    return "cast", self:GetEasyCastKeyMacro()
end

-- Remove the key override so the key goes back to its normal binding
function CFC:ClearEasyCastKey()
    local btn = _G[EASYCAST_KEY_BUTTON_NAME]
    if btn and self.easyCastKeyState and not InCombatLockdown() then
        ClearOverrideBindings(btn)
        self.easyCastKeyState = nil
        if self.debug then
            print("|cff00ff00[CFC Debug]|r Easy Cast key: override cleared")
        end
    end
end

-- Point the Easy Cast key at the right action. Cheap when nothing changed.
function CFC:RefreshEasyCastKey()
    if InCombatLockdown() then
        return
    end

    local mode, macro = self:GetEasyCastKeyMode()
    if not mode then
        self:ClearEasyCastKey()
        return
    end

    local key = self.db.profile.settings.easyCastKey
    local state = key .. "|" .. mode .. "|" .. (macro or "")
    if state == self.easyCastKeyState then
        return
    end

    local btn = self:CreateEasyCastKeyButton()
    ClearOverrideBindings(btn)
    if mode == "interact" then
        SetOverrideBinding(btn, true, key, "INTERACTMOUSEOVER")
    else
        btn:SetAttribute("macrotext", macro)
        SetOverrideBindingClick(btn, true, key, EASYCAST_KEY_BUTTON_NAME)
    end
    self.easyCastKeyState = state

    if self.debug then
        print("|cff00ff00[CFC Debug]|r Easy Cast key: " .. key .. " -> " .. mode .. (macro and (" (" .. macro:gsub("\n", "; ") .. ")") or ""))
    end
end

-- Save a new Easy Cast key (nil to unbind) and apply it
function CFC:SetEasyCastKey(key)
    if InCombatLockdown() then
        self:Print("|cffff0000Classic Fishing Companion:|r Can't change the Cast & Loot key in combat.")
        return false
    end
    self:ClearEasyCastKey()
    self.db.profile.settings.easyCastKey = key
    self:RefreshEasyCastKey()
    return true
end

-- Initialize Easy Cast system
function CFC:InitializeEasyCast()
    -- Create the secure buttons on load (fishing and lure)
    local fishBtn = self:CreateEasyCastButton()
    local lureBtn = self:CreateEasyCastLureButton()

    if self.debug then
        if fishBtn then
            print("|cff00ff00[CFC Debug]|r Easy Cast fishing button created")
        end
        if lureBtn then
            print("|cff00ff00[CFC Debug]|r Easy Cast lure button created")
        end
    end

    self:CreateEasyCastKeyButton()

    -- Create a frame to detect right-clicks and manage binding timeout
    if not self.easyCastFrame then
        self.easyCastFrame = CreateFrame("Frame", "CFCEasyCastFrame", UIParent)

        local wasRightDown = false
        local keyRefreshElapsed = 0
        self.easyCastFrame:SetScript("OnUpdate", function(frame, elapsed)
            -- If in combat lockdown, reset state flags (can't clear actual binding)
            if InCombatLockdown() then
                if CFC.easyCastBindingActive then
                    if CFC.debug then
                        print("|cff00ff00[CFC Debug]|r Easy Cast: In combat lockdown, clearing binding state")
                    end
                    CFC.easyCastBindingActive = false
                    CFC.easyCastBindingSetTime = 0
                    CFC.easyCastLastAction = nil
                end
                return
            end

            -- Keep the Easy Cast key pointed at the right action (lure, cast, loot)
            keyRefreshElapsed = keyRefreshElapsed + elapsed
            if keyRefreshElapsed >= EASYCAST_KEY_REFRESH then
                keyRefreshElapsed = 0
                CFC:RefreshEasyCastKey()
            end

            -- Pre-combat detection: clear binding before lockdown kicks in
            -- UnitAffectingCombat becomes true before InCombatLockdown in some cases
            if CFC.easyCastBindingActive and UnitAffectingCombat("player") and not InCombatLockdown() then
                if CFC.debug then
                    print("|cff00ff00[CFC Debug]|r Easy Cast: Combat detected, clearing binding before lockdown")
                end
                CFC:ClearEasyCastBinding()
            end

            -- Clear binding if the cursor moves onto a unit before the second click
            if CFC.easyCastBindingActive and UnitExists("mouseover") then
                if CFC.debug then
                    print("|cff00ff00[CFC Debug]|r Easy Cast: Cursor moved onto a unit, clearing binding")
                end
                CFC:ClearEasyCastBinding()
            end

            -- Clear binding if player starts moving (prevents camera takeover)
            if CFC.easyCastBindingActive and GetUnitSpeed("player") > 0 then
                if CFC.debug then
                    print("|cff00ff00[CFC Debug]|r Easy Cast: Player started moving, clearing binding")
                end
                CFC:ClearEasyCastBinding()
            end


            -- Expire binding after timeout
            if CFC.easyCastBindingActive and CFC.easyCastBindingSetTime > 0 then
                local timeSinceSet = GetTime() - CFC.easyCastBindingSetTime
                if timeSinceSet > EASYCAST_DOUBLE_CLICK_WINDOW then
                    if CFC.debug then
                        print("|cff00ff00[CFC Debug]|r Easy Cast: Binding expired (timeout)")
                    end
                    CFC:ClearEasyCastBinding()
                end
            end

            -- Only process clicks if Easy Cast is enabled and HUD is visible
            if not CFC:IsEasyCastMode("doubleclick") then
                return
            end
            if not CFC.db.profile.hud.show then
                return
            end

            -- Track right mouse button state
            local isRightDown = IsMouseButtonDown("RightButton")

            if isRightDown and not wasRightDown then
                -- Mouse button just pressed - record the time
                CFC.easyCastMouseDownTime = GetTime()
            elseif wasRightDown and not isRightDown then
                -- Mouse button just released - check if it was a quick tap
                local holdDuration = GetTime() - CFC.easyCastMouseDownTime
                if holdDuration <= EASYCAST_MAX_TAP_DURATION then
                    -- Quick tap detected (not camera movement)
                    if CFC.debug then
                        print("|cff00ff00[CFC Debug]|r Easy Cast: Quick tap detected (" .. string.format("%.2f", holdDuration) .. "s)")
                    end
                    CFC:HandleFirstClick()
                else
                    -- Long hold - was camera movement, clear any binding
                    if CFC.debug then
                        print("|cff00ff00[CFC Debug]|r Easy Cast: Long hold (" .. string.format("%.2f", holdDuration) .. "s) - camera movement, ignoring")
                    end
                    CFC:ClearEasyCastBinding()
                end
            end
            wasRightDown = isRightDown
        end)
    end

    if self.debug then
        print("|cff00ff00[CFC Debug]|r Easy Cast system initialized")
    end
end

