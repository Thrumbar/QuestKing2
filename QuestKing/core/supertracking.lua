local addonName, QuestKing = ...

local _G = _G
local C_QuestLog = C_QuestLog
local C_SuperTrack = C_SuperTrack
local Enum = Enum

local huge = math.huge
local tonumber = tonumber
local type = type

local pendingQuestID = nil
local activeSuperTrackedQuestID = 0
local activeSuperTrackingType = nil
local trackingTraceHooks = {}
local TRACKING_TRACE_LIMIT = 64

local function NormalizeQuestID(questID)
    questID = tonumber(questID)
    if not questID or questID < 1 then
        return 0
    end

    return questID
end

local function SafePCall(func, ...)
    if type(func) ~= "function" then
        return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end

    local ok, a, b, c, d, e, f, g, h, i, j = pcall(func, ...)
    if ok then
        return true, a, b, c, d, e, f, g, h, i, j
    end

    return false, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end

local function QueueTrackerRefresh(forceBuild)
    if type(QuestKing) ~= "table" then
        return
    end

    if type(QuestKing.RequestTrackerUpdate) == "function" then
        QuestKing:RequestTrackerUpdate(false, "supertracking", false)
        return
    end

    if type(QuestKing.QueueTrackerUpdate) == "function" then
        QuestKing:QueueTrackerUpdate(false, false, "supertracking")
        return
    end

    if type(QuestKing.UpdateTracker) == "function" then
        QuestKing:UpdateTracker(false, false, "supertracking")
    end
end

local function GetSuperTrackingQuestType()
    if Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.Quest ~= nil then
        return Enum.SuperTrackingType.Quest
    end

    return 0
end

local function GetHighestPrioritySuperTrackingTypeCompat()
    if C_SuperTrack and C_SuperTrack.GetHighestPrioritySuperTrackingType then
        local ok, trackingType = SafePCall(C_SuperTrack.GetHighestPrioritySuperTrackingType)
        if ok then
            return trackingType
        end
    end

    return nil
end

local function GetSuperTrackedQuestIDCompat()
    if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
        local ok, questID = SafePCall(C_SuperTrack.GetSuperTrackedQuestID)
        if ok then
            return NormalizeQuestID(questID)
        end
    end

    if type(_G.GetSuperTrackedQuestID) == "function" then
        local ok, questID = SafePCall(_G.GetSuperTrackedQuestID)
        if ok then
            return NormalizeQuestID(questID)
        end
    end

    return 0
end

local function SetSuperTrackedQuestIDCompat(questID)
    questID = NormalizeQuestID(questID)

    if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
        local ok = SafePCall(C_SuperTrack.SetSuperTrackedQuestID, questID)
        return ok and true or false
    end

    if type(_G.SetSuperTrackedQuestID) == "function" then
        local ok = SafePCall(_G.SetSuperTrackedQuestID, questID)
        return ok and true or false
    end

    return false
end

local function GetQuestLogIndexByIDCompat(questID)
    questID = NormalizeQuestID(questID)
    if questID == 0 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
        local ok, index = SafePCall(C_QuestLog.GetLogIndexForQuestID, questID)
        if ok and type(index) == "number" and index > 0 then
            return index
        end
    end

    if type(_G.GetQuestLogIndexByID) == "function" then
        local ok, index = SafePCall(_G.GetQuestLogIndexByID, questID)
        if ok and type(index) == "number" and index > 0 then
            return index
        end
    end

    return nil
end

local function GetQuestIDForLogIndexCompat(questLogIndex)
    if type(questLogIndex) ~= "number" or questLogIndex < 1 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetQuestIDForLogIndex then
        local ok, questID = SafePCall(C_QuestLog.GetQuestIDForLogIndex, questLogIndex)
        if ok then
            questID = NormalizeQuestID(questID)
            if questID ~= 0 then
                return questID
            end
        end
    end

    if C_QuestLog and C_QuestLog.GetInfo then
        local ok, info = SafePCall(C_QuestLog.GetInfo, questLogIndex)
        if ok and type(info) == "table" then
            local questID = NormalizeQuestID(info.questID)
            if questID ~= 0 then
                return questID
            end
        end
    end

    if type(_G.GetQuestLogTitle) == "function" then
        local ok, _, _, _, _, _, _, _, questID = SafePCall(_G.GetQuestLogTitle, questLogIndex)
        if ok then
            questID = NormalizeQuestID(questID)
            if questID ~= 0 then
                return questID
            end
        end
    end

    return nil
