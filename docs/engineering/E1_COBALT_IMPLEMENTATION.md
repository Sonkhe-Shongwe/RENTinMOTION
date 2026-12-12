# E1 | Cobalt production implementation (historical checkpoints 79–89)

These are historical engineering records; E1 acceptance was reopened at DEC-030. See [visual reconstruction](E1_VISUAL_RECONSTRUCTION.md) and [live state](../../CONTINUATION_STATE.json) for current work and verification. No historical acceptance or source claim is silently carried forward.

## Authority and acceptance

D1 Cobalt Quiet Luxury v1.8 and D2 system approved. DEC-027 authorizes E1 implementation while E0-03 remains unearned and is verified at E4. No final brand or release approval. Use [D2 system](../design/system/d2-native-v01/D2_SYSTEM_REVIEW.md) and [D1 selected reference](../design/concepts/d1-cobalt-photo-v18/DESIGN_REVIEW.md). Do not replace actual domain workflows with lab specimens.

## First increment (79)

Production default shell: graphite #101114, porcelain #F5F7FA, selected #25334A, primary #174DAB, dark focus #90B9FF; 6px shell controls, flat footer, provisional RENTinMOTION name. Preserve the live clock and isolated Lab routing, booking primary, native chrome, focus paths, session notices and all literal named controls. Expanded rail 236 wide, 218 intermediate (1280 layout preservation), 180 at <=1060; collapsed 76. 218 intermediate is an integration decision, not a separate design approval. D2 panel/workspace/hover/press timing 240/200/120/80, zero under reduced motion. Other workspace palette and layout remain legacy until dedicated E1 slices. No image assets changed.

## Verification

Recover checkpoint 78 native cache/direct diagnostic run 48887921762 before attributing performance improvements. Compile checkpoint 79 and require exact 150-name inventory, all tests, ordinary/reduced motion, keyboard/selection/booking, screen captures, Windows walkthrough and relocated application. Updated assertions only for approved superseded visual/duration tokens and responsive width; retain intermediate/reversal, contrast and functional checks. Review actual screenshots against Cobalt reference (wide, compact, minimum, expanded/collapsed). No E1-01 points yet; shell fidelity, minimum-size and integrated behaviour still need actual evidence. Physical baseline and E4 comparison remain outstanding; do not interpret hosted renderer as physical proof.

Next: verify checkpoint 78 and 79, correct any regressions, complete E1-01 then implement actual Overview, Fleet and Rentals slices with native evidence. Keep all 131 fictional records, image references and original workflow authority. 

## Checkpoint 80 | Overview source

Checkpoint 80: checkpoint 78 exact 150-name inventory and 150/150 CTests per OS, immutable photo parity, 240/240 hosted diagnostics and Windows walkthrough/relocation passed. Verified diagnostic ZIP and recalculated quantiles; CPU differs from checkpoint 77, no causal/physical claim. Checkpoint 79 Linux full native pass and genuine 1500x860 screenshot reviewed (artifact 16577150181, SHA b978bace0d71511b4d41e73650b4fda31ab79d773e9437285b22c8b94bea52a2); Windows CTest step completed and diagnostic running. Overview first source increment: white priority panel, blue actions, model-reference matte/contain, semantic tokens, adaptive two-column metrics and stacked narrow panels, unavailable-value disclosure; preserved existing icon assets, C++ data/actions and test inventory. New CI pending; no E1 credit.

[Checkpoint 78 evidence](E0_VERIFICATION_78.json). Existing target-size panel proportions retained; narrow content width <900 stacks panels and uses two-column KPIs. Existing C++ data, oldest-overdue and available-vehicle actions, focus routes and provenance preserved. Existing inverse icons on cobalt metric backgrounds. Minimum-size assertion extends original Overview smoke; screenshots uploaded by CI. No final fidelity/acceptance claim.

## Checkpoint 81 | Verified shell and Fleet implementation

Checkpoint 81: checkpoint 80 exact 150/150 native CTests each OS, Windows diagnostic/walkthrough/relocation passed; verified both screenshot ZIP SHA-256, 40 actual PNG sizes, reviewed eight wide/compact/minimum/expanded/collapsed shell/Overview captures. E1-01 engineering accepted +4 on verified native shell and adaptive layout. Overview core visual/data verified, but corrected unavailable/multiple-overdue wording pending new CI; E1-02 stays open. Fleet actual source increment: cobalt filters/selection/focus/booking, matte contain photos, semantic status chips, compact toolbar and independent inspector scroll/focus reveal below 700px; unchanged domain services, identity, provenance and test inventory. New native regression and screenshots pending. E0-03 physical remains deferred.

