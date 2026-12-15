# QuestKing 3.1.7 diagnostics

Use `/qk tracktrace` to follow a quest's native watch and focus. Use `/qk perf` to measure tracker work and check for errors. Both start off. Stopping keeps the results until you restart the recording, reset it, reload the UI or log out.

## Using the Diagnostics panel

Open **Options → AddOns → QuestKing → Diagnostics** or run `/qk options` and click **Diagnostics**. The page has separate controls for TrackTrace and profiling. You can run either tool alone or both together.

1. Leave **Quest ID** blank to trace all quests, or enter one positive ID such as `9349`. The filter changes only what QuestKing records. It leaves the actual quest watch and focus alone.
2. Click **Start Trace**. The ID locks while recording. Watch the quest, advance an objective and let the tracker update.
3. Click **Show Status** in the TrackTrace row to print the latest 12 records in chat. **Full Trace** prints up to 64 with available caller details.
4. Click **Stop Trace** before you change the filter. You can print either report after stopping. **Reset Trace** clears the history and keeps the current recording state and filter.

Starting again replaces the previous recording. Changing the field while stopped prepares the next trace. The `filter` in a printed report always describes the recording you are reading.

## Assigning shortcuts

After installing the update, restart the game so it can load the new `QuestKing/Bindings.xml` file. Open **Options → Keybindings → QuestKing**. Every action starts unassigned. Choose any keys you want and save them using the game's controls.

| Action | What it does |
| --- | --- |
| Open QuestKing Options | Open the main settings page outside combat. |
| Open QuestKing Diagnostics | Open the recording controls outside combat. |
| Collapse or Expand Tracker | Use the normal minimize or restore action. Shift in the shortcut leaves the tracker position unchanged. |
| Cycle Tracker Mode | Switch between quests, achievements and combined mode. |
| Refresh Tracker | Request a full tracker update through the existing update queue. |
| Start or Stop TrackTrace | Start with the current Quest ID field, or stop and keep the recorded history. |
| Print TrackTrace Status | Print the summary and latest 12 records. |
| Print Full TrackTrace | Print the full retained history. |
| Start or Stop Profiling | Start a new profile, or stop and keep the counters. |
| Print Profiler Status | Print refresh, scan, timing and error information. |

**Quick check after installation**

- [ ] Bind **Open QuestKing Diagnostics** and **Start or Stop TrackTrace** to unused keys. Close Options, then use the first key to reopen Diagnostics.
- [ ] Enter the ID of a watched quest, close Options and use the toggle key once. Check that chat confirms the correct ID. Advance an objective and print the status.
- [ ] Stop with the same key. Check that **TrackTrace** reads **Off**, the ID is editable and **Full Trace** still prints the recorded events.
- [ ] Run `/qk pref on` and check that only profiling starts. Stop it with **Stop Profiling**. Check that the trace is unchanged.
- [ ] Test a Shift-modified tracker toggle, then restore the tracker. Check that its position stayed fixed. Remove any temporary key assignments.

## Quick capture with chat commands

1. Run `/qk perf on`, then `/qk tracktrace on`. For a specific quest, use its ID, for example `/qk tracktrace on 9349`.
2. Watch and focus a quest. Advance an objective, including one in combat when possible. Let the tracker finish updating.
3. Run `/qk tracktrace status`. Look for the quest ID, `watched=yes` and your intended `focus`. Check the latest `refreshed` entry and the current `now` sample.
4. Turn the quest in and let the tracker update. Run `/qk tracktrace off` and `/qk perf off`.
5. Run `/qk tracktrace status` and `/qk perf status`. Copy both reports before reloading. For a suspected watch loss or repeated focus changes, capture `/qk tracktrace full` as well.

For performance comparisons, run `perf` alone under the same conditions. Collecting watch samples and caller information takes additional work.

## Tracking commands

| Command | Result |
| --- | --- |
| `/qk tracktrace on` | Start a new trace. Sample the current focus and follow the quests named in events. |
| `/qk tracktrace on 9349` | Follow quest 9349. Other focus selections stay visible. This does not change your in-game focus or watch. |
| `/qk tracktrace status` | Show the summary, latest 12 records and a live sample when running. Reading status leaves history intact. |
| `/qk tracktrace full` | Show up to 64 retained records in time order, including available callers for removals and focus changes. |
| `/qk tracktrace reset` | Clear the trace and keep the current filter and recording state. An active trace takes a fresh baseline. |
| `/qk tracktrace off` | Take a final sample and stop recording. |