end

local function IsQuestInLog(questID)
    return GetQuestLogIndexByIDCompat(questID) ~= nil
end

local function GetNumQuestWatchesCompat()
    if C_QuestLog and C_QuestLog.GetNumQuestWatches then
        local ok, count = SafePCall(C_QuestLog.GetNumQuestWatches)
        if ok and type(count) == "number" then
            return count
        end
    end

    if type(_G.GetNumQuestWatches) == "function" then
        local ok, count = SafePCall(_G.GetNumQuestWatches)
        if ok and type(count) == "number" then
            return count
        end
    end

    return 0
end

local function GetQuestIDForWatchIndexCompat(watchIndex)
    if type(watchIndex) ~= "number" or watchIndex < 1 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetQuestIDForQuestWatchIndex then
        local ok, questID = SafePCall(C_QuestLog.GetQuestIDForQuestWatchIndex, watchIndex)
        if ok then
            questID = NormalizeQuestID(questID)
            if questID ~= 0 then
                return questID
            end
        end
    end

    if type(_G.GetQuestIndexForWatch) == "function" then
        local ok, questLogIndex = SafePCall(_G.GetQuestIndexForWatch, watchIndex)
        if ok and type(questLogIndex) == "number" and questLogIndex > 0 then
            return GetQuestIDForLogIndexCompat(questLogIndex)
        end
    end

    return nil
end

local function GetQuestLogEntryCountCompat()
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        local ok, count = SafePCall(C_QuestLog.GetNumQuestLogEntries)
        if ok and type(count) == "number" then
            return count
        end
    end

    if type(_G.GetNumQuestLogEntries) == "function" then
        local ok, count = SafePCall(_G.GetNumQuestLogEntries)
        if ok and type(count) == "number" then
            return count
        end
    end

    return 0
end

local function GetQuestLogInfoCompat(questLogIndex)
    if type(questLogIndex) ~= "number" or questLogIndex < 1 then
        return nil
    end

    if C_QuestLog and C_QuestLog.GetInfo then
        local ok, info = SafePCall(C_QuestLog.GetInfo, questLogIndex)
        if ok and type(info) == "table" then
            return info
        end
    end

    if type(_G.GetQuestLogTitle) == "function" then
        local ok, title, level, suggestedGroup, isHeader, isCollapsed, isComplete, frequency, questID =
            SafePCall(_G.GetQuestLogTitle, questLogIndex)
        if ok and title then
            return {
                title = title,
                level = level,
                suggestedGroup = suggestedGroup,
                isHeader = isHeader,
                isCollapsed = isCollapsed,
                isComplete = isComplete,
                frequency = frequency,
                questID = questID,
                isHidden = false,
            }
        end
    end

    return nil
end

local function GetQuestDistanceInfoCompat(questID)
    questID = NormalizeQuestID(questID)
    if questID == 0 then
        return nil, false
    end

    if C_QuestLog and C_QuestLog.GetDistanceSqToQuest then
        local ok, distanceSq, onContinent = SafePCall(C_QuestLog.GetDistanceSqToQuest, questID)
        if ok then
            return distanceSq, onContinent == true
        end
    end

    if type(_G.GetDistanceSqToQuest) == "function" then
        local ok, distanceSq, onContinent = SafePCall(_G.GetDistanceSqToQuest, questID)
        if ok then
            return distanceSq, onContinent == true
        end
    end

    return nil, false
end

local function QuestHasDistance(questID)
    local distanceSq, onContinent = GetQuestDistanceInfoCompat(questID)
    return type(distanceSq) == "number" and onContinent == true
end

