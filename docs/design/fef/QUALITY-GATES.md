# Quality gates | proposed evidence contract
Use pass / fail / not tested / not applicable (with rationale). No new numerical requirements are adopted here. Each project's existing accepted requirements remain controlling.

| Gate | Required evidence for affected scope | Closure rule |
|---|---|---|
| G0 Authority and baseline | Verified source, scope, accepted requirements, rollback point, real baseline or documented missing baseline | Block unauthorised changes; missing baseline blocks comparative claims |
| G1 Functional fidelity | Actual relevant regression and representative task journeys with data/state outcomes | Existing required checks pass; no aesthetic substitution |
| G2 Visual craftsmanship | Matched captures of complete interface and states, reference analysis, ranked critique, corrected render | Material visual defects resolved or explicitly accepted by proper authority; no screenshot means no visual pass |
| G3 Interaction and accessibility | Mouse and keyboard, focus, error/empty/pending, interruption, reduced motion where applicable, contrast and relevant assistive technology checks | Existing required checks pass; disclose untested checks |
| G4 Performance and environment | Representative actual hardware/OS, sizes and scaling; measured or adopted qualitative evidence as required; comparable conditions | No unsupported FPS, latency, native or resource claims; preserve existing performance obligations |
| G5 Integrity and handoff | Asset provenance, cost/dependency constraints, data safety, integration and rollback evidence, checkpoint | No publication or migration authority inferred; applicable safeguards satisfied |

## Visual assessment
Use the eight weighted criteria in library-v0.1/templates/VISUAL-REVIEW.md. Anchors: 1 serious weakness, 2 inconsistent, 3 competent, 4 refined, 5 exceptional relative to task-appropriate references. Weights 20/15/15/15/10/10/10/5. Evidence per rating, same fixture and viewports, unknown blocks complete total; record disagreements. Do not invent a passing score or use a numerical threshold until calibrated and adopted. Accessibility in the rubric reflects perceived adaptability, not a substitute for objective accessibility checks. Do not assign an aesthetic rating from source inspection alone.

## Review severity
Critical: broken task, safety/data risk, required accessibility failure or misleading state. Major: material hierarchy, composition, interaction or density issue that harms intended quality/use. Minor: local inconsistency or polish. Observation: preference or hypothesis not yet substantiated. Record reproduction, fix and retest. Reviewer identity and independence are explicit. Aesthetic findings alone do not confer authority to redefine accepted functional scope.

## Evidence record
Source/commit, date, environment, state/fixture, reference, baseline/candidate capture, observed finding, reproduction, test command/output, reviewer type, disposition and outstanding evidence. Record screenshots only for actual rendered views; record dynamic behaviour via real interaction or video. No claim of native parity from a browser experiment. Where old acceptance used qualitative user review, do not silently replace it with numeric targets.
