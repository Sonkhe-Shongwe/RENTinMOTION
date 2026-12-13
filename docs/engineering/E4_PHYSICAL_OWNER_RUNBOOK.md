# E4 | Accepted native review method (reference)

Follow [DEC-040 and DEC-042](DECISION_REGISTER.md) and [live state](../../CONTINUATION_STATE.json). The approved practical methods replace the blocked physical performance measurements for E0-03/E4-01 and only numerical viewport/work-area and contrast verification for E4-02. Original instrumented checklist and all evidence remain in the [checkpoint 184 version](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/blob/5a42e9f9ca93030392b784649902775f35409164/docs/engineering/E4_PHYSICAL_OWNER_RUNBOOK.md). No ETW, WPR, PresentMon, repeated startup boot series, new downloads or OS policy changes required for this revised method. No actual physical latency/FPS claim.

E4 was accepted under DEC-040 through DEC-043. [Final evidence](E4_FINAL_ACCEPTANCE_189.json) records closure. This is a reference for affected future regressions, not a new owner task. Follow live state for release preparation.

## Use the existing QA build

[Owner runtime evidence](E4_OWNER_RUNTIME_184.json) identifies the pinned normal embedded Release build and digest. [Revised acceptance evidence](E4_PERFORMANCE_ACCEPTANCE_185.json) records the quantitative baseline, latest diagnostic and WPR failure. Close running app first; use the existing QA executable with no preview flag in a distinct local fictional working directory. No rebuild or rerun unless material source change or regression. Preserve LIVE and QA source, existing data and raw diagnostics. Do not use real data. Use ordinary disposable portfolio mode for performance; separate fictional persistent mode for integrated operations if required, preserving existing workspace and data policy.

## One consolidated native review

| Check | Required result |
|---|---|
| E4-01 | Existing diagnostic baseline and current successful quantitative run; on current native QA build, open app, switch Overview/Fleet/Rentals, scroll, filter, select several vehicles, collapse/expand rail, perform one successful and one rejected booking and return the successful fictional booking. Observe prompt useful feedback, no persistent freezes, material stutter or broken operation. Record pass/fail for each and any concrete defect. Actual frame/input timings are not certified. |
| E4-02 | Under DEC-042, practical actual Windows 100/125/150% scaling, reachable controls, resize, long content, expanded/collapsed rail and readable text/control/focus contrast, including disabled states; keyboard journeys, visible focus, modal containment/return, Escape, real Narrator, reduced-motion preference and all original state paths. Existing regression evidence plus completed native owner review replaces numerical viewport/work-area and rendered contrast measurement; original numerical targets are not certified. No synthetic scaling substitute. |
| E4-03 | Review actual current native visual consistency and regression captures; separate owner approval required. |
| E4-04 | Review integrated native behavior and visual/interaction quality with regression evidence; separate owner approval required. |

Return concise pass/fail observations and screenshots for accessibility/layout/visual evidence as needed. Existing native regression and diagnostic evidence should be reused; do not repeat them merely to generate another checkpoint. Address only material defects blocking the current acceptance criteria. Do not infer owner approval of final visual or integrated checks from a performance review. Release and showcase publication remain separate. No routine downloads or installations.
