# RENTinMOTION 2.0 | Production release

Released on 2026-12-21 under [DEC-057](../engineering/DECISION_REGISTER.md#dec-057--connected-platform-promotion-and-web-release-checkpoint-248). The owner-approved [promotion checkpoint `dce45e0`](https://github.com/Sonkhe-Shongwe/RENTinMOTION/commit/dce45e024c799ba241f1cfe4613a37ce594c5904) was fast-forwarded to `main` and supplied the deployed web source. The [desktop baseline](https://github.com/Sonkhe-Shongwe/RENTinMOTION/tree/814953020ca3dec095f0477c852eb50ad9377a43) remains in Git history with its original acceptance evidence. The [connected platform register](STATE.json) retains 100/100 accepted points, including 5/5 for P7. This release adds 0 points.

## Active deployment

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

## Verification

- Live HTML on both URLs, the entry JavaScript, stylesheet and rental desk bundle matched the promoted build byte for byte.
- In Chrome, the customer portal identified the fictional fleet at the quote form and displayed the read-only disclosure at sign-in. The public account opened as Ari Mokoena with booking `D-1001`. A two-day Kia Picanto quote came to R 620.00.
- In Chrome, staff sign-in disclosed the same public access boundary. The Royal Graphite desk opened as fictional rental agent Naledi Dlamini, showed 23.9% recorded utilisation over 43 vehicle-days, and opened overdue Suzuki Swift booking `D-A011` for Leo Maseko. Both browser sessions signed out.
- The existing HTTPS verification harness matched all 35 responses. It verified anonymous access restrictions, read-only enforcement on customer reservations and staff returns, scoped booking visibility, secure cookies, bearer authentication, staff role separation and server-side session revocation. All five harness sessions were revoked, and D1 returned zero sessions after the browser checks. The local verification log SHA-256 is `1634094ed0c16b9a92ae60fbf5571c2119c61e228708462fa271266e58632ecb`.
- GitHub Actions ran the native matrix for the promoted checkpoint. The same web tree passed the 11 web checks on the feature branch. [Promoted native workflow](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50808554505) · [Identical web tree verification](https://github.com/Sonkhe-Shongwe/RENTinMOTION/actions/runs/50763102049)

## Windows availability

Windows 2.0.4 installation, update and rollback evidence is preserved in the [product presentation checkpoint](PRODUCT_PRESENTATION.md). Windows binaries are retained locally. Public installer redistribution requires separate owner approval.
