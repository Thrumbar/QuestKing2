local addonName, QuestKing = ...

local Compat = QuestKing.Compatibility and QuestKing.Compatibility.Common or {}

local opt = QuestKing.options
local opt_colors = opt.colors

local WatchButton = QuestKing.WatchButton
local getQuestTaggedTitle = QuestKing.GetQuestTaggedTitle
local getObjectiveColor = QuestKing.GetObjectiveColor

local format = string.format
local match = string.match
local raw_tonumber = tonumber
local type = type
local pairs = pairs
local UNKNOWN = UNKNOWN or "Unknown"
local C_Scenario = C_Scenario
local C_QuestLog = C_QuestLog
local C_QuestInfoSystem = C_QuestInfoSystem
local C_SuperTrack = C_SuperTrack

local addHeader
local setButtonToBonusTask
local setButtonToDummyTask
local getSupersedingStep

local dummyTaskID
local dummyTaskTaggedTitle
local dummyTaskUseNonBonusHeader
local dummyTaskQuestIndex

local supersededObjectives

local mouseHandlerBonusTask = {}


local IsSecretValue = QuestKing.IsSecretValue or function()
    return false
end

local IsSafeNumber = QuestKing.IsSafeNumber or function(value)
    return type(value) == "number" and not IsSecretValue(value)
end

local SafeNumber = QuestKing.SafeNumber or function(value, default)
    if IsSafeNumber(value) then
        return value
    end

    if value == nil or IsSecretValue(value) then
        return default
    end

    local coerced = raw_tonumber(value)
    if type(coerced) == "number" and not IsSecretValue(coerced) then
        return coerced
    end

    return default
end

local SafeString = QuestKing.SafeString or function(value, default)
    if type(value) == "string" and not IsSecretValue(value) and value ~= "" then
        return value
    end
    return default
end

local function tonumber(value)
    return SafeNumber(value, nil)
end

-- -----------------------------------------------------------------------------
-- Compatibility helpers
-- -----------------------------------------------------------------------------

local function PlaySoundCompat(soundKitID, legacyID)
    if not PlaySound then
        return
    end

    if SOUNDKIT and soundKitID then
        PlaySound(soundKitID)
        return
    end

    if legacyID then
        PlaySound(legacyID)
    end
end

local function deleteArrayValue(tbl, value)
    if type(tbl) ~= "table" then
        return false
    end

    for index = #tbl, 1, -1 do
        if tbl[index] == value then
            table.remove(tbl, index)
            return true
        end
    end

    return false
end

local function getScenarioStepInfoSafe(stepID)
    if type(QuestKing.GetScenarioStepInfo) == "function" then
        return QuestKing.GetScenarioStepInfo(stepID, false)
    end

    if not (C_Scenario and C_Scenario.GetStepInfo and stepID) then
        return nil, nil, 0, false, false, false, nil, nil, nil, nil, nil, nil
    end

    local ok,
        title,
        description,
        numCriteria,
        stepFailed,
        isBonusStep,
        isForCurrentStepOnly,
        shouldShowBonusObjective,
        _,
        spells,
        weightedProgress,
        rewardQuestID,
        widgetSetID = pcall(C_Scenario.GetStepInfo, stepID)

    if not ok then
        return nil, nil, 0, false, false, false, nil, nil, nil, nil, nil, nil
    end

    return title,
        description,
        SafeNumber(numCriteria, 0) or 0,
        stepFailed and true or false,
        isBonusStep and true or false,
        isForCurrentStepOnly and true or false,
        shouldShowBonusObjective,
        spells,
        SafeNumber(weightedProgress, nil),
        SafeNumber(rewardQuestID, nil),
        SafeNumber(widgetSetID, nil),
        SafeNumber(stepID, nil)
end

local function getScenarioCriteriaInfoSafe(stepID, criteriaIndex)
    if type(QuestKing.GetScenarioCriteriaInfo) == "function" then
        return QuestKing.GetScenarioCriteriaInfo(stepID, criteriaIndex, false)
    end

    if not (C_Scenario and C_Scenario.GetCriteriaInfoByStep and stepID) then
        return nil, nil, false, 0, 0, nil, nil, nil, nil, 0, 0, false, false, false
    end

    local ok,
        criteriaString,
        criteriaType,
        criteriaCompleted,
        quantity,
        totalQuantity,
        flags,
        assetID,
        quantityString,
        criteriaID,
        duration,
        elapsed,
        criteriaFailed,
        isWeightedProgress =
        pcall(C_Scenario.GetCriteriaInfoByStep, stepID, criteriaIndex)

    if not ok then
        return nil, nil, false, 0, 0, nil, nil, nil, nil, 0, 0, false, false, false
    end

    return criteriaString,
        criteriaType,
        criteriaCompleted,
        quantity,
        totalQuantity,
        flags,
        assetID,
        quantityString,
        criteriaID,
        duration,
        elapsed,
        criteriaFailed,
        isWeightedProgress,
        false
end

local function getScenarioBonusStepsSafe()
    if not (C_Scenario and C_Scenario.GetBonusSteps) then
        return {}, false
    end

    local ok, bonusSteps = pcall(C_Scenario.GetBonusSteps)
    if ok and type(bonusSteps) == "table" then
        return bonusSteps, true
    end

    return {}, false
