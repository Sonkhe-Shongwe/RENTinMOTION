# Rental Studio 3.0 | Master design brief v0.1

Status: OWNER APPROVED on 2026-12-11 (v0.1 requirements unchanged). Prepared 2026-12-11 at repository revision 03a1eddf3e37601d3ade634cc06c91ab4c043356. This brief sets proposed quality and creative requirements, not an approved final appearance, product scope expansion or release. Source inputs: [design research](COMPARATIVE_DESIGN_RESEARCH.md), [visual baseline](VISUAL_BASELINE_AUDIT.md), [consolidated reconciliation](../engineering/RECONCILIATION_ACCEPTANCE.md), [product charter](../product/MASTER_SPECIFICATION.md). All existing technical and visual obligations remain open.

## 1. Product ambition

Create a distinctive native automotive operations workbench that feels intentionally designed, premium, extremely fluid and professionally credible. It must support fast repeated office workflows, not resemble a consumer car shopping site or generic dashboard. Intended audience for the demo: fleet/rental operators and technical portfolio reviewers. Fictional data only. Keep the existing C++17/Qt Quick/QML/CMake engineering foundation and R0 additional-cost constraint. Preserve the separate public showcase until publication is authorized.

Owner's established priorities: exceptional aesthetics, fluidity and professional feel, backed by reliable engineering. The design recommendations and numerical targets below are proposed by the engineering assistant for owner review. No name/logo/font/theme selection yet.

## 2. Design principles

| ID | Principle | Concrete requirement |
|---|---|---|
| DB-01 | Original identity | Intentional wordmark/icon, recognizable automotive visual language, disciplined palette and meaningful detail; no copied product identity |
| DB-02 | Calm precision | Strong type hierarchy, coherent grid, consistent spacing, fewer unnecessary cards, clear contextual primary action; use whitespace to improve comprehension |
| DB-03 | Automotive editorial quality | Consistent reference-photo composition and high-quality fallback illustrations; no false trim, year or unit-specific imagery; preserve disclosure and provenance |
| DB-04 | Workbench efficiency | Gallery and dense aligned table share canonical selection and filtering; inspect and act without losing context; keyboard and pointer equally supported |
| DB-05 | Fluid native behavior | Immediate feedback, short interruptible motion, stable layout and focus; no artificial waits, misleading success or animation-gated commands |
| DB-06 | Professional trust | Accurate values and lifecycle states, clear status text, safe destructive actions, visible fictional-session boundary and accessible errors |
| DB-07 | Engineering feasibility | Reusable Qt components, bounded local assets, model/view virtualization, native window controls; profile effects before committing; no new paid dependencies |

## 3. Three distinct directions to explore (not selected)

| Direction | Visual language | Composition / interaction hypothesis |
|---|---|---|
| Obsidian | Deep graphite, restrained accent, crisp luminous contrast, cinematic automotive art | Compact rail, layered operational workspace, focused inspector, subtle surface separation; dark-native hierarchy without neon/glass overload |
| Precision | Light architectural surfaces, quiet neutral palette, editorial type, precise grid | Open workspace and table-first clarity, generous yet controlled whitespace, photographic focal points, crisp panel separation |
| Atelier | Dark identity shell plus refined light operational surface, balanced automotive editorial treatment | Distinct shell/workspace relationship, contextual inspector and layered action hierarchy; premium contrast without excessive fragmentation |

Candidate palettes, logos and typefaces are not final. Distinct concepts must differ in composition, density, hierarchy and interaction, not just recoloring. Explore all three using identical scenarios. D1 direction selection requires explicit owner approval. Light/dark/system appearance, command palette, resizable inspector and other enhancements remain proposed features until appropriate scope approval.

## 4. D1 deliverables and coverage

Minimum comparison package: for each of three directions, full high-fidelity Overview, Vehicles (gallery/inspector) and Rentals (register/inspector) at 1500x860 and 1280x720 logical dimensions (18 core frames total). Add one booking/quote-review frame per direction (3 additional frames) and representative table/selected/empty/error/disabled/focus state variants for each. Review minimum 1024x660 layout feasibility, and record any unresolved scaling/overflow constraints. D1 can be static high-fidelity designs, with interactions annotated; D2 provides functional prototype and system. Do not award a prototype or native implementation check for a rendered image. No unsupported controls portrayed as working; label proposed functions as concepts. Use original design assets, existing verified local references or explicitly labeled illustrative placeholders. Do not import competitor artwork.

