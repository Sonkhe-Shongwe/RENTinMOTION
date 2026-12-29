# Product roadmap

RENTinMOTION 2.1.1 is the completed release baseline. The following proposals describe possible extensions to the product, not features included in the current release or commitments to delivery dates. Development remains closed until a new scope is approved.

See the [release record](../connected-platform/RELEASE.md) for the published product and the [architecture guide](../ARCHITECTURE.md) for its current data boundaries.

## Proposed 2.2: Operations and reporting

The preferred next increment is a focused extension of the existing platform rather than a new architecture.

| Area | Proposed enhancements | Relative effort |
| --- | --- | --- |
| Decision support | Revenue and cost reporting where transaction data exists; vehicle-level profitability, seasonal demand, idle fleet analysis, rental duration and repeat-customer analysis; comparable reporting periods and record-level drill-downs. | Medium-high |
| Fleet maintenance | Extend the existing Local Workspace maintenance capabilities into connected fleet operations. Add service history, odometer-based and date-based scheduling, inspection and damage records, operating costs and availability safeguards. | Medium |
| Financial reporting | Record invoices, deposits, payments, refunds, outstanding balances and late-return charges; reconcile recorded receipts separately from booked contract value. | Medium-high |
| Reporting exports | Extend existing local CSV exports to relevant connected reports. Provide consistent filters, clear field definitions, date ranges, currency and role-appropriate Excel/CSV output. | Low-medium |
| Desktop and web parity | Bring the same applicable operational workflows, reporting semantics and Royal Graphite presentation to connected Windows and web clients. | Medium-high |

Financial measures must distinguish bookings, invoices, cash receipts, refunds and costs. No revenue or profitability metric should be presented without the data needed to calculate it. Forecasting should be considered only when adequate historical data exists and its performance can be evaluated.

## Longer-term opportunities

| Area | Potential scope | Relative effort |
| --- | --- | --- |
| Multi-branch operations (potential 3.0) | Branch-specific inventory and permissions, pickup/return locations, fleet transfers, availability and consolidated management reporting. | Very high |
| Financial operations | Payment provider integration, transaction reconciliation, invoice and agreement downloads, and more complete expense tracking. | Very high |
| Customer self-service | Extend existing account and booking workflows with registration where appropriate, verified account recovery, reservation extensions, booking history, vehicle comparison and transparent quotations. | Medium |
| Notifications | Booking confirmations, pickup/return reminders and service reminders, with delivery preferences and measurable reliability. | Medium |
| Business continuity | Evaluate a deliberate offline workflow for connectivity failures. Any synchronisation proposal must account for conflicting reservations, stale availability, retries and recovery; the current independent Local Workspace must not be treated as a synchronised copy. | Very high |
| Account and distribution improvements | Evaluate self-service recovery, administrator lockout procedures, and a trusted installer signing option without weakening present access controls. | Medium |
| Mobile application | Consider a dedicated client only when the responsive portal cannot satisfy a demonstrated user requirement. | High |

## Implementation approach

- Reuse the existing C++/Qt, React, Worker and database infrastructure; keep shared connected business rules on the server.
- Extend the current schema incrementally with tested migrations, backups and rollback procedures. Preserve existing records, account identities and booking safeguards.
- Use the established design system, consistent terminology, accessible interactions and responsive layouts across applicable clients.
- Keep public review access isolated from operational changes and retain fictional records for public evaluation.
- Reuse automated acceptance and regression coverage; add tests for each new business rule, database migration, reporting calculation and end-to-end workflow.
- Maintain R0 additional expenditure as the default. Verify service quotas and resource needs before approving any external integration or larger workload; payment services, notification delivery and signing may require separate approval and a budget.
- Treat effort estimates as qualitative planning guidance, not measured compute usage, delivery estimates or current implementation status.

The recommended order is to validate the reporting data model, implement a bounded operations and reporting increment, and only then assess whether multi-branch or advanced financial functionality is justified. Each increment requires an explicit scope decision and acceptance criteria. The existing release, acceptance baseline and public deployment remain unchanged until a future release is separately approved.
