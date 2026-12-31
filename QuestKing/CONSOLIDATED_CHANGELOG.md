# QuestKing Consolidated Changelog

## 3.1.7 Campaign marker removal (2026-12-31)

- Remove the redundant inline campaign quest classification icon from
  accepted/tracked and available campaign quest titles. The Campaign
  section header remains the tracker classification identifier.
- Remove the obsolete campaign atlas lookup, fallback texture, sizing,
  vertical-offset and cache code. This supersedes the marker alignment
  hotfix; no new settings, frames, events or timers are needed.
- Preserve other quest-type prefixes, availability/completion indicators,
  tooltip information, quest classification, sorting, objective layout,
  tracking and interaction behavior.
- Keep all other cumulative changes from the Campaign Marker Alignment
  Hotfix release. No TOCs or libraries changed. Live-client validation
  is pending.

## 3.1.7 Campaign quest marker alignment hotfix (2026-12-31)

- Give the inline campaign quest marker clearance from the objective below it.
  Size it from the active font and title height, with a small vertical offset.
  Apply the same sizing to the fallback book texture.
- Preserve the existing campaign atlas, title text, quest level prefix, row
  spacing and marker cache. Both tracked and available campaign rows use
  the adjusted prefix. No new frames, timers, events or protected UI calls.
- Based on the cumulative Classic Dungeon Bosses full release. No TOC or
  library changes. In-game visual confirmation on Retail 12.1.7 is pending.

## 3.1.7 Dungeon boss progress for Forever, Classic Era and BCC (2026-12-15)

- Added **Show dungeon bosses** to **Scenario, Dungeon & Raid Content** on
  Forever, Classic Era and Burning Crusade Classic. It defaults to on.
  The boss list appears above quests in Combined and Quests views.
- Added fallback rosters for 19 shared dungeon maps, nine Forever maps and
  16 Burning Crusade maps. Stormwind Stockade tracks five regular bosses.
  The rare Bruegal Ironknuckle does not count toward the five.
- Use matching journal, active instance and group finder data when available.
  Count confirmed deaths and successful encounters once. Ignore unrelated
  kills and failed encounters. Hide rows already shown by QuestKing's current
  scenario objectives. Keep the other objectives and quests visible.
- Show **Pending** until a kill or a live status is available. Keep confirmed
  kills across a UI reload on the same map and difficulty. Clear local progress
  on departure or a fresh login. Multi-creature fights discard partial kills
  between attempts.
- Reuse the existing watch rows and refresh queue. Listen for creature deaths
  only while tracking an applicable dungeon. No timer or combat log scan was
  added. MoP dungeon and raid behavior remains separate. TOCs and libraries
  are unchanged. Lua 5.1 simulations passed. In-game testing is pending.

## 3.1.7 MoP Classic raid progress (2026-12-15)

- Added raid boss progress above the quest list in Combined and Quests
  views on MoP Classic 5.5.4. The previous boss list skipped raids that
  had no scenario objectives. The new list works on every raid difficulty.
- Added **Show raid bosses** under **Scenario, Dungeon & Raid Content**.
  The new setting defaults to on and works independently of dungeon bosses,
  scenario objectives and completed quest objectives.
- Read the full raid roster across floors from the Encounter Journal or map.
  Use the active wing when Raid Finder provides a list. Keep weekly loot
  eligibility separate from the group's progress.
- Check the active instance lock or a saved raid matching the instance and
  difficulty. Update on confirmed kills, ignore wipes and duplicate reports,
  and clear progress on exit. Show Unknown when a status is unavailable.
  No recurring timers or extra quest scans were added.
- Kept dungeon tracking, Proving Grounds waves and Abundance fixes. No
  changes to TOCs or libraries. Lua 5.1 simulations passed. Confirm in
  Siege of Orgrimmar after a kill and again after a UI reload.

## 3.1.7 MoP Classic dungeon bosses (2026-12-15)

- Added a separate boss list above watched quests for MoP Classic 5.5.4
  dungeons on all difficulties, including Normal, Heroic and Challenge Mode.
  The list shows each boss and how many the group has defeated. It remains
  visible when completed quest objectives are hidden.
- Added **Show dungeon bosses** to **Scenario, Dungeon & Raid Content** in
  QuestKing settings. It is enabled by default on MoP Classic.
- Read the dungeon's Encounter Journal entries and fall back to map pins
  when needed. Refresh on encounter and instance events. A wipe does not
  advance the count. Show Unknown when completion data is unavailable.
- Keep kills in memory for the current visit. Read the client's progress
  again on entry or reload. Clear the list on exit and reset it on a new
  Challenge Mode attempt. No recurring timer or extra quest scan is needed.
- Preserved Challenge Mode objectives and timer, Proving Grounds waves,
  Abundance updates and deselection. No TOC or library changes.
- Lua 5.1 simulations passed. In-game confirmation remains open, especially
  for a reload in the middle of a Normal dungeon.

## 3.1.7 Proving Grounds wave timer (2026-12-15)

- Keep the Proving Grounds header and scenario row in place when the preparation
  countdown ends. Display the wave number and its remaining time in minutes and
  seconds without requiring a new row during combat.
- Read Blizzard's timer ID at wave start. Recover the active timer after a reload
  and retry up to three times if the wave details and elapsed time arrive apart.
  Keep ordinary scenario objectives available until a wave timer is confirmed.
- Use Blizzard's per-wave duration and elapsed time. Preserve the Endless score
  across tracker refreshes, reserve room for the bar and stop updating a
  released timer. No extra quest scans run on countdown ticks.
- Retain the Abundance timer and deselection fixes. No TOC or library changes.
- Lua 5.1 simulations passed for MoP Classic 5.5.4 and Retail 12.1.7. The reported
  MoP Classic trial still needs an in-game retest.

## 3.1.7 Abundance timer refresh (2026-12-14)

- Refresh the selected activity's timed text once per second using Blizzard's
  localized widget text. The watch now advances while the character is idle.
- Read the widget data passed to UPDATE_UI_WIDGET so changes to the selected
  activity reach the watch. Ignore widget updates from unrelated sets.
- Update changed text in place. Reuse one timer, skip reads while the row is
  hidden, and stop when the pin is deselected or the timed row is removed.
