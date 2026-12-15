local addonName, QuestKing = ...

local _G = _G
local C_AddOns = C_AddOns
local C_ContentTracking = C_ContentTracking
local C_QuestLog = C_QuestLog
local C_SuperTrack = C_SuperTrack
local Enum = Enum

local type = type
local tonumber = tonumber
local pcall = pcall

local WOW_PROJECT_ID = _G.WOW_PROJECT_ID
local WOW_PROJECT_MAINLINE = _G.WOW_PROJECT_MAINLINE
local WOW_PROJECT_CLASSIC = _G.WOW_PROJECT_CLASSIC
local WOW_PROJECT_BURNING_CRUSADE_CLASSIC = _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC
local WOW_PROJECT_WRATH_CLASSIC = _G.WOW_PROJECT_WRATH_CLASSIC
local WOW_PROJECT_CATACLYSM_CLASSIC = _G.WOW_PROJECT_CATACLYSM_CLASSIC
local WOW_PROJECT_MISTS_CLASSIC = _G.WOW_PROJECT_MISTS_CLASSIC

local opt = (QuestKing and QuestKing.options) or {}

local Compatibility = QuestKing.Compatibility or {}
QuestKing.Compatibility = Compatibility

local Compat = Compatibility.Common or {}
Compatibility.Common = Compat

local AddOnCompat = Compatibility.AddOns or {}
Compatibility.AddOns = AddOnCompat

local PetTrackerCompat = Compatibility.PetTracker or {}
Compatibility.PetTracker = PetTrackerCompat

local loaderFrame = nil
local petTrackerWatcher = nil
local petTrackerLoaded = false
local petTrackerEnabled = false
local autoCompleteEventQuests = Compat._autoCompleteEventQuests or {}

Compat._autoCompleteEventQuests = autoCompleteEventQuests

local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end

    local ok, a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t = pcall(func, ...)
    if ok then
        return true, a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t
    end

    return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end

local function IsSecretValue(value)
    if QuestKing and type(QuestKing.IsSecretValue) == "function" then
        local ok, result = pcall(QuestKing.IsSecretValue, value)
        if ok then
            return result and true or false
        end
    end

    if type(_G.issecretvalue) == "function" then
        local ok, result = pcall(_G.issecretvalue, value)
        if ok then
            return result and true or false
        end
    end

    return false
end

local function SafeNumber(value, fallback)
    if value == nil or IsSecretValue(value) then
        return fallback
    end

    if type(value) == "number" then
        return value
    end

    local ok, converted = pcall(tonumber, value)
    if ok and type(converted) == "number" and not IsSecretValue(converted) then
        return converted
    end

    return fallback
end

local function SafeBoolean(value, fallback)
    if value == nil or IsSecretValue(value) then
        return fallback
    end

    return value and true or false
end

local function IsInCombatLockdownSafe()
    if type(_G.InCombatLockdown) ~= "function" then
        return false
    end

    local ok, inCombat = SafeCall(_G.InCombatLockdown)
    return ok and SafeBoolean(inCombat, false) or false
end

local function GetProjectFlags()
    local isMainline = WOW_PROJECT_MAINLINE and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE or false
    local isClassicEra = WOW_PROJECT_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_CLASSIC or false
    local isTBCClassic = WOW_PROJECT_BURNING_CRUSADE_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC or false
    local isWrathClassic = WOW_PROJECT_WRATH_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_WRATH_CLASSIC or false
    local isCataclysmClassic = WOW_PROJECT_CATACLYSM_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_CATACLYSM_CLASSIC or false
    local isMistsClassic = WOW_PROJECT_MISTS_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC or false
    local isClassicFamily = isClassicEra or isTBCClassic or isWrathClassic or isCataclysmClassic or isMistsClassic

    return {
        projectID = WOW_PROJECT_ID,
        isMainline = isMainline,
        isClassicEra = isClassicEra,
        isTBCClassic = isTBCClassic,
        isWrathClassic = isWrathClassic,
        isCataclysmClassic = isCataclysmClassic,
        isMistsClassic = isMistsClassic,
        isClassicFamily = isClassicFamily,
    }