The trace keeps up to 64 observations and comparison state for up to 64 distinct quests. It checks affected IDs after the existing tracker refresh. It never initiates another refresh. `overwritten` counts displaced records. `filtered` counts other quest IDs skipped by the filter. If older comparison states are displaced, the report gives that count separately.

| Field | How to read it |
| --- | --- |
| `quest` and `eventID` | The sampled quest and the ID Blizzard supplied. A generic log update has no quest ID. A missing watch-list ID appears as `eventID=?`. |
| `watched` and `added` | The native watch state and the watch-list event direction. `added=no` means a removal notification. `?` means unknown. |
| `focus` and `previousFocus` | The current and previous observed supertracked quest IDs. Zero means no quest focus. A failed read appears as `?`. |
| `log` and `row` | The log index and whether QuestKing requested a normal quest row. A row can remain requested while the native watch is off. Visibility also depends on tracker mode, collapsed sections and combat layout. |
| `watchTimer` | Classic watch duration. `permanent(999)` means the watch does not expire. A numeric duration uses seconds. `none` means no matching entry, and `n/a` means the timer list is unavailable. Timed quest deadlines are separate. |
| `watch yes->no in log` | A watch was present and later read as absent while the quest still had a log index at refresh or stop. An observed turn-in or quest removal ends this check. Manual untracking can produce the same transition. |
| `remove call seen` | A monitored removal API ran for that quest. Inspect the full trace for callers. A missing call leaves the cause unresolved. |
| `focusEvent`, `failedHooks`, `captureErrors` | The observed registration and any instrumentation failures. Missing coverage limits what the trace can establish. |

## Profiling commands

The **QuestKing → Diagnostics** panel uses the same four actions. `/qk pref`, `/qk profile` and `/qk profiler` are aliases for `/qk perf`.

| Command | Panel button | Result |
| --- | --- | --- |
| `/qk perf on` | Start Profiling | Clear counters and start a new session. |
| `/qk perf status` or `/qk perf r` | Show Status | Print results in chat. |
| `/qk perf reset` | Reset Counters | Clear counters and preserve recording state. |
| `/qk perf off` | Stop Profiling | Freeze counters and duration. Work pending at stop stays marked pending. |

- **Queue.** `requests` counts requests received during the session. `coalesced` counts those merged into a pending update. `carry-in` marks a batch already pending at start or reset. Normally, requests minus coalesced plus carry-in equals refreshes plus pending.
- **Outcomes.** `refreshes` counts attempts. Completed, aborted and unfinished attempts are reported separately. Aborted quest rendering can request one recovery update. An unfinished attempt may still be running when sampled.
- **Timing.** Average, last and maximum use valid high-resolution samples from completed refreshes. Aborted samples have a separate time total. Missing or backward clock readings increment invalid timings. `n/a` indicates no usable sample or denominator. The peak's first request and first quest event give context for a merged batch.
- **Quest events.** The ratio divides refresh attempts associated with a synchronous quest-event request by observed quest events. Multiple events may share one batch. Some events trigger no work. Recovery events and non-player unit updates are excluded. Asynchronous work remains visible under request reasons.
- **Combat.** Combat-origin batches include a request made from a quest event in combat. The separate execution count samples combat at the start of the refresh. A deferred layout can be expected when a protected row needs to move.
- **Scans.** A quest-log pass counts a started traversal, including an empty or early-exit pass. Population, header checks, Mists validation and AutoComplete are separated. Other passes include popup and closest-quest searches. A full rebuild can use only watched IDs. A cached update can still inspect headers.
- **Objectives.** Objective scans count valid quest or task list construction attempts, including tooltip requests. Indexed reads count indexed list attempts. Modern reads count `GetQuestObjectives` calls, including bonus objectives. Individual `GetQuestObjectiveInfo` calls have a separate count.
- **Errors.** Check aborts, unfinished attempts, caught errors, blocked and forbidden actions. The action counters include only reports naming QuestKing. The last operation is shown when readable. This covers observed events and instrumented calls. A clean report cannot establish that the whole UI is taint-free.