- Preserve the Abundance Deselection Fix and all earlier changes. The Lua 5.1
  simulation passed. In-game validation remains open.

## 3.1.7 Area POI deselection refresh (2026-12-13)

- Refresh activity rows when SUPER_TRACKING_CHANGED leaves the quest focus ID
  unchanged. Area POI selection and deselection can both have quest focus zero.
- Let Blizzard's existing second-click ClearAllSuperTracked action remove the
  selected activity row on the next tracker refresh.
- Include preceding Abundance activity, world quest toggle and Forever fixes.

## 3.1.7 Selected Area POI activity tracking (2026-12-13)

- Display the selected Area POI in an Activities section, including Abundance:
  Skinning Den. Resolve data from the displayed map, player map or last resolved
  activity map so selecting a distant activity and closing the map remains usable.
- Render available description and supported text/status-bar widget data from
  the POI tooltip and icon widget sets. Refresh on matching widget changes and
  Area POI updates, and remove the row when map-pin tracking ends.
- Reuse tracker rows and feature-check APIs for clients without Area POI tracking.
- Include all world quest click-toggle, focus, unwatch and Forever map mitigation
  changes from the preceding builds. In-game Abundance validation is pending.

## 3.1.7 World quest click toggle (2026-12-13)

- When world quest navigation focus is cleared, remove that world's quest watch.
  This makes a second normal Blizzard map-pin click remove the tracker entry.
  Explicitly clearing world quest focus also removes its watch.
- Require nearby world quests discovered through GetTasksTable to be watched
  before adding them to QuestKing's quest population.
- Include the preceding focus, unwatch-menu and Forever map mitigation changes.

## 3.1.7 World quest focus and unwatch follow-up (2026-12-13)

- Restore the world quest focus guard missing from the uploaded TrackTrace and
  Keybindings base. Preserve selected active world quests without regular log
  entries while retaining focus recovery for removed regular quests.
- Make world quest Track/Untrack menu actions use the watch list and existing
  world quest tracking APIs. Regular quest navigation focus keeps its existing
  menu behavior.
- Include the Forever popup-details map mitigation and all uploaded diagnostics
  and keybinding changes. Live world quest interaction retesting is pending.

## 3.1.7 Forever quest map taint mitigation (2026-12-13)

- Route Forever quest-row clicks and Open Quest Details through the popup-details
  handling already used on Retail.
- Suppress the legacy Open Quest Map action and map-only campaign fallback on
  Forever, whose map uses protected pooled pins. Update the associated tooltips.
- Retain campaign quest-offer focus and all existing diagnostics and keybindings.
- Live verification of the reported combat SetPassThroughButtons block is pending.

## 3.1.7 TrackTrace controls and QuestKing keybindings (2026-12-13)

- Add TrackTrace to **QuestKing → Diagnostics** alongside the profiler. Start,
  stop, show status, print the full trace or reset the trace from the panel.
- Accept an optional quest ID. Validate the filter before starting and lock it
  while recording. Keep buttons and recording indicators in sync with chat
  commands and shortcuts.
- Add ten unassigned actions under **Options → Keybindings → QuestKing** for
  settings, tracker controls, TrackTrace and profiling. Preserve the tracker's
  position when a collapse shortcut uses Shift.
- Keep both diagnostics off by default and reuse the existing recording paths.
  Add no polling, saved settings, TOC edits or changes to shared libraries.
- Built on the December 13 diagnostics build. Offline Lua 5.1 tests exercised
  all ten actions and both settings paths with six supplied client snapshots.
  In-game key assignment and visual verification remain pending.

## 3.1.7 Tracking trace and profiler diagnostics (2026-12-13)

- Capture Classic and modern focus events, retain watch-list direction and
  distinguish unreadable state from an unwatched quest. Show Blizzard watches,
  QuestKing row requests and Classic watch expiry separately.
- Add optional quest filtering, per-quest watch transition checks after existing
  refreshes, a 64-record history, read-only status, full caller output and reset.
- Separate completed refresh timing from aborts, retries and invalid samples.
  Attribute coalesced requests to quest events, separate combat origin from
  execution and identify work queued before a reset.
- Count actual log passes and objective reads. Report caught failures and
  Blizzard action restrictions naming QuestKing during profiling.
- Accept /qk pref as an alias for /qk perf. Keep both diagnostics off by default.
  Add no polling timers, saved settings, TOC changes or library changes.
- Built on the December 11 cumulative quest-level release. Lua 5.1 simulation
  passed across six supplied client configurations. Live validation is pending.

## 3.1.7 Quest level display options (2026-12-11)

- Add independent watch-window checkboxes for quest-level prefixes and difficulty-colored titles. Both default to off.
- Show known quest levels in quest tooltips regardless of watch-window settings.
- Use the client difficulty color for in-progress quest titles and retain completion and failure colors.

## 3.1.7 Classic Era Shrine Bauble support (2026-12-05)

- Consolidate verified Classic quest-use item associations into a shared lookup.
- Show Shrine Bauble (15877) for Trial of the Lake (28 and 29) when carried and native special-item data is absent. Preserve the Horn of Awakening and reusable item persistence.
- Exclude unrelated Shiny Bauble fishing lure (6529). Retain existing timer, secure button and combat behavior.

## 3.1.7 Cumulative reusable quest item persistence (2026-12-05)

- Rebase persistence on the December 1 Horn of Awakening full release, retaining the timer display, labels, Blizzard timer suppression, font and position fixes.
- Remember native quest-item associations and the existing Classic Era horn fallback while carried or equipped, including after quest completion until turn-in.
- Reuse the existing bag-item secure action, cooldown and tooltip paths; clear associations on acceptance, removal and turn-in and refresh on inventory/equipment events.
- No new polling timers; TOCs and libraries unchanged. Live validation pending.

## 3.1.7 Classic Era Horn of Awakening hotfix (2026-12-01)

- For The Sleeper Has Awakened, show the carried Horn of Awakening on the
  quest row when Classic Era omits its quest-item link. Bag updates refresh
  the button after pickup or loss. Left-click uses the existing secure item action.

## 3.1.7 Classic Era quest timer labels R3 (2026-12-01)

- Label the quest countdown as time remaining and show explicit minute and
  second units inside the bar, including zero values. Use the client’s
  localized labels and update the displayed text when the whole second changes.

