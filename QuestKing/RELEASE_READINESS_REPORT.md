# QuestKing2 = Reborn 3.1.7 R3 Beta Validation

**November 13, 2026 · Beta release candidate**

Install `QuestKing_3.1.7_R3_Beta_Release_Candidate_Full.zip` by extracting its `QuestKing` folder into the target client's `Interface/AddOns` folder. The full ZIP includes the consolidated changelog and this report. Verify the download using `QuestKing_3.1.7_R3_SHA256SUMS.txt`.

The candidate uses the supplied `QuestKing_3.1.7_Objective_Tracking_Persistence_R3.zip`. Phase 8 updates release documentation. The runtime evidence below comes from the R3 sessions supplied by the tester.

## Runtime validation

The build numbers identify the supplied UI source references. The gameplay captures did not report their exact client builds.

| Client | Supplied UI reference | R3 load and quest display | Idle and active profiling | Tracking through objective progress |
|---|---|---|---|---|
| Classic Era | 1.15.9 build 70576 | Observed | Pass | Pass. Quest 1001 kept focus through combat objective events, including updates on another quest. |
| Burning Crusade Classic | 2.5.6 build 70577 | Observed | Pass | Pass. The tester confirmed tracking persisted during the active run. Combat events produced refreshes. |
| Mists of Pandaria Classic | 5.5.4 build 70631 | Observed | Pass | Pass. The tester confirmed quest tracking persisted and tracked achievement progress advanced. |
| Retail | 12.1.5 build 70783 and 12.1.7 build 70740 | Observed | Pass | Pass. Quest 91802 kept focus outside combat. Quest 92153 kept focus through two combat objective events. After removal, focus moved to 95245. |
| Forever | 1.60.1 build 70888 | Observed | Pass | Pass. Quest 457 remained watched and focused through combat objective progress and the post-combat status check. |

| Client | Final ZIP fresh install | Combat objective display | Right-click actions | Live options | Scenario or task features |
|---|---|---|---|---|---|
| Classic Era | Pending | Combat refreshes recorded. Full visual check pending. | Tracking selection observed. Full menu check pending. | Pending | Scenario tracker N/A |
| Burning Crusade Classic | Pending | Combat refreshes recorded. Full visual check pending. | Full menu check pending. | Pending | Scenario tracker N/A |
| Mists of Pandaria Classic | Pending | Combat refreshes recorded. Full visual check pending. | Full menu check pending. | Pending | Pending |
| Retail | Pending | Combat focus confirmed by trace. Full visual check pending. | Focus selection observed. Full menu check pending. | Pending | Pending |
| Forever | Pending | Combat focus confirmed by trace. Full visual check pending. | Focus selection observed. Full menu check pending. | Pending | Pending where available |

Classic Era and BCC lack the tracked achievement feature tested on MoP.

## Retail map and taint results

The earlier Retail run produced map cursor and pin errors. The accompanying taint log recorded blocked arithmetic in TinyTooltip-Remake and map-change activity from WorldQuestTracker. The cursor errors involved a PetTracker species pin. Attribution for the separate native quest-pin registration error remains unresolved.

The map errors did not recur with **TinyTooltip-Remake, PetTracker, and WorldQuestTracker disabled**. The follow-up Retail taint log contained zero blocked or forbidden calls and six QuestKing slash-command import entries. The Forever log contained zero QuestKing entries and zero blocked or forbidden calls in its recorded startup entries. Beta reports should include the enabled addon list when reproducing a map issue.

## Archive verification

| Check | Result |
|---|---|
| ZIP structure and integrity | Pass. Single `QuestKing/` root with all R3 addon files present. |
| Lua syntax and regression suite | Pass. All 25 Lua files compiled with Lua 5.1. All 71 existing tracking and refresh regression scenarios passed against the supplied R3 source. |
| TOC and XML references | Pass. All seven manifests have 27 exact-case load entries. Both XML files parse. |
| Manifest metadata and load order | Pass. SavedVariables, optional dependencies, and load order match the supplied R3 base. |
| Runtime file comparison | Pass. Lua, XML, TOCs, fonts, and textures match the supplied R3 base byte-for-byte. |
| Checksums | The companion checksum file records SHA-256 for the supplied R3 ZIP and the full beta candidate. |

| Client | R3 interface value |
|---|---|
| Classic Era | `11509` |
| Burning Crusade Classic | `20506` |
| Mists of Pandaria Classic | `50504` |
| Retail | `120107, 120105, 120100` |
| Forever | `16001` in both Forever and Camelot manifests |

For beta feedback, record the client build, action tested, expected and observed behavior, and any Lua error or taint excerpt. Prioritize the pending fresh-install and feature checks in the matrix.
