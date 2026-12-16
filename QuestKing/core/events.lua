local addonName, QuestKing = ...

local EventsFrame = CreateFrame("Frame")
local Events = {}

QuestKing.EventsFrame = EventsFrame
QuestKing.Events = Events

local _G = _G
local C_CVar = C_CVar
local C_QuestLog = C_QuestLog
local C_SuperTrack = C_SuperTrack
local C_TaskQuest = C_TaskQuest
local C_Timer = C_Timer
local Enum = Enum
local SOUNDKIT = SOUNDKIT

local pairs = pairs
local pcall = pcall
local select = select
local type = type
local tonumber = tonumber
local strfind = string.find

local CommonCompat = QuestKing.Compatibility and QuestKing.Compatibility.Common or {}
local WOW_PROJECT_ID = _G.WOW_PROJECT_ID
local WOW_PROJECT_MAINLINE = _G.WOW_PROJECT_MAINLINE
local IS_MAINLINE = WOW_PROJECT_MAINLINE and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE or false
local worldReadinessGeneration = 0

local WORLD_READINESS_RETRY_DELAYS = {
    0.20,
    0.75,
}

local QUEST_PERFORMANCE_EVENTS = {
    QUEST_ACCEPTED = true,
    QUEST_AUTOCOMPLETE = true,
    QUEST_COMPLETE = true,
    QUEST_DATA_LOAD_RESULT = true,
    QUEST_FINISHED = true,
    QUEST_LOG_UPDATE = true,
    QUEST_POI_UPDATE = true,
    QUEST_REMOVED = true,
    QUEST_TURNED_IN = true,
    QUEST_WATCH_LIST_CHANGED = true,
    QUEST_WATCH_UPDATE = true,
    UNIT_QUEST_LOG_CHANGED = true,
}

local PLAYER_RECOVERY_EVENTS = {
    PLAYER_ALIVE = true,
    PLAYER_DEAD = true,
    PLAYER_UNGHOST = true,
}

local issecretvalue = _G.issecretvalue

local function IsSecretValue(value)
    if type(issecretvalue) == "function" then
        local ok, result = pcall(issecretvalue, value)
        if ok then
            return result and true or false
        end
    end

    return false
end

local function IsExpectedSecretValueError(errorValue)
    if IsSecretValue(errorValue) then
        return true
    end

    if type(errorValue) ~= "string" then
        return false
    end

    return strfind(errorValue, "secret ", 1, true) ~= nil
        or strfind(errorValue, "secret-", 1, true) ~= nil
        or strfind(errorValue, "secret value", 1, true) ~= nil
end

local function ReportErrorSafe(errorValue)
    if IsExpectedSecretValueError(errorValue) then
        return
    end

    if type(_G.geterrorhandler) ~= "function" then
        return
    end

    local ok, handler = pcall(_G.geterrorhandler)
    if ok and type(handler) == "function" then
        pcall(handler, errorValue)
    end
end

local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end

    local ok, a, b, c, d, e, f, g, h, i, j = pcall(func, ...)
    if ok then
        return true, a, b, c, d, e, f, g, h, i, j
    end

    if QuestKing.Performance and QuestKing.Performance.enabled then
        QuestKing:RecordPerformanceFailure(QuestKing.Performance.activeQuestEvent or "event call")
    end
    ReportErrorSafe(a)

    return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end

local function SafeCallMethod(target, method, ...)
    if type(target) ~= "table" then
        return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end

    local func = target[method]
    if type(func) ~= "function" then
        return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end

    return SafeCall(func, target, ...)
end

local function RegisterEventSafe(frame, eventName)
    if not frame or type(eventName) ~= "string" or eventName == "" then
        return false
    end

    local ok = pcall(frame.RegisterEvent, frame, eventName)
    return ok and true or false
end

local function PlaySoundSafe(soundKitID, legacyFallback)
    if type(_G.PlaySound) ~= "function" then
        return
    end

    if soundKitID then
        pcall(_G.PlaySound, soundKitID)
        return
    end

    if legacyFallback then
        pcall(_G.PlaySound, legacyFallback)
    end
end

local function GetCVarBoolCompat(name)
    if type(name) ~= "string" or name == "" then
        return false
    end

    if C_CVar and C_CVar.GetCVarBool then
        local ok, value = SafeCall(C_CVar.GetCVarBool, name)
        if ok then
            return value and true or false
        end
    end

    if type(_G.GetCVar) == "function" then
        local ok, value = SafeCall(_G.GetCVar, name)
        if ok then
            return value == "1"
        end
    end

    return false
end

