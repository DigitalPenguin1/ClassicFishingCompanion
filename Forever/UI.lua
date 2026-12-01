-- Classic Fishing Companion - UI Module
-- Handles the main interface window and displays

local addonName, addon = ...

-- Classic API names mapped to modern equivalents on Forever (see Compat.lua)
local GetItemInfo = CFCCompat.GetItemInfo
local GetItemInfoInstant = CFCCompat.GetItemInfoInstant

-- Gold/bronze styling for Forever (see Theme.lua)
local Theme = CFCTheme

CFC.UI = {}
local UI = CFC.UI

-- UI State
local RECENT_ROW_HEIGHT = 22
local mainFrame = nil
local currentTab = "overview"
local historyExpandedZones = {}
local historyView = "catches"   -- Zones tab: "catches" or "guide"
local guideExpanded = {}        -- Fishing Guide entries the player opened
local guideSearch = ""          -- lowercased Fishing Guide search text

-- Fish detection keywords (shared by Catch List, Goals, and Release tabs)
local fishKeywords = {
    "fish", "salmon", "trout", "bass", "catfish", "snapper",
    "rockscale", "cod", "tuna", "mahi", "grouper", "sunfish",
    "perch", "carp", "eel", "mackerel", "herring", "squid",
    "lobster", "crab", "clam", "mussel", "shrimp", "blackmouth",
    "redgill", "whitescale", "bluegill", "stonescale", "yellowtail",
    "crawdad", "darter", "feltail", "crocolisk",
    "ahi", "striker", "sailfin",
    "albacore", "halibut", "loch frenzy", "firefin", "striped racer"
}

local miscKeywords = {
    "lockbox", "chest", "wreckage", "debris", "crate", "case",
    "strongbox", "footlocker", "trunk", "coffer", "shoulders",
    "helm", "gauntlets", "boots", "belt", "cloak", "ring",
    "trinket", "necklace", "amulet", "sword", "axe", "mace",
    "dagger", "staff", "wand", "bow", "gun", "buckler", "shield",
    "gem", "pearl", "note", "letter", "ore", "crystal",
    "essence", "shard", "gloves", "leggings", "bracers",
    "nutriment", "glowcap", "rumsey"
}

-- Check if an item name is a fish (used by dropdowns)
function UI:IsFishItem(itemName, itemType, itemSubType)
    local nameLower = string.lower(itemName)
    local isFish = false

    for _, keyword in ipairs(fishKeywords) do
        if string.find(nameLower, keyword) then
            isFish = true
            break
        end
    end

    if not isFish and itemType and itemSubType then
        local typeLower = string.lower(itemType)
        local subTypeLower = string.lower(itemSubType)
        if typeLower == "consumable" and
           (string.find(subTypeLower, "food") or string.find(subTypeLower, "drink")) and
           not string.find(subTypeLower, "potion") and
           not string.find(subTypeLower, "elixir") and
           not string.find(nameLower, "potion") and
           not string.find(nameLower, "elixir") and
           not string.find(nameLower, "scroll") then
            isFish = true
        end
    end

    -- Raw fish are Trade Goods > Cooking (classID 7, subclass 8). The IDs don't
    -- depend on the client's language; the saved type names are the fallback
    -- for items that aren't in the client's cache yet.
    if not isFish then
        local classID, subClassID
        if GetItemInfoInstant then
            classID, subClassID = select(6, GetItemInfoInstant(itemName))
        end
        if classID then
            isFish = classID == 7 and subClassID == 8
        elseif itemType and itemSubType then
            isFish = string.lower(itemType) == "trade goods" and string.find(string.lower(itemSubType), "cooking") ~= nil
        end
    end

    if isFish and not string.find(nameLower, "fish") then
        for _, keyword in ipairs(miscKeywords) do
            if string.find(nameLower, "%f[%a]" .. keyword) then
                isFish = false
                break
            end
        end
    end

    return isFish
end

-- Caught fish as dropdown options, sorted by name (Goals and Release tabs)
local function GetFishDropdownOptions()
    local options = {}
    for _, item in ipairs(CFC.Database:GetFishList()) do
        local fishData = CFC.db.profile.fishData[item.name]
        local itemType = item.itemType or (fishData and fishData.itemType)
        local itemSubType = item.itemSubType or (fishData and fishData.itemSubType)
        if UI:IsFishItem(item.name, itemType, itemSubType) then
            table.insert(options, { text = item.name, value = item.name })
        end
    end
    table.sort(options, function(a, b) return a.text < b.text end)
    return options
end

-- Initialize UI
function CFC:InitializeUI()
    if mainFrame then
        return
    end

    -- Create main frame
    mainFrame = CreateFrame("Frame", "CFCMainFrame", UIParent, "BasicFrameTemplateWithInset")
    Theme.SkinWindow(mainFrame)
    mainFrame:SetSize(600, 450)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:Hide()

    -- Title: larger gold text with a drop shadow, Forever logo after it
    mainFrame.title = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    mainFrame.title:SetPoint("TOP", mainFrame, "TOP", 0, -9)
    mainFrame.title:SetText("Classic Fishing Companion |TInterface\\AddOns\\ClassicFishingCompanion\\Textures\\forever:20:20:0:-1|t")
    Theme.StyleTitle(mainFrame.title)
    mainFrame.title:SetShadowColor(0, 0, 0, 1)
    mainFrame.title:SetShadowOffset(1, -1)

    -- Close button (use built-in from template)
    mainFrame.CloseButton:SetScript("OnClick", function()
        mainFrame:Hide()
    end)

    -- Create tab buttons
    UI:CreateTabs()

    -- Create content area
    mainFrame.content = CreateFrame("Frame", nil, mainFrame)
    mainFrame.content:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 10, -35)
    mainFrame.content:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -10, 10)

    -- Create tab content
    UI:CreateOverviewTab()
    UI:CreateFishListTab()
    UI:CreateHistoryTab()
    UI:CreateStatsTab()
    UI:CreateGearSetsTab()
    UI:CreateLuresTab()
    UI:CreateGoalsTab()
    UI:CreateReleaseTab()
    UI:CreateSettingsTab()

    -- Show default tab
    UI:ShowTab("overview")

    CFC.mainFrame = mainFrame
end

-- Create the icon tabs down the right edge of the window
function UI:CreateTabs()
    local tabs = {
        { name = "overview", label = "Overview", icon = "Interface\\Icons\\Trade_Fishing" },
        { name = "fishlist", label = "Catch List", icon = "Interface\\Icons\\INV_Misc_Fish_02" },
        { name = "history", label = "Zones", icon = "Interface\\Icons\\INV_Misc_Map_01" },
        { name = "stats", label = "Statistics", icon = "Interface\\Icons\\INV_Misc_Note_01" },
        -- Equipment Manager tab icon from the character sheet sidebar
        { name = "gearsets", label = "Gear Sets", icon = "Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs",
          texCoord = { 0.015625, 0.53125, 0.46875, 0.60546875 }, fallbackIcon = "Interface\\Icons\\INV_Fishingpole_02" },
        { name = "lures", label = "Lure", icon = "Interface\\Icons\\INV_Misc_Orb_03" },
        { name = "goals", label = "Goals", icon = "Interface\\Icons\\Ability_Hunter_FocusedAim", fallbackIcon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath" },
        { name = "release", label = "Release", icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental" },
        { name = "settings", label = "Settings", icon = "Interface\\Icons\\Trade_Engineering" },
    }

    local tabSpacing = 44

    for i, tab in ipairs(tabs) do
        local button = Theme.CreateSideTab(mainFrame, tab)
        button:SetPoint("TOPLEFT", mainFrame, "TOPRIGHT", -2, -30 - (i - 1) * tabSpacing)
        button:SetScript("OnClick", function() UI:ShowTab(tab.name) end)
        tab.button = button
    end

    mainFrame.tabs = tabs
end

-- Show specific tab
function UI:ShowTab(tabName)
    currentTab = tabName

    -- Update button states
    for _, tab in ipairs(mainFrame.tabs) do
        Theme.SetSelected(tab.button, tab.name == tabName)
    end

    -- Hide all content frames
    if mainFrame.overviewFrame then mainFrame.overviewFrame:Hide() end
    if mainFrame.fishListFrame then mainFrame.fishListFrame:Hide() end
    if mainFrame.historyFrame then mainFrame.historyFrame:Hide() end
    if mainFrame.statsFrame then mainFrame.statsFrame:Hide() end
    if mainFrame.gearsets then mainFrame.gearsets:Hide() end
    if mainFrame.luresFrame then mainFrame.luresFrame:Hide() end
    if mainFrame.goalsFrame then mainFrame.goalsFrame:Hide() end
    if mainFrame.releaseFrame then mainFrame.releaseFrame:Hide() end
    if mainFrame.settingsFrame then mainFrame.settingsFrame:Hide() end

    -- Show selected content
    if tabName == "overview" then
        mainFrame.overviewFrame:Show()
        UI:UpdateOverview()
    elseif tabName == "fishlist" then
        mainFrame.fishListFrame:Show()
        UI:UpdateFishList()
    elseif tabName == "history" then
        mainFrame.historyFrame:Show()
        UI:UpdateHistory()
    elseif tabName == "stats" then
        mainFrame.statsFrame:Show()
        UI:UpdateStats()
    elseif tabName == "gearsets" then
        mainFrame.gearsets:Show()
        UI:UpdateGearSetsTab()
    elseif tabName == "lures" then
        mainFrame.luresFrame:Show()
        UI:UpdateLuresTab()
    elseif tabName == "goals" then
        mainFrame.goalsFrame:Show()
        UI:UpdateGoals()
    elseif tabName == "release" then
        mainFrame.releaseFrame:Show()
        UI:UpdateReleaseList()
    elseif tabName == "settings" then
        mainFrame.settingsFrame:Show()
        UI:UpdateSettings()
    end
end

-- Create Overview Tab
function UI:CreateOverviewTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Session Stats
    frame.sessionTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.sessionTitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.sessionTitle:SetText("Current Session")

    frame.sessionCatches = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.sessionCatches:SetPoint("TOPLEFT", frame.sessionTitle, "BOTTOMLEFT", 0, -10)

    frame.sessionFPH = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.sessionFPH:SetPoint("TOPLEFT", frame.sessionCatches, "BOTTOMLEFT", 0, -5)

    frame.sessionTime = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.sessionTime:SetPoint("TOPLEFT", frame.sessionFPH, "BOTTOMLEFT", 0, -5)

    -- Lifetime Stats
    frame.lifetimeTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.lifetimeTitle:SetPoint("TOPLEFT", frame.sessionTime, "BOTTOMLEFT", 0, -20)
    frame.lifetimeTitle:SetText("Lifetime Statistics")

    frame.totalCatches = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.totalCatches:SetPoint("TOPLEFT", frame.lifetimeTitle, "BOTTOMLEFT", 0, -10)

    frame.uniqueFish = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.uniqueFish:SetPoint("TOPLEFT", frame.totalCatches, "BOTTOMLEFT", 0, -5)

    frame.avgFPH = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.avgFPH:SetPoint("TOPLEFT", frame.uniqueFish, "BOTTOMLEFT", 0, -5)

    frame.totalTime = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.totalTime:SetPoint("TOPLEFT", frame.avgFPH, "BOTTOMLEFT", 0, -5)

    frame.fishingSkill = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.fishingSkill:SetPoint("TOPLEFT", frame.totalTime, "BOTTOMLEFT", 0, -5)

    -- Recent catches
    frame.recentTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.recentTitle:SetPoint("TOPLEFT", frame.fishingSkill, "BOTTOMLEFT", 0, -20)
    frame.recentTitle:SetText("Recent Catches")

    frame.recentList = Theme.CreateScrollFrame(frame)
    frame.recentList:SetPoint("TOPLEFT", frame.recentTitle, "BOTTOMLEFT", 5, -10)
    frame.recentList:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 10)

    frame.recentContent = CreateFrame("Frame", nil, frame.recentList)
    frame.recentContent:SetSize(530, 1)
    frame.recentList:SetScrollChild(frame.recentContent)

    -- One row per recent catch (created on demand in UpdateOverview)
    frame.recentRows = {}
    frame.recentEmpty = frame.recentContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.recentEmpty:SetPoint("TOPLEFT", frame.recentContent, "TOPLEFT", 5, -5)
    frame.recentEmpty:SetText("No catches yet. Go fishing!")

    mainFrame.overviewFrame = frame
end

-- Update Overview Tab
function UI:UpdateOverview()
    local frame = mainFrame.overviewFrame
    local sessionStats = CFC.Database:GetSessionStats()
    local lifetimeStats = CFC.Database:GetLifetimeStats()

    -- Session stats
    frame.sessionCatches:SetText("Catches: |cff00ff00" .. sessionStats.catches .. "|r")
    frame.sessionFPH:SetText("Fish/Hour: |cff00ff00" .. string.format("%.1f", sessionStats.fishPerHour) .. "|r")
    frame.sessionTime:SetText("Time: |cff00ff00" .. UI:FormatTime(sessionStats.timeSeconds) .. "|r")

    -- Lifetime stats
    frame.totalCatches:SetText("Total Catches: |cff00ff00" .. lifetimeStats.totalCatches .. "|r")
    frame.uniqueFish:SetText("Unique Fish: |cff00ff00" .. lifetimeStats.uniqueFish .. "|r")
    frame.avgFPH:SetText("Avg Fish/Hour: |cff00ff00" .. string.format("%.1f", lifetimeStats.averageFishPerHour) .. "|r")
    frame.totalTime:SetText("Total Time: |cff00ff00" .. UI:FormatTime(lifetimeStats.totalTimeSeconds) .. "|r")

    -- Fishing skill
    if CFC.db.profile.statistics.currentSkill and CFC.db.profile.statistics.currentSkill > 0 then
        frame.fishingSkill:SetText("Fishing Skill: |cff00ff00" .. CFC.db.profile.statistics.currentSkill .. " / " .. CFC.db.profile.statistics.maxSkill .. "|r")
    else
        frame.fishingSkill:SetText("Fishing Skill: |cffaaaaaa--/--|r")
    end

    -- Recent catches
    local recent = CFC.Database:GetRecentCatches(10)
    for i, catch in ipairs(recent) do
        local row = frame.recentRows[i] or UI:CreateRecentCatchRow(frame.recentContent, i)
        frame.recentRows[i] = row
        UI:SetRecentCatchRow(row, catch)
        row:Show()
    end
    for i = #recent + 1, #frame.recentRows do
        frame.recentRows[i]:Hide()
    end
    frame.recentEmpty:SetShown(#recent == 0)

    frame.recentContent:SetHeight(math.max(150, #recent * RECENT_ROW_HEIGHT + 10))
end

-- "5m ago", "3h ago", "2d ago"
local function FormatTimeAgo(timestamp)
    local seconds = math.max(0, time() - (timestamp or 0))
    if seconds < 60 then
        return "just now"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. "m ago"
    elseif seconds < 86400 then
        return math.floor(seconds / 3600) .. "h ago"
    end
    return math.floor(seconds / 86400) .. "d ago"
end

-- Recent Catches row: icon, quality-colored name, location, and how long ago
function UI:CreateRecentCatchRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(520, RECENT_ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(index - 1) * RECENT_ROW_HEIGHT)

    -- Alternate rows get a faint stripe
    if index % 2 == 1 then
        row.stripe = row:CreateTexture(nil, "BACKGROUND")
        row.stripe:SetAllPoints()
        row.stripe:SetColorTexture(Theme.Color(Theme.BRONZE, 0.35))
    end

    row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.highlight:SetAllPoints()
    row.highlight:SetColorTexture(Theme.Color(Theme.GOLD_LIGHT, 0.12))

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
    Theme.StyleIcon(row, row.icon)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.name:SetWidth(200)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.location = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.location:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
    row.location:SetWidth(210)
    row.location:SetJustifyH("LEFT")
    row.location:SetWordWrap(false)
    row.location:SetTextColor(Theme.Color(Theme.GOLD_LIGHT))

    row.ago = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.ago:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    row.ago:SetJustifyH("RIGHT")

    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not self.itemName then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local _, itemLink = GetItemInfo(self.itemName)
        if itemLink then
            GameTooltip:SetHyperlink(itemLink)
        else
            GameTooltip:SetText(self.itemName, 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return row
end

function UI:SetRecentCatchRow(row, catch)
    local itemName = catch.itemName or "Unknown"
    row.itemName = itemName

    local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(itemName)
    local fishData = CFC.db.profile.fishData[itemName]
    row.icon:SetTexture((fishData and fishData.icon) or texture or "Interface\\Icons\\INV_Misc_Fish_02")
    Theme.SetIconQuality(row.icon, quality)

    row.name:SetText(CFC:GetColoredItemName(itemName))

    local location = catch.zone or "Unknown Zone"
    if catch.subzone and catch.subzone ~= "" then
        location = location .. " - " .. catch.subzone
    end
    row.location:SetText(location)
    row.ago:SetText(FormatTimeAgo(catch.timestamp))
end

-- Create Catch List Tab
function UI:CreateFishListTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Add "Refresh Icons" button at the top
    local refreshButton = CreateFrame("Button", nil, frame, "GameMenuButtonTemplate")
    Theme.SkinButton(refreshButton)
    refreshButton:SetSize(120, 25)
    refreshButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -30, -5)
    refreshButton:SetText("Refresh Icons")
    refreshButton:SetNormalFontObject("GameFontNormal")
    refreshButton:SetHighlightFontObject("GameFontHighlight")
    refreshButton:SetScript("OnClick", function()
        CFC:RefreshFishIcons()
    end)

    -- Tooltip for the button
    refreshButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Refresh Catch Icons", 1, 1, 1)
        GameTooltip:AddLine("Scans your bags for catches and updates their icons in the list.", nil, nil, nil, true)
        GameTooltip:AddLine("Works for items currently in your bags.", 0.5, 0.5, 0.5, true)
        GameTooltip:Show()
    end)
    refreshButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    frame.refreshButton = refreshButton

    -- Scroll frame for fish list
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -35)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(550, 1)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    frame.fishEntries = {}

    mainFrame.fishListFrame = frame
end

-- Update Catch List Tab
function UI:UpdateFishList()
    local frame = mainFrame.fishListFrame
    local allCatches = CFC.Database:GetFishList()

    -- Clear existing entries
    for _, entry in ipairs(frame.fishEntries) do
        entry:Hide()
    end

    -- Separate fish from miscellaneous items
    local fishList = {}
    local miscList = {}

    -- Items to completely hide from the catch list
    local hiddenItems = {
        ["nutriment"] = true, ["glowcap"] = true,
    }

    for _, item in ipairs(allCatches) do
        -- Skip hidden items entirely
        local itemNameLower = string.lower(item.name)
        local skip = false
        for keyword, _ in pairs(hiddenItems) do
            if string.find(itemNameLower, keyword) then
                skip = true
                break
            end
        end
        if not skip then

        -- Get itemType and itemSubType if not cached
        local itemType = item.itemType
        local itemSubType = item.itemSubType

        -- If not cached, query GetItemInfo
        if not itemType then
            local _, _, _, _, _, iType, iSubType = GetItemInfo(item.name)
            itemType = iType
            itemSubType = iSubType

            -- Cache it in the database for future use
            if itemType and CFC.db.profile.fishData[item.name] then
                CFC.db.profile.fishData[item.name].itemType = itemType
                CFC.db.profile.fishData[item.name].itemSubType = itemSubType
            end
        end

        -- Same rules as the Goals and Release dropdowns
        local isFish = UI:IsFishItem(item.name, itemType, itemSubType)

        if isFish then
            table.insert(fishList, item)
        else
            table.insert(miscList, item)
        end
        end -- if not skip
    end

    -- Pre-query all items to trigger caching
    for _, fish in ipairs(fishList) do
        GetItemInfo(fish.name)
    end
    for _, misc in ipairs(miscList) do
        GetItemInfo(misc.name)
    end

    -- Create or update entries
    local yOffset = -5
    local entryIndex = 1

    -- Add Fish section header if there are fish
    if #fishList > 0 then
        local headerEntry = frame.fishEntries[entryIndex]
        if not headerEntry then
            headerEntry = CreateFrame("Frame", nil, frame.scrollChild)
            headerEntry:SetSize(530, 25)
            headerEntry.isHeader = true

            headerEntry.text = headerEntry:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            headerEntry.text:SetPoint("LEFT", headerEntry, "LEFT", 10, 0)
            headerEntry.text:SetText("|cffffd700Fish|r")

            frame.fishEntries[entryIndex] = headerEntry
        end

        headerEntry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, yOffset)
        headerEntry:Show()
        yOffset = yOffset - 30
        entryIndex = entryIndex + 1
    end

    -- Display fish
    for _, fish in ipairs(fishList) do
        local entry = frame.fishEntries[entryIndex]

        if not entry or entry.isHeader then
            entry = CreateFrame("Frame", nil, frame.scrollChild)
            entry:SetSize(530, 30)
            entry.isHeader = false

            entry.bg = entry:CreateTexture(nil, "BACKGROUND")
            entry.bg:SetAllPoints()
            entry.bg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.5))

            -- Icon texture
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
            Theme.StyleIcon(entry, entry.icon)
            entry.icon:SetSize(24, 24)
            entry.icon:SetPoint("LEFT", entry, "LEFT", 10, 0)

            entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 0)
            entry.name:SetJustifyH("LEFT")
            entry.name:SetWidth(280)

            entry.count = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            entry.count:SetPoint("RIGHT", entry, "RIGHT", -10, 0)

            -- Store fish name for later reference
            entry.fishName = nil

            -- Add tooltip functionality
            entry:EnableMouse(true)
            entry:SetScript("OnEnter", function(self)
                if not self.fishName then return end

                local fishData = CFC.db.profile.fishData[self.fishName]
                if not fishData then return end

                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

                -- Show item tooltip if available
                local itemName, itemLink = GetItemInfo(self.fishName)
                if itemLink then
                    GameTooltip:SetHyperlink(itemLink)
                else
                    GameTooltip:SetText(self.fishName, 1, 1, 1)
                end

                -- Add catch statistics
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cffffff00Catch Statistics:|r")
                GameTooltip:AddDoubleLine("Total Caught:", "|cff00ff00" .. fishData.count .. "|r", 1, 1, 1)

                if fishData.firstCatch then
                    GameTooltip:AddDoubleLine("First Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.firstCatch) .. "|r", 1, 1, 1)
                end

                if fishData.lastCatch then
                    GameTooltip:AddDoubleLine("Last Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.lastCatch) .. "|r", 1, 1, 1)
                end

                -- Best hour of day for this item
                local hourCounts = {}
                for h = 0, 23 do hourCounts[h] = 0 end
                local catchList = CFC.Database:GetCatchesByFish(self.fishName)
                for _, c in ipairs(catchList) do
                    if c.timestamp then
                        local hour = tonumber(date("%H", c.timestamp))
                        if hour then
                            hourCounts[hour] = hourCounts[hour] + 1
                        end
                    end
                end
                local bestHour, bestHourCount = 0, 0
                for h = 0, 23 do
                    if hourCounts[h] > bestHourCount then
                        bestHourCount = hourCounts[h]
                        bestHour = h
                    end
                end
                if bestHourCount > 0 then
                    local dh = bestHour
                    local ap = "AM"
                    if bestHour == 0 then dh = 12
                    elseif bestHour == 12 then ap = "PM"
                    elseif bestHour > 12 then dh = bestHour - 12; ap = "PM"
                    end
                    GameTooltip:AddDoubleLine("Best Hour:", "|cff88bbff" .. dh .. " " .. ap .. " (" .. bestHourCount .. " caught)|r", 1, 1, 1)
                end

                -- Add locations
                if fishData.locations and next(fishData.locations) then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("|cffffff00Caught in:|r")

                    -- Sort locations by count
                    local locationList = {}
                    for _, locData in pairs(fishData.locations) do
                        table.insert(locationList, locData)
                    end
                    table.sort(locationList, function(a, b) return a.count > b.count end)

                    for i, locData in ipairs(locationList) do
                        if i > 5 then break end  -- Show max 5 locations
                        local location = locData.zone
                        if locData.subzone and locData.subzone ~= "" then
                            location = locData.zone .. " - " .. locData.subzone
                        end
                        GameTooltip:AddDoubleLine("  " .. location, "|cff00ff00" .. locData.count .. "|r", 0.8, 0.8, 0.8)
                    end
                end

                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cffff8080Right-click to purge this item|r")
                GameTooltip:Show()
            end)

            entry:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            frame.fishEntries[entryIndex] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, yOffset)
        entry.fishName = fish.name

        -- Right-click purges this item. The user decides what is junk; the addon
        -- never guesses, because nothing records whether an entry came from a
        -- bobber or a corpse.
        entry:SetScript("OnMouseUp", function(self, button)
            if button == "RightButton" and self.fishName and CFC.UI and CFC.UI.ShowPurgeDialog then
                CFC.UI:ShowPurgeDialog(self.fishName)
            end
        end)

        -- Try to get icon from cached data first (saved when fish was caught)
        local itemTexture = nil
        if CFC.db.profile.fishData[fish.name] and CFC.db.profile.fishData[fish.name].icon then
            itemTexture = CFC.db.profile.fishData[fish.name].icon
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r Catch List - Item: " .. fish.name)
                print("|cffff8800[CFC Debug]|r   Using cached icon: " .. tostring(itemTexture))
            end
        end

        -- If no cached icon, try GetItemInfo with item name
        if not itemTexture then
            local itemName, itemLink, itemQuality, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount, itemEquipLoc, texture = GetItemInfo(fish.name)
            itemTexture = texture

            -- Debug logging for icon loading
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r Catch List - Item: " .. fish.name)
                print("|cffff8800[CFC Debug]|r   GetItemInfo returned: " .. tostring(itemName ~= nil))
                print("|cffff8800[CFC Debug]|r   Texture from GetItemInfo: " .. tostring(itemTexture))
            end

            -- If GetItemInfo gave us an itemLink, try using that for better icon results
            if not itemTexture and itemLink then
                local _, _, _, _, _, _, _, _, _, linkTexture = GetItemInfo(itemLink)
                if linkTexture then
                    itemTexture = linkTexture
                    if CFC.debug then
                        print("|cffff8800[CFC Debug]|r   Got texture from itemLink: " .. tostring(linkTexture))
                    end
                end
            end

            -- Cache the icon if we got it
            if itemTexture and CFC.db.profile.fishData[fish.name] then
                CFC.db.profile.fishData[fish.name].icon = itemTexture
                if CFC.debug then
                    print("|cffff8800[CFC Debug]|r   Cached icon for future use")
                end
            end
        end

        -- If still no texture, try to find the item in bags
        if not itemTexture then
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r   Searching bags for item...")
            end

            -- Try to find item in player's bags
            local success, err = pcall(function()
                for bag = 0, 4 do
                    -- Use C_Container API for Anniversary Classic
                    local numSlots = 0
                    if C_Container and C_Container.GetContainerNumSlots then
                        numSlots = C_Container.GetContainerNumSlots(bag) or 0
                    elseif GetContainerNumSlots then
                        numSlots = GetContainerNumSlots(bag) or 0
                    end

                    for slot = 1, numSlots do
                        -- Get container item link
                        local containerItemLink = nil
                        if C_Container and C_Container.GetContainerItemLink then
                            containerItemLink = C_Container.GetContainerItemLink(bag, slot)
                        elseif GetContainerItemLink then
                            containerItemLink = GetContainerItemLink(bag, slot)
                        end

                        if containerItemLink then
                            local bagItemName = GetItemInfo(containerItemLink)
                            if bagItemName == fish.name then
                                -- Found the item, get its texture from the bag slot
                                local bagItemTexture = nil
                                if C_Container and C_Container.GetContainerItemInfo then
                                    local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
                                    if itemInfo and itemInfo.iconFileID then
                                        bagItemTexture = itemInfo.iconFileID
                                    end
                                elseif GetContainerItemInfo then
                                    bagItemTexture = GetContainerItemInfo(bag, slot)
                                end

                                if bagItemTexture then
                                    itemTexture = bagItemTexture

                                    -- Cache the icon for future use
                                    if CFC.db.profile.fishData[fish.name] then
                                        CFC.db.profile.fishData[fish.name].icon = bagItemTexture
                                    end

                                    if CFC.debug then
                                        print("|cffff8800[CFC Debug]|r   Found in bag " .. bag .. " slot " .. slot .. ", texture: " .. tostring(itemTexture))
                                        print("|cffff8800[CFC Debug]|r   Cached icon for future use")
                                    end
                                    return  -- Exit function early when found
                                end
                            end
                        end
                    end
                end
            end)

            if not success and CFC.debug then
                print("|cffff8800[CFC Debug]|r   Error scanning bags: " .. tostring(err))
            end

            -- If still no texture, use default fish icon
            if not itemTexture then
                itemTexture = "Interface\\Icons\\INV_Misc_Fish_02"
                if CFC.debug then
                    print("|cffff8800[CFC Debug]|r   Item not in bags, using default fish icon")
                end
            end
        end

        -- Set icon (itemTexture is guaranteed to exist at this point)
        entry.icon:SetTexture(itemTexture)
        Theme.SetIconQuality(entry.icon, (select(3, GetItemInfo(fish.name))))
        if CFC.debug then
            print("|cffff8800[CFC Debug]|r   ✓ Icon set to: " .. tostring(itemTexture))
        end
        entry.icon:Show()

        local coloredName = CFC:GetColoredItemName(fish.name)
        entry.name:SetText(coloredName)
        entry.count:SetText("|cff00ff00" .. fish.count .. "|r caught")
        entry:Show()

        yOffset = yOffset - 35
        entryIndex = entryIndex + 1
    end

    -- Add Miscellaneous section header if there are miscellaneous items
    if #miscList > 0 then
        -- Add spacing between sections
        if #fishList > 0 then
            yOffset = yOffset - 10
        end

        local headerEntry = frame.fishEntries[entryIndex]
        if not headerEntry or not headerEntry.isHeader then
            headerEntry = CreateFrame("Frame", nil, frame.scrollChild)
            headerEntry:SetSize(530, 25)
            headerEntry.isHeader = true

            headerEntry.text = headerEntry:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            headerEntry.text:SetPoint("LEFT", headerEntry, "LEFT", 10, 0)
            headerEntry.text:SetText("|cffffd700Miscellaneous|r")

            frame.fishEntries[entryIndex] = headerEntry
        end

        headerEntry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, yOffset)
        headerEntry:Show()
        yOffset = yOffset - 30
        entryIndex = entryIndex + 1
    end

    -- Display miscellaneous items
    for _, misc in ipairs(miscList) do
        local entry = frame.fishEntries[entryIndex]

        if not entry or entry.isHeader then
            entry = CreateFrame("Frame", nil, frame.scrollChild)
            entry:SetSize(530, 30)
            entry.isHeader = false

            entry.bg = entry:CreateTexture(nil, "BACKGROUND")
            entry.bg:SetAllPoints()
            entry.bg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.5))

            -- Icon texture
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
            Theme.StyleIcon(entry, entry.icon)
            entry.icon:SetSize(24, 24)
            entry.icon:SetPoint("LEFT", entry, "LEFT", 10, 0)

            entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 0)
            entry.name:SetJustifyH("LEFT")
            entry.name:SetWidth(280)

            entry.count = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            entry.count:SetPoint("RIGHT", entry, "RIGHT", -10, 0)

            -- Store item name for later reference
            entry.fishName = nil

            -- Add tooltip functionality
            entry:EnableMouse(true)
            entry:SetScript("OnEnter", function(self)
                if not self.fishName then return end

                local fishData = CFC.db.profile.fishData[self.fishName]
                if not fishData then return end

                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

                -- Show item tooltip if available
                local itemName, itemLink = GetItemInfo(self.fishName)
                if itemLink then
                    GameTooltip:SetHyperlink(itemLink)
                else
                    GameTooltip:SetText(self.fishName, 1, 1, 1)
                end

                -- Add catch statistics
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cffffff00Catch Statistics:|r")
                GameTooltip:AddDoubleLine("Total Caught:", "|cff00ff00" .. fishData.count .. "|r", 1, 1, 1)

                if fishData.firstCatch then
                    GameTooltip:AddDoubleLine("First Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.firstCatch) .. "|r", 1, 1, 1)
                end

                if fishData.lastCatch then
                    GameTooltip:AddDoubleLine("Last Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.lastCatch) .. "|r", 1, 1, 1)
                end

                -- Best hour of day for this item
                local hourCounts = {}
                for h = 0, 23 do hourCounts[h] = 0 end
                local catchList = CFC.Database:GetCatchesByFish(self.fishName)
                for _, c in ipairs(catchList) do
                    if c.timestamp then
                        local hour = tonumber(date("%H", c.timestamp))
                        if hour then
                            hourCounts[hour] = hourCounts[hour] + 1
                        end
                    end
                end
                local bestHour, bestHourCount = 0, 0
                for h = 0, 23 do
                    if hourCounts[h] > bestHourCount then
                        bestHourCount = hourCounts[h]
                        bestHour = h
                    end
                end
                if bestHourCount > 0 then
                    local dh = bestHour
                    local ap = "AM"
                    if bestHour == 0 then dh = 12
                    elseif bestHour == 12 then ap = "PM"
                    elseif bestHour > 12 then dh = bestHour - 12; ap = "PM"
                    end
                    GameTooltip:AddDoubleLine("Best Hour:", "|cff88bbff" .. dh .. " " .. ap .. " (" .. bestHourCount .. " caught)|r", 1, 1, 1)
                end

                -- Add locations
                if fishData.locations and next(fishData.locations) then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("|cffffff00Caught in:|r")

                    -- Sort locations by count
                    local locationList = {}
                    for _, locData in pairs(fishData.locations) do
                        table.insert(locationList, locData)
                    end
                    table.sort(locationList, function(a, b) return a.count > b.count end)

                    for i, locData in ipairs(locationList) do
                        if i > 5 then break end  -- Show max 5 locations
                        local location = locData.zone
                        if locData.subzone and locData.subzone ~= "" then
                            location = locData.zone .. " - " .. locData.subzone
                        end
                        GameTooltip:AddDoubleLine("  " .. location, "|cff00ff00" .. locData.count .. "|r", 0.8, 0.8, 0.8)
                    end
                end

                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cffff8080Right-click to purge this item|r")
                GameTooltip:Show()
            end)

            entry:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            frame.fishEntries[entryIndex] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, yOffset)
        entry.fishName = misc.name

        -- Right-click purges this item. The user decides what is junk; the addon
        -- never guesses, because nothing records whether an entry came from a
        -- bobber or a corpse.
        entry:SetScript("OnMouseUp", function(self, button)
            if button == "RightButton" and self.fishName and CFC.UI and CFC.UI.ShowPurgeDialog then
                CFC.UI:ShowPurgeDialog(self.fishName)
            end
        end)

        -- Try to get icon from cached data first (saved when item was caught)
        local itemTexture = nil
        if CFC.db.profile.fishData[misc.name] and CFC.db.profile.fishData[misc.name].icon then
            itemTexture = CFC.db.profile.fishData[misc.name].icon
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r Catch List - Item: " .. misc.name)
                print("|cffff8800[CFC Debug]|r   Using cached icon: " .. tostring(itemTexture))
            end
        end

        -- If no cached icon, try GetItemInfo with item name
        if not itemTexture then
            local itemName, itemLink, itemQuality, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount, itemEquipLoc, texture = GetItemInfo(misc.name)
            itemTexture = texture

            -- Debug logging for icon loading
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r Catch List - Item: " .. misc.name)
                print("|cffff8800[CFC Debug]|r   GetItemInfo returned: " .. tostring(itemName ~= nil))
                print("|cffff8800[CFC Debug]|r   Texture from GetItemInfo: " .. tostring(itemTexture))
            end

            -- If GetItemInfo gave us an itemLink, try using that for better icon results
            if not itemTexture and itemLink then
                local _, _, _, _, _, _, _, _, _, linkTexture = GetItemInfo(itemLink)
                if linkTexture then
                    itemTexture = linkTexture
                    if CFC.debug then
                        print("|cffff8800[CFC Debug]|r   Got texture from itemLink: " .. tostring(linkTexture))
                    end
                end
            end

            -- Cache the icon if we got it
            if itemTexture and CFC.db.profile.fishData[misc.name] then
                CFC.db.profile.fishData[misc.name].icon = itemTexture
                if CFC.debug then
                    print("|cffff8800[CFC Debug]|r   Cached icon for future use")
                end
            end
        end

        -- If still no texture, try to find the item in bags
        if not itemTexture then
            if CFC.debug then
                print("|cffff8800[CFC Debug]|r   Searching bags for item...")
            end

            -- Try to find item in player's bags
            local success, err = pcall(function()
                for bag = 0, 4 do
                    -- Use C_Container API for Anniversary Classic
                    local numSlots = 0
                    if C_Container and C_Container.GetContainerNumSlots then
                        numSlots = C_Container.GetContainerNumSlots(bag) or 0
                    elseif GetContainerNumSlots then
                        numSlots = GetContainerNumSlots(bag) or 0
                    end

                    for slot = 1, numSlots do
                        -- Get container item link
                        local containerItemLink = nil
                        if C_Container and C_Container.GetContainerItemLink then
                            containerItemLink = C_Container.GetContainerItemLink(bag, slot)
                        elseif GetContainerItemLink then
                            containerItemLink = GetContainerItemLink(bag, slot)
                        end

                        if containerItemLink then
                            local bagItemName = GetItemInfo(containerItemLink)
                            if bagItemName == misc.name then
                                -- Found the item, get its texture from the bag slot
                                local bagItemTexture = nil
                                if C_Container and C_Container.GetContainerItemInfo then
                                    local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
                                    if itemInfo and itemInfo.iconFileID then
                                        bagItemTexture = itemInfo.iconFileID
                                    end
                                elseif GetContainerItemInfo then
                                    bagItemTexture = GetContainerItemInfo(bag, slot)
                                end

                                if bagItemTexture then
                                    itemTexture = bagItemTexture

                                    -- Cache the icon for future use
                                    if CFC.db.profile.fishData[misc.name] then
                                        CFC.db.profile.fishData[misc.name].icon = bagItemTexture
                                    end

                                    if CFC.debug then
                                        print("|cffff8800[CFC Debug]|r   Found in bag " .. bag .. " slot " .. slot .. ", texture: " .. tostring(itemTexture))
                                        print("|cffff8800[CFC Debug]|r   Cached icon for future use")
                                    end
                                    return  -- Exit function early when found
                                end
                            end
                        end
                    end
                end
            end)

            if not success and CFC.debug then
                print("|cffff8800[CFC Debug]|r   Error scanning bags: " .. tostring(err))
            end

            -- If still no texture, use default misc icon
            if not itemTexture then
                itemTexture = "Interface\\Icons\\INV_Misc_QuestionMark"
                if CFC.debug then
                    print("|cffff8800[CFC Debug]|r   Item not in bags, using default misc icon")
                end
            end
        end

        -- Set icon (itemTexture is guaranteed to exist at this point)
        entry.icon:SetTexture(itemTexture)
        Theme.SetIconQuality(entry.icon, (select(3, GetItemInfo(misc.name))))
        if CFC.debug then
            print("|cffff8800[CFC Debug]|r   ✓ Icon set to: " .. tostring(itemTexture))
        end
        entry.icon:Show()

        local coloredName = CFC:GetColoredItemName(misc.name)
        entry.name:SetText(coloredName)
        entry.count:SetText("|cff00ff00" .. misc.count .. "|r caught")
        entry:Show()

        yOffset = yOffset - 35
        entryIndex = entryIndex + 1
    end

    frame.scrollChild:SetHeight(math.abs(yOffset))
end

-- Create Zones Tab (formerly History)
function UI:CreateHistoryTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- View toggle: your own catches, or the guide of where every fish lives
    local function CreateViewButton(label, view)
        local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        Theme.SkinButton(button)
        button:SetSize(110, 24)
        button:SetText(label)
        button:SetScript("OnClick", function()
            if historyView ~= view then
                historyView = view
                frame.scrollFrame:SetVerticalScroll(0)
                UI:UpdateHistory()
            end
        end)
        return button
    end
    frame.catchesButton = CreateViewButton("My Catches", "catches")
    frame.catchesButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -6)
    frame.guideButton = CreateViewButton("Fishing Guide", "guide")
    frame.guideButton:SetPoint("LEFT", frame.catchesButton, "RIGHT", 6, 0)

    -- Guide search (fish, zone, sub-zone or pool name)
    local ok, searchBox = pcall(CreateFrame, "EditBox", "CFCGuideSearchBox", frame, "SearchBoxTemplate")
    if not ok or not searchBox then
        searchBox = CreateFrame("EditBox", "CFCGuideSearchBoxLegacy", frame, "InputBoxTemplate")
        searchBox:SetScript("OnEscapePressed", searchBox.ClearFocus)
    end
    searchBox:SetSize(240, 22)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -30, -7)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(40)
    if searchBox.Instructions then
        searchBox.Instructions:SetText("Search fish, zone or pool")
    end
    searchBox:HookScript("OnTextChanged", function(self)
        local text = strtrim(self:GetText() or ""):lower()
        if text ~= guideSearch then
            guideSearch = text
            frame.scrollFrame:SetVerticalScroll(0)
            UI:UpdateFishingGuide()
        end
    end)
    searchBox:SetScript("OnEnterPressed", searchBox.ClearFocus)
    frame.searchBox = searchBox

    -- Scroll frame
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -38)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(550, 1)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    -- Fishing Guide rows (reused between redraws)
    frame.guideRows = {}

    -- Empty state text
    frame.emptyText = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.emptyText:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, -10)
    frame.emptyText:SetJustifyH("LEFT")
    frame.emptyText:SetWidth(530)
    frame.emptyText:SetText("No fish caught yet.")
    frame.emptyText:Hide()

    -- Frame pools for zone headers and fish entries
    frame.zoneHeaders = {}
    frame.fishEntries = {}

    mainFrame.historyFrame = frame