end

function Compat.GetProjectFlags()
    return GetProjectFlags()
end

function Compat.IsMainline()
    return GetProjectFlags().isMainline
end

function Compat.IsClassicEra()
    return GetProjectFlags().isClassicEra
end

function Compat.IsTBCClassic()
    return GetProjectFlags().isTBCClassic
end

function Compat.IsWrathClassic()
    return GetProjectFlags().isWrathClassic
end

function Compat.IsCataclysmClassic()
    return GetProjectFlags().isCataclysmClassic
end

function Compat.IsMistsClassic()
    return GetProjectFlags().isMistsClassic
end

function Compat.IsClassicFamily()
    return GetProjectFlags().isClassicFamily
end

function Compat.UsesQuestPopupDetails()
    return GetProjectFlags().isMainline
        or (_G.WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == _G.WOW_PROJECT_CAMELOT)
end

local function OpenQuestPopupDetails(questID)
    local questUtil = _G.QuestUtil
    if questUtil and type(questUtil.OpenQuestDetails) == "function" then
        local ok = SafeCall(questUtil.OpenQuestDetails, questID)
        if ok then
            return true
        end
    end

    if type(_G.QuestLogPopupDetailFrame_Show) == "function" then
        local ok = SafeCall(_G.QuestLogPopupDetailFrame_Show, questID)
        if ok then
            return true
        end
    end

    return false
end

local function OpenLegacyQuestMapDetails(questID, questLogIndex)
    if questLogIndex and type(_G.QuestObjectiveTracker_OpenQuestMap) == "function" then
        local ok = SafeCall(_G.QuestObjectiveTracker_OpenQuestMap, nil, questLogIndex)
        if ok then
            return true
        end
    end

    if type(_G.QuestMapFrame_OpenToQuestDetails) == "function" then
        local ok = SafeCall(_G.QuestMapFrame_OpenToQuestDetails, questID)
        if ok then
            return true
        end
    end

    return false
end

local function OpenClassicQuestLogFallback(questLogIndex)
    if questLogIndex and type(_G.SelectQuestLogEntry) == "function" then
        SafeCall(_G.SelectQuestLogEntry, questLogIndex)
    end

    local classicQuestLog = _G.ClassicQuestLog or _G.QuestLogFrame
    if classicQuestLog and type(classicQuestLog.IsVisible) == "function" and type(classicQuestLog.SetShown) == "function" then
        local ok, isVisible = SafeCall(classicQuestLog.IsVisible, classicQuestLog)
        if ok and isVisible and type(classicQuestLog.OnShow) == "function" then
            SafeCall(classicQuestLog.OnShow, classicQuestLog)
            return true
        end

        if ok and not isVisible then
            SafeCall(classicQuestLog.SetShown, classicQuestLog, true)
            return true
        end

        if ok then
            return true
        end
    end

    if type(_G.ToggleQuestLog) == "function" then
        local ok = SafeCall(_G.ToggleQuestLog)
        if ok then
            return true
        end
    end

    return false
end