local function GetNumQuestWatchesCompat()
    if type(CommonCompat.GetNumQuestWatches) == "function" then
        local count = CommonCompat.GetNumQuestWatches()
        return tonumber(count) or 0
    end

    if C_QuestLog and C_QuestLog.GetNumQuestWatches then
        local ok, count = SafeCall(C_QuestLog.GetNumQuestWatches)
        if ok then
            return tonumber(count) or 0
        end
    end

    if type(_G.GetNumQuestWatches) == "function" then
        local ok, count = SafeCall(_G.GetNumQuestWatches)
        if ok then
            return tonumber(count) or 0
        end
    end

    return 0
end

local function GetMaxQuestWatchesCompat()
    return (type(_G.MAX_WATCHABLE_QUESTS) == "number" and _G.MAX_WATCHABLE_QUESTS > 0) and _G.MAX_WATCHABLE_QUESTS or 25
end

local function GetQuestLogIndexByIDCompat(questID)
    if type(CommonCompat.GetQuestLogIndexByQuestID) == "function" then
        return CommonCompat.GetQuestLogIndexByQuestID(questID)
    end

    if type(questID) ~= "number" or questID <= 0 then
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

local function GetQuestIDFromQuestLogIndexCompat(questLogIndex)
    if type(CommonCompat.GetQuestIDByLogIndex) == "function" then
        return CommonCompat.GetQuestIDByLogIndex(questLogIndex)
    end

    if type(questLogIndex) ~= "number" or questLogIndex <= 0 then
        return nil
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

local function GetQuestIDForWatchIndexCompat(watchIndex)
    if type(CommonCompat.GetQuestIDForWatchIndex) == "function" then
        return CommonCompat.GetQuestIDForWatchIndex(watchIndex)
    end

    if type(watchIndex) ~= "number" or watchIndex <= 0 then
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
            return GetQuestIDFromQuestLogIndexCompat(questLogIndex)
        end
    end

    return nil
end

local function IsQuestWatchedCompat(questID, questLogIndex)
    if type(CommonCompat.IsQuestWatched) == "function" and questID then
        return CommonCompat.IsQuestWatched(questID, questLogIndex) and true or false
    end

    if type(questID) == "number" and C_QuestLog and C_QuestLog.GetQuestWatchType then
        local ok, watchType = SafeCall(C_QuestLog.GetQuestWatchType, questID)
        if ok then
            return watchType ~= nil
        end
    end

    if type(questLogIndex) == "number" and type(_G.IsQuestWatched) == "function" then
        local ok, watched = SafeCall(_G.IsQuestWatched, questLogIndex)
        if ok then
            return watched and true or false
        end
    end

    return false
end

local function AddQuestWatchCompat(questLogIndex, questID)
    if type(CommonCompat.AddQuestWatch) == "function" and questID then
        return CommonCompat.AddQuestWatch(questID, questLogIndex) and true or false
    end

    if type(questID) ~= "number" or questID <= 0 then
        questID = GetQuestIDFromQuestLogIndexCompat(questLogIndex)
    end

    if type(questID) == "number" and C_QuestLog and C_QuestLog.AddQuestWatch then
        local ok, wasWatched = SafeCall(C_QuestLog.AddQuestWatch, questID)
        if ok then
            return wasWatched ~= false
        end
    end

    if type(questLogIndex) == "number" and questLogIndex > 0 and type(_G.AddQuestWatch) == "function" then
        local ok = SafeCall(_G.AddQuestWatch, questLogIndex)
        return ok and true or false
    end

    return false
end

local function RemoveQuestWatchCompat(questLogIndex, questID)
    if type(CommonCompat.RemoveQuestWatch) == "function" and questID then
        return CommonCompat.RemoveQuestWatch(questID, questLogIndex) and true or false
    end

    if type(questID) ~= "number" or questID <= 0 then
        questID = GetQuestIDFromQuestLogIndexCompat(questLogIndex)
    end

    if type(questID) == "number" and C_QuestLog and C_QuestLog.RemoveQuestWatch then
        local ok = SafeCall(C_QuestLog.RemoveQuestWatch, questID)
        return ok and true or false
    end

    if type(questLogIndex) == "number" and questLogIndex > 0 and type(_G.RemoveQuestWatch) == "function" then
        local ok = SafeCall(_G.RemoveQuestWatch, questLogIndex)
        return ok and true or false
    end

    return false
end