end

-- Helper: Get or create a zone header frame
function UI:GetZoneHeader(parent, index)
    local frame = parent.zoneHeaders[index]
    if frame then return frame end

    frame = CreateFrame("Button", nil, parent.scrollChild)
    frame:SetSize(540, 30)

    -- Background
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints()
    frame.bg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.6))

    -- Expand/collapse indicator
    frame.indicator = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.indicator:SetPoint("LEFT", frame, "LEFT", 8, 0)
    frame.indicator:SetWidth(16)
    frame.indicator:SetText("|cffffff00+|r")

    -- Zone name (gold)
    frame.zoneName = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.zoneName:SetPoint("LEFT", frame.indicator, "RIGHT", 6, 0)
    frame.zoneName:SetJustifyH("LEFT")
    frame.zoneName:SetWidth(320)

    -- Stats on right (gray)
    frame.stats = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.stats:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
    frame.stats:SetJustifyH("RIGHT")

    -- Separator line below
    frame.separator = frame:CreateTexture(nil, "ARTWORK")
    frame.separator:SetSize(540, 1)
    frame.separator:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    frame.separator:SetColorTexture(Theme.Color(Theme.GOLD, 0.5))

    -- Highlight on hover
    frame:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    -- Tooltip
    frame:SetScript("OnEnter", function(self)
        if not self.zoneData then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("|cffffff00" .. self.zoneData.name .. "|r")
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Total Fish Caught:", "|cff00ff00" .. self.zoneData.totalCatches .. "|r", 1, 1, 1)
        GameTooltip:AddDoubleLine("Unique Species:", "|cff00ff00" .. self.zoneData.uniqueFish .. "|r", 1, 1, 1)
        if self.zoneData.firstVisit and self.zoneData.firstVisit > 0 then
            GameTooltip:AddDoubleLine("First Visit:", "|cffaaaaaa" .. date("%m/%d/%Y", self.zoneData.firstVisit) .. "|r", 1, 1, 1)
        end
        if self.zoneData.lastVisit and self.zoneData.lastVisit > 0 then
            GameTooltip:AddDoubleLine("Last Visit:", "|cffaaaaaa" .. date("%m/%d/%Y", self.zoneData.lastVisit) .. "|r", 1, 1, 1)
        end

        -- Top fish in this zone
        if self.zoneData.fishList and #self.zoneData.fishList > 0 then
            local topFish = self.zoneData.fishList[1]
            local coloredName = CFC:GetColoredItemName(topFish.name)
            GameTooltip:AddDoubleLine("Top Fish:", coloredName .. " |cff00ff00(" .. topFish.count .. ")|r", 1, 1, 1)
        end

        -- Best hour for this zone
        local zoneCatches = CFC.Database:GetCatchesByZone(self.zoneData.name)
        local hourCounts = {}
        for h = 0, 23 do hourCounts[h] = 0 end
        for _, catch in ipairs(zoneCatches) do
            if catch.timestamp then
                local hour = tonumber(date("%H", catch.timestamp))
                if hour then
                    hourCounts[hour] = hourCounts[hour] + 1
                end
            end
        end
        local bestHour, bestCount = 0, 0
        for h = 0, 23 do
            if hourCounts[h] > bestCount then
                bestCount = hourCounts[h]
                bestHour = h
            end
        end
        if bestCount > 0 then
            local dh = bestHour
            local ap = "AM"
            if bestHour == 0 then dh = 12
            elseif bestHour == 12 then ap = "PM"
            elseif bestHour > 12 then dh = bestHour - 12; ap = "PM"
            end
            GameTooltip:AddDoubleLine("Best Hour:", "|cff88bbff" .. dh .. " " .. ap .. " (" .. bestCount .. " caught)|r", 1, 1, 1)
        end

        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    parent.zoneHeaders[index] = frame
    return frame
end

-- Helper: Get or create a fish entry frame
function UI:GetFishEntry(parent, index)
    local entry = parent.fishEntries[index]
    if entry then return entry end

    entry = CreateFrame("Frame", nil, parent.scrollChild)
    entry:SetSize(520, 28)

    -- Subtle background
    entry.bg = entry:CreateTexture(nil, "BACKGROUND")
    entry.bg:SetAllPoints()
    entry.bg:SetColorTexture(Theme.Color(Theme.BRONZE_DARK, 0.4))

    -- Fish icon
    entry.icon = entry:CreateTexture(nil, "ARTWORK")
    Theme.StyleIcon(entry, entry.icon)
    entry.icon:SetSize(24, 24)
    entry.icon:SetPoint("LEFT", entry, "LEFT", 10, 0)

    -- Fish name (color-coded by rarity)
    entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 0)
    entry.name:SetJustifyH("LEFT")
    entry.name:SetWidth(280)

    -- Catch count (green)
    entry.count = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    entry.count:SetPoint("RIGHT", entry, "RIGHT", -10, 0)

    -- Tooltip
    entry:EnableMouse(true)
    entry:SetScript("OnEnter", function(self)
        if not self.fishName then return end

        local fishData = CFC.db.profile.fishData[self.fishName]
        if not fishData then return end

        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

        -- Show item tooltip if available
        local itemName, itemLink = GetItemInfo(self.fishName)
        if itemLink then
            GameTooltip:SetHyperlink(itemLink)
        else
            GameTooltip:SetText(self.fishName, 1, 1, 1)
        end

        -- Catch statistics
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cffffff00Catch Statistics:|r")
        GameTooltip:AddDoubleLine("Total Caught:", "|cff00ff00" .. fishData.count .. "|r", 1, 1, 1)

        if self.zoneCatchCount then
            GameTooltip:AddDoubleLine("Caught Here:", "|cff00ff00" .. self.zoneCatchCount .. "|r", 1, 1, 1)
        end

        if fishData.firstCatch then
            GameTooltip:AddDoubleLine("First Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.firstCatch) .. "|r", 1, 1, 1)
        end

        if fishData.lastCatch then
            GameTooltip:AddDoubleLine("Last Caught:", "|cffaaaaaa" .. date("%m/%d/%Y", fishData.lastCatch) .. "|r", 1, 1, 1)
        end

        -- Best hour of day for this fish
        local hourCounts = {}
        for h = 0, 23 do hourCounts[h] = 0 end
        local catches = CFC.Database:GetCatchesByFish(self.fishName)
        for _, catch in ipairs(catches) do
            if catch.timestamp then
                local hour = tonumber(date("%H", catch.timestamp))
                if hour then
                    hourCounts[hour] = hourCounts[hour] + 1
                end
            end
        end
        local bestHour, bestCount = 0, 0
        for h = 0, 23 do
            if hourCounts[h] > bestCount then
                bestCount = hourCounts[h]
                bestHour = h
            end
        end
        if bestCount > 0 then
            local displayHour = bestHour
            local ampm = "AM"
            if bestHour == 0 then displayHour = 12
            elseif bestHour == 12 then ampm = "PM"
            elseif bestHour > 12 then displayHour = bestHour - 12; ampm = "PM"
            end
            GameTooltip:AddDoubleLine("Best Hour:", "|cff88bbff" .. displayHour .. " " .. ampm .. " (" .. bestCount .. " caught)|r", 1, 1, 1)
        end

        -- Top locations
        if fishData.locations and next(fishData.locations) then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cffffff00Top Locations:|r")

            local locationList = {}
            for _, locData in pairs(fishData.locations) do
                table.insert(locationList, locData)
            end
            table.sort(locationList, function(a, b) return a.count > b.count end)

            for i, locData in ipairs(locationList) do
                if i > 5 then break end
                local location = locData.zone
                if locData.subzone and locData.subzone ~= "" then
                    location = locData.zone .. " - " .. locData.subzone
                end
                GameTooltip:AddDoubleLine("  " .. location, "|cff00ff00" .. locData.count .. "|r", 0.8, 0.8, 0.8)
            end
        end

        GameTooltip:Show()
    end)

    entry:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    parent.fishEntries[index] = entry
    return entry
end

-- Helper: Get icon texture for a fish item
function UI:GetFishIcon(fishName)
    -- Try cached icon first
    if CFC.db.profile.fishData[fishName] and CFC.db.profile.fishData[fishName].icon then
        return CFC.db.profile.fishData[fishName].icon
    end

    -- Try GetItemInfo
    local _, _, _, _, _, _, _, _, _, texture = GetItemInfo(fishName)
    if texture then
        if CFC.db.profile.fishData[fishName] then
            CFC.db.profile.fishData[fishName].icon = texture
        end
        return texture
    end

    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Update Zones Tab (formerly History)
function UI:UpdateHistory()
    local frame = mainFrame.historyFrame

    Theme.SetSelected(frame.catchesButton, historyView == "catches")
    Theme.SetSelected(frame.guideButton, historyView == "guide")
    frame.searchBox:SetShown(historyView == "guide")

    if historyView == "guide" then
        UI:UpdateFishingGuide()
        return
    end
    for _, row in ipairs(frame.guideRows) do
        row:Hide()
    end

    local zones = CFC.Database:GetZoneFishSummary()

    -- Hide all existing elements
    for _, header in ipairs(frame.zoneHeaders) do
        header:Hide()
    end
    for _, entry in ipairs(frame.fishEntries) do
        entry:Hide()
    end

    -- Empty state
    if #zones == 0 then
        frame.emptyText:Show()
        frame.scrollChild:SetHeight(350)
        return
    end
    frame.emptyText:Hide()

    -- Calculate grand total for zone percentages
    local grandTotal = 0
    for _, zoneData in ipairs(zones) do
        grandTotal = grandTotal + zoneData.totalCatches
    end

    local yOffset = -5
    local headerIndex = 1
    local entryIndex = 1

    for _, zoneData in ipairs(zones) do
        -- Create/reuse zone header
        local header = self:GetZoneHeader(frame, headerIndex)
        header:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 5, yOffset)
        header.zoneData = zoneData

        local isExpanded = historyExpandedZones[zoneData.name]
        header.indicator:SetText(isExpanded and "|cffffff00-|r" or "|cffffff00+|r")
        header.zoneName:SetText("|cffffd700" .. zoneData.name .. "|r")

        -- Zone stats with % of total catches
        local zonePct = grandTotal > 0 and string.format("%.0f%%", (zoneData.totalCatches / grandTotal) * 100) or "0%"
        header.stats:SetText("|cffaaaaaa" .. zoneData.totalCatches .. " fish, " .. zoneData.uniqueFish .. " unique |cff88bbff(" .. zonePct .. ")|r")

        -- Click to toggle expand/collapse
        header:SetScript("OnClick", function()
            historyExpandedZones[zoneData.name] = not historyExpandedZones[zoneData.name]
            UI:UpdateHistory()
        end)

        header:Show()
        headerIndex = headerIndex + 1
        yOffset = yOffset - 32

        -- Show fish entries if expanded
        if isExpanded then
            for _, fishInfo in ipairs(zoneData.fishList) do
                local entry = self:GetFishEntry(frame, entryIndex)
                entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 25, yOffset)
                entry.fishName = fishInfo.name
                entry.zoneCatchCount = fishInfo.count

                -- Icon
                local iconTexture = self:GetFishIcon(fishInfo.name)
                entry.icon:SetTexture(iconTexture)
                Theme.SetIconQuality(entry.icon, (select(3, GetItemInfo(fishInfo.name))))
                entry.icon:Show()

                -- Color-coded name
                local coloredName = CFC:GetColoredItemName(fishInfo.name)
                entry.name:SetText(coloredName)

                -- Count with % of zone catches
                local fishPct = zoneData.totalCatches > 0 and string.format("%.0f%%", (fishInfo.count / zoneData.totalCatches) * 100) or "0%"
                entry.count:SetText("|cff00ff00" .. fishInfo.count .. "|r caught |cffaaaaaa(" .. fishPct .. ")|r")

                entry:Show()
                entryIndex = entryIndex + 1
                yOffset = yOffset - 30
            end
        end
    end

    frame.scrollChild:SetHeight(math.abs(yOffset) + 10)
end

-- ============================================================
-- Fishing Guide (Zones tab, second view): where every fish lives
-- ============================================================

local GUIDE_SECTIONS = {
    { kind = "zone", title = "Zones" },
    { kind = "pool", title = "Fishing Pools" },
    { kind = "special", title = "Special Catches" },
}

