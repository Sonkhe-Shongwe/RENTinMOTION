# Acceptance register | verification discipline and evidence routing

The [weighted register](../engineering/DEVELOPMENT_PROGRESS.json) is the sole owner of formal acceptance criteria, status and points. The [continuation state](../../CONTINUATION_STATE.json) points to the latest application evidence. This page owns QA evidence expectations and navigation, not a second live progress register.

## Evidence rules

Evidence must contain source revision, environment, command, outcome and limitations. Tests on two operating systems are executions of one suite, not distinct test inventories. Preserve all baseline names and record additions explicitly. Failures are recorded with exact errors when available. Historical upstream logs are not new destination acceptance. Hosted Windows is not physical-machine or offline acceptance.

Separate actual implementation, test verification, visual quality, motion/physical performance, accessibility, owner approval and release. Do not infer acceptance from screenshots or test success alone. The revised E0-03/E4-01 performance method is governed by DEC-040; use existing diagnostics plus practical native usability evidence without claiming instrumented physical thresholds. Final visual, scaling and assistive requirements remain governed by the [design brief](../design/MASTER_DESIGN_BRIEF.md), [E0 contract](../engineering/E0_FOUNDATION.md) and [decisions](../engineering/DECISION_REGISTER.md).

## Evidence navigation

| Area | Evidence or governing contract |
|---|---|
| Baseline and native regression | [Baseline inventory](BASELINE_TEST_INVENTORY.md), [reconciliation](../engineering/RECONCILIATION_ACCEPTANCE.md) |
| Design | [Selected direction](../design/concepts/d1-cobalt-photo-v18/DESIGN_REVIEW.md), [D2 contract](../design/system/d2-native-v01/D2_SYSTEM_REVIEW.md) |
| E1 | [Historical implementation](../engineering/E1_COBALT_IMPLEMENTATION.md) · [Visual reconstruction](../engineering/E1_VISUAL_RECONSTRUCTION.md) · [Live task/evidence](../../CONTINUATION_STATE.json) |
| E2 | [Approved contract](../engineering/E2_PRIMARY_PERSISTENCE_PROPOSAL.md); evidence pointer in state |
| Historical verification | [Checkpoint history](../engineering/CHECKPOINT_HISTORY.md), [prior exact QA register](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/blob/83037f9709dea6660df429a4a934c0485deb84a0/docs/qa/ACCEPTANCE_REGISTER.md) |

Only update this page when QA discipline or stable evidence routing changes. Update acceptance status in the weighted register and append actual evidence to its own record.

For E4-02, [DEC-042](../engineering/DECISION_REGISTER.md) approves the practical native review and existing regression evidence in place of exact numerical viewport/work-area and rendered contrast measurement. Preserve the original targets and disclose measurement limitations; no numerical compliance certification or separate final visual approval follows.
