# Master roadmap | delivery sequence

This roadmap owns phase ordering and dependencies, not live completion, points, approval status or detailed acceptance criteria. See [progress register](DEVELOPMENT_PROGRESS.json), [decisions](DECISION_REGISTER.md) and [live task](../../CONTINUATION_STATE.json).

| Phase | Delivery objective | Dependency / sequencing |
|---|---|---|
| BOOT | Continuation infrastructure | Establish before source migration |
| M0 | Source/history migration | Before production source edits |
| R0 | Baseline reconciliation | Before design and engineering changes |
| D0 | Identity and design research | Establish approved brief before D1 |
| D1 | High-fidelity design direction | Owner selection before D2 |
| D2 | Native design system and motion | Owner-approved system before engineering integration |
| E0 | Engineering foundation | Preserve existing baseline and quality requirements |
| E1 | Redesigned core workspaces | Implement against approved design |
| E2 | Unified persistence | Bounded contract and verified migration/repository integration |
| E3 | Expanded operations | Separate scope approval required |
| E4 | Polish and performance | Include transferred E0-03 baseline and E4 review under DEC-040/042 revised practical methods |
| REL | Release | Separate explicit showcase authorization and release acceptance |

Within E2, implement repository/controller parity before persistent workspace cutover; migration and recovery proof precede integrated persistent UI acceptance. Exact criteria are in the [E2 contract](E2_PRIMARY_PERSISTENCE_PROPOSAL.md) and weighted register. Phase-specific decisions may change sequencing only within their explicit authority.