local function GetSuperTrackedQuestIDCompat()
    if type(CommonCompat.GetSuperTrackedQuestID) == "function" then
        local questID = CommonCompat.GetSuperTrackedQuestID()
        return tonumber(questID) or 0
    end

    if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
        local ok, questID = SafeCall(C_SuperTrack.GetSuperTrackedQuestID)
        if ok then
            return tonumber(questID) or 0
        end
    end

    if type(_G.GetSuperTrackedQuestID) == "function" then
        local ok, questID = SafeCall(_G.GetSuperTrackedQuestID)
        if ok then
            return tonumber(questID) or 0
        end
    end

    return 0
end

local function IsTaskQuestCompat(questID)
    if type(questID) ~= "number" or questID <= 0 then
        return false
    end

    if C_QuestLog and C_QuestLog.IsQuestTask then
        local ok, isTask = SafeCall(C_QuestLog.IsQuestTask, questID)
        if ok then
            return isTask and true or false
        end
    end

    if C_TaskQuest and C_TaskQuest.IsActive then
        local ok, isTask = SafeCall(C_TaskQuest.IsActive, questID)
        if ok then
            return isTask and true or false
        end
    end

    if type(_G.IsQuestTask) == "function" then
        local ok, isTask = SafeCall(_G.IsQuestTask, questID)
        if ok then
            return isTask and true or false
        end
    end

    return false
end

local function IsPreyQuestCompat(questID)
    if type(questID) ~= "number" or questID <= 0 then
        return false
    end

    if C_QuestLog and C_QuestLog.GetActivePreyQuest then
        local ok, activeQuestID = SafeCall(C_QuestLog.GetActivePreyQuest)
        if ok and activeQuestID == questID then
            return true
        end
    end

    return false
end

local function NormalizeQuestAcceptedPayload(...)
    local arg1 = select(1, ...)
    local arg2 = select(2, ...)

    if type(arg2) == "number" and arg2 > 0 then
        local questLogIndex = type(arg1) == "number" and arg1 or nil
        local questID = arg2

        if type(questLogIndex) ~= "number" or questLogIndex <= 0 then
            questLogIndex = GetQuestLogIndexByIDCompat(questID)
        end

        return questLogIndex, questID
    end

    if type(arg1) ~= "number" or arg1 <= 0 then
        return nil, nil
    end

    if IS_MAINLINE then
        return GetQuestLogIndexByIDCompat(arg1), arg1
    end

    local questIDFromIndex = GetQuestIDFromQuestLogIndexCompat(arg1)
    if type(questIDFromIndex) == "number" and questIDFromIndex > 0 then
        return arg1, questIDFromIndex
    end

    local questLogIndexFromID = GetQuestLogIndexByIDCompat(arg1)
    if type(questLogIndexFromID) == "number" and questLogIndexFromID > 0 then
        return questLogIndexFromID, arg1
    end

    return arg1, nil
end

local function UpdateTracker(forceBuild, reason)
    if not SafeCallMethod(
        QuestKing,
        "RequestTrackerUpdate",
        forceBuild and true or false,
        reason,
        false
    ) then
        if not SafeCallMethod(
            QuestKing,
            "QueueTrackerUpdate",
            forceBuild and true or false,
            false,
            reason
        ) then
            SafeCallMethod(QuestKing, "UpdateTracker", forceBuild and true or false, false, reason)
        end
    end
end

local function QueueQuestStateRefresh()
    UpdateTracker(false, "questevent")
end

local function QueueWorldReadinessRecovery()
    worldReadinessGeneration = worldReadinessGeneration + 1
    local generation = worldReadinessGeneration

    if not (C_Timer and C_Timer.After) then
        return
    end

    for index = 1, #WORLD_READINESS_RETRY_DELAYS do
        local delay = WORLD_READINESS_RETRY_DELAYS[index]
        C_Timer.After(delay, function()
            if generation ~= worldReadinessGeneration then
                return
            end

            -- Blizzard can restore the tracked-achievement list after the
            -- first 50 ms settle just as it can restore quest watches late.
            -- Keep this resync independent of the current display mode and
            -- quest content so a healthy quest cache cannot mask it.
            SafeCallMethod(QuestKing, "QueueAchievementTrackerRefresh", true)

            local perChar = _G.QuestKingDBPerChar or {}
            local displayMode = perChar.displayMode or "combined"
            if displayMode ~= "combined" and displayMode ~= "quests" then
                return
            end

            if QuestKing.trackerQuestHasContent == true
                or (tonumber(QuestKing.trackerQuestPopulationCount) or 0) > 0 then
                return
            end

            UpdateTracker(true, "world")
        end)
    end
end

local function UpdateTrackerAndQueueQuestStateRefresh()
    QueueQuestStateRefresh()
end