[Native and visual evidence](E1_VERIFICATION_80.json). Narrow inspector uses existing content in a Flickable only below 700px; wider layout preserves original geometry. Keep synchronous validated photo provider reads for now rather than introduce background access to mutable C++ state; physical decode/scroll timings and further visual refinement at E4. No new assets/dependencies. New photo-fit/minimum focus assertions extend existing Fleet smoke. No E1-02/03 points until native and visual confirmation.

## Checkpoint 82 | Complete production model images

Checkpoint 82: checkpoint 81 exact 150/150 native tests per OS, Windows diagnostic/walkthrough/relocation pass; both archive hashes and 52 actual PNG dimensions verified. Actual screenshot exposed production photo coverage mismatch (e.g. C094 Audi RS6 Avant generic art). Root cause: old production map only batches 01–05, and existing test expected missing images. Reconciled canonical coverage TSV, D2 credits and 131 live seed rows: 70 unique families/assets, zero identity/path discrepancies. Production resources now use approved 70 photos and existing credit/hash metadata, live make/model mapping, historical five-record fixture and custom sidecars unchanged. Existing portfolio smoke now requires 131/131 decoded pixel/identity/credit matches and 70/70 raw hashes; real main Overview multiple-overdue/unavailable binding/restore test added with copy-only provider. Source only pending CI. E1-02/03 remain pending, no new points.

[Verified checkpoint 81](E1_VERIFICATION_81.json). Production now reads the exact approved existing coverage TSV and D2 catalogue JSON, no second independently maintained model map. Existing old acquisition assets retained in repo; only selected approved references bundled in portfolio. Preserve legacy 5-record test fixtures and non-portfolio defaults. Do not infer 131/131 runtime pass before new CI; no new imagery acquired or licences invented. Actual QML read-only test uses temporary synthetic copy provider and restores root context; no writes. No new test names or progress credit.

## Checkpoint 83 | Resource correction

Checkpoint 83: checkpoint 82 native builds succeeded; 148/150 tests per OS. Both portfolio catalogue sizes failed (Linux exact C001 identity/attribution mismatch). Leading source diagnosis: three original JPEGs registered twice with different BASE values, risking Qt resource alias collision. Removed duplicate resource group; historical fixture and portfolio share canonical resource paths while retaining respective credits and fixture fallback behavior. Added direct missing-resource check and detailed mismatch evidence. Corrected stale recent-row binding to snapshotAvailable and disabled active navigation when unavailable. Existing 131/131 identity/pixel/credit, 70/70 raw hash and all 150 test names retained. New CI pending; cause not runtime-confirmed. No acceptance points.

[Failure evidence](E1_FAILURE_82.json). No native success claimed. The consolidated resource group retains identical file bytes and paths used by the new full-coverage oracle. No waiver, no fallback substitutions.

## Checkpoint 84 | Snapshot-aware Overview

Checkpoint 84: checkpoint 83 both builds and 150-name inventories passed, 148/150 tests each OS. Linux both portfolio tests verified 131/131 identity/credit/decoded pixels and 70/70 raw hashes, multiple-overdue passed; unavailable state failed (true false). Windows same two tests failed but detailed assertion output absent, so no Windows image credit claimed. Source defect: overdue button relied on oldest ID metrics signal, which intentionally does not fire on failed read. Explicit snapshot-aware gating and truthful copy, compact unavailable label, per-predicate logs and same-provider recovery verification implemented. Portable CTest log extraction and failure artifact added. Full criteria retained. New CI pending; no points.

[Checkpoint 83 failure evidence](E1_FAILURE_83.json). No changes to read-model semantics or transaction authority; UI explicitly depends on availability. No weakening of tests.

## Checkpoint 85 | Verified Overview/Fleet and Rentals source