local function GuideMatch(text, query)
    return text ~= nil and text:lower():find(query, 1, true) ~= nil
end

-- Player's fishing skill including pole/lure bonuses, or nil if unknown
local function GetGuideSkill()
    local name, level, _, modifier = CFCCompat.GetFishingSkill()
    if not name or not level then
        return nil
    end
    return level + (modifier or 0), level, modifier or 0
end

-- Red below the skill to fish, yellow while fish can still get away, green after
local function GuideSkillColor(skill, clean, playerSkill)
    if not playerSkill or not skill then
        return "|cffffd700"
    elseif playerSkill >= (clean or skill) then
        return "|cff40ff40"
    elseif playerSkill >= skill then
        return "|cffffff00"
    end
    return "|cffff5050"
end

local function GuideSkillText(skill, clean)
    if not skill then
        return ""
    end
    return "Skill " .. skill .. " |cff888888/|r " .. clean .. " no escapes"
end

-- Which parts of a guide entry to show for the current search.
-- Returns groups, notes, or nil when nothing in the entry matches.
local function FilterGuideEntry(entry, query)
    if query == "" or GuideMatch(entry.name, query) or GuideMatch(entry.where, query)
        or GuideMatch(entry.continent, query) then
        return entry.groups or {}, entry.notes or {}
    end

    local groups, notes = {}, {}
    for _, group in ipairs(entry.groups or {}) do
        if GuideMatch(group.label, query) then
            table.insert(groups, group)
        else
            local fish = {}
            for _, f in ipairs(group.fish) do
                if GuideMatch(f[1], query) then
                    table.insert(fish, f)
                end
            end
            if #fish > 0 then
                table.insert(groups, { label = group.label, fish = fish, skill = group.skill, clean = group.clean })
            end
        end
    end
    for _, note in ipairs(entry.notes or {}) do
        if GuideMatch(note, query) then
            table.insert(notes, note)
        end
    end
    if #groups == 0 and #notes == 0 then
        return nil
    end
    return groups, notes
end

-- One reusable row: section title, entry header, water label, fish, or note
function UI:GetGuideRow(parent, index)
    local row = parent.guideRows[index]
    if row then return row end

    row = CreateFrame("Button", nil, parent.scrollChild)
    row:SetWidth(540)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()

    row.indicator = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.indicator:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.indicator:SetWidth(16)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    Theme.StyleIcon(row, row.icon)
    row.icon:SetSize(20, 20)

    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(true)

    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    row.right:SetJustifyH("RIGHT")

    row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.highlight:SetAllPoints()
    row.highlight:SetColorTexture(Theme.Color(Theme.GOLD_LIGHT, 0.12))

    row:SetScript("OnClick", function(self)
        if self.onClick then self.onClick(self) end
    end)
    row:SetScript("OnEnter", function(self)
        if self.onEnter then self.onEnter(self) end
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    parent.guideRows[index] = row
    return row
end

-- Reset a row to a given style. Returns the row for chaining.
local function SetupGuideRow(row, style, height)
    row.style = style
    row.onClick, row.onEnter = nil, nil
    row:SetHeight(height)
    row.indicator:SetText("")
    row.indicator:SetShown(style == "header")
    row.icon:SetShown(style == "fish")
    row.icon.cfcBorder:SetShown(style == "fish")
    row.right:SetText("")
    row.highlight:SetShown(style == "header" or style == "fish")

    row.text:ClearAllPoints()
    row.text:SetFontObject(style == "note" and "GameFontHighlightSmall" or "GameFontNormal")
    if style == "header" then
        row.bg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.6))
        row.text:SetPoint("LEFT", row.indicator, "RIGHT", 6, 0)
        row.text:SetWidth(250)
    elseif style == "section" then
        row.bg:SetColorTexture(0, 0, 0, 0)
        row.text:SetPoint("LEFT", row, "LEFT", 4, 0)
        row.text:SetWidth(500)
    elseif style == "label" then
        row.bg:SetColorTexture(0, 0, 0, 0)
        row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
        row.text:SetWidth(500)
    elseif style == "fish" then
        row.bg:SetColorTexture(Theme.Color(Theme.BRONZE_DARK, 0.4))
        row.icon:SetPoint("LEFT", row, "LEFT", 32, 0)
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.text:SetWidth(260)
    else -- note
        row.bg:SetColorTexture(0, 0, 0, 0)
        row.text:SetPoint("TOPLEFT", row, "TOPLEFT", 32, -2)
        row.text:SetWidth(490)
    end
    return row
end

-- Set the guide search text (fills the box, which redraws the guide)
function UI:SetGuideSearch(text)
    local frame = mainFrame and mainFrame.historyFrame
    if not frame then return end
    historyView = "guide"
    frame.searchBox:SetText(text or "")
    UI:UpdateHistory()
end

function UI:UpdateFishingGuide()
    local frame = mainFrame.historyFrame
    local guide = CFC.FishingGuide
    local query = guideSearch
    local playerSkill, baseSkill, skillBonus = GetGuideSkill()
    local fishData = CFC.db.profile.fishData

    -- The catches view shares the scroll child
    for _, header in ipairs(frame.zoneHeaders) do header:Hide() end
    for _, entry in ipairs(frame.fishEntries) do entry:Hide() end
    frame.emptyText:Hide()

    local rowIndex = 0
    local yOffset = -5
    local function AddRow(style, height)
        rowIndex = rowIndex + 1
        local row = SetupGuideRow(self:GetGuideRow(frame, rowIndex), style, height)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 5, yOffset)
        row:Show()
        yOffset = yOffset - height - 2
        return row
    end
    -- Wrapped text row that grows to fit
    local function AddNote(text)
        local row = AddRow("note", 16)
        row.text:SetText(text)
        local height = math.max(16, math.ceil(row.text:GetStringHeight()) + 4)
        if height > 16 then
            row:SetHeight(height)
            yOffset = yOffset - (height - 16)
        end
        return row
    end

    -- Collect matches per section first, so empty sections are skipped
    local matchCount = 0
    local sections = {}
    for _, section in ipairs(GUIDE_SECTIONS) do
        local list = {}
        for _, entry in ipairs(guide.entries) do
            if entry.kind == section.kind then
                local groups, notes = FilterGuideEntry(entry, query)
                if groups then
                    table.insert(list, { entry = entry, groups = groups, notes = notes })
                end
            end
        end
        if #list > 0 then
            matchCount = matchCount + #list
            table.insert(sections, { title = section.title, list = list })
        end
    end

    -- Summary line
    local summaryText
    if query ~= "" then
        if matchCount == 0 then
            summaryText = ("|cffff8080No zone, pool or fish matches \"" .. query .. "\".|r")
        else
            summaryText = ("|cffaaaaaa" .. matchCount .. (matchCount == 1 and " place" or " places")
                .. " match \"" .. query .. "\". Click a fish to see everywhere it's caught.|r")
        end
    elseif playerSkill then
        local bonus = skillBonus > 0 and (" (" .. baseSkill .. " +" .. skillBonus .. ")") or ""
        summaryText = ("|cffaaaaaaYour fishing skill: |cffffffff" .. playerSkill .. bonus
            .. "|r.  |cff40ff40Green|r: nothing escapes.  |cffffff00Yellow|r: some get away.  |cffff5050Red|r: too low.|r")
    else
        summaryText = ("|cffaaaaaaClick a zone to see its fish. Click a fish to see everywhere it's caught.|r")
    end
    AddNote(summaryText)

    for _, section in ipairs(sections) do
        local title = AddRow("section", 24)
        title.text:SetText("|cffffd700" .. section.title .. "|r")

        for _, match in ipairs(section.list) do
            local entry = match.entry
            local expanded = query ~= "" or guideExpanded[entry.name]

            -- Header
            local header = AddRow("header", 26)
            header.indicator:SetText(expanded and "|cffffff00-|r" or "|cffffff00+|r")
            header.text:SetText(GuideSkillColor(entry.skill, entry.clean, playerSkill) .. entry.name .. "|r")
            if entry.kind == "zone" then
                header.right:SetText("|cffaaaaaa" .. GuideSkillText(entry.skill, entry.clean) .. "|r")
            end
            header.onClick = function()
                if query == "" then
                    guideExpanded[entry.name] = not guideExpanded[entry.name]
                    UI:UpdateFishingGuide()
                end
            end
            header.onEnter = function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(entry.name, 1, 0.82, 0)
                if entry.continent then
                    GameTooltip:AddLine(entry.continent, 0.7, 0.7, 0.7)
                end
                if entry.where then
                    GameTooltip:AddLine(entry.where, 1, 1, 1, true)
                end
                if entry.skill then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddDoubleLine("Skill to fish:", entry.skill, 1, 1, 1, 1, 1, 1)
                    GameTooltip:AddDoubleLine("Nothing escapes at:", entry.clean, 1, 1, 1, 1, 1, 1)
                    if playerSkill then
                        GameTooltip:AddDoubleLine("Your skill:", playerSkill, 1, 1, 1, 1, 1, 1)
                    end
                end
                GameTooltip:Show()
            end

            if expanded then
                if entry.where and entry.kind == "pool" then
                    local where = AddRow("label", 18)
                    where.text:SetText("|cffaaaaaaFound in: |r|cffffffff" .. entry.where .. "|r")
                elseif entry.where then
                    local where = AddRow("label", 18)
                    where.text:SetText("|cffaaaaaa" .. entry.where .. "|r")
                end

                for _, group in ipairs(match.groups) do
                    local label = AddRow("label", 18)
                    local text = "|cffe0c070" .. group.label .. "|r"
                    if group.skill then
                        text = text .. "  " .. GuideSkillColor(group.skill, group.clean, playerSkill)
                            .. "(skill " .. group.skill .. " / " .. group.clean .. ")|r"
                    end
                    label.text:SetText(text)

                    for _, f in ipairs(group.fish) do
                        local fishName, chance = f[1], f[2]
                        local itemID = guide:GetItemID(fishName)
                        local row = AddRow("fish", 24)

                        local icon = itemID and CFCCompat.GetItemIcon(itemID)
                        row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                        local quality = itemID and C_Item and C_Item.GetItemQualityByID
                            and C_Item.GetItemQualityByID(itemID)
                        Theme.SetIconQuality(row.icon, quality)
                        local color = CFC.COLORS.QUALITY[quality or 1] or CFC.COLORS.QUALITY[1]
                        row.text:SetText(color .. fishName .. CFC.COLORS.RESET)

                        local parts = {}
                        local condition = guide.fishNotes[fishName]
                        if condition then
                            table.insert(parts, "|cff88bbff" .. condition .. "|r")
                        end
                        if chance then
                            table.insert(parts, "|cffaaaaaa~" .. chance .. "%|r")
                        end
                        local caught = fishData[fishName] and fishData[fishName].count
                        if caught and caught > 0 then
                            table.insert(parts, "|cff00ff00" .. caught .. " caught|r")
                        end
                        row.right:SetText(table.concat(parts, "  "))

                        row.onClick = function()
                            UI:SetGuideSearch(fishName)
                        end
                        row.onEnter = function(self)
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            if itemID then
                                GameTooltip:SetItemByID(itemID)
                            else
                                GameTooltip:SetText(fishName, 1, 1, 1)
                            end
                            GameTooltip:AddLine(" ")
                            if chance then
                                GameTooltip:AddLine("About " .. chance .. "% of catches here", 0.8, 0.8, 0.8)
                            end
                            if condition then
                                GameTooltip:AddLine(condition, 0.53, 0.73, 1)
                            end
                            if caught and caught > 0 then
                                GameTooltip:AddLine("You've caught " .. caught, 0, 1, 0)
                            end
                            GameTooltip:AddLine("Click to see everywhere it's caught", 1, 0.82, 0)
                            GameTooltip:Show()
                        end
                    end
                end

                for _, note in ipairs(match.notes) do
                    AddNote("|cffcccccc- " .. note .. "|r")
                end
            end
        end
    end

    -- Hide leftover rows from a longer previous list
    for i = rowIndex + 1, #frame.guideRows do
        frame.guideRows[i]:Hide()
    end

    frame.scrollChild:SetHeight(math.abs(yOffset) + 10)
end

-- Create a horizontal bar for graphs
function UI:CreateBar(parent, index)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(350, 18)

    -- Label (day name or week label)
    bar.label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.label:SetPoint("LEFT", bar, "LEFT", 0, 0)
    bar.label:SetWidth(80)
    bar.label:SetJustifyH("LEFT")

    -- Bar background: the game's cast bar art when the client has it
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetPoint("LEFT", bar.label, "RIGHT", 5, 0)
    bar.bg:SetSize(200, 14)
    bar.castBarArt = Theme.HasCastBarArt()
    if bar.castBarArt then
        bar.bg:SetAtlas(Theme.CAST_BAR.background)
        Theme.AddBorder(bar, bar.bg, { 0, 0, 0 }, 0.8)
    else
        bar.bg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.8))
        Theme.AddBorder(bar, bar.bg, Theme.GOLD, 0.8)
    end

    -- Bar fill
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetPoint("LEFT", bar.bg, "LEFT", 0, 0)
    bar.fill:SetHeight(14)
    UI:SetBarStyle(bar, Theme.CAST_BAR.channel, 0.0, 0.8, 0.4)  -- Green fill

    -- Value text
    bar.value = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.value:SetPoint("LEFT", bar.bg, "RIGHT", 5, 0)
    bar.value:SetWidth(50)
    bar.value:SetJustifyH("LEFT")

    return bar
end

-- Pick a bar's fill: a cast bar atlas (tinted when tintArt is set, for colors
-- the game has no fill for), or the r, g, b glossy fill on clients without the art
function UI:SetBarStyle(bar, atlas, r, g, b, tintArt)
    bar.fillAtlas = atlas
    bar.fillColor = { r, g, b }
    bar.tintArt = tintArt
    if not bar.castBarArt or not Theme.HasAtlas(atlas) then
        bar.castBarArt = false
        Theme.SetBarFill(bar.fill, r, g, b)
    end
    UI:SetBarValue(bar, bar.pct or 0)
end

-- Fill a bar to pct (0-1) of its 200px track
function UI:SetBarValue(bar, pct)
    pct = math.max(0, math.min(1, pct))
    bar.pct = pct
    local fillWidth = math.max(1, pct * 200)
    bar.fill:SetWidth(fillWidth)
    if bar.castBarArt then
        local c = bar.tintArt and bar.fillColor or {}
        Theme.SetCastBarFill(bar.fill, bar.fillAtlas, fillWidth / 200, c[1], c[2], c[3])
    end
end

-- Create Stats Tab
function UI:CreateStatsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Scroll frame for stats
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(550, 1)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    frame.statsText = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.statsText:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 10, -10)
    frame.statsText:SetJustifyH("LEFT")
    frame.statsText:SetWidth(530)

    -- Create bar graph containers
    frame.dailyBars = {}
    frame.weeklyBars = {}
    frame.hourlyBars = {}

    -- Hourly bars (top 5) with header
    frame.hourlyContainer = CreateFrame("Frame", nil, frame.scrollChild)
    frame.hourlyContainer:SetSize(400, 160)
    frame.hourlyHeader = frame.hourlyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.hourlyHeader:SetPoint("TOPLEFT", frame.hourlyContainer, "TOPLEFT", 0, 0)
    frame.hourlyHeader:SetTextColor(1, 0.82, 0, 1)  -- Gold
    frame.hourlySubheader = frame.hourlyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.hourlySubheader:SetPoint("TOPLEFT", frame.hourlyHeader, "BOTTOMLEFT", 0, -2)
    for i = 1, 5 do
        local bar = UI:CreateBar(frame.hourlyContainer, i)
        bar:SetPoint("TOPLEFT", frame.hourlyContainer, "TOPLEFT", 0, -35 - ((i-1) * 20))
        UI:SetBarStyle(bar, Theme.CAST_BAR.standard, 1.0, 0.6, 0.0)  -- Orange/yellow fill for hourly
        frame.hourlyBars[i] = bar
    end

    -- Daily bars (7 days) with header
    frame.dailyContainer = CreateFrame("Frame", nil, frame.scrollChild)
    frame.dailyContainer:SetSize(400, 200)
    frame.dailyHeader = frame.dailyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.dailyHeader:SetPoint("TOPLEFT", frame.dailyContainer, "TOPLEFT", 0, 0)
    frame.dailyHeader:SetTextColor(1, 0.82, 0, 1)  -- Gold
    frame.dailySubheader = frame.dailyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.dailySubheader:SetPoint("TOPLEFT", frame.dailyHeader, "BOTTOMLEFT", 0, -2)
    for i = 1, 7 do
        local bar = UI:CreateBar(frame.dailyContainer, i)
        bar:SetPoint("TOPLEFT", frame.dailyContainer, "TOPLEFT", 0, -35 - ((i-1) * 20))
        frame.dailyBars[i] = bar
    end

    -- Weekly bars (4 weeks) with header
    frame.weeklyContainer = CreateFrame("Frame", nil, frame.scrollChild)
    frame.weeklyContainer:SetSize(400, 140)
    frame.weeklyHeader = frame.weeklyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.weeklyHeader:SetPoint("TOPLEFT", frame.weeklyContainer, "TOPLEFT", 0, 0)
    frame.weeklyHeader:SetTextColor(1, 0.82, 0, 1)  -- Gold
    frame.weeklySubheader = frame.weeklyContainer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.weeklySubheader:SetPoint("TOPLEFT", frame.weeklyHeader, "BOTTOMLEFT", 0, -2)
    for i = 1, 4 do
        local bar = UI:CreateBar(frame.weeklyContainer, i)
        bar:SetPoint("TOPLEFT", frame.weeklyContainer, "TOPLEFT", 0, -35 - ((i-1) * 20))
        UI:SetBarStyle(bar, Theme.CAST_BAR.standard, 0.2, 0.6, 1.0, true)  -- Blue fill for weekly
        frame.weeklyBars[i] = bar
    end

    -- Create a separate text area positioned below the graph containers
    frame.bottomStatsText = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.bottomStatsText:SetPoint("TOPLEFT", frame.weeklyContainer, "BOTTOMLEFT", -10, -20)
    frame.bottomStatsText:SetJustifyH("LEFT")
    frame.bottomStatsText:SetWidth(530)

    mainFrame.statsFrame = frame
end

-- Update Stats Tab
function UI:UpdateStats()
    local frame = mainFrame.statsFrame
    local text = ""

    -- Fishing Skill
    text = text .. "|cffffd700Fishing Skill:|r\n"
    if CFC.db.profile.statistics.currentSkill and CFC.db.profile.statistics.currentSkill > 0 then
        text = text .. "Current: |cff00ff00" .. CFC.db.profile.statistics.currentSkill .. " / " .. CFC.db.profile.statistics.maxSkill .. "|r\n"

        -- Recent skill ups
        if CFC.db.profile.skillLevels and #CFC.db.profile.skillLevels > 0 then
            text = text .. "\nRecent Skill Increases:\n"
            local count = 0
            for i = #CFC.db.profile.skillLevels, 1, -1 do
                if count >= 5 then break end
                local skillUp = CFC.db.profile.skillLevels[i]
                text = text .. "  " .. skillUp.oldLevel .. " -> " .. skillUp.newLevel .. " (" .. skillUp.date .. ")\n"
                count = count + 1
            end
        end
    else
        text = text .. "Fishing skill not detected yet\n"
    end

    -- Get stats data
    local hourlyStats = CFC.Database:GetHourlyStats()
    local weeklyStats = CFC.Database:GetWeeklyStats()
    local monthlyStats = CFC.Database:GetMonthlyStats()

    -- Set up hourly header
    frame.hourlyHeader:SetText("Hourly Productivity (Top 5 Hours):")
    if hourlyStats.totalCatches > 0 then
        frame.hourlySubheader:SetText("Peak Period: |cff00ff00" .. hourlyStats.peakPeriod .. "|r")
    else
        frame.hourlySubheader:SetText("Peak Period: |cffaaaaaa-----|r")
    end

    -- Set up daily header
    frame.dailyHeader:SetText("Weekly Breakdown (Last 7 Days):")
    if weeklyStats.totalCatches > 0 then
        frame.dailySubheader:SetText("Total: |cff00ff00" .. weeklyStats.totalCatches .. "|r fish  |  Avg: |cff00ff00" .. string.format("%.1f", weeklyStats.averagePerDay) .. "|r/day")
    else
        frame.dailySubheader:SetText("No catches in the last 7 days")
    end

    -- Set up weekly header
    frame.weeklyHeader:SetText("Monthly Breakdown (Last 4 Weeks):")
    if monthlyStats.totalCatches > 0 then
        frame.weeklySubheader:SetText("Total: |cff00ff00" .. monthlyStats.totalCatches .. "|r fish  |  Avg: |cff00ff00" .. string.format("%.1f", monthlyStats.averagePerWeek) .. "|r/week")
    else
        frame.weeklySubheader:SetText("No catches in the last 4 weeks")
    end

    -- Update hourly bar graph
    local sortedHours = {}
    for h = 0, 23 do
        table.insert(sortedHours, hourlyStats.hours[h])
    end
    table.sort(sortedHours, function(a, b) return a.catches > b.catches end)

    local maxHourlyCatches = sortedHours[1] and sortedHours[1].catches or 1
    for i = 1, 5 do
        local bar = frame.hourlyBars[i]
        local hour = sortedHours[i]
        if hour and hour.catches > 0 then
            bar.label:SetText(hour.label)
            bar.value:SetText(hour.catches)
            UI:SetBarValue(bar, hour.catches / math.max(maxHourlyCatches, 1))
            bar:Show()
        else
            bar:Hide()
        end
    end

    -- Update daily bar graph
    local maxDailyCatches = weeklyStats.bestDayCount or 1
    for i, day in ipairs(weeklyStats.days) do
        local bar = frame.dailyBars[i]
        if bar then
            local dayLabel = day.daysAgo == 0 and "Today" or (day.daysAgo == 1 and "Yesterday" or day.name)
            bar.label:SetText(dayLabel)
            bar.value:SetText(day.catches)
            UI:SetBarValue(bar, day.catches / math.max(maxDailyCatches, 1))
            bar:Show()
        end
    end

    -- Update weekly bar graph
    local maxWeeklyCatches = monthlyStats.bestWeekCount or 1
    for i, week in ipairs(monthlyStats.weeks) do
        local bar = frame.weeklyBars[i]
        if bar then
            bar.label:SetText(week.label)
            bar.value:SetText(week.catches)
            UI:SetBarValue(bar, week.catches / math.max(maxWeeklyCatches, 1))
            bar:Show()
        end
    end

    -- Position the graph containers (clear previous points first)
    frame.hourlyContainer:ClearAllPoints()
    frame.dailyContainer:ClearAllPoints()
    frame.weeklyContainer:ClearAllPoints()

    frame.hourlyContainer:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 20, -150)
    frame.dailyContainer:SetPoint("TOPLEFT", frame.hourlyContainer, "BOTTOMLEFT", 0, -10)
    frame.weeklyContainer:SetPoint("TOPLEFT", frame.dailyContainer, "BOTTOMLEFT", 0, -10)

    -- Build bottom stats text (positioned via bottomStatsText font string)
    local bottomText = ""

    -- Fishing Poles Used
    bottomText = bottomText .. "|cffffd700Fishing Poles Used:|r\n"
    if CFC.db.profile.poleUsage then
        local poleList = {}
        for poleName, data in pairs(CFC.db.profile.poleUsage) do
            table.insert(poleList, data)
        end

        -- Sort by usage count
        table.sort(poleList, function(a, b) return a.count > b.count end)

        if #poleList > 0 then
            for _, pole in ipairs(poleList) do
                bottomText = bottomText .. pole.name .. ": |cff00ff00" .. pole.count .. " catches|r\n"
            end
        else
            bottomText = bottomText .. "No fishing poles tracked yet\n"
        end
    else
        bottomText = bottomText .. "No fishing poles tracked yet\n"
    end

    -- Fishing Lures Used
    bottomText = bottomText .. "\n|cffffd700Fishing Lures Used:|r\n"
    if CFC.db.profile.buffUsage then
        local buffList = {}
        for buffName, data in pairs(CFC.db.profile.buffUsage) do
            table.insert(buffList, data)
        end

        -- Sort by usage count
        table.sort(buffList, function(a, b) return a.count > b.count end)

        if #buffList > 0 then
            for _, buff in ipairs(buffList) do
                bottomText = bottomText .. buff.name .. ": |cff00ff00" .. buff.count .. " times|r\n"
            end
        else
            bottomText = bottomText .. "No fishing buffs tracked yet\n"
        end
    else
        bottomText = bottomText .. "No fishing buffs tracked yet\n"
    end

    -- Top fish
    bottomText = bottomText .. "\n|cffffd700Top 10 Most Caught Fish:|r\n"
    local fishList = CFC.Database:GetFishList()

    if #fishList > 0 then
        for i = 1, math.min(10, #fishList) do
            local fish = fishList[i]
            local coloredName = CFC:GetColoredItemName(fish.name)
            bottomText = bottomText .. i .. ". " .. coloredName .. " - |cff00ff00" .. fish.count .. "|r\n"
        end
    else
        bottomText = bottomText .. "No fish caught yet\n"
    end

    -- Top zones
    bottomText = bottomText .. "\n|cffffd700Fishing Zones:|r\n"
    local zones = CFC.Database:GetZoneList()

    if #zones > 0 then
        for i = 1, math.min(10, #zones) do
            local zone = zones[i]
            bottomText = bottomText .. i .. ". " .. zone.name .. " - |cff00ff00" .. zone.count .. "|r\n"
        end
    else
        bottomText = bottomText .. "No zones recorded yet\n"
    end

    frame.statsText:SetText(text)
    frame.bottomStatsText:SetText(bottomText)

    -- Scroll height = where the content actually ends. Graphs start 150px down
    -- with 10px gaps (see the container anchors above); the bottom text sits
    -- 20px under the weekly graph.
    local graphsBottom = 150 + frame.hourlyContainer:GetHeight() + 10
        + frame.dailyContainer:GetHeight() + 10 + frame.weeklyContainer:GetHeight()
    local contentBottom = graphsBottom + 20 + frame.bottomStatsText:GetStringHeight() + 20
    local topTextBottom = 10 + frame.statsText:GetStringHeight() + 10
    frame.scrollChild:SetHeight(math.max(contentBottom, topTextBottom))
end

-- Create Gear Sets Tab
-- Both sets live in the game's Equipment Manager; this tab shows them and can
-- save the fishing set, swap, or open the Equipment Manager.
function UI:CreateGearSetsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.title:SetText("Gear Sets")

    -- Description
    frame.desc = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.desc:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -4)
    frame.desc:SetWidth(560)
    frame.desc:SetJustifyH("LEFT")
    frame.desc:SetText("Gear sets use the game's Equipment Manager. To make your fishing set, put on your fishing gear and click Save Fishing Set, "
        .. "or build a set named |cff00ccffFishing|r yourself in the Equipment Manager (press C, then the Equipment Manager tab). "
        .. "Swapping out of fishing equips the set picked below. The default, |cffff8000" .. CFC.NORMAL_SET_NAME .. "|r, is saved from what you're wearing each time you swap to fishing.")

    -- Slot display order
    local slotOrder = { 16, 17, 1, 3, 5, 10, 7, 8, 9, 6, 15, 2, 11, 12, 13, 14 }
    local slotNames = {
        [1] = "Head", [2] = "Neck", [3] = "Shoulder",
        [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
        [9] = "Wrist", [10] = "Hands", [11] = "Ring 1", [12] = "Ring 2",
        [13] = "Trinket 1", [14] = "Trinket 2", [15] = "Back",
        [16] = "Main Hand", [17] = "Off Hand",
    }
    frame.slotOrder = slotOrder
    frame.slotNames = slotNames
    frame.activeSet = "fishing"

    -- Toggle buttons
    frame.combatToggle = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.combatToggle)
    frame.combatToggle:SetSize(80, 22)
    frame.combatToggle:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -8)
    frame.combatToggle:SetText("|cffff8000Normal|r")
    frame.combatToggle:SetScript("OnClick", function()
        frame.activeSet = "current"
        UI:UpdateGearSetsTab()
    end)

    frame.fishingToggle = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.fishingToggle)
    frame.fishingToggle:SetSize(80, 22)
    frame.fishingToggle:SetPoint("LEFT", frame.combatToggle, "RIGHT", 4, 0)
    frame.fishingToggle:SetText("|cff00ccffFishing|r")
    frame.fishingToggle:SetScript("OnClick", function()
        frame.activeSet = "fishing"
        UI:UpdateGearSetsTab()
    end)

    -- Swap Gear Button
    frame.swapGearBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.swapGearBtn)
    frame.swapGearBtn:SetSize(90, 22)
    frame.swapGearBtn:SetPoint("LEFT", frame.fishingToggle, "RIGHT", 4, 0)
    frame.swapGearBtn:SetText("Swap Gear")
    frame.swapGearBtn:SetScript("OnClick", function()
        CFC:SwapGear()
    end)

    -- Save button (fishing view only). Last in the row so hiding it leaves no gap.
    frame.saveBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.saveBtn)
    frame.saveBtn:SetSize(120, 22)
    frame.saveBtn:SetPoint("LEFT", frame.swapGearBtn, "RIGHT", 4, 0)
    frame.saveBtn:SetText("Save Fishing Set")
    frame.saveBtn:SetScript("OnClick", function()
        CFC:SaveFishingSet()
    end)

    -- Which set swapping out of fishing goes back to
    frame.normalLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.normalLabel:SetPoint("TOPLEFT", frame.combatToggle, "BOTTOMLEFT", 0, -12)
    frame.normalLabel:SetText("Swap back to:")

    local AUTO_NORMAL = "auto"
    frame.normalDropdown = Theme.CreateDropdown(frame, 240, {
        getOptions = function()
            local options = { { text = "|TInterface\\Icons\\INV_Gauntlets_19:14|t " .. CFC.NORMAL_SET_NAME .. " (automatic)", value = AUTO_NORMAL } }
            for _, set in ipairs(CFC:GetNormalSetCandidates()) do
                local icon = set.icon and ("|T" .. set.icon .. ":14|t ") or ""
                table.insert(options, { text = icon .. set.name, value = set.name })
            end
            return options
        end,
        getSelected = function()
            if CFC:UsesAutoNormalSet() then
                return AUTO_NORMAL
            end
            return CFC.db.profile.gearSets.normalSetName
        end,
        onSelect = function(value)
            CFC:SetNormalSetName(value ~= AUTO_NORMAL and value or nil)
            UI:UpdateGearSetsTab()
        end,
    })
    frame.normalDropdown:SetPoint("LEFT", frame.normalLabel, "RIGHT", 8, 0)

    -- Status line
    frame.statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.statusText:SetPoint("TOPLEFT", frame.normalLabel, "BOTTOMLEFT", 0, -12)
    frame.statusText:SetWidth(560)
    frame.statusText:SetJustifyH("LEFT")

    -- Item rows (single list, full width)
    local ROW_HEIGHT = 15
    local MAX_ROWS = 16
    frame.rows = {}
    for i = 1, MAX_ROWS do
        local row = {}
        row.icon = frame:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("TOPLEFT", frame.statusText, "BOTTOMLEFT", 0, -4 - ((i - 1) * ROW_HEIGHT))

        row.slot = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.slot:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
        row.slot:SetWidth(75)
        row.slot:SetJustifyH("LEFT")
        row.slot:SetFont("Fonts\\FRIZQT__.TTF", 10)

        row.name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetPoint("LEFT", row.slot, "RIGHT", 2, 0)
        row.name:SetWidth(380)
        row.name:SetJustifyH("LEFT")
        row.name:SetFont("Fonts\\FRIZQT__.TTF", 10)
        row.name:SetWordWrap(false)

        row.avail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.avail:SetPoint("LEFT", row.name, "RIGHT", 4, 0)
        row.avail:SetFont("Fonts\\FRIZQT__.TTF", 10)

        row.icon:Hide()
        row.slot:Hide()
        row.name:Hide()
        row.avail:Hide()
        frame.rows[i] = row
    end

    -- Store reference
    mainFrame.gearsets = frame

    -- Initial update
    UI:UpdateGearSetsTab()