## 3.1.7 Classic Era quest timer display follow-up (2026-12-01)

- Hide Blizzard’s standalone Quest Timers window on Classic Era, including
  when Blizzard loads it after QuestKing.
- Center the remaining time above the timer bar fill and border. Size the
  bar for the configured font and refresh the caption layer when reusing a bar.

## 3.1.7 Classic Era quest timer hotfix (2026-12-01)

- Build on the November 30 Font and Position hotfix and carry its changes forward.

- Display the client’s remaining time beneath each active timed quest in the
  watch window, including The Sleeper Has Awakened. Match timers by quest ID
  and reuse the existing countdown bar between quest-log updates.

## 3.1.7 Tracker position persistence hotfix (2026-11-30)

- Save the tracker's equivalent top anchor after dragging or capturing its
  position. Center and bottom anchors previously restored against the short
  login frame, moving the header downward when quest rows returned.
- Reanchor to that same top edge after a drag without changing its screen
  position. Preserve the horizontal anchor, lock state and combat deferral.
- Reproduce a 331-unit downward reload displacement with the old center
  anchor. Pass 1,643 Lua 5.1 position cases covering anchor combinations,
  scales, repeated reloads, resizing, lock state and combat deferral; compile
  all 25 Lua files. Live confirmation remains required.
- Keep the font outline correction and previous tracking fixes included.
  Existing center/bottom saves do not contain the old frame height: place the
  tracker at the desired location once to replace an affected legacy save.
- Keep all TOC files and bundled libraries unchanged.

## 3.1.7 Font outline compatibility hotfix (2026-11-30)

- Convert the saved Font Outline value `NONE` to an empty flags string before
  calling `SetFont`. Classic Era 1.15.9 build 70576 rejects the literal `NONE`
  flag during tracker and quest-row refreshes.
- Apply the same conversion to tracker headers, quest/objective rows, progress
  bars, timer bars, challenge timers and QuestKing-owned PetTracker text.
- Preserve the existing None option and saved selection, valid outline and
  monochrome combinations, and live font changes. Add no timers or scans.
- Reproduce the original failure in six font paths and pass 117 Lua 5.1
  behavior checks, including live style changes and pooled-row reuse. Compile
  all 25 Lua files; live confirmation on the affected client remains required.
- Keep all TOC files, bundled libraries and objective-tracking logic unchanged.

## 3.1.7 Objective-progress tracking follow-up R3 (2026-11-08)

- Stop scheduling automatic quest refocus from `QUEST_WATCH_UPDATE`. This
  event reports ordinary objective progress, not just quest completion. The
  old post-refresh refocus could clear the active quest or select another
  quest when Classic POI/distance data was unavailable or changed.
- Retain an accepted active quest when an explicit closest-quest lookup has
  no usable distance candidate. Preserve intentional untracking and normal
  focus recovery after the selected quest leaves the log.
- Add `/qk tracktrace on|off|status` for optional diagnosis. The trace records
  native watch calls, focus changes, relevant quest events, combat state and
  removal/setter callers in a bounded 24-entry buffer. It is disabled by
  default, adds no polling timer and retains captured entries when stopped.
- Reproduce R2's objective-event focus clear under Lua 5.1 with and without
  a Blizzard watch: each reproduction causes one extra quest-log scan.
  Verify R3 through the real quest-event dispatcher and refresh queue across
  Era/BCC and modern API simulations, combat and noncombat progress, missing
  distance data, explicit untracking, focus changes, completion and turn-in.
- Keep the R2 watch-timer correction, consolidated history, TOC files and
  bundled libraries intact. Live confirmation on the affected client remains
  required.

## 3.1.7 Classic watch persistence follow-up R2 (2026-11-08)

- Correct the quest-event handler's compatibility lookup to use the shared
  `Compatibility.Common` helpers. Acceptance auto-watches previously bypassed
  the first watch-persistence correction and could still become temporary
  watches after objective progress.
- On Classic Era and BCC, also synchronize an already-watched quest during
  acceptance so another acceptance handler cannot leave its native timer
  metadata missing. Preserve the existing behavior on other clients.
- Route event-driven watch removal and quest ID/index resolution through
  the same shared helpers used by the quest context menu.
- Reproduce the missed acceptance path with both supplied Classic clients'
  Blizzard auto-watch functions. Validate repeated objective progress, native
  manual watches, a simulated 601-second wait, explicit untracking, watch
  limits, log-index changes and turn-in under Lua 5.1.
- Immediate loss of an already permanent Blizzard watch was not reproduced
  in the local simulation. In-game confirmation of the reported tracking
  regression remains required; an idle profile does not validate that behavior.
- Keep TOC files and bundled libraries unchanged.

## 3.1.7 Classic watch persistence hotfix (2026-11-07)

- Mark watches created through the shared QuestKing helper permanent in
  Classic Era and BCC's native watch-timer list. The R2 follow-up also routes
  quest-acceptance auto-watches through this helper.
- Remove matching native timer entries when explicitly unwatching a quest,
  and discard duplicate timer entries for that quest when watching it again.
- Verify the native watched flag before changing timer metadata. Leave other
  temporary auto-watches and modern-client tracking behavior unchanged.
- Reproduced the expiry sequence with the supplied Blizzard watch functions
  and checked the correction in a local regression simulation. Live BCC
  objective-progress, watch-persistence and unwatch validation remains required.

## 3.1.7 Raid mode removed (2026-11-07)

- Remove the Raids selection from the watch-window mode cycle and slash
  commands. The available modes are Quests, Achievements and Combined.
- Migrate characters with a saved Raids selection to Combined when their
  settings load or the tracker refreshes.

## 3.1.7 Mists Classic header refresh fix (2026-11-06)

- The live expand-all test isolated the idle feedback to native quest-log
  header expansion and restoration. Switching objective readers alone did
  not resolve the loop.
- Check that every accepted quest is readable before changing Mists Classic
  headers. Complete logs retain their current collapsed state during scans.
- When the legacy log omits collapsed quests, expand those headers and keep
  them expanded so subsequent objective and item reads use a stable log.
- Add native header expansion and restoration counters to `/qk perf status`.
- Validate with collapsed native headers, idle profiling, combat objective
  advancement and achievement tracking on the live Mists Classic client.

