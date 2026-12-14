# RENTinMOTION | Royal Graphite release preparation 231

Owner-approved application source: `35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df`. DEC-054 authorizes REL-01 and REL-02 preparation, not publication. [Native verification](ROYAL_GRAPHITE_POLISH_VERIFICATION_230.json) passed 155/155 on Windows and Linux; [media](ROYAL_GRAPHITE_RELEASE_MEDIA_231.json) is derived from that exact run. Prior DEC-043 package recipe and all historical builds remain pinned and preserved.

## REL-01 | Local staging

The [new staging script](../../tools/Prepare-RoyalGraphite-ReleaseCandidate.ps1) adapts the historical eight-check package recipe to the approved source. It uses the existing Source-RoyalGraphite-QA and Workspace-RoyalGraphite-QA toolchain, creates a short separate detached RC-Source worktree and RC-Work workspace, and builds the pinned source once if a valid release state does not exist. It rejects mismatched or dirty source and changed executable hash; it never resets the existing checkout or replaces the previous QA build. A successful saved release build is reused. Stage and test on separate copies, use the existing windeployqt and system-only verification PATH, record a per-file manifest and original/staged executable digests. Preserve failures; no automatic retries or installation. The old executable predates the polish and cannot be represented as the final one.

Run the pinned script from the existing RIM-LDW root using Git synchronization; the operator command is supplied at handoff. Close the running app first. On completion report SUMMARY.json (source, hashes, eight checks, local result), or the exact failure. This stage is local relocated verification only; a clean Windows offline environment and dependency/application/asset redistribution notices and rights remain separate acceptance requirements. No distribution before these are resolved. The existing asset metadata/credits and licence files are included; no new redistribution permission inferred.

## REL-02 | Media and documentation

The [showcase draft](ROYAL_GRAPHITE_SHOWCASE_231.md) is updated for the exact approved source. Both run 212 archives were retrieved and SHA-256/CRC verified; all 119 images decoded/verified. Four PNGs extracted without re-encoding, 54 frames encoded into a 27-second H.264 montage and fully decoded. All nine stages visually sampled. Exact filenames and hashes and reproducible encoding route in the [media manifest](ROYAL_GRAPHITE_RELEASE_MEDIA_231.json). Source-matched media is prepared; durable binary placement and portable launch/documentation verification remain outstanding. No owner archive download necessary for this preparation.

## Limitations and gates

The script was adapted and structurally checked via connector, not executed in Windows here; the pinned source itself passed hosted native CI. Python documentation validator and PowerShell runtime tests unavailable in this environment; no claim of passing them. No new weighted points until full existing criteria are satisfied. Final identity, redistribution and publication remain explicitly separate. No showcase edits, releases, tags, paid resources or manual CI dispatch.
