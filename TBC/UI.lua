-- Classic Fishing Companion - UI Module
-- Handles the main interface window and displays

local addonName, addon = ...

CFC.UI = {}
local UI = CFC.UI

-- UI State
local mainFrame = nil
local currentTab = "overview"
local historyExpandedZones = {}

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

    -- TBC raw fish are "Trade Goods/Cooking"
    if not isFish and itemType and itemSubType then
        local typeLower = string.lower(itemType)
        local subTypeLower = string.lower(itemSubType)
        if typeLower == "trade goods" and string.find(subTypeLower, "cooking") then
            isFish = true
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

-- Initialize UI
function CFC:InitializeUI()
    if mainFrame then
        return
    end

    -- Create main frame
    mainFrame = CreateFrame("Frame", "CFCMainFrame", UIParent, "BasicFrameTemplateWithInset")
    mainFrame:SetSize(600, 450)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:Hide()

    -- Title
    mainFrame.title = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    mainFrame.title:SetPoint("TOP", mainFrame, "TOP", 0, -5)
    mainFrame.title:SetText("Classic Fishing Companion")

    -- Close button (use built-in from template)
    mainFrame.CloseButton:SetScript("OnClick", function()
        mainFrame:Hide()
    end)

    -- Create tab buttons
    UI:CreateTabs()

    -- Create content area
    mainFrame.content = CreateFrame("Frame", nil, mainFrame)
    mainFrame.content:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 10, -95)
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