## 3.1.7 Mists Classic idle refresh candidate (2026-11-06)

- Prefer the live indexed quest-log objective APIs for accepted Mists Classic
  quests and quest-start item matching. Treat a successful zero objective count
  as valid and retain fallback reads when indexed data is unavailable.
- Add elapsed time, refreshes per second, objective read source counts and
  individual quest event totals to `/qk perf status`.
- The paused-handler test isolated feedback through the quest refresh path.
  Confirm this corrective candidate with a 60-second idle run, combat objective
  progress and tracked achievement changes on Mists Classic.

## 3.1.7 Mists Classic achievement tracking follow-up (2026-11-05)

- Read tracked achievements through the same Classic API used by Blizzard's
  achievement panel and tracker. This restores the data QuestKing needs
  to show tracked achievements at login and after tracking changes.
- Keep achievement updates within QuestKing's tracker without forcing the
  Blizzard watch frame to refresh.

## 3.1.7 Achievement tracker taint hotfix (2026-11-05)

- Removed the direct Blizzard watch frame refresh from achievement tracking
  changes to avoid tainting the popup count reported on Mists Classic.
- Kept QuestKing's tracked achievement refresh and Blizzard's Achievements
  panel refresh.

## 3.1.7 Quest context-menu hotfix (2026-11-05)

- Use Blizzard's native context menu for accepted quests and campaign
  continuation hints when the client provides it. This avoids the legacy
  dropdown globals implicated in the Classic Era right-click taint log.
- Preserve quest details, the Classic quest map action, tracking, sharing,
  native abandon confirmation, and campaign Stop Tracking. Clients without
  the native menu API use the existing legacy fallback.

## 3.1.7 Quest-item range hotfix (2026-11-04)

- Guarded the generic item range check during combat to prevent the tracker
  from calling a restricted API when a quest-log index is unavailable.
- The quest-specific range check still takes priority. When combat suppresses
  the fallback, the range marker is hidden until a range result is available.

## 3.1.6 — Campaign quest title icons (2026-10-11)

- Updated the release version to 3.1.6 in all six client TOC files.
- Replaced the repeated `[Campaign]` title prefix with a compact Blizzard
  campaign icon before each accepted campaign quest and next-campaign hint.
- Kept the Campaign section header and added the existing "Campaign quest"
  tooltip label to next-campaign hints.
- Matched icon size to the tracker font, cached the markup, and used a book
  icon when the client does not provide Blizzard's campaign atlas.

## 3.1.1 Phase 8 cleanup — Native abandon confirmation restored

- Confirmed that the reported unprompted abandonment originated in another
  addon and removed QuestKing's temporary custom confirmation dialog.
- Restored Blizzard's native `ABANDON_QUEST` and
  `ABANDON_QUEST_WITH_ITEMS` dialogs, including quest-item loss warnings.
- Kept next-frame popup creation and the single pending-request guard so one
  context-menu action cannot dispatch duplicate confirmations.
- Preserved selected-quest restoration and Classic-family fallback behavior.
- Left TOCs, loader order, XML, bundled libraries, SavedVariables, scrolling,
  combat reconciliation, and all unrelated tracker behavior unchanged.

## Project outcome

QuestKing was advanced from the audited 3.0.24 line through the complete
recommended remediation sequence. The current beta is on the 3.1.7 line.

## 3.1.1 Phase 8 — Scroll-fix package validation

- Used `QuestKing_3.1.1_Phase_7_Watch_Frame_Height_Scroll_Fix.zip` as the
  release base, retaining its maximum-height setting, clipped scroll area,
  fixed titlebar, pooled rows, secure quest-item buttons, and PetTracker layout.
- Checked the complete archive, all six existing loader manifests, 27 exact-case
  load paths, 25 Lua sources, two XML files, and the six newly supplied client
  interface snapshots.
- Updated the release-readiness matrix and corrected the previous note that
  counted 27 Lua files; there are 27 load entries, including the two XML files.
- Retained every production file and `.toc` byte-for-byte. No libraries or
  client-specific metadata were changed.
- Status: **release candidate; live client testing remains required**, with
  scroll overflow, combat reconciliation, and the WoW Forever client as the
  principal runtime checks.

## 3.1.1 Phase 7 — Watch frame height and scrolling

- Added a saved maximum watch-frame height and relabeled the existing row-width
  control as Watch Frame Width. The frame also stops above the screen bottom.
- Added a clipped scroll area, mouse-wheel scrolling, and an overflow scrollbar
  while keeping the titlebar fixed and preserving scroll position on refresh.
- Included quest rows, secure quest-item buttons, and the PetTracker section in
  the same scroll area. Protected scrolling and resizing wait until combat ends.
- Kept all packaged TOCs, XML, fonts, textures, and external libraries unchanged.

## Phase 1 — Protected mouse and combat updates

- Removed the tracker-wide combat refresh stop.
- Continued non-protected text and objective updates during combat.
- Narrowly deferred protected mouse, secure attribute, anchor, and visibility
  changes.
- Added deterministic post-combat reconciliation for pooled rows and quest
  item buttons.

## Phase 2 — Live option propagation

- Applied saved font, row, objective, item-button, background, border, and drag
  settings to existing tracker elements without `/reload`.
- Unified completed-objective display semantics across normal, progress-bar,
  scenario, and bonus-objective rows.

## Phase 3 — Quest right-click and tracking

- Added one context menu per selected quest.
- Consolidated Focus and watch-list controls into one **Track Quest / Untrack
  Quest** action, eliminating the duplicate Active Quest behavior.
- Uses navigation supertracking where supported and an explicit quest-watch
  fallback on Classic-family clients without supertracking.
- Preserved quest details, quest map, sharing, abandon, and duplicate-open
  guards without generating menu rows for party members.

## Phase 4 — Bonus-objective classification

- Used `GetTaskInfo()`'s `displayAsObjective` result for header selection.
- Stopped treating legacy objective-count return values as task
  classification or structured objective metadata.
- Reused each admitted task's population-time `GetTaskInfo()` values for
  visibility, objective count, and header selection.
- Kept true bonus objectives under Bonus Objectives while normal task
  objectives use the normal objective header.

## Phase 4 Retail Area POI taint hotfix

- Removed the duplicate Mainline quest-map opener that bypassed the existing
  compatibility safety rule and rebuilt Blizzard's pooled map pins from a
  QuestKing click path.