function Compat.OpenQuestDetails(questID, questLogIndex)
    local safeQuestID = SafeNumber(questID, nil)
    local safeQuestLogIndex = SafeNumber(questLogIndex, nil)

    if not safeQuestID then
        return false
    end

    -- Retail / Midnight / Forever safety rule:
    -- Do not call QuestMapFrame_OpenToQuestDetails from QuestKing-owned clicks.
    -- That path calls WorldMapFrame:SetMapID(), refreshes Blizzard map pins, and
    -- causes MapCanvasPinMixin:CheckMouseButtonPassthrough() to call the protected
    -- SetPassThroughButtons() while the stack is addon-tainted. Use Blizzard's
    -- popup detail frame instead; it preserves quest detail access without forcing
    -- map-pin acquisition from an insecure click path.
    if Compat.UsesQuestPopupDetails() then
        if OpenQuestPopupDetails(safeQuestID) then
            return true
        end

        return OpenClassicQuestLogFallback(safeQuestLogIndex)
    end

    if IsInCombatLockdownSafe() then
        return OpenClassicQuestLogFallback(safeQuestLogIndex)
    end

    if OpenLegacyQuestMapDetails(safeQuestID, safeQuestLogIndex) then
        return true
    end

    if OpenQuestPopupDetails(safeQuestID) then
        return true
    end

    return OpenClassicQuestLogFallback(safeQuestLogIndex)
end

function AddOnCompat.IsAddOnLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loadedOrLoading, loaded = SafeCall(C_AddOns.IsAddOnLoaded, name)
        if ok then
            if loaded ~= nil then
                return loaded and true or false, loadedOrLoading and true or false
            end

            return loadedOrLoading and true or false, loadedOrLoading and true or false
        end
    end

    if type(_G.IsAddOnLoaded) == "function" then
        local ok, loadedOrLoading, loaded = SafeCall(_G.IsAddOnLoaded, name)
        if ok then
            if loaded ~= nil then
                return loaded and true or false, loadedOrLoading and true or false
            end

            return loadedOrLoading and true or false, loadedOrLoading and true or false
        end
    end

    return false, false
end

function AddOnCompat.IsAddOnLoadOnDemand(name)
    if C_AddOns and C_AddOns.IsAddOnLoadOnDemand then
        local ok, loadOnDemand = SafeCall(C_AddOns.IsAddOnLoadOnDemand, name)
        if ok then
            return loadOnDemand and true or false
        end
    end

    if type(_G.IsAddOnLoadOnDemand) == "function" then
        local ok, loadOnDemand = SafeCall(_G.IsAddOnLoadOnDemand, name)
        if ok then
            return loadOnDemand and true or false
        end
    end

    return false
end

function AddOnCompat.IsAddOnLoadable(name)
    if C_AddOns and C_AddOns.IsAddOnLoadable then
        local ok, loadable, reason = SafeCall(C_AddOns.IsAddOnLoadable, name)
        if ok then
            return loadable and true or false, reason
        end
    end

    local loaded = AddOnCompat.IsAddOnLoaded(name)
    if loaded then
        return true, nil
    end

    if AddOnCompat.IsAddOnLoadOnDemand(name) then
        return true, nil
    end

    return false, nil
end

function AddOnCompat.LoadAddOn(name)
    if C_AddOns and C_AddOns.LoadAddOn then
        local ok, loaded, reason = SafeCall(C_AddOns.LoadAddOn, name)
        if ok then
            return loaded and true or false, reason
        end
    end

    if type(_G.LoadAddOn) == "function" then
        local ok, loaded, reason = SafeCall(_G.LoadAddOn, name)
        if ok then
            return loaded and true or false, reason
        end
    end

    return false, nil
end

function Compat.GetQuestLogIndexByQuestID(questID)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
        local ok, index = SafeCall(C_QuestLog.GetLogIndexForQuestID, questID)
        if ok and type(index) == "number" and index > 0 then
            return index
        end
    end

    if type(_G.GetQuestLogIndexByID) == "function" then
        local ok, index = SafeCall(_G.GetQuestLogIndexByID, questID)
        if ok and type(index) == "number" and index > 0 then
            return index
        end
    end

    return nil
end

function Compat.GetQuestLogIndexByID(questID)
    return Compat.GetQuestLogIndexByQuestID(questID)
end

function Compat.GetQuestIDForLogIndex(questLogIndex)
    return Compat.GetQuestIDByLogIndex(questLogIndex)
end

