# Royal Graphite | final regression batch 215

Parent `b0d83b09435af5a9ed0c05c1f3a7313eb4653a61`; [draft PR #3](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/pull/3), DEC-051. Accepted main and original Codex branch unchanged. No promotion or release authority implied.

## Exact prior run

[49361072912](https://github.com/Sonkhe-Shongwe/RentalStudio-Development/actions/runs/49361072912): builds and exact 155-test inventories passed on both platforms. Windows 152/155 (tests 18, 81, 82 failed), Linux 153/155 (81, 82 failed); former Windows-only test 80 passed. Linux diagnostics: UX-VIS-002 expected an obsolete hidden header, but the real StudioDialog header is visible, 628x64, semantic title "Rental contract". Source review confirms the content has no second contract heading. Windows failure archive 16793909197 independently retrieved; SHA256 a2ca327f73201eb31d58d9373582c57f6407f9ed350a4d55404c7d37c6782e0e matches metadata. Test 18 failed with empty output; exact cause unknown.

## Implementation

- Preserve Codex's shared visible dialog heading. Give actual header and label stable names; assert exact rendered title, semantic title, label containment and no overlap with contract identity. Retain all existing data, modal focus, fixture and screenshot assertions.
- Move Fleet history explanation ahead of the disabled removal control, so the reason is not pushed past the viewport. Keep exact domain guard and warning. Fit two rows in the selected gallery when its actual viewport is at least 464px without lowering the prior readable sizing target. These address known geometry sensitivities but are not claimed to explain the silent Windows failure.
- Force Qt stderr logging in the existing Fleet and contract-detail CTests, scoped to tests only. Preserve all names, arguments and timeouts. No workflow dispatch or new dependencies.

Validation: exact-match source edits, static inventory count and scoped diff; full native test execution pending normal CI. No new accepted checks or weighted progress. 97/100, E4 10/10, REL 0/3. Next reconcile exact new CI and render evidence, then owner visual acceptance before controlled promotion. No local unpublished owner state inspected; full documentation validator not executed.