-- Diagnostic reads must distinguish API failures from an actual cleared watch.
-- Keep these separate from the gameplay helpers, whose safe defaults are false/0.
local IsSecret = QuestKing.IsSecretValue or _G.issecretvalue or function() return false end

local function TraceNumber(value)
    if not IsSecret(value) and type(value) == "number" and value >= 0 and value < huge then
        return value
    end
end

local function TraceID(value)
    value = TraceNumber(value)
    if value and value > 0 and value % 1 == 0 then
        return value
    end
end

local function ReadFocus()
    local getter = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID
    local ok, value = SafePCall(getter or _G.GetSuperTrackedQuestID)
    if ok and not IsSecret(value) then
        if value == nil or value == 0 then
            return 0
        end
        return TraceID(value)
    end
end

local function ReadLogIndex(questID)
    local getter = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
    local ok, index = SafePCall(getter or _G.GetQuestLogIndexByID, questID)
    if ok and not IsSecret(index) then
        if index == nil or index == 0 then
            return 0
        end
        return TraceID(index)
    end
end

local function ReadWatch(questID, index)
    if C_QuestLog and type(C_QuestLog.GetQuestWatchType) == "function" then
        local ok, kind = SafePCall(C_QuestLog.GetQuestWatchType, questID)
        if ok and not IsSecret(kind) then
            if kind == nil then
                return "no"
            elseif kind == 0 then
                return "yes", "automatic"
            elseif kind == 1 then
                return "yes", "manual"
            end
        end
    elseif index and index > 0 then
        local ok, watched = SafePCall(_G.IsQuestWatched, index)
        if ok and not IsSecret(watched) then
            if watched == true or watched == 1 then
                return "yes"
            elseif watched == false or watched == 0 then
                return "no"
            end
        end
    end
    return "?"
end

local function ReadWatchTimer(questID)
    local list = _G.QUEST_WATCH_LIST
    if IsSecret(list) or type(list) ~= "table" then
        return "n/a"
    end
    for i = 1, #list do
        local watch = list[i]
        if not IsSecret(watch) and type(watch) == "table" and TraceID(watch.id) == questID then
            local timer = TraceNumber(watch.timer)
            if not timer then
                return "?"
            end
            if timer == TraceNumber(_G.QUEST_WATCH_NO_EXPIRE) then
                return "permanent", timer
            end
            return timer
        end
    end
    return "none"
end

local function ReadQuestRow(questID)
    -- A requested QuestKing row and a native Blizzard watch are independent.
    local pools = QuestKing.WatchButton and QuestKing.WatchButton.usedByType
    if not pools then
        return "?"
    end
    local button = pools.quest and pools.quest[questID]
    return button and button.wasRequested and "requested" or "none"
end

local function NewTrace(pinnedID)
    return {
        pinnedID = pinnedID, rows = {}, total = 0, skipped = 0, errors = 0,
        quests = {}, keys = {}, nextKey = 1, pending = {}, evicted = 0,
        watchDrops = 0, removeCalls = 0, focusChanges = 0, unknownWatches = 0,
    }
end

local trace = NewTrace()

-- Keep independent baselines when several quests change in the same batch.
-- Bound the state as well as the output, including during long sessions.
local function GetTraceQuest(id)
    local state = trace.quests[id]
    if not state then
        local slot = trace.nextKey
        local oldID = trace.keys[slot]
        if oldID then
            state = trace.quests[oldID]
            trace.quests[oldID], trace.pending[oldID] = nil, nil
            trace.evicted = trace.evicted + 1
        else
            state = {}
        end
        state.hadWatch, state.sawRemove, state.ended = false, false, false
        trace.quests[id], trace.keys[slot] = state, id
        trace.nextKey = slot % TRACKING_TRACE_LIMIT + 1
    end
    return state
end

