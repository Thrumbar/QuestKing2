local addonName, QuestKing = ...

local Compat = QuestKing.Compatibility and QuestKing.Compatibility.Common or {}

local opt = QuestKing.options
local opt_colors = opt.colors

local WatchButton = QuestKing.WatchButton
local getObjectiveColor = QuestKing.GetObjectiveColor

local format = string.format
local raw_tonumber = tonumber
local type = type
local min = math.min
local tinsert = table.insert
local tremove = table.remove
local GetTime = GetTime

local bitlib = bit or bit32
local band = bitlib and bitlib.band or function()
    return 0
end

local C_Scenario = C_Scenario
local C_ScenarioInfo = C_ScenarioInfo
local C_QuestLog = C_QuestLog
local C_QuestInfoSystem = C_QuestInfoSystem

local enteringWorldQueue = {}
local mouseHandlerScenario = {}

local IsSecretValue = QuestKing.IsSecretValue or function()
    return false
end

local IsSafeNumber = QuestKing.IsSafeNumber or function(value)
    return type(value) == "number" and not IsSecretValue(value)
end

local SafeNumber = QuestKing.SafeNumber or function(value, fallback)
    if value == nil or IsSecretValue(value) then
        return fallback
    end

    if type(value) == "number" then
        return value
    end

    local ok, numberValue = pcall(raw_tonumber, value)
    if ok and type(numberValue) == "number" and not IsSecretValue(numberValue) then
        return numberValue
    end

    return fallback
end

local SafeBoolean = QuestKing.SafeBoolean or function(value, fallback)
    if value == nil or IsSecretValue(value) then
        return fallback
    end

    return value and true or false
end

local SafeString = QuestKing.SafeString or function(value, fallback)
    if value == nil or IsSecretValue(value) then
        return fallback
    end

    if type(value) == "string" then
        return value
    end

    return fallback
end

local function tonumber(value)
    return SafeNumber(value, nil)
end

-- ---------------------------------------------------------------------
-- Option helpers
-- ---------------------------------------------------------------------

local function IsScenarioTrackerEnabled()
    return opt.enableScenarioTracker ~= false
end

local function ShouldRespectScenarioCriteriaVisibility()
    return opt.respectScenarioCriteriaVisibility ~= false
end

local function ShouldPreferRaidScenarioLabel()
    return opt.preferRaidScenarioLabel ~= false
end

local function ShouldShowScenarioObjectivesInRaids()
    return opt.showScenarioObjectivesInRaids ~= false
end

local function ShouldAllowInstanceScenarioFallback()
    return opt.allowInstanceScenarioFallback ~= false
end

local function ShouldShowScenarioSpellsInTooltip()
    return opt.showScenarioSpellsInTooltip ~= false
end

-- ---------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------

local function SafeGetLegacyScenarioInfo()
    if not (C_Scenario and C_Scenario.GetInfo) then
        return nil
    end

    local ok,
        scenarioName,
        currentStage,
        numStages,
        flags,
        legacyHasBonusStep,
        legacyIsBonusStepComplete,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID = pcall(C_Scenario.GetInfo)

    if not ok then
        return nil
    end

    return scenarioName,
        currentStage,
        numStages,
        flags,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID
end

local function SafeGetScenarioInfo()
    if C_ScenarioInfo and C_ScenarioInfo.GetScenarioInfo then
        local ok, info = pcall(C_ScenarioInfo.GetScenarioInfo)
        if ok and type(info) == "table" then
            local scenarioName = SafeString(info.name, nil)
            if scenarioName and scenarioName ~= "" then
                return scenarioName,
                    SafeNumber(info.currentStage, 0),
                    SafeNumber(info.numStages, 0),
                    SafeNumber(info.flags, 0),
                    SafeBoolean(info.isComplete, false),
                    SafeNumber(info.xp, 0),
                    SafeNumber(info.money, 0),
                    SafeNumber(info.type, nil),
                    SafeString(info.area, nil),
                    SafeString(info.uiTextureKit, nil),
                    SafeNumber(info.scenarioID, nil)
            end
        end
    end

    local scenarioName,
        currentStage,
        numStages,
        flags,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID = SafeGetLegacyScenarioInfo()

    if scenarioName ~= nil then
        return SafeString(scenarioName, nil),
            SafeNumber(currentStage, 0),
            SafeNumber(numStages, 0),
            SafeNumber(flags, 0),
            SafeBoolean(completed, false),
            SafeNumber(xp, 0),
            SafeNumber(money, 0),
            SafeNumber(scenarioType, nil),
            SafeString(areaName, nil),
            SafeString(textureKit, nil),
            SafeNumber(scenarioID, nil)
    end

    return nil, 0, 0, 0, false, 0, 0, nil, nil, nil, nil
end

local function SafeGetScenarioStepInfo(stepID, useCurrentStep)
    if not useCurrentStep and (not stepID or stepID <= 0) then
        return nil, nil, 0, false, false, false, nil, nil, nil, nil, nil, nil
    end

    if C_ScenarioInfo and C_ScenarioInfo.GetScenarioStepInfo then
        local ok, info
        if useCurrentStep then
            ok, info = pcall(C_ScenarioInfo.GetScenarioStepInfo)
        else
            ok, info = pcall(C_ScenarioInfo.GetScenarioStepInfo, stepID)
        end

        if ok and type(info) == "table" then
            return SafeString(info.title, nil),
                SafeString(info.description, nil),
                SafeNumber(info.numCriteria, 0),
                SafeBoolean(info.stepFailed, false),
                SafeBoolean(info.isBonusStep, false),
                SafeBoolean(info.isForCurrentStepOnly, false),
                SafeBoolean(info.shouldShowBonusObjective, nil),
                type(info.spells) == "table" and info.spells or nil,
                SafeNumber(info.weightedProgress, nil),
                SafeNumber(info.rewardQuestID, nil),
                SafeNumber(info.widgetSetID, nil),
                SafeNumber(info.stepID, nil)
        end
    end

    if C_Scenario and C_Scenario.GetStepInfo then
        local ok,
            stageName,
            stageDescription,
            numCriteria,
            stepFailed,
            isBonusStep,
            isForCurrentStepOnly,
            shouldShowBonusObjective,
            _,
            allSpellInfo,
            weightedProgress,
            rewardQuestID,
            widgetSetID

        if useCurrentStep then
            ok,
                stageName,
                stageDescription,
                numCriteria,
                stepFailed,
                isBonusStep,
                isForCurrentStepOnly,
                shouldShowBonusObjective,
                _,
                allSpellInfo,
                weightedProgress,
                rewardQuestID,
                widgetSetID = pcall(C_Scenario.GetStepInfo)
        else
            ok,
                stageName,
                stageDescription,
                numCriteria,
                stepFailed,
                isBonusStep,
                isForCurrentStepOnly,
                shouldShowBonusObjective,
                _,
                allSpellInfo,
                weightedProgress,
                rewardQuestID,
                widgetSetID = pcall(C_Scenario.GetStepInfo, stepID)
        end

        if not ok then
            return nil, nil, 0, false, false, false, nil, nil, nil, nil, nil, nil
        end

        return SafeString(stageName, nil),
            SafeString(stageDescription, nil),
            SafeNumber(numCriteria, 0),
            SafeBoolean(stepFailed, false),
            SafeBoolean(isBonusStep, false),
            SafeBoolean(isForCurrentStepOnly, false),
            SafeBoolean(shouldShowBonusObjective, nil),
            allSpellInfo,
            SafeNumber(weightedProgress, nil),
            SafeNumber(rewardQuestID, nil),
            SafeNumber(widgetSetID, nil),
            useCurrentStep and nil or SafeNumber(stepID, nil)
    end

    return nil, nil, 0, false, false, false, nil, nil, nil, nil, nil, nil
end

QuestKing.GetScenarioStepInfo = SafeGetScenarioStepInfo

local function SafeGetLegacyBonusStepInfo()
    if not (C_Scenario and C_Scenario.GetBonusStepInfo) then
        return nil, nil, 0, false, true, false, true, nil, nil, nil, nil, nil
    end

    local ok,
        title,
        description,
        numCriteria,
        stepFailed = pcall(C_Scenario.GetBonusStepInfo)

    if not ok then
        return nil, nil, 0, false, true, false, true, nil, nil, nil, nil, nil
    end

    local bonusTitle = SafeString(title, nil)
    if not bonusTitle or bonusTitle == "" then
        bonusTitle = SCENARIO_BONUS_OBJECTIVES or "Bonus Objectives"
    end

    return bonusTitle,
        SafeString(description, nil),
        SafeNumber(numCriteria, 0),
        SafeBoolean(stepFailed, false),
        true,
        false,
        true,
        nil,
        nil,
        nil,
        nil,
        nil
end

local function GetLegacyBonusCriteriaInfo(criteriaIndex)
    if not (C_Scenario and C_Scenario.GetBonusCriteriaInfo) then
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
        timeLeft,
        criteriaFailed = pcall(C_Scenario.GetBonusCriteriaInfo, criteriaIndex)

    if not ok or not criteriaString then
        return nil, nil, false, 0, 0, nil, nil, nil, nil, 0, 0, false, false, false
    end

    return SafeString(criteriaString, ""),
        criteriaType,
        SafeBoolean(criteriaCompleted, false),
        SafeNumber(quantity, 0),
        SafeNumber(totalQuantity, 0),
        SafeNumber(flags, nil),
        SafeNumber(assetID, nil),
        SafeString(quantityString, nil),
        SafeNumber(criteriaID, nil),
        SafeNumber(timeLeft, 0),
        0,
        SafeBoolean(criteriaFailed, false),
        false,
        false