function Compat.GetQuestIDByLogIndex(questLogIndex)
    questLogIndex = SafeNumber(questLogIndex, nil)
    if not questLogIndex or questLogIndex <= 0 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetQuestIDForLogIndex then
        local ok, questID = SafeCall(C_QuestLog.GetQuestIDForLogIndex, questLogIndex)
        if ok and type(questID) == "number" and questID > 0 then
            return questID
        end
    end

    if C_QuestLog and C_QuestLog.GetInfo then
        local ok, info = SafeCall(C_QuestLog.GetInfo, questLogIndex)
        if ok and type(info) == "table" and type(info.questID) == "number" and info.questID > 0 then
            return info.questID
        end
    end

    if type(_G.GetQuestLogTitle) == "function" then
        local ok, _, _, _, _, _, _, _, questID = SafeCall(_G.GetQuestLogTitle, questLogIndex)
        if ok and type(questID) == "number" and questID > 0 then
            return questID
        end
    end

    return nil
end

function Compat.GetQuestInfo(questLogIndex)
    questLogIndex = SafeNumber(questLogIndex, nil)
    if not questLogIndex or questLogIndex <= 0 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetInfo then
        local ok, info = SafeCall(C_QuestLog.GetInfo, questLogIndex)
        if ok and type(info) == "table" then
            return info
        end
    end

    if type(_G.GetQuestLogTitle) == "function" then
        local ok, title, level, suggestedGroup, isHeader, isCollapsed, isComplete, frequency, questID, startEvent,
            displayQuestID, isOnMap, hasLocalPOI, isTask, isBounty, isStory, isHidden, isScaling,
            isLegionInvasion, isSequenced, campaignID = SafeCall(_G.GetQuestLogTitle, questLogIndex)
        if ok and title then
            return {
                title = title,
                level = level,
                suggestedGroup = suggestedGroup,
                isHeader = isHeader and true or false,
                isCollapsed = isCollapsed and true or false,
                isComplete = isComplete,
                frequency = frequency,
                questID = questID,
                startEvent = startEvent and true or false,
                displayQuestID = displayQuestID,
                isOnMap = isOnMap and true or false,
                hasLocalPOI = hasLocalPOI and true or false,
                isTask = isTask and true or false,
                isBounty = isBounty and true or false,
                isStory = isStory and true or false,
                isHidden = isHidden and true or false,
                isScaling = isScaling and true or false,
                isLegionInvasion = isLegionInvasion and true or false,
                isSequenced = isSequenced and true or false,
                campaignID = campaignID,
            }
        end
    end

    return nil
end