end

local function getScenarioSupersededObjectivesSafe()
    if not (C_Scenario and C_Scenario.GetSupersededObjectives) then
        return nil
    end

    local ok, objectives = pcall(C_Scenario.GetSupersededObjectives)
    if ok and type(objectives) == "table" then
        return objectives
    end

    return nil
end

local function getLegacyScenarioBonusStateSafe()
    if not (C_Scenario and C_Scenario.GetInfo) then
        return false, false
    end

    local ok,
        scenarioName,
        currentStage,
        numStages,
        flags,
        hasBonusStep,
        isBonusStepComplete = pcall(C_Scenario.GetInfo)

    if not ok then
        return false, false
    end

    return hasBonusStep and true or false,
        isBonusStepComplete and true or false
end

local function isInScenarioSafe()
    if not C_Scenario then
        return false
    end

    if C_Scenario.IsInScenario then
        local ok, inScenario = pcall(C_Scenario.IsInScenario)
        if ok then
            return inScenario and true or false
        end
    end

    if C_Scenario.GetInfo then
        local ok, _, currentStage, numStages, _, hasBonusStep = pcall(C_Scenario.GetInfo)
        if ok then
            currentStage = SafeNumber(currentStage, 0) or 0
            numStages = SafeNumber(numStages, 0) or 0
            return currentStage > 0 or numStages > 0 or (hasBonusStep and true or false)
        end
    end

    return false
end

local function getTasksTableSafe()
    if GetTasksTable then
        return GetTasksTable() or {}
    end
    return {}
end