end

-- Update Gear Sets Tab
function UI:UpdateGearSetsTab()
    local frame = mainFrame and mainFrame.gearsets
    if not frame or not frame:IsVisible() then
        return
    end

    local activeSet = frame.activeSet or "fishing"
    local validation = CFC:ValidateGearSet(activeSet)

    -- Update toggle highlights
    Theme.SetSelected(frame.combatToggle, activeSet == "current")
    Theme.SetSelected(frame.fishingToggle, activeSet ~= "current")
    frame.saveBtn:SetShown(activeSet ~= "current")
    frame.normalDropdown:GenerateMenu()

    -- Hide all rows
    for i = 1, #frame.rows do
        frame.rows[i].icon:Hide()
        frame.rows[i].slot:Hide()
        frame.rows[i].name:Hide()
        frame.rows[i].avail:Hide()
    end

    if not validation.setName then
        if activeSet == "current" then
            frame.statusText:SetText("|cffff0000No '" .. CFC.NORMAL_SET_NAME .. "' set yet|r - it's saved automatically the next time you swap to fishing.")
        else
            frame.statusText:SetText("|cffff0000No fishing set found|r - equip your fishing gear and click Save Fishing Set, or name a set 'Fishing' in the Equipment Manager.")
        end
    else
        -- Status line
        local setIcon = validation.icon and ("|T" .. validation.icon .. ":14|t ") or ""
        local setLabel = "Set: " .. setIcon .. "|cffffd100" .. validation.setName .. "|r   "
        if validation.missing > 0 then
            frame.statusText:SetText(setLabel .. "|cff00ff00" .. validation.available .. "|r/" .. validation.total .. " items available  |cffff0000(" .. validation.missing .. " missing)|r")
        else
            frame.statusText:SetText(setLabel .. "|cff00ff00" .. validation.total .. "/" .. validation.total .. " items available|r")
        end

        -- Populate rows
        local rowIndex = 0
        for _, slotID in ipairs(frame.slotOrder) do
            local item = validation.items[slotID]
            if item and rowIndex < #frame.rows then
                rowIndex = rowIndex + 1
                local row = frame.rows[rowIndex]

                if item.texture then
                    row.icon:SetTexture(item.texture)
                    row.icon:Show()
                end

                row.slot:SetText("|cff888888" .. (frame.slotNames[slotID] or "?") .. "|r")
                row.slot:Show()

                local color = ITEM_QUALITY_COLORS[item.quality] or ITEM_QUALITY_COLORS[1]
                row.name:SetText(color.hex .. item.name .. "|r")
                row.name:Show()

                if item.available then
                    row.avail:SetText("|cff00ff00OK|r")
                else
                    row.avail:SetText("|cffff0000X|r")
                end
                row.avail:Show()
            end
        end
    end

    -- Enable/disable swap button
    if CFC:HasGearSets() then
        frame.swapGearBtn:Enable()
    else
        frame.swapGearBtn:Disable()
    end
end

-- Create Lures Tab
function UI:CreateLuresTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.title:SetText("Lure")

    -- Description
    frame.desc = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.desc:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -10)
    frame.desc:SetWidth(560)
    frame.desc:SetJustifyH("LEFT")
    frame.desc:SetText("Select your preferred fishing lure. With Easy Cast enabled, casting will automatically apply your lure when needed.")

    -- Selected lure display
    frame.selectedLureLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.selectedLureLabel:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -20)
    frame.selectedLureLabel:SetText("Selected Lure:")

    frame.selectedLure = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    frame.selectedLure:SetPoint("TOPLEFT", frame.selectedLureLabel, "BOTTOMLEFT", 0, -10)
    frame.selectedLure:SetText("|cffaaaaaa(None selected)|r")

    -- Clear selection button (positioned next to label)
    frame.clearBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.clearBtn)
    frame.clearBtn:SetSize(100, 22)
    frame.clearBtn:SetPoint("LEFT", frame.selectedLureLabel, "RIGHT", 10, 0)
    frame.clearBtn:SetText("Clear")
    frame.clearBtn:SetScript("OnClick", function()
        CFC.db.profile.selectedLure = nil
        UI:UpdateLuresTab()

        -- Update the Apply Lure button macro on the HUD
        if CFC.hudFrame and CFC.hudFrame.UpdateApplyLureMacro then
            CFC.hudFrame.UpdateApplyLureMacro()
        end
    end)

    -- Lure selection buttons (every Forever lure, see CFC.LURES)
    local lureData = CFC.LURES

    -- Scroll frame for lure buttons
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame.selectedLure, "BOTTOMLEFT", 0, -15)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 10)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(frame.scrollFrame:GetWidth() or 540, #lureData * 40 + 10)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    local yOffset = 0
    for i, lure in ipairs(lureData) do
        local btn = CreateFrame("Button", nil, frame.scrollChild, "UIPanelButtonTemplate")
        Theme.SkinButton(btn)
        btn:SetSize(250, 30)
        btn:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 20, yOffset)

        btn:SetText(CFC:GetLureLabel(lure))

        btn:SetScript("OnClick", function()
            CFC.db.profile.selectedLure = lure.id
            UI:UpdateLuresTab()

            -- Update the Apply Lure button macro on the HUD
            if CFC.hudFrame and CFC.hudFrame.UpdateApplyLureMacro then
                CFC.hudFrame.UpdateApplyLureMacro()
            end
        end)

        yOffset = yOffset - 40
    end

    -- Easy Cast Status section (right side)
    frame.easyCastLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.easyCastLabel:SetPoint("TOPLEFT", frame.selectedLure, "BOTTOMLEFT", 310, -15)
    frame.easyCastLabel:SetText("Easy Cast Status:")
    frame.easyCastLabel:SetTextColor(1, 0.82, 0)

    frame.easyCastStatus = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.easyCastStatus:SetPoint("TOPLEFT", frame.easyCastLabel, "BOTTOMLEFT", 0, -10)

    frame.easyCastHint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.easyCastHint:SetPoint("TOPLEFT", frame.easyCastStatus, "BOTTOMLEFT", 0, -5)
    frame.easyCastHint:SetWidth(220)
    frame.easyCastHint:SetJustifyH("LEFT")

    -- Store reference
    mainFrame.luresFrame = frame
end

-- Update Lures Tab
function UI:UpdateLuresTab()
    local frame = mainFrame.luresFrame
    if not frame or not frame:IsVisible() then
        return
    end

    local selectedLureID = CFC.db.profile.selectedLure
    if selectedLureID then
        local lure = CFC.LURES_BY_ID[selectedLureID]
        frame.selectedLure:SetText(lure and CFC:GetLureLabel(lure) or "|cffaaaaaa(Unknown)|r")
    else
        frame.selectedLure:SetText("|cffaaaaaa(None selected)|r")
    end

    -- Update Easy Cast status
    if CFC.db.profile.settings.easyCast then
        frame.easyCastStatus:SetText("Enabled")
        frame.easyCastStatus:SetTextColor(0, 1, 0)  -- Green
        local castKey = CFC.db.profile.settings.easyCastKey
        if CFC.db.profile.settings.easyCastMode == "key" and castKey then
            frame.easyCastHint:SetText("Press " .. GetBindingText(castKey) .. " to apply lure and cast.")
        else
            frame.easyCastHint:SetText("Double right-click to apply lure and cast.")
        end
    else
        frame.easyCastStatus:SetText("Disabled")
        frame.easyCastStatus:SetTextColor(1, 0, 0)  -- Red
        frame.easyCastHint:SetText("Go to Settings tab to enable Easy Cast.")
    end
end

-- Create Goals Tab
function UI:CreateGoalsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.title:SetText("Fishing Goals")

    -- Description
    frame.desc = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.desc:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -8)
    frame.desc:SetWidth(560)
    frame.desc:SetJustifyH("LEFT")
    frame.desc:SetText("Set catch goals for specific fish. Progress is tracked per session and resets on logout/reload.")

    -- Fish selection dropdown
    frame.fishLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.fishLabel:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -15)
    frame.fishLabel:SetText("Fish:")

    frame.selectedFish = nil

    frame.fishDropdown = Theme.CreateDropdown(frame, 180, {
        defaultText = "Choose fish...",
        emptyText = "No fish caught yet",
        getOptions = GetFishDropdownOptions,
        getSelected = function() return frame.selectedFish end,
        onSelect = function(value) frame.selectedFish = value end,
    })
    frame.fishDropdown:SetPoint("LEFT", frame.fishLabel, "RIGHT", 8, 0)

    -- Target count input
    frame.targetLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.targetLabel:SetPoint("LEFT", frame.fishDropdown, "RIGHT", 10, 0)
    frame.targetLabel:SetText("Target:")

    frame.targetInput = CreateFrame("EditBox", "CFCGoalTargetInput", frame, "InputBoxTemplate")
    frame.targetInput:SetSize(50, 25)
    frame.targetInput:SetPoint("LEFT", frame.targetLabel, "RIGHT", 5, 0)
    frame.targetInput:SetAutoFocus(false)
    frame.targetInput:SetMaxLetters(4)
    frame.targetInput:SetNumeric(true)

    -- Add Goal button
    frame.addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.addButton)
    frame.addButton:SetSize(80, 25)
    frame.addButton:SetPoint("LEFT", frame.targetInput, "RIGHT", 8, 0)
    frame.addButton:SetText("Add Goal")
    frame.addButton:SetScript("OnClick", function()
        local fishName = frame.selectedFish
        local targetCount = tonumber(frame.targetInput:GetText())

        if not fishName then
            print("|cffff0000Classic Fishing Companion:|r Please select a fish first!")
            return
        end
        if not targetCount or targetCount <= 0 then
            print("|cffff0000Classic Fishing Companion:|r Please enter a valid target count!")
            return
        end

        -- Check for duplicates
        for _, goal in ipairs(CFC.db.profile.goals) do
            if goal.fishName == fishName then
                print("|cffff0000Classic Fishing Companion:|r Goal for " .. fishName .. " already exists!")
                return
            end
        end

        table.insert(CFC.db.profile.goals, {
            fishName = fishName,
            targetCount = targetCount,
            sessionCatches = 0,
        })

        CFC:Print("|cff00ff00Classic Fishing Companion:|r Goal added: Catch " .. targetCount .. " " .. fishName)

        -- Reset inputs
        frame.selectedFish = nil
        frame.targetInput:SetText("")
        frame.fishDropdown:GenerateMenu()

        UI:UpdateGoals()
        if CFC.HUD and CFC.HUD.Update then CFC.HUD:Update() end
    end)

    -- Active goals header
    frame.goalsHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.goalsHeader:SetPoint("TOPLEFT", frame.fishLabel, "BOTTOMLEFT", 0, -20)
    frame.goalsHeader:SetText("Active Goals:")

    -- Scroll frame for goals list
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame.goalsHeader, "BOTTOMLEFT", 0, -10)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 10)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(540, 400)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    frame.goalEntries = {}

    mainFrame.goalsFrame = frame
end

-- Update Goals Tab
function UI:UpdateGoals()
    local frame = mainFrame.goalsFrame
    if not frame or not frame:IsVisible() then return end

    -- Hide existing entries
    for _, entry in ipairs(frame.goalEntries) do
        entry:Hide()
    end

    local yOffset = -5
    for i, goal in ipairs(CFC.db.profile.goals) do
        local entry = frame.goalEntries[i]

        if not entry then
            entry = CreateFrame("Frame", nil, frame.scrollChild)
            entry:SetSize(520, 45)

            -- Icon
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
            Theme.StyleIcon(entry, entry.icon)
            entry.icon:SetSize(32, 32)
            entry.icon:SetPoint("LEFT", entry, "LEFT", 5, 0)

            -- Fish name
            entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 10)
            entry.name:SetJustifyH("LEFT")
            entry.name:SetWidth(150)

            -- Progress bar background
            entry.barBg = entry:CreateTexture(nil, "BACKGROUND")
            entry.barBg:SetPoint("LEFT", entry.icon, "RIGHT", 8, -8)
            entry.barBg:SetSize(200, 16)
            entry.barBg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.8))
            Theme.AddBorder(entry, entry.barBg, Theme.GOLD, 0.8)

            -- Progress bar fill
            entry.barFill = entry:CreateTexture(nil, "BORDER")
            entry.barFill:SetPoint("LEFT", entry.barBg, "LEFT", 0, 0)
            entry.barFill:SetHeight(16)
            Theme.SetBarFill(entry.barFill, Theme.Color(Theme.GOLD))

            -- Progress text
            entry.progress = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            entry.progress:SetPoint("CENTER", entry.barBg, "CENTER", 0, 0)

            -- Remove button
            entry.removeBtn = CreateFrame("Button", nil, entry, "UIPanelButtonTemplate")
            Theme.SkinButton(entry.removeBtn)
            entry.removeBtn:SetSize(65, 22)
            entry.removeBtn:SetPoint("LEFT", entry.barBg, "RIGHT", 10, 0)
            entry.removeBtn:SetText("Remove")

            frame.goalEntries[i] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, yOffset)

        -- Icon
        local iconTexture = self:GetFishIcon(goal.fishName)
        entry.icon:SetTexture(iconTexture)
        Theme.SetIconQuality(entry.icon, (select(3, GetItemInfo(goal.fishName))))

        -- Name
        local coloredName = CFC:GetColoredItemName(goal.fishName)
        entry.name:SetText(coloredName or goal.fishName)

        -- Progress
        local current = math.min(goal.sessionCatches or 0, goal.targetCount)
        local pct = current / goal.targetCount
        entry.barFill:SetWidth(math.max(1, pct * 200))

        if current >= goal.targetCount then
            Theme.SetBarFill(entry.barFill, 0.2, 0.8, 0.2)  -- Green when complete
            entry.progress:SetText("|cff00ff00" .. current .. " / " .. goal.targetCount .. " (Complete!)|r")
        else
            Theme.SetBarFill(entry.barFill, Theme.Color(Theme.GOLD))
            entry.progress:SetText(current .. " / " .. goal.targetCount)
        end

        -- Remove handler
        local goalIndex = i
        entry.removeBtn:SetScript("OnClick", function()
            local removed = CFC.db.profile.goals[goalIndex]
            table.remove(CFC.db.profile.goals, goalIndex)
            if removed then
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Goal removed: " .. removed.fishName)
            end
            UI:UpdateGoals()
            if CFC.HUD and CFC.HUD.Update then CFC.HUD:Update() end
        end)

        entry:Show()
        yOffset = yOffset - 50
    end

    -- Update scroll child height
    local totalHeight = math.max(400, #CFC.db.profile.goals * 50 + 10)
    frame.scrollChild:SetHeight(totalHeight)

    -- Reset scroll to top so newly added goals are visible
    frame.scrollFrame:SetVerticalScroll(0)
end

-- Create Release Tab (Catch & Release)
function UI:CreateReleaseTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.title:SetText("Catch & Release")

    -- Description
    frame.desc = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.desc:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -8)
    frame.desc:SetWidth(560)
    frame.desc:SetJustifyH("LEFT")
    frame.desc:SetText("Select fish to release (delete) from your bags. When you catch a fish on this list, press your Release Fish keybind to delete it. The fish will still be counted in your statistics.\n\nKeybind Setup: ESC > Settings > Key Bindings > scroll to \"Classic Fishing Companion\" > bind a key to \"Release Fish\". Requires a client restart after setting the keybind.")

    -- Fish selection dropdown
    frame.fishLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.fishLabel:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -15)
    frame.fishLabel:SetText("Fish:")

    frame.selectedFish = nil

    frame.fishDropdown = Theme.CreateDropdown(frame, 200, {
        defaultText = "Choose fish...",
        emptyText = "No fish caught yet",
        getOptions = GetFishDropdownOptions,
        getSelected = function() return frame.selectedFish end,
        onSelect = function(value) frame.selectedFish = value end,
    })
    frame.fishDropdown:SetPoint("LEFT", frame.fishLabel, "RIGHT", 8, 0)

    -- Add to Release List button
    frame.addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.addButton)
    frame.addButton:SetSize(120, 25)
    frame.addButton:SetPoint("LEFT", frame.fishDropdown, "RIGHT", 10, 0)
    frame.addButton:SetText("Add to List")
    frame.addButton:SetScript("OnClick", function()
        local fishName = frame.selectedFish
        if not fishName then
            print("|cffff0000Classic Fishing Companion:|r Please select a fish first!")
            return
        end

        if CFC.db.profile.releaseList[fishName] then
            print("|cffff0000Classic Fishing Companion:|r " .. fishName .. " is already on the release list!")
            return
        end

        CFC.db.profile.releaseList[fishName] = true
        CFC:Print("|cff00ff00Classic Fishing Companion:|r " .. fishName .. " added to release list.")

        frame.selectedFish = nil
        frame.fishDropdown:GenerateMenu()
        UI:UpdateReleaseList()
    end)

    -- Release list header
    frame.listHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.listHeader:SetPoint("TOPLEFT", frame.fishLabel, "BOTTOMLEFT", 0, -20)
    frame.listHeader:SetText("Release List:")

    -- Scroll frame
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame.listHeader, "BOTTOMLEFT", 0, -10)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 10)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(540, 400)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    frame.releaseEntries = {}

    mainFrame.releaseFrame = frame
end