- Routes Mainline quest clicks to popup details and omits **Open Quest Map**
  there; Classic-family clients retain their guarded legacy map action.
- Blocks only the Mainline map-ID fallback for campaign continuation rows;
  accepted-quest and QuestOffer supertracking remain unchanged.
- Leaves Blizzard GameTooltip, Area POI, UIWidget, LayoutFrame, TOC, XML, and
  library files untouched.

## Phase 5 — Scenario rewards and display

- Corrected `SCENARIO_COMPLETED` to consume `questID, xp, money`.
- Mapped documented modern scenario fields and guarded legacy fallbacks.
- Corrected bonus-step, weighted-progress, timed-content, reward, hover, and
  pooled-bar behavior.

## Phase 6 — Classic tracker population

- Added Automatic, Watched Only, and All Accepted population policies.
- Kept Classic-family accepted quests visible by default while Mainline remains
  watch-list based.
- Unified row population, title counts, dimming, failed state, and
  duplicate-suppression sources.

## Phase 7 — Performance and refresh frequency

- Added one 50 ms event-burst refresh coordinator.
- Removed duplicate broad event subscriptions and unnecessary full scans.
- Added targeted population, objective, achievement, bag, and item-button
  invalidation.
- Added keyed pooled-row reuse, layout generations, startup population
  recovery, failure containment, and the `/qk perf` profiler.

## Post-Phase 7 corrections

- 3.0.40 restored tracker titlebar and population visibility after the initial
  Phase 7 optimization.
- 3.0.41 separated World Quests from bonus-objective classification and removed
  the raw `(109)e` fallback presentation.
- 3.0.42 attached World Quest Tracker beneath QuestKing without reparenting or
  polling, while preserving World Quest Tracker ownership and native fallback.

## Phase 8 — Packaging and cross-version validation

- Added explicit Mainline, Classic Era, TBC, Cataclysm, and Mists flavor TOCs.
- Replaced the release-builder version placeholder with `3.0.43`.
- Validated Lua 5.1 syntax, XML, exact-case load paths, dependency declarations,
  SavedVariables, archive root structure, ZIP integrity, and packaged-source
  equality.
- Completed a static matrix against all seven supplied Blizzard builds.

## Post-Phase 8 Mainline tooltip taint correction

- Removed Mainline calls that populated QuestKing's private tooltip through
  `SetHyperlink`, `SetItemByID`, or `SetQuestLogSpecialItem`.
- Reads item tooltip text through `C_TooltipInfo` and renders only sanitized
  text lines into the QuestKing-owned tooltip.
- Prevents QuestKing from registering private tooltip widgets with Blizzard's
  global `UIWidgetManager`.
- Leaves Blizzard `GameTooltip`, Area POI tooltips, widget templates, and
  secret dimension calculations unmodified.
- Preserves the legacy population path on Classic-family clients.

## Post-Phase 8 protected mouse-propagation correction

- Removed `SetPropagateMouseClicks(false)` from pooled row and title-button
  creation.
- Preserved normal row/title clicks and the quest-ID context-menu debounce.
- Avoids calling the protected and restricted propagation API during tracker
  population, including bonus-objective row creation.

## Post-Phase 8 Mainline tooltip ownership isolation

- Replaced Mainline `GameTooltipTemplate` use with an ordinary QuestKing-owned
  frame and addon-owned FontStrings.
- Removed QuestKing tooltip creation and cleanup from Blizzard
  `GameTooltip`, `TooltipComparisonManager`, `ShoppingTooltip`, embedded item
  tooltip, and UI widget state.
- Retained read-only `C_TooltipInfo` retrieval and secret-value filtering.
- Preserved QuestKing tooltip text, double-line objectives, reward icons,
  scaling, and Right, Left, Cursor, Top, and Bottom anchors.
- Preserved the legacy `GameTooltipTemplate` path on Classic-family clients.

## Post-Phase 8 Mainline tooltip font initialization

- Established and verified both fonts on every addon-owned Mainline tooltip row
  before the first `FontString:SetText()` call.
- Retained Blizzard tooltip font objects when they provide a usable font and
  otherwise falls back to QuestKing's packaged Source Sans Pro fonts.
- Prevented a failed font assignment from entering the tooltip line pool's
  active layout.
- Preserved the Classic-family tooltip implementation unchanged.

## Post-Phase 8 Mainline tooltip render-result propagation

- Propagated the actual Boolean result from addon-owned `AddLine` and
  `AddDoubleLine` calls through the protected tooltip-data rendering boundary.
- Prevented a successful `pcall` from being misinterpreted as a successfully
  rendered line when font initialization rejected the row.
- Prevented empty item tooltips from being shown after every candidate line
  was safely rejected.
- Preserved the Mainline ownership boundary, secret-value filtering, and the
  Classic-family legacy tooltip path.

## Post-Phase 8 pooled-row creation mouse-state hardening

- Routed initial pooled-row body and title-button mouse states through the
  existing combat-safe setter.
- Removed the two direct `EnableMouse` calls from `WatchButton:Create()`.
- Records each cached mouse state only after the underlying protected API call
  succeeds, leaving blocked creation-time states pending for the existing
  post-combat reconciliation path.
- Preserved click registration, ordinary row/title behavior, stable-parent
  secure item buttons, and all tooltip ownership corrections.

## Post-Phase 8 campaign continuation compatibility

- Corrected unaccepted campaign navigation to use QuestOffer map-pin
  supertracking rather than accepted-quest focus.
- Added continuation right-click Stop Tracking behavior with bounded
  per-character suppression cleanup.
- Restored documented campaign classification and parent-header fallbacks.
- Paired Blizzard's accepted-quest count with the accepted-quest capacity.
- Added targeted quest-line and major-faction invalidation without campaign
  polling, removed one duplicate acceptance refresh, and reused population
  fingerprint scratch tables.

## Current status

QuestKing 3.1.1 is a cross-version release candidate. Final release-ready
status requires live-client completion of the matrix recorded in
`RELEASE_READINESS_REPORT.md`.

## Feature Coverage Phase 5 — Scenario rewards and display

### Panel verdict

- The existing scenario reward payload, modern scenario-field mapping,
  bonus-step routing, weighted progress, reward pooling, and event-driven
  challenge updates remain correct.