function Compat.GetIndexedQuestObjectives(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0
        or type(_G.GetNumQuestLeaderBoards) ~= "function"
        or type(_G.GetQuestLogLeaderBoard) ~= "function" then
        return nil
    end

    questLogIndex = SafeNumber(questLogIndex, nil)
    if not questLogIndex or questLogIndex <= 0
        or Compat.GetQuestIDByLogIndex(questLogIndex) ~= questID then
        questLogIndex = Compat.GetQuestLogIndexByQuestID(questID)
    end
    if not questLogIndex or questLogIndex <= 0 then
        return nil
    end

    if type(QuestKing.RecordPerformanceMetric) == "function" then
        QuestKing:RecordPerformanceMetric("objectiveIndexedReadCount", 1)
    end

    local ok, count = SafeCall(_G.GetNumQuestLeaderBoards, questLogIndex)
    count = SafeNumber(count, nil)
    if not ok or not count or count < 0 then
        return nil
    end

    local objectives = {}
    for objectiveIndex = 1, count do
        local readOK, text, objectiveType, finished = SafeCall(
            _G.GetQuestLogLeaderBoard, objectiveIndex, questLogIndex
        )
        if not readOK then
            return nil
        end
        if type(text) == "string" and not IsSecretValue(text) then
            objectives[#objectives + 1] = {
                text = text,
                type = objectiveType,
                finished = SafeBoolean(finished, false),
            }
        end
    end

    return objectives
end

function Compat.GetAutoQuestPopupType(questID)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0 then
        return nil
    end

    if type(_G.GetNumAutoQuestPopUps) ~= "function"
        or type(_G.GetAutoQuestPopUp) ~= "function" then
        return nil
    end

    local ok, count = SafeCall(_G.GetNumAutoQuestPopUps)
    count = ok and SafeNumber(count, 0) or 0
    if not count or count <= 0 then
        return nil
    end

    local matchedType = nil

    for index = 1, count do
        local popupOK, popupQuestID, popupType = SafeCall(_G.GetAutoQuestPopUp, index)
        popupQuestID = popupOK and SafeNumber(popupQuestID, nil) or nil

        if popupQuestID == questID and type(popupType) == "string" then
            if popupType == "COMPLETE" then
                return popupType
            end

            matchedType = matchedType or popupType
        end
    end

    return matchedType
end

function Compat.MarkQuestAutoComplete(questID)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0 then
        return false
    end

    autoCompleteEventQuests[questID] = true
    return true
end

function Compat.ClearQuestAutoComplete(questID)
    questID = SafeNumber(questID, nil)
    if not questID or questID <= 0 then
        return false
    end

    autoCompleteEventQuests[questID] = nil
    return true
end

function Compat.IsQuestAutoCompleteEventMarked(questID)
    questID = SafeNumber(questID, nil)
    return questID and autoCompleteEventQuests[questID] == true or false
end

function Compat.IsQuestAutoComplete(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)

    if questID and autoCompleteEventQuests[questID] then
        return true
    end

    if (not questLogIndex or questLogIndex <= 0) and questID then
        questLogIndex = Compat.GetQuestLogIndexByQuestID(questID)
    end

    if questLogIndex and questLogIndex > 0 then
        local info = Compat.GetQuestInfo(questLogIndex)
        if type(info) == "table" and SafeBoolean(info.isAutoComplete, false) then
            return true
        end

        if type(_G.GetQuestLogIsAutoComplete) == "function" then
            local ok, isAutoComplete = SafeCall(_G.GetQuestLogIsAutoComplete, questLogIndex)
            if ok and SafeBoolean(isAutoComplete, false) then
                return true
            end
        end
    end

    if questID and C_QuestLog and type(C_QuestLog.IsAutoComplete) == "function" then
        local ok, isAutoComplete = SafeCall(C_QuestLog.IsAutoComplete, questID)
        if ok and SafeBoolean(isAutoComplete, false) then
            return true
        end
    end

    return false
end

function Compat.IsQuestComplete(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)

    if questID and C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
        local ok, isComplete = SafeCall(C_QuestLog.IsComplete, questID)
        if ok and SafeBoolean(isComplete, false) then
            return true
        end
    end

    if (not questLogIndex or questLogIndex <= 0) and questID then
        questLogIndex = Compat.GetQuestLogIndexByQuestID(questID)
    end

    if questLogIndex and questLogIndex > 0 then
        if type(_G.GetQuestLogIsComplete) == "function" then
            local ok, isComplete = SafeCall(_G.GetQuestLogIsComplete, questLogIndex)
            if ok and (isComplete == true or isComplete == 1) then
                return true
            end
        end

        local info = Compat.GetQuestInfo(questLogIndex)
        if type(info) == "table" and (info.isComplete == true or info.isComplete == 1) then
            return true
        end
    end

    return false
end

function Compat.CanCompleteQuestRemotely(questID, questLogIndex, isComplete)
    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)

    if not questID or questID <= 0 then
        return false
    end

    if Compat.GetAutoQuestPopupType(questID) == "COMPLETE" then
        return true
    end

    if autoCompleteEventQuests[questID] then
        return true
    end

    if not Compat.IsQuestAutoComplete(questID, questLogIndex) then
        return false
    end

    if isComplete ~= nil and not IsSecretValue(isComplete) then
        return isComplete == true or isComplete == 1
    end

    return Compat.IsQuestComplete(questID, questLogIndex)