end

local function GetScenarioInstanceInfo()
    local instanceName,
        instanceType,
        difficultyID,
        difficultyName,
        maxPlayers,
        dynamicDifficulty,
        isDynamic,
        mapID = GetInstanceInfo()

    return instanceName,
        instanceType or "",
        difficultyID,
        difficultyName,
        maxPlayers,
        dynamicDifficulty,
        isDynamic,
        mapID
end

local function GetScenarioFlags(flags, scenarioType)
    flags = flags or 0

    local inChallengeMode = false
    local inProvingGrounds = false
    local dungeonDisplay = false
    local inWarfront = false

    if IsSafeNumber(scenarioType) then
        if LE_SCENARIO_TYPE_CHALLENGE_MODE and scenarioType == LE_SCENARIO_TYPE_CHALLENGE_MODE then
            inChallengeMode = true
        end

        if LE_SCENARIO_TYPE_PROVING_GROUNDS and scenarioType == LE_SCENARIO_TYPE_PROVING_GROUNDS then
            inProvingGrounds = true
        end

        if LE_SCENARIO_TYPE_USE_DUNGEON_DISPLAY and scenarioType == LE_SCENARIO_TYPE_USE_DUNGEON_DISPLAY then
            dungeonDisplay = true
        end

        if LE_SCENARIO_TYPE_WARFRONT and scenarioType == LE_SCENARIO_TYPE_WARFRONT then
            inWarfront = true
        end
    end

    if not inChallengeMode and SCENARIO_FLAG_CHALLENGE_MODE then
        inChallengeMode = band(flags, SCENARIO_FLAG_CHALLENGE_MODE) == SCENARIO_FLAG_CHALLENGE_MODE
    end

    if not inProvingGrounds and SCENARIO_FLAG_PROVING_GROUNDS then
        inProvingGrounds = band(flags, SCENARIO_FLAG_PROVING_GROUNDS) == SCENARIO_FLAG_PROVING_GROUNDS
    end

    if not dungeonDisplay and SCENARIO_FLAG_USE_DUNGEON_DISPLAY then
        dungeonDisplay = band(flags, SCENARIO_FLAG_USE_DUNGEON_DISPLAY) == SCENARIO_FLAG_USE_DUNGEON_DISPLAY
    end

    return inChallengeMode, inProvingGrounds, dungeonDisplay, inWarfront
end

local function IsScenarioStageTextSuppressed(flags)
    if not SCENARIO_FLAG_SUPRESS_STAGE_TEXT then
        return false
    end

    return band(flags or 0, SCENARIO_FLAG_SUPRESS_STAGE_TEXT) == SCENARIO_FLAG_SUPRESS_STAGE_TEXT
end

local function GetScenarioCriteriaInfo(stepID, criteriaIndex, useCurrentStep)
    if not useCurrentStep and (not stepID or stepID <= 0) then
        return nil, nil, false, 0, 0, nil, nil, nil, nil, 0, 0, false, false, false
    end

    if C_ScenarioInfo then
        local ok, info
        if useCurrentStep and C_ScenarioInfo.GetCriteriaInfo then
            ok, info = pcall(C_ScenarioInfo.GetCriteriaInfo, criteriaIndex)
        elseif not useCurrentStep and C_ScenarioInfo.GetCriteriaInfoByStep then
            ok, info = pcall(
                C_ScenarioInfo.GetCriteriaInfoByStep,
                stepID,
                criteriaIndex
            )
        end

        if ok and type(info) == "table" then
            return SafeString(info.description, ""),
                info.criteriaType,
                SafeBoolean(info.completed, false),
                SafeNumber(info.quantity, 0),
                SafeNumber(info.totalQuantity, 0),
                SafeNumber(info.flags, nil),
                SafeNumber(info.assetID, nil),
                SafeString(info.quantityString, nil),
                SafeNumber(info.criteriaID, nil),
                SafeNumber(info.duration, 0),
                SafeNumber(info.elapsed, 0),
                SafeBoolean(info.failed, false),
                SafeBoolean(info.isWeightedProgress, false),
                SafeBoolean(info.isFormatted, false)
        end
    end

    if C_Scenario then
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
            isWeightedProgress

        if useCurrentStep and C_Scenario.GetCriteriaInfo then
            ok,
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
                isWeightedProgress = pcall(
                    C_Scenario.GetCriteriaInfo,
                    criteriaIndex
                )
        elseif not useCurrentStep and C_Scenario.GetCriteriaInfoByStep then
            ok,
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
                isWeightedProgress = pcall(
                    C_Scenario.GetCriteriaInfoByStep,
                    stepID,
                    criteriaIndex
                )
        end

        if ok and criteriaString then
            return SafeString(criteriaString, ""),
                criteriaType,
                SafeBoolean(criteriaCompleted, false),
                SafeNumber(quantity, 0),
                SafeNumber(totalQuantity, 0),
                SafeNumber(flags, nil),
                SafeNumber(assetID, nil),
                SafeString(quantityString, nil),
                SafeNumber(criteriaID, nil),
                SafeNumber(duration, 0),
                SafeNumber(elapsed, 0),
                SafeBoolean(criteriaFailed, false),
                SafeBoolean(isWeightedProgress, false),
                false
        end
    end

    return nil, nil, false, 0, 0, nil, nil, nil, nil, 0, 0, false, false, false
end

QuestKing.GetScenarioCriteriaInfo = GetScenarioCriteriaInfo

local function GetScenarioButtonCriteriaInfo(
    useLegacyBonusStep,
    stepID,
    criteriaIndex,
    useCurrentStep
)
    if useLegacyBonusStep then
        return GetLegacyBonusCriteriaInfo(criteriaIndex)
    end

    return GetScenarioCriteriaInfo(stepID, criteriaIndex, useCurrentStep)
end

local function GetEffectiveScenarioCriteriaCount(stepID, declaredNumCriteria, useCurrentStep)
    declaredNumCriteria = tonumber(declaredNumCriteria) or 0
    if declaredNumCriteria < 0 then
        return 0
    end

    -- ScenarioStepInfo.numCriteria is authoritative, including zero.
    return declaredNumCriteria
end

local function ClampPercent(value)
    value = tonumber(value) or 0
    if value < 0 then
        return 0
    end
    if value > 100 then
        return 100
    end
    return value
end

local function GetCriteriaDisplayText(
    criteriaString,
    quantity,
    totalQuantity,
    quantityString,
    isWeightedProgress,
    isFormatted
)
    if isFormatted or isWeightedProgress then
        return criteriaString
    end

    if totalQuantity and totalQuantity > 0 then
        return format("%d/%d %s", quantity or 0, totalQuantity, criteriaString)
    end

    if quantityString and quantityString ~= "" then
        return format("%s %s", quantityString, criteriaString)
    end

    return criteriaString
end

local function GetCriteriaProgressValue(quantity, totalQuantity, isWeightedProgress)
    quantity = tonumber(quantity) or 0
    totalQuantity = tonumber(totalQuantity) or 0

    if isWeightedProgress then
        return ClampPercent(quantity) / 100
    end

    if totalQuantity > 0 then
        return min(quantity / totalQuantity, 1)
    end

    return 0
end

local function GetScenarioResolvedStage(currentStage)
    currentStage = tonumber(currentStage) or 0
    if currentStage > 0 then
        return currentStage
    end

    local stageName = SafeGetScenarioStepInfo(nil, true)
    if stageName then
        return 1
    end

    return 0
end

local function HasScenarioTrackerData()
    local scenarioName, currentStage, numStages, _, completed =
        SafeGetScenarioInfo()
    if not scenarioName or scenarioName == "" then
        return false
    end

    currentStage = tonumber(currentStage) or 0
    numStages = tonumber(numStages) or 0

    if completed then
        return true
    end

    if currentStage > 0 or numStages > 0 then
        return true
    end

    if GetScenarioResolvedStage(currentStage) > 0 then
        return true
    end

    if C_Scenario and C_Scenario.GetBonusSteps then
        local ok, bonusSteps = pcall(C_Scenario.GetBonusSteps)
        if ok and type(bonusSteps) == "table" and #bonusSteps > 0 then
            return true
        end
    end

    return false
end

function QuestKing:RefreshShouldShowScenarioCriteria()
    if not IsScenarioTrackerEnabled() then
        self.scenarioShouldShowCriteria = false
        return false
    end

    if not ShouldRespectScenarioCriteriaVisibility() then
        self.scenarioShouldShowCriteria = true
        return true
    end

    local shouldShow = true

    if C_Scenario and C_Scenario.ShouldShowCriteria then
        local ok, result = pcall(C_Scenario.ShouldShowCriteria)
        if ok then
            shouldShow = result and true or false
        end
    end

    self.scenarioShouldShowCriteria = shouldShow
    return shouldShow
end

function QuestKing:ShouldShowScenarioCriteria()
    if not IsScenarioTrackerEnabled() then
        return false
    end

    if not ShouldRespectScenarioCriteriaVisibility() then
        return true
    end

    if type(self.scenarioShouldShowCriteria) == "boolean" then
        return self.scenarioShouldShowCriteria
    end

    return self:RefreshShouldShowScenarioCriteria()
end