- One source-proven Classic-family challenge-timer defect remained: QuestKing
  treated Blizzard's medal-time table as three scalar returns and could route
  Mists challenge content through the Retail Mythic+ presentation.
- The correction is limited to the challenge-timer compatibility path. The
  Phase 4 Retail Area POI taint hotfix remains byte-for-byte unchanged.

### Corrections

- Normalized `C_ChallengeMode.GetChallengeModeMapTimes()` as its documented
  table return while retaining compatibility with historical scalar returns.
- Uses the instance map ID for Classic medal-time queries and falls back to the
  challenge-map ID only when the instance ID is unavailable.
- Selects the modern Mythic+ timer only when the modern keystone API exists;
  Classic-family clients retain their medal-threshold presentation.
- Corrected the capability-free timer-type fallbacks to Blizzard's documented
  values: Challenge Mode `1` and Proving Grounds `2`.
- Corrected each legacy medal segment to begin at the next faster threshold,
  matching Blizzard's reverse medal traversal.
- Corrected the three Mists medal-transition sound-kit keys to Blizzard's
  shipped `MEDALEXPIRE` constants while retaining legacy string fallbacks,
  including Blizzard's previous-medal behavior when a delayed update skips a
  threshold.

### Changed files

- `buttons/challengetimer.lua`
- `CONSOLIDATED_CHANGELOG.md`

No `.toc`, XML, bundled library, font, texture, SavedVariables schema, event,
polling interval, or Phase 4 hotfix file was changed.

### Validation

- Confirmed the table-return contract in the supplied Classic Era 1.15.9,
  Burning Crusade Classic 2.5.6, and Mists Classic 5.5.4 API definitions.
- Confirmed the instance-map lookup and reverse medal traversal against the
  supplied Mists `WorldStateFrame.lua` implementation.
- Confirmed all three medal-transition sound-kit keys against the supplied
  Mists `SoundKitConstants.lua` and covered them with mocked sound assertions.
- Passed mocked modern scenario/event checks, table and scalar medal-time
  routing, Classic-versus-Retail capability selection, map-ID selection, and
  bronze/silver/gold segment-boundary checks.
- Passed full Lua and XML static validation and archive-integrity checks.

### Runtime validation items

1. Complete a Mists Classic challenge run and confirm medal transitions,
   remaining time, sounds, and the no-medal state.
2. Start a Retail Mythic+ run and confirm the keystone timer, level, and death
   count remain unchanged.
3. Complete ordinary and bonus-step scenarios on available clients and confirm
   XP, money, criteria, tooltips, and reward animations.
4. Retest the Retail Area POI hover sequence with taint logging enabled.

### Acceptance result

`PARTIAL — runtime validation required`

### Remaining risk

Static and mocked-runtime checks cannot reproduce Blizzard's live scenario
state, protected execution, animation timing, or taint engine.

## Version 3.1.1 — Phase 5 release promotion

- Promoted the validated Feature Coverage Phase 5 package from 3.0.50 to
  3.1.1.
- Updated only the release version in all six flavor loaders, `version.txt`,
  and current release documentation.
- Preserved every production Lua and XML file byte-for-byte, including the
  Phase 4 Retail Area POI taint hotfix and all Phase 5 scenario and
  challenge-timer corrections.
- Preserved every interface value, loader path and order, bundled asset,
  SavedVariables declaration, event, and polling interval.
- Retains the Phase 5 acceptance result:
  `PARTIAL — runtime validation required`.

## Documentation consolidation

- Removed the superseded per-feature changelogs, phase change notes, refactor
  change notes, and duplicate `version.txt` release ledger from the packaged
  addon.
- `CONSOLIDATED_CHANGELOG.md` is now the only packaged changelog.
- Retained `RELEASE_READINESS_REPORT.md` and
  `SUPPLIED_PATCH_VALIDATION.md` as validation records rather than release
  histories.
- No Lua, XML, TOC, interface, loader-order, bundled-asset, SavedVariables,
  event, polling, Phase 4 hotfix, or Phase 5 behavior changed.

## Version 3.1.1 — WoW Forever compatibility

### Compatibility result

- Added a dedicated `QuestKing_Camelot.toc` for WoW Forever
  `1.60.1.69913` with interface `16001`.
- Confirmed that Forever ships the Mainline-family quest, scenario,
  achievement, content-tracking, and modern Objective Tracker contracts
  already used by QuestKing. Live-client project-ID confirmation remains
  required because that engine assignment is not present in the extracted
  Lua source.
- Preserved all validated Phase 5 production Lua and XML byte-for-byte; no
  Forever-only runtime branch, event, timer, hook, polling loop, or library was
  required.

### Active loader maintenance

- Updated Mainline loader support to interfaces `120105` and `120100`.
- Updated Classic Era loader support to interface `11509`.
- Retained current Classic TBC `20506` and Mists Classic `50504` loaders.
- Removed the superseded `QuestKing_Cata.toc` loader and its base-manifest
  metadata.
- Removed obsolete Mainline `120007` and Classic Era `11508` interface values.
- Retained `QuestKing.toc` as the fallback/source manifest and added
  `Interface-Camelot: 16001` metadata.
- Updated the addon notes in every retained loader to include WoW Forever.

### Changed files

- `QuestKing.toc`
- `QuestKing_Mainline.toc`
- `QuestKing_Camelot.toc` (new)
- `QuestKing_Vanilla.toc`
- `QuestKing_TBC.toc`
- `QuestKing_Mists.toc`
- `QuestKing_Cata.toc` (removed)
- `CONSOLIDATED_CHANGELOG.md`
- `RELEASE_READINESS_REPORT.md`
- `SUPPLIED_PATCH_VALIDATION.md`

### Validation

- Verified interface `16001` and the `camelot` game type against the supplied
  Forever source snapshot.
- Compared the Forever quest, scenario, achievement, and content-tracking API
  definitions with the supplied Retail `12.1.5` source; QuestKing's used
  contracts are compatible and capability-guarded.
- Verified identical load order, dependencies, SavedVariables declarations,
  version metadata, and exact-case paths across all six packaged TOCs.
- Retained the previously validated Lua 5.1 source byte-for-byte and passed
  XML parsing, TOC path, archive-root, and ZIP-integrity checks.