-- Update Release List Tab
function UI:UpdateReleaseList()
    local frame = mainFrame.releaseFrame
    if not frame or not frame:IsVisible() then return end

    -- Hide existing entries
    for _, entry in ipairs(frame.releaseEntries) do
        entry:Hide()
    end

    -- Build sorted list from releaseList table
    local sortedList = {}
    for fishName, _ in pairs(CFC.db.profile.releaseList) do
        table.insert(sortedList, fishName)
    end
    table.sort(sortedList)

    local yOffset = -5
    for i, fishName in ipairs(sortedList) do
        local entry = frame.releaseEntries[i]

        if not entry then
            entry = CreateFrame("Frame", nil, frame.scrollChild)
            entry:SetSize(520, 30)

            -- Icon
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
            Theme.StyleIcon(entry, entry.icon)
            entry.icon:SetSize(24, 24)
            entry.icon:SetPoint("LEFT", entry, "LEFT", 5, 0)

            -- Fish name
            entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 0)
            entry.name:SetJustifyH("LEFT")
            entry.name:SetWidth(300)

            -- Remove button
            entry.removeBtn = CreateFrame("Button", nil, entry, "UIPanelButtonTemplate")
            Theme.SkinButton(entry.removeBtn)
            entry.removeBtn:SetSize(65, 22)
            entry.removeBtn:SetPoint("RIGHT", entry, "RIGHT", -5, 0)
            entry.removeBtn:SetText("Remove")

            frame.releaseEntries[i] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, yOffset)

        -- Icon
        local iconTexture = UI:GetFishIcon(fishName)
        entry.icon:SetTexture(iconTexture)
        Theme.SetIconQuality(entry.icon, (select(3, GetItemInfo(fishName))))

        -- Name
        local coloredName = CFC:GetColoredItemName(fishName)
        entry.name:SetText(coloredName or fishName)

        -- Remove handler
        local releaseName = fishName
        entry.removeBtn:SetScript("OnClick", function()
            CFC.db.profile.releaseList[releaseName] = nil
            CFC:Print("|cff00ff00Classic Fishing Companion:|r " .. releaseName .. " removed from release list.")
            UI:UpdateReleaseList()
        end)

        entry:Show()
        yOffset = yOffset - 35
    end

    local totalHeight = math.max(400, #sortedList * 35 + 10)
    frame.scrollChild:SetHeight(totalHeight)
end

-- Create Settings Tab
function UI:CreateSettingsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Scroll frame for settings
    frame.scrollFrame = Theme.CreateScrollFrame(frame)
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(530, 1650)  -- Increased for section headers, the Easy Cast key row and the food warning
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    -- Helper function to create section headers
    local function CreateSectionHeader(text, anchor, yOffset)
        local header = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        header:SetPoint("TOP", anchor, "BOTTOM", 0, yOffset)
        header:SetPoint("LEFT", frame.scrollChild, "LEFT", 5, 0)
        header:SetText("|cffffd700" .. text .. "|r")

        local line = frame.scrollChild:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -3)
        line:SetPoint("RIGHT", frame.scrollChild, "RIGHT", -20, 0)
        line:SetColorTexture(Theme.Color(Theme.GOLD, 0.5))

        return header
    end

    -- Settings title
    frame.title = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 5, -5)
    frame.title:SetText("Settings")

    -- About Button (top right)
    frame.aboutButton = CreateFrame("Button", "CFCAboutButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.aboutButton)
    frame.aboutButton:SetSize(80, 25)
    frame.aboutButton:SetPoint("TOPRIGHT", frame.scrollChild, "TOPRIGHT", -10, -5)
    frame.aboutButton:SetText("About")
    frame.aboutButton:SetScript("OnClick", function(self)
        StaticPopup_Show("CFC_ABOUT_DIALOG")
    end)

    -- =============================================
    -- GENERAL SECTION
    -- =============================================
    frame.generalHeader = CreateSectionHeader("General", frame.title, -20)

    -- Minimap Icon Checkbox
    frame.minimapCheck = CreateFrame("CheckButton", "CFCMinimapCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.minimapCheck:SetPoint("TOPLEFT", frame.generalHeader, "BOTTOMLEFT", 0, -15)
    frame.minimapCheck.text = frame.minimapCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.minimapCheck.text:SetPoint("LEFT", frame.minimapCheck, "RIGHT", 5, 0)
    frame.minimapCheck.text:SetText("Show Minimap Icon")

    frame.minimapCheck:SetScript("OnClick", function(self)
        local shouldShow = self:GetChecked()
        CFC.db.profile.minimap.hide = not shouldShow

        if CFC.minimapButton then
            if shouldShow then
                CFC.minimapButton:Show()
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimap button shown.")
            else
                CFC.minimapButton:Hide()
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimap button hidden. Open it from the addon list next to the minimap, or with /cfc.")
            end
        end
    end)

    -- Minimap description
    frame.minimapDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.minimapDesc:SetPoint("TOPLEFT", frame.minimapCheck, "BOTTOMLEFT", 25, -5)
    frame.minimapDesc:SetJustifyH("LEFT")
    frame.minimapDesc:SetWidth(500)
    frame.minimapDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.minimapDesc:SetText("Display the fishing companion icon on the minimap for quick access. Hidden or not, Classic Fishing Companion is always in the addon list next to the minimap.")

    -- Per-Character Mode Checkbox
    frame.perCharacterCheck = CreateFrame("CheckButton", "CFCPerCharacterCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.perCharacterCheck:SetPoint("TOPLEFT", frame.minimapDesc, "BOTTOMLEFT", -25, -20)
    frame.perCharacterCheck.text = frame.perCharacterCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.perCharacterCheck.text:SetPoint("LEFT", frame.perCharacterCheck, "RIGHT", 5, 0)
    frame.perCharacterCheck.text:SetText("Per-Character Statistics")

    frame.perCharacterCheck:SetScript("OnClick", function(self)
        local enabled = self:GetChecked()

        if enabled then
            -- Enabling per-character mode - show enable dialog with catch count
            local totalCatches = 0
            if ClassicFishingCompanionDB and ClassicFishingCompanionDB.profile and ClassicFishingCompanionDB.profile.statistics then
                totalCatches = ClassicFishingCompanionDB.profile.statistics.totalCatches or 0
            end
            StaticPopup_Show("CFC_PERCHAR_ENABLE", totalCatches)
        else
            -- Disabling per-character mode - show disable dialog
            StaticPopup_Show("CFC_PERCHAR_DISABLE")
        end
    end)

    -- Per-character description
    frame.perCharacterDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.perCharacterDesc:SetPoint("TOPLEFT", frame.perCharacterCheck, "BOTTOMLEFT", 25, -5)
    frame.perCharacterDesc:SetJustifyH("LEFT")
    frame.perCharacterDesc:SetWidth(500)
    frame.perCharacterDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.perCharacterDesc:SetText("Track fishing statistics separately for each character instead of account-wide. |cffff6600WARNING:|r Enabling this will start fresh statistics for this character!")

    -- =============================================
    -- ANNOUNCEMENTS SECTION
    -- =============================================
    frame.announcementsHeader = CreateSectionHeader("Announcements", frame.perCharacterDesc, -25)

    -- Announce Catches Checkbox
    frame.announceCatchesCheck = CreateFrame("CheckButton", "CFCAnnounceCatchesCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.announceCatchesCheck:SetPoint("TOPLEFT", frame.announcementsHeader, "BOTTOMLEFT", 0, -15)
    frame.announceCatchesCheck.text = frame.announceCatchesCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.announceCatchesCheck.text:SetPoint("LEFT", frame.announceCatchesCheck, "RIGHT", 5, 0)
    frame.announceCatchesCheck.text:SetText("Announce Fish Catches")

    frame.announceCatchesCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.announceCatches = self:GetChecked()
        if CFC.db.profile.settings.announceCatches then
            CFC:Print("|cff00ff00Classic Fishing Companion Announcements:|r Fish catch announcements |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion Announcements:|r Fish catch announcements |cffff0000disabled|r")
        end
    end)

    -- Announce catches description
    frame.announceCatchesDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.announceCatchesDesc:SetPoint("TOPLEFT", frame.announceCatchesCheck, "BOTTOMLEFT", 25, -5)
    frame.announceCatchesDesc:SetJustifyH("LEFT")
    frame.announceCatchesDesc:SetWidth(500)
    frame.announceCatchesDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.announceCatchesDesc:SetText("Display chat messages when you catch fish.")

    -- Announce Lures Checkbox
    frame.announceLuresCheck = CreateFrame("CheckButton", "CFCAnnounceLuresCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.announceLuresCheck:SetPoint("TOPLEFT", frame.announceCatchesDesc, "BOTTOMLEFT", -25, -20)
    frame.announceLuresCheck.text = frame.announceLuresCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.announceLuresCheck.text:SetPoint("LEFT", frame.announceLuresCheck, "RIGHT", 5, 0)
    frame.announceLuresCheck.text:SetText("Warn When Fishing Without Lure")

    frame.announceLuresCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.announceLures = self:GetChecked()
        if CFC.db.profile.settings.announceLures then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Missing lure warnings |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Missing lure warnings |cffff0000disabled|r")
        end
    end)

    -- Announce lures description
    frame.announceLuresDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.announceLuresDesc:SetPoint("TOPLEFT", frame.announceLuresCheck, "BOTTOMLEFT", 25, -5)
    frame.announceLuresDesc:SetJustifyH("LEFT")
    frame.announceLuresDesc:SetWidth(500)
    frame.announceLuresDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.announceLuresDesc:SetText("Show on-screen warning when fishing without a lure applied.")

    -- Lure Warning Interval Dropdown
    frame.lureIntervalLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.lureIntervalLabel:SetPoint("TOPLEFT", frame.announceLuresDesc, "BOTTOMLEFT", 0, -15)
    frame.lureIntervalLabel:SetText("Warning Interval:")

    local lureIntervals = {
        { text = "30 seconds", value = 30 },
        { text = "60 seconds", value = 60 },
        { text = "90 seconds", value = 90 },
    }
    frame.lureIntervalDropdown = Theme.CreateDropdown(frame.scrollChild, 120, {
        getOptions = function() return lureIntervals end,
        getSelected = function() return CFC.db.profile.settings.lureWarningInterval or 30 end,
        onSelect = function(interval)
            CFC.db.profile.settings.lureWarningInterval = interval
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Lure warning interval set to |cffffff00" .. interval .. " seconds|r")
        end,
    })
    frame.lureIntervalDropdown:SetPoint("LEFT", frame.lureIntervalLabel, "RIGHT", 8, 0)

    -- Fishing Food Warning Checkbox
    frame.foodWarningCheck = CreateFrame("CheckButton", "CFCFoodWarningCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.foodWarningCheck:SetPoint("TOPLEFT", frame.lureIntervalLabel, "BOTTOMLEFT", -25, -20)
    frame.foodWarningCheck.text = frame.foodWarningCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.foodWarningCheck.text:SetPoint("LEFT", frame.foodWarningCheck, "RIGHT", 5, 0)
    frame.foodWarningCheck.text:SetText("Warn When Fishing Food Wears Off")

    frame.foodWarningCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.warnFoodExpired = self:GetChecked()
        if CFC.db.profile.settings.warnFoodExpired then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Fishing food warnings |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Fishing food warnings |cffff0000disabled|r")
        end
    end)

    frame.foodWarningDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.foodWarningDesc:SetPoint("TOPLEFT", frame.foodWarningCheck, "BOTTOMLEFT", 25, -5)
    frame.foodWarningDesc:SetJustifyH("LEFT")
    frame.foodWarningDesc:SetWidth(500)
    frame.foodWarningDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.foodWarningDesc:SetText("Show an on-screen warning when the fishing skill bonus from food (like Bristle Whisker Catfish) runs out.")

    -- Announce Skill Ups Checkbox
    frame.announceSkillUpsCheck = CreateFrame("CheckButton", "CFCAnnounceSkillUpsCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.announceSkillUpsCheck:SetPoint("TOPLEFT", frame.foodWarningDesc, "BOTTOMLEFT", -25, -20)
    frame.announceSkillUpsCheck.text = frame.announceSkillUpsCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.announceSkillUpsCheck.text:SetPoint("LEFT", frame.announceSkillUpsCheck, "RIGHT", 5, 0)
    frame.announceSkillUpsCheck.text:SetText("Announce Fishing Skill Increases")

    frame.announceSkillUpsCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.announceSkillUps = self:GetChecked()
        if CFC.db.profile.settings.announceSkillUps then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Skill increase announcements |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Skill increase announcements |cffff0000disabled|r")
        end
    end)

    -- Announce skill ups description
    frame.announceSkillUpsDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.announceSkillUpsDesc:SetPoint("TOPLEFT", frame.announceSkillUpsCheck, "BOTTOMLEFT", 25, -5)
    frame.announceSkillUpsDesc:SetJustifyH("LEFT")
    frame.announceSkillUpsDesc:SetWidth(500)
    frame.announceSkillUpsDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.announceSkillUpsDesc:SetText("Display a chat message when your fishing skill increases.")

    -- Max Skill Announcement Checkbox
    frame.maxSkillCheck = CreateFrame("CheckButton", "CFCMaxSkillCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.maxSkillCheck:SetPoint("TOPLEFT", frame.announceSkillUpsDesc, "BOTTOMLEFT", -25, -30)
    frame.maxSkillCheck.text = frame.maxSkillCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.maxSkillCheck.text:SetPoint("LEFT", frame.maxSkillCheck, "RIGHT", 5, 0)
    frame.maxSkillCheck.text:SetText("Announce Max Skill (300)")

    frame.maxSkillCheck:SetScript("OnClick", function(self)
        local enabled = self:GetChecked()
        CFC.db.profile.settings.maxSkillAnnounceEnabled = enabled

        -- Enable/disable the dropdown
        if frame.maxSkillDropdown then
            frame.maxSkillDropdown:SetEnabled(enabled)
        end

        if enabled then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Max skill announcements |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Max skill announcements |cffff0000disabled|r")
        end
    end)

    -- Max Skill Announcement Channel Label
    frame.maxSkillLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.maxSkillLabel:SetPoint("TOPLEFT", frame.maxSkillCheck, "BOTTOMLEFT", 25, -10)
    frame.maxSkillLabel:SetText("Announce to:")
    frame.maxSkillLabel:SetTextColor(0.7, 0.7, 0.7)

    local maxSkillChannels = {
        { text = "Party", value = "PARTY" },
        { text = "Guild", value = "GUILD" },
    }

    frame.maxSkillDropdown = Theme.CreateDropdown(frame.scrollChild, 150, {
        getOptions = function() return maxSkillChannels end,
        getSelected = function() return CFC.db.profile.settings.maxSkillAnnounce end,
        onSelect = function(channel) CFC.db.profile.settings.maxSkillAnnounce = channel end,
    })
    frame.maxSkillDropdown:SetPoint("LEFT", frame.maxSkillLabel, "RIGHT", 8, 0)

    frame.maxSkillDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.maxSkillDesc:SetPoint("TOPLEFT", frame.maxSkillLabel, "BOTTOMLEFT", 10, -30)
    frame.maxSkillDesc:SetJustifyH("LEFT")
    frame.maxSkillDesc:SetWidth(500)
    frame.maxSkillDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.maxSkillDesc:SetText("Celebrate reaching max fishing skill by announcing to a chat channel.")

    -- Milestone Announcement Checkbox
    frame.milestonesCheck = CreateFrame("CheckButton", "CFCMilestonesCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.milestonesCheck:SetPoint("TOPLEFT", frame.maxSkillDesc, "BOTTOMLEFT", -25, -30)
    frame.milestonesCheck.text = frame.milestonesCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.milestonesCheck.text:SetPoint("LEFT", frame.milestonesCheck, "RIGHT", 5, 0)
    frame.milestonesCheck.text:SetText("Announce Milestones")

    frame.milestonesCheck:SetScript("OnClick", function(self)
        local enabled = self:GetChecked()
        CFC.db.profile.settings.milestonesAnnounceEnabled = enabled

        -- Enable/disable the dropdown
        if frame.milestonesDropdown then
            frame.milestonesDropdown:SetEnabled(enabled)
        end

        if enabled then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Milestone announcements |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Milestone announcements |cffff0000disabled|r")
        end
    end)

    -- Milestone Announcement Channel Label
    frame.milestonesLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.milestonesLabel:SetPoint("TOPLEFT", frame.milestonesCheck, "BOTTOMLEFT", 25, -10)
    frame.milestonesLabel:SetText("Announce to:")
    frame.milestonesLabel:SetTextColor(0.7, 0.7, 0.7)

    local milestonesChannels = {
        { text = "Party", value = "PARTY" },
        { text = "Guild", value = "GUILD" },
    }

    frame.milestonesDropdown = Theme.CreateDropdown(frame.scrollChild, 150, {
        getOptions = function() return milestonesChannels end,
        getSelected = function() return CFC.db.profile.settings.milestonesAnnounce end,
        onSelect = function(channel) CFC.db.profile.settings.milestonesAnnounce = channel end,
    })
    frame.milestonesDropdown:SetPoint("LEFT", frame.milestonesLabel, "RIGHT", 8, 0)

    frame.milestonesDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.milestonesDesc:SetPoint("TOPLEFT", frame.milestonesCheck, "BOTTOMLEFT", 25, -35)
    frame.milestonesDesc:SetJustifyH("LEFT")
    frame.milestonesDesc:SetWidth(500)
    frame.milestonesDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.milestonesDesc:SetText("Share your fishing achievements by announcing when you reach catch milestones (100, 250, 500, 1000, 2500, 5000, 10000, etc.).")

    -- Quiet Mode Checkbox
    frame.quietModeCheck = CreateFrame("CheckButton", "CFCQuietModeCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.quietModeCheck:SetPoint("TOPLEFT", frame.milestonesDesc, "BOTTOMLEFT", -25, -20)
    frame.quietModeCheck.text = frame.quietModeCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.quietModeCheck.text:SetPoint("LEFT", frame.quietModeCheck, "RIGHT", 5, 0)
    frame.quietModeCheck.text:SetText("Quiet Mode")

    frame.quietModeCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.quietMode = self:GetChecked()
        if CFC.db.profile.settings.quietMode then
            print("|cff00ff00Classic Fishing Companion:|r Quiet Mode |cff00ff00enabled|r - chat messages suppressed")
        else
            print("|cff00ff00Classic Fishing Companion:|r Quiet Mode |cffff0000disabled|r - chat messages restored")
        end
    end)

    -- Quiet Mode description
    frame.quietModeDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.quietModeDesc:SetPoint("TOPLEFT", frame.quietModeCheck, "BOTTOMLEFT", 25, -5)
    frame.quietModeDesc:SetJustifyH("LEFT")
    frame.quietModeDesc:SetWidth(500)
    frame.quietModeDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.quietModeDesc:SetText("Suppress all chat messages except errors and warnings.")

    -- =============================================
    -- HUD SETTINGS SECTION
    -- =============================================
    frame.hudHeader = CreateSectionHeader("HUD Settings", frame.quietModeDesc, -25)

    -- Show Stats HUD Checkbox
    frame.showHUDCheck = CreateFrame("CheckButton", "CFCShowHUDCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.showHUDCheck:SetPoint("TOPLEFT", frame.hudHeader, "BOTTOMLEFT", 0, -15)
    frame.showHUDCheck.text = frame.showHUDCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.showHUDCheck.text:SetPoint("LEFT", frame.showHUDCheck, "RIGHT", 5, 0)
    frame.showHUDCheck.text:SetText("Show Stats HUD")

    frame.showHUDCheck:SetScript("OnClick", function(self)
        if CFC.HUD and CFC.HUD.ToggleShow then
            CFC.HUD:ToggleShow()
        end
        -- Update lock checkbox state
        if mainFrame.settingsFrame.lockHUDCheck then
            mainFrame.settingsFrame.lockHUDCheck:SetEnabled(self:GetChecked())
        end
    end)

    -- Show HUD description
    frame.showHUDDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.showHUDDesc:SetPoint("TOPLEFT", frame.showHUDCheck, "BOTTOMLEFT", 25, -5)
    frame.showHUDDesc:SetJustifyH("LEFT")
    frame.showHUDDesc:SetWidth(500)
    frame.showHUDDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.showHUDDesc:SetText("Display an on-screen stats window showing session catches, total catches, fish/hour, skill, and current buff.")

    -- Lock Stats HUD Checkbox
    frame.lockHUDCheck = CreateFrame("CheckButton", "CFCLockHUDCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.lockHUDCheck:SetPoint("TOPLEFT", frame.showHUDDesc, "BOTTOMLEFT", -25, -20)
    frame.lockHUDCheck.text = frame.lockHUDCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.lockHUDCheck.text:SetPoint("LEFT", frame.lockHUDCheck, "RIGHT", 5, 0)
    frame.lockHUDCheck.text:SetText("Lock Stats HUD")

    frame.lockHUDCheck:SetScript("OnClick", function(self)
        if CFC.HUD and CFC.HUD.ToggleLock then
            CFC.HUD:ToggleLock()
        end
    end)

    -- Lock HUD description
    frame.lockHUDDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.lockHUDDesc:SetPoint("TOPLEFT", frame.lockHUDCheck, "BOTTOMLEFT", 25, -5)
    frame.lockHUDDesc:SetJustifyH("LEFT")
    frame.lockHUDDesc:SetWidth(500)
    frame.lockHUDDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.lockHUDDesc:SetText("Lock the stats HUD in place to prevent accidental dragging. Unlock to reposition.")

    -- Minimal HUD Checkbox
    frame.minimalHUDCheck = CreateFrame("CheckButton", "CFCMinimalHUDCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.minimalHUDCheck:SetPoint("TOPLEFT", frame.lockHUDDesc, "BOTTOMLEFT", -25, -20)
    frame.minimalHUDCheck.text = frame.minimalHUDCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.minimalHUDCheck.text:SetPoint("LEFT", frame.minimalHUDCheck, "RIGHT", 5, 0)
    frame.minimalHUDCheck.text:SetText("Minimal HUD")

    frame.minimalHUDCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.minimalHUD = self:GetChecked()
        -- Mutual exclusion with text-only mode
        if CFC.db.profile.settings.minimalHUD then
            CFC.db.profile.settings.textOnlyHUD = false
            frame.textOnlyHUDCheck:SetChecked(false)
        end
        if CFC.HUD and CFC.HUD.ApplyMinimalMode then
            CFC.HUD:ApplyMinimalMode()
        end
        if CFC.HUD and CFC.HUD.ApplyButtonVisibility then
            CFC.HUD:ApplyButtonVisibility()
        end
        if CFC.HUD and CFC.HUD.UpdateLockState then
            CFC.HUD:UpdateLockState()
        end
        if CFC.db.profile.settings.minimalHUD then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimal HUD |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimal HUD |cffff0000disabled|r")
        end
    end)

    -- Minimal HUD description
    frame.minimalHUDDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.minimalHUDDesc:SetPoint("TOPLEFT", frame.minimalHUDCheck, "BOTTOMLEFT", 25, -5)
    frame.minimalHUDDesc:SetJustifyH("LEFT")
    frame.minimalHUDDesc:SetWidth(500)
    frame.minimalHUDDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.minimalHUDDesc:SetText("Remove the border and make the background more translucent for a cleaner look.")

    -- Text Only HUD Checkbox
    frame.textOnlyHUDCheck = CreateFrame("CheckButton", "CFCTextOnlyHUDCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.textOnlyHUDCheck:SetPoint("TOPLEFT", frame.minimalHUDDesc, "BOTTOMLEFT", -25, -20)
    frame.textOnlyHUDCheck.text = frame.textOnlyHUDCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.textOnlyHUDCheck.text:SetPoint("LEFT", frame.textOnlyHUDCheck, "RIGHT", 5, 0)
    frame.textOnlyHUDCheck.text:SetText("Text Only HUD")

    frame.textOnlyHUDCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.textOnlyHUD = self:GetChecked()
        -- Mutual exclusion with minimal mode
        if CFC.db.profile.settings.textOnlyHUD then
            CFC.db.profile.settings.minimalHUD = false
            frame.minimalHUDCheck:SetChecked(false)
        end
        if CFC.HUD and CFC.HUD.ApplyMinimalMode then
            CFC.HUD:ApplyMinimalMode()
        end
        if CFC.HUD and CFC.HUD.ApplyButtonVisibility then
            CFC.HUD:ApplyButtonVisibility()
        end
        if CFC.HUD and CFC.HUD.UpdateLockState then
            CFC.HUD:UpdateLockState()
        end
        if CFC.db.profile.settings.textOnlyHUD then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Text Only HUD |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Text Only HUD |cffff0000disabled|r")
        end
    end)

    -- Text Only HUD description
    frame.textOnlyHUDDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.textOnlyHUDDesc:SetPoint("TOPLEFT", frame.textOnlyHUDCheck, "BOTTOMLEFT", 25, -5)
    frame.textOnlyHUDDesc:SetJustifyH("LEFT")
    frame.textOnlyHUDDesc:SetWidth(500)
    frame.textOnlyHUDDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.textOnlyHUDDesc:SetText("Show only floating text with no background or border. Hover to reveal the HUD outline and buttons.")

    -- Auto-Swap Gear on HUD Toggle Checkbox
    frame.autoSwapCheck = CreateFrame("CheckButton", "CFCAutoSwapCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.autoSwapCheck:SetPoint("TOPLEFT", frame.textOnlyHUDDesc, "BOTTOMLEFT", -25, -20)
    frame.autoSwapCheck.text = frame.autoSwapCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.autoSwapCheck.text:SetPoint("LEFT", frame.autoSwapCheck, "RIGHT", 5, 0)
    frame.autoSwapCheck.text:SetText("Auto-Swap Gear on HUD Toggle")

    frame.autoSwapCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.autoSwapOnHUD = self:GetChecked()
        if CFC.db.profile.settings.autoSwapOnHUD then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-swap gear on HUD toggle |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-swap gear on HUD toggle |cffff0000disabled|r")
        end
    end)

    -- Auto-Swap description
    frame.autoSwapDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.autoSwapDesc:SetPoint("TOPLEFT", frame.autoSwapCheck, "BOTTOMLEFT", 25, -5)
    frame.autoSwapDesc:SetJustifyH("LEFT")
    frame.autoSwapDesc:SetWidth(500)
    frame.autoSwapDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.autoSwapDesc:SetText("Automatically swap to fishing gear when showing HUD (right-click minimap), and swap to current gear when hiding HUD. Requires fishing gear set to be saved.")

    -- HUD Scale Slider
    frame.hudScaleLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.hudScaleLabel:SetPoint("TOPLEFT", frame.autoSwapDesc, "BOTTOMLEFT", -25, -25)
    frame.hudScaleLabel:SetText("HUD Scale")

    frame.hudScaleSlider = CreateFrame("Slider", "CFCHUDScaleSlider", frame.scrollChild, "OptionsSliderTemplate")
    frame.hudScaleSlider:SetPoint("TOPLEFT", frame.hudScaleLabel, "BOTTOMLEFT", 0, -10)
    frame.hudScaleSlider:SetWidth(200)
    frame.hudScaleSlider:SetHeight(17)
    frame.hudScaleSlider:SetMinMaxValues(75, 150)
    frame.hudScaleSlider:SetValueStep(5)
    frame.hudScaleSlider:SetObeyStepOnDrag(true)

    -- Add visible track background
    local trackBg = frame.hudScaleSlider:CreateTexture(nil, "BACKGROUND")
    trackBg:SetHeight(8)
    trackBg:SetPoint("LEFT", frame.hudScaleSlider, "LEFT", 0, 0)
    trackBg:SetPoint("RIGHT", frame.hudScaleSlider, "RIGHT", 0, 0)
    trackBg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.8))

    -- Add filled portion of the track
    frame.hudScaleSlider.fill = frame.hudScaleSlider:CreateTexture(nil, "ARTWORK")
    frame.hudScaleSlider.fill:SetHeight(8)
    frame.hudScaleSlider.fill:SetPoint("LEFT", frame.hudScaleSlider, "LEFT", 0, 0)
    -- End the fill at the thumb; the thumb doesn't travel the slider's full width
    frame.hudScaleSlider.fill:SetPoint("RIGHT", frame.hudScaleSlider:GetThumbTexture(), "CENTER", 0, 0)
    frame.hudScaleSlider.fill:SetColorTexture(Theme.Color(Theme.GOLD_LIGHT, 0.8))

    frame.hudScaleSlider.Low = frame.hudScaleSlider.Low or _G["CFCHUDScaleSliderLow"]
    frame.hudScaleSlider.High = frame.hudScaleSlider.High or _G["CFCHUDScaleSliderHigh"]
    frame.hudScaleSlider.Text = frame.hudScaleSlider.Text or _G["CFCHUDScaleSliderText"]
    if frame.hudScaleSlider.Low then frame.hudScaleSlider.Low:SetText("75%") end
    if frame.hudScaleSlider.High then frame.hudScaleSlider.High:SetText("150%") end

    frame.hudScaleSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value / 5 + 0.5) * 5  -- Snap to 5% increments
        CFC.db.profile.hud.scale = value / 100
        if frame.hudScaleSlider.Text then
            frame.hudScaleSlider.Text:SetText(value .. "%")
        end
        if CFC.HUD and CFC.HUD.ApplyScale then
            CFC.HUD:ApplyScale()
        end
    end)

    -- HUD Scale description
    frame.hudScaleDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.hudScaleDesc:SetPoint("TOPLEFT", frame.hudScaleSlider, "BOTTOMLEFT", 0, -15)
    frame.hudScaleDesc:SetJustifyH("LEFT")
    frame.hudScaleDesc:SetWidth(500)
    frame.hudScaleDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.hudScaleDesc:SetText("Adjust the size of the Stats HUD.")

    -- Show Lure Button Checkbox
    frame.showLureButtonCheck = CreateFrame("CheckButton", "CFCShowLureButtonCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.showLureButtonCheck:SetPoint("TOPLEFT", frame.hudScaleDesc, "BOTTOMLEFT", 0, -15)
    frame.showLureButtonCheck.text = frame.showLureButtonCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.showLureButtonCheck.text:SetPoint("LEFT", frame.showLureButtonCheck, "RIGHT", 5, 0)
    frame.showLureButtonCheck.text:SetText("Show Lure Button on HUD")

    frame.showLureButtonCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.hudShowLureButton = self:GetChecked()
        if CFC.HUD and CFC.HUD.ApplyButtonVisibility then
            CFC.HUD:ApplyButtonVisibility()
        end
        if CFC.db.profile.settings.hudShowLureButton then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r HUD lure button |cff00ff00shown|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r HUD lure button |cffff0000hidden|r")
        end
    end)

    -- Show Swap Button Checkbox
    frame.showSwapButtonCheck = CreateFrame("CheckButton", "CFCShowSwapButtonCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.showSwapButtonCheck:SetPoint("TOPLEFT", frame.showLureButtonCheck, "BOTTOMLEFT", 0, -5)
    frame.showSwapButtonCheck.text = frame.showSwapButtonCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.showSwapButtonCheck.text:SetPoint("LEFT", frame.showSwapButtonCheck, "RIGHT", 5, 0)
    frame.showSwapButtonCheck.text:SetText("Show Swap Button on HUD")

    frame.showSwapButtonCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.hudShowSwapButton = self:GetChecked()
        if CFC.HUD and CFC.HUD.ApplyButtonVisibility then
            CFC.HUD:ApplyButtonVisibility()
        end
        if CFC.db.profile.settings.hudShowSwapButton then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r HUD swap button |cff00ff00shown|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r HUD swap button |cffff0000hidden|r")
        end
    end)

    -- Button visibility description
    frame.hudButtonDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.hudButtonDesc:SetPoint("TOPLEFT", frame.showSwapButtonCheck, "BOTTOMLEFT", 25, -5)
    frame.hudButtonDesc:SetJustifyH("LEFT")
    frame.hudButtonDesc:SetWidth(500)
    frame.hudButtonDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.hudButtonDesc:SetText("Hide buttons to make the HUD more compact.")

    -- =============================================
    -- EASY CAST SECTION
    -- =============================================
    frame.easyCastHeader = CreateSectionHeader("Easy Cast", frame.hudButtonDesc, -25)

    -- Easy Cast Checkbox
    frame.easyCastCheck = CreateFrame("CheckButton", "CFCEasyCastCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.easyCastCheck:SetPoint("TOPLEFT", frame.easyCastHeader, "BOTTOMLEFT", 0, -15)
    frame.easyCastCheck.text = frame.easyCastCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.easyCastCheck.text:SetPoint("LEFT", frame.easyCastCheck, "RIGHT", 5, 0)
    frame.easyCastCheck.text:SetText("Enable Easy Cast")

    frame.easyCastCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.easyCast = self:GetChecked()
        if CFC.db.profile.settings.easyCast then
            local key = CFC.db.profile.settings.easyCastKey
            if CFC.db.profile.settings.easyCastMode == "key" and key then
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Easy Cast |cff00ff00enabled|r - press " .. GetBindingText(key) .. " to fish!")
            else
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Easy Cast |cff00ff00enabled|r - double right-click to fish!")
            end
        else
            CFC:ClearEasyCastBinding()
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Easy Cast |cffff0000disabled|r")
        end
        frame.UpdateEasyCastControls()
    end)

    -- Easy Cast description
    frame.easyCastDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.easyCastDesc:SetPoint("TOPLEFT", frame.easyCastCheck, "BOTTOMLEFT", 25, -5)
    frame.easyCastDesc:SetJustifyH("LEFT")
    frame.easyCastDesc:SetWidth(500)
    frame.easyCastDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.easyCastDesc:SetText("Casts your fishing line for you. If no lure is active and a lure is selected, it applies the lure first. Only active while the HUD is visible and a fishing pole is equipped.")

    -- Trigger choice: one or the other, never both
    frame.easyCastWithLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.easyCastWithLabel:SetPoint("TOPLEFT", frame.easyCastDesc, "BOTTOMLEFT", 0, -12)
    frame.easyCastWithLabel:SetText("Cast with:")

    local function CreateModeOption(name, label, anchor, xOffset, yOffset)
        local opt = CreateFrame("CheckButton", name, frame.scrollChild, "UICheckButtonTemplate")
        opt:SetSize(24, 24)
        opt:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", xOffset, yOffset)
        opt.text = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        opt.text:SetPoint("LEFT", opt, "RIGHT", 4, 0)
        opt.text:SetText(label)
        return opt
    end

    local function CreateModeDesc(anchor, text)
        local desc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        desc:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 28, -2)
        desc:SetJustifyH("LEFT")
        desc:SetWidth(472)
        desc:SetTextColor(0.7, 0.7, 0.7)
        desc:SetText(text)
        return desc
    end

    -- Option 1: double right-click
    frame.easyCastModeDouble = CreateModeOption("CFCEasyCastModeDouble", "Double Right-Click", frame.easyCastWithLabel, 0, -6)
    frame.easyCastDoubleDesc = CreateModeDesc(frame.easyCastModeDouble,
        "Double right-click anywhere to cast. A single right-click on the bobber still loots.")

    -- Option 2: Cast & Loot key (casts, then loots the bobber under the cursor)
    frame.easyCastModeKey = CreateModeOption("CFCEasyCastModeKey", "Cast & Loot Key", frame.easyCastDoubleDesc, -28, -8)

    frame.easyCastKeyButton = CreateFrame("Button", "CFCEasyCastKeySetButton", frame.scrollChild, "UIPanelButtonTemplate")
    frame.easyCastKeyButton:SetSize(140, 22)
    frame.easyCastKeyButton:SetPoint("LEFT", frame.easyCastModeKey.text, "RIGHT", 10, 0)

    frame.easyCastKeyClear = CreateFrame("Button", nil, frame.scrollChild, "UIPanelButtonTemplate")
    frame.easyCastKeyClear:SetSize(60, 22)
    frame.easyCastKeyClear:SetPoint("LEFT", frame.easyCastKeyButton, "RIGHT", 5, 0)
    frame.easyCastKeyClear:SetText("Clear")

    local IGNORED_KEYS = {
        LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
        LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true,
    }

    local function UpdateEasyCastKeyText()
        local key = CFC.db and CFC.db.profile.settings.easyCastKey
        frame.easyCastKeyButton:SetText(key and GetBindingText(key) or "Not Bound")
    end
    frame.UpdateEasyCastKeyText = UpdateEasyCastKeyText

    local function StopKeyCapture()
        frame.easyCastKeyButton.capturing = false
        frame.easyCastKeyButton:EnableKeyboard(false)
        UpdateEasyCastKeyText()
    end

    local MOUSE_BUTTONS = {
        LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3",
        Button4 = "BUTTON4", Button5 = "BUTTON5",
    }

    local function ModifierPrefix()
        return (IsAltKeyDown() and "ALT-" or "") ..
            (IsControlKeyDown() and "CTRL-" or "") ..
            (IsShiftKeyDown() and "SHIFT-" or "")
    end

    local function AssignEasyCastKey(combo)
        if CFC:SetEasyCastKey(combo) then
            local msg = "|cff00ff00Classic Fishing Companion:|r Cast & Loot key set to |cffffd100" .. GetBindingText(combo) .. "|r"
            if not CFC:IsInteractMouseoverAvailable() then
                msg = msg .. " (this client has no Interact With Mouseover, so it will cast but not loot)"
            end
            CFC:Print(msg)
        end
        StopKeyCapture()
    end

    local function StartKeyCapture()
        if InCombatLockdown() then
            CFC:Print("|cffff0000Classic Fishing Companion:|r Can't change the Cast & Loot key in combat.")
            return
        end
        local btn = frame.easyCastKeyButton
        btn.capturing = true
        btn:EnableKeyboard(true)
        btn:SetPropagateKeyboardInput(false)
        btn:SetText("Press a key or click...")
    end

    -- Grey out whatever doesn't apply: everything when Easy Cast is off,
    -- the key controls unless the key option is picked
    local function UpdateEasyCastControls()
        local settings = CFC.db.profile.settings
        local enabled = settings.easyCast and true or false
        local keyMode = (settings.easyCastMode or "doubleclick") == "key"

        frame.easyCastModeDouble:SetChecked(not keyMode)
        frame.easyCastModeKey:SetChecked(keyMode)
        frame.easyCastModeDouble:SetEnabled(enabled)
        frame.easyCastModeKey:SetEnabled(enabled)

        local function Shade(fs, active, r, g, b)
            if active then fs:SetTextColor(r, g, b) else fs:SetTextColor(0.4, 0.4, 0.4) end
        end
        Shade(frame.easyCastWithLabel, enabled, 1, 1, 1)
        Shade(frame.easyCastModeDouble.text, enabled, 1, 1, 1)
        Shade(frame.easyCastModeKey.text, enabled, 1, 1, 1)
        Shade(frame.easyCastDoubleDesc, enabled and not keyMode, 0.7, 0.7, 0.7)
        Shade(frame.easyCastKeyDesc, enabled and keyMode, 0.7, 0.7, 0.7)

        local keyActive = enabled and keyMode
        if not keyActive and frame.easyCastKeyButton.capturing then
            StopKeyCapture()
        end
        frame.easyCastKeyButton:SetEnabled(keyActive)
        frame.easyCastKeyClear:SetEnabled(keyActive)
        UpdateEasyCastKeyText()
    end
    frame.UpdateEasyCastControls = UpdateEasyCastControls

    local function SetEasyCastMode(mode)
        CFC.db.profile.settings.easyCastMode = mode
        -- Drop whatever the other trigger had armed
        if mode == "key" then
            CFC:ClearEasyCastBinding()
        else
            CFC:ClearEasyCastKey()
        end
        CFC:RefreshEasyCastKey()
        UpdateEasyCastControls()
        if mode == "key" and not CFC.db.profile.settings.easyCastKey then
            StartKeyCapture()
        end
    end

    frame.easyCastModeDouble:SetScript("OnClick", function()
        SetEasyCastMode("doubleclick")
    end)
    frame.easyCastModeKey:SetScript("OnClick", function()
        SetEasyCastMode("key")
    end)

    frame.easyCastKeyButton:RegisterForClicks("AnyUp")
    frame.easyCastKeyButton:SetScript("OnClick", function(self, mouseButton)
        if self.capturing then
            local prefix = ModifierPrefix()
            local button = MOUSE_BUTTONS[mouseButton]
            -- A plain left click cancels. Plain right-click would cast on every
            -- right-click (camera turning, NPCs) and fight double right-click.
            if not button or (prefix == "" and button == "BUTTON1") then
                StopKeyCapture()
            elseif prefix == "" and button == "BUTTON2" then
                CFC:Print("|cffff0000Classic Fishing Companion:|r Plain right-click can't be the Cast & Loot key (it would cast on every right-click). Try a side mouse button or Shift + right-click.")
            else
                AssignEasyCastKey(prefix .. button)
            end
            return
        end
        StartKeyCapture()
    end)

    frame.easyCastKeyButton:SetScript("OnKeyDown", function(self, key)
        if not self.capturing or IGNORED_KEYS[key] then
            return
        end
        if key == "ESCAPE" then
            StopKeyCapture()
            return
        end
        AssignEasyCastKey(ModifierPrefix() .. key)
    end)

    frame.easyCastKeyButton:SetScript("OnHide", function(self)
        if self.capturing then
            StopKeyCapture()
        end
    end)

    frame.easyCastKeyClear:SetScript("OnClick", function()
        if CFC:SetEasyCastKey(nil) then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Cast & Loot key |cffff0000cleared|r")
        end
        StopKeyCapture()
    end)

    frame.easyCastKeyDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.easyCastKeyDesc:SetPoint("TOPLEFT", frame.easyCastModeKey, "BOTTOMLEFT", 28, -2)
    frame.easyCastKeyDesc:SetJustifyH("LEFT")
    frame.easyCastKeyDesc:SetWidth(472)
    frame.easyCastKeyDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.easyCastKeyDesc:SetText("Press to cast. While your line is out, the same key loots the bobber under your cursor. In combat, or without a fishing pole, the key does its normal job.")

    -- =============================================
    -- COMBAT SECTION
    -- =============================================
    frame.combatHeader = CreateSectionHeader("Combat", frame.easyCastKeyDesc, -25)
    UpdateEasyCastControls()

    -- Auto-Swap Combat Weapons Checkbox
    frame.autoSwapCombatCheck = CreateFrame("CheckButton", "CFCAutoSwapCombatCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.autoSwapCombatCheck:SetPoint("TOPLEFT", frame.combatHeader, "BOTTOMLEFT", 0, -15)
    frame.autoSwapCombatCheck.text = frame.autoSwapCombatCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.autoSwapCombatCheck.text:SetPoint("LEFT", frame.autoSwapCombatCheck, "RIGHT", 5, 0)
    frame.autoSwapCombatCheck.text:SetText("Auto-Swap Combat Weapons")

    frame.autoSwapCombatCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.autoSwapCombatWeapons = self:GetChecked()
        if CFC.db.profile.settings.autoSwapCombatWeapons then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-Swap Combat Weapons |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-Swap Combat Weapons |cffff0000disabled|r")
        end
    end)

    -- Auto-Swap Combat Weapons description
    frame.autoSwapCombatDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.autoSwapCombatDesc:SetPoint("TOPLEFT", frame.autoSwapCombatCheck, "BOTTOMLEFT", 25, -5)
    frame.autoSwapCombatDesc:SetJustifyH("LEFT")
    frame.autoSwapCombatDesc:SetWidth(500)
    frame.autoSwapCombatDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.autoSwapCombatDesc:SetText("When combat starts with fishing pole equipped: if not casting, auto-swaps to your current weapons. If actively casting, a button appears to click to swap. When combat ends, auto-swaps back to fishing pole. Current gear is auto-saved before each fishing swap.")

    -- =============================================
    -- ADVANCED SECTION
    -- =============================================
    -- =============================================
    -- AUDIO SECTION
    -- =============================================
    frame.audioHeader = CreateSectionHeader("Audio", frame.autoSwapCombatDesc, -25)

    -- Enhance Bobber Splash Checkbox
    frame.enhanceSplashCheck = CreateFrame("CheckButton", "CFCEnhanceSplashCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.enhanceSplashCheck:SetPoint("TOPLEFT", frame.audioHeader, "BOTTOMLEFT", 0, -15)
    frame.enhanceSplashCheck.text = frame.enhanceSplashCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.enhanceSplashCheck.text:SetPoint("LEFT", frame.enhanceSplashCheck, "RIGHT", 5, 0)
    frame.enhanceSplashCheck.text:SetText("Enhance Bobber Splash")

    frame.enhanceSplashCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.enhanceSplash = self:GetChecked()
        if CFC.db.profile.settings.enhanceSplash then
            if CFC.isFishingChannelActive then
                CFC:StartSplashBoost()
            end
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Enhance Bobber Splash |cff00ff00enabled|r")
        else
            CFC:RestoreSplashBoost()
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Enhance Bobber Splash |cffff0000disabled|r")
        end
    end)

    -- Enhance Bobber Splash description
    frame.enhanceSplashDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.enhanceSplashDesc:SetPoint("TOPLEFT", frame.enhanceSplashCheck, "BOTTOMLEFT", 25, -5)
    frame.enhanceSplashDesc:SetJustifyH("LEFT")
    frame.enhanceSplashDesc:SetWidth(500)
    frame.enhanceSplashDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.enhanceSplashDesc:SetText("While fishing, turns game sound on (even if muted), sets master and sound effects volume to full, and silences music, ambience, dialog, pet, emote and error-speech sounds so you can hear the splash. Other sound effects (spells, mobs, footsteps) share the splash's channel and still play. Also plays sound while the game is in the background. Your sound settings are restored 10 seconds after you stop fishing.")

    -- Splash Volume slider
    frame.splashVolumeLabel = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.splashVolumeLabel:SetPoint("TOPLEFT", frame.enhanceSplashDesc, "BOTTOMLEFT", 0, -20)
    frame.splashVolumeLabel:SetText("Splash Volume")

    frame.splashVolumeSlider = CreateFrame("Slider", "CFCSplashVolumeSlider", frame.scrollChild, "OptionsSliderTemplate")
    frame.splashVolumeSlider:SetPoint("TOPLEFT", frame.splashVolumeLabel, "BOTTOMLEFT", 0, -10)
    frame.splashVolumeSlider:SetWidth(200)
    frame.splashVolumeSlider:SetHeight(17)
    frame.splashVolumeSlider:SetMinMaxValues(10, 100)
    frame.splashVolumeSlider:SetValueStep(5)
    frame.splashVolumeSlider:SetObeyStepOnDrag(true)

    -- Add visible track background
    local splashTrackBg = frame.splashVolumeSlider:CreateTexture(nil, "BACKGROUND")
    splashTrackBg:SetHeight(8)
    splashTrackBg:SetPoint("LEFT", frame.splashVolumeSlider, "LEFT", 0, 0)
    splashTrackBg:SetPoint("RIGHT", frame.splashVolumeSlider, "RIGHT", 0, 0)
    splashTrackBg:SetColorTexture(Theme.Color(Theme.BRONZE, 0.8))

    -- Add filled portion of the track
    frame.splashVolumeSlider.fill = frame.splashVolumeSlider:CreateTexture(nil, "ARTWORK")
    frame.splashVolumeSlider.fill:SetHeight(8)
    frame.splashVolumeSlider.fill:SetPoint("LEFT", frame.splashVolumeSlider, "LEFT", 0, 0)
    -- End the fill at the thumb; the thumb doesn't travel the slider's full width
    frame.splashVolumeSlider.fill:SetPoint("RIGHT", frame.splashVolumeSlider:GetThumbTexture(), "CENTER", 0, 0)
    frame.splashVolumeSlider.fill:SetColorTexture(Theme.Color(Theme.GOLD_LIGHT, 0.8))

    frame.splashVolumeSlider.Low = frame.splashVolumeSlider.Low or _G["CFCSplashVolumeSliderLow"]
    frame.splashVolumeSlider.High = frame.splashVolumeSlider.High or _G["CFCSplashVolumeSliderHigh"]
    frame.splashVolumeSlider.Text = frame.splashVolumeSlider.Text or _G["CFCSplashVolumeSliderText"]
    if frame.splashVolumeSlider.Low then frame.splashVolumeSlider.Low:SetText("10%") end
    if frame.splashVolumeSlider.High then frame.splashVolumeSlider.High:SetText("100%") end

    frame.splashVolumeSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value / 5 + 0.5) * 5  -- Snap to 5% increments
        CFC.db.profile.settings.splashVolume = value / 100
        if frame.splashVolumeSlider.Text then
            frame.splashVolumeSlider.Text:SetText(value .. "%")
        end
        CFC:UpdateSplashVolume()
    end)

    -- Splash Volume description
    frame.splashVolumeDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.splashVolumeDesc:SetPoint("TOPLEFT", frame.splashVolumeSlider, "BOTTOMLEFT", 0, -15)
    frame.splashVolumeDesc:SetJustifyH("LEFT")
    frame.splashVolumeDesc:SetWidth(500)
    frame.splashVolumeDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.splashVolumeDesc:SetText("Master and sound effects volume used while Enhance Bobber Splash is active.")

    frame.advancedHeader = CreateSectionHeader("Advanced", frame.splashVolumeDesc, -25)

    -- Debug Mode Checkbox
    frame.debugCheck = CreateFrame("CheckButton", "CFCDebugCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.debugCheck:SetPoint("TOPLEFT", frame.advancedHeader, "BOTTOMLEFT", 0, -15)
    frame.debugCheck.text = frame.debugCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.debugCheck.text:SetPoint("LEFT", frame.debugCheck, "RIGHT", 5, 0)
    frame.debugCheck.text:SetText("Enable Debug Mode")

    frame.debugCheck:SetScript("OnClick", function(self)
        CFC.debug = self:GetChecked()
        if CFC.debug then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Debug mode |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Debug mode |cffff0000disabled|r")
        end
    end)

    -- Debug description
    frame.debugDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.debugDesc:SetPoint("TOPLEFT", frame.debugCheck, "BOTTOMLEFT", 25, -5)
    frame.debugDesc:SetJustifyH("LEFT")
    frame.debugDesc:SetWidth(500)
    frame.debugDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.debugDesc:SetText("Shows detailed debug messages in chat for troubleshooting.")

    -- =============================================
    -- DATA MANAGEMENT SECTION
    -- =============================================
    frame.dataManagementHeader = CreateSectionHeader("Data Management", frame.debugDesc, -25)

    -- Enable Automatic Backups Checkbox
    frame.autoBackupCheck = CreateFrame("CheckButton", "CFCAutoBackupCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.autoBackupCheck:SetPoint("TOPLEFT", frame.dataManagementHeader, "BOTTOMLEFT", 0, -15)
    frame.autoBackupCheck.text = frame.autoBackupCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.autoBackupCheck.text:SetPoint("LEFT", frame.autoBackupCheck, "RIGHT", 5, 0)
    frame.autoBackupCheck.text:SetText("Enable Automatic Backups")

    frame.autoBackupCheck:SetScript("OnClick", function(self)
        CFC.db.profile.backup.enabled = self:GetChecked()
        if CFC.db.profile.backup.enabled then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Automatic backups |cff00ff00enabled|r")
            CFC:Print("|cffffcc00Info:|r Backups are created every 24 hours and stored internally")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Automatic backups |cffff0000disabled|r")
        end
    end)

    -- Auto backup description
    frame.autoBackupDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.autoBackupDesc:SetPoint("TOPLEFT", frame.autoBackupCheck, "BOTTOMLEFT", 25, -5)
    frame.autoBackupDesc:SetJustifyH("LEFT")
    frame.autoBackupDesc:SetWidth(500)
    frame.autoBackupDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.autoBackupDesc:SetText("Automatically backs up your fishing data every 24 hours (stored in SavedVariables). Also shows export reminder every 7 days.")

    -- Export Data Button
    frame.exportButton = CreateFrame("Button", "CFCExportButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.exportButton)
    frame.exportButton:SetSize(200, 30)
    frame.exportButton:SetPoint("TOPLEFT", frame.autoBackupDesc, "BOTTOMLEFT", -25, -15)
    frame.exportButton:SetText("Export Data")

    frame.exportButton:SetScript("OnClick", function(self)
        if CFC.ExportData then
            CFC:ExportData()
        end
    end)

    -- Export description
    frame.exportDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.exportDesc:SetPoint("TOPLEFT", frame.exportButton, "BOTTOMLEFT", 25, -5)
    frame.exportDesc:SetJustifyH("LEFT")
    frame.exportDesc:SetWidth(500)
    frame.exportDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.exportDesc:SetText("Export all fishing data to a string that can be saved externally and imported later.")

    -- Import Data Button
    frame.importButton = CreateFrame("Button", "CFCImportButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.importButton)
    frame.importButton:SetSize(200, 30)
    frame.importButton:SetPoint("TOPLEFT", frame.exportDesc, "BOTTOMLEFT", -25, -15)
    frame.importButton:SetText("Import Data")

    frame.importButton:SetScript("OnClick", function(self)
        if CFC.UI and CFC.UI.ShowImportDialog then
            CFC.UI:ShowImportDialog()
        end
    end)

    -- Import description
    frame.importDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.importDesc:SetPoint("TOPLEFT", frame.importButton, "BOTTOMLEFT", 25, -5)
    frame.importDesc:SetJustifyH("LEFT")
    frame.importDesc:SetWidth(500)
    frame.importDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.importDesc:SetText("Import fishing data from a previously exported string. This will replace your current data!")

    -- Restore from Backup Button
    frame.restoreBackupButton = CreateFrame("Button", "CFCRestoreBackupButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.restoreBackupButton)
    frame.restoreBackupButton:SetSize(200, 30)
    frame.restoreBackupButton:SetPoint("TOPLEFT", frame.importDesc, "BOTTOMLEFT", -25, -15)
    frame.restoreBackupButton:SetText("Restore from Backup")

    frame.restoreBackupButton:SetScript("OnClick", function(self)
        if CFC.RestoreFromBackup then
            StaticPopup_Show("CFC_RESTORE_BACKUP_CONFIRM")
        end
    end)

    -- Restore backup description with status
    frame.restoreBackupDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.restoreBackupDesc:SetPoint("TOPLEFT", frame.restoreBackupButton, "BOTTOMLEFT", 25, -5)
    frame.restoreBackupDesc:SetJustifyH("LEFT")
    frame.restoreBackupDesc:SetWidth(500)
    frame.restoreBackupDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.restoreBackupDesc:SetText("Restore fishing data from the last automatic backup.")

    -- Purge Item Button
    frame.purgeButton = CreateFrame("Button", "CFCPurgeButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.purgeButton)
    frame.purgeButton:SetSize(200, 30)
    frame.purgeButton:SetPoint("TOPLEFT", frame.restoreBackupDesc, "BOTTOMLEFT", -25, -15)
    frame.purgeButton:SetText("Purge Item")

    frame.purgeButton:SetScript("OnClick", function(self)
        if CFC.UI and CFC.UI.ShowPurgeDialog then
            CFC.UI:ShowPurgeDialog()
        end
    end)

    -- Purge description
    frame.purgeDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.purgeDesc:SetPoint("TOPLEFT", frame.purgeButton, "BOTTOMLEFT", 25, -5)
    frame.purgeDesc:SetJustifyH("LEFT")
    frame.purgeDesc:SetWidth(500)
    frame.purgeDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.purgeDesc:SetText("Remove a specific item from your catches and statistics by name.")

    -- Recalculate Totals Button
    frame.recalcButton = CreateFrame("Button", "CFCRecalcButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.recalcButton)
    frame.recalcButton:SetSize(200, 30)
    frame.recalcButton:SetPoint("TOPLEFT", frame.purgeDesc, "BOTTOMLEFT", -25, -20)
    frame.recalcButton:SetText("Recalculate Totals")

    frame.recalcButton:SetScript("OnClick", function(self)
        StaticPopup_Show("CFC_RECALC_CONFIRM")
    end)

    -- Recalculate description
    frame.recalcDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.recalcDesc:SetPoint("TOPLEFT", frame.recalcButton, "BOTTOMLEFT", 25, -5)
    frame.recalcDesc:SetJustifyH("LEFT")
    frame.recalcDesc:SetWidth(500)
    frame.recalcDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.recalcDesc:SetText("Recount your totals from your catch history. Fixes totals left inflated by miscounted catches. Your catches are not deleted.")

    -- Clear Statistics Button
    frame.clearStatsButton = CreateFrame("Button", "CFCClearStatsButton", frame.scrollChild, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.clearStatsButton)
    frame.clearStatsButton:SetSize(200, 30)
    frame.clearStatsButton:SetPoint("TOPLEFT", frame.recalcDesc, "BOTTOMLEFT", -25, -20)
    frame.clearStatsButton:SetText("Clear All Statistics")

    frame.clearStatsButton:SetScript("OnClick", function(self)
        StaticPopup_Show("CFC_CLEAR_STATS_CONFIRM")
    end)

    -- Clear stats description
    frame.clearStatsDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.clearStatsDesc:SetPoint("TOPLEFT", frame.clearStatsButton, "BOTTOMLEFT", 25, -5)
    frame.clearStatsDesc:SetJustifyH("LEFT")
    frame.clearStatsDesc:SetWidth(500)
    frame.clearStatsDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.clearStatsDesc:SetText("Permanently delete all tracked fishing data including catches, statistics, buff usage, and skill levels. This action cannot be undone!")

    mainFrame.settingsFrame = frame
end

-- Update Settings Tab
function UI:UpdateSettings()
    local frame = mainFrame.settingsFrame

    -- Update debug checkbox
    frame.debugCheck:SetChecked(CFC.debug or false)

    -- Update quiet mode checkbox
    frame.quietModeCheck:SetChecked(CFC.db.profile.settings.quietMode)

    -- Update minimap checkbox (inverted because db stores "hide")
    frame.minimapCheck:SetChecked(not CFC.db.profile.minimap.hide)

    -- Update per-character mode checkbox (always read from account-wide DB)
    frame.perCharacterCheck:SetChecked(ClassicFishingCompanionDB.profile.settings.perCharacterMode)

    -- Update announcement checkboxes
    frame.announceCatchesCheck:SetChecked(CFC.db.profile.settings.announceCatches)
    frame.announceLuresCheck:SetChecked(CFC.db.profile.settings.announceLures)
    frame.foodWarningCheck:SetChecked(CFC.db.profile.settings.warnFoodExpired ~= false)
    frame.announceSkillUpsCheck:SetChecked(CFC.db.profile.settings.announceSkillUps)

    -- Update lure warning interval dropdown
    frame.lureIntervalDropdown:GenerateMenu()

    -- Update max skill checkbox and dropdown
    local maxSkillEnabled = CFC.db.profile.settings.maxSkillAnnounceEnabled
    if maxSkillEnabled == nil then
        maxSkillEnabled = (CFC.db.profile.settings.maxSkillAnnounce ~= nil and CFC.db.profile.settings.maxSkillAnnounce ~= "OFF")
        CFC.db.profile.settings.maxSkillAnnounceEnabled = maxSkillEnabled
    end
    frame.maxSkillCheck:SetChecked(maxSkillEnabled)

    local currentChannel = CFC.db.profile.settings.maxSkillAnnounce
    if currentChannel == "OFF" or currentChannel == nil then
        currentChannel = "GUILD"
        CFC.db.profile.settings.maxSkillAnnounce = currentChannel
    end
    frame.maxSkillDropdown:GenerateMenu()
    frame.maxSkillDropdown:SetEnabled(maxSkillEnabled)

    -- Update milestones checkbox and dropdown
    local milestonesEnabled = CFC.db.profile.settings.milestonesAnnounceEnabled or false
    frame.milestonesCheck:SetChecked(milestonesEnabled)

    if not CFC.db.profile.settings.milestonesAnnounce then
        CFC.db.profile.settings.milestonesAnnounce = "GUILD"
    end
    frame.milestonesDropdown:GenerateMenu()
    frame.milestonesDropdown:SetEnabled(milestonesEnabled)

    -- Update HUD checkboxes
    frame.showHUDCheck:SetChecked(CFC.db.profile.hud.show)
    frame.lockHUDCheck:SetChecked(CFC.db.profile.hud.locked)
    -- Disable lock checkbox if HUD is hidden
    frame.lockHUDCheck:SetEnabled(CFC.db.profile.hud.show)

    -- Update minimal HUD checkbox
    frame.minimalHUDCheck:SetChecked(CFC.db.profile.settings.minimalHUD)

    -- Update text only HUD checkbox
    frame.textOnlyHUDCheck:SetChecked(CFC.db.profile.settings.textOnlyHUD)

    -- Update HUD scale slider
    local scaleValue = (CFC.db.profile.hud.scale or 1.0) * 100
    frame.hudScaleSlider:SetValue(scaleValue)
    if frame.hudScaleSlider.Text then
        frame.hudScaleSlider.Text:SetText(math.floor(scaleValue) .. "%")
    end

    -- Update button visibility checkboxes
    frame.showLureButtonCheck:SetChecked(CFC.db.profile.settings.hudShowLureButton)
    frame.showSwapButtonCheck:SetChecked(CFC.db.profile.settings.hudShowSwapButton)

    -- Update auto-swap checkbox
    frame.autoSwapCheck:SetChecked(CFC.db.profile.settings.autoSwapOnHUD)

    -- Update easy cast checkbox
    frame.easyCastCheck:SetChecked(CFC.db.profile.settings.easyCast)
    frame.UpdateEasyCastControls()

    -- Update auto-swap combat weapons checkbox
    frame.autoSwapCombatCheck:SetChecked(CFC.db.profile.settings.autoSwapCombatWeapons)

    -- Update enhance bobber splash checkbox
    frame.enhanceSplashCheck:SetChecked(CFC.db.profile.settings.enhanceSplash)

    -- Update splash volume slider
    local splashVolumeValue = (CFC.db.profile.settings.splashVolume or 1.0) * 100
    frame.splashVolumeSlider:SetValue(splashVolumeValue)
    if frame.splashVolumeSlider.Text then
        frame.splashVolumeSlider.Text:SetText(math.floor(splashVolumeValue + 0.5) .. "%")
    end

    -- Update backup checkbox
    frame.autoBackupCheck:SetChecked(CFC.db.profile.backup.enabled)

    -- Update restore backup button description with backup status
    if CFC.db.profile.backup.data and CFC.db.profile.backup.data.timestamp then
        local backupDate = date("%Y-%m-%d %H:%M:%S", CFC.db.profile.backup.data.timestamp)
        frame.restoreBackupDesc:SetText("Restore fishing data from the last automatic backup (Created: " .. backupDate .. ").")
        frame.restoreBackupButton:Enable()
    else
        frame.restoreBackupDesc:SetText("Restore fishing data from the last automatic backup. (No backup available yet)")
        frame.restoreBackupButton:Disable()
    end
end

-- Format time in seconds to readable string
function UI:FormatTime(seconds)
    if seconds < 60 then
        return string.format("%ds", seconds)
    elseif seconds < 3600 then
        return string.format("%dm %ds", math.floor(seconds / 60), seconds % 60)
    else
        local hours = math.floor(seconds / 3600)
        local mins = math.floor((seconds % 3600) / 60)
        return string.format("%dh %dm", hours, mins)
    end
end

-- Open the main window on a specific tab
function CFC:OpenUITab(tabName)
    currentTab = tabName
    if mainFrame and mainFrame:IsShown() then
        UI:ShowTab(tabName)
    else
        self:ToggleUI()
    end
end

-- Toggle UI
function CFC:ToggleUI()
    if not mainFrame then
        self:InitializeUI()
    end

    if mainFrame:IsShown() then
        mainFrame:Hide()
    else
        mainFrame:Show()

        -- Show "What's New" dialog on first UI open after version update
        if CFC.db and CFC.db.profile then
            if not CFC.db.profile.whatsNewDismissed or CFC.db.profile.whatsNewDismissed ~= CFC.VERSION then
                -- Delay slightly so UI is fully visible first
                C_Timer.After(0.5, function()
                    StaticPopup_Show("CFC_WHATS_NEW")
                end)
            end
        end

        UI:ShowTab(currentTab)
    end
end

-- Update UI
function CFC:UpdateUI()
    if not mainFrame or not mainFrame:IsShown() then
        return
    end

    -- Update current tab
    if currentTab == "overview" then
        UI:UpdateOverview()
    elseif currentTab == "fishlist" then
        UI:UpdateFishList()
    elseif currentTab == "history" then
        UI:UpdateHistory()
    elseif currentTab == "stats" then
        UI:UpdateStats()
    elseif currentTab == "settings" then
        UI:UpdateSettings()
    end
end

-- Confirmation dialog for clearing all statistics
StaticPopupDialogs["CFC_CLEAR_STATS_CONFIRM"] = {
    text = "Are you sure you want to clear ALL fishing statistics?\n\nThis will delete:\n• All fish catches\n• Fishing history\n• Lure usage tracking\n• Skill level records\n• Session statistics\n\nThis action CANNOT be undone!",
    button1 = "Yes, Clear Everything",
    button2 = "Cancel",
    OnAccept = function()
        if CFC.db and CFC.db.profile then
            -- Clear all fishing data
            CFC.db.profile.catches = {}
            CFC.db.profile.fishData = {}
            CFC.db.profile.sessions = {}
            CFC.db.profile.buffUsage = {}  -- Clear lure usage statistics
            CFC.db.profile.poleUsage = {}  -- Clear fishing pole statistics
            CFC.db.profile.skillLevels = {}  -- Clear skill level history

            -- Reset statistics (but keep current fishing skill levels)
            CFC.db.profile.statistics.totalCatches = 0
            CFC.db.profile.statistics.sessionCatches = 0
            CFC.db.profile.statistics.totalFishingTime = 0
            CFC.db.profile.statistics.sessionStartTime = time()

            CFC:Print("|cff00ff00Classic Fishing Companion:|r All statistics have been cleared.")

            -- Update UI if it's open
            if CFC.UpdateUI then
                CFC:UpdateUI()
            end
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Confirmation dialog for restoring from backup
StaticPopupDialogs["CFC_RESTORE_BACKUP_CONFIRM"] = {
    text = "Restore fishing data from automatic backup?\n\nThis will replace your current data with the backup snapshot.\n\nYour current session progress will be preserved.",
    button1 = "Yes, Restore Backup",
    button2 = "Cancel",
    OnAccept = function()
        if CFC.RestoreFromBackup then
            CFC:RestoreFromBackup()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}


-- Recalculate totals confirmation dialog
StaticPopupDialogs["CFC_RECALC_CONFIRM"] = {
    text = "Recalculate totals from your catch history?\n\nYour catches are not deleted. Your total catch count is recounted from them, which may lower the number if miscounted catches were removed.",
    button1 = "Yes, Recalculate",
    button2 = "Cancel",
    OnAccept = function()
        if CFC.RecalculateTotals then
            CFC:RecalculateTotals()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Per-character mode ENABLE dialog (with copy option)
StaticPopupDialogs["CFC_PERCHAR_ENABLE"] = {
    text = "Enable Per-Character Statistics?\n\n|cffffcc00Choose how to start:|r\n\n|cff00ff00Copy Account Data:|r\nThis character will start with all your current catches (%d total).\n\n|cffaaaaaa[Cancel] Start Fresh:|r\nThis character will start with 0 catches.\n\n|cff888888Your account-wide data remains safe either way.|r",
    button1 = "Copy Account Data",
    button2 = "Cancel",
    OnAccept = function(self)
        -- Copy account-wide data to this character's database
        if ClassicFishingCompanionCharDB and ClassicFishingCompanionDB and ClassicFishingCompanionDB.profile then
            -- Deep copy all fishing data
            ClassicFishingCompanionCharDB.profile = {}
            for key, value in pairs(ClassicFishingCompanionDB.profile) do
                if type(value) == "table" then
                    ClassicFishingCompanionCharDB.profile[key] = {}
                    for k, v in pairs(value) do
                        if type(v) == "table" then
                            ClassicFishingCompanionCharDB.profile[key][k] = {}
                            for kk, vv in pairs(v) do
                                if type(vv) == "table" then
                                    -- Deep copy nested tables (like catches, fishData)
                                    ClassicFishingCompanionCharDB.profile[key][k][kk] = {}
                                    for kkk, vvv in pairs(vv) do
                                        ClassicFishingCompanionCharDB.profile[key][k][kk][kkk] = vvv
                                    end
                                else
                                    ClassicFishingCompanionCharDB.profile[key][k][kk] = vv
                                end
                            end
                        else
                            ClassicFishingCompanionCharDB.profile[key][k] = v
                        end
                    end
                else
                    ClassicFishingCompanionCharDB.profile[key] = value
                end
            end
        end

        -- Enable per-character mode
        ClassicFishingCompanionDB.profile.settings.perCharacterMode = true
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Per-character mode |cff00ff00enabled|r with account data copied. Reloading UI...")

        -- Reload UI
        ReloadUI()
    end,
    OnCancel = function(self)
        -- Show the "start fresh" confirmation
        StaticPopup_Show("CFC_PERCHAR_ENABLE_FRESH")
    end,
    OnHide = function(self)
        -- If dialog was hidden without choosing, revert checkbox
        if mainFrame and mainFrame.settingsFrame and mainFrame.settingsFrame.perCharacterCheck then
            mainFrame.settingsFrame.perCharacterCheck:SetChecked(ClassicFishingCompanionDB.profile.settings.perCharacterMode)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Per-character mode ENABLE with fresh start
StaticPopupDialogs["CFC_PERCHAR_ENABLE_FRESH"] = {
    text = "Start Fresh?\n\nThis character will begin with:\n• 0 catches\n• Empty fish list\n• Fresh statistics\n\n|cff888888Your account-wide data (%d catches) remains safe.|r",
    button1 = "Start Fresh",
    button2 = "Go Back",
    OnAccept = function(self)
        -- Enable per-character mode without copying data
        ClassicFishingCompanionDB.profile.settings.perCharacterMode = true
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Per-character mode |cff00ff00enabled|r (starting fresh). Reloading UI...")

        -- Reload UI
        ReloadUI()
    end,
    OnCancel = function(self)
        -- Go back to the main enable dialog
        local totalCatches = 0
        if ClassicFishingCompanionDB and ClassicFishingCompanionDB.profile and ClassicFishingCompanionDB.profile.statistics then
            totalCatches = ClassicFishingCompanionDB.profile.statistics.totalCatches or 0
        end
        StaticPopup_Show("CFC_PERCHAR_ENABLE", totalCatches)
    end,
    OnHide = function(self)
        -- If dialog was hidden without choosing, revert checkbox
        if mainFrame and mainFrame.settingsFrame and mainFrame.settingsFrame.perCharacterCheck then
            mainFrame.settingsFrame.perCharacterCheck:SetChecked(ClassicFishingCompanionDB.profile.settings.perCharacterMode)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Per-character mode DISABLE dialog
StaticPopupDialogs["CFC_PERCHAR_DISABLE"] = {
    text = "Disable Per-Character Statistics?\n\nYou'll switch back to account-wide statistics.\n\n|cff888888This character's data will be preserved and available when you re-enable per-character mode.|r",
    button1 = "Disable & Reload",
    button2 = "Cancel",
    OnAccept = function(self)
        -- Disable per-character mode
        ClassicFishingCompanionDB.profile.settings.perCharacterMode = false
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Per-character mode |cffff0000disabled|r. Reloading UI...")

        -- Reload UI
        ReloadUI()
    end,
    OnCancel = function(self)
        -- Revert checkbox to current state
        if mainFrame and mainFrame.settingsFrame and mainFrame.settingsFrame.perCharacterCheck then
            mainFrame.settingsFrame.perCharacterCheck:SetChecked(ClassicFishingCompanionDB.profile.settings.perCharacterMode)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- In-game CFC Community invite. Popup text can't hold a clickable link, so
-- the About and What's New dialogs get a button that opens a copy box.
local COMMUNITY_TICKET_ID = CFC.COMMUNITY_TICKET_ID
local COMMUNITY_INVITE_URL = "https://blizzard.com/invite/" .. COMMUNITY_TICKET_ID

-- Joining a community (C_Club.RedeemTicket) is restricted, so an addon can't
-- join for the player, and calling Blizzard's Communities code from here would
-- taint that window. A clubTicket link in chat is safe: clicking it runs
-- Blizzard's own link handler, which opens the Communities window (J) on the
-- invite with a Join button.
local function PrintCommunityChatLink()
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Classic Fishing Companion:|r Click |cff66bbff|HclubTicket:"
        .. COMMUNITY_TICKET_ID .. "|h[Join the CFC Community]|h|r to open the invite in the Communities window.")
end

-- Copy box for the invite link: the link is pre-selected, and typing can't
-- change it, so Ctrl+C always copies the whole link. Opening it also posts the
-- clickable in-game invite to chat.
StaticPopupDialogs["CFC_COMMUNITY_LINK"] = {
    text = "|cff00ff00Join the CFC Community!|r\n\nClick |cff66bbff[Join the CFC Community]|r in your chat window to open the invite in game (Guild & Communities, J).\n\nFor the Battle.net app, press |cffffcc00Ctrl+C|r to copy the invite link:",
    button1 = "Close",
    hasEditBox = true,
    editBoxWidth = 280,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    OnShow = function(dialog)
        PrintCommunityChatLink()
        local editBox = dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox
        if editBox then
            editBox:SetText(COMMUNITY_INVITE_URL)
            editBox:SetFocus()
            editBox:HighlightText()
        end
    end,
    EditBoxOnTextChanged = function(editBox)
        if editBox:GetText() ~= COMMUNITY_INVITE_URL then
            editBox:SetText(COMMUNITY_INVITE_URL)
            editBox:HighlightText()
        end
    end,
    EditBoxOnEnterPressed = function(editBox)
        editBox:GetParent():Hide()
    end,
    EditBoxOnEscapePressed = function(editBox)
        editBox:GetParent():Hide()
    end,
}

-- About dialog
StaticPopupDialogs["CFC_ABOUT_DIALOG"] = {
    text = "|cff00ff00Classic Fishing Companion|r\n\nVersion: |cffffcc00" .. (CFC.VERSION or "1.0.8") .. "|r\n\nDeveloped by: |cff00ccffRelyk|r\n\n|cffffffffThank you for using Classic Fishing Companion!|r\n\nThis addon helps you track your fishing progress, manage gear, and optimize your fishing experience in Classic WoW.\n\n|cffffcc00Community:|r\nJoin our in-game CFC Community:\n|cff88ccff" .. COMMUNITY_INVITE_URL .. "|r\nClick |cffffcc00Join Community|r below to copy the invite link.\n\n|cffffcc00If you enjoy this addon and want to support development:|r\n\n|cff00ff00Buy me a coffee at:|r\n|cff88ccffhttps://buymeacoffee.com/relyk22|r",
    button1 = "Join Community",
    button2 = "Close",
    OnAccept = function()
        StaticPopup_Show("CFC_COMMUNITY_LINK")
        return true  -- keep About open behind the copy box
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Version-specific What's New content
local whatsNewContent = {
    ["1.2.15"] = {
        features = {
            "New lures: Camper's Lure (+60), \"Secret\" Bait (+25) and the Wide-Brimmed Fishing Hat (+25) are on the Lure tab and work with Apply Lure and Easy Cast",
            "Camper's Lure now shows on the HUD with its +60 badge. Before, the HUD said Lure: None while it was on",
            "The Wide-Brimmed Fishing Hat works while you're wearing it. Easy Cast waits out its 10 minute cooldown instead of trying it every cast",
        },
        changes = {
            "The lure's time left is on the Lure line now, like the Food line: green, yellow under 2 minutes, red in the last minute. The Time Left bar is gone and the HUD is a line shorter",
            "Fish/Hour shows its number once you've caught 5 fish or fished for 10 minutes, whichever comes first. On a good pool you see it sooner",
            "Lures that put the same enchant on your pole (Shiny Bauble, \"Secret\" Bait and the hat; Nightcrawlers and the Fish Lens; Bright Baubles and the Flesh Eating Worm) are named after the lure you picked on the Lure tab",
        },
        fixes = {
            "Fish/Hour no longer jumps way up after a loading screen (dungeons, boats, zeppelins, the tram). Loading screens used to restart the session clock but keep your catches",
            "Loading screens no longer cut time out of your Total Fishing Time",
        },
        tip = "Pick your lure on the Lure tab so the HUD and Easy Cast know which one you're using.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.14"] = {
        features = {
            "Fishing Guide: open the Zones tab and click Fishing Guide to see where every fish is caught. It lists each zone's fish, pools and special catches, and the skill you need to fish there",
            "Search the guide by fish, zone or pool. Click any fish to see everywhere it's caught",
            "Zone names are colored by your fishing skill: green means nothing gets away, yellow means some fish escape, red means your skill is too low",
        },
        fixes = {
            "The HUD now sizes itself to fit what's on it, so there's no empty space on the right",
            "Less empty space at the bottom of the HUD and above the Apply Lure and Swap buttons",
            "With only the Swap button turned on, it no longer hangs off the side of the HUD",
            "The Time Left bar lines up with the Lure line, has rounded corners, and the time sits centered in it",
            "Fish/Hour shows -- for the first 5 minutes of a session instead of a wild number from your first catch",
        },
        tip = "Try searching for Stonescale Eel or Deviate Fish in Zones > Fishing Guide.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.13"] = {
        features = {
            "Fishing Guide: open the Zones tab and click Fishing Guide to see where every fish is caught. It lists each zone's fish, pools and special catches, and the skill you need to fish there",
            "Search the guide by fish, zone or pool. Click any fish to see everywhere it's caught",
            "Zone names are colored by your fishing skill: green means nothing gets away, yellow means some fish escape, red means your skill is too low",
        },
        tip = "Try searching for Stonescale Eel or Deviate Fish in Zones > Fishing Guide.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.12"] = {
        features = {
            "The load message in chat now has a clickable [Join the CFC Community] link",
        },
        fixes = {
            "Rumsey Rum Dark, Rumsey Rum Light and Rumsey Rum Black Label now show under Miscellaneous instead of in your fish list",
        },
        tip = "Rum you already caught moves to Miscellaneous on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.11"] = {
        features = {
            "Fishing food on the HUD: the fishing skill from food like Bristle Whisker Catfish now shows as its own badge with the food icon, instead of being added to your gear bonus",
            "A Food line under your lure shows the bonus and how long it has left",
            "Warning when your fishing food wears off (Settings > Announcements > Warn When Fishing Food Wears Off)",
            "Join the in-game CFC Community from About or this window: the Join Community button posts a clickable invite in chat that opens it in Guild & Communities (J), and gives you the link to copy for the Battle.net app",
        },
        changes = {
            "Captain Rumsey's Lager isn't in WoW: Forever, so Easy Cast and the Cast & Loot Key no longer check for it",
        },
        tip = "Eat a fish that gives fishing skill, like Bristle Whisker Catfish, and watch the Food line on your HUD.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.10"] = {
        features = {
            "Cast & Loot Key for Easy Cast: one key casts your line (applying your lure first when needed). While your line is out, the same key loots the bobber under your cursor",
            "The key can be a keyboard key, a middle or side mouse button, or Shift/Ctrl/Alt + right-click",
        },
        changes = {
            "Easy Cast now asks how you want to cast: Double Right-Click or Cast & Loot Key. Only the one you pick is active, and you stay on Double Right-Click unless you change it",
            "Auto-Swap Combat Weapons moved out of Easy Cast into its own Combat section in Settings",
            "In combat, or without a fishing pole, the Cast & Loot Key goes back to whatever it's normally bound to",
        },
        fixes = {
            "Milestone and max skill announcements set to Say caused an error, and Emote never posted, because WoW: Forever blocks addons from posting to Say and Emote automatically. Both are gone from the list, and if you had either picked your announcements now go to Guild. You can pick Party instead in Settings > Announcements",
        },
        tip = "Pick Settings > Easy Cast > Cast with: Cast & Loot Key, then click the key button and press a key or a side mouse button.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.9"] = {
        features = {
            "Cast & Loot Key for Easy Cast: one key casts your line (applying your lure first when needed). While your line is out, the same key loots the bobber under your cursor",
            "The key can be a keyboard key, a middle or side mouse button, or Shift/Ctrl/Alt + right-click",
        },
        changes = {
            "Easy Cast now asks how you want to cast: Double Right-Click or Cast & Loot Key. Only the one you pick is active, and you stay on Double Right-Click unless you change it",
            "Auto-Swap Combat Weapons moved out of Easy Cast into its own Combat section in Settings",
            "In combat, or without a fishing pole, the Cast & Loot Key goes back to whatever it's normally bound to",
        },
        tip = "Pick Settings > Easy Cast > Cast with: Cast & Loot Key, then click the key button and press a key or a side mouse button.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.8"] = {
        changes = {
            "Skill and milestone announcements in chat now use your full name with surname, like Relyk Rageroot",
        },
        fixes = {
            "Raw Rainbow Fin Albacore, Bloated Albacore and Darkshore Grouper now show as fish instead of under Miscellaneous",
            "Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer are now always counted as fish",
        },
        tip = "If a fish was stuck under Miscellaneous, it moves back to the fish list on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.7"] = {
        features = {
            "Enhance Bobber Splash (Settings > Audio): while you fish, the game's sound turns on even if you muted it. Music, ambience, dialog, pet, emote and error-speech sounds go quiet, so the splash is easy to hear. Your sound settings come back 10 seconds after you stop fishing",
            "Splash Volume slider to set how loud the master and effects volume go while the splash boost is on",
        },
        changes = {
            "The HUD Scale slider's fill now lines up with the slider knob",
        },
        tip = "Spells, mobs and footsteps share the splash's sound channel, so they still play while the boost is on.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.6"] = {
        features = {
            "Enhance Bobber Splash (Settings > Audio): while you fish, the game's sound turns on even if you muted it. Music, ambience, dialog, pet, emote and error-speech sounds go quiet, so the splash is easy to hear. Your sound settings come back 10 seconds after you stop fishing",
            "Splash Volume slider to set how loud the master and effects volume go while the splash boost is on",
        },
        changes = {
            "The HUD Scale slider's fill now lines up with the slider knob",
        },
        tip = "Spells, mobs and footsteps share the splash's sound channel, so they still play while the boost is on.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.5"] = {
        changes = {
            "Blizzard has fixed the Forever beta bug that reset addon data on restart, so your catches and settings now carry over. The 1.2.4 note saying otherwise was out of date",
            "No other changes since 1.2.4: the cast bar lure timer, cast bar Statistics bars, and the No Fishing Lure! warning above the HUD are all still new",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.4"] = {
        changes = {
            "The HUD lure timer uses the game's cast bar: green, then yellow under 2 minutes and red in the last minute",
            "Statistics bars use the same cast bar style",
            "\"No Fishing Lure!\" shows just above the HUD instead of as a raid warning, and clears when you apply a lure. With the HUD hidden you still get the raid warning",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.3"] = {
        features = {
            "Tabs are now icons down the right side of the window. Hover one to see its name",
            "Gear sets use the game's Equipment Manager: click Save Fishing Set on the Gear Sets tab, or make a set named Fishing yourself. The server stores them, so a restart can't wipe them",
            "Pick which set to swap back to on the Gear Sets tab. The default, CFC Normal, saves what you're wearing each time you swap to fishing",
        },
        changes = {
            "Larger window title with the Forever logo, and a new name in the AddOns list",
            "Equipment sets the addon saves get a fishing pole or gauntlets icon",
            "Your old addon-saved fishing set isn't carried over. Save it once more on the Gear Sets tab",
        },
        fixes = {
            "Double right-clicking a mob no longer applies your lure instead of attacking",
            "No more \"Interface action failed because of an AddOn\" during the combat weapon swap",
            "The HUD no longer has an empty gap above its buttons when no lure is active",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.2"] = {
        features = {
            "The HUD Skill line shows fishing bonus from gear other than your pole and lure (hat, boots, glove enchant) as its own +N badge",
            "The HUD shows a lure countdown bar behind Time Left that turns red in the last minute",
        },
        changes = {
            "Recent Catches shows each catch with its icon, zone, and how long ago",
            "Item icons get a border in the item's quality color",
            "Statistics and Goals progress bars have a new look; finished goals turn green",
            "Modern dropdowns and thin scrollbars throughout",
        },
        fixes = {
            "Fish without a known fish word in the name now show under Fish in the Catch List and in the Zones tab",
            "The Zones tab no longer stops with a Lua error for some catches",
            "The Statistics tab no longer scrolls far past its last line",
        },
        tip = "This Forever version is for testing on the Forever beta. Expect rough edges; fixes will come as the beta changes.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.1"] = {
        features = {
            "Classic Fishing Companion is now in the addon list next to the minimap: left-click opens the window, right-click toggles the HUD. You can hide the minimap icon in Settings and use this instead",
            "New page under Esc > Options > AddOns to open the main window or its Settings",
        },
        changes = {
            "The HUD and all windows now use gold and bronze to match the Forever action bar",
            "The HUD swap button now shows gauntlets instead of a sword when swapping back to your normal gear",
        },
        fixes = {
            "The HUD Apply Lure button now applies your lure",
        },
        tip = "This Forever version is for testing on the Forever beta. Expect rough edges; fixes will come as the beta changes.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.0"] = {
        features = {
            "World of Warcraft: Forever support (beta testing build)",
            "The HUD Setup button now opens the Gear Sets tab",
            "Your normal gear is remembered automatically when you save a fishing set while already wearing it",
        },
        fixes = {
            "Double right-click no longer tries to cast Fishing when you don't have a fishing pole equipped",
            "The HUD gear button now matches the gear you're wearing when you log in, even if you logged out mid-swap",
            "Saving your fishing set while wearing it now updates the HUD right away, instead of offering to swap to fishing gear you already have on",
        },
        tip = "This Forever version is for testing on the Forever beta. Expect rough edges; fixes will come as the beta changes.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.1.13"] = {
        fixes = {
            "Fishing totals no longer count loot from other sources - mob loot, gathering, and items opened from your bags are no longer recorded as catches",
            "Fishing pole cast counts are no longer inflated by non-fishing loot",
        },
        changes = {
            "Updated for Classic Era 1.15.9",
        },
        features = {
            "Right-click any item in the Catch List to remove it from your database",
            "New Recalculate Totals button in Settings recounts your totals from your catch history",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.1.12"] = {
        fixes = {
            "HUD no longer spills past its border - it grows taller when a long lure name wraps to a second line, keeping the lure timer inside the frame",
            "HUD grows wider when the Captain Rumsey's Lager +10 bonus is shown, so the skill line no longer runs off the right edge",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.1.11"] = {
        fixes = {
            "Updated for Classic Era 1.15.8",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.1.10"] = {
        features = {
            "Auto-Save Current Gear - your equipped gear is now automatically saved before each fishing swap",
            "Supports multiple specs - no more manually saving combat gear when switching between healer, DPS, or tank",
            "Gear Sets tab updated - 'Current' tab shows auto-saved gear, only fishing gear needs manual saving",
        },
        fixes = {
            "Misc bug fixes",
        },
        tip = "TIP: Just save your fishing gear set and you're ready to go!\nYour current gear is auto-saved every time you swap to fishing, so it always restores exactly what you had on."
    },
    ["1.1.8"] = {
        features = {
            "Auto-Save Current Gear - your equipped gear is now automatically saved before each fishing swap",
            "Supports multiple specs - no more manually saving combat gear when switching between healer, DPS, or tank",
            "Gear Sets tab updated - 'Current' tab shows auto-saved gear, only fishing gear needs manual saving",
        },
        tip = "TIP: Just save your fishing gear set and you're ready to go!\nYour current gear is auto-saved every time you swap to fishing, so it always restores exactly what you had on."
    },
    ["1.1.7"] = {
        features = {
            "Text Only HUD - floating text with no background or border, hover to reveal controls",
            "Quiet Mode - suppress all chat messages except errors and warnings",
        },
        tip = "Thank you for 10,000 downloads! Your support means the world. Classic Fishing Companion started as a small passion project and thanks to you, it's grown into something special.\n\nTight lines and happy fishing!\n- Relyk"
    },
    ["1.1.6"] = {
        features = {
            "Easy Cast now allows recasting while your line is already out",
        },
        tip = "Thank you for 10,000 downloads! Your support means the world. Classic Fishing Companion started as a small passion project and thanks to you, it's grown into something special.\n\nTight lines and happy fishing!\n- Relyk"
    },
    ["1.1.5"] = {
        tip = "Thank you for 10,000 downloads! Your support means the world. Classic Fishing Companion started as a small passion project and thanks to you, it's grown into something special.\n\nTight lines and happy fishing!\n- Relyk"
    },
    ["1.1.4"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Gear Sets tab redesigned with toggle view — full-width item display",
            "Fishing pole validation blocks swap if pole is missing",
        },
        fixes = {
            "Improved gear swap stability — saved sets no longer get corrupted",
            "Improved Easy Cast camera handling — no more brief camera lock during combat",
            "Improved quick recast after missed fish — works immediately now",
            "Improved tooltip stability — no more flickering when shift-comparing items",
            "Improved lure statistics — now shows proper lure names, old data auto-merged",
        },
        tip = "TIP: The Gear Sets tab has been redesigned. You may need to re-save your\ncombat and fishing gear sets after this update.\nCatch & Release keybind: ESC > Key Bindings > Classic Fishing Companion."
    },
    ["1.1.3"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Gear Sets tab redesigned with toggle view — full-width item display",
            "Fishing pole validation blocks swap if pole is missing",
        },
        fixes = {
            "Improved gear swap stability — saved sets no longer get corrupted",
            "Improved Easy Cast camera handling — no more brief camera lock during combat",
            "Improved quick recast after missed fish — works immediately now",
            "Improved tooltip stability — no more flickering when shift-comparing items",
            "Improved lure statistics — now shows proper lure names, old data auto-merged",
        },
        tip = "TIP: The Gear Sets tab has been redesigned. You may need to re-save your\ncombat and fishing gear sets after this update.\nCatch & Release keybind: ESC > Key Bindings > Classic Fishing Companion."
    },
    ["1.1.2"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Two-row tab layout to fit all new features",
            "Fish dropdowns now sorted alphabetically",
            "Smarter fish detection - fewer non-fish items in lists",
            "HUD dynamically scales height based on active goals",
        },
        fixes = {
            "Fixed HUD backdrop rendering on top of content",
            "Fixed non-fish items (Discarded Nutriment, Glowcap) appearing in fish lists",
            "Fixed Sharpened Fish Hook ID and Easy Cast support",
            "Fixed HUD showing wrong lure name for same-bonus lures",
            "Fixed tooltip flashing when swapping to fishing gear",
            "Added console warning when casting without a lure (shown max once per 10 min)",
        },
        tip = "TIP: Set up Catch & Release: ESC > Settings > Key Bindings > scroll to\nClassic Fishing Companion > bind a key to Release Fish.\nRequires a full client restart after setting the keybind."
    },
    ["1.1.1"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Two-row tab layout to fit all new features",
            "Fish dropdowns now sorted alphabetically",
            "Smarter fish detection - fewer non-fish items in lists",
            "HUD dynamically scales height based on active goals",
        },
        fixes = {
            "Fixed HUD backdrop rendering on top of content",
            "Fixed non-fish items (Discarded Nutriment, Glowcap) appearing in fish lists",
            "Fixed Sharpened Fish Hook ID and Easy Cast support",
            "Fixed HUD showing wrong lure name for same-bonus lures",
        },
        tip = "TIP: Set up Catch & Release: ESC > Settings > Key Bindings > scroll to\nClassic Fishing Companion > bind a key to Release Fish.\nRequires a full client restart after setting the keybind."
    },
    ["1.1.0"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Two-row tab layout to fit all new features",
            "Fish dropdowns now sorted alphabetically",
            "Smarter fish detection - fewer non-fish items in lists",
            "HUD dynamically scales height based on active goals",
        },
        fixes = {
            "Fixed HUD backdrop rendering on top of content",
            "Fixed non-fish items (Discarded Nutriment, Glowcap) appearing in fish lists",
            "Fixed Sharpened Fish Hook spell ID - lure now properly detected on fishing pole",
        },
        tip = "TIP: Set up Catch & Release: ESC > Settings > Key Bindings > scroll to\nClassic Fishing Companion > bind a key to Release Fish.\nRequires a full client restart after setting the keybind."
    },
    ["1.0.18"] = {
        features = {
            "Goals Tab - Set catch goals for specific fish with progress bars!",
            "Goals display on the HUD with color-coded progress (yellow at 75%%, green on completion)",
            "Catch & Release Tab - Mark fish for deletion via keybind to keep bags clean",
            "Two-row tab layout to fit all new features",
            "Fish dropdowns now sorted alphabetically",
            "Smarter fish detection - fewer non-fish items in lists",
            "HUD dynamically scales height based on active goals",
        },
        fixes = {
            "Fixed HUD backdrop rendering on top of content",
            "Fixed non-fish items (Discarded Nutriment, Glowcap) appearing in fish lists",
        },
        tip = "TIP: Set up Catch & Release: ESC > Settings > Key Bindings > scroll to\nClassic Fishing Companion > bind a key to Release Fish.\nRequires a full client restart after setting the keybind."
    },
    ["1.0.17"] = {
        features = {
            "Keybinding Support - Bind keys to Toggle HUD and Toggle UI!",
            "/cfc hud command - Toggle Stats HUD from chat",
            "TBC fish detection - Crawdad, Darter, Feltail, Crocolisk now tracked",
            "Nat Pagle quest fish detection - Ahi, Striker, Sailfin now tracked",
        },
        fixes = {},
        tip = "TIP: Open Key Bindings (Escape > Options > KeyBindings) and scroll to\nClassic Fishing Companion to set your hotkeys!"
    },
    ["1.0.14"] = {
        features = {
            "Zones Tab - Redesigned History into a zone-based collapsible view!",
            "Click any zone to see all fish caught there with icons and counts",
            "Zone stats: total fish, unique species, %% of total catches",
            "Fish stats: catch count, %% of zone catches, best hour of day",
            "Best Hour tooltip on all fish across Zones and Catch List tabs",
        },
        fixes = {},
        tip = "TIP: Click on a zone header to expand it and see your fish!\nBest Hour helps identify AM vs PM fish spawns."
    },
    ["1.0.13"] = {
        features = {
            "Auto-Swap Combat Weapons - Automatically swap to combat weapons when attacked!",
            "If not casting when combat starts, weapons swap instantly",
            "If actively fishing, a button appears to click to swap",
            "When combat ends, auto-swaps back to your fishing pole",
        },
        fixes = {},
        tip = "TIP: Enable 'Auto-Swap Combat Weapons' in Settings!\nYour current gear is auto-saved before each fishing swap, so you can fish safely knowing you can defend yourself."
    },
    ["1.0.12"] = {
        features = {
            "Easy Cast - Double right-click to cast and auto-apply lures!",
            "No more macros needed - Easy Cast handles lure application automatically",
            "Rare fish sound notification when catching rare fish",
            "Settings tab reorganized into sections for easier navigation",
            "Easy Cast status indicator on Lure tab",
        },
        fixes = {
            "Fixed gear swapper not equipping both weapons when dual-wielding identical one-handed weapons",
        },
        tip = "TIP: Enable Easy Cast in Settings, then double right-click to cast!\nWith a lure selected, Easy Cast will auto-apply it when needed."
    },
    ["1.0.11"] = {
        features = {
            "Easy Cast - Double right-click to cast and auto-apply lures!",
            "No more macros needed - Easy Cast handles lure application automatically",
            "Rare fish sound notification when catching rare fish",
            "Settings tab reorganized into sections for easier navigation",
            "Easy Cast status indicator on Lure tab",
        },
        fixes = {
            "Fixed mob loot being tracked as fish catches during combat",
            "Fixed Easy Cast interfering with combat actions",
            "Loot windows now properly block Easy Cast recasting",
            "Purge button now works with lure usage statistics (case-insensitive)",
        },
        tip = "TIP: Enable Easy Cast in Settings, then double right-click to cast!\nWith a lure selected, Easy Cast will auto-apply it when needed."
    },
    ["1.0.10"] = {
        features = {
            "Auto-Swap Gear on HUD Toggle",
            "Right-click minimap to show HUD = equips fishing gear",
            "Right-click minimap to hide HUD = equips combat gear",
            "New setting in Settings tab to enable/disable",
        },
        fixes = {},
        tip = "TIP: Enable 'Auto-Swap Gear on HUD Toggle' in Settings for one-click fishing setup!\nMake sure to save your fishing gear set first. Your current gear is auto-saved on swap."
    },
    ["1.0.9"] = {
        features = {
            "Full TBC (The Burning Crusade) support!",
            "Macro-based lure application for TBC (workaround for API restrictions)",
            "HUD lure button opens Lure Manager in TBC (Blizzard blocked direct application API)",
            "Dynamic lure icon on HUD button (changes with selected lure)",
            "Max skill announcement updated to 375 for TBC",
            "All v1.0.8 features work in both Classic Era and TBC",
            "SavedVariables automatically transfer when moving to TBC",
        },
        fixes = {
            "Fixed lure detection not working in TBC",
            "Fixed missing lure warnings in TBC",
            "Fixed per-character mode Cancel button in TBC",
            "Fixed Statistics tab layout overlapping in TBC",
        },
        tip = "TIP: In TBC, click the HUD lure button to open Lure Manager, then use 'Update CFC_ApplyLure Macro'!\nYour fishing data will seamlessly transfer from Classic Era to TBC."
    },
    ["1.0.8"] = {
        features = {
            "Renamed 'Fish List' to 'Catch List' for clarity",
            "Separated fish from miscellaneous catches (lockboxes, gear, etc.)",
            "Rich tooltips on catches showing statistics and locations",
            "Per-Character Statistics mode (optional)",
            "Copy account-wide data to character when enabling per-character mode",
            "Smart fish categorization using item types and keywords",
        },
        fixes = {
            "Improved catch categorization logic",
            "Better handling of non-fish items (armor, potions, gems, etc.)",
            "Fixed miscellaneous items being shown as fish",
        },
        tip = "TIP: Hover over catches in the Catch List to see detailed statistics!\nEnable Per-Character mode in Settings to track each character separately."
    },
    ["1.0.7"] = {
        features = {
            "Configurable lure warning interval (30, 60, or 90 seconds)",
            "New dropdown in Settings to choose warning frequency",
        },
        fixes = {
            "Fixed 'Unknown Lure (ID: XXX)' appearing in statistics",
            "Non-fishing enchants no longer tracked as lures",
            "Purge function now removes items from lure usage data",
            "Renamed 'Buff' to 'Lure' throughout the UI for clarity",
        },
        tip = "TIP: If you have 'Unknown Lure (ID: XXX)' in your statistics,\nuse Purge Item in Settings to remove it!"
    },
    ["1.0.6"] = {
        features = {
            "Refresh Icons button to update fish icons from bags",
            "Automatic background icon refresh (every 5 minutes)",
            "What's New dialog for version updates",
            "Automatic database migration system",
            "Centralized version management (CFC.VERSION)",
            "Statistics Tab: Hourly productivity analysis",
            "Statistics Tab: Weekly breakdown (last 7 days)",
            "Statistics Tab: Monthly breakdown (last 4 weeks)",
            "Visual bar graphs for statistics",
            "Fish rarity color coding (gray/white/green/blue/purple)",
            "Catch milestone notifications (10, 50, 100, 500, etc.)",
            "Max fishing skill announcement to chat channels",
            "Centralized color codes and constants"
        },
        fixes = {
            "Fixed lure statistics incrementing on /reload",
            "Improved Fish List icon loading reliability",
            "Better WoW API item data caching",
            "Fixed debug spam in Apply Lure function",
            "Added nil checks to catch history loops",
            "Improved gear swap error messages",
            "Locale-independent lure detection using enchant IDs"
        },
        tip = "Check out the new bar graphs in Statistics!\nSet your max skill announcement channel in Settings."
    }
}

-- Function to build What's New dialog text
local function GetWhatsNewText(version)
    local content = whatsNewContent[version]
    if not content then
        return "|cff00ff00What's New in v" .. version .. "|r\n\n|cffffffffNo release notes available for this version.|r"
    end

    local text = "|cff00ff00What's New in v" .. version .. "|r\n\n"

    -- Community callout at the top of every version's notes for now
    text = text .. "|cffffcc00Join our in-game CFC Community:|r |cff88ccff" .. COMMUNITY_INVITE_URL .. "|r\n\n"

    -- Add features
    if content.features and #content.features > 0 then
        text = text .. "|cffffcc00New Features:|r\n"
        for _, feature in ipairs(content.features) do
            text = text .. "• " .. feature .. "\n"
        end
        text = text .. "\n"
    end

    -- Add changes
    if content.changes and #content.changes > 0 then
        text = text .. "|cffffcc00Updates:|r\n"
        for _, change in ipairs(content.changes) do
            text = text .. "• " .. change .. "\n"
        end
        text = text .. "\n"
    end

    -- Add fixes
    if content.fixes and #content.fixes > 0 then
        text = text .. "|cffffcc00Bug Fixes:|r\n"
        for _, fix in ipairs(content.fixes) do
            text = text .. "• " .. fix .. "\n"
        end
        text = text .. "\n"
    end

    -- Add tip
    if content.tip then
        text = text .. "|cff88ccff" .. content.tip .. "|r"
    end

    return text
end

-- What's New dialog (dynamic content)
StaticPopupDialogs["CFC_WHATS_NEW"] = {
    text = GetWhatsNewText(CFC.VERSION or "1.0.8"),
    button1 = "Got it!",
    button2 = "Don't show again",
    button3 = "Join Community",
    noCloseOnAlt = true,  -- keep What's New open behind the copy box
    OnAlt = function()
        StaticPopup_Show("CFC_COMMUNITY_LINK")
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    OnAccept = function()
        -- User acknowledged, do nothing (will show again next version)
    end,
    OnCancel = function()
        -- User clicked "Don't show again"
        if CFC and CFC.db and CFC.db.profile then
            CFC.db.profile.whatsNewDismissed = CFC.VERSION
        end
    end,
}

-- Create custom export/import dialog
local exportImportFrame = nil

function UI:CreateExportImportDialog()
    if exportImportFrame then
        return exportImportFrame
    end

    -- Create frame
    local frame = CreateFrame("Frame", "CFCExportImportFrame", UIParent, "BasicFrameTemplateWithInset")
    Theme.SkinWindow(frame)
    frame:SetSize(500, 400)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.title:SetPoint("TOP", frame, "TOP", 0, -10)
    frame.title:SetText("Export/Import Data")
    Theme.StyleTitle(frame.title)

    -- Close button
    frame.CloseButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    -- Instructions
    frame.instructions = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.instructions:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -30)
    frame.instructions:SetWidth(470)
    frame.instructions:SetJustifyH("LEFT")
    frame.instructions:SetText("Copy the data below (Ctrl+A, Ctrl+C) or paste imported data here:")

    -- Background container for visual background
    frame.bgContainer = CreateFrame("Frame", nil, frame)
    frame.bgContainer:SetPoint("TOPLEFT", frame.instructions, "BOTTOMLEFT", 5, -10)
    frame.bgContainer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -15, 50)

    -- Create background texture
    frame.bg = frame.bgContainer:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints(frame.bgContainer)
    frame.bg:SetColorTexture(Theme.Color(Theme.BRONZE_DARK, 0.9))

    -- Scroll frame for the edit box
    frame.scrollFrame = Theme.CreateScrollFrame(frame.bgContainer, "CFCExportScrollFrame")
    frame.scrollFrame:SetPoint("TOPLEFT", 5, -5)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", -25, 5)

    -- Edit box
    frame.editBox = CreateFrame("EditBox", "CFCExportEditBox", frame.scrollFrame)
    frame.editBox:SetMultiLine(true)
    frame.editBox:SetMaxLetters(0)
    frame.editBox:SetFontObject(GameFontHighlightSmall)
    frame.editBox:SetWidth(420)
    frame.editBox:SetAutoFocus(false)
    frame.editBox:SetEnabled(true)

    frame.editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    -- Enable Ctrl+A to select all
    frame.editBox:SetScript("OnChar", function(self, text)
        -- This allows text input
    end)

    frame.scrollFrame:SetScrollChild(frame.editBox)

    -- Copy All button
    frame.copyButton = CreateFrame("Button", "CFCCopyAllButton", frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.copyButton)
    frame.copyButton:SetSize(120, 25)
    frame.copyButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 15, 15)
    frame.copyButton:SetText("Select All")
    frame.copyButton:SetScript("OnClick", function()
        frame.editBox:HighlightText()
        frame.editBox:SetFocus()
    end)

    -- Import button
    frame.importButton = CreateFrame("Button", "CFCImportButton", frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.importButton)
    frame.importButton:SetSize(120, 25)
    frame.importButton:SetPoint("BOTTOM", frame, "BOTTOM", 0, 15)
    frame.importButton:SetText("Import Data")
    frame.importButton:SetScript("OnClick", function()
        local importString = frame.editBox:GetText()
        if importString and importString ~= "" then
            if CFC.ImportData then
                CFC:ImportData(importString)
                frame:Hide()
            end
        else
            print("|cffff0000Classic Fishing Companion:|r No data to import!")
        end
    end)

    -- Close button
    frame.closeButton = CreateFrame("Button", "CFCCloseButton", frame, "UIPanelButtonTemplate")
    Theme.SkinButton(frame.closeButton)
    frame.closeButton:SetSize(120, 25)
    frame.closeButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -15, 15)
    frame.closeButton:SetText("Close")
    frame.closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    exportImportFrame = frame
    return frame
end

function UI:ShowExportDialog(data)
    local frame = self:CreateExportImportDialog()
    frame.title:SetText("Export Data")
    frame.instructions:SetText("Click 'Select All', then use |cff00ff00Ctrl+Insert|r to copy (or right-click and copy):")
    frame.editBox:SetText(data)
    frame.editBox:HighlightText()
    frame.editBox:SetFocus()
    frame.importButton:Hide()
    frame.copyButton:Show()
    frame:Show()
end

function UI:ShowImportDialog()
    local frame = self:CreateExportImportDialog()
    frame.title:SetText("Import Data")
    frame.instructions:SetText("|cffff0000WARNING:|r Paste data using |cff00ff00Shift+Insert|r or Ctrl+V. This will replace your current data!")
    frame.editBox:SetText("")
    frame.importButton:Show()
    frame.copyButton:Hide()
    frame:Show()

    -- Focus the edit box after a brief delay to ensure it's ready
    C_Timer.After(0.1, function()
        frame.editBox:SetFocus()
        frame.editBox:SetCursorPosition(0)
    end)
end

-- Create and show purge item dialog
function UI:ShowPurgeDialog(prefillName)
    -- Create simple input dialog
    local dialog = CreateFrame("Frame", "CFCPurgeDialog", UIParent, "BasicFrameTemplateWithInset")
    Theme.SkinWindow(dialog)
    dialog:SetSize(400, 150)
    dialog:SetPoint("CENTER")
    dialog:SetFrameStrata("DIALOG")
    dialog:SetMovable(true)
    dialog:EnableMouse(true)
    dialog:RegisterForDrag("LeftButton")
    dialog:SetScript("OnDragStart", dialog.StartMoving)
    dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)

    -- Title
    dialog.title = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    dialog.title:SetPoint("TOP", dialog, "TOP", 0, -10)
    dialog.title:SetText("Purge Item")
    Theme.StyleTitle(dialog.title)

    -- Instructions
    dialog.instructions = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dialog.instructions:SetPoint("TOPLEFT", dialog, "TOPLEFT", 15, -30)
    dialog.instructions:SetWidth(370)
    dialog.instructions:SetJustifyH("LEFT")
    dialog.instructions:SetText("Enter the exact name of the item to remove from your database:")

    -- Input box
    dialog.inputBox = CreateFrame("EditBox", "CFCPurgeInputBox", dialog, "InputBoxTemplate")
    dialog.inputBox:SetSize(360, 30)
    dialog.inputBox:SetPoint("TOP", dialog.instructions, "BOTTOM", 0, -10)
    dialog.inputBox:SetAutoFocus(true)
    dialog.inputBox:SetMaxLetters(100)

    -- Pre-fill when opened from a Catch List row
    if prefillName then
        dialog.inputBox:SetText(prefillName)
        dialog.inputBox:HighlightText()
    end

    dialog.inputBox:SetScript("OnEscapePressed", function(self)
        dialog:Hide()
        dialog:SetParent(nil)
        dialog = nil
    end)

    dialog.inputBox:SetScript("OnEnterPressed", function(self)
        local itemName = self:GetText()
        if itemName and itemName ~= "" then
            if CFC.PurgeItem then
                CFC:PurgeItem(itemName)
            end
        end
        dialog:Hide()
        dialog:SetParent(nil)
        dialog = nil
    end)

    -- Purge button
    dialog.purgeButton = CreateFrame("Button", "CFCPurgeConfirmButton", dialog, "UIPanelButtonTemplate")
    Theme.SkinButton(dialog.purgeButton)
    dialog.purgeButton:SetSize(120, 25)
    dialog.purgeButton:SetPoint("BOTTOM", dialog, "BOTTOM", -65, 15)
    dialog.purgeButton:SetText("Purge Item")
    dialog.purgeButton:SetScript("OnClick", function()
        local itemName = dialog.inputBox:GetText()
        if itemName and itemName ~= "" then
            if CFC.PurgeItem then
                CFC:PurgeItem(itemName)
            end
        else
            print("|cffff0000Classic Fishing Companion:|r Please enter an item name!")
        end
        dialog:Hide()
        dialog:SetParent(nil)
        dialog = nil
    end)

    -- Cancel button
    dialog.cancelButton = CreateFrame("Button", "CFCPurgeCancelButton", dialog, "UIPanelButtonTemplate")
    Theme.SkinButton(dialog.cancelButton)
    dialog.cancelButton:SetSize(120, 25)
    dialog.cancelButton:SetPoint("BOTTOM", dialog, "BOTTOM", 65, 15)
    dialog.cancelButton:SetText("Cancel")
    dialog.cancelButton:SetScript("OnClick", function()
        dialog:Hide()
        dialog:SetParent(nil)
        dialog = nil
    end)

    -- Close button
    dialog.CloseButton:SetScript("OnClick", function()
        dialog:Hide()
        dialog:SetParent(nil)
        dialog = nil
    end)

    dialog:Show()

    -- Focus the input box after a brief delay
    C_Timer.After(0.1, function()
        if dialog and dialog.inputBox then
            dialog.inputBox:SetFocus()
        end
    end)
end

-- Entry under Esc > Options > AddOns. The addon's settings live in the main
-- window, so this page just points there.
if Settings and Settings.RegisterCanvasLayoutCategory then
    local optionsPanel = CreateFrame("Frame")

    optionsPanel.title = optionsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    optionsPanel.title:SetPoint("TOPLEFT", optionsPanel, "TOPLEFT", 16, -16)
    optionsPanel.title:SetText("Classic Fishing Companion")

    optionsPanel.desc = optionsPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    optionsPanel.desc:SetPoint("TOPLEFT", optionsPanel.title, "BOTTOMLEFT", 0, -8)
    optionsPanel.desc:SetText("Stats, gear sets, lures and settings are in the main window. You can also open it with /cfc.")

    local function OpenFromOptions(tabName)
        if SettingsPanel and SettingsPanel:IsShown() then
            HideUIPanel(SettingsPanel)
        end
        CFC:OpenUITab(tabName)
    end

    optionsPanel.openButton = CreateFrame("Button", nil, optionsPanel, "UIPanelButtonTemplate")

    Theme.SkinButton(optionsPanel.openButton)
    optionsPanel.openButton:SetSize(180, 25)
    optionsPanel.openButton:SetPoint("TOPLEFT", optionsPanel.desc, "BOTTOMLEFT", 0, -16)
    optionsPanel.openButton:SetText("Open Main Window")
    optionsPanel.openButton:SetScript("OnClick", function() OpenFromOptions("overview") end)

    optionsPanel.settingsButton = CreateFrame("Button", nil, optionsPanel, "UIPanelButtonTemplate")

    Theme.SkinButton(optionsPanel.settingsButton)
    optionsPanel.settingsButton:SetSize(180, 25)
    optionsPanel.settingsButton:SetPoint("LEFT", optionsPanel.openButton, "RIGHT", 8, 0)
    optionsPanel.settingsButton:SetText("Open Settings")
    optionsPanel.settingsButton:SetScript("OnClick", function() OpenFromOptions("settings") end)

    local category = Settings.RegisterCanvasLayoutCategory(optionsPanel, "Classic Fishing Companion")
    Settings.RegisterAddOnCategory(category)
end