local function ObserveWatch(entry)
    local id = entry.questID
    if not id then
        return
    end
    local state = GetTraceQuest(id)
    local settled = entry.reason == "refreshed" or entry.reason == "trace off"
    if not settled then
        trace.lastQuest = id
        if entry.reason ~= "trace on" then
            trace.pending[id] = true
        end
    end
    if entry.reason == "QUEST_ACCEPTED" then
        state.hadWatch, state.sawRemove, state.ended = false, false, false
    elseif entry.reason == "QUEST_REMOVED" or entry.reason == "QUEST_TURNED_IN" then
        state.ended, state.hadWatch = true, false
        return
    end

    if entry.removeCall then
        trace.removeCalls = trace.removeCalls + 1
        state.sawRemove = true
    end
    if state.ended then
        return
    end
    if entry.watched == "yes" then
        state.hadWatch = true
        if not entry.removeCall then
            state.sawRemove = false
        end
    elseif entry.watched == "?" then
        trace.unknownWatches = trace.unknownWatches + 1
    elseif settled and state.hadWatch and entry.logIndex and entry.logIndex > 0 then
        -- Wait for the existing refresh or final snapshot. A manual removal
        -- can produce the same observation as a spontaneous loss.
        trace.watchDrops = trace.watchDrops + 1
        trace.lastDropQuest = id
        trace.lastDropTime = entry.time
        trace.lastDropRemove = state.sawRemove
        entry.drop = true
        state.hadWatch, state.sawRemove = false, false
    end
end

local function ReadSnapshot(entry, questID, focus)
    local _, now = SafePCall(_G.GetTime)
    local ok, combat = SafePCall(_G.InCombatLockdown)
    entry.time = TraceNumber(now)
    entry.combat = ok and not IsSecret(combat) and (combat and "yes" or "no") or "?"
    entry.questID, entry.focus = questID, focus
    if questID then
        entry.logIndex = ReadLogIndex(questID)
        entry.watched, entry.kind = ReadWatch(questID, entry.logIndex)
        entry.timer, entry.noExpire = ReadWatchTimer(questID)
        entry.row = ReadQuestRow(questID)
    else
        entry.logIndex, entry.kind, entry.noExpire = nil, nil, nil
        entry.watched, entry.timer, entry.row = "?", "n/a", "?"
    end
end

local function CaptureTrace(reason, rawID, argument, includeStack, isLogIndex, removeCall)
    local id = TraceID(rawID)
    if isLogIndex and id then
        id = TraceID(GetQuestIDForLogIndexCompat(id))
    end
    local focusEvent = reason == "SUPER_TRACKED_QUEST_CHANGED" or reason == "SUPER_TRACKING_CHANGED"
        or reason == "quest focus set" or reason == "legacy focus set" or reason == "clear focus"
    if trace.pinnedID and id and id ~= trace.pinnedID and not focusEvent then
        trace.skipped = trace.skipped + 1
        return
    end

    local focus = ReadFocus()
    if reason == "SUPER_TRACKING_CHANGED" or reason == "trace on" then
        id = TraceID(focus)
    end
    local questID = trace.pinnedID or id or trace.lastQuest or TraceID(focus)
    -- A missing ID must never retire a different quest or imply a removal.
    if not id and (isLogIndex or removeCall or reason == "QUEST_ACCEPTED"
        or reason == "QUEST_REMOVED" or reason == "QUEST_TURNED_IN") then
        questID = nil
    end

    local slot = trace.total % TRACKING_TRACE_LIMIT + 1
    -- Commit a new record only after all diagnostic reads have succeeded.
    local entry = trace.spare or {}
    ReadSnapshot(entry, questID, focus)
    entry.reason, entry.removeCall = reason, removeCall
    entry.eventID, entry.added, entry.caller, entry.drop, entry.focusFrom = nil, nil, nil, nil, nil
    if reason == "QUEST_WATCH_LIST_CHANGED" then
        entry.eventID = id or "?"
        entry.added = not IsSecret(argument) and type(argument) == "boolean"
            and (argument and "yes" or "no") or "?"
    elseif reason == "SUPER_TRACKED_QUEST_CHANGED" then
        entry.eventID = TraceNumber(rawID) or "?"
    elseif reason == "QUEST_ACCEPTED" or reason == "QUEST_WATCH_UPDATE"
        or reason == "QUEST_REMOVED" or reason == "QUEST_TURNED_IN" then
        entry.eventID = id or "?"
    end
    entry.argument = TraceNumber(argument)
    if includeStack and type(_G.debugstack) == "function" then
        local ok, stack = SafePCall(_G.debugstack, 3, 8, 0)
        if ok and not IsSecret(stack) and type(stack) == "string" then
            entry.caller = stack:gsub("\n", " <- "):sub(1, 500)
        end
    end

    if focus then
        if trace.lastFocus and trace.lastFocus ~= focus then
            entry.focusFrom = trace.lastFocus
            trace.focusChanges = trace.focusChanges + 1
            trace.lastFocusFrom = trace.lastFocus
        end
        trace.lastFocus = focus
    end
    ObserveWatch(entry)
    trace.spare, trace.rows[slot] = trace.rows[slot], entry
    trace.total = trace.total + 1
