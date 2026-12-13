# RENTinMOTION | Start here

## Recovery order

1. Verify live main HEAD.
2. Read [current execution state](CONTINUATION_STATE.json), [engineering authority](AGENTS.md), [RAPID](docs/engineering/RAPID_DIRECTIVE.md) and [LDW](docs/engineering/LDW_DIRECTIVE.md).
3. Follow the state's active_context and approval reference; reconcile newer automatic CI and interrupted work before modifying anything.

## Authoritative sources

| Need | Source |
|---|---|
| Current checkpoint, next task, blockers | [Continuation state](CONTINUATION_STATE.json) |
| Accepted progress and check criteria | [Progress register](docs/engineering/DEVELOPMENT_PROGRESS.json) · [Generated readable report](docs/engineering/DEVELOPMENT_PROGRESS.md) |
| Owner decisions | [Decision register](docs/engineering/DECISION_REGISTER.md) |
| Live collaboration workflow | [LDW directive](docs/engineering/LDW_DIRECTIVE.md) |
| Requirements | [Product charter](docs/product/MASTER_SPECIFICATION.md) |
| Phase order | [Roadmap](docs/engineering/MASTER_ROADMAP.md) |
| Verification discipline | [QA register](docs/qa/ACCEPTANCE_REGISTER.md) |
| Documentation ownership and audit | [Documentation map](docs/engineering/DOCUMENTATION_MAP.md) · [Audit navigation](docs/engineering/CONTINUATION_HEALTH_AUDIT.md) |
| History and launch prompt | [History](docs/engineering/CHECKPOINT_HISTORY.md) · [Master continuation](docs/engineering/MASTER_CONTINUATION_PROMPT.md) |

This is a navigation page, not another status register. Current percentages, CI results, approval grants and phase status are read from their owners. Historical evidence is retrieved only when relevant.