| Workspace | Must show / preserve |
|---|---|
| Overview | 131 total, 130 available, 1 active, R1,400.00 active booked value in the pinned example; urgent R001 return, readiness, recent contracts and available units; no invented revenue or trends |
| Vehicles | Actual IDs/rates/availability, query/filter/sort, gallery/table choice, meaningful selected and unselected inspector, add/remove/photo gates; 131-record dataset with mapped photo or honest fallback |
| Rentals | Canonical ID search, filters, active/returned history, aligned amounts and status/timing, selected R001 and contextual return; archive/delete eligibility and errors |
| Booking | Vehicle selection, fictional customer fields, duration, expected date, reviewed quote, confirm/cancel; distinct stale quote, failed write and committed receipt states |
| SQLite Lab | Preserve isolated fictional boundary and five-step lab flow; separate design state/specification in D1/D2, shared primitives in E1/E2; never imply main SQL storage |
| Global | Native window controls, navigation rail, New rental, context-sensitive mode disclosure, visible focus, keyboard routes, safe dialogs and clear feedback |

Use fixed visual comparison date 2026-11-13 to match baseline screenshots (not current calendar date); retain actual seeded dates and prices. Do not use private or real customer data. Concept fixtures may be derived from baseline but must be explicitly labeled if illustrative.

## 5. Proposed design acceptance rubric (separate from development points)

| Criterion | Weight | Evidence |
|---|---:|---|
| Identity and visual craftsmanship | 25 | Original identity, hierarchy, grid, type, imagery and finish |
| Information hierarchy and workflow | 25 | Clear operational priorities, coherent register, discoverable actions, correct states |
| Interaction and motion | 20 | Predictable keyboard/pointer routes, stable selection, focus, transition specifications and later prototype |
| Accessibility and adaptability | 15 | Contrast, visible focus, multiple widths, scaling, long content, state coverage |
| Native feasibility and performance | 15 | Qt-native component mapping, resource limits, measurable performance plan |

Score each category 0–5 with written evidence: 0 absent, 1 fundamentally deficient, 2 substantial gaps, 3 meets core requirements, 4 polished and well evidenced, 5 exceptional and coherent with no material observed weakness at the review scope. Weighted score = sum(weight × score/5). D1 selection threshold proposed 80/100 with every category >=3/5. This is only a concept-selection floor, not final release quality. For E4 final aesthetic/interaction review propose 90/100 and each category >=4/5, with actual native evidence and explicit owner approval. Scores are qualitative review ratings, not measured performance or development completion. No score overrides hard gates; no owner approval inferred from silence.

Hard gates: no broken baseline behavior, invented operational data, misrepresented reference images, unlicensed assets, real customer data, unauthorized costs, inaccessible essential or destructive paths, or status expressed by color alone. Static D1 concepts may document intended behavior; D2/E1/E4 must demonstrate it. Unverified criteria stay pending rather than assumed passed.

## 6. Proposed native design and performance requirements

| ID | Target | Verification method |
|---|---|---|
| UX-01 | Ordinary local interaction feedback p95 <=100 ms | Input-to-first visible meaningful response, >=30 repetitions per representative operation after warm-up; record p50/p95 and failures. Durable operations have separately measured completion and actual progress/error; no synthetic success |
| UX-02 | 60 Hz target, 16.7 ms frame budget | On agreed representative Windows system with integrated GPU and approximately 8 GB RAM, capture actual presented frame intervals during scroll, sidebar, inspector and workspace changes; proposed p95 <=16.7 ms where refresh timing allows measurement tolerance of 0.5 ms; <=1% intervals >25 ms during steady animation, record stalls >50 ms separately; explain instrument limitations |
| UX-03 | Short purposeful motion | Press 70–90 ms, hover 100–140 ms, selection about 90 ms, tabs 140–180 ms, workspace 180–220 ms, panels 200–260 ms; initial ranges, D2 may tune with owner review. Reduced motion removes decorative transitions; immediate domain/focus updates |
| UX-04 | Adaptive desktop | 1500x860, 1280x720 and 1024x660 logical minimum; verify 100/125/150% OS scaling with actual available area recorded, no clipped essential actions, inaccessible scrolling or overlapping text; test collapsed/expanded rail, long values and resizing |
| UX-05 | Accessible contrast | WCAG-inspired normal text >=4.5:1, large text >=3:1, relevant active nontext controls/focus >=3:1; disabled state separately assessed; check rendered color pairs, not only tokens |
| UX-06 | Native keyboard and focus | All primary journeys keyboard operable, discoverable shortcuts, accessible names, focus distinct from selection, modal focus containment/return, Escape cancellation, Windows screen-reader check; preserve current reduced-motion preference |
| UX-07 | State fidelity | Distinguish empty/no result/loading/unavailable/failure/disabled/selected/focused/pressed and success; test no stale selection or false receipt; explicit confirmation remains required |
| UX-08 | Baseline regression parity | Retain all 150 distinct native CTests across Windows/Linux or approved documented equivalent; preserve 8 screenshot checks per OS and relocated Windows checks, add native state captures and targeted regressions |