### Runtime validation items

1. Confirm QuestKing appears as version `3.1.1` in the WoW Forever AddOns list
   without an out-of-date warning.
2. Confirm accepted and watched quests populate correctly, including the
   `current/max` quest count.
3. Advance quest objectives in and out of combat and confirm immediate text
   updates without blocked or forbidden actions.
4. Confirm right-click tracking, quest-item buttons, tooltips, minimization,
   dragging, and post-combat reconciliation.
5. Restart the Forever client and confirm account and per-character settings
   persist.

### Acceptance result

`PARTIAL — WoW Forever live-client validation required`

## Feature Coverage Phase 6 — Classic tracker population validation

### Panel verdict

- The runtime reviewer confirmed that the explicit population policy, combat
  refresh path, zero-objective rows, failed-state rendering, and post-combat
  reconciliation are already present in the 3.1.1 Forever base.
- The Blizzard API reviewer confirmed the quest-log and watch-list contracts
  against the supplied Classic Era `1.15.9`, Classic TBC `2.5.6`, Mists
  Classic `5.5.4`, Retail `12.1.x`, and WoW Forever sources.
- The performance reviewer confirmed that the population cache, duplicate
  suppression, and collapsed-header scan transaction do not require another
  event, timer, polling loop, or full-log scan.

No production Lua correction is justified by the supplied source. Phase 6 is
promoted as a validation-only continuation so the already-tested runtime code
is not rewritten or regressed.

### Validated behavior

- **Automatic** shows all accepted quests on recognized Classic-family
  clients and watched quests on Retail and WoW Forever.
- **Watched Only** and **All Accepted** provide explicit cross-client policy
  overrides and apply through the existing options refresh path.
- A client without a usable watch API safely falls back to All Accepted so
  valid quests do not disappear.
- Accepted quests with no objectives retain their title row.
- Collapsed Classic quest-log headers are expanded only for the bounded scan
  and restored afterward; scan-generated quest-log updates are suppressed.
- Watched, world, local-world, prey, and accepted-log sources are de-duplicated
  before rendering.
- Failed and completed quest states use the existing branch-compatible
  normalization and display paths.
- Tracker dimming follows actual visible content. The header numerator retains
  the later project rule of accepted standard quests versus accepted capacity;
  watch toggles therefore do not alter `current/max`.

### Changed files

- `CONSOLIDATED_CHANGELOG.md`
- `RELEASE_READINESS_REPORT.md`
- `SUPPLIED_PATCH_VALIDATION.md`

Production Lua, XML, TOCs, fonts, textures, SavedVariables declarations,
dependencies, loader order, events, timers, polling, and bundled libraries are
byte-for-byte unchanged from the 3.1.1 Forever compatibility release.

### Runtime validation items

1. On Classic Era, Classic TBC, and Mists Classic, verify that Automatic shows
   every accepted quest, including quests under collapsed headers and quests
   with no objectives.
2. On Retail and WoW Forever, verify that Automatic remains watch-list based.
3. Switch between Automatic, Watched Only, and All Accepted and confirm that
   rows, dimming, and saved policy update without `/reload`.
4. Confirm failed and completed quests retain the correct state and color.
5. Confirm the `current/max` numerator changes only when a standard quest is
   accepted, abandoned, or turned in.
6. Record WoW Forever's live `WOW_PROJECT_ID`, which is assigned by the client
   and is not present in the extracted UI source.

### Acceptance result

`PARTIAL — cross-client live validation required`

## Feature Coverage Phase 7 — Performance and refresh-frequency validation

### Panel verdict

- The runtime reviewer confirmed that all public tracker refresh entry points
  converge on the existing 50 ms coordinator and that burst requests merge
  their strongest rebuild, post-combat, quest-data, and achievement-data
  requirements before one refresh is executed.
- The Blizzard API reviewer confirmed that the coordinator adds no
  client-specific event, timer, hook, or API dependency. Classic-family,
  Retail, and WoW Forever branches retain their guarded event paths.
- The performance reviewer confirmed that cached quest populations, targeted
  invalidation, keyed row reuse, layout generations, and the optional
  `/qk perf` counters are already present. Profiling remains disabled unless
  explicitly enabled.

No production Lua correction is justified by the supplied source. Replacing
the established coordinator would add regression risk without a demonstrated
duplicate-refresh defect, so Phase 7 is a validation-only continuation.

### Validated behavior

- `RequestTrackerUpdate()`, `QueueTrackerUpdate()`, and `UpdateTracker()` share
  the same coalesced update path.
- A queued full rebuild cannot be weakened by a later presentation-only
  request in the same burst.
- Quest and achievement invalidations remain independent until a combined
  refresh is required.
- Cached quest rows refresh without a full population scan when population
  structure has not changed.
- Layout anchors update only when the preceding row, anchor class, or layout
  generation changes.
- Combat-time data refreshes remain active while protected presentation work
  is deferred to post-combat reconciliation.
- `/qk perf on|status|reset|off` reports requests, coalescing, rebuilds, scans,
  layout work, row-pool activity, timing, and refresh-per-event ratios.

### Changed files

- `CONSOLIDATED_CHANGELOG.md`
- `RELEASE_READINESS_REPORT.md`
- `SUPPLIED_PATCH_VALIDATION.md`

Production Lua, XML, TOCs, fonts, textures, SavedVariables declarations,
dependencies, loader order, events, timers, polling, and bundled libraries are
byte-for-byte unchanged from Feature Coverage Phase 6.

### Runtime validation items

1. Run `/qk perf on`, advance several quests rapidly, and run `/qk perf status`;
   confirm requests can exceed refreshes and coalescing increases during bursts.
2. Advance objectives in combat and confirm immediate text updates, no blocked
   action, and one clean post-combat reconciliation.
3. Track and untrack achievements while quest events occur; confirm both data
   sets refresh without missing or duplicated rows.
4. Switch between Automatic, Watched Only, and All Accepted; confirm only a
   policy or population change forces a full quest-log rebuild.
5. Enter a scenario, Delve, raid, or timed challenge and confirm smooth timers
   without continuous full tracker rebuilds.
6. Repeat on Classic Era, Classic TBC, Mists Classic, Retail, and WoW Forever,
   then capture the profiler status output.

### Acceptance result