end

local function CaptureSafely(...)
    if not pcall(CaptureTrace, ...) then
        trace.errors = trace.errors + 1
    end
end

function QuestKing:RecordQuestTrackingTrace(reason, ...)
    if not self.trackingTraceEnabled then
        return
    end
    if reason == "refreshed" or reason == "trace off" then
        -- Only revisit affected IDs. Sample the latest subject last so the
        -- unfiltered trace keeps the same context across a multi-quest burst.
        local latest = trace.lastQuest
        for id in pairs(trace.pending) do
            if id ~= latest then
                CaptureSafely(reason, id)
                trace.pending[id] = nil
            end
        end
        if reason == "trace off" or trace.pending[latest] then
            CaptureSafely(reason, latest)
            if latest then
                trace.pending[latest] = nil
            end
        end
        return
    end
    CaptureSafely(reason, ...)
end

local function InstallTrackingTraceHook(owner, method, label, isLogIndex, includeStack, removeCall)
    if trackingTraceHooks[label] then
        return
    end
    local target = owner or _G
    if type(target[method]) ~= "function" then
        return
    end
    local function OnCall(argument)
        if QuestKing.trackingTraceEnabled then
            QuestKing:RecordQuestTrackingTrace(label, argument, argument, includeStack, isLogIndex, removeCall)
        end
    end
    local ok
    if owner then
        ok = pcall(_G.hooksecurefunc, owner, method, OnCall)
    else
        ok = pcall(_G.hooksecurefunc, method, OnCall)
    end
    trackingTraceHooks[label] = ok
end

-- The panel only needs the selected ID. Opening it must not take a live sample.
function QuestKing:GetQuestTrackingTraceFilter()
    return trace.pinnedID
end

function QuestKing:ResetQuestTrackingTrace()
    local focusEvent = trace.focusEvent
    trace = NewTrace(trace.pinnedID)
    trace.focusEvent = focusEvent
    if self.trackingTraceEnabled then
        self:RecordQuestTrackingTrace("trace on")
    end
end

function QuestKing:SetQuestTrackingTraceEnabled(enabled, pinnedID)
    if not enabled then
        if self.trackingTraceEnabled then
            self:RecordQuestTrackingTrace("trace off")
            self.trackingTraceEnabled = false
            if self.SetLegacyFocusTraceEnabled then
                self:SetLegacyFocusTraceEnabled(false)
            end
        end
        return
    end

    trace = NewTrace(TraceID(pinnedID))
    self.trackingTraceEnabled = true
    if self.SetLegacyFocusTraceEnabled and self:SetLegacyFocusTraceEnabled(true) then
        trace.focusEvent = "SUPER_TRACKED_QUEST_CHANGED"
    elseif self.EventsFrame then
        local ok, registered = SafePCall(self.EventsFrame.IsEventRegistered, self.EventsFrame, "SUPER_TRACKING_CHANGED")
        if ok and registered then
            trace.focusEvent = "SUPER_TRACKING_CHANGED"
        end
    end
    InstallTrackingTraceHook(nil, "AddQuestWatch", "legacy watch add", true)
    InstallTrackingTraceHook(nil, "RemoveQuestWatch", "legacy watch remove", true, true, true)
    InstallTrackingTraceHook(nil, "SetSuperTrackedQuestID", "legacy focus set", false, true)
    if C_QuestLog then
        InstallTrackingTraceHook(C_QuestLog, "AddQuestWatch", "quest watch add")
        InstallTrackingTraceHook(C_QuestLog, "RemoveQuestWatch", "quest watch remove", false, true, true)
        InstallTrackingTraceHook(C_QuestLog, "AddWorldQuestWatch", "world watch add")
        InstallTrackingTraceHook(C_QuestLog, "RemoveWorldQuestWatch", "world watch remove", false, true, true)
    end
    if C_SuperTrack then
        InstallTrackingTraceHook(C_SuperTrack, "SetSuperTrackedQuestID", "quest focus set", false, true)
        InstallTrackingTraceHook(C_SuperTrack, "ClearAllSuperTracked", "clear focus", false, true)
    end
    self:RecordQuestTrackingTrace("trace on")