function QuestKing:ShouldShowScenarioTracker()
    if not IsScenarioTrackerEnabled() then
        return false
    end

    if not HasScenarioTrackerData() then
        return false
    end

    local _, instanceType = GetScenarioInstanceInfo()
    local isRaidInstance = instanceType == "raid"

    if isRaidInstance and not ShouldShowScenarioObjectivesInRaids() then
        return false
    end

    if C_Scenario and C_Scenario.IsInScenario then
        local ok, inScenario = pcall(C_Scenario.IsInScenario)
        if ok and inScenario then
            return true
        end
    end

    if not ShouldAllowInstanceScenarioFallback() then
        return false
    end

    if instanceType == "party" or instanceType == "scenario" then
        return true
    end

    if isRaidInstance and ShouldShowScenarioObjectivesInRaids() then
        return true
    end

    return false
end

local function GetScenarioDisplayKind(flags, scenarioType)
    local inChallengeMode, inProvingGrounds, dungeonDisplay, inWarfront = GetScenarioFlags(flags, scenarioType)
    local _, instanceType = GetScenarioInstanceInfo()

    if inProvingGrounds then
        return "proving_grounds"
    end

    if inChallengeMode then
        return "challenge_mode"
    end

    if inWarfront then
        return "warfront"
    end

    if instanceType == "raid" and ShouldShowScenarioObjectivesInRaids() and ShouldPreferRaidScenarioLabel() then
        return "raid"
    end

    if dungeonDisplay or instanceType == "party" then
        return "dungeon"
    end

    return "scenario"
end

local function GetScenarioDisplayLabel(displayKind)
    if displayKind == "proving_grounds" then
        return TRACKER_HEADER_PROVINGGROUNDS or "Proving Grounds"
    elseif displayKind == "challenge_mode" then
        return CHALLENGE_MODE or "Challenge Mode"
    elseif displayKind == "warfront" then
        return WARFRONT_LABEL or "Warfront"
    elseif displayKind == "raid" then
        return RAID or "Raid"
    elseif displayKind == "dungeon" then
        return TRACKER_HEADER_DUNGEON or "Dungeon"
    end

    return TRACKER_HEADER_SCENARIO or "Scenario"
end

local function GetScenarioDisplayHeader(currentStage, numStages, displayKind, flags)
    local displayText = GetScenarioDisplayLabel(displayKind)
    currentStage = tonumber(currentStage) or 0
    numStages = tonumber(numStages) or 0

    if IsScenarioStageTextSuppressed(flags) then
        return displayText
    end

    if numStages > 1 and currentStage > 0 then
        if currentStage == numStages then
            return format("%s: Final Stage", displayText)
        end

        return format("%s: Stage %d/%d", displayText, currentStage, numStages)
    end

    return displayText
end

local function GetScenarioCompleteHeader(displayKind)
    if displayKind == "dungeon" and DUNGEON_COMPLETED then
        return DUNGEON_COMPLETED
    end

    return format("%s Complete!", GetScenarioDisplayLabel(displayKind))
end

local function SafePlayScenarioBanner()
    if type(LevelUpDisplay_PlayScenario) ~= "function" then
        return
    end

    if not IsPlayerInWorld() then
        QuestKing:QueuePlayerEnteringWorld(LevelUpDisplay_PlayScenario)
    else
        LevelUpDisplay_PlayScenario()
    end
end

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

local function GetTooltipAnchor()
    return (opt and opt.tooltipAnchor) or "ANCHOR_RIGHT"
end

local function ShouldShowCompletedScenarioObjective(stepFinished)
    if QuestKing.ShouldShowCompletedObjective then
        return QuestKing.ShouldShowCompletedObjective(stepFinished)
    end

    local mode = opt.showCompletedObjectives
    if mode == "always" then
        return true
    end

    return not stepFinished and mode == true
end

local function GetQuestLogIndexByIDCompat(questID)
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

local function GetScenarioRewardQuestID(stepID, rewardQuestIDFromStep, isBonusStep)
    rewardQuestIDFromStep = SafeNumber(rewardQuestIDFromStep, nil)
    if rewardQuestIDFromStep and rewardQuestIDFromStep ~= 0 then
        return rewardQuestIDFromStep
    end

    if isBonusStep and C_Scenario and C_Scenario.GetBonusStepRewardQuestID and stepID then
        local ok, rewardQuestID = pcall(
            C_Scenario.GetBonusStepRewardQuestID,
            stepID
        )
        if ok then
            local questID = SafeNumber(rewardQuestID, nil)
            if questID and questID ~= 0 then
                return questID
            end
        end
    end

    return nil
end

local function AddTooltipRewardText(tooltip, text, r, g, b)
    if tooltip and text and text ~= "" then
        tooltip:AddLine(text, r or 1, g or 1, b or 1)
    end
end

local function AddTooltipMoneyText(tooltip, money)
    money = SafeNumber(money, 0)
    if not tooltip or money <= 0 then
        return
    end

    if GetMoneyString then
        tooltip:AddLine(GetMoneyString(money), 1, 1, 1)
    else
        tooltip:AddLine(format("%d", money), 1, 1, 1)
    end
end

local function AddLegacyBonusRewardsToTooltip(tooltip)
    if not tooltip
        or type(GetPartyLFGID) ~= "function"
        or type(GetLFGDungeonRewards) ~= "function"
        or type(GetLFGDungeonRewardInfo) ~= "function" then
        return false
    end

    local okParty, dungeonID, randomID = pcall(GetPartyLFGID)
    if not okParty then
        return false
    end

    if randomID then
        dungeonID = randomID
    end

    dungeonID = SafeNumber(dungeonID, nil)
    if not dungeonID then
        return false
    end

    local okRewards, _, _, _, _, _, numRewards =
        pcall(GetLFGDungeonRewards, dungeonID)
    if not okRewards then
        return false
    end

    numRewards = SafeNumber(numRewards, 0) or 0
    local addedReward = false

    for i = 1, numRewards do
        local okReward,
            name,
            texturePath,
            quantity,
            isBonusCurrency =
            pcall(GetLFGDungeonRewardInfo, dungeonID, i)

        if okReward and isBonusCurrency and name then
            if not addedReward then
                tooltip:AddLine(" ")
                tooltip:AddLine(
                    SCENARIO_BONUS_REWARD or "Bonus Reward",
                    1,
                    0.831,
                    0.380
                )
                addedReward = true
            end

            quantity = SafeNumber(quantity, 0) or 0
            local rewardText
            if SCENARIO_BONUS_CURRENCY_FORMAT then
                rewardText = format(
                    SCENARIO_BONUS_CURRENCY_FORMAT,
                    quantity,
                    name
                )
            else
                rewardText = format("%d %s", quantity, name)
            end

            tooltip:AddLine(rewardText, 1, 1, 1)
            if texturePath and type(tooltip.AddTexture) == "function" then
                tooltip:AddTexture(texturePath)
            end
        end
    end

    return addedReward
end


local function GetRewardCurrencyTable(questID)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0 then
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

local function GetNumRewardCurrenciesCompat(questID)
    local rewards = GetRewardCurrencyTable(questID)
    if rewards then
        return #rewards
    end

    if type(GetNumQuestLogRewardCurrencies) == "function" then
        return SafeNumber(GetNumQuestLogRewardCurrencies(questID), 0) or 0
    end

    return 0
end

local function GetRewardCurrencyInfoCompat(index, questID)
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

    if C_QuestLog and type(C_QuestLog.GetQuestRewardCurrencyInfo) == "function" then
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

    if type(GetQuestLogRewardCurrencyInfo) == "function" then
        return GetQuestLogRewardCurrencyInfo(index, questID)
    end

    return nil, nil, nil, nil
end

local function GetQuestRewardXPCompat(questID)
    if type(GetQuestLogRewardXP) == "function" then
        return SafeNumber(GetQuestLogRewardXP(questID), 0) or 0
    end

    return 0
end

local function IsPlayerAtEffectiveMaxLevelCompat()
    if GameRulesUtil and type(GameRulesUtil.IsPlayerAtEffectiveMaxLevel) == "function" then
        local ok, atMax = pcall(GameRulesUtil.IsPlayerAtEffectiveMaxLevel)
        if ok then
            return atMax and true or false
        end
    end

    if type(IsPlayerAtEffectiveMaxLevel) == "function" then
        local ok, atMax = pcall(IsPlayerAtEffectiveMaxLevel)
        if ok then
            return atMax and true or false
        end
    end

    return false
end

local function GetNumQuestRewardsCompat(questID)
    if type(GetNumQuestLogRewards) == "function" then
        return SafeNumber(GetNumQuestLogRewards(questID), 0) or 0
    end

    return 0
end

local function GetQuestRewardInfoCompat(index, questID)
    if type(GetQuestLogRewardInfo) == "function" then
        return GetQuestLogRewardInfo(index, questID)
    end

    return nil, nil, nil, nil
end

local function GetQuestRewardMoneyCompat(questID)
    if type(GetQuestLogRewardMoney) == "function" then
        return SafeNumber(GetQuestLogRewardMoney(questID), 0) or 0
    end

    return 0
end

local function FreeScenarioLineBars(line)
    if not line then
        return
    end

    if line.timerBar then
        line.timerBar:Free()
    end

    if line.progressBar then
        line.progressBar:Free()
    end
end

local function AddScenarioTextLine(button, text, rightText, r, g, b, useIcon)
    local line
    if useIcon then
        line = button:AddLineIcon(text, rightText, r, g, b)
    else
        line = button:AddLine(text, rightText, r, g, b)
    end

    FreeScenarioLineBars(line)
    return line
