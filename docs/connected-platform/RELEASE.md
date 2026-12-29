# RENTinMOTION | Production releases

## Active web release

**RENTinMOTION 2.1.1 is complete.** The hosted application and public Windows MSI are based on checkpoint `49f28f2`. The connected-platform acceptance baseline remains 100/100, with no additional points awarded in this release. The rollout ran at R0.

The owner authorised the RENTinMOTION 2.1.0 production rollout from [checkpoint 2b0ac2b](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/2b0ac2becd3157cffc8ef1fe042c99f0e9b87763) on 2026-12-29. The connected platform retains 100/100 accepted points, including 5/5 for P7. The release adds no additional weighted points.

| Item | Verified value |
| --- | --- |
| Customer portal | [Public customer portal](https://rentinmotion-connected.sonkheshongwe.workers.dev/) |
| Staff and administrator portal | [Public Rental Desk](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) |
| Worker | `rentinmotion-connected`, version `c243068b-b36c-4f39-a342-96b93ea096b0`, at 100% traffic |
| Rollback anchor | `d78a2882-8cdf-44eb-a8c2-06242c15e7f0`, the previous 2.1.0 version with the same D1 and Durable Object bindings |
| D1 | Applied migrations 0007 and 0008 to the existing database. The before-and-after exports matched all 7 accounts and their existing credentials, 22 bookings and 6 vehicles. |
| Routing and cost | Existing workers.dev routing with Preview URLs disabled. Workers Free, existing D1, and one SQLite-backed Durable Object class. R0 additional expenditure. |

The owner approved deploying display-name synchronisation from [checkpoint 49f28f2](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/49f28f21ae1709259e0729fc797e6b5f02164b7e). Both live pages and all 30 bundled assets matched that build. D1 health and password configuration passed, and the existing database had no pending migrations. An open live Rental Desk and a Windows probe using the same ConnectedClient both picked up a name saved by the other without a refresh. The temporary test account and its sessions were removed after verification.

During the original 2.1.0 rollout the private pre-migration SQL export was restored in memory and passed integrity and foreign-key checks. The additive migrations then passed against that copy with the original rows intact. The deployment test switched live traffic to 2.1.0, rolled back to version `fafecc9c-7326-4658-93ec-ba41043b484c`, and reactivated the same 2.1.0 version. Both experiences and D1 health passed at each switch. A Worker rollback preserves D1. Use a D1 restore only when needed after assessing intervening writes. The private production backup, immediate pre-migration bookmark and evidence are retained under `build/production-rollout-2.1.0`. [Cloudflare Worker rollback](https://developers.cloudflare.com/workers/versions-and-deployments/rollbacks/) · [D1 Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/)

Production smoke checks passed password onboarding, browser sign-in, Windows bearer sign-in, account administration and session revocation. A customer reservation appeared in the staff register and passed check-out, return and contract-value reporting. Public writes and out-of-role access were refused. After cleanup, the account, fleet and booking values matched the pre-smoke export exactly.

The existing owner administrator provisioned a password through the private one-time setup flow. The owner previously signed in through Windows and web. The 2.1.1 closeout confirmed that the same hosted administrator remains enabled with a password configured and that the isolated sync test left zero accounts, sessions or bookings. The previous 2.1.0 rollback version retains password support and uses the same D1 data. [Account recovery](ACCOUNT_MANAGEMENT.md#administrator-lockout-and-recovery-for-210)

## Active Windows release

GitHub Releases distributes **RENTinMOTION 2.1.1** for Windows 11 x64 from checkpoint `49f28f2`. The public download was fetched without authentication and matched the published SHA-256 `cf92a72a18374665ef40cd02ee2163985eca7f06dd55c7669a6639532b89cda2`. The installer is unsigned. It includes distribution notices and links to the corresponding source for the unchanged Qt and MinGW runtime.

[Windows x64 installer](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/RENTinMOTION-2.1.1-Windows-x64.msi) · [Checksums](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/download/v2.1.1/SHA256SUMS.txt) · [Release notes](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.1.1) · [Windows setup](WINDOWS.md)

The same MSI upgraded the owner PC from 2.1.0 to 2.1.1. Verification confirmed the installed binary, both Start shortcuts, the desktop shortcut preference and all 594 files in the Local Workspace backup. Web and native CI passed for the sync checkpoint as integrated into `main`. [Web CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52494573080) · [Native CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52494572912)

### Previous Windows 2.1.0 release

The owner authorised Windows MSI redistribution after post-deployment verification. GitHub Releases published **RENTinMOTION 2.1.0** on 2026-12-29 from checkpoint `2b0ac2b`. The unsigned installer provided the **RENTinMOTION** and **RENTinMOTION - Local Workspace** Start shortcuts. [2.1.0 release notes and downloads](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.1.0)

The unauthenticated public download matched the published SHA-256 `56363ce514805f49b5dc420215ab935bef65baad4175e31caaaca07917f920b1`. The executable matches the accepted `6df1a9b` payload. The exact installer-source checkpoint passed isolated Windows install, update, repair and uninstall, shortcut verification and profile preservation. The corresponding native CI passed on Windows and Linux. The MSI retains applicable licences and notices and links to the corresponding source for its unchanged Qt and MinGW runtime. [Windows MSI CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52485276322) · [Native CI](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/52485276379) · [Windows setup](WINDOWS.md)

The owner PC replaced the earlier private 2.1.0 MSI with the published build. Verification confirmed machine-wide registration, the executable in Program Files, both renamed Start shortcuts, preservation of the desktop shortcut choice and unchanged SHA-256 for all 594 backed-up Local Workspace profile files.

## Historical 2.0 web release

Released on 2026-12-21 under [DEC-057](../engineering/DECISION_REGISTER.md#dec-057--connected-platform-promotion-and-web-release-checkpoint-248). The owner-approved [promotion checkpoint `dce45e0`](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/dce45e024c799ba241f1cfe4613a37ce594c5904) was fast-forwarded to `main` and supplied the deployed web source. The [desktop baseline](https://github.com/Sonkhe-Shongwe/RENTinMOTION/tree/814953020ca3dec095f0477c852eb50ad9377a43) remains in Git history with its original acceptance evidence. The [connected platform register](STATE.json) retains 100/100 accepted points, including 5/5 for P7. This release adds 0 points.

### Deployment

| Item | Verified value |
| --- | --- |
| Customer portal | [Public customer portal](https://rentinmotion-connected.sonkheshongwe.workers.dev/) |
| Administrator experience | [Public rental desk](https://rentinmotion-connected.sonkheshongwe.workers.dev/desk) |
| Worker | `rentinmotion-connected` |
| Active Worker version | `02c1764c-9964-4579-a517-20da2c51a310` at 100% of traffic |
| Deployment time | 2026-12-21 13:16:22 UTC |
| Previous Worker version | `5b9d1c29-3494-4cac-b950-aac92cf93000`, the [initial P7 release](MACRO_4.md#public-release-and-p7-acceptance) |
| Routing | Production workers.dev URL enabled, preview URLs disabled, no custom domains or additional routes |
| Hosting cost | Workers Free confirmed as the active $0 account plan in Cloudflare. Existing Worker and D1 only. R0 additional expenditure. [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/) · [D1 pricing](https://developers.cloudflare.com/d1/platform/pricing/) |

The release reused the approved production configuration and Wrangler 4.174.0. `npm run build` and `wrangler deploy --dry-run` built the promoted web source and resolved the 23 assets, existing synthetic D1 binding and existing rate limits. `wrangler d1 migrations apply DB --remote` applied only `0006_sample_account_names.sql` to update five fictional display names. The seven accounts and booking counts of 19 public records and three review records were preserved. No D1 migrations remained pending. `wrangler deploy` published the Worker and `wrangler deployments status` confirmed its active version.

### Verification

- Live HTML on both URLs, the entry JavaScript, stylesheet and rental desk bundle matched the promoted build byte for byte.
- In Chrome, the customer portal identified the fictional fleet at the quote form and displayed the read-only disclosure at sign-in. The public account opened as Ari Mokoena with booking `D-1001`. A two-day Kia Picanto quote came to R 620.00.
- In Chrome, staff sign-in disclosed the same public access boundary. The Royal Graphite desk opened as fictional rental agent Naledi Dlamini, showed 23.9% recorded utilisation over 43 vehicle-days, and opened overdue Suzuki Swift booking `D-A011` for Leo Maseko. Both browser sessions signed out.
- The existing HTTPS verification harness matched all 35 responses. It verified anonymous access restrictions, read-only enforcement on customer reservations and staff returns, scoped booking visibility, secure cookies, bearer authentication, staff role separation and server-side session revocation. All five harness sessions were revoked, and D1 returned zero sessions after the browser checks. The local verification log SHA-256 is `1634094ed0c16b9a92ae60fbf5571c2119c61e228708462fa271266e58632ecb`.
- The promoted checkpoint passed 155/155 native tests on Linux GCC and 155/155 on Windows MSVC with Qt 6.8.3. All eight relocated Windows application checks passed. The automatic web workflow on `main` passed type checking and all 11 tests using the promoted application source. [Promoted native workflow](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50808554505) · [Main web workflow](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50810010584) · [Feature-branch web workflow](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50763102049)
- The documentation validator passed and the GitHub `main` README matched the verified Git blob. The original desktop progress register, accepted seed files and native release evidence were preserved.

### Windows availability

The separately approved [Windows 2.0.4 installer release](WINDOWS_RELEASE_2_0_4.md) records download, licensing and package integrity evidence. The [product presentation checkpoint](PRODUCT_PRESENTATION.md) preserves the original local installation, update and rollback evidence.
