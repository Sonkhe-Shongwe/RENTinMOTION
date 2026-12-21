# Documentation architecture | single-owner v3

[START_HERE](../../START_HERE.md) is navigation only. Every live information category below has exactly one authoritative record. Derived views, references and immutable historical facts are permitted, not manually duplicated current status.

| Information category | Sole owner | Other documents |
|---|---|---|
| Reusable launch text | [Master continuation prompt](MASTER_CONTINUATION_PROMPT.md) | Short entry instruction, not a duplicate policy |
| Engineering constraints, standing policy | [AGENTS](../../AGENTS.md) | Link |
| Execution procedure | [RAPID](RAPID_DIRECTIVE.md) | Link |
| Persistent live development and review | [LDW](LDW_DIRECTIVE.md) | Link; live preview is not QA or release |
| Current checkpoint, next action, blockers, latest evidence pointer | [State](../../CONTINUATION_STATE.json) | Link |
| Connected platform acceptance and active deployment | [Connected platform state](../connected-platform/STATE.json) and [production release](../connected-platform/RELEASE.md) | Original desktop acceptance stays in the v1 progress register |
| Active experimental priority and recovery route | [State active_workstream](../../CONTINUATION_STATE.json); main planning record or live PR head and branch-local record own current workstream details | Dated [FEF pilot recovery](FEF_PILOT_CONTINUITY_192.md); never duplicate live CI status in navigation |
| Provisional FEF research and skill versions | [FEF package](../design/fef/README.md) · [Import manifest](../design/fef/IMPORT-MANIFEST.json) | DEC-045 limits authority; original proposal preserved |
| Weighted criteria, acceptance, numeric progress | [Progress JSON](DEVELOPMENT_PROGRESS.json) | [Markdown](DEVELOPMENT_PROGRESS.md) generated, never hand-edited |
| Explicit grants and approval history | [Decisions](DECISION_REGISTER.md) | State points to applicable grant |
| Product scope and requirement routing | [Product charter](../product/MASTER_SPECIFICATION.md) | Links to requirement detail |
| E2 detailed behavior and migration criteria | [E2 contract](E2_PRIMARY_PERSISTENCE_PROPOSAL.md) | Link; weighted IDs provide traceability |
| Design and imagery requirements | [Design brief](../design/MASTER_DESIGN_BRIEF.md) and its linked addenda | Link |
| Native run facts | Individual immutable evidence record, pointed to by state | Link; no live CI counts in navigation pages |
| QA verification discipline | [QA register](../qa/ACCEPTANCE_REGISTER.md) | Link |
| Phase sequence/dependencies | [Roadmap](MASTER_ROADMAP.md) | No live phase status or percentages |
| Technical/visual defect inventory | [Obligation index](KNOWN_ISSUES.md) routes to original finding records | Current blockers in state |
| Chronology | [Recent history](CHECKPOINT_HISTORY.md) · [Archive through 127](CHECKPOINT_HISTORY_THROUGH_127.md) · [128 to 153](CHECKPOINT_HISTORY_128_TO_153.md) · [154 to 176](CHECKPOINT_HISTORY_154_TO_176.md) · [177 to 226](CHECKPOINT_HISTORY_177_TO_226.md) | Dated facts are historical, not live status |
| Documentation health | [Audit navigation](CONTINUATION_HEALTH_AUDIT.md) | Latest audit pointer in state; immutable audit records |
| Historical recovery inventory | [Reference manifest](REFERENCE_MANIFEST.json) | Retrieve only as needed |

The progress register's source_revision describes the recorded acceptance baseline, not necessarily the newest application build; current tested build identity is owned by the state's latest_application_evidence pointer. The state schema v3 intentionally excludes weighted totals, copied approval narratives, copied CI counts and repeated policy text. It retains pointers and operational decisions (such as whether the next task requires owner action). Prior exact states and source revisions are linked from state. The archived design/asset provenance and all historical facts remain accessible.

The optional active_workstream object routes unweighted planning or experiments without changing the weighted next_task or earned criteria. In main_planning mode, record is a live main document and no PR is required. For branch experiments, resolve live main governance before reading the branch-local record. Pinned experimental revisions in dated records are evidence, not live HEAD claims. Do not require a merge merely to synchronize documentation while an experimental run is active.

## Update workflow

1. Change only the owner of an affected fact. Keep dated evidence immutable; add a new evidence record rather than rewriting old test outcomes.
2. If the progress register changes, run `python docs/engineering/validate_documentation.py --write-progress`. The generator calculates the readable report from JSON only. Never hand-edit that report.
3. Run `python docs/engineering/validate_documentation.py` from a complete checkout. Optional `--ref <commit>` validates an immutable Git revision. The validator rejects drift in the complete generated report, missing paths, invalid acceptance totals, invalid current task, archive changes, malformed engineering JSON, repeated paths within active-context groups and reintroduced duplicate state fields. It checks checkpoint history for duplicate numbered headings across indexed history files. Existing historical gaps or out-of-order entries are preserved; a heading is not an acceptance claim.
4. Publish one coherent checkpoint. Keep the state small and record chronology once. Reconcile current remote CI separately; local validation cannot prove remote freshness.

Keep the recent history bounded by archiving closed checkpoint ranges in the same directory (preserves relative links); retain the exact original Git revision and do not rewrite historical evidence. Historical owner runbooks must identify superseded binaries and route the operator to live state before execution. Static routing pages do not need changes merely because the percentage, phase or CI run changes. Policy, requirements and acceptance gates are unchanged; no new owner approval or product criterion introduced. The validator uses Python standard library and Git only; no new workflow or cost. External links/anchors, natural-language contradictions and independent fresh-chat isolation require separate evidence.

## Recovery efficiency

Use active_context as a small immediate reading set, not an append-only evidence catalogue. Route completed investigations and demonstrations through their dated evidence and the history index. Separate a verified native application source from a newer pending source; inspect its automatic CI before changing application code. Historical runbooks are provenance, not active commands. Preserve exact pinned history when moving obsolete instructions out of the live runbook. A documentation audit is not a product acceptance or a remote CI result.