-- Create tab buttons (2 rows)
function UI:CreateTabs()
    local row1 = {
        { name = "overview", label = "Overview" },
        { name = "fishlist", label = "Catch List" },
        { name = "history", label = "Zones" },
        { name = "stats", label = "Statistics" },
        { name = "gearsets", label = "Gear Sets" },
        { name = "lures", label = "Lure" },
        { name = "goals", label = "Goals" },
    }

    local row2 = {
        { name = "release", label = "Release" },
        { name = "settings", label = "Settings" },
    }

    local buttonWidth = 80
    local spacing = 3
    local allTabs = {}

    -- Row 1
    local totalWidth1 = (#row1 * buttonWidth) + ((#row1 - 1) * spacing)
    local startX1 = (600 - totalWidth1) / 2

    for i, tab in ipairs(row1) do
        local button = CreateFrame("Button", "CFCTab" .. tab.name, mainFrame, "UIPanelButtonTemplate")
        button:SetSize(buttonWidth, 25)
        button:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", startX1 + (i - 1) * (buttonWidth + spacing), -35)
        button:SetText(tab.label)
        button:SetScript("OnClick", function() UI:ShowTab(tab.name) end)
        tab.button = button
        mainFrame["tab" .. tab.name] = button
        table.insert(allTabs, tab)
    end

    -- Row 2
    local totalWidth2 = (#row2 * buttonWidth) + ((#row2 - 1) * spacing)
    local startX2 = (600 - totalWidth2) / 2

    for i, tab in ipairs(row2) do
        local button = CreateFrame("Button", "CFCTab" .. tab.name, mainFrame, "UIPanelButtonTemplate")
        button:SetSize(buttonWidth, 25)
        button:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", startX2 + (i - 1) * (buttonWidth + spacing), -62)
        button:SetText(tab.label)
        button:SetScript("OnClick", function() UI:ShowTab(tab.name) end)
        tab.button = button
        mainFrame["tab" .. tab.name] = button
        table.insert(allTabs, tab)
    end

    mainFrame.tabs = allTabs
end

-- Show specific tab
function UI:ShowTab(tabName)
    currentTab = tabName

    -- Update button states
    for _, tab in ipairs(mainFrame.tabs) do
        if tab.name == tabName then
            tab.button:LockHighlight()
        else
            tab.button:UnlockHighlight()
        end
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

    frame.recentList = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.recentList:SetPoint("TOPLEFT", frame.recentTitle, "BOTTOMLEFT", 5, -10)
    frame.recentList:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 10)

    frame.recentContent = CreateFrame("Frame", nil, frame.recentList)
    frame.recentContent:SetSize(530, 1)
    frame.recentList:SetScrollChild(frame.recentContent)

    frame.recentText = frame.recentContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.recentText:SetPoint("TOPLEFT", frame.recentContent, "TOPLEFT", 5, -5)
    frame.recentText:SetJustifyH("LEFT")
    frame.recentText:SetJustifyV("TOP")
    frame.recentText:SetWidth(510)
    frame.recentText:SetNonSpaceWrap(false)
    frame.recentText:SetWordWrap(true)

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
    local recentText = ""

    for _, catch in ipairs(recent) do
        local itemName = catch.itemName or "Unknown"
        local coloredName = CFC:GetColoredItemName(itemName)
        local location = catch.zone or "Unknown Zone"
        if catch.subzone and catch.subzone ~= "" then
            location = location .. " - " .. catch.subzone
        end
        recentText = recentText .. coloredName .. " - " .. location .. "\n"
    end

    if recentText == "" then
        recentText = "No catches yet. Go fishing!"
    end

    frame.recentText:SetText(recentText)

    -- Update scroll child height based on text content
    local textHeight = frame.recentText:GetStringHeight()
    frame.recentContent:SetHeight(math.max(150, textHeight + 10))
end

-- Create Catch List Tab
function UI:CreateFishListTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Add "Refresh Icons" button at the top
    local refreshButton = CreateFrame("Button", nil, frame, "GameMenuButtonTemplate")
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
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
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

        -- Determine if this is a fish or miscellaneous item
        local isFish = false
        local nameLower = string.lower(item.name)

        -- First priority: Check for fish keywords (these override everything else)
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

        for _, keyword in ipairs(fishKeywords) do
            if string.find(nameLower, keyword) then
                isFish = true
                break
            end
        end

        -- If not a fish by name, check item type
        if not isFish and itemType and itemSubType then
            local typeLower = string.lower(itemType)
            local subTypeLower = string.lower(itemSubType)

            -- Fish are consumables with "Food" or "Food & Drink" subtype
            -- But NOT potions, elixirs, scrolls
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

        -- Override: If it's marked as fish but has certain keywords, it's actually misc
        -- But ONLY if it doesn't explicitly have "fish" in the name
        if isFish and not string.find(nameLower, "fish") then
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

            for _, keyword in ipairs(miscKeywords) do
                if string.find(nameLower, "%f[%a]" .. keyword) then
                    isFish = false
                    break
                end
            end
        end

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
            entry.bg:SetColorTexture(0.1, 0.1, 0.1, 0.5)

            -- Icon texture
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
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
            entry.bg:SetColorTexture(0.1, 0.1, 0.1, 0.5)

            -- Icon texture
            entry.icon = entry:CreateTexture(nil, "ARTWORK")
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

    -- Scroll frame
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(550, 1)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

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
    frame.bg:SetColorTexture(0.15, 0.15, 0.15, 0.6)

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
    frame.separator:SetColorTexture(0.3, 0.3, 0.3, 0.8)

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
    entry.bg:SetColorTexture(0.08, 0.08, 0.08, 0.4)

    -- Fish icon
    entry.icon = entry:CreateTexture(nil, "ARTWORK")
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

-- Create a horizontal bar for graphs
function UI:CreateBar(parent, index)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(350, 18)

    -- Label (day name or week label)
    bar.label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.label:SetPoint("LEFT", bar, "LEFT", 0, 0)
    bar.label:SetWidth(80)
    bar.label:SetJustifyH("LEFT")

    -- Bar background
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetPoint("LEFT", bar.label, "RIGHT", 5, 0)
    bar.bg:SetSize(200, 14)
    bar.bg:SetColorTexture(0.2, 0.2, 0.2, 0.8)

    -- Bar fill
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetPoint("LEFT", bar.bg, "LEFT", 0, 0)
    bar.fill:SetHeight(14)
    bar.fill:SetColorTexture(0.0, 0.8, 0.4, 1.0)  -- Green fill

    -- Value text
    bar.value = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.value:SetPoint("LEFT", bar.bg, "RIGHT", 5, 0)
    bar.value:SetWidth(50)
    bar.value:SetJustifyH("LEFT")

    return bar
end

-- Create Stats Tab
function UI:CreateStatsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Scroll frame for stats
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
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
        bar.fill:SetColorTexture(1.0, 0.6, 0.0, 1.0)  -- Orange fill for hourly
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
        bar.fill:SetColorTexture(0.2, 0.6, 1.0, 1.0)  -- Blue fill for weekly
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
            local fillWidth = (hour.catches / math.max(maxHourlyCatches, 1)) * 200
            bar.fill:SetWidth(math.max(fillWidth, 1))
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
            local fillWidth = (day.catches / math.max(maxDailyCatches, 1)) * 200
            bar.fill:SetWidth(math.max(fillWidth, 1))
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
            local fillWidth = (week.catches / math.max(maxWeeklyCatches, 1)) * 200
            bar.fill:SetWidth(math.max(fillWidth, 1))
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

    -- Update scroll height (increased for new stats sections)
    frame.scrollChild:SetHeight(math.max(350, 1400))
end

-- Create Gear Sets Tab
function UI:CreateGearSetsTab()
    local frame = CreateFrame("Frame", nil, mainFrame.content)
    frame:SetAllPoints()
    frame:Hide()

    -- Title
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.title:SetText("Gear Sets Manager")

    -- Description
    frame.desc = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.desc:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -4)
    frame.desc:SetWidth(560)
    frame.desc:SetJustifyH("LEFT")
    frame.desc:SetText("Equip the gear you want, then click Save. |cff00ff00Green|r = available, |cffff0000Red|r = missing from bags.")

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
    frame.activeSet = "current"

    -- Toggle buttons
    frame.combatToggle = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.combatToggle:SetSize(100, 22)
    frame.combatToggle:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -8)
    frame.combatToggle:SetText("|cffff8000Current|r")
    frame.combatToggle:SetScript("OnClick", function()
        frame.activeSet = "current"
        UI:UpdateGearSetsTab()
    end)

    frame.fishingToggle = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.fishingToggle:SetSize(100, 22)
    frame.fishingToggle:SetPoint("LEFT", frame.combatToggle, "RIGHT", 4, 0)
    frame.fishingToggle:SetText("|cff00ccffFishing|r")
    frame.fishingToggle:SetScript("OnClick", function()
        frame.activeSet = "fishing"
        UI:UpdateGearSetsTab()
    end)

    -- Save button (only for fishing set)
    frame.saveBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.saveBtn:SetSize(120, 22)
    frame.saveBtn:SetPoint("LEFT", frame.fishingToggle, "RIGHT", 4, 0)
    frame.saveBtn:SetText("Save Set")
    frame.saveBtn:SetScript("OnClick", function()
        CFC:SaveGearSet("fishing")
        UI:UpdateGearSetsTab()
        CFC:Print("|cff00ff00Classic Fishing Companion:|r Fishing Gear saved!")
    end)

    -- Swap Gear Button
    frame.swapGearBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.swapGearBtn:SetSize(90, 22)
    frame.swapGearBtn:SetPoint("LEFT", frame.saveBtn, "RIGHT", 4, 0)
    frame.swapGearBtn:SetText("Swap Gear")
    frame.swapGearBtn:SetScript("OnClick", function()
        CFC:SwapGear()
        UI:UpdateGearSetsTab()
    end)

    -- Clear All Button
    frame.clearSetsBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.clearSetsBtn:SetSize(70, 22)
    frame.clearSetsBtn:SetPoint("LEFT", frame.swapGearBtn, "RIGHT", 4, 0)
    frame.clearSetsBtn:SetText("Clear All")
    local clearFont = frame.clearSetsBtn:GetFontString()
    clearFont:SetFont("Fonts\\FRIZQT__.TTF", 9)
    frame.clearSetsBtn:SetScript("OnClick", function()
        StaticPopup_Show("CFC_CLEAR_GEAR_SETS")
    end)

    -- Status line
    frame.statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.statusText:SetPoint("TOPLEFT", frame.combatToggle, "BOTTOMLEFT", 0, -6)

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
    local frame = mainFrame.gearsets
    if not frame or not frame:IsVisible() then
        return
    end

    local activeSet = frame.activeSet or "current"
    local gearData = CFC.db.profile.gearSets[activeSet] or {}
    local isEmpty = not next(gearData)

    -- Update toggle highlights
    if activeSet == "current" then
        frame.combatToggle:LockHighlight()
        frame.fishingToggle:UnlockHighlight()
    else
        frame.combatToggle:UnlockHighlight()
        frame.fishingToggle:LockHighlight()
    end

    -- Update save button and description based on active set
    if activeSet == "current" then
        frame.saveBtn:Hide()
        frame.desc:SetText("Your current gear is |cff00ff00auto-saved|r before each fishing swap. |cff00ff00Green|r = available, |cffff0000Red|r = missing from bags.")
    else
        frame.saveBtn:SetText("Save Fishing Gear")
        frame.saveBtn:Enable()
        frame.saveBtn:Show()
        frame.desc:SetText("Equip your fishing gear, then click Save. |cff00ff00Green|r = available, |cffff0000Red|r = missing from bags.")
    end

    -- Hide all rows
    for i = 1, #frame.rows do
        frame.rows[i].icon:Hide()
        frame.rows[i].slot:Hide()
        frame.rows[i].name:Hide()
        frame.rows[i].avail:Hide()
    end

    if isEmpty then
        if activeSet == "current" then
            frame.statusText:SetText("|cffff0000No gear saved yet|r - Gear will be auto-saved when you swap to fishing.")
        else
            frame.statusText:SetText("|cffff0000No gear saved|r - Equip your fishing gear, then click Save.")
        end
    else
        -- Validate the active set
        local validation = CFC:ValidateGearSet(activeSet)

        -- Status line
        if validation.missing > 0 then
            frame.statusText:SetText("|cff00ff00" .. validation.available .. "|r/" .. validation.total .. " items available  |cffff0000(" .. validation.missing .. " missing)|r")
        else
            frame.statusText:SetText("|cff00ff00" .. validation.total .. "/" .. validation.total .. " items available|r")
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
    frame.desc:SetText("Select your preferred fishing lure. With Easy Cast enabled, double right-click will automatically apply your lure when needed.")

    -- Selected lure display
    frame.selectedLureLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.selectedLureLabel:SetPoint("TOPLEFT", frame.desc, "BOTTOMLEFT", 0, -20)
    frame.selectedLureLabel:SetText("Selected Lure:")

    frame.selectedLure = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    frame.selectedLure:SetPoint("TOPLEFT", frame.selectedLureLabel, "BOTTOMLEFT", 0, -10)
    frame.selectedLure:SetText("|cffaaaaaa(None selected)|r")

    -- Clear selection button (positioned next to label)
    frame.clearBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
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

    -- Lure selection buttons
    local lureData = {
        { name = "Shiny Bauble", id = 6529, bonus = 25, icon = "INV_Misc_Orb_03" },
        { name = "Nightcrawlers", id = 6530, bonus = 50, icon = "INV_Misc_MonsterTail_03" },
        { name = "Aquadynamic Fish Lens", id = 6811, bonus = 50, icon = "INV_Misc_Spyglass_01", faction = "Alliance" },
        { name = "Bright Baubles", id = 6532, bonus = 75, icon = "INV_Misc_Gem_Variety_02" },
        { name = "Flesh Eating Worm", id = 7307, bonus = 75, icon = "INV_Misc_MonsterTail_03" },
        { name = "Aquadynamic Fish Attractor", id = 6533, bonus = 100, icon = "INV_Misc_Food_26" },
        { name = "Sharpened Fish Hook", id = 34861, bonus = 100, icon = "INV_Misc_Hook_01" },
    }

    -- Scroll frame for lure buttons
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scrollFrame:SetPoint("TOPLEFT", frame.selectedLure, "BOTTOMLEFT", 0, -15)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 10)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(frame.scrollFrame:GetWidth() or 540, #lureData * 40 + 10)
    frame.scrollFrame:SetScrollChild(frame.scrollChild)

    local yOffset = 0
    for i, lure in ipairs(lureData) do
        local btn = CreateFrame("Button", nil, frame.scrollChild, "UIPanelButtonTemplate")
        btn:SetSize(250, 30)
        btn:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 20, yOffset)

        -- Add faction icon if specified
        local buttonText = "|TInterface\\Icons\\" .. lure.icon .. ":20|t " .. lure.name .. " (+" .. lure.bonus .. ")"
        if lure.faction == "Alliance" then
            buttonText = buttonText .. " |TInterface\\PVPFrame\\PVP-Currency-Alliance:16|t"
        end
        btn:SetText(buttonText)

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

    -- Captain Rumsey's Lager section (right side, below Easy Cast)
    frame.rumseyHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.rumseyHeader:SetPoint("TOPLEFT", frame.easyCastHint, "BOTTOMLEFT", 0, -20)
    frame.rumseyHeader:SetText("|TInterface\\Icons\\INV_Drink_03:16|t Captain Rumsey's Lager")
    frame.rumseyHeader:SetTextColor(1, 0.82, 0)

    -- Auto-drink checkbox
    frame.autoDrinkCheck = CreateFrame("CheckButton", "CFCAutoDrinkCheck", frame, "UICheckButtonTemplate")
    frame.autoDrinkCheck:SetPoint("TOPLEFT", frame.rumseyHeader, "BOTTOMLEFT", 0, -10)
    frame.autoDrinkCheck.text = frame.autoDrinkCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.autoDrinkCheck.text:SetPoint("LEFT", frame.autoDrinkCheck, "RIGHT", 5, 0)
    frame.autoDrinkCheck.text:SetText("Auto-drink before casting")

    frame.autoDrinkCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.autoRumsey = self:GetChecked()
        if CFC.db.profile.settings.autoRumsey then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-drink Captain Rumsey's Lager |cff00ff00enabled|r")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Auto-drink Captain Rumsey's Lager |cffff0000disabled|r")
        end
        if CFC.HUD and CFC.HUD.UpdateRumseyIcon then CFC.HUD:UpdateRumseyIcon() end
    end)

    -- Show/hide Rumsey icon on HUD toggle button
    frame.rumseyIconToggle = CreateFrame("Button", nil, frame)
    frame.rumseyIconToggle:SetSize(24, 24)
    frame.rumseyIconToggle:SetPoint("TOPLEFT", frame.autoDrinkCheck, "BOTTOMLEFT", 2, -10)

    frame.rumseyIconToggle.texture = frame.rumseyIconToggle:CreateTexture(nil, "ARTWORK")
    frame.rumseyIconToggle.texture:SetAllPoints()
    frame.rumseyIconToggle.texture:SetTexture("Interface\\Icons\\INV_Drink_03")

    frame.rumseyIconToggleLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.rumseyIconToggleLabel:SetPoint("LEFT", frame.rumseyIconToggle, "RIGHT", 8, 0)

    frame.rumseyIconToggle:SetScript("OnClick", function()
        CFC.db.profile.settings.hudShowRumseyButton = not CFC.db.profile.settings.hudShowRumseyButton
        if CFC.HUD and CFC.HUD.UpdateRumseyIcon then CFC.HUD:UpdateRumseyIcon() end
        UI:UpdateLuresTab()
    end)

    frame.rumseyIconToggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Captain Rumsey's Lager", 1, 1, 1)
        GameTooltip:AddLine("Click to show/hide the Rumsey icon on the HUD", 0.8, 0.8, 0.8)
        local count = GetItemCount(34832)
        GameTooltip:AddLine("In bags: " .. count, 0.6, 1, 0.6)
        GameTooltip:Show()
    end)

    frame.rumseyIconToggle:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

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
        local lureNames = {
            [6529] = "|TInterface\\Icons\\INV_Misc_Orb_03:20|t Shiny Bauble (+25)",
            [6530] = "|TInterface\\Icons\\INV_Misc_MonsterTail_03:20|t Nightcrawlers (+50)",
            [6532] = "|TInterface\\Icons\\INV_Misc_Gem_Variety_02:20|t Bright Baubles (+75)",
            [7307] = "|TInterface\\Icons\\INV_Misc_MonsterTail_03:20|t Flesh Eating Worm (+75)",
            [6533] = "|TInterface\\Icons\\INV_Misc_Food_26:20|t Aquadynamic Fish Attractor (+100)",
            [6811] = "|TInterface\\Icons\\INV_Misc_Spyglass_01:20|t Aquadynamic Fish Lens (+50) |TInterface\\PVPFrame\\PVP-Currency-Alliance:16|t",
            [34861] = "|TInterface\\Icons\\INV_Misc_Hook_01:20|t Sharpened Fish Hook (+100)",
        }
        frame.selectedLure:SetText(lureNames[selectedLureID] or "|cffaaaaaa(Unknown)|r")
    else
        frame.selectedLure:SetText("|cffaaaaaa(None selected)|r")
    end

    -- Update Easy Cast status
    if CFC.db.profile.settings.easyCast then
        frame.easyCastStatus:SetText("Enabled")
        frame.easyCastStatus:SetTextColor(0, 1, 0)  -- Green
        frame.easyCastHint:SetText("Double right-click to apply lure and cast.")
    else
        frame.easyCastStatus:SetText("Disabled")
        frame.easyCastStatus:SetTextColor(1, 0, 0)  -- Red
        frame.easyCastHint:SetText("Go to Settings tab to enable Easy Cast.")
    end

    -- Update Rumsey controls
    frame.autoDrinkCheck:SetChecked(CFC.db.profile.settings.autoRumsey)

    -- Update Rumsey icon toggle appearance
    if CFC.db.profile.settings.hudShowRumseyButton then
        frame.rumseyIconToggle.texture:SetDesaturated(false)
        frame.rumseyIconToggle.texture:SetVertexColor(1, 1, 1)
        frame.rumseyIconToggleLabel:SetText("HUD Icon: |cff00ff00Visible|r")
    else
        frame.rumseyIconToggle.texture:SetDesaturated(true)
        frame.rumseyIconToggle.texture:SetVertexColor(0.5, 0.5, 0.5)
        frame.rumseyIconToggleLabel:SetText("HUD Icon: |cffff0000Hidden|r")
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

    frame.fishDropdown = CreateFrame("Frame", "CFCGoalFishDropdown", frame, "UIDropDownMenuTemplate")
    frame.fishDropdown:SetPoint("LEFT", frame.fishLabel, "RIGHT", -10, -2)
    UIDropDownMenu_SetWidth(frame.fishDropdown, 180)

    frame.selectedFish = nil

    local function GoalFishDropdown_Initialize(self, level)
        local allItems = CFC.Database:GetFishList()
        table.sort(allItems, function(a, b) return a.name < b.name end)
        local found = false

        for _, item in ipairs(allItems) do
            local itemType = item.itemType or (CFC.db.profile.fishData[item.name] and CFC.db.profile.fishData[item.name].itemType)
            local itemSubType = item.itemSubType or (CFC.db.profile.fishData[item.name] and CFC.db.profile.fishData[item.name].itemSubType)
            if UI:IsFishItem(item.name, itemType, itemSubType) then
                local info = UIDropDownMenu_CreateInfo()
                info.text = item.name
                info.value = item.name
                info.notCheckable = true
                info.func = function()
                    frame.selectedFish = item.name
                    UIDropDownMenu_SetText(frame.fishDropdown, item.name)
                end
                UIDropDownMenu_AddButton(info, level)
                found = true
            end
        end

        if not found then
            local info = UIDropDownMenu_CreateInfo()
            info.text = "No fish caught yet"
            info.disabled = true
            info.notCheckable = true
            UIDropDownMenu_AddButton(info, level)
        end
    end

    UIDropDownMenu_Initialize(frame.fishDropdown, GoalFishDropdown_Initialize)
    UIDropDownMenu_SetText(frame.fishDropdown, "Choose fish...")

    -- Target count input
    frame.targetLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.targetLabel:SetPoint("LEFT", frame.fishDropdown, "RIGHT", 5, 2)
    frame.targetLabel:SetText("Target:")

    frame.targetInput = CreateFrame("EditBox", "CFCGoalTargetInput", frame, "InputBoxTemplate")
    frame.targetInput:SetSize(50, 25)
    frame.targetInput:SetPoint("LEFT", frame.targetLabel, "RIGHT", 5, 0)
    frame.targetInput:SetAutoFocus(false)
    frame.targetInput:SetMaxLetters(4)
    frame.targetInput:SetNumeric(true)

    -- Add Goal button
    frame.addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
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
        UIDropDownMenu_SetText(frame.fishDropdown, "Choose fish...")

        UI:UpdateGoals()
        if CFC.HUD and CFC.HUD.Update then CFC.HUD:Update() end
    end)

    -- Active goals header
    frame.goalsHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.goalsHeader:SetPoint("TOPLEFT", frame.fishLabel, "BOTTOMLEFT", 0, -20)
    frame.goalsHeader:SetText("Active Goals:")

    -- Scroll frame for goals list
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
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
            entry.barBg:SetColorTexture(0.2, 0.2, 0.2, 0.8)

            -- Progress bar fill
            entry.barFill = entry:CreateTexture(nil, "BORDER")
            entry.barFill:SetPoint("LEFT", entry.barBg, "LEFT", 0, 0)
            entry.barFill:SetHeight(16)
            entry.barFill:SetColorTexture(0.2, 0.8, 0.2, 0.8)

            -- Progress text
            entry.progress = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            entry.progress:SetPoint("CENTER", entry.barBg, "CENTER", 0, 0)

            -- Remove button
            entry.removeBtn = CreateFrame("Button", nil, entry, "UIPanelButtonTemplate")
            entry.removeBtn:SetSize(65, 22)
            entry.removeBtn:SetPoint("LEFT", entry.barBg, "RIGHT", 10, 0)
            entry.removeBtn:SetText("Remove")

            frame.goalEntries[i] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, yOffset)

        -- Icon
        local iconTexture = self:GetFishIcon(goal.fishName)
        entry.icon:SetTexture(iconTexture)

        -- Name
        local coloredName = CFC:GetColoredItemName(goal.fishName)
        entry.name:SetText(coloredName or goal.fishName)

        -- Progress
        local current = math.min(goal.sessionCatches or 0, goal.targetCount)
        local pct = current / goal.targetCount
        entry.barFill:SetWidth(math.max(1, pct * 200))

        if current >= goal.targetCount then
            entry.barFill:SetColorTexture(0.2, 0.8, 0.2, 0.8)
            entry.progress:SetText("|cff00ff00" .. current .. " / " .. goal.targetCount .. " (Complete!)|r")
        else
            entry.barFill:SetColorTexture(0.2, 0.8, 0.2, 0.8)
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

    frame.fishDropdown = CreateFrame("Frame", "CFCReleaseFishDropdown", frame, "UIDropDownMenuTemplate")
    frame.fishDropdown:SetPoint("LEFT", frame.fishLabel, "RIGHT", -10, -2)
    UIDropDownMenu_SetWidth(frame.fishDropdown, 200)

    frame.selectedFish = nil

    local function ReleaseFishDropdown_Initialize(self, level)
        local allItems = CFC.Database:GetFishList()
        table.sort(allItems, function(a, b) return a.name < b.name end)
        local found = false

        for _, item in ipairs(allItems) do
            local itemType = item.itemType or (CFC.db.profile.fishData[item.name] and CFC.db.profile.fishData[item.name].itemType)
            local itemSubType = item.itemSubType or (CFC.db.profile.fishData[item.name] and CFC.db.profile.fishData[item.name].itemSubType)
            if UI:IsFishItem(item.name, itemType, itemSubType) then
                local info = UIDropDownMenu_CreateInfo()
                info.text = item.name
                info.value = item.name
                info.notCheckable = true
                info.func = function()
                    frame.selectedFish = item.name
                    UIDropDownMenu_SetText(frame.fishDropdown, item.name)
                end
                UIDropDownMenu_AddButton(info, level)
                found = true
            end
        end

        if not found then
            local info = UIDropDownMenu_CreateInfo()
            info.text = "No fish caught yet"
            info.disabled = true
            info.notCheckable = true
            UIDropDownMenu_AddButton(info, level)
        end
    end

    UIDropDownMenu_Initialize(frame.fishDropdown, ReleaseFishDropdown_Initialize)
    UIDropDownMenu_SetText(frame.fishDropdown, "Choose fish...")

    -- Add to Release List button
    frame.addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.addButton:SetSize(120, 25)
    frame.addButton:SetPoint("LEFT", frame.fishDropdown, "RIGHT", 5, 2)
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
        UIDropDownMenu_SetText(frame.fishDropdown, "Choose fish...")
        UI:UpdateReleaseList()
    end)

    -- Release list header
    frame.listHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.listHeader:SetPoint("TOPLEFT", frame.fishLabel, "BOTTOMLEFT", 0, -20)
    frame.listHeader:SetText("Release List:")

    -- Scroll frame
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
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
            entry.icon:SetSize(24, 24)
            entry.icon:SetPoint("LEFT", entry, "LEFT", 5, 0)

            -- Fish name
            entry.name = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            entry.name:SetPoint("LEFT", entry.icon, "RIGHT", 8, 0)
            entry.name:SetJustifyH("LEFT")
            entry.name:SetWidth(300)

            -- Remove button
            entry.removeBtn = CreateFrame("Button", nil, entry, "UIPanelButtonTemplate")
            entry.removeBtn:SetSize(65, 22)
            entry.removeBtn:SetPoint("RIGHT", entry, "RIGHT", -5, 0)
            entry.removeBtn:SetText("Remove")

            frame.releaseEntries[i] = entry
        end

        entry:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 0, yOffset)

        -- Icon
        local iconTexture = UI:GetFishIcon(fishName)
        entry.icon:SetTexture(iconTexture)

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
    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -25, 5)

    frame.scrollChild = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.scrollChild:SetSize(530, 1420)  -- Increased for section headers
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
        line:SetColorTexture(0.5, 0.5, 0.5, 0.5)

        return header
    end

    -- Settings title
    frame.title = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", frame.scrollChild, "TOPLEFT", 5, -5)
    frame.title:SetText("Settings")

    -- About Button (top right)
    frame.aboutButton = CreateFrame("Button", "CFCAboutButton", frame.scrollChild, "UIPanelButtonTemplate")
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
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Minimap button hidden.")
            end
        end
    end)

    -- Minimap description
    frame.minimapDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.minimapDesc:SetPoint("TOPLEFT", frame.minimapCheck, "BOTTOMLEFT", 25, -5)
    frame.minimapDesc:SetJustifyH("LEFT")
    frame.minimapDesc:SetWidth(500)
    frame.minimapDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.minimapDesc:SetText("Display the fishing companion icon on the minimap for quick access.")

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

    frame.lureIntervalDropdown = CreateFrame("Frame", "CFCLureIntervalDropdown", frame.scrollChild, "UIDropDownMenuTemplate")
    frame.lureIntervalDropdown:SetPoint("LEFT", frame.lureIntervalLabel, "RIGHT", -10, -2)
    UIDropDownMenu_SetWidth(frame.lureIntervalDropdown, 100)

    local function LureIntervalDropdown_Initialize(self, level)
        local info = UIDropDownMenu_CreateInfo()
        local intervals = {30, 60, 90}
        local labels = {"30 seconds", "60 seconds", "90 seconds"}

        for i, interval in ipairs(intervals) do
            info.text = labels[i]
            info.value = interval
            info.func = function()
                CFC.db.profile.settings.lureWarningInterval = interval
                UIDropDownMenu_SetSelectedValue(frame.lureIntervalDropdown, interval)
                UIDropDownMenu_SetText(frame.lureIntervalDropdown, labels[i])
                CFC:Print("|cff00ff00Classic Fishing Companion:|r Lure warning interval set to |cffffff00" .. interval .. " seconds|r")
            end
            info.checked = (CFC.db.profile.settings.lureWarningInterval == interval)
            UIDropDownMenu_AddButton(info, level)
        end
    end

    UIDropDownMenu_Initialize(frame.lureIntervalDropdown, LureIntervalDropdown_Initialize)

    -- Announce Skill Ups Checkbox
    frame.announceSkillUpsCheck = CreateFrame("CheckButton", "CFCAnnounceSkillUpsCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.announceSkillUpsCheck:SetPoint("TOPLEFT", frame.lureIntervalLabel, "BOTTOMLEFT", -25, -20)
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
    frame.maxSkillCheck.text:SetText("Announce Max Skill (375)")

    frame.maxSkillCheck:SetScript("OnClick", function(self)
        local enabled = self:GetChecked()
        CFC.db.profile.settings.maxSkillAnnounceEnabled = enabled

        -- Enable/disable the dropdown
        if frame.maxSkillDropdown then
            UIDropDownMenu_EnableDropDown(frame.maxSkillDropdown)
            if not enabled then
                UIDropDownMenu_DisableDropDown(frame.maxSkillDropdown)
            end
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

    frame.maxSkillDropdown = CreateFrame("Frame", "CFCMaxSkillDropdown", frame.scrollChild, "UIDropDownMenuTemplate")
    frame.maxSkillDropdown:SetPoint("LEFT", frame.maxSkillLabel, "RIGHT", -10, -2)

    local maxSkillChannels = {
        { text = "Say", value = "SAY" },
        { text = "Party", value = "PARTY" },
        { text = "Guild", value = "GUILD" },
        { text = "Emote", value = "EMOTE" },
    }

    UIDropDownMenu_SetWidth(frame.maxSkillDropdown, 150)
    UIDropDownMenu_Initialize(frame.maxSkillDropdown, function(self, level)
        for _, channel in ipairs(maxSkillChannels) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = channel.text
            info.value = channel.value
            info.func = function(self)
                CFC.db.profile.settings.maxSkillAnnounce = self.value
                UIDropDownMenu_SetSelectedValue(frame.maxSkillDropdown, self.value)
                UIDropDownMenu_SetText(frame.maxSkillDropdown, self:GetText())
            end
            info.checked = (CFC.db.profile.settings.maxSkillAnnounce == channel.value)
            UIDropDownMenu_AddButton(info, level)
        end
    end)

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
            UIDropDownMenu_EnableDropDown(frame.milestonesDropdown)
            if not enabled then
                UIDropDownMenu_DisableDropDown(frame.milestonesDropdown)
            end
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

    frame.milestonesDropdown = CreateFrame("Frame", "CFCMilestonesDropdown", frame.scrollChild, "UIDropDownMenuTemplate")
    frame.milestonesDropdown:SetPoint("LEFT", frame.milestonesLabel, "RIGHT", -10, -2)

    local milestonesChannels = {
        { text = "Say", value = "SAY" },
        { text = "Party", value = "PARTY" },
        { text = "Guild", value = "GUILD" },
        { text = "Emote", value = "EMOTE" },
    }

    UIDropDownMenu_SetWidth(frame.milestonesDropdown, 150)
    UIDropDownMenu_Initialize(frame.milestonesDropdown, function(self, level)
        for _, channel in ipairs(milestonesChannels) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = channel.text
            info.value = channel.value
            info.func = function(self)
                CFC.db.profile.settings.milestonesAnnounce = self.value
                UIDropDownMenu_SetSelectedValue(frame.milestonesDropdown, self.value)
                UIDropDownMenu_SetText(frame.milestonesDropdown, self:GetText())
            end
            info.checked = (CFC.db.profile.settings.milestonesAnnounce == channel.value)
            UIDropDownMenu_AddButton(info, level)
        end
    end)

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
    frame.textOnlyHUDDesc:SetText("Show only floating text with no background or border. Hover to reveal the HUD outline and buttons. Captain Rumsey's Lager icon will not display in this mode.")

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
    trackBg:SetColorTexture(0.15, 0.15, 0.15, 0.8)

    -- Add filled portion of the track
    frame.hudScaleSlider.fill = frame.hudScaleSlider:CreateTexture(nil, "ARTWORK")
    frame.hudScaleSlider.fill:SetHeight(8)
    frame.hudScaleSlider.fill:SetPoint("LEFT", frame.hudScaleSlider, "LEFT", 0, 0)
    -- End the fill at the thumb; the thumb doesn't travel the slider's full width
    frame.hudScaleSlider.fill:SetPoint("RIGHT", frame.hudScaleSlider:GetThumbTexture(), "CENTER", 0, 0)
    frame.hudScaleSlider.fill:SetColorTexture(0.3, 0.6, 0.9, 0.8)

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
    frame.easyCastCheck.text:SetText("Easy Cast (Double Right-Click)")

    frame.easyCastCheck:SetScript("OnClick", function(self)
        CFC.db.profile.settings.easyCast = self:GetChecked()
        if CFC.db.profile.settings.easyCast then
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Easy Cast |cff00ff00enabled|r - Double right-click to cast fishing!")
        else
            CFC:Print("|cff00ff00Classic Fishing Companion:|r Easy Cast |cffff0000disabled|r")
        end
    end)

    -- Easy Cast description
    frame.easyCastDesc = frame.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.easyCastDesc:SetPoint("TOPLEFT", frame.easyCastCheck, "BOTTOMLEFT", 25, -5)
    frame.easyCastDesc:SetJustifyH("LEFT")
    frame.easyCastDesc:SetWidth(500)
    frame.easyCastDesc:SetTextColor(0.7, 0.7, 0.7)
    frame.easyCastDesc:SetText("Double right-click anywhere to cast your fishing line. If no lure is active and a lure is selected, it will apply the lure first. Only active when HUD is visible. Single right-click on the bobber still loots normally.")

    -- Auto-Swap Combat Weapons Checkbox
    frame.autoSwapCombatCheck = CreateFrame("CheckButton", "CFCAutoSwapCombatCheck", frame.scrollChild, "UICheckButtonTemplate")
    frame.autoSwapCombatCheck:SetPoint("TOPLEFT", frame.easyCastDesc, "BOTTOMLEFT", -25, -10)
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
    splashTrackBg:SetColorTexture(0.15, 0.15, 0.15, 0.8)

    -- Add filled portion of the track
    frame.splashVolumeSlider.fill = frame.splashVolumeSlider:CreateTexture(nil, "ARTWORK")
    frame.splashVolumeSlider.fill:SetHeight(8)
    frame.splashVolumeSlider.fill:SetPoint("LEFT", frame.splashVolumeSlider, "LEFT", 0, 0)
    -- End the fill at the thumb; the thumb doesn't travel the slider's full width
    frame.splashVolumeSlider.fill:SetPoint("RIGHT", frame.splashVolumeSlider:GetThumbTexture(), "CENTER", 0, 0)
    frame.splashVolumeSlider.fill:SetColorTexture(0.3, 0.6, 0.9, 0.8)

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
    frame.announceSkillUpsCheck:SetChecked(CFC.db.profile.settings.announceSkillUps)

    -- Update lure warning interval dropdown
    local intervalLabels = {
        [30] = "30 seconds",
        [60] = "60 seconds",
        [90] = "90 seconds",
    }
    local currentInterval = CFC.db.profile.settings.lureWarningInterval or 30
    UIDropDownMenu_SetSelectedValue(frame.lureIntervalDropdown, currentInterval)
    UIDropDownMenu_SetText(frame.lureIntervalDropdown, intervalLabels[currentInterval] or "30 seconds")

    -- Update max skill checkbox and dropdown
    local maxSkillEnabled = CFC.db.profile.settings.maxSkillAnnounceEnabled
    if maxSkillEnabled == nil then
        maxSkillEnabled = (CFC.db.profile.settings.maxSkillAnnounce ~= nil and CFC.db.profile.settings.maxSkillAnnounce ~= "OFF")
        CFC.db.profile.settings.maxSkillAnnounceEnabled = maxSkillEnabled
    end
    frame.maxSkillCheck:SetChecked(maxSkillEnabled)

    local channelNames = {
        SAY = "Say",
        PARTY = "Party",
        GUILD = "Guild",
        EMOTE = "Emote",
    }
    local currentChannel = CFC.db.profile.settings.maxSkillAnnounce
    if currentChannel == "OFF" or currentChannel == nil then
        currentChannel = "GUILD"
        CFC.db.profile.settings.maxSkillAnnounce = currentChannel
    end
    UIDropDownMenu_SetSelectedValue(frame.maxSkillDropdown, currentChannel)
    UIDropDownMenu_SetText(frame.maxSkillDropdown, channelNames[currentChannel] or "Guild")

    -- Disable dropdown if checkbox is unchecked
    if not maxSkillEnabled then
        UIDropDownMenu_DisableDropDown(frame.maxSkillDropdown)
    end

    -- Update milestones checkbox and dropdown
    local milestonesEnabled = CFC.db.profile.settings.milestonesAnnounceEnabled or false
    frame.milestonesCheck:SetChecked(milestonesEnabled)

    local milestonesChannel = CFC.db.profile.settings.milestonesAnnounce or "GUILD"
    UIDropDownMenu_SetSelectedValue(frame.milestonesDropdown, milestonesChannel)
    UIDropDownMenu_SetText(frame.milestonesDropdown, channelNames[milestonesChannel] or "Guild")

    -- Disable dropdown if checkbox is unchecked
    if not milestonesEnabled then
        UIDropDownMenu_DisableDropDown(frame.milestonesDropdown)
    end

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
        local totalCatches = 0
        if ClassicFishingCompanionDB and ClassicFishingCompanionDB.profile and ClassicFishingCompanionDB.profile.statistics then
            totalCatches = ClassicFishingCompanionDB.profile.statistics.totalCatches or 0
        end
        StaticPopup_Show("CFC_PERCHAR_ENABLE_FRESH", totalCatches)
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

-- About dialog
StaticPopupDialogs["CFC_ABOUT_DIALOG"] = {
    text = "|cff00ff00Classic Fishing Companion|r\n\nVersion: |cffffcc00" .. (CFC.VERSION or "1.0.8") .. "|r\n\nDeveloped by: |cff00ccffRelyk|r\n\n|cffffffffThank you for using Classic Fishing Companion!|r\n\nThis addon helps you track your fishing progress, manage gear, and optimize your fishing experience in Classic WoW.\n\n|cffffcc00If you enjoy this addon and want to support development:|r\n\n|cff00ff00Buy me a coffee at:|r\n|cff88ccffhttps://buymeacoffee.com/relyk22|r",
    button1 = "Close",
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Version-specific What's New content
local whatsNewContent = {
    ["1.2.15"] = {
        fixes = {
            "Fish/Hour no longer jumps way up after a loading screen (dungeons, boats, zeppelins, the tram). Loading screens used to restart the session clock but keep your catches",
            "Loading screens no longer cut time out of your Total Fishing Time",
        },
        changes = {
            "Fish/Hour shows its number once you've caught 5 fish or fished for 10 minutes, whichever comes first. On a good pool you see it sooner",
        },
        tip = "Your session still starts over at login and /reload, which is what resets Session to 0.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.14"] = {
        fixes = {
            "The HUD now sizes itself to fit what's on it, so there's no empty space on the right",
            "Less empty space at the bottom of the HUD and above the Apply Lure and Swap buttons",
            "With only the Swap button turned on, it no longer hangs off the side of the HUD",
            "Fish/Hour shows -- for the first 5 minutes of a session instead of a wild number from your first catch",
            "Rumsey Rum Dark, Rumsey Rum Light and Rumsey Rum Black Label now show under Miscellaneous instead of in your fish list",
        },
        tip = "Rum you already caught moves to Miscellaneous on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.13"] = {
        fixes = {
            "Rumsey Rum Dark, Rumsey Rum Light and Rumsey Rum Black Label now show under Miscellaneous instead of in your fish list",
        },
        tip = "Rum you already caught moves to Miscellaneous on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.12"] = {
        fixes = {
            "Rumsey Rum Dark, Rumsey Rum Light and Rumsey Rum Black Label now show under Miscellaneous instead of in your fish list",
        },
        tip = "Rum you already caught moves to Miscellaneous on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.11"] = {
        fixes = {
            "Raw Rainbow Fin Albacore, Bloated Albacore and Darkshore Grouper now show as fish instead of under Miscellaneous",
            "Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer are now always counted as fish",
        },
        tip = "If a fish was stuck under Miscellaneous, it moves back to the fish list on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.10"] = {
        fixes = {
            "Raw Rainbow Fin Albacore, Bloated Albacore and Darkshore Grouper now show as fish instead of under Miscellaneous",
            "Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer are now always counted as fish",
        },
        tip = "If a fish was stuck under Miscellaneous, it moves back to the fish list on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.9"] = {
        fixes = {
            "Raw Rainbow Fin Albacore, Bloated Albacore and Darkshore Grouper now show as fish instead of under Miscellaneous",
            "Raw Loch Frenzy, Raw Spinefin Halibut, Bloated Firefin and Brownell's Blue Striped Racer are now always counted as fish",
        },
        tip = "If a fish was stuck under Miscellaneous, it moves back to the fish list on its own. Your catch counts are unchanged.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.8"] = {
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
            "This update only contains changes for the WoW: Forever version. Nothing changed for Classic Era or TBC",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.4"] = {
        changes = {
            "This update only contains changes for the WoW: Forever version. Nothing changed for Classic Era or TBC",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.3"] = {
        changes = {
            "The addon's name in the AddOns list is now in color",
        },
        fixes = {
            "Double right-clicking a mob no longer applies your lure or casts Fishing instead of attacking",
        },
        tip = "Playing World of Warcraft: Forever? Classic Fishing Companion works there too, from this same download. Most of this update is for the Forever version.\n\nTIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.2"] = {
        changes = {
            "This update only contains changes for the WoW: Forever version. Nothing changed for Classic Era or TBC",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.1"] = {
        changes = {
            "The HUD swap button now shows gauntlets instead of a sword when swapping back to your normal gear, since your normal set might be healing or caster gear",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
    },
    ["1.2.0"] = {
        features = {
            "The HUD Setup button now opens the Gear Sets tab",
            "Your normal gear is remembered automatically when you save a fishing set while already wearing it",
        },
        fixes = {
            "Double right-click no longer tries to cast Fishing when you don't have a fishing pole equipped",
            "The HUD gear button now matches the gear you're wearing when you log in, even if you logged out mid-swap",
            "Saving your fishing set while wearing it now updates the HUD right away, instead of offering to swap to fishing gear you already have on",
        },
        tip = "TIP: Tight lines and happy fishing!\n- Relyk"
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
            "Sharpened Fish Hook now shows by name on the HUD (follows your selected lure) instead of always displaying as Aquadynamic Fish Attractor",
            "HUD no longer spills past its border - it grows taller when a long lure name wraps to a second line, keeping the lure timer inside the frame",
            "HUD grows wider when the Captain Rumsey's Lager +10 bonus is shown, so the skill line no longer runs off the right edge",
        },
        tip = "TIP: Select Sharpened Fish Hook in the Lure tab so the HUD names it correctly.\nTight lines! - Relyk"
    },
    ["1.1.11"] = {
        fixes = {
            "Updated for TBC Classic 2.5.6",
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

StaticPopupDialogs["CFC_CLEAR_GEAR_SETS"] = {
    text = "Are you sure you want to clear ALL gear sets?\n\nThis will delete:\n• Current gear set (auto-saved)\n• Fishing gear set\n\nYou will need to reconfigure your gear sets after this.\n\nThis action CANNOT be undone!",
    button1 = "Yes, Clear Gear Sets",
    button2 = "Cancel",
    OnAccept = function()
        if CFC.db and CFC.db.profile and CFC.db.profile.gearSets then
            -- Clear both gear sets
            CFC.db.profile.gearSets.current = {}
            CFC.db.profile.gearSets.fishing = {}
            CFC.db.profile.gearSets.currentMode = "current"

            CFC:Print("|cff00ff00Classic Fishing Companion:|r All gear sets have been cleared.")

            -- Update UI if it's open
            if CFC.UI and CFC.UI.UpdateGearSetsTab then
                CFC.UI:UpdateGearSetsTab()
            end

            -- Update HUD
            if CFC.HUD and CFC.HUD.Update then
                CFC.HUD:Update()
            end
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Create custom export/import dialog
local exportImportFrame = nil

function UI:CreateExportImportDialog()
    if exportImportFrame then
        return exportImportFrame
    end

    -- Create frame
    local frame = CreateFrame("Frame", "CFCExportImportFrame", UIParent, "BasicFrameTemplateWithInset")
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
    frame.title:SetPoint("TOP", frame, "TOP", 0, -5)
    frame.title:SetText("Export/Import Data")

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
    frame.bg:SetColorTexture(0.1, 0.1, 0.1, 0.9)

    -- Scroll frame for the edit box
    frame.scrollFrame = CreateFrame("ScrollFrame", "CFCExportScrollFrame", frame.bgContainer, "UIPanelScrollFrameTemplate")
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
    frame.copyButton:SetSize(120, 25)
    frame.copyButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 15, 15)
    frame.copyButton:SetText("Select All")
    frame.copyButton:SetScript("OnClick", function()
        frame.editBox:HighlightText()
        frame.editBox:SetFocus()
    end)

    -- Import button
    frame.importButton = CreateFrame("Button", "CFCImportButton", frame, "UIPanelButtonTemplate")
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
    dialog.title:SetPoint("TOP", dialog, "TOP", 0, -5)
    dialog.title:SetText("Purge Item")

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