local function TryAutoWatchQuest(questLogIndex, questID, didRetry)
    if not GetCVarBoolCompat("autoQuestWatch") then
        return false
    end

    if (type(questID) ~= "number" or questID <= 0) and type(questLogIndex) == "number" then
        questID = GetQuestIDFromQuestLogIndexCompat(questLogIndex)
    end

    if (type(questLogIndex) ~= "number" or questLogIndex <= 0) and type(questID) == "number" then
        questLogIndex = GetQuestLogIndexByIDCompat(questID)
    end

    if IsQuestWatchedCompat(questID, questLogIndex) then
        -- Another acceptance handler may have added the native watch first.
        -- Run the shared helper so Era/BCC also retain its permanent timer.
        local projectFlags = type(CommonCompat.GetProjectFlags) == "function"
            and CommonCompat.GetProjectFlags()
        if projectFlags and (projectFlags.isClassicEra or projectFlags.isTBCClassic)
            and type(CommonCompat.AddQuestWatch) == "function" and questID then
            return CommonCompat.AddQuestWatch(questID, questLogIndex) and true or false
        end
        return true
    end

    if GetNumQuestWatchesCompat() >= GetMaxQuestWatchesCompat() then
        return false
    end

    if AddQuestWatchCompat(questLogIndex, questID) then
        return true
    end

    if not didRetry and C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            local retryQuestID = questID
            local retryQuestLogIndex = questLogIndex

            if (type(retryQuestID) ~= "number" or retryQuestID <= 0) and type(retryQuestLogIndex) == "number" then
                retryQuestID = GetQuestIDFromQuestLogIndexCompat(retryQuestLogIndex)
            end

            if (type(retryQuestLogIndex) ~= "number" or retryQuestLogIndex <= 0) and type(retryQuestID) == "number" then
                retryQuestLogIndex = GetQuestLogIndexByIDCompat(retryQuestID)
            end

            if TryAutoWatchQuest(retryQuestLogIndex, retryQuestID, true) then
                UpdateTracker(true, "questevent")
            end
        end)
    end

    return false
end

local function RefreshScenarioCriteriaState(shouldShow)
    if type(shouldShow) == "boolean" then
        QuestKing.scenarioShouldShowCriteria = shouldShow
        return shouldShow
    end

    local ok, result = SafeCallMethod(QuestKing, "RefreshShouldShowScenarioCriteria")
    if ok then
        return result
    end

    return nil
end

function QuestKing:SetScenarioCriteriaVisibility(shouldShow)
    return RefreshScenarioCriteriaState(shouldShow)
end

local function RefreshScenarioAndUpdate(shouldShow)
    RefreshScenarioCriteriaState(shouldShow)
    UpdateTracker(false, "scenario")
end

-- Use Blizzard's own attribution. Other addons and unreadable sources do
-- not establish a QuestKing issue. Never request a refresh for these events.
local function RecordRestrictedAction(event, source, operation)
    local profile = QuestKing.Performance
    if not profile or not profile.enabled or IsSecretValue(source) or source ~= addonName then
        return
    end
    if event == "ADDON_ACTION_BLOCKED" then
        profile.blockedActions = profile.blockedActions + 1
    else
        profile.forbiddenActions = profile.forbiddenActions + 1
    end
    profile.lastAction = event
    profile.lastOperation = "?"
    if not IsSecretValue(operation) and type(operation) == "string" then
        profile.lastOperation = operation:sub(1, 100):gsub("[|%c]", "")
    end
end