end

local function AddScenarioProgressBar(button, progressKey)
    local progressBar = button:AddProgressBar(progressKey)
    local line = progressBar and progressBar.baseLine
    if line and line.timerBar then
        line.timerBar:Free()
    end
    return progressBar
end

local function AddScenarioTimerBar(button, duration, startTime)
    local timerBar = button:AddTimerBar(duration, startTime)
    local line = timerBar and timerBar.baseLine
    if line and line.progressBar then
        line.progressBar:Free()
    end
    return timerBar
end

local function AddStageDescriptionFallback(button, stageDescription, stepFinished, stepFailed)
    if not stageDescription or stageDescription == "" then
        return false
    end

    if stepFailed then
        AddScenarioTextLine(
            button,
            format("  %s", stageDescription),
            nil,
            opt_colors.ObjectiveFailed[1],
            opt_colors.ObjectiveFailed[2],
            opt_colors.ObjectiveFailed[3]
        )
        return true
    end

    if stepFinished then
        if ShouldShowCompletedScenarioObjective(stepFinished) then
            AddScenarioTextLine(
                button,
                format("  %s", stageDescription),
                nil,
                opt_colors.ObjectiveGradientComplete[1],
                opt_colors.ObjectiveGradientComplete[2],
                opt_colors.ObjectiveGradientComplete[3]
            )
            return true
        end

        return false
    end

    local r, g, b = getObjectiveColor(0)
    AddScenarioTextLine(button, format("  %s", stageDescription), nil, r, g, b)
    return true
end

-- ---------------------------------------------------------------------
-- World entry queue
-- ---------------------------------------------------------------------

function QuestKing:QueuePlayerEnteringWorld(func)
    if type(func) == "function" then
        tinsert(enteringWorldQueue, func)
    end
end

function QuestKing:OnPlayerEnteringWorld()
    local count = #enteringWorldQueue
    for i = 1, count do
        local func = tremove(enteringWorldQueue, 1)
        if type(func) == "function" then
            func()
        end
    end
end

-- ---------------------------------------------------------------------
-- Scenario tracker population
-- ---------------------------------------------------------------------

local function GetScenarioHeader(scenarioName)
    local header = WatchButton:GetKeyed("header", scenarioName)
    header.title:SetTextColor(
        opt_colors.SectionHeader[1],
        opt_colors.SectionHeader[2],
        opt_colors.SectionHeader[3]
    )
    return header
end