end

function Compat.ShowQuestComplete(questID, questLogIndex)
    if type(_G.ShowQuestComplete) ~= "function" then
        return false
    end

    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)

    if (not questLogIndex or questLogIndex <= 0) and questID then
        questLogIndex = Compat.GetQuestLogIndexByQuestID(questID)
    end

    if questID and C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" then
        SafeCall(C_QuestLog.SetSelectedQuest, questID)
    end

    if questLogIndex and type(_G.SelectQuestLogEntry) == "function" then
        SafeCall(_G.SelectQuestLogEntry, questLogIndex)
    end

    if GetProjectFlags().isMainline then
        if not questID or questID <= 0 then
            return false
        end

        local ok = SafeCall(_G.ShowQuestComplete, questID)
        return ok and true or false
    end

    if not questLogIndex or questLogIndex <= 0 then
        return false
    end

    local ok = SafeCall(_G.ShowQuestComplete, questLogIndex)
    return ok and true or false
end

function Compat.IsQuestWatched(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    if questID and questID > 0 and C_QuestLog and C_QuestLog.GetQuestWatchType then
        local ok, watchType = SafeCall(C_QuestLog.GetQuestWatchType, questID)
        if ok then
            return watchType ~= nil
        end
    end

    questLogIndex = SafeNumber(questLogIndex, nil) or Compat.GetQuestLogIndexByQuestID(questID)
    if questLogIndex and type(_G.IsQuestWatched) == "function" then
        local ok, watched = SafeCall(_G.IsQuestWatched, questLogIndex)
        if ok then
            return watched and true or false
        end
    end

    return false
end

local function SyncLegacyQuestWatch(questID, isWatched)
    local flags = GetProjectFlags()
    if not flags.isClassicEra and not flags.isTBCClassic then
        return
    end

    local watches = _G.QUEST_WATCH_LIST
    local noExpire = SafeNumber(_G.QUEST_WATCH_NO_EXPIRE, nil)
    if not questID or questID <= 0 or type(watches) ~= "table" or not noExpire then
        return
    end

    if Compat.IsQuestWatched(questID) ~= isWatched then
        return
    end

    -- Era and BCC keep watch permanence in this separate UI-owned list.
    -- A bare AddQuestWatch leaves no permanent entry, so objective progress
    -- can create a temporary auto-watch that later removes the native watch.
    local found = false
    for index = #watches, 1, -1 do
        local watch = watches[index]
        if type(watch) == "table" and watch.id == questID then
            if isWatched and not found then
                watch.timer = noExpire
                found = true
            else
                table.remove(watches, index)
            end
        end
    end

    if isWatched and not found then
        watches[#watches + 1] = { id = questID, timer = noExpire }
    end
end

function Compat.AddQuestWatch(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)
    if not questID and questLogIndex then
        questID = Compat.GetQuestIDByLogIndex(questLogIndex)
    end

    if questID and questID > 0 and C_QuestLog and C_QuestLog.AddQuestWatch then
        local ok, wasWatched = SafeCall(C_QuestLog.AddQuestWatch, questID)
        if ok then
            if wasWatched ~= false then
                SyncLegacyQuestWatch(questID, true)
            end
            return wasWatched ~= false
        end
    end

    questLogIndex = SafeNumber(questLogIndex, nil) or Compat.GetQuestLogIndexByQuestID(questID)
    if questLogIndex and type(_G.AddQuestWatch) == "function" then
        local ok = SafeCall(_G.AddQuestWatch, questLogIndex)
        if ok then
            SyncLegacyQuestWatch(questID, true)
        end
        return ok and true or false
    end

    return false
end

function Compat.RemoveQuestWatch(questID, questLogIndex)
    questID = SafeNumber(questID, nil)
    questLogIndex = SafeNumber(questLogIndex, nil)
    if not questID and questLogIndex then
        questID = Compat.GetQuestIDByLogIndex(questLogIndex)
    end

    if questID and questID > 0 and C_QuestLog and C_QuestLog.RemoveQuestWatch then
        local ok, wasRemoved = SafeCall(C_QuestLog.RemoveQuestWatch, questID)
        if ok then
            if wasRemoved ~= false then
                SyncLegacyQuestWatch(questID, false)
            end
            return wasRemoved ~= false
        end
    end

    questLogIndex = SafeNumber(questLogIndex, nil) or Compat.GetQuestLogIndexByQuestID(questID)
    if questLogIndex and type(_G.RemoveQuestWatch) == "function" then
        local ok = SafeCall(_G.RemoveQuestWatch, questLogIndex)
        if ok then
            SyncLegacyQuestWatch(questID, false)
        end
        return ok and true or false
    end

    return false
end

function Compat.GetNumQuestWatches()
    if C_QuestLog and C_QuestLog.GetNumQuestWatches then
        local ok, count = SafeCall(C_QuestLog.GetNumQuestWatches)
        if ok then
            return SafeNumber(count, 0) or 0
        end
    end

    if type(_G.GetNumQuestWatches) == "function" then
        local ok, count = SafeCall(_G.GetNumQuestWatches)
        if ok then
            return SafeNumber(count, 0) or 0
        end
    end

    return 0
end

function Compat.GetQuestIDForWatchIndex(watchIndex)
    watchIndex = SafeNumber(watchIndex, nil)
    if not watchIndex or watchIndex <= 0 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetQuestIDForQuestWatchIndex then
        local ok, questID = SafeCall(C_QuestLog.GetQuestIDForQuestWatchIndex, watchIndex)
        if ok and type(questID) == "number" and questID > 0 then
            return questID
        end
    end

    if type(_G.GetQuestIndexForWatch) == "function" then
        local ok, questLogIndex = SafeCall(_G.GetQuestIndexForWatch, watchIndex)
        if ok and type(questLogIndex) == "number" and questLogIndex > 0 then
            return Compat.GetQuestIDByLogIndex(questLogIndex)
        end
    end

    return nil
end

function Compat.GetSuperTrackedQuestID()
    if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
        local ok, questID = SafeCall(C_SuperTrack.GetSuperTrackedQuestID)
        if ok and type(questID) == "number" then
            return questID
        end
    end

    if type(_G.GetSuperTrackedQuestID) == "function" then
        local ok, questID = SafeCall(_G.GetSuperTrackedQuestID)
        if ok and type(questID) == "number" then
            return questID
        end
    end

    return 0
end

function Compat.SetSuperTrackedQuestID(questID)
    questID = SafeNumber(questID, 0) or 0

    if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
        local ok = SafeCall(C_SuperTrack.SetSuperTrackedQuestID, questID)
        return ok and true or false
    end

    if type(_G.SetSuperTrackedQuestID) == "function" then
        local ok = SafeCall(_G.SetSuperTrackedQuestID, questID)
        return ok and true or false
    end

    return false
end

function Compat.GetTrackedAchievementIDs()
    local trackedIDs = {}
    local seen = {}

    local function AddID(id)
        if type(id) == "number" and id > 0 and not seen[id] then
            seen[id] = true
            trackedIDs[#trackedIDs + 1] = id
        end
    end

    if C_ContentTracking and Enum and Enum.ContentTrackingType and Enum.ContentTrackingType.Achievement and C_ContentTracking.GetTrackedIDs then
        local ok, ids = SafeCall(C_ContentTracking.GetTrackedIDs, Enum.ContentTrackingType.Achievement)
        if ok and type(ids) == "table" then
            for index = 1, #ids do
                AddID(ids[index])
            end
        end
    end

    if type(_G.GetNumTrackedAchievements) == "function" and type(_G.GetTrackedAchievement) == "function" then
        local ok, count = SafeCall(_G.GetNumTrackedAchievements)
        count = ok and (SafeNumber(count, 0) or 0) or 0

        for index = 1, count do
            local okID, achievementID = SafeCall(_G.GetTrackedAchievement, index)
            if okID then
                AddID(achievementID)
            end
        end
    end

    return trackedIDs
end

function PetTrackerCompat.IsLoaded()
    return petTrackerLoaded and true or false
end

function PetTrackerCompat.IsEnabled()
    return petTrackerEnabled and true or false
end

function PetTrackerCompat.SetupPetTrackerCompatibility()
    petTrackerLoaded = AddOnCompat.IsAddOnLoaded("PetTracker")
    petTrackerEnabled = petTrackerLoaded

    -- The dedicated adapter creates its own PetTracker.Tracker instance under
    -- a QuestKing-owned section. QuestKing never reparents, restacks, hides,
    -- or mutates PetTracker's Blizzard Objective Tracker module. PetTracker's
    -- own Zone Tracker option is the single visibility control; the obsolete
    -- QuestKing compatibility value is intentionally ignored.
    local adapter = QuestKing and QuestKing.PetTrackerAdapter
    if type(adapter) == "table" and type(adapter.Refresh) == "function" then
        pcall(adapter.Refresh, adapter)
    end

    if QuestKing and type(QuestKing.RequestBlizzardTrackerVisualRefresh) == "function" then
        QuestKing:RequestBlizzardTrackerVisualRefresh()
    end

    return petTrackerEnabled
end

function PetTrackerCompat.RefreshPetTrackerCompatibility()
    return PetTrackerCompat.SetupPetTrackerCompatibility()
end

local function TrySetupPetTrackerCompatibility()
    PetTrackerCompat.RefreshPetTrackerCompatibility()
end

loaderFrame = CreateFrame("Frame")
loaderFrame:RegisterEvent("ADDON_LOADED")
loaderFrame:RegisterEvent("PLAYER_LOGIN")
loaderFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= "PetTracker" then
            return
        end

        petTrackerLoaded = true
        TrySetupPetTrackerCompatibility()
        self:UnregisterEvent("ADDON_LOADED")
        return
    end

    petTrackerLoaded = AddOnCompat.IsAddOnLoaded("PetTracker")
    TrySetupPetTrackerCompatibility()
    self:UnregisterEvent("PLAYER_LOGIN")

    if petTrackerLoaded then
        self:UnregisterEvent("ADDON_LOADED")
    end
end)

petTrackerWatcher = loaderFrame
PetTrackerCompat.LoaderFrame = petTrackerWatcher

QuestKing.IsMainline = Compat.IsMainline
QuestKing.IsClassicEra = Compat.IsClassicEra
QuestKing.IsTBCClassic = Compat.IsTBCClassic
QuestKing.IsWrathClassic = Compat.IsWrathClassic
QuestKing.IsCataclysmClassic = Compat.IsCataclysmClassic
QuestKing.IsMistsClassic = Compat.IsMistsClassic
QuestKing.IsClassicFamily = Compat.IsClassicFamily

QuestKing.GetQuestLogIndexByQuestIDCompat = Compat.GetQuestLogIndexByQuestID
QuestKing.GetQuestIDByLogIndexCompat = Compat.GetQuestIDByLogIndex
QuestKing.IsQuestWatchedCompat = Compat.IsQuestWatched
QuestKing.AddQuestWatchCompat = Compat.AddQuestWatch
QuestKing.RemoveQuestWatchCompat = Compat.RemoveQuestWatch
QuestKing.GetQuestIDForWatchIndexCompat = Compat.GetQuestIDForWatchIndex
QuestKing.GetSuperTrackedQuestIDCompat = Compat.GetSuperTrackedQuestID
QuestKing.SetSuperTrackedQuestIDCompat = Compat.SetSuperTrackedQuestID