end

local function FormatTraceEntry(entry, includeCaller)
    local timer = entry.timer
    if entry.noExpire then
        timer = "permanent(" .. entry.noExpire .. ")"
    elseif type(timer) == "number" then
        timer = string.format("%.1fs", timer)
    end
    local line = string.format("%s %s quest=%s watched=%s focus=%s log=%s row=%s watchTimer=%s combat=%s",
        entry.time and string.format("%.2f", entry.time) or "?", entry.reason,
        entry.questID or "?", entry.watched, entry.focus or "?",
        entry.logIndex == 0 and "none" or entry.logIndex or "?", entry.row, timer, entry.combat)
    if entry.kind then line = line .. " type=" .. entry.kind end
    if entry.eventID then line = line .. " eventID=" .. entry.eventID end
    if entry.added then line = line .. " added=" .. entry.added end
    if entry.argument then line = line .. " arg=" .. entry.argument end
    if entry.focusFrom then line = line .. " previousFocus=" .. entry.focusFrom end
    if entry.drop then line = line .. " watch=yes->no" end
    if includeCaller and entry.caller then line = line .. " caller=" .. entry.caller end
    return line
end

function QuestKing:GetQuestTrackingTrace(limit, includeCaller)
    -- Reporting must never consume a history slot or change the comparison baseline.
    local lines = {}
    local count = math.min(trace.total, TRACKING_TRACE_LIMIT, limit or TRACKING_TRACE_LIMIT)
    for i = trace.total - count + 1, trace.total do
        local entry = trace.rows[(i - 1) % TRACKING_TRACE_LIMIT + 1]
        lines[#lines + 1] = FormatTraceEntry(entry, includeCaller ~= false)
    end
    local hooks, failed = 0, 0
    for _, installed in pairs(trackingTraceHooks) do
        if installed then
            hooks = hooks + 1
        else
            failed = failed + 1
        end
    end
    local summary = {
        pinnedID = trace.pinnedID, total = trace.total, skipped = trace.skipped,
        retained = math.min(trace.total, TRACKING_TRACE_LIMIT), errors = trace.errors,
        watchDrops = trace.watchDrops, removeCalls = trace.removeCalls,
        lastDropQuest = trace.lastDropQuest, lastDropTime = trace.lastDropTime,
        lastDropRemove = trace.lastDropRemove, unknownWatches = trace.unknownWatches,
        focusChanges = trace.focusChanges, lastFocus = trace.lastFocus, lastFocusFrom = trace.lastFocusFrom,
        hooks = hooks, failedHooks = failed, evicted = trace.evicted, focusEvent = trace.focusEvent,
    }
    if self.trackingTraceEnabled then
        local live = { reason = "now" }
        local focus = ReadFocus()
        if pcall(ReadSnapshot, live, trace.pinnedID or trace.lastQuest or TraceID(focus), focus) then
            summary.live = FormatTraceEntry(live)
        end
    end
    return lines, summary
end

local function SyncSuperTrackingCache()
    activeSuperTrackedQuestID = GetSuperTrackedQuestIDCompat()
    activeSuperTrackingType = GetHighestPrioritySuperTrackingTypeCompat()
    return activeSuperTrackedQuestID, activeSuperTrackingType
end

local function IsQuestSuperTrackingContested()
    local trackingType = GetHighestPrioritySuperTrackingTypeCompat()
    local questType = GetSuperTrackingQuestType()

    if trackingType == nil then
        return false
    end

    return trackingType ~= questType
end

local function CanControlQuestSuperTrack()
    return not IsQuestSuperTrackingContested()
end

local function IsBetterCandidate(questID, distanceSq, bestQuestID, bestDistanceSq, preferredQuestID)
    if type(distanceSq) ~= "number" then
        return false
    end

    if preferredQuestID and questID == preferredQuestID then
        if not bestQuestID then
            return true
        end

        if bestQuestID ~= preferredQuestID then
            return true
        end
    end

    if not bestQuestID then
        return true
    end

    if distanceSq < bestDistanceSq then
        return true
    end

    if distanceSq > bestDistanceSq then
        return false
    end

    return questID < bestQuestID
end

local function FindClosestWatchedQuest(preferredQuestID)
    local bestQuestID = nil
    local bestDistanceSq = huge
    local watchCount = GetNumQuestWatchesCompat()

    for watchIndex = 1, watchCount do
        local questID = GetQuestIDForWatchIndexCompat(watchIndex)
        if questID and QuestHasDistance(questID) then
            local distanceSq = GetQuestDistanceInfoCompat(questID)
            if IsBetterCandidate(questID, distanceSq, bestQuestID, bestDistanceSq, preferredQuestID) then
                bestQuestID = questID
                bestDistanceSq = distanceSq
            end
        end
    end

    return bestQuestID, bestDistanceSq
end

local function FindClosestQuestInLog(preferredQuestID)
    local bestQuestID = nil
    local bestDistanceSq = huge
    local entryCount = GetQuestLogEntryCountCompat()

    if type(QuestKing.RecordPerformanceMetric) == "function" then
        QuestKing:RecordPerformanceMetric("questLogScanCount", 1)
    end

    for questLogIndex = 1, entryCount do
        local info = GetQuestLogInfoCompat(questLogIndex)
        if info and not info.isHeader and not info.isHidden then
            local questID = NormalizeQuestID(info.questID)
            if questID ~= 0 and QuestHasDistance(questID) then
                local distanceSq = GetQuestDistanceInfoCompat(questID)
                if IsBetterCandidate(questID, distanceSq, bestQuestID, bestDistanceSq, preferredQuestID) then
                    bestQuestID = questID
                    bestDistanceSq = distanceSq
                end
            end
        end
    end

    return bestQuestID, bestDistanceSq
end

local function ResolveClosestQuest(preferredQuestID)
    local closestQuestID = FindClosestWatchedQuest(preferredQuestID)
    if closestQuestID then
        return closestQuestID
    end

    return FindClosestQuestInLog(preferredQuestID)
end

function QuestKing:GetSuperTrackedQuestID()
    SyncSuperTrackingCache()
    return activeSuperTrackedQuestID
end

function QuestKing:GetHighestPrioritySuperTrackingType()
    SyncSuperTrackingCache()
    return activeSuperTrackingType
end

function QuestKing:IsQuestSuperTrackingContested()
    return IsQuestSuperTrackingContested()
end

function QuestKing:CanControlQuestSuperTrack()
    return CanControlQuestSuperTrack()
end

function QuestKing:SetSuperTrackedQuestID(questID)
    questID = NormalizeQuestID(questID)

    SyncSuperTrackingCache()

    if questID ~= 0 and not CanControlQuestSuperTrack() then
        return false, activeSuperTrackedQuestID
    end

    if questID == activeSuperTrackedQuestID and questID == GetSuperTrackedQuestIDCompat() then
        return false, questID
    end

    if not SetSuperTrackedQuestIDCompat(questID) then
        return false, activeSuperTrackedQuestID
    end

    activeSuperTrackedQuestID = questID
    activeSuperTrackingType = GetHighestPrioritySuperTrackingTypeCompat()

    return true, questID
end

function QuestKing:FocusClosestQuest()
    SyncSuperTrackingCache()

    if not CanControlQuestSuperTrack() then
        return false, activeSuperTrackedQuestID
    end

    local preferredQuestID = activeSuperTrackedQuestID
    if preferredQuestID ~= 0 and not IsQuestInLog(preferredQuestID) then
        local ok, isWorldQuest = SafePCall(C_QuestLog and C_QuestLog.IsWorldQuest, preferredQuestID)
        if ok and isWorldQuest == true then
            local tasks = _G.C_TaskQuest
            local activeOK, active = SafePCall(tasks and tasks.IsActive, preferredQuestID)
            if not activeOK or active == true then
                return false, preferredQuestID
            end
        end
        preferredQuestID = nil
    end

    local closestQuestID = ResolveClosestQuest(preferredQuestID)
    if not closestQuestID then
        -- Missing Classic POI/distance data does not invalidate an accepted
        -- quest that the player already selected.
        if preferredQuestID and preferredQuestID ~= 0 then
            return false, preferredQuestID
        end
        closestQuestID = 0
    end

    return self:SetSuperTrackedQuestID(closestQuestID)
end

function QuestKing:OnQuestAccepted(questID)
    questID = NormalizeQuestID(questID)

    if questID == 0 then
        QueueTrackerRefresh(true)
        return
    end

    if QuestHasDistance(questID) and CanControlQuestSuperTrack() then
        pendingQuestID = nil
        self:FocusClosestQuest()
    else
        pendingQuestID = questID
    end

    QueueTrackerRefresh(true)
end

function QuestKing:OnPOIUpdate()
    if type(_G.QuestPOIUpdateIcons) == "function" then
        SafePCall(_G.QuestPOIUpdateIcons)
    end

    if not pendingQuestID then
        return
    end

    if not IsQuestInLog(pendingQuestID) then
        pendingQuestID = nil
        return
    end

    if CanControlQuestSuperTrack() and QuestHasDistance(pendingQuestID) then
        pendingQuestID = nil
        self:FocusClosestQuest()
        QueueTrackerRefresh(true)
    end
end

function QuestKing:PreCheckQuestFocus()
    SyncSuperTrackingCache()

    if activeSuperTrackedQuestID ~= 0 and not IsQuestInLog(activeSuperTrackedQuestID) and CanControlQuestSuperTrack() then
        self:FocusClosestQuest()
        return
    end

    if pendingQuestID and CanControlQuestSuperTrack() and QuestHasDistance(pendingQuestID) then
        pendingQuestID = nil
        self:FocusClosestQuest()
    end
end

function QuestKing:OnSuperTrackedQuestChanged(newQuestID)
    newQuestID = NormalizeQuestID(newQuestID)

    local previousQuestID = activeSuperTrackedQuestID
    SyncSuperTrackingCache()

    if newQuestID ~= 0 then
        activeSuperTrackedQuestID = newQuestID
    end

    if previousQuestID ~= 0 and activeSuperTrackedQuestID == 0 and CanControlQuestSuperTrack() then
        local ok, isWorldQuest = SafePCall(C_QuestLog and C_QuestLog.IsWorldQuest, previousQuestID)
        if ok and isWorldQuest == true then
            local questUtil = _G.QuestUtil
            if questUtil and type(questUtil.UntrackWorldQuest) == "function" then
                SafePCall(questUtil.UntrackWorldQuest, previousQuestID)
            elseif C_QuestLog and type(C_QuestLog.RemoveWorldQuestWatch) == "function" then
                SafePCall(C_QuestLog.RemoveWorldQuestWatch, previousQuestID)
            end
        end
    end

    if previousQuestID ~= activeSuperTrackedQuestID then
        QueueTrackerRefresh(true)
    elseif pendingQuestID and CanControlQuestSuperTrack() and QuestHasDistance(pendingQuestID) then
        pendingQuestID = nil
        self:FocusClosestQuest()
        QueueTrackerRefresh(true)
    else
        -- Map-pin selections can change while the quest focus ID stays zero.
        QueueTrackerRefresh(false)
    end
end
