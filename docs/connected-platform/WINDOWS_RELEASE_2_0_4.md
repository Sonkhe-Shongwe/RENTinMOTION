# RENTinMOTION 2.0.4 | Windows installer release

GitHub published Windows 2.0.4 on 2026-12-21 at 18:14 UTC. The owner approved redistribution under [DEC-058](../engineering/DECISION_REGISTER.md#dec-058--windows-204-installer-redistribution-checkpoint-249), subject to licensing and integrity verification. This version targets Windows 11 x64. The connected-platform and original desktop acceptance registers retain their 100/100 baselines. Release assets are hosted at R0 additional cost. [GitHub release storage policy](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas)

## Download integrity

| Asset | SHA-256 |
| --- | --- |
| [Windows installer ZIP](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Windows-x64.zip) | `63525289af3138db9c86939759899909b807682a0e8a5c6d88b3fe78e3245bf3` |
| [Third-party source companion](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.0.4/RENTinMOTION-2.0.4-Third-Party-Source.tar) | `af5b0e6014c3bfbc7e4249fe802e399c16d6e4056cc3d94fdb8b5a20cbbea37c` |

See the [release notes and checksum file](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4) and [Windows setup guide](WINDOWS.md).

GitHub reported matching sizes and SHA-256 digests for all three release assets. Anonymous downloads of the installer and checksum file matched the verified bytes. The public tag resolves to the verified application source. Both public web links returned HTTP 200.

## Package verification

- The verified application executable is byte-identical to the local 2.0.4 build. Its SHA-256 is `6a492513d861c6dc266607ec36f2ea86e0deb8c3850a862503da27b8b5a5368a`. The [source revision](https://github.com/Sonkhe-Shongwe/RENTinMOTION/tree/5cbe3203c87c0044e23285cf0fe0b8f328be9074) is the release tag target. The [original local verification](PRODUCT_PRESENTATION.md) remains available.
- The public package excludes development plugins, unused database drivers and auxiliary libraries that are unnecessary on the verified Windows target. All 80 retained PE import tables resolved. The release includes the original executable and setup scripts, 1,633 verified payload files, component notices, and seven corresponding-source archives. The Qt source hashes and GCC SHA-512 matched their upstream release checksums. The exact MinGW-W64 build recipe, patches and runtime snapshot accompany the GCC and Qt sources. [Distribution notices](WINDOWS_DISTRIBUTION_NOTICES.md)
- On Windows 11 Pro x64, the installer engine successfully installed from the extracted release ZIP. Ordinary desktop startup and offline analytics passed. The connected check passed booking, reporting drill-down, check-out, return and write-back to the web API against disposable local D1. The packaged Qt libraries also reached the public health endpoint over Schannel HTTPS. Installer testing used an isolated installation root with Start menu creation suppressed.
- The local 2.0.3 → 2.0.4 update rehearsal detected the release, rejected a corrupted archive and preserved the SQLite records after update and rollback. The first test in a deeply nested scratch directory failed while moving the staged payload. The final package omits upstream test-fixture notices and passed from a shorter isolated path.

The executable and setup scripts are unsigned. The supplied hashes verify integrity. Use a trusted service address and trusted local media. The included Qt 6.10.2 runtime is covered by upstream [Qt security advisories](https://www.qt.io/security-advisories).
