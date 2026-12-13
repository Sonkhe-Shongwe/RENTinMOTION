# Pilot 01 | Real fleet workspace
Status: proposed; no production change or new acceptance criterion authorised by this document.

## Objective
Demonstrate an unmistakable improvement in first impression and everyday interaction on the real fleet selection to quote workflow, while preserving all established domain functionality. Use existing Qt Quick and LDW first; no assumption of migration. Preserve the Cobalt accepted baseline and brand until governing permission for change is confirmed. No paid services, new external dependencies, or publishing/release actions without authority.

## Baseline inspection
Historic native screenshot `rim-showcase-draft/vehicles.png`, 1500 x 860, reopened for this consolidation. Capture shows 131 units, reset-on-exit indicator, gallery/table toggle, search/sort/filter, add control, navigation and a no-selection inspector. It is historical rather than a verified live source capture; reacquire the same state from live HEAD before implementation. SHA-256 recorded below. Original capture is not redistributed here because underlying photo rights and packaging scope have not been reverified.

| Visible finding (self-review, historical still) | Hypothesis | Testable change |
|---|---|---|
| Dark left rail and tall dark inspector frame a light, repeated card grid, competing for attention | Selection and content should lead instead of the surrounding chrome | Refine surface hierarchy and selected-item focus; compare complete window silhouette |
| Model photos have inconsistent backgrounds, framing and subject scale; repeated model photos dominate | Coordinated asset fitting and stage presentation can create a premium automotive feel | Preserve model-reference labelling; refine image sizing and layout; verify no misleading unit representation or crop |
| No-selection inspector contains a generic car pictogram, summary, disabled actions and a large blank region | Contextual empty-state composition may make the screen feel deliberate and reduce visual dead space | Refine empty/selection states without hiding controls or removing capabilities |
| Catalogue shows repeated similar cards and several unrelated type roles | More consistent typography, hierarchy and spacing may strengthen scanning | Preserve real fleet density, statuses, prices and IDs; compare gallery and table with the same data |

These are visual hypotheses, not confirmed user usability defects or independent aesthetic scores. The still does not establish how the interface feels during motion.

## Execution
1. Verify live branch, latest governing requirements, accepted baseline, authority, active owner feedback and outstanding release work. Preserve all existing work. Capture unselected/selected fleet, table, gallery, filtered/empty states, quote and return at adopted target sizes and representative scaling; capture interaction if possible.
2. Analyse two to five relevant professional references, using precise transferable qualities (asset presentation, type hierarchy, persistent selection context, controlled feedback). Explore two meaningfully different compositions only within authorised scope; preserve current visual identity unless change is separately approved.
3. Implement one reversible candidate in LIVE using existing model/controller interfaces. Prioritise hierarchy, imagery, type and spacing, empty-state intent and purposeful interruption-aware selection/quote feedback. Maintain all existing routes, actions, accessibility, business rules and error paths. Keep broad redesign, new 3D, backend migration and new brand out of pilot.
4. Compare same data, sizes, states and representative hardware. Exercise search/filter/sort, selection, add/remove paths affected by changes, quotes, bookings, duplicate refusal, return and availability updates. Retain all relevant existing regression checks; inspect actual motion, focus, rapid changes, reduced motion and contrast as applicable. Record any environment limitations, do not lower existing acceptance.
5. Seek independent critique or clearly label self-review. Prioritise material findings, refine, re-render and retest. Assess benefit against real baseline using QUALITY-GATES.md; no arbitrary threshold. Record Taste Ledger entries only for observed outcomes. Preserve interruption-safe checkpoint under current authority.

## Exit
Actual working candidate, before/after images, interaction evidence, no affected required regressions, explicit critical review and remaining limitations. Recommend adopt/refine/reject based on evidence, not developer effort. Keep experiment progress distinct from original release acceptance. If pilot cannot run in native environment, report the blocker and avoid awarding native credit.

Baseline capture SHA-256: `c4d5da141c62ec9b5b0786632cae0d8106a789d9ac0435fedc63a9f01750e855`
