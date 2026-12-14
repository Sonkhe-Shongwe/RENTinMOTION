# LDW v1.0 | Live Development Workspace

Adopted under DEC-038. This is the development collaboration contract for RENTinMOTION, subordinate to [AGENTS](../../AGENTS.md) and complementary to [RAPID](RAPID_DIRECTIVE.md). It changes execution workflow, not the product scope, stack, acceptance weights or approval boundaries. Refer to [live state](../../CONTINUATION_STATE.json) for implementation and owner-local verification status.

## Objective

Keep a persistent, runnable native application available to the owner, with a low-friction cycle: review actual interface, describe change, implement, synchronize, refresh, review. Avoid requiring a fresh application archive for each aesthetic iteration. Use the real C++17/Qt Quick/QML application and fictional records, not a disconnected web mockup or a second product.

## Three modes

| Mode | Purpose | Evidence and boundary |
|---|---|---|
| LIVE | Rapid visual and interaction iteration | Explicitly marked development preview; tentative changes do not earn formal acceptance. |
| QA | Source-pinned integrated functionality, visual, performance and accessibility checks | Normal embedded build, applicable regression suite and native evidence under the approved verification method; no preview substitutions. |
| RELEASE | Reproducible clean/offline distribution and curated showcase | Existing separate owner approval; no new publication authority. |

## Persistent workspace design

Use a single owner-local workspace with a separate source checkout, installed runtime/Qt dependencies, isolated fictional working directories and a last-known-good review revision. Provide a simple launcher with Launch, Synchronize, Refresh, Rebuild when available, Rollback and Diagnostics. Show current backend build and active interface revision, mode and synchronization/launch failures. Keep the existing normal launch and bundled QML path unchanged.

Prefer an explicitly selected local QML preview path loaded by a compatible native backend, using the same QML files, context properties, registered types, resources and domain controllers as the embedded UI. Investigate local import/resource resolution first. QML, typography, spacing, layout and compatible visual changes can be synchronized as source deltas and refreshed without a new native build. A controlled application restart through the launcher is an acceptable first implementation; true in-process hot reload is optional and must not be claimed until demonstrated. Do not recreate the product in another stack or duplicate its business logic.

Use a dedicated review checkout, pinned revision or clean fast-forward synchronization; preserve owner-local/unpublished work, never reset a dirty checkout. Preview compatible revisions only. Native changes, incompatible QML context/type changes, compiled resources, build flags or dependencies require a compatible incremental local build or separately authorized verified native handoff. Reject unsupported combinations rather than showing a misleading preview. No automatic execution of arbitrary downloaded scripts; user-triggered sync/launch, identified source and explicit preview mode. Preserve existing data policy, image provenance, domain safeguards and R0. Keep rollback to a known compatible revision without rewriting Git history or overwriting data. A workspace refresh must never launch against real/customer data.

## Collaborative loop

Owner feedback -> focused source edit -> targeted local/hosted checks -> publish a coherent Git checkpoint -> synchronize changed files -> refresh -> owner review. Ordinary automatic CI stays enabled; do not require manual full packaging or owner retesting for each visual tweak. Batch meaningful visual refinements before formal integrated acceptance. Source-only updates are distinct from backend or deployment changes. Keep the live state's task/evidence routing authoritative, and record owner acceptance explicitly.

## No routine manual downloads

Apply the owner clarification in [AGENTS](../../AGENTS.md). Use the existing launcher directly from RIM-LDW: `python .\Source\tools\ldw.py --repo .\Source --workspace .\Workspace diagnostics` (or `mark-good`, `refresh`, `rollback`, `launch` as appropriate). The optional checkpoint 171 menu is not required. The initial demonstration is [historical verified evidence](LDW_OWNER_ACCEPTANCE_176.md); do not repeat it as routine setup. For ongoing review, inspect diagnostics and preserve the last-known-good revision until the owner explicitly reviews a replacement. A compatible refresh must retain the recorded executable identity; native or tool changes require a compatible rebuild. Source synchronization is user-triggered Git fetch through the existing launcher, not a manual archive download. Close the application before another action. Only use a manual transfer if no viable authorized route exists; explain why first. No new grants or acceptance changes.

## Historical implementation sequence and exit criteria

1. Inspect current engine/module, launch flags, resources, fixture isolation and local prerequisites. Choose the smallest reliable explicit preview mechanism; document compatible source/backend identification and failure behavior.
2. Implement launcher and source synchronization, external QML preview (or justified equivalent), bounded refresh and rollback. Use the existing verified baseline as a reference; one-time bootstrap may require local tooling or a separately authorized QA kit. This directive does not authorize a new package, installation on owner's machine, paid tools or manual dispatch.
3. Demonstrate two successive aesthetic-only changes in the same persistent workspace without downloading another full executable bundle or recompiling C++; verify correct native domain behavior, fallback/rollback and ordinary embedded launch unchanged. Use a targeted native regression test for the preview path and existing normal test inventory at milestone. Verify owner-local usability and report actual prerequisites/limitations. Until demonstrated, label LDW unimplemented or partially verified.
4. Historical handoff: deferred E0/E4 QA was subsequently accepted under DEC-040 through DEC-043. Do not repeat it without a concrete affected regression. Release remains separate; follow live state.

**Development must be continuous. Packaging must be purposeful.**

## Frontend refinement after baseline acceptance

Under DEC-044 preserve the accepted QA executable and source. Collect owner feedback, make only specific authorized changes in LIVE, synchronize and refresh, verify affected functionality, and review the revised UI before candidate promotion. Do not automatically reopen unaffected acceptance or silently transfer acceptance to changed behavior. Local release preparation may continue against the pinned baseline; publication remains separately gated. No speculative redesign or recurring downloads.

## Cached toolchain recovery (219)

The launcher now supports `--reuse-workspace <existing successful workspace>` to discover installed tools from its recorded Qt prefix and CMake cache; no manual PATH reconstruction required. `preflight` validates the toolchain and prints the intended source/build without compiling. `--branch` selects a named remote branch for LIVE synchronization, with main retained as default for existing workspaces; `--revision <full SHA>` enforces exact source/target identity. `review` requires a pinned revision and launches the normal embedded fictional application (builds only when state is absent; otherwise validates and reuses the saved executable). Preserve dirty checkouts and incompatible failed caches; new recovery build directories are used rather than deleting old builds. For an older pinned candidate, run the updated launcher from a separate tooling directory or main checkout, not from the old candidate's launcher. [Checkpoint evidence and owner route](LDW_TOOLCHAIN_RECOVERY_219.md). The 219 record describes the historical recovery stage. For subsequent owner-local launch and build-path evidence, use the [live state](../../CONTINUATION_STATE.json); do not replay historical setup. No new acceptance method or authority.
