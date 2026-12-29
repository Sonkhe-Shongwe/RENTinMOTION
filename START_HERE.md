# RENTinMOTION | Start here

## RENTinMOTION connected platform

Verify live `main`, then use the [connected platform state](docs/connected-platform/STATE.json), [implementation contract](docs/connected-platform/IMPLEMENTATION.md) and [production release record](docs/connected-platform/RELEASE.md). The [product presentation checkpoint](docs/connected-platform/PRODUCT_PRESENTATION.md) records local Windows verification and the evidence reviewed before promotion. The original desktop acceptance register below retains the v1 baseline.

For the 2.1.0 development candidate, use the [candidate record](docs/connected-platform/COMMERCIAL_RELEASE_2_1.md) and [owner acceptance workbook](docs/connected-platform/OWNER_ACCEPTANCE.md). Packaging and production approvals are tracked there.

## Recovery order

1. Verify live main HEAD.
2. Read [current execution state](CONTINUATION_STATE.json), [engineering authority](AGENTS.md), [RAPID](docs/engineering/RAPID_DIRECTIVE.md) and [LDW](docs/engineering/LDW_DIRECTIVE.md).
3. Follow the state's active_context and approval reference. If active_workstream exists, read its main planning record or resolve its live experimental branch/PR and branch-local record before choosing work; reconcile newer automatic CI and interrupted work before modifying anything. The main state remains authoritative for routing and the weighted next_task remains separate.

## Authoritative sources

| Need | Source |
|---|---|
| Current checkpoint, next task, blockers | [Continuation state](CONTINUATION_STATE.json) |
| Accepted progress and check criteria | [Progress register](docs/engineering/DEVELOPMENT_PROGRESS.json) · [Generated readable report](docs/engineering/DEVELOPMENT_PROGRESS.md) |
| Owner decisions | [Decision register](docs/engineering/DECISION_REGISTER.md) |
| Live collaboration workflow | [LDW directive](docs/engineering/LDW_DIRECTIVE.md) |
| Requirements | [Product charter](docs/product/MASTER_SPECIFICATION.md) |
| Mandatory UI baseline and acceptance criteria | [Unified RENTinMOTION design system](docs/design/RENTINMOTION_DESIGN_SYSTEM.md) |
| Phase order | [Roadmap](docs/engineering/MASTER_ROADMAP.md) |
| Verification discipline | [QA register](docs/qa/ACCEPTANCE_REGISTER.md) |
| Documentation ownership and audit | [Documentation map](docs/engineering/DOCUMENTATION_MAP.md) · [Audit navigation](docs/engineering/CONTINUATION_HEALTH_AUDIT.md) |
| Provisional frontend methodology | [FEF proposal](docs/design/fef/README.md) · [Pilot recovery record](docs/engineering/FEF_PILOT_CONTINUITY_192.md) |
| History and launch prompt | [History](docs/engineering/CHECKPOINT_HISTORY.md) · [Master continuation](docs/engineering/MASTER_CONTINUATION_PROMPT.md) |

This is a navigation page, not another status register. Current percentages, CI results, approval grants and phase status are read from their owners. Historical evidence is retrieved only when relevant.