local function DispatchEvent(self, event, ...)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        RecordRestrictedAction(event, ...)
        return
    end

    -- Expanding and restoring Classic quest-log headers can synchronously emit
    -- QUEST_LOG_UPDATE. Those are QuestKing-owned scan mechanics, not player or
    -- Blizzard quest-state events, so do not count or dispatch them.
    if event == "QUEST_LOG_UPDATE"
        and (tonumber(QuestKing._questLogPopulationScanDepth) or 0) > 0 then
        return
    end

    if event == "UNIT_QUEST_LOG_CHANGED" then
        local unit = ...
        if IsSecretValue(unit) or unit ~= "player" then
            return
        end
    end

    if QuestKing.trackingTraceEnabled then
        local first, second = ...
        if event == "QUEST_ACCEPTED" then
            -- Classic sends index, ID. Forever and Mainline send only ID.
            if select("#", ...) > 1 then
                QuestKing:RecordQuestTrackingTrace(event, second, first)
            else
                QuestKing:RecordQuestTrackingTrace(event, first)
            end
        elseif event == "QUEST_WATCH_LIST_CHANGED" then
            QuestKing:RecordQuestTrackingTrace(event, first, second)
        elseif event == "QUEST_WATCH_UPDATE" or event == "QUEST_REMOVED"
            or event == "QUEST_TURNED_IN" or event == "SUPER_TRACKED_QUEST_CHANGED" then
            QuestKing:RecordQuestTrackingTrace(event, first)
        elseif event == "QUEST_LOG_UPDATE" or event == "UNIT_QUEST_LOG_CHANGED"
            or event == "SUPER_TRACKING_CHANGED" then
            QuestKing:RecordQuestTrackingTrace(event)
        end
    end

    local handler = Events[event]
    if type(handler) ~= "function" then
        return
    end

    -- Preserve the outer context across synchronous, nested Blizzard events.
    local profile = QuestKing.Performance
    local session, previousEvent, previousCombat
    if profile and profile.enabled then
        session = profile.questEvents
        previousEvent, previousCombat = profile.activeQuestEvent, profile.activeCombatEvent
        profile.activeQuestEvent, profile.activeCombatEvent = nil, nil
        if QUEST_PERFORMANCE_EVENTS[event] then
            profile.activeQuestEvent = event
            profile.activeCombatEvent = QuestKing:RecordPerformanceQuestEvent(event)
        elseif PLAYER_RECOVERY_EVENTS[event] then
            local counts = profile.playerEvents
            counts[event] = (counts[event] or 0) + 1
        end
    end

    local ok, err = pcall(handler, self, event, ...)
    if session and profile.questEvents == session then
        profile.activeQuestEvent, profile.activeCombatEvent = previousEvent, previousCombat
        if not ok then
            QuestKing:RecordPerformanceFailure(event)
        end
    end
    if not ok then
        ReportErrorSafe(err)
    end
end

local function RegisterDiagnosticEvent(event)
    if not RegisterEventSafe(EventsFrame, event) then
        return false
    end
    if type(EventsFrame.IsEventRegistered) == "function" then
        local ok, registered = pcall(EventsFrame.IsEventRegistered, EventsFrame, event)
        return ok and registered == true
    end
    return true
end

function QuestKing:SetActionMonitoringEnabled(enabled)
    if enabled then
        local blocked = RegisterDiagnosticEvent("ADDON_ACTION_BLOCKED")
        local forbidden = RegisterDiagnosticEvent("ADDON_ACTION_FORBIDDEN")
        return blocked and forbidden
    end
    pcall(EventsFrame.UnregisterEvent, EventsFrame, "ADDON_ACTION_BLOCKED")
    pcall(EventsFrame.UnregisterEvent, EventsFrame, "ADDON_ACTION_FORBIDDEN")
end

-- Legacy focus changes are observations only. Register them exclusively while
-- tracing and never feed them into the modern tracker's refresh path.
local legacyTraceRegistered = false
function QuestKing:SetLegacyFocusTraceEnabled(enabled)
    local event = "SUPER_TRACKED_QUEST_CHANGED"
    if enabled and not legacyTraceRegistered then
        local utils = _G.C_EventUtils
        if utils and type(utils.IsEventValid) == "function" then
            local ok, valid = pcall(utils.IsEventValid, event)
            if not ok or not valid then
                return false
            end
        elseif type(_G.GetSuperTrackedQuestID) ~= "function" then
            return false
        end
        legacyTraceRegistered = RegisterDiagnosticEvent(event)
    elseif not enabled and legacyTraceRegistered then
        if pcall(EventsFrame.UnregisterEvent, EventsFrame, event) then
            legacyTraceRegistered = false
        end
    end
    return legacyTraceRegistered
end

local function OnAddonLoaded(self, event, loadedAddonName)
    if loadedAddonName ~= addonName then
        return
    end

    self:UnregisterEvent("ADDON_LOADED")

    for eventName in pairs(Events) do
        RegisterEventSafe(self, eventName)
    end

    self:SetScript("OnEvent", DispatchEvent)
    SafeCallMethod(QuestKing, "Init")
end

EventsFrame:SetScript("OnEvent", OnAddonLoaded)
EventsFrame:RegisterEvent("ADDON_LOADED")

QuestKing.HandleEvent = DispatchEvent

Events.CHAT_MSG_LOOT = function(self, event, ...)
    SafeCallMethod(QuestKing, "ParseLoot", ...)
end

Events.BAG_UPDATE_DELAYED = function()
    local ok, changed = SafeCallMethod(QuestKing, "ScanQuestStartItemPopups")
    local itemOK, itemChanged = SafeCallMethod(QuestKing, "RefreshQuestItemDisplayData")
    if ok and changed then
        UpdateTracker(false, "popup")
    elseif itemOK and itemChanged then
        -- Item data is already current; this request only needs to render it.
        UpdateTracker(false, "itemdisplay")
    end
end

