# LDW toolchain recovery | checkpoint 219

Owner approved permanent launcher improvement following the local Royal Graphite bootstrap error "[WinError 2] The system cannot find the file specified". Source checkout and both workspace directories existed; no new state.json was created. The original launcher called CMake by name and relied on ambient PATH; missing CMake is a strong hypothesis, not an independently verified diagnosis of that machine. The owner authorized tooling repair, not candidate promotion.

## Implementation

- tools/ldw_toolchain.py (blob 5030348de80038f4652169f9cf2b33fd8abe009e): recover Qt prefix, CMake, generator, C++/optional C compiler, Ninja/build program and associated PATH from a named successful workspace cache. Validate configuration and executable paths; explicit stage failures. Resume compatible cache or use separately named recovery directory, never delete failed caches.
- tools/ldw.py (blob 52c0680fa5c5f98dded5aa9d0148e52dd3b7b28f): preflight, reuse-workspace, explicit branch and revision options; embedded review builds when state absent and reuses verified executable otherwise. No automatic checkout or reset, retain existing LIVE actions and compatibility checks. Normal review launches the pinned embedded build with no persistence/preview flag.
- tests/test_ldw_toolchain.py (blob acc2a4787ab926cb39b015b4d23cf79d0e827ba7): six focused standard-library tests, all passed in local Linux container; exact tested blobs matched GitHub created blobs. Python compilation check passed for both modules. Additional synthetic integration exercise with temporary Git repository and mock CMake/launcher passed five checks: preflight without state write, pinned build and embedded launch, repeat review with no build, wrong pin rejection, dirty checkout rejection. No actual Windows or Qt build performed. Direct Git clone unavailable due DNS, source reconstituted and exact blob hash verified.

## Owner route

From RIM-LDW use the new main launcher, with --repo Source-RoyalGraphite-QA --workspace Workspace-RoyalGraphite-QA --reuse-workspace Workspace-GrandTour --branch integration/royal-graphite --revision 8ed54987abe7d3d6ee2ab4e8f042c5705238eb41 review. The pinned candidate lacks these new tooling files, so fetch the main tooling commit and extract the two tools to a separate sibling tooling folder, or use a separate clean main tooling checkout. Do not alter the pinned source. The prior failed cache remains intact; no downloads or installs beyond existing Git synchronization. For diagnostic-only use preflight. Successful real launch remains the next evidence; inspect explicit error stage if blocked.

Candidate 8ed54987abe7d3d6ee2ab4e8f042c5705238eb41, run 49368740255 both 155/155, unchanged. Main application source remains accepted Grand Tour. No new native acceptance, weights, release, manual CI or showcase changes. Ordinary automatic main CI may run for tool change; it is not candidate verification. Follow LDW directive and state.