`PARTIAL — cross-client live performance validation required`

## 3.1.1 hotfix — Forever ObjectiveTracker suppression (2026-10-04)

- Recognizes the modern ObjectiveTracker by its frame/container capabilities,
  including when the container mixin loads before the frame exists.
- Applies the existing Mainline alpha-only suppression to Forever's modern
  tracker independently of the client project ID. Avoids installing legacy
  Show/update hooks or changing its mouse and parent-alpha settings.
- Defers suppression for the modern tracker and its anonymous headers/children
  during combat, then uses the existing post-combat refresh to reconcile it.
- Preserves the legacy Classic quest-watch path, including management fields
  shared by current Era/TBC frames, and keeps refresh requests coalesced.
- Updates only `core/util.lua` and the existing validation documents. Retains
  all TOCs, version metadata, libraries, XML, assets, and other production code.
- Offline result: 12 suppression checks passed and all 25 Lua files parsed with
  Lua 5.4. The changed syntax remains Lua 5.1-compatible; a Lua 5.1 interpreter
  and a live WoW client were unavailable.
- Release candidate: the log does not identify the nil callback, and the live
  Forever build 70205 is newer than the supplied source snapshot 70124.


## 3.1.1 — Diganostic options submenu (2026-10-06)

- Added the requested **Diganostic** child category beneath QuestKing in the
  native Settings panel, with a legacy Interface Options child category fallback.
- Added Start Profiling, Show Status, Reset Counters, and Stop Profiling buttons
  using the existing `/qk perf on|status|reset|off` command handler.
- Added a Diganostic shortcut on the main QuestKing options page and an On/Off
  indicator. Start and Stop buttons follow the current profiling state.
- Preserved existing measurements, session-only counters, and slash commands.
  Stopping retains results; resetting preserves whether recording is enabled.
- Kept diagnostic controls separate from saved display settings and added no
  polling, refresh timers, protected action hooks, or tracker rebuild requests.
- Left every TOC, library, XML, asset, and unrelated Lua source unchanged.
- Validation: syntax checks passed for all 25 Lua files with Lua 5.4; the added
  code uses Lua 5.1-compatible syntax. Mocked modern and legacy settings tests
  passed using the supplied core profiler and slash-command implementation.
- Status: **PARTIAL — in-game validation required** for native panel rendering
  and use in the supported WoW clients.


## 3.1.1 — Classic quest item button hotfix (2026-10-06)

- Fixed the secure item button's mouse-up action when the client action-bar
  setting expects mouse-down. The button now explicitly uses mouse-up without
  changing the player's action-bar setting.
- Captured special quest-item data while Classic quest headers are expanded
  for collection, preserving the item icon after those headers are restored.
- Kept secure item use tied to the item ID and stored the stable quest ID,
  allowing an accepted quest's item to remain usable without a visible log
  index or a manual watch toggle under Automatic / All Accepted population.
- Revalidated live log indices before range, cooldown, and tooltip lookups;
  retained item-ID cooldown/range and item-link tooltip fallbacks when a
  collapsed Classic header hides the quest index.
- Added targeted active-item refresh to the existing bag-update handler.
  Icon, charge, and removal changes request a render only when item data
  changes; this path does not rescan objectives or add bag polling.
- Preserved combat deferral, pooled-button cleanup, completion visibility,
  chat-link clicks, Watched Only population, and the Diganostic options.
- Preserved all six TOCs, assets, and libraries. Updated three Lua files and
  the item-button XML; appended this entry and the hotfix validation report.

## 3.1.1 — Quest-starting item alert hotfix (2026-10-09)

- Fixed retained quest-starting items continuing to display an offer alert
  after their quest is accepted, including acceptance directly from bags.
- Read the item's native quest ID and active state from
  `C_Container.GetContainerItemQuestInfo`; use `C_QuestLog.IsOnQuest` to
  recognize active quests even when Classic quest headers are collapsed.
- Keep matching acceptance suppression through bag updates; reconstruct
  active state after login and recheck the available offer after abandonment.
- Require a matching quest ID before associating a clicked item offer with
  a later accepted quest, preventing a cancelled offer from suppressing an
  unrelated quest-starting item.
- Preserve cached quest identity when another copy is looted; process each
  starter item ID once per bag scan. Retain existing item-list, known-quest,
  special-item, and text fallbacks when native identity is unavailable.
- Refresh only cached starter slots when quest popup state changes; add no
  polling, timers, events, dependencies, or protected frame operations.
- Changed production code: `buttons/popup.lua` only. TOCs and libraries are
  unchanged. The reported defect was reproduced on the supplied base; all
  20 offline regression cases passed on the patched version. Actual client
  behavior remains subject to in-game validation.
- Validation: 19 offline checks passed, including three baseline reproductions,
  secure click dispatch against all six supplied client snapshots, and actual
  Lua 5.1 parsing of all 25 Lua files. Both XML files parsed successfully.
- Status: **PARTIAL — runtime validation required** on the affected Classic
  client; offline tests do not establish live protected-action or taint behavior.

## 3.1.1 — Combat row layout (2026-10-09)

- Used the Quest Start Alert Hotfix as the cumulative base, preserving its
  accepted-item alert correction byte-for-byte.
- Fixed a reproduced combat layout overlap when a new row was inserted ahead
  of a secure-item row whose anchor was deferred.
- Keep the displayed row sequence and anchor-owner frames stable until combat
  ends; ordinary objective text, completion state and title counts continue
  updating. New rows in that deferred sequence appear after combat.
- Prevent retained rows from being recycled underneath secure-item anchors;
  reconcile the requested order and release retired rows through the existing
  regen event and refresh coordinator.
- Guard secret security-state results before protected/mouse/anchor decisions,
  matching the supplied Retail and Forever ObjectSecurity contracts.
- Keep the PetTracker section attached to the same deferred row layout.
- Changed three Lua files. All six TOCs, XML, assets, libraries and the existing
  secure-item implementation remain unchanged. Added no events, timers,
  polling loops, runtime dependencies or frame-creation paths.
- Passed 16 offline regression cases, 25 Lua parses using Lua 5.3, both XML
  parses and all exact-case loader checks. Changed code retains Lua 5.1 syntax.
- Status: **PARTIAL — runtime validation required; Release candidate**.