Events.PLAYER_EQUIPMENT_CHANGED = Events.BAG_UPDATE_DELAYED

Events.PLAYER_MONEY = function()
    if QuestKing.watchMoney then
        UpdateTracker(false, "quest")
    end
end

Events.QUEST_LOG_UPDATE = function()
    if (tonumber(QuestKing._questLogPopulationScanDepth) or 0) > 0 then
        return
    end

    UpdateTrackerAndQueueQuestStateRefresh()
end
Events.QUEST_WATCH_LIST_CHANGED = function()
    UpdateTracker(true, "questevent")
end
Events.QUEST_DATA_LOAD_RESULT = function(self, event, questID, success)
    questID = tonumber(questID)
    if success == false or not questID or questID <= 0 then
        return
    end

    local ok, isRelevant = SafeCallMethod(
        QuestKing,
        "IsQuestInTrackerPopulation",
        questID
    )
    if ok and not isRelevant then
        return
    end

    local cacheOK, isCached = SafeCallMethod(
        QuestKing,
        "IsQuestInCachedTrackerPopulation",
        questID
    )
    UpdateTracker(not cacheOK or not isCached, "questevent")
end
Events.CONTENT_TRACKING_UPDATE = function(self, event, contentType)
    local achievementType = Enum
        and Enum.ContentTrackingType
        and Enum.ContentTrackingType.Achievement
    if achievementType ~= nil
        and contentType ~= nil
        and contentType ~= achievementType then
        return
    end

    if not SafeCallMethod(QuestKing, "OnTrackedAchievementListChanged") then
        UpdateTracker(false, "achievement")
    end
end
Events.TRACKED_ACHIEVEMENT_LIST_CHANGED = function()
    if not SafeCallMethod(QuestKing, "OnTrackedAchievementListChanged") then
        UpdateTracker(false, "achievement")
    end
end
Events.TRACKED_ACHIEVEMENT_UPDATE = function(self, event, ...)
    if not SafeCallMethod(QuestKing, "OnTrackedAchievementUpdate", ...) then
        UpdateTracker(false, "achievement")
    end
end
Events.CRITERIA_UPDATE = function()
    SafeCallMethod(QuestKing, "OnAchievementCriteriaUpdate")
end
Events.ACHIEVEMENT_EARNED = function()
    SafeCallMethod(QuestKing, "OnAchievementEarned")
end

Events.QUEST_WATCH_UPDATE = function(self, event, questID)
    -- This event reports objective progress, including incomplete objectives.
    -- Refresh the display without replacing the player's active quest focus.
    UpdateTrackerAndQueueQuestStateRefresh()
end

Events.UNIT_QUEST_LOG_CHANGED = function(self, event, unit)
    if unit == "player" then
        UpdateTrackerAndQueueQuestStateRefresh()
    end
end

Events.QUEST_POI_UPDATE = function()
    if not SafeCallMethod(QuestKing, "OnPOIUpdate") then
        UpdateTracker(false, "questevent")
    end
end

Events.QUEST_ACCEPTED = function(self, event, ...)
    local questLogIndex, questID = NormalizeQuestAcceptedPayload(...)
    local isTaskQuest = IsTaskQuestCompat(questID)
    SafeCallMethod(QuestKing, "ForgetQuestUseItem", questID)

    TryAutoWatchQuest(questLogIndex, questID, false)
    SafeCallMethod(QuestKing, "OnQuestStartItemQuestAccepted", questID)

    if isTaskQuest then
        PlaySoundSafe(SOUNDKIT and SOUNDKIT.UI_SCENARIO_STAGE_END, nil)
    end

    if not SafeCallMethod(QuestKing, "OnQuestAccepted", questID) then
        UpdateTracker(true, "questevent")
    end
end

Events.QUEST_REMOVED = function(self, event, questID)
    SafeCallMethod(QuestKing, "ForgetQuestUseItem", questID)
    if type(CommonCompat.ClearQuestAutoComplete) == "function" then
        CommonCompat.ClearQuestAutoComplete(questID)
    end

    SafeCallMethod(QuestKing, "ClearDummyTask", questID)
    SafeCallMethod(QuestKing, "OnQuestStartItemQuestRemoved", questID)
    UpdateTracker(true, "questevent")
end

Events.QUEST_AUTOCOMPLETE = function(self, event, questID)
    if type(CommonCompat.MarkQuestAutoComplete) == "function" then
        CommonCompat.MarkQuestAutoComplete(questID)
    end

    if type(questID) == "number"
        and questID > 0
        and type(_G.AddAutoQuestPopUp) == "function" then
        local ok, shown = SafeCall(_G.AddAutoQuestPopUp, questID, "COMPLETE")
        if ok and shown then
            PlaySoundSafe(SOUNDKIT and SOUNDKIT.UI_AUTO_QUEST_COMPLETE, nil)
        end
    end

    UpdateTracker(false, "questevent")
