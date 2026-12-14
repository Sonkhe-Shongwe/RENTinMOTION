# Royal Graphite | Distribution preparation 238

DEC-055 authorizes scoped MIT licensing, separate distribution preparation, and revised REL-01 acceptance. [Local package receipt](ROYAL_GRAPHITE_PACKAGE_VERIFIED_235.json) remains immutable. Original executable SHA-256 87e2c3836dc9bed3a85faafdad6abf51a4f6315e906425655af6e783abe3c51e; original manifest SHA-256 0d7cb834981913dba1dd92d5e16cc9a280e76e787f86c4c34a20faca477628ee. Application source unchanged.

## Implemented

- [Original-code MIT grant](../../LICENSE) and [third-party notices](../../THIRD_PARTY_NOTICES.md). Exact upstream LGPLv3, GPLv3, GCC runtime exception and reference winpthreads texts retained in release-notices. All previous asset and font/icon attribution retained.
- Plan 0.4-provisional replaces only clean offline acceptance with existing local portable verification plus targeted verification of final distribution copy. No change to weights, existing accepted points or publication approval.
- [No-build distribution script](../../tools/Prepare-RoyalGraphite-Distribution.ps1) checks the exact verified original package and compiler state, copies payload except the 12 QML tooling DLLs and Qt6Quick3DUtils.dll, rejects retained PE imports of any excluded library, reports external imports, copies committed notices and installed matching Qt SBOMs where available, records compiler and auxiliary DLL provenance and hashes, creates a distinct distribution manifest. Original and derivative payloads are rechecked after actual verification on a disposable copy. Ordinary startup smoke and the same eight packaged checks exercise the changed distribution copy only, using the proven test environment for fixed-size captures. Receipt copied to clipboard. No recompilation, deployment, installation, automatic retry or original-package modification.

## Remaining runtime obligations

The script intentionally records NOTICE REVIEW REQUIRED even on successful runtime verification. Inspect actual SBOM/notice files and compiler version, applicable third-party attribution and corresponding source, Microsoft D3D redistributable provenance and Mesa/LLVM notices. The exact source archives are at https://download.qt.io/archive/qt/6.10/6.10.2/submodules/. An upstream URL alone does not discharge all corresponding-source requirements. Winpthreads text is a versioned reference until matching runtime is established. No assumption that all retained binaries are LGPL; review exact relevant components. If optional external DB client imports appear, preserve them as explicit limitations rather than claim full dependency closure. No new public distribution until resolved.

## Verification status

Script and Git tree structurally checked; Windows execution, installed SBOM bytes and full Python documentation validator not available in this session. User execution required for new local distribution candidate; no clean offline or high-DPI certification. No additional earned points until revised REL-01 fully accepted. REL-02 durable media and final documentation, REL-03 publication remain pending.