E0 must record exact machine CPU/GPU/RAM, display refresh, OS, DPI, Qt version, renderer, release build, fixture, warmup and measurement tool. Measure cold/warm startup, scrolling, filtering, selection, navigation and booking with success/failure separately; use at least five cold and warm launch trials and record baseline values before setting startup target. E4 repeats same measurement protocol and compares results. Actual user hardware is not yet verified; no measured performance or universal 60 FPS claim. Use QML Profiler for diagnosis and appropriate presentation instrumentation for displayed frames; offscreen CI is not proof of physical display timing. If target hardware or instrumentation is unavailable, report blocker and request explicit revised acceptance rather than silently relaxing thresholds.

## 7. Design system direction

D2 must specify semantic light/dark-ready color roles, type scale, numeric formatting, spacing grid (proposed 4/8), radius/elevation, icon family and theme-aware asset treatment, component variants and state coverage. Include shell/nav, toolbar/search/filter, gallery/table, status, KPI, inspector, form, quote/receipt, dialogs and feedback. Preserve existing focus/reduced-motion semantics and original notices. Prefer a lightweight native rendering path; no blanket blur, per-card shaders, custom chrome, gratuitous 3D or external runtime fonts. Asset improvement target: coherent presentation for all 70 model families, whether approved licensed reference photo or clearly labeled designed fallback; no unsupported promise of 100% photo coverage. Preserve or improve current source-mapped coverage (60/131 records) unless owner approves a documented tradeoff; final release rights review is separate.

## 8. Historical preapproval criteria and progress

This section records the original draft gate and historical progress. Owner approval below supersedes the pending status; live progress is in [continuation state](../../CONTINUATION_STATE.json).

Owner review is required for this v0.1 brief, identity goals, rubric thresholds and proposed quality targets. D0-02 earns 3 points only after explicit approval of this exact version or a revised version. Current accepted development remains 12/100 and D0 2/5. Approval of this brief authorizes concept exploration, not selection of Obsidian/Precision/Atelier, final branding, new operational feature scope, paid tools or showcase publication. The separate provisional development weighting plan remains provisional unless explicitly approved. D1-04 and D2-04 retain their separate owner gates. If owner requests changes, revise/version the brief and do not award D0-02 credit until accepted.

## Approval record
Explicit owner approval on 2026-12-11 of MASTER_DESIGN_BRIEF.md v0.1 at e6978a8f157e2b7e9bbb31a8b52875f3f482f967: "I approve the Rental Studio master design brief v0.1, including its proposed quality criteria and performance targets. Record D0-02 acceptance and proceed to D1 design exploration." Approval is limited to brief and exploration; no final direction, expanded scope, spending or weighting approval.
D0 accepted; current checkpoint 15/100 before D1 work. Historical draft status language above records the proposal at time of review.

## DB-01 owner clarification (2026-12-11)
Final public identity must be distinctive and marketable, not Rental Studio or another generic name. See [brand exploration](BRAND_EXPLORATION.md). No changes to approved performance targets or weights.

## Owner imagery clarification (2026-12-11)
The [vehicle image coverage addendum](VEHICLE_IMAGE_REQUIREMENT_2026-12-11.md) supersedes the generic-fallback sufficiency allowance for the pinned catalogue. Historical v0.1 approval retained; other quality targets and weights unchanged.

## Performance acceptance method clarification (DEC-040, 2026-12-13)

Owner explicitly approved a proportionate portfolio-first method in [DEC-040](../engineering/DECISION_REGISTER.md). UX-01/UX-02 numerical targets remain design aspirations, not mandatory instrumented certification for E0-03/E4-01; use existing quantitative Qt diagnostics and practical native usability review under the [revised checklist](../engineering/E4_PHYSICAL_OWNER_RUNBOOK.md). No claim that physical input-to-visible, process-to-visible or presented-frame thresholds were measured or passed. Historical approved brief preserved; UX-03 through UX-08, aesthetic quality, accessibility, visual/integrated approvals and release boundaries unchanged.

## Accessibility acceptance method clarification (DEC-042, 2026-12-13)

The owner approved a practical evidence method for E4-02 in [DEC-042](../engineering/DECISION_REGISTER.md). UX-04 numerical viewport/work-area verification and UX-05 numerical rendered contrast verification are replaced for acceptance by the completed real native review and existing regression evidence. Original numerical values remain design targets; no numerical compliance certification is claimed. Actual OS scaling, accessible controls, keyboard/focus, screen reader, reduced motion, readability and state coverage remain required. Other criteria, final visual/integrated approvals and publication boundaries remain unchanged.