end

Events.QUEST_TURNED_IN = function(self, event, questID, xp, money)
    SafeCallMethod(QuestKing, "ForgetQuestUseItem", questID)
    if type(CommonCompat.ClearQuestAutoComplete) == "function" then
        CommonCompat.ClearQuestAutoComplete(questID)
    end

    SafeCallMethod(QuestKing, "OnQuestStartItemQuestRemoved", questID)

    if IsTaskQuestCompat(questID) or IsPreyQuestCompat(questID) then
        SafeCallMethod(QuestKing, "OnTaskTurnedIn", questID, xp, money)
    end

    UpdateTracker(true, "questevent")
end

Events.QUEST_COMPLETE = UpdateTrackerAndQueueQuestStateRefresh
Events.QUEST_FINISHED = UpdateTrackerAndQueueQuestStateRefresh

Events.SCENARIO_UPDATE = function(self, event, ...)
    if not SafeCallMethod(QuestKing, "OnScenarioUpdate", ...) then
        RefreshScenarioAndUpdate()
    end
end

Events.SCENARIO_CRITERIA_UPDATE = function()
    RefreshScenarioAndUpdate()
end

Events.SCENARIO_SPELL_UPDATE = function()
    RefreshScenarioAndUpdate()
end

Events.SCENARIO_CRITERIA_SHOW_STATE_UPDATE = function(self, event, shouldShow)
    RefreshScenarioAndUpdate(shouldShow)
end

Events.SCENARIO_POI_UPDATE = function()
    RefreshScenarioAndUpdate()
end

Events.SCENARIO_BONUS_VISIBILITY_UPDATE = function()
    RefreshScenarioAndUpdate()
end

Events.CRITERIA_COMPLETE = function(self, event, ...)
    if not SafeCallMethod(QuestKing, "OnCriteriaComplete", ...) then
        RefreshScenarioAndUpdate()
    end
end

Events.SCENARIO_COMPLETED = function(self, event, ...)
    SafeCallMethod(QuestKing, "ObserveWorldTimer", event)
    RefreshScenarioCriteriaState()
    SafeCallMethod(QuestKing, "OnScenarioCompleted", ...)
    UpdateTracker(false, "scenario")
end

Events.PROVING_GROUNDS_SCORE_UPDATE = function(self, event, score)
    if not SafeCallMethod(QuestKing, "ProvingGroundsScoreUpdate", score) then
        UpdateTracker(false, "scenario")
    end
end

if QuestKing.ObserveInstanceBossEvent then
    local function OnInstanceBossEvent(self, event, ...)
        if QuestKing:ObserveInstanceBossEvent(event, ...) then
            UpdateTracker(false, "scenario")
        end
    end
    Events.BOSS_KILL = OnInstanceBossEvent
    Events.ENCOUNTER_END = OnInstanceBossEvent
    Events.UPDATE_INSTANCE_INFO = OnInstanceBossEvent
    Events.PLAYER_DIFFICULTY_CHANGED = OnInstanceBossEvent
    if QuestKing.usesClassicDungeonBosses then
        Events.PLAYER_LOGOUT = OnInstanceBossEvent
        -- Many older bosses have no encounter script. Listen for their deaths
        -- only during a visit with a matching creature roster.
        function QuestKing:SetDungeonDeathEvents(enabled)
            if enabled == (Events.UNIT_DIED ~= nil) then
                return
            end
            if enabled then
                Events.UNIT_DIED = OnInstanceBossEvent
                Events.PARTY_KILL = OnInstanceBossEvent
                RegisterEventSafe(EventsFrame, "UNIT_DIED")
                RegisterEventSafe(EventsFrame, "PARTY_KILL")
            else
                Events.UNIT_DIED, Events.PARTY_KILL = nil, nil
                pcall(EventsFrame.UnregisterEvent, EventsFrame, "UNIT_DIED")
                pcall(EventsFrame.UnregisterEvent, EventsFrame, "PARTY_KILL")
            end
        end
    else
        Events.CHALLENGE_MODE_RESET = OnInstanceBossEvent
        Events.INSTANCE_LOCK_START = OnInstanceBossEvent
        Events.INSTANCE_LOCK_STOP = OnInstanceBossEvent
        Events.LFG_UPDATE = OnInstanceBossEvent
    end
end