Checkpoint 85: checkpoint 84 native 150/150 per OS and exact inventory, production 131/131 identity/credit/decoded pixels and 70/70 hashes passed at both sizes; multiple-overdue, unavailable, recovery and protected bytes passed. Linux detailed predicates true; Windows portfolio tests passed despite omitted detailed output. Both screenshot ZIP digests matched, 80 PNG dimensions checked and 16 actual captures reviewed; previously missing C094, M001 and C121 correct; minimum Fleet and Overview verified in historical five-record fixture. E1-02/03 engineering accepted +8. E1-04 source increment integrates Cobalt register, selected contract matte/contain, metrics, selection/status, booking quote/actions, contract detail and return/archive confirmations; preserved domain guards and original geometry. CI pending. E4 physical/final aesthetic/assistive acceptance separate.

[Evidence](E1_VERIFICATION_84.json). Existing primary commands, focus handlers, validation and C++ state preserved. Historical destructive button colors preserved; return/archive shared confirmation opt-in Cobalt. Existing geometry retained pending native review; minimum Rentals layout and final integrated motion still open. No E1-04/05 credit.

## Checkpoint 86 | Native Rentals review and adaptive register

Checkpoint 86: checkpoint 85 exact 150/150 tests both OS, Windows diagnostic/walkthrough/relocation passed; both screenshot ZIP hashes verified, 88 PNG files verified; reviewed eight actual wide/compact register/booking captures. Visual issue: header STATUS and RETURN TIMING not aligned to rows. Minimum Rentals layout remains unverified. New source: shared fixed column widths and 10px row/header padding, flexible vehicle column, right-aligned amounts, narrow width <900 stacks inspector beneath register and uses 2-column KPIs; wide/compact split remains. Extended existing native Rentals smoke to require column alignment, actual 1024x660 stacked geometry, return-action focus reveal and screenshot capture without writes. New CI pending; no E1-04/05 credit.

[Evidence](E1_VERIFICATION_85.json). Existing wide/compact height constraints and functional paths retained; the narrower register stacks instead of squeezing fixed controls. New native test preserves all original geometry and action assertions and verifies minimum after them. No release or physical performance claim.

## Checkpoint 87 | Narrow Rentals focus reveal correction

Checkpoint 87: checkpoint 86 both native builds succeeded, 148/150 tests each OS. Linux wide/compact PA Rentals tests passed alignment/stacked assertions then failed focus reveal (viewport y97..642, return y991..1035). Windows same two tests failed, exact GUI assertion detail absent. Existing page reveal helper ran only for custom focusEnabled routes, not ordinary focus changes. Added narrow-only page descendant focus connection with layout-settlement recheck; tests require genuine lookup-to-return focus event, reverse restore and repeated reveal, unchanged geometry and fixture bytes. New CI pending; no points.

[Failure evidence](E1_FAILURE_86.json). Narrow-only behavior avoids changing previously verified wide/compact scroll navigation. No weakening of tests or domain changes.

## Checkpoint 88 | Verified focus and latest lifecycle outcome

Checkpoint 87 exact source 00b43e3, run 48930169653: 150/150 CTests on each OS; Linux wide/compact alignment, stacking, repeated focus reveal/restoration and protected fixtures passed. Both screenshot ZIP digests verified; 96 PNGs decoded; 12 reviewed native register/booking/minimum captures and six Windows journey frames from verified archive. Booking/return/history/availability demonstrated. Old booking receipt remains visible after return; checkpoint 88 prioritises the actual C++ return outcome without erasing the retained booking receipt. Added real booking-to-return outcome assertion and minimum contract/return confirmation, cancel and focus restoration captures. New source verification pending; E1-04/05 remain unearned.

[Checkpoint 87 evidence](E1_VERIFICATION_87.json). No C++ transaction or receipt semantics modified; status lane uses controller outcome only, with booking receipt retained. Minimum modal tests cancel rather than write. Existing CTest inventory unchanged.

## Checkpoint 89 | E1 engineering closure

Checkpoint 88 source 6af3886, run 48941588618: exact 150/150 CTests on each OS; minimum focus, contract details, cancel and latest authoritative return outcome passed. Verified three archive SHA-256s and decoded 104 PNGs plus 54 walkthrough JPEGs. Reviewed eight minimum modal captures (1024x660) and four real Windows journey frames (1280x720); correct R001 R1,400 booked total and R003 returned banner/vehicle availability. E1-04/05 engineering accepted +6; E1 18/18, overall 60/100. Final visual/physical/accessibility and release acceptance remain separate. E2 primary schema/migration proposal prepared; DEC-007 owner approval required.

[Verified evidence](E1_VERIFICATION_88.json). The E1 implementation gate is closed; E4 quality targets and final owner signoff remain independent.