local function getTrackerTaskIDs()
    local taskIDs = {}
    local seenQuestIDs = {}
    local tasksTable = getTasksTableSafe()

    for i = 1, #tasksTable do
        local questID = tasksTable[i]
        if type(questID) == "number" and questID > 0 and not seenQuestIDs[questID] then
            seenQuestIDs[questID] = true
            taskIDs[#taskIDs + 1] = questID
        end
    end

    local fallbackIDs = QuestKing.trackerWorldQuestFallbackIDs
    if type(fallbackIDs) == "table" then
        for i = 1, #fallbackIDs do
            local questID = fallbackIDs[i]
            if type(questID) == "number" and questID > 0 and not seenQuestIDs[questID] then
                seenQuestIDs[questID] = true
                taskIDs[#taskIDs + 1] = questID
            end
        end
    end

    return taskIDs
end

local function getTaskInfoSafe(questID)
    if GetTaskInfo then
        local isInArea, isOnMap, numObjectives, taskName, displayAsObjective = GetTaskInfo(questID)
        return isInArea and true or false,
            isOnMap and true or false,
            SafeNumber(numObjectives, 0) or 0,
            SafeString(taskName, nil),
            displayAsObjective and true or false
    end
    return false, false, 0, nil, false
end

local function getQuestLogIndexByIDSafe(questID)
    if not questID then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
        local index = C_QuestLog.GetLogIndexForQuestID(questID)
        if index and index > 0 then
            return index
        end
    end

    if GetQuestLogIndexByID then
        local index = GetQuestLogIndexByID(questID)
        if index and index > 0 then
            return index
        end
    end

    return nil
end

local function getQuestTitleAndLevelSafe(questID)
    local questIndex = getQuestLogIndexByIDSafe(questID)
    if questIndex then
        local taggedTitle, level = getQuestTaggedTitle(questIndex, true)
        return SafeString(taggedTitle, UNKNOWN), SafeNumber(level, 0) or 0, questIndex
    end

    local fallbackTitle
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        fallbackTitle = SafeString(C_QuestLog.GetTitleForQuestID(questID), nil)
    end

    if not fallbackTitle or fallbackTitle == "" then
        fallbackTitle = UNKNOWN
    end

    return SafeString(fallbackTitle, UNKNOWN), SafeNumber((UnitLevel and UnitLevel("player")) or 0, 0) or 0, nil
end

local function getSuperTrackedQuestIDSafe()
    if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
        return C_SuperTrack.GetSuperTrackedQuestID() or 0
    end
    if GetSuperTrackedQuestID then
        return GetSuperTrackedQuestID() or 0
    end
    return 0
end

local function hasQuestDataSafe(questID)
    if HaveQuestData then
        return HaveQuestData(questID) and true or false
    end
    return true
end

local function getRewardXPCompat(questID)
    if C_QuestLog and C_QuestLog.GetQuestRewardXP then
        return SafeNumber(C_QuestLog.GetQuestRewardXP(questID), 0) or 0
    end
    if GetQuestLogRewardXP then
        return SafeNumber(GetQuestLogRewardXP(questID), 0) or 0
    end
    return 0
end

local function getRewardMoneyCompat(questID)
    if C_QuestLog and C_QuestLog.GetQuestLogRewardMoney then
        return SafeNumber(C_QuestLog.GetQuestLogRewardMoney(questID), 0) or 0
    end
    if GetQuestLogRewardMoney then
        return SafeNumber(GetQuestLogRewardMoney(questID), 0) or 0
    end
    return 0
end

local function GetRewardCurrencyTable(questID)
    if type(questID) ~= "number" or questID <= 0 then
        return nil
    end

    if C_QuestLog and type(C_QuestLog.GetQuestRewardCurrencies) == "function" then
        local ok, data = pcall(C_QuestLog.GetQuestRewardCurrencies, questID)
        if ok and type(data) == "table" then
            return data
        end
    end

    if C_QuestInfoSystem and type(C_QuestInfoSystem.GetQuestRewardCurrencies) == "function" then
        local ok, data = pcall(C_QuestInfoSystem.GetQuestRewardCurrencies, questID)
        if ok and type(data) == "table" then
            return data
        end
    end

    return nil
end

local function getNumRewardCurrenciesCompat(questID)
    local rewards = GetRewardCurrencyTable(questID)
    if rewards then
        return #rewards
    end

    if C_QuestLog and C_QuestLog.GetNumQuestLogRewardCurrencies then
        return SafeNumber(C_QuestLog.GetNumQuestLogRewardCurrencies(questID), 0) or 0
    end
    if GetNumQuestLogRewardCurrencies then
        return SafeNumber(GetNumQuestLogRewardCurrencies(questID), 0) or 0
    end
    return 0
end

local function getRewardCurrencyInfoCompat(index, questID)
    local rewards = GetRewardCurrencyTable(questID)
    local reward = rewards and rewards[index]
    if type(reward) == "table" then
        return SafeString(reward.name, nil),
            SafeNumber(reward.texture, nil),
            SafeNumber(reward.totalRewardAmount, nil)
                or SafeNumber(reward.numItems, nil)
                or SafeNumber(reward.quantity, nil)
                or SafeNumber(reward.baseRewardAmount, 0)
                or 0,
            SafeNumber(reward.quality, nil)
                or SafeNumber(reward.rarity, nil)
    end

    if C_QuestLog and C_QuestLog.GetQuestRewardCurrencyInfo then
        local ok, info = pcall(C_QuestLog.GetQuestRewardCurrencyInfo, questID, index, false)
        if ok and type(info) == "table" then
            return SafeString(info.name, nil),
                SafeNumber(info.texture, nil),
                SafeNumber(info.totalRewardAmount, nil)
                    or SafeNumber(info.numItems, nil)
                    or SafeNumber(info.quantity, nil)
                    or SafeNumber(info.baseRewardAmount, 0)
                    or 0,
                SafeNumber(info.quality, nil)
                    or SafeNumber(info.rarity, nil)
        end
    end

    if C_QuestLog and C_QuestLog.GetQuestLogRewardCurrencyInfo then
        local info = C_QuestLog.GetQuestLogRewardCurrencyInfo(index, questID)
        if info then
            return SafeString(info.name, nil), SafeNumber(info.texture, nil), SafeNumber(info.numItems, nil), SafeNumber(info.quality, nil)
        end
    end
    if GetQuestLogRewardCurrencyInfo then
        return GetQuestLogRewardCurrencyInfo(index, questID)
    end
    return nil, nil, nil, nil
end

local function getNumRewardsCompat(questID)
    if C_QuestLog and C_QuestLog.GetNumQuestLogRewards then
        return SafeNumber(C_QuestLog.GetNumQuestLogRewards(questID), 0) or 0
    end
    if GetNumQuestLogRewards then
        return SafeNumber(GetNumQuestLogRewards(questID), 0) or 0
    end
    return 0
end

local function getRewardInfoCompat(index, questID)
    if C_QuestLog and C_QuestLog.GetQuestLogRewardInfo then
        local info = C_QuestLog.GetQuestLogRewardInfo(index, questID)
        if info then
            return SafeString(info.name, nil), SafeNumber(info.texture, nil), SafeNumber(info.numItems, nil), SafeNumber(info.quality, nil), info.isUsable and true or false
        end
    end
    if GetQuestLogRewardInfo then
        return GetQuestLogRewardInfo(index, questID)
    end
    return nil, nil, nil, nil, nil
end

local function getQuestObjectiveInfoCompat(questID, objectiveIndex, displayComplete)
    if C_QuestLog and C_QuestLog.GetQuestObjectives then
        if QuestKing.Performance and QuestKing.Performance.enabled then
            QuestKing:RecordPerformanceMetric("objectiveModernReadCount", 1)
        end
        local objectives = C_QuestLog.GetQuestObjectives(questID)
        if objectives and objectives[objectiveIndex] then
            local objective = objectives[objectiveIndex]
            local text = SafeString(objective.text, UNKNOWN)
            local objectiveType = SafeString(objective.type or objective.objectiveType, nil)
            local isDone = (objective.finished or objective.completed) and true or false

            objective.numFulfilled = SafeNumber(objective.numFulfilled, nil)
            objective.numRequired = SafeNumber(objective.numRequired, nil)

            return text, objectiveType, isDone, objective
        end
    end

    if GetQuestObjectiveInfo then
        if QuestKing.Performance and QuestKing.Performance.enabled then
            QuestKing:RecordPerformanceMetric("objectiveInfoReadCount", 1)
        end
        local text, objectiveType, isDone =
            GetQuestObjectiveInfo(questID, objectiveIndex, displayComplete)
        return text, objectiveType, isDone, nil
    end

    return nil, nil, nil, nil
end

local function getQuestProgressBarPercentCompat(questID)
    if C_QuestLog and C_QuestLog.GetQuestProgressBarPercent then
        return SafeNumber(C_QuestLog.GetQuestProgressBarPercent(questID), 0) or 0
    end
    if GetQuestProgressBarPercent then
        return SafeNumber(GetQuestProgressBarPercent(questID), 0) or 0
    end
    return 0
end

local function shouldSkipTrackedTaskQuest(questID)
    if QuestKing.ShouldSkipBonusTask then
        return QuestKing:ShouldSkipBonusTask(questID)
    end
    return false
end

local function freeLineBars(line)
    if not line then
        return
    end

    if line.timerBar and line.timerBar.Free then
        line.timerBar:Free()
    end

    if line.progressBar and line.progressBar.Free then
        line.progressBar:Free()
    end
end

local function freeNextButtonLineBars(button)
    if not button or type(button.lines) ~= "table" then
        return
    end

    freeLineBars(button.lines[(button.currentLine or 0) + 1])
end

local function clamp01(value)
    value = tonumber(value) or 0
    if value < 0 then
        return 0
    end
    if value > 1 then
        return 1
    end
    return value
end

local function normalizeObjectiveNumbers(curValue, maxValue)
    curValue = tonumber(curValue)
    maxValue = tonumber(maxValue)

    if not curValue or not maxValue or maxValue <= 0 then
        return nil, nil
    end

    if curValue < 0 then
        curValue = 0
    elseif curValue > maxValue then
        curValue = maxValue
    end

    return curValue, maxValue
end

local function objectiveTextAlreadyHasProgress(text)
    if type(text) ~= "string" or text == "" then
        return false
    end

    if match(text, "%d+%s*/%s*%d+") then
        return true
    end

    if match(text, "%(%d+%s*/%s*%d+%)") then
        return true
    end

    return false
end

local function buildObjectiveDisplayText(desc, currentValue, maxValue, objectiveInfo)
    if not desc or desc == "" then
        desc = UNKNOWN
    end

    if objectiveTextAlreadyHasProgress(desc) then
        return desc, nil
    end

    if currentValue and maxValue and maxValue > 0 then
        return format("%d/%d %s", currentValue, maxValue, desc), nil
    end

    if objectiveInfo and IsSafeNumber(objectiveInfo.numRequired) and objectiveInfo.numRequired > 0 and objectiveInfo.numFulfilled ~= nil then
        local fulfilled, required = normalizeObjectiveNumbers(objectiveInfo.numFulfilled, objectiveInfo.numRequired)
        if fulfilled and required then
            return format("%d/%d %s", fulfilled, required, desc), nil
        end
    end

    return desc, nil
end

local function getObjectiveDisplayState(desc, isDone, objectiveInfo)
    local quantCur, quantMax, quantName = QuestKing.MatchObjective(desc)
    if quantName then
        local currentValue, maxValue = normalizeObjectiveNumbers(quantCur, quantMax)
        if currentValue and maxValue then
            return quantName, currentValue, maxValue, clamp01(currentValue / maxValue), true
        end
    end

    if objectiveInfo and IsSafeNumber(objectiveInfo.numRequired) and objectiveInfo.numRequired > 0 and objectiveInfo.numFulfilled ~= nil then
        local fulfilled, required = normalizeObjectiveNumbers(objectiveInfo.numFulfilled, objectiveInfo.numRequired)
        if fulfilled and required then
            return desc, fulfilled, required, clamp01(fulfilled / required), true
        end
    end

    return desc, nil, nil, isDone and 1 or 0, false
end

local function addMoneyTooltipLine(tooltip, money)
    money = SafeNumber(money, 0) or 0

    if not tooltip or money <= 0 then
        return
    end

    if GetMoneyString then
        tooltip:AddLine(GetMoneyString(money), 1, 1, 1)
    else
        tooltip:AddLine(format("%d", money), 1, 1, 1)
    end
end

local function getQuestDifficultyColorSafe(level)
    if GetQuestDifficultyColor then
        local color = GetQuestDifficultyColor(SafeNumber(level, 0) or 0)
        if color then
            return SafeNumber(color.r, 1) or 1, SafeNumber(color.g, 0.82) or 0.82, SafeNumber(color.b, 0) or 0
        end
    end

    return 1, 0.82, 0
end

local function addTooltipObjectiveLine(tooltip, leftText, rightText, progress, isDone)
    if not tooltip or not leftText or leftText == "" then
        return
    end

    local r
    local g
    local b

    if isDone and opt_colors.ObjectiveGradientComplete then
        r = opt_colors.ObjectiveGradientComplete[1]
        g = opt_colors.ObjectiveGradientComplete[2]
        b = opt_colors.ObjectiveGradientComplete[3]
    else
        r, g, b = getObjectiveColor(progress or 0)
    end

    if rightText and rightText ~= "" and tooltip.AddDoubleLine then
        tooltip:AddDoubleLine(leftText, rightText, r, g, b, r, g, b)
    else
        tooltip:AddLine(leftText, r, g, b, true)
    end
end

local function addBonusObjectiveTooltipObjectives(tooltip, questID)
    if not tooltip or not questID then
        return 0
    end

    local _, _, numObjectives = getTaskInfoSafe(questID)
    numObjectives = SafeNumber(numObjectives, 0) or 0

    if numObjectives <= 0 then
        return 0
    end

    tooltip:AddLine(BONUS_OBJECTIVE_TOOLTIP_DESCRIPTION or TRACKER_HEADER_OBJECTIVE or "Objectives", 1, 1, 1, 1)

    local added = 0

    for i = 1, numObjectives do
        local desc, objectiveType, isDone, objectiveInfo = getQuestObjectiveInfoCompat(questID, i, false)

        if objectiveType == "progressbar" then
            local percent = SafeNumber(getQuestProgressBarPercentCompat(questID), 0) or 0
            if percent < 0 then
                percent = 0
            elseif percent > 100 then
                percent = 100
            end

            if desc == nil or desc == "" then
                desc = UNKNOWN
            end

            addTooltipObjectiveLine(
                tooltip,
                format(" - %s", desc),
                format("%d%%", percent),
                clamp01(percent / 100),
                isDone
            )
            added = added + 1
        else
            local displayText, currentValue, maxValue, progress = getObjectiveDisplayState(desc, isDone, objectiveInfo)
            local leftText, rightText = buildObjectiveDisplayText(displayText, currentValue, maxValue, objectiveInfo)

            addTooltipObjectiveLine(
                tooltip,
                format(" - %s", leftText or UNKNOWN),
                rightText,
                progress,
                isDone
            )
            added = added + 1
        end
    end

    return added
end

local function addBonusRewardTooltipLines(tooltip, questID)
    if not tooltip or not questID then
        return 0
    end

    local added = 0
    local xp = SafeNumber(getRewardXPCompat(questID), 0) or 0
    local numQuestCurrencies = SafeNumber(getNumRewardCurrenciesCompat(questID), 0) or 0
    local numQuestRewards = SafeNumber(getNumRewardsCompat(questID), 0) or 0
    local money = SafeNumber(getRewardMoneyCompat(questID), 0) or 0

    if xp > 0 or numQuestCurrencies > 0 or numQuestRewards > 0 or money > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine(REWARDS, 1, 0.831, 0.380)
    end

    if xp > 0 then
        tooltip:AddLine(format(BONUS_OBJECTIVE_EXPERIENCE_FORMAT, xp), 1, 1, 1)
        added = added + 1
    end

    for i = 1, numQuestCurrencies do
        local name, texture, numItems = getRewardCurrencyInfoCompat(i, questID)
        if name and texture and numItems then
            local text = format(BONUS_OBJECTIVE_REWARD_WITH_COUNT_FORMAT, texture, numItems, name)
            tooltip:AddLine(text, 1, 1, 1)
            added = added + 1
        end
    end

    for i = 1, numQuestRewards do
        local name, texture, numItems, quality = getRewardInfoCompat(i, questID)
        local text

        if numItems and numItems > 1 and texture and name then
            text = format(BONUS_OBJECTIVE_REWARD_WITH_COUNT_FORMAT, texture, numItems, name)
        elseif texture and name then
            text = format(BONUS_OBJECTIVE_REWARD_FORMAT, texture, name)
        end

        if text then
            local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
            if color then
                tooltip:AddLine(text, color.r, color.g, color.b)
            else
                tooltip:AddLine(text, 1, 1, 1)
            end
            added = added + 1
        end
    end

    if money > 0 then
        addMoneyTooltipLine(tooltip, money)
        added = added + 1
    end

    return added
end

local function showBonusRewardTooltip(owner, questID)
    if not owner or not questID then
        return
    end

    local tooltip = QuestKing.PrepareTooltip and QuestKing:PrepareTooltip(owner, opt.tooltipAnchor or "ANCHOR_RIGHT")
    if not tooltip then
        return
    end

    local taggedTitle, level = getQuestTitleAndLevelSafe(questID)
    local r, g, b = getQuestDifficultyColorSafe(level)
    local hasQuestData = hasQuestDataSafe(questID)

    tooltip:SetText(SafeString(taggedTitle, UNKNOWN), r, g, b)

    if getSuperTrackedQuestIDSafe() == questID then
        tooltip:AddLine("Focused for navigation", 0.55, 0.82, 1.00)
    end

    if not hasQuestData then
        tooltip:AddLine(RETRIEVING_DATA, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b)
        tooltip:Show()
        return
    end

    local addedObjectives = addBonusObjectiveTooltipObjectives(tooltip, questID)
    local addedRewards = addBonusRewardTooltipLines(tooltip, questID)

    if addedObjectives == 0 and addedRewards == 0 then
        tooltip:AddLine(
            COMPLETE or "Complete",
            opt_colors.ObjectiveGradientComplete[1],
            opt_colors.ObjectiveGradientComplete[2],
            opt_colors.ObjectiveGradientComplete[3]
        )
    end

    tooltip:Show()
end

-- -----------------------------------------------------------------------------
-- Header
-- -----------------------------------------------------------------------------

function addHeader()
    local header = WatchButton:GetKeyed("header", "Bonus Objectives")
    header.title:SetText(TRACKER_HEADER_BONUS_OBJECTIVES)
    header.title:SetTextColor(
        opt_colors.SectionHeader[1],
        opt_colors.SectionHeader[2],
        opt_colors.SectionHeader[3]
    )
    if header.SetMouseMode then
        header:SetMouseMode(false, false)
    end
    return header
end

local function applyTaskHeaderClassification(header, displayAsObjective)
    if displayAsObjective and header and header.title then
        header.title:SetText(TRACKER_HEADER_OBJECTIVE)
    end
end

-- -----------------------------------------------------------------------------
-- Tracker population
-- -----------------------------------------------------------------------------

function QuestKing:UpdateTrackerBonusObjectives()
    local tasksTable = getTrackerTaskIDs()
    local header

    if dummyTaskID then
        header = addHeader()
        applyTaskHeaderClassification(header, dummyTaskUseNonBonusHeader)

        local button = WatchButton:GetKeyed("bonus_task_dummy", dummyTaskID)
        button._previousHeader = header
        setButtonToDummyTask(button, dummyTaskID)
    end

    for i = 1, #tasksTable do
        local questID = tasksTable[i]

        if questID then
            local isInArea, _, numObjectives, _, displayAsObjective = getTaskInfoSafe(questID)
            local fallbackQuestIDs = QuestKing.trackerWorldQuestFallbackQuestIDs
            local isWatchedWorldQuestFallback = type(fallbackQuestIDs) == "table"
                and fallbackQuestIDs[questID] == true

            if (isInArea or isWatchedWorldQuestFallback) and questID ~= dummyTaskID then
                if not shouldSkipTrackedTaskQuest(questID) then
                    if not header then
                        header = addHeader()
                    end
                    applyTaskHeaderClassification(header, displayAsObjective)

                    local button = WatchButton:GetKeyed("bonus_task", questID)
                    button._previousHeader = header
                    setButtonToBonusTask(button, questID, numObjectives)
                end
            end
        end
    end

    if not C_Scenario or not isInScenarioSafe() then
        return
    end

    local tblBonusSteps, modernBonusStepsUsable = getScenarioBonusStepsSafe()

    if #tblBonusSteps == 0 then
        if modernBonusStepsUsable then
            return
        end

        local hasLegacyBonusStep, isLegacyBonusStepComplete =
            getLegacyScenarioBonusStateSafe()

        if hasLegacyBonusStep
            and C_Scenario.GetBonusStepInfo
            and C_Scenario.GetBonusCriteriaInfo then
            if not header then
                header = addHeader()
            end

            local button = WatchButton:GetKeyed("bonus_step_legacy", "legacy")
            button._previousHeader = header
            QuestKing.SetButtonToScenario(
                button,
                nil,
                false,
                true,
                isLegacyBonusStepComplete
            )
        end
        return
    end

    supersededObjectives = getScenarioSupersededObjectivesSafe()
    if supersededObjectives and opt.hideSupersedingObjectives then
        local hiddenSteps = {}

        for i = 1, #tblBonusSteps do
            local bonusStepIndex = tblBonusSteps[i]
            local supersededIndex = getSupersedingStep(bonusStepIndex)
            if supersededIndex then
                local _, _, numCriteria, stepFailed, _, _, _, _, weightedProgress =
                    getScenarioStepInfoSafe(bonusStepIndex)
                numCriteria = SafeNumber(numCriteria, 0) or 0

                local completed = true

                if stepFailed then
                    completed = false
                elseif SafeNumber(weightedProgress, nil) then
                    completed = weightedProgress >= 100
                else
                    for criteriaIndex = 1, numCriteria do
                        local criteriaString, _, criteriaCompleted =
                            getScenarioCriteriaInfoSafe(bonusStepIndex, criteriaIndex)
                        if criteriaString and not criteriaCompleted then
                            completed = false
                            break
                        end
                    end
                end

                if not completed then
                    hiddenSteps[#hiddenSteps + 1] = supersededIndex
                end
            end
        end

        for i = 1, #hiddenSteps do
            deleteArrayValue(tblBonusSteps, hiddenSteps[i])
        end
    end

    for i = 1, #tblBonusSteps do
        local bonusStepIndex = tblBonusSteps[i]
        local _, _, _, _, _, _, shouldShowBonusObjective =
            getScenarioStepInfoSafe(bonusStepIndex)

        if shouldShowBonusObjective then
            if not header then
                header = addHeader()
            end

            local button = WatchButton:GetKeyed("bonus_step", bonusStepIndex)
            button._previousHeader = header
            QuestKing.SetButtonToScenario(button, bonusStepIndex)
        end
    end
end

function getSupersedingStep(bonusStepIndex)
    if not supersededObjectives then
        return nil
    end

    for i = 1, #supersededObjectives do
        local set = supersededObjectives[i]
        if set and set[2] == bonusStepIndex then
            return set[1]
        end
    end

    return nil
end

-- -----------------------------------------------------------------------------
-- Bonus task button population
-- -----------------------------------------------------------------------------

function setButtonToBonusTask(button, questID, numObjectives)
    button.mouseHandler = mouseHandlerBonusTask
    local fallbackQuestIDs = QuestKing.trackerWorldQuestFallbackQuestIDs
    local isWatchedWorldQuestFallback = type(fallbackQuestIDs) == "table"
        and fallbackQuestIDs[questID] == true

    local taggedTitle, level, questIndex = getQuestTitleAndLevelSafe(questID)
    local color = GetQuestDifficultyColor(level or 0)

    button.questID = questID
    button.questIndex = questIndex
    button.questLogIndex = questIndex

    if getSuperTrackedQuestIDSafe() == questID then
        taggedTitle = taggedTitle .. " |TInterface\\Scenarios\\ScenarioIcon-Combat:10:10:-1:0|t"
    end

    button.title:SetTextIcon(taggedTitle)
    button.title:SetTextColor(color.r, color.g, color.b)

    numObjectives = SafeNumber(numObjectives, 0) or 0
    local visibleObjectives = 0
    local questComplete = false

    if type(Compat.IsQuestComplete) == "function" then
        questComplete = Compat.IsQuestComplete(questID, questIndex) and true or false
    elseif C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
        local ok, result = pcall(C_QuestLog.IsComplete, questID)
        questComplete = ok and (result == true or result == 1) or false
    end

    for i = 1, numObjectives do
        -- Request completed text from legacy APIs, then apply QuestKing's
        -- shared three-state display policy ourselves.
        local desc, objectiveType, isDone, objectiveInfo = getQuestObjectiveInfoCompat(questID, i, true)

        if desc == nil or desc == "" then
            desc = UNKNOWN
        end

        local showObjective = not isDone
        if isDone then
            if type(QuestKing.ShouldShowCompletedObjective) == "function" then
                showObjective = QuestKing.ShouldShowCompletedObjective(questComplete)
            else
                showObjective = opt.showCompletedObjectives == "always"
                    or (not questComplete and opt.showCompletedObjectives == true)
            end
        end

        if showObjective then
            if objectiveType == "progressbar" then
                local percent = SafeNumber(getQuestProgressBarPercentCompat(questID), 0) or 0
                if percent < 0 then
                    percent = 0
                elseif percent > 100 then
                    percent = 100
                end

                local barLabel = desc
                local r, g, b = getObjectiveColor(isDone and 1 or clamp01(percent / 100))
                local line = button:AddLine(format("  %s", barLabel), nil, r, g, b)
                freeLineBars(line)

                freeNextButtonLineBars(button)
                local progressBar = button:AddProgressBar(
                    format("bonus:%s:%s", tostring(questID), tostring(i))
                )
                progressBar:SetPercent(percent)
                visibleObjectives = visibleObjectives + 1
            else
                local displayText, currentValue, maxValue, progress = getObjectiveDisplayState(desc, isDone, objectiveInfo)
                local leftText, rightText = buildObjectiveDisplayText(displayText, currentValue, maxValue, objectiveInfo)
                local r, g, b = getObjectiveColor(progress)
                local line = button:AddLine(format("  %s", leftText), rightText, r, g, b)
                freeLineBars(line)

                if line and IsSafeNumber(currentValue) then
                    local lastQuant = SafeNumber(line._lastQuant, nil)
                    if lastQuant and currentValue > lastQuant then
                        line:Flash()
                    end
                    line._lastQuant = currentValue
                elseif line then
                    line._lastQuant = nil
                end

                visibleObjectives = visibleObjectives + 1
            end
        end
    end

    if visibleObjectives == 0
        and not isWatchedWorldQuestFallback
        and (numObjectives == 0 or questComplete) then
        local line = button:AddLine(
            format("  %s", COMPLETE or "Complete"),
            nil,
            opt_colors.ObjectiveGradientComplete[1],
            opt_colors.ObjectiveGradientComplete[2],
            opt_colors.ObjectiveGradientComplete[3]
        )
        freeLineBars(line)
    end

    if button.fresh then
        local lines = button.lines
        for i = 1, #lines do
            local line = lines[i]
            line:Glow(
                opt_colors.ObjectiveAlertGlow[1],
                opt_colors.ObjectiveAlertGlow[2],
                opt_colors.ObjectiveAlertGlow[3]
            )
        end
    end
end

-- -----------------------------------------------------------------------------
-- Dummy task handling
-- -----------------------------------------------------------------------------

function QuestKing:SetDummyTask(questID)
    local taggedTitle, _, questIndex = getQuestTitleAndLevelSafe(questID)

    local _, _, _, _, displayAsObjective = getTaskInfoSafe(questID)
    dummyTaskUseNonBonusHeader = displayAsObjective and true or false
    dummyTaskID = questID
    dummyTaskTaggedTitle = taggedTitle
    dummyTaskQuestIndex = questIndex
end

function QuestKing:ClearDummyTask(questID)
    if questID then
        if questID == dummyTaskID then
            dummyTaskID = nil
            dummyTaskTaggedTitle = nil
            dummyTaskQuestIndex = nil
            dummyTaskUseNonBonusHeader = nil
        end
    else
        dummyTaskID = nil
        dummyTaskTaggedTitle = nil
        dummyTaskQuestIndex = nil
        dummyTaskUseNonBonusHeader = nil
    end
end

function setButtonToDummyTask(button, questID)
    button.questID = questID
    button.questIndex = dummyTaskQuestIndex or getQuestLogIndexByIDSafe(questID)
    button.questLogIndex = button.questIndex
    button.title:SetFormattedTextIcon("|TInterface\\RAIDFRAME\\ReadyCheck-Ready:0:0:1:1|t %s", dummyTaskTaggedTitle or UNKNOWN)
    button.title:SetTextColor(
        opt_colors.ObjectiveComplete[1],
        opt_colors.ObjectiveComplete[2],
        opt_colors.ObjectiveComplete[3]
    )

end

function QuestKing:OnTaskTurnedIn(questID, xp, money)
    local button = WatchButton:GetKeyedRaw("bonus_task", questID)
    QuestKing:AddReward(button, questID, SafeNumber(xp, 0) or 0, SafeNumber(money, 0) or 0)
    QuestKing:SetDummyTask(questID)
end

-- -----------------------------------------------------------------------------
-- Scenario criteria completion
-- -----------------------------------------------------------------------------

function QuestKing:OnCriteriaComplete(id)
    if not id or id == 0 then
        return
    end

    if not C_Scenario then
        return
    end

    local tblBonusSteps, modernBonusStepsUsable = getScenarioBonusStepsSafe()
    if #tblBonusSteps == 0 then
        if modernBonusStepsUsable then
            return
        end

        local hasLegacyBonusStep = getLegacyScenarioBonusStateSafe()
        local button = WatchButton:GetKeyedRaw("bonus_step_legacy", "legacy")

        if not hasLegacyBonusStep
            or not button
            or not C_Scenario.GetBonusStepInfo
            or not C_Scenario.GetBonusCriteriaInfo then
            return
        end

        local okStep, _, _, numCriteria = pcall(C_Scenario.GetBonusStepInfo)
        numCriteria = okStep and (SafeNumber(numCriteria, 0) or 0) or 0

        local matchedCriteria = false
        local allCriteriaComplete = numCriteria > 0

        for criteriaIndex = 1, numCriteria do
            local okCriteria,
                _,
                _,
                criteriaCompleted,
                _,
                _,
                _,
                _,
                _,
                criteriaID = pcall(C_Scenario.GetBonusCriteriaInfo, criteriaIndex)

            if not okCriteria then
                allCriteriaComplete = false
            else
                if criteriaID == id then
                    matchedCriteria = true
                end

                if not criteriaCompleted then
                    allCriteriaComplete = false
                end
            end
        end

        if matchedCriteria and allCriteriaComplete then
            PlaySoundCompat(
                SOUNDKIT and SOUNDKIT.UI_SCENARIO_BONUS_OBJECTIVE_COMPLETE,
                "UI_Scenario_BonusObjective_Success"
            )
        end
        return
    end

    for i = 1, #tblBonusSteps do
        local bonusStepIndex = tblBonusSteps[i]
        local button = WatchButton:GetKeyedRaw("bonus_step", bonusStepIndex)

        if button then
            local _, _, numCriteria = getScenarioStepInfoSafe(bonusStepIndex)
            numCriteria = SafeNumber(numCriteria, 0) or 0

            local matchedCriteria = false
            local allCriteriaComplete = numCriteria > 0

            for criteriaIndex = 1, numCriteria do
                local _, _, criteriaCompleted, _, _, _, _, _, criteriaID =
                    getScenarioCriteriaInfoSafe(bonusStepIndex, criteriaIndex)

                if criteriaID == id then
                    matchedCriteria = true
                end

                if not criteriaCompleted then
                    allCriteriaComplete = false
                end
            end

            if matchedCriteria and allCriteriaComplete then
                PlaySoundCompat(
                    SOUNDKIT and SOUNDKIT.UI_SCENARIO_BONUS_OBJECTIVE_COMPLETE,
                    "UI_Scenario_BonusObjective_Success"
                )

                local questID = 0
                if C_Scenario.GetBonusStepRewardQuestID then
                    local okReward, rewardQuestID =
                        pcall(C_Scenario.GetBonusStepRewardQuestID, bonusStepIndex)
                    if okReward then
                        questID = SafeNumber(rewardQuestID, 0) or 0
                    end
                end

                if questID ~= 0 then
                    QuestKing:AddReward(button, questID)
                end
                return
            end
        end
    end
end

-- -----------------------------------------------------------------------------
-- Mouse handlers
-- -----------------------------------------------------------------------------

function mouseHandlerBonusTask:TitleButtonOnClick(mouse, down)
    local button = self.parent

    if mouse == "RightButton" then
        return
    end

    if not button then
        return
    end

    if Compat.OpenQuestDetails then
        Compat.OpenQuestDetails(button.questID, button.questIndex)
    end
end

function mouseHandlerBonusTask:TitleButtonOnEnter(motion)
    local button = self.parent or self
    showBonusRewardTooltip(button, button and button.questID)
end