Events.CHALLENGE_MODE_START = function()
    if QuestKing.ObserveInstanceBossEvent then
        QuestKing:ObserveInstanceBossEvent("CHALLENGE_MODE_START")
    end
    UpdateTracker(false, "scenario")
end

Events.CHALLENGE_MODE_DEATH_COUNT_UPDATED = function()
    if not SafeCallMethod(QuestKing, "ChallengeModeDeathCountUpdated") then
        UpdateTracker(false, "scenario")
    end
end

local function OnWorldStateTimer(self, event, timerID)
    SafeCallMethod(QuestKing, "ObserveWorldTimer", event, timerID)
    UpdateTracker(false, "timer")
end

Events.WORLD_STATE_TIMER_START = OnWorldStateTimer
Events.WORLD_STATE_TIMER_STOP = OnWorldStateTimer

Events.PLAYER_ENTERING_WORLD = function(
    self,
    event,
    isInitialLogin,
    isReloadingUi
)
    if QuestKing.ObserveInstanceBossEvent then
        QuestKing:ObserveInstanceBossEvent(event, isInitialLogin, isReloadingUi)
    end
    SafeCallMethod(QuestKing, "ObserveWorldTimer", event)
    RefreshScenarioCriteriaState()
    SafeCallMethod(QuestKing, "OnPlayerEnteringWorld")
    UpdateTracker(true, "world")

    local isStartup = isInitialLogin == true
        or isReloadingUi == true
        or (isInitialLogin == nil and isReloadingUi == nil)
    if isStartup then
        SafeCallMethod(QuestKing, "QueueAchievementTrackerRefresh", true)
        QueueWorldReadinessRecovery()
    else
        worldReadinessGeneration = worldReadinessGeneration + 1
    end
end

Events.PLAYER_LEVEL_UP = function(self, event, ...)
    if not SafeCallMethod(QuestKing, "OnPlayerLevelUp", ...) then
        UpdateTracker(true, "quest")
    end
end

if IS_MAINLINE then
    local function QueueCampaignStructureRefresh()
        UpdateTracker(true, "campaign")
    end

    Events.QUESTLINE_UPDATE = QueueCampaignStructureRefresh
    Events.MAJOR_FACTION_RENOWN_LEVEL_CHANGED = QueueCampaignStructureRefresh
    Events.MAJOR_FACTION_UNLOCKED = QueueCampaignStructureRefresh
end

Events.PLAYER_REGEN_ENABLED = function()
    if QuestKing.usesClassicDungeonBosses then
        QuestKing:ObserveInstanceBossEvent("PLAYER_REGEN_ENABLED")
    end
    SafeCallMethod(QuestKing, "ReconcileAfterCombat")
end

Events.PLAYER_DEAD = UpdateTrackerAndQueueQuestStateRefresh
Events.PLAYER_ALIVE = UpdateTrackerAndQueueQuestStateRefresh
Events.PLAYER_UNGHOST = UpdateTrackerAndQueueQuestStateRefresh
Events.ZONE_CHANGED_NEW_AREA = function()
    if QuestKing.ObserveInstanceBossEvent then
        QuestKing:ObserveInstanceBossEvent("ZONE_CHANGED_NEW_AREA")
    end
    UpdateTracker(true, "world")
end

Events.SUPER_TRACKING_CHANGED = function()
    local questID = GetSuperTrackedQuestIDCompat()
    if not SafeCallMethod(QuestKing, "OnSuperTrackedQuestChanged", questID) then
        UpdateTracker(false, "supertracking")
    end
end

Events.SUPER_TRACKING_PATH_UPDATED = function()
    UpdateTracker(false, "supertracking")
end

function QuestKing:AddQuestWatchByID(questID)
    local questLogIndex = GetQuestLogIndexByIDCompat(questID)
    return AddQuestWatchCompat(questLogIndex, questID)
end

function QuestKing:RemoveQuestWatchByID(questID)
    local questLogIndex = GetQuestLogIndexByIDCompat(questID)
    return RemoveQuestWatchCompat(questLogIndex, questID)
end

function QuestKing:GetQuestIDForWatchIndex(watchIndex)
    return GetQuestIDForWatchIndexCompat(watchIndex)
end

Events.AREA_POIS_UPDATED = function()
    UpdateTracker(false, "world")
end

Events.UPDATE_UI_WIDGET = function(self, event, widget)
    if QuestKing:IsTrackedAreaPOIWidget(widget) then
        -- The activity reads its own widgets. Keep cached quest objectives.
        UpdateTracker(false, "presentation")
    end
end

Events.UPDATE_ALL_UI_WIDGETS = function()
    if QuestKing.trackedAreaPOI then
        UpdateTracker(false, "world")
    end
end