-- Mists dungeons and raids can have journal encounters without a scenario step. Keep
-- the roster independent of quest completion, scenario criteria and timers.
if _G.WOW_PROJECT_MISTS_CLASSIC and _G.WOW_PROJECT_ID == _G.WOW_PROJECT_MISTS_CLASSIC then
    local activeRun
    local checkInstance = true
    local retryDelays = { 0.35, 1.25 }
    local MAX_JOURNAL_ENCOUNTERS = 64
    local locale = GetLocale and GetLocale()
    local alive = (locale == "enUS" or locale == "enGB") and "Alive" or BOSS_ALIVE or "Alive"

    local function Read(func, ...)
        if type(func) ~= "function" then
            return
        end
        local ok, a, b, c, d, e, f, g, h, i, j = pcall(func, ...)
        if ok then
            return a, b, c, d, e, f, g, h, i, j
        end
    end

    local function IsEnabled(run)
        if run.isRaid then
            return opt.showRaidBosses
        end
        return opt.showDungeonBosses and C_EncounterJournal ~= nil
    end

    -- A raid entered through the finder can be just one wing of a larger map.
    local function GetRaidWing(difficulty, lfgID)
        local finder = difficulty == (DIFFICULTY_RAID_LFR or 7)
            or difficulty == (DIFFICULTY_PRIMARYRAID_LFR or 17)
            or select(8, Read(GetDifficultyInfo, difficulty)) == true
        if not lfgID or lfgID <= 0 then
            lfgID = Read(GetPartyLFGID)
        end
        if lfgID and lfgID > 0 then
            local category = Read(GetLFGCategoryForID, lfgID)
            if finder or (category and (category == LE_LFG_CATEGORY_RF or category == LE_LFG_CATEGORY_FLEXRAID)) then
                return lfgID, true
            end
        end
        return nil, finder
    end

    local function GetBossRun()
        if not checkInstance then
            return activeRun
        end
        checkInstance = false
        local name, kind, difficulty, _, _, _, _, mapID, _, lfgID = Read(GetInstanceInfo)
        local raid = kind == "raid"
        local challenge = difficulty == (DIFFICULTY_DUNGEON_CHALLENGE or 8)
        if (not raid and kind ~= "party" and not (kind == "scenario" and challenge))
            or not mapID or mapID <= 0 or mapID == 1148 then
            activeRun = nil
            return
        end

        local wingID, finder
        if raid then
            wingID, finder = GetRaidWing(difficulty, lfgID)
        end
        local sameInstance = activeRun and activeRun.mapID == mapID
            and activeRun.difficulty == difficulty and activeRun.isRaid == raid
        if sameInstance and finder and not wingID then
            wingID = activeRun.wingID
        end
        if not sameInstance or activeRun.wingID ~= wingID then
            -- A finder ID can arrive after a kill. Keep that kill when the
            -- first wing resolves, but clear it on a move to a different wing.
            local keepKills = sameInstance and not activeRun.wingID and wingID
            activeRun = {
                mapID = mapID, difficulty = difficulty, name = name,
                isRaid = raid, wingID = wingID, finder = finder,
                key = raid and "raid-bosses" or "dungeon-bosses",
                kills = keepKills and activeRun.kills or {},
                attempts = 0, dirty = true, refreshRaid = raid,
            }
        end
        return activeRun
    end

    -- Use the current instance lock or a matching active save. Raid Finder
    -- loot eligibility is personal and cannot establish the group's progress.
    local function GetRaidProgress(run)
        local remaining, extending, total = Read(GetInstanceLockTimeRemaining)
        local index
        if not remaining or remaining <= 0 or extending or not total or total <= 0 then
            if run.finder or not GetSavedInstanceInfo then
                return
            end
            for i = 1, Read(GetNumSavedInstances) or 0 do
                local ok, name, _, reset, difficulty, locked, _, _, isRaid, _, _, count, _, _, mapID =
                    pcall(GetSavedInstanceInfo, i)
                if ok and isRaid and locked and reset and reset > 0 and difficulty == run.difficulty
                    and (mapID == run.mapID or ((not mapID or mapID == 0) and name == run.name))
                    and count and count > 0 then
                    index, total = i, count
                    break
                end
            end
            if not index then
                return
            end
        end

        local names, completed = {}, {}
        for i = 1, min(total, MAX_JOURNAL_ENCOUNTERS) do
            local name, _, killed
            if index then
                name, _, killed = Read(GetSavedInstanceEncounterInfo, index, i)
            else
                name, _, killed = Read(GetInstanceLockTimeRemainingEncounter, i)
            end
            if name and name ~= "" then
                names[#names + 1] = name
                if type(killed) == "boolean" then
                    completed[name] = killed
                end
            end
        end
        return { names = names, completed = completed, total = total }
    end

    local function RaidRoster(run, bosses, incomplete)
        local names
        if run.wingID then
            local total = Read(GetLFGDungeonNumEncounters, run.wingID)
            if total and total > 0 then
                names = {}
                for i = 1, min(total, MAX_JOURNAL_ENCOUNTERS) do
                    local name = Read(GetLFGDungeonEncounterInfo, run.wingID, i)
                    if name and name ~= "" then
                        names[#names + 1] = name
                    end
                end
                incomplete = #names < total
            else
                incomplete = true
            end
        elseif run.progress and #run.progress.names > #bosses then
            names = run.progress.names
            incomplete = #names < run.progress.total
        end
        if not names or #names == 0 then
            local pendingSave = run.progress and #bosses < run.progress.total
            return bosses, incomplete or pendingSave or #bosses == 0
        end

        -- Match by localized encounter name, never by floor or list position.
        local byName, roster = {}, {}
        for _, boss in ipairs(bosses) do
            byName[boss.name] = boss
        end
        for i, name in ipairs(names) do
            roster[i] = byName[name] or { name = name }
        end
        return roster, incomplete
    end

    local function GetBosses(run)
        local journal = C_EncounterJournal or {}
        local journalID = Read(journal.GetInstanceForGameMap, run.mapID)
        local bosses, seen = {}, {}
        local incomplete = false

        local function AddBoss(query, ...)
            local name, _, id, _, _, owner, encounterID, mapID = Read(query, ...)
            if not name or name == "" or not id or id <= 0 then
                if query == EJ_GetEncounterInfo then
                    incomplete = true
                end
                return false
            end
            if seen[id] or (journalID and journalID > 0 and owner and owner ~= journalID)
                or (mapID and mapID > 0 and mapID ~= run.mapID)
                or (query == EJ_GetEncounterInfoByIndex and owner ~= journalID) then
                return false
            end
            seen[id] = true
            bosses[#bosses + 1] = { name = name, id = id, encounterID = encounterID }
            return true
        end

        -- Request the entire instance without touching the user's journal
        -- selection or difficulty. Stop on the first missing or duplicate ID.
        if journalID and journalID > 0 and EJ_GetEncounterInfoByIndex then
            for index = 1, MAX_JOURNAL_ENCOUNTERS do
                if not AddBoss(EJ_GetEncounterInfoByIndex, index, journalID) then
                    break
                end
            end
        end

        -- The indexed query can be empty before the journal has been used.
        -- Read the same pins as Blizzard's map, including the other floors.
        if #bosses == 0 and C_Map and EJ_GetEncounterInfo then
            local function ReadFloor(uiMapID)
                local pins = Read(journal.GetEncountersOnMap, uiMapID)
                if type(pins) ~= "table" then
                    incomplete = true
                    return
                end
                for _, pin in ipairs(pins) do
                    if pin.encounterID and not seen[pin.encounterID] then
                        AddBoss(EJ_GetEncounterInfo, pin.encounterID)
                    end
                end
            end
            local playerMap = Read(C_Map.GetBestMapForUnit, "player")
            if playerMap then
                local group = Read(C_Map.GetMapGroupID, playerMap)
                local floors = group and Read(C_Map.GetMapGroupMembersInfo, group)
                local included = false
                if type(floors) == "table" then
                    for _, floor in ipairs(floors) do
                        if floor.mapID then
                            ReadFloor(floor.mapID)
                            included = included or floor.mapID == playerMap
                        end
                    end
                end
                if not included then
                    ReadFloor(playerMap)
                end
            end
        end
        if run.isRaid then
            return RaidRoster(run, bosses, incomplete)
        end
        return bosses, incomplete or #bosses == 0
    end

    function QuestKing:ObserveInstanceBossEvent(event, id, name, difficulty, _, success)
        if event == "PLAYER_ENTERING_WORLD" or event == "CHALLENGE_MODE_START"
            or event == "CHALLENGE_MODE_RESET" then
            activeRun, checkInstance = nil, true
            return true
        end
        local lockEvent = event == "INSTANCE_LOCK_START" or event == "INSTANCE_LOCK_STOP"
        local finderEvent = event == "LFG_UPDATE"
        if (lockEvent or finderEvent) and not (activeRun and activeRun.isRaid) then
            return false
        end
        if event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_DIFFICULTY_CHANGED"
            or event == "UPDATE_INSTANCE_INFO" or finderEvent then
            checkInstance = true
        end
        local previous = activeRun
        local run = GetBossRun()
        if not run then
            return previous ~= nil
        end
        if finderEvent and previous == run and not (run.finder and run.incomplete) then
            return false
        end
        if run.isRaid and (lockEvent or event == "UPDATE_INSTANCE_INFO") then
            run.refreshRaid = true
        end
        if not IsEnabled(run) then
            run.dirty = true
            return previous ~= run and previous ~= nil
        end
        if event == "BOSS_KILL" or event == "ENCOUNTER_END" then
            if event == "ENCOUNTER_END" and (success ~= 1 or difficulty ~= run.difficulty) then
                return false
            end
            -- Event IDs are DungeonEncounterIDs, not journal encounter IDs.
            -- Only use the localized name on clients missing the former.
            if id and id > 0 then
                if run.kills[id] then
                    return false
                end
                run.kills[id] = true
            end
            if name and name ~= "" then
                run.kills[name] = true
            end
        end
        run.dirty = true
        return true
    end

    local function RefreshBosses(run)
        run.dirty = false
        if run.isRaid and (run.refreshRaid or (run.progress and #run.progress.names < run.progress.total)) then
            run.refreshRaid = false
            if not run.finder and not run.requested then
                run.requested = true
                Read(RequestRaidInfo)
            end
            run.progress = GetRaidProgress(run)
            if run.progress and not run.finder and run.bosses and #run.progress.names > #run.bosses then
                run.incomplete = true
            end
        end
        if not run.bosses or run.incomplete then
            run.bosses, run.incomplete = GetBosses(run)
        end
        local defeated, unknown = 0, run.incomplete
        for _, boss in ipairs(run.bosses) do
            local key = boss.encounterID and boss.encounterID > 0 and boss.encounterID or boss.name
            local complete = run.kills[key]
            if complete == nil and run.progress then
                complete = run.progress.completed[boss.name]
            end
            if complete == nil and boss.id and C_EncounterJournal then
                complete = Read(C_EncounterJournal.IsEncounterComplete, boss.id)
            end
            if complete == true then
                defeated = defeated + 1
                boss.status = BOSS_DEAD or "Defeated"
                boss.color = opt_colors.ObjectiveGradientComplete
            elseif complete == false then
                boss.status = alive
                boss.color = opt_colors.TrackerTitlebarText
            else
                unknown = true
                if not boss.id then
                    -- Wing names may arrive before their journal entries.
                    run.incomplete = true
                end
                boss.status = UNKNOWN or "Unknown"
                boss.color = opt_colors.TrackerTitlebarTextDimmed
            end
        end
        run.summary = unknown and (RAID_BOSSES or "Bosses")
            or format(BOSSES_KILLED or "%d/%d Bosses Defeated", defeated, #run.bosses)

        -- Only retry unavailable data during loading. No background polling.
        local delay = retryDelays[run.attempts + 1]
        if unknown and delay and not run.pending and C_Timer and C_Timer.After then
            run.pending = true
            run.attempts = run.attempts + 1
            C_Timer.After(delay, function()
                run.pending = false
                if activeRun == run and IsEnabled(run) then
                    run.dirty = true
                    QuestKing:QueueTrackerUpdate(false, false, "scenario")
                end
            end)
        end
    end

    function QuestKing:UpdateTrackerInstanceBosses()
        local run = GetBossRun()
        if not run or not IsEnabled(run) then
            return
        end
        if run.dirty then
            RefreshBosses(run)
        end
        if not run.bosses or #run.bosses == 0 then
            return
        end

        local header = GetScenarioHeader(run.key)
        header.title:SetText(run.name or GetScenarioDisplayLabel(run.isRaid and "raid" or "dungeon"))
        local button = WatchButton:GetKeyed(run.key, run.mapID)
        button:SetMouseMode(false, false)
        local color = opt_colors.ScenarioStageTitle
        button.title:SetTextColor(color[1], color[2], color[3])
        button.title:SetText(run.summary)
        for _, boss in ipairs(run.bosses) do
            local c = boss.color
            local line = AddScenarioTextLine(button, boss.name, boss.status, c[1], c[2], c[3])
            line:SetLayoutInsets(12, 0)
            line.right:SetWidth(0) -- Measure again when Alive changes to Defeated.
        end
    end
end

function QuestKing:UpdateTrackerScenarios(knownShown, provingWave)
    -- The preparation stage can end before the first wave starts. An active
    -- world timer is independent of the preceding step and its criteria.
    if provingWave then
        local name = GetScenarioDisplayLabel("proving_grounds")
        local header = GetScenarioHeader(name)
        header.title:SetText(name)
        local button = WatchButton:GetKeyed("scenario", name)
        button.mouseHandler = nil
        button.scenarioDisplayKind = "proving_grounds"
        self:SetProvingGroundsTimer(button, provingWave)
        return
    end

    if not knownShown and not self:ShouldShowScenarioTracker() then
        return
    end

    local scenarioName,
        currentStage,
        numStages,
        flags,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID = SafeGetScenarioInfo()

    local displayKind = GetScenarioDisplayKind(flags, scenarioType)
    local _, _, _, _, _, _, _, mapID = GetScenarioInstanceInfo()
    local stepIndex = GetScenarioResolvedStage(currentStage)

    self:RefreshShouldShowScenarioCriteria()

    if mapID == 1148 then
        displayKind = "proving_grounds"
    end

    -- Use the same two pooled rows from preparation through the final wave.
    -- Changing the row order in combat can defer new rows behind a secure item.
    if displayKind == "proving_grounds" then
        scenarioName = GetScenarioDisplayLabel(displayKind)
        if not completed then
            self:CheckPendingProvingWave()
        end
    elseif not scenarioName or scenarioName == "" then
        return
    end

    if not completed and stepIndex <= 0 then
        return
    end

    local header = GetScenarioHeader(scenarioName)

    local scenarioComplete = completed
        or (tonumber(numStages) and numStages > 0 and stepIndex > numStages)

    if scenarioComplete then
        header.title:SetText(GetScenarioCompleteHeader(displayKind))
        if not ShouldShowCompletedScenarioObjective(true) then
            return
        end

        if stepIndex <= 0 or (tonumber(numStages) and numStages > 0 and stepIndex > numStages) then
            stepIndex = tonumber(numStages) or 0
            if stepIndex <= 0 then
                stepIndex = 1
            end
        end
    else
        header.title:SetText(GetScenarioDisplayHeader(stepIndex, numStages, displayKind, flags))
    end

    local button = WatchButton:GetKeyed("scenario", scenarioName)
    if button.challengeBar then
        button:ClearChallengeBar()
        button:SetMouseMode(false, true)
    end
    button.scenarioDisplayKind = displayKind
    QuestKing.SetButtonToScenario(button, stepIndex, true, false, false, scenarioComplete)
end

function QuestKing.SetButtonToScenario(
    button,
    stepIndex,
    useCurrentStep,
    useLegacyBonusStep,
    legacyBonusComplete,
    containerComplete
)
    button.mouseHandler = mouseHandlerScenario

    local scenarioName,
        currentStage,
        numStages,
        flags,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID = SafeGetScenarioInfo()

    local displayKind = GetScenarioDisplayKind(flags, scenarioType)
    local shouldShowCriteria = QuestKing:ShouldShowScenarioCriteria()

    if not stepIndex and not useLegacyBonusStep then
        stepIndex = GetScenarioResolvedStage(currentStage)
        useCurrentStep = true
    end

    if not useLegacyBonusStep and (not stepIndex or stepIndex <= 0) then
        return
    end

    useCurrentStep = useCurrentStep and true or false
    useLegacyBonusStep = useLegacyBonusStep and true or false

    button.stepIndex = stepIndex
    button.scenarioDisplayKind = displayKind
    button.scenarioUseCurrentStep = useCurrentStep
    button.scenarioUseLegacyBonusStep = useLegacyBonusStep
    button.scenarioType = scenarioType
    button.scenarioArea = areaName
    button.scenarioTextureKit = textureKit
    button.scenarioID = scenarioID

    local lastStepIndex = button._lastStepIndex
    local isNewStep = false
    if not useLegacyBonusStep
        and lastStepIndex
        and stepIndex > lastStepIndex
        and not button.fresh then
        isNewStep = true
    end
    button._lastStepIndex = useLegacyBonusStep and nil or stepIndex

    local stageName,
        stageDescription,
        declaredNumCriteria,
        stepFailed,
        isBonusStep,
        isForCurrentStepOnly,
        shouldShowBonusObjective,
        allSpellInfo,
        weightedProgress,
        rewardQuestID,
        widgetSetID,
        resolvedStepID

    if useLegacyBonusStep then
        stageName,
            stageDescription,
            declaredNumCriteria,
            stepFailed,
            isBonusStep,
            isForCurrentStepOnly,
            shouldShowBonusObjective,
            allSpellInfo,
            weightedProgress,
            rewardQuestID,
            widgetSetID,
            resolvedStepID = SafeGetLegacyBonusStepInfo()
    else
        stageName,
            stageDescription,
            declaredNumCriteria,
            stepFailed,
            isBonusStep,
            isForCurrentStepOnly,
            shouldShowBonusObjective,
            allSpellInfo,
            weightedProgress,
            rewardQuestID,
            widgetSetID,
            resolvedStepID = SafeGetScenarioStepInfo(stepIndex, useCurrentStep)
    end

    stageName = stageName or scenarioName or GetScenarioDisplayLabel(displayKind)
    stageDescription = stageDescription or ""

    local criteriaStepID = useCurrentStep and nil
        or SafeNumber(resolvedStepID, nil)
        or SafeNumber(stepIndex, nil)

    button.scenarioCriteriaStepID = criteriaStepID
    button.scenarioIsBonusStep = isBonusStep
    button.scenarioShouldShowBonusObjective = shouldShowBonusObjective

    local numCriteria
    if useLegacyBonusStep then
        numCriteria = SafeNumber(declaredNumCriteria, 0) or 0
    else
        numCriteria = GetEffectiveScenarioCriteriaCount(
            criteriaStepID,
            declaredNumCriteria,
            useCurrentStep
        )
    end

    local hasWeightedProgress = IsSafeNumber(weightedProgress)
    local weightedPercent = hasWeightedProgress and ClampPercent(weightedProgress) or nil

    local stepFinished = containerComplete and true or (legacyBonusComplete and true or false)

    if not stepFinished and stepFailed then
        stepFinished = true
    elseif not stepFinished and hasWeightedProgress then
        stepFinished = weightedPercent >= 100
    elseif not stepFinished and numCriteria > 0 then
        stepFinished = true
        for i = 1, numCriteria do
            local _, _, criteriaCompleted =
                GetScenarioButtonCriteriaInfo(
                    useLegacyBonusStep,
                    criteriaStepID,
                    i,
                    useCurrentStep
                )
            if not criteriaCompleted then
                stepFinished = false
                break
            end
        end
    end

    if stepFailed then
        button.title:SetFormattedTextIcon("|TInterface\\RAIDFRAME\\ReadyCheck-NotReady:0:0:1:0|t %s", stageName)
        button.title:SetTextColor(
            opt_colors.ObjectiveFailed[1],
            opt_colors.ObjectiveFailed[2],
            opt_colors.ObjectiveFailed[3]
        )
    elseif stepFinished then
        button.title:SetFormattedTextIcon("|TInterface\\RAIDFRAME\\ReadyCheck-Ready:0:0:1:1|t %s", stageName)
        button.title:SetTextColor(
            opt_colors.ObjectiveComplete[1],
            opt_colors.ObjectiveComplete[2],
            opt_colors.ObjectiveComplete[3]
        )
    else
        button.title:SetText(stageName)
        button.title:SetTextColor(
            opt_colors.ScenarioStageTitle[1],
            opt_colors.ScenarioStageTitle[2],
            opt_colors.ScenarioStageTitle[3]
        )
    end

    local shownLines = 0

    if shouldShowCriteria and hasWeightedProgress then
        if not stepFinished
            or stepFailed
            or ShouldShowCompletedScenarioObjective(stepFinished) then
            local labelText = stageDescription ~= "" and stageDescription or stageName or "Objective"
            local progressValue = weightedPercent / 100
            local r, g, b

            if stepFailed then
                r = opt_colors.ObjectiveFailed[1]
                g = opt_colors.ObjectiveFailed[2]
                b = opt_colors.ObjectiveFailed[3]
            else
                local colorValue = stepFinished and 1 or progressValue
                r, g, b = getObjectiveColor(colorValue)
            end

            AddScenarioTextLine(button, format("  %s", labelText), nil, r, g, b)
            shownLines = shownLines + 1

            local progressBar = AddScenarioProgressBar(
                button,
                format(
                    "scenario:%s:weighted",
                    tostring(criteriaStepID or stepIndex or 0)
                )
            )
            progressBar:SetPercent(weightedPercent)
        end
    elseif shouldShowCriteria and numCriteria > 0 then
        for i = 1, numCriteria do
            local criteriaString,
                criteriaType,
                criteriaCompleted,
                quantity,
                totalQuantity,
                criteriaFlags,
                assetID,
                quantityString,
                criteriaID,
                duration,
                elapsed,
                criteriaFailed,
                isWeightedProgress,
                isFormatted = GetScenarioButtonCriteriaInfo(
                    useLegacyBonusStep,
                    criteriaStepID,
                    i,
                    useCurrentStep
                )

            criteriaString = (criteriaString and criteriaString ~= "") and criteriaString or "Objective"

            local line
            local displayText = GetCriteriaDisplayText(
                criteriaString,
                quantity,
                totalQuantity,
                quantityString,
                isWeightedProgress,
                isFormatted
            )
            local progressValue = GetCriteriaProgressValue(quantity, totalQuantity, isWeightedProgress)

            if criteriaCompleted then
                if ShouldShowCompletedScenarioObjective(stepFinished) then
                    line = AddScenarioTextLine(
                        button,
                        format("  %s", displayText),
                        nil,
                        opt_colors.ObjectiveGradientComplete[1],
                        opt_colors.ObjectiveGradientComplete[2],
                        opt_colors.ObjectiveGradientComplete[3]
                    )
                end
            elseif criteriaFailed then
                line = AddScenarioTextLine(
                    button,
                    format("  |TInterface\\RAIDFRAME\\ReadyCheck-NotReady:0|t %s", displayText),
                    nil,
                    opt_colors.ObjectiveFailed[1],
                    opt_colors.ObjectiveFailed[2],
                    opt_colors.ObjectiveFailed[3],
                    true
                )
            else
                local r, g, b = getObjectiveColor(progressValue)
                line = AddScenarioTextLine(
                    button,
                    format("  %s", displayText),
                    nil,
                    r, g, b
                )
            end

            if line then
                shownLines = shownLines + 1

                local lastQuant = SafeNumber(line._lastQuant, nil)
                if lastQuant and IsSafeNumber(quantity) and quantity > lastQuant and not isNewStep then
                    line:Flash()
                end
                line._lastQuant = IsSafeNumber(quantity) and quantity or nil
            end

            if line and isWeightedProgress and not criteriaCompleted and not criteriaFailed then
                local progressBar = AddScenarioProgressBar(
                    button,
                    format(
                        "scenario:%s:%s",
                        tostring(criteriaStepID or stepIndex or 0),
                        tostring(criteriaID or assetID or i)
                    )
                )
                progressBar:SetPercent(ClampPercent(quantity))
            end

            if line
                and not criteriaCompleted
                and not criteriaFailed
                and IsSafeNumber(duration)
                and IsSafeNumber(elapsed)
                and duration > 0
                and elapsed < duration then
                local timerBar = AddScenarioTimerBar(button, duration, GetTime() - elapsed)
                timerBar:SetStatusBarColor(
                    opt_colors.ScenarioTimer[1],
                    opt_colors.ScenarioTimer[2],
                    opt_colors.ScenarioTimer[3]
                )
            end
        end
    end

    if shownLines == 0 then
        if AddStageDescriptionFallback(button, stageDescription, stepFinished, stepFailed) then
            shownLines = shownLines + 1
        end
    end

    if shownLines == 0 and stepFinished and ShouldShowCompletedScenarioObjective(stepFinished) then
        AddScenarioTextLine(
            button,
            format("  %s", COMPLETE or "Complete"),
            nil,
            opt_colors.ObjectiveGradientComplete[1],
            opt_colors.ObjectiveGradientComplete[2],
            opt_colors.ObjectiveGradientComplete[3]
        )
    end

    if shownLines == 0 and not stepFinished and not shouldShowCriteria then
        AddScenarioTextLine(
            button,
            format("  %s", stageDescription ~= "" and stageDescription or stageName),
            nil,
            opt_colors.ScenarioStageTitle[1],
            opt_colors.ScenarioStageTitle[2],
            opt_colors.ScenarioStageTitle[3]
        )
    end

    if isNewStep or button.fresh then
        local lines = button.lines
        for i = 1, #lines do
            if i <= button.currentLine then
                lines[i]:Glow(0.1, 0.7, 0.4)
            end
        end
    end
end

function QuestKing:OnScenarioCompleted(questID, xp, money)
    xp = SafeNumber(xp, 0) or 0
    money = SafeNumber(money, 0) or 0

    if xp > 0 or money > 0 then
        local button = nil
        local scenarioName = SafeGetScenarioInfo()
        if scenarioName then
            button = WatchButton:GetKeyedRaw("header", scenarioName)
                or WatchButton:GetKeyedRaw("header", GetScenarioDisplayLabel("proving_grounds"))
        end

        -- Blizzard's scenario tracker displays the event's XP and money
        -- directly. The quest ID is not a substitute for either payload.
        QuestKing:AddReward(button, nil, xp, money)
    end
end

function QuestKing:OnScenarioUpdate(newStage)
    local _, currentStage, numStages, flags, _, _, _, scenarioType = SafeGetScenarioInfo()
    local inChallengeMode = GetScenarioFlags(flags, scenarioType)

    self:RefreshShouldShowScenarioCriteria()

    if newStage then
        if not inChallengeMode then
            if currentStage > 1 and currentStage <= numStages then
                PlaySoundCompat(SOUNDKIT and SOUNDKIT.UI_SCENARIO_STAGE_END, "UI_Scenario_Stage_End")
            end

            if currentStage > 1 then
                SafePlayScenarioBanner()
            end
        end
    end

    QuestKing:UpdateTracker(false, false, "scenario")
end

-- ---------------------------------------------------------------------
-- Mouse handlers
-- ---------------------------------------------------------------------

function mouseHandlerScenario:TitleButtonOnClick(mouse, down)
    local button = self.parent
    local stepIndex = button.stepIndex
    local useCurrentStep = button.scenarioUseCurrentStep

    if mouse == "RightButton" then
        return
    end

    if not useCurrentStep and (not stepIndex or stepIndex <= 0) then
        return
    end

    local _, _, _, _, isBonusStep, _, _, _, _, rewardQuestIDFromStep =
        SafeGetScenarioStepInfo(stepIndex, useCurrentStep)
    local rewardQuestID = GetScenarioRewardQuestID(
        stepIndex,
        rewardQuestIDFromStep,
        isBonusStep
    )
    local rewardQuestLogIndex = rewardQuestID and GetQuestLogIndexByIDCompat(rewardQuestID) or nil

    if rewardQuestID and Compat.OpenQuestDetails and Compat.OpenQuestDetails(rewardQuestID, rewardQuestLogIndex) then
        return
    end
end

function mouseHandlerScenario:TitleButtonOnEnter(motion)
    local button = self.parent or self
    local stepIndex = button.stepIndex
    local useCurrentStep = button.scenarioUseCurrentStep
    local useLegacyBonusStep = button.scenarioUseLegacyBonusStep
    local criteriaStepID = button.scenarioCriteriaStepID

    local scenarioName,
        currentStage,
        numStages,
        flags,
        completed,
        xp,
        money,
        scenarioType,
        areaName,
        textureKit,
        scenarioID = SafeGetScenarioInfo()

    local stageName,
        stageDescription,
        declaredNumCriteria,
        stepFailed,
        isBonusStep,
        isForCurrentStepOnly,
        shouldShowBonusObjective,
        allSpellInfo,
        weightedProgress,
        rewardQuestIDFromStep

    if useLegacyBonusStep then
        stageName,
            stageDescription,
            declaredNumCriteria,
            stepFailed,
            isBonusStep,
            isForCurrentStepOnly,
            shouldShowBonusObjective,
            allSpellInfo,
            weightedProgress,
            rewardQuestIDFromStep = SafeGetLegacyBonusStepInfo()
    else
        stageName,
            stageDescription,
            declaredNumCriteria,
            stepFailed,
            isBonusStep,
            isForCurrentStepOnly,
            shouldShowBonusObjective,
            allSpellInfo,
            weightedProgress,
            rewardQuestIDFromStep = SafeGetScenarioStepInfo(stepIndex, useCurrentStep)
    end

    local numCriteria
    if useLegacyBonusStep then
        numCriteria = SafeNumber(declaredNumCriteria, 0) or 0
    else
        numCriteria = GetEffectiveScenarioCriteriaCount(
            criteriaStepID,
            declaredNumCriteria,
            useCurrentStep
        )
    end
    local displayKind = button.scenarioDisplayKind or GetScenarioDisplayKind(flags, scenarioType)
    local displayLabel = GetScenarioDisplayLabel(displayKind)
    local tooltip = QuestKing.PrepareTooltip and QuestKing:PrepareTooltip(self, GetTooltipAnchor())

    if not scenarioName or not tooltip then
        return
    end

    tooltip:AddLine(scenarioName, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1)
    tooltip:AddLine(
        stageName or displayLabel,
        opt_colors.ScenarioStageTitle[1],
        opt_colors.ScenarioStageTitle[2],
        opt_colors.ScenarioStageTitle[3],
        1
    )

    if isBonusStep then
        tooltip:AddLine("Bonus Objective", 1, 0.914, 0.682, 1)
    elseif tonumber(numStages) and numStages > 1 and tonumber(currentStage) and currentStage > 0 and not IsScenarioStageTextSuppressed(flags) then
        tooltip:AddLine(format("%s - Stage %d/%d", displayLabel, currentStage, numStages), 1, 0.914, 0.682, 1)
    else
        tooltip:AddLine(displayLabel, 1, 0.914, 0.682, 1)
    end

    tooltip:AddLine(" ")

    if stageDescription and stageDescription ~= "" then
        tooltip:AddLine(stageDescription, 1, 1, 1, 1)
    end

    if IsSafeNumber(weightedProgress) then
        tooltip:AddLine(" ")
        tooltip:AddLine(format("Progress: %d%%", ClampPercent(weightedProgress)), 1, 1, 1, 1)
    end

    if QuestKing:ShouldShowScenarioCriteria() and numCriteria > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine(QUEST_TOOLTIP_REQUIREMENTS, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1)

        for i = 1, numCriteria do
            local criteriaString,
                criteriaType,
                criteriaCompleted,
                quantity,
                totalQuantity,
                criteriaFlags,
                assetID,
                quantityString,
                criteriaID,
                duration,
                elapsed,
                criteriaFailed,
                isWeightedProgress,
                isFormatted = GetScenarioButtonCriteriaInfo(
                    useLegacyBonusStep,
                    criteriaStepID,
                    i,
                    useCurrentStep
                )

            criteriaString = (criteriaString and criteriaString ~= "") and criteriaString or "Objective"
            local criteriaDisplayText = GetCriteriaDisplayText(
                criteriaString,
                quantity,
                totalQuantity,
                quantityString,
                isWeightedProgress,
                isFormatted
            )

            if isWeightedProgress then
                criteriaDisplayText = format(
                    "%s: %d%%",
                    criteriaDisplayText,
                    ClampPercent(quantity)
                )
            end

            if criteriaCompleted then
                tooltip:AddLine(
                    format("- %s |cff808080(%s)|r", criteriaDisplayText, COMPLETE),
                    0.2, 0.9, 0.2
                )
            elseif criteriaFailed then
                tooltip:AddLine(
                    format("- %s |cff808080(%s)|r", criteriaDisplayText, FAILED),
                    1, 0.2, 0.2
                )
            else
                tooltip:AddLine(format("- %s", criteriaDisplayText), 1, 1, 1)
            end
        end
    end

    if ShouldShowScenarioSpellsInTooltip() and allSpellInfo and #allSpellInfo > 0 then
        tooltip:AddLine(" ")
        for i = 1, #allSpellInfo do
            local spellInfo = allSpellInfo[i]
            local spellName = spellInfo and (spellInfo.name or spellInfo.spellName)
            if spellName then
                tooltip:AddLine(format("Spell: %s", spellName), 0.8, 0.9, 1)
            end
        end
    end

    local blankLine = false
    local rewardQuestID = GetScenarioRewardQuestID(
        stepIndex,
        rewardQuestIDFromStep,
        isBonusStep
    )

    if useLegacyBonusStep then
        AddLegacyBonusRewardsToTooltip(tooltip)
    elseif rewardQuestID then
        local rewardXP = GetQuestRewardXPCompat(rewardQuestID)
        if rewardXP > 0 and not IsPlayerAtEffectiveMaxLevelCompat() then
            tooltip:AddLine(" ")
            blankLine = true
            AddTooltipRewardText(tooltip, format(BONUS_OBJECTIVE_EXPERIENCE_FORMAT, rewardXP), 1, 1, 1)
        end

        local numQuestCurrencies = GetNumRewardCurrenciesCompat(rewardQuestID)
        for i = 1, numQuestCurrencies do
            local name, texture, numItems = GetRewardCurrencyInfoCompat(i, rewardQuestID)
            if name and texture and numItems then
                local text = format(BONUS_OBJECTIVE_REWARD_WITH_COUNT_FORMAT, texture, numItems, name)
                if not blankLine then
                    tooltip:AddLine(" ")
                    blankLine = true
                end
                AddTooltipRewardText(tooltip, text, 1, 1, 1)
            end
        end

        local numQuestRewards = GetNumQuestRewardsCompat(rewardQuestID)
        for i = 1, numQuestRewards do
            local name, texture, numItems, quality = GetQuestRewardInfoCompat(i, rewardQuestID)
            local text

            if numItems and numItems > 1 and texture and name then
                text = format(BONUS_OBJECTIVE_REWARD_WITH_COUNT_FORMAT, texture, numItems, name)
            elseif texture and name then
                text = format(BONUS_OBJECTIVE_REWARD_FORMAT, texture, name)
            end

            if text then
                local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1] or NORMAL_FONT_COLOR
                if not blankLine then
                    tooltip:AddLine(" ")
                    blankLine = true
                end
                AddTooltipRewardText(tooltip, text, color.r, color.g, color.b)
            end
        end

        local rewardMoney = GetQuestRewardMoneyCompat(rewardQuestID)
        if rewardMoney > 0 then
            if not blankLine then
                tooltip:AddLine(" ")
                blankLine = true
            end
            AddTooltipMoneyText(tooltip, rewardMoney)
        end
    elseif not isBonusStep then
        if xp and xp > 0 and not IsPlayerAtEffectiveMaxLevelCompat() then
            if not blankLine then
                tooltip:AddLine(" ")
                blankLine = true
            end
            AddTooltipRewardText(tooltip, format(BONUS_OBJECTIVE_EXPERIENCE_FORMAT, xp), 1, 1, 1)
        end

        if money and money > 0 then
            if not blankLine then
                tooltip:AddLine(" ")
                blankLine = true
            end
            AddTooltipMoneyText(tooltip, money)
        end
    end

    tooltip:Show()
end

-- Area POI activities are selected map pins, without a quest-log entry.
do
    local function SafeCall(func, ...)
        if type(func) ~= "function" then
            return false
        end
        return pcall(func, ...)
    end

    local widgetGetters = {
        TextWithState = "GetTextWithStateWidgetVisualizationInfo",
        TextWithSubtext = "GetTextWithSubtextWidgetVisualizationInfo",
        IconAndText = "GetIconAndTextWidgetVisualizationInfo",
        IconTextAndCurrencies = "GetIconTextAndCurrenciesWidgetVisualizationInfo",
        StatusBar = "GetStatusBarWidgetVisualizationInfo",
    }

    local activityTextFields = {"text", "subText", "barText"}
    local activityTicker

    local function StopActivityTicker()
        if activityTicker then
            activityTicker:Cancel()
            activityTicker = nil
        end
    end

    local function IsActivityWidgetShown(info)
        return type(info) == "table" and not IsSecretValue(info)
            and SafeNumber(info.shownState, nil) ~= 0 and SafeNumber(info.state, nil) ~= 0
    end

    -- Like Blizzard's widget container, reread hasTimer text once a second.
    -- Only touch the selected row. Its button may have returned to the pool.
    local function RefreshActivityTimers()
        local activity = QuestKing.trackedAreaPOI
        local timers = activity and activity.timers
        local button = timers and WatchButton:GetKeyedRaw("scenario", activity.key)
        if not button or not button.wasRequested then
            StopActivityTicker()
            return
        end
        if not button:IsVisible() then
            return
        end

        -- A widget can supply both text and subtext. Read it once for both.
        local widgetID, ok, info
        for i = 1, #timers do
            local timer = timers[i]
            if widgetID ~= timer.widgetID then
                widgetID = timer.widgetID
                ok, info = SafeCall(timer.getter, widgetID)
            end
            if ok then
                local text = IsActivityWidgetShown(info) and SafeBoolean(info.hasTimer, false)
                    and SafeString(info[timer.field], nil)
                if not text or text == "" then
                    -- Let the normal renderer remove or replace an expired timer.
                    StopActivityTicker()
                    QuestKing:QueueTrackerUpdate(false, false, "presentation")
                    return
                end
                if text ~= timer.text then
                    local line = timer.line
                    local height = line:GetStringHeight()
                    line:SetText(text)
                    timer.text = text
                    if line:GetStringHeight() ~= height then
                        QuestKing:QueueTrackerUpdate(false, false, "presentation")
                    end
                end
            end
        end
    end

    local function AddActivityWidget(button, activity, seen, kind, getter, widgetID)
        local ok, info = SafeCall(getter, widgetID)
        if not ok or not IsActivityWidgetShown(info) then
            return
        end

        local hasTimer = SafeBoolean(info.hasTimer, false)
        for _, field in ipairs(activityTextFields) do
            local text = SafeString(info[field], "")
            if text ~= "" and not seen[text] then
                seen[text] = true
                local line = button:AddLine(text, nil, 1, 1, 1)
                if hasTimer then
                    activity.timers = activity.timers or {}
                    tinsert(activity.timers, {
                        widgetID = widgetID, getter = getter, field = field, line = line, text = text,
                    })
                end
            end
        end
        if kind == "StatusBar" then
            local value = SafeNumber(info.barValue, nil)
            local maximum = SafeNumber(info.barMax, nil)
            if value and maximum and maximum > 0 then
                button:AddLine(format("%s / %s", value, maximum), nil, 1, 1, 1)
            end
        end
    end

    local function ReadActivityWidgets(button, activity, setID, seen)
        local manager = _G.C_UIWidgetManager
        if not manager or not IsSafeNumber(setID) then
            return
        end
        local ok, widgets = SafeCall(manager.GetAllWidgetsBySetID, setID)
        if not ok or type(widgets) ~= "table" then
            return
        end
        local types = _G.Enum and _G.Enum.UIWidgetVisualizationType or {}
        for _, widget in ipairs(widgets) do
            if type(widget) == "table" and IsSafeNumber(widget.widgetID) then
                for kind, getter in pairs(widgetGetters) do
                    if types[kind] ~= nil and widget.widgetType == types[kind] then
                        AddActivityWidget(button, activity, seen, kind, manager[getter], widget.widgetID)
                        break
                    end
                end
            end
        end
    end

    function QuestKing:UpdateTrackerAreaPOI()
        local super = _G.C_SuperTrack
        local pois = _G.C_AreaPoiInfo
        if not super or not pois then
            self.trackedAreaPOI = nil
            return StopActivityTicker()
        end
        local trackingOK, isTracking = SafeCall(super.IsSuperTrackingMapPin)
        if trackingOK and not isTracking then
            self.trackedAreaPOI = nil
            return StopActivityTicker()
        end
        local ok, pinType, pinID = SafeCall(super.GetSuperTrackedMapPin)
        local types = _G.Enum and _G.Enum.SuperTrackingMapPinType
        if not ok or not types or pinType ~= types.AreaPOI or not IsSafeNumber(pinID) or pinID <= 0 then
            self.trackedAreaPOI = nil
            return StopActivityTicker()
        end

        local cached = self.trackedAreaPOI
        local map = _G.WorldMapFrame
        local _, displayedMap = SafeCall(map and map.GetMapID, map)
        local maps = _G.C_Map
        local _, playerMap = SafeCall(maps and maps.GetBestMapForUnit, "player")
        local candidates = {displayedMap or false, playerMap or false, cached and cached.mapID or false}
        local info, mapID
        for _, candidate in ipairs(candidates) do
            if IsSafeNumber(candidate) then
                local infoOK, result = SafeCall(pois.GetAreaPOIInfo, candidate, pinID)
                if infoOK and type(result) == "table" and SafeString(result.name, "") ~= "" then
                    info, mapID = result, candidate
                    break
                end
            end
        end
        if not info then
            return StopActivityTicker()
        end
        local activity = {
            mapID = mapID, pinID = pinID, key = "area-poi:" .. tostring(pinID),
            tooltipWidgetSet = SafeNumber(info.tooltipWidgetSet, nil),
            iconWidgetSet = SafeNumber(info.iconWidgetSet, nil),
        }
        self.trackedAreaPOI = activity
        local header = WatchButton:GetKeyed("header", "area-poi")
        header.title:SetText("Activities")
        header.title:SetTextColor(unpack(opt_colors.SectionHeader))
        local button = WatchButton:GetKeyed("scenario", activity.key)
        button.mouseHandler = nil
        button.title:SetText(SafeString(info.name, "Activity"))
        button.title:SetTextColor(unpack(opt_colors.ScenarioStageTitle))
        local seen = {}
        local description = SafeString(info.description, "")
        if description ~= "" then
            seen[description] = true
            button:AddLine(description, nil, 1, 1, 1)
        end
        ReadActivityWidgets(button, activity, info.tooltipWidgetSet, seen)
        ReadActivityWidgets(button, activity, info.iconWidgetSet, seen)

        if not activity.timers then
            StopActivityTicker()
        elseif not activityTicker and C_Timer and type(C_Timer.NewTicker) == "function" then
            activityTicker = C_Timer.NewTicker(1, RefreshActivityTimers)
        end
    end

    function QuestKing:IsTrackedAreaPOIWidget(widget)
        local activity = self.trackedAreaPOI
        if not activity or type(widget) ~= "table" or IsSecretValue(widget) then
            return false
        end
        local button = WatchButton:GetKeyedRaw("scenario", activity.key)
        if not button or not button.wasRequested then
            return false
        end
        local setID = SafeNumber(widget.widgetSetID, nil)
        return setID ~= nil and (setID == activity.tooltipWidgetSet or setID == activity.iconWidgetSet)
    end
end
