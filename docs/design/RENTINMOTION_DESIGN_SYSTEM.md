# RENTinMOTION design system

Royal Graphite is the mandatory visual system for RENTinMOTION. It applies to the native desktop, connected desktop, customer portal, rental desk and administration, and all authentication views. The owner affirmed this direction on 2026-12-16. The accepted desktop expresses the design through compact layouts, restrained colour, precise alignment and model-matched photography.

## Design authority

The accepted desktop source is pinned at `35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df`. Use its [design tokens](../../spikes/qtquick_p2/DesignTokens.qml), [workspace sidebar](../../spikes/qtquick_p2/WorkspaceSidebar.qml), [buttons](../../spikes/qtquick_p2/StudioButton.qml) and [status pills](../../spikes/qtquick_p2/FleetStatusPill.qml) for implementation details. The accepted [overview](../showcase/media/overview.png), [vehicle catalogue](../showcase/media/vehicles.png) and [rental register](../showcase/media/rentals.png) show these decisions in context. The [native verification record](../engineering/ROYAL_GRAPHITE_POLISH_VERIFICATION_230.json) records the validated source and checks.

| Element | Required treatment |
| --- | --- |
| Colour | Graphite navigation and inspector headings, `#F5F5F6` paper, white work surfaces, `#18181B` primary ink, `#5C5D65` secondary ink and `#DCDCE1` rules. Use colour for meaningful status and feedback. Pair each coloured status with a text label. |
| Type | Segoe UI on Windows, system sans-serif fallback. Use a compact hierarchy, semibold headings and controls, and tabular numeric alignment for rates and metrics. Format ZAR amounts as in the desktop. |
| Brand and icons | Use the approved [wordmark lockup](../../spikes/qtquick_p2/assets/brand/lockup-sidebar.svg) and [app icon](../../spikes/qtquick_p2/assets/brand/app-icon-dark.svg), plus the existing [outlined icon set](../../spikes/qtquick_p2/assets/r2_icons/inverse/). Keep icon-and-label navigation and preserve accessible names on icon controls. |
| Flowing-line signatures | Use the shared [silver header](../../spikes/qtquick_p2/assets/brand/header-signature.svg) between the page title and its actions, and the [dark sidebar](../../spikes/qtquick_p2/assets/brand/sidebar-signature.svg) in the free space above the workspace clock. Both SVGs preserve the accepted Local Workspace paths and gradients. Keep their proportions and shrink or omit decorative artwork where space is limited. |
| Spacing and controls | Use 4, 8, 12, 16, 24 and 32 px for web layout spacing. Reuse the native 44 px control target, 7 px control radius, 5 px image radius, 12 px panel radius, and 3 px focus outline. Use thin rules, quiet hover and selection feedback, and reduced-motion support. |
| Vehicle imagery | Use the accepted model photograph for each vehicle. Place image disclosures, source and attribution in vehicle information or credits. Keep labels off photographs. Check the [model mapping](VEHICLE_IMAGE_COVERAGE.tsv) and [attribution record](../engineering/ROYAL_GRAPHITE_REFERENCE_ATTRIBUTIONS_236.md) when adding or replacing a photo. |

The web uses [shared token aliases](../../web/src/design-system.css) and [shared components](../../web/src/Design.tsx), which import the desktop artwork directly. Use these entry points when extending the web UI. Update the shared treatment and its parity test when an approved baseline decision changes.

## Role and platform layouts

- The customer portal puts vehicle photos, date selection, quotes and bookings first. Fleet cards use the native photo and price treatments. A vehicle selection takes the customer to the quote form and focuses the pickup date. Show the selected vehicle, rental dates, daily rate and total together. Changes to quote inputs clear the previous total.
- The rental desk prioritizes a compact register, meaningful counts, filters and a selected-record inspector. Wide layouts keep the register and details adjacent. Compact layouts stack them and move focus to the selected record when opened. Keep any table scrolling inside its own region. Charts use the same records as the register and pair status colours with labels and counts.
- Administrator navigation separates overview, analytics, fleet and bookings while keeping drill-down paths between them. Give each operational or financial metric a readable label, time window and definition. Provide a keyboard-selectable chart interval and a record-level action. Labels, symbols and visible selection must preserve meaning when colour is unavailable.
- Fleet Overview prioritises current availability, active rentals and handovers that need attention. Analytics shows time comparisons and source-record drill-downs. Pair shorter chart intervals with prior intervals of equal length, identify today as in progress, and distinguish contract value from payments. Use the same filter, unit and measure definition in both connected clients.
- Use distinct outlined icons for operational navigation, account administration, personal settings and sessions. Group account controls apart from operational navigation and preserve keyboard traversal across the groups. Use red for overdue actions, amber for missed pickups and cancellation increases, and neutral styling for empty queues. Show an up or down indicator only when the current and previous measures support a valid signed comparison. Accompany the indicator with a value and an accessible direction label.
- Authentication uses the same wordmark, graphite shell, buttons, input styles and feedback on both routes. Keep role context, form labels, sign-in and public read-only access visible.
- Signed-in personal account panels pair an initials avatar, display name and assigned role with a graphite identity area and a silver signature. Use aligned, full-width rows with distinct icons for settings and sessions. Separate sign-out as the final row. Show paths into staff tools only to staff and retain each surface's access restrictions.
- Windows uses the [accepted web administrator workspace](../connected-platform/MACRO_2.md#p3-rental-desk) as the reference for its graphite navigation, information density, analytics, queues and drill-downs. The Connected Workspace rail becomes an icon rail at compact widths. Local Workspace retains responsive native navigation and reuses the analytical components with a separate local data source. Use native keyboard focus, controls and confirmation patterns in both modes.
- Display the live 24-hour clock and current date in South African time (SAST) in both Windows workspaces and the web Rental Desk. Keep it near the workspace status or signed-in identity. Customer layouts use the header signature without a staff sidebar or clock. Keep the display clock independent of business dates and reporting calculations.
- Each role may use layout and component arrangements suited to its tasks. Keep the shared identity and accessibility requirements when adopting a dependency. The web uses MIT-licensed [Radix Alert Dialog](https://www.radix-ui.com/primitives/docs/components/alert-dialog) for confirmation, [Recharts](https://recharts.github.io/en-US/guide/) for staff trends, and local CSS feedback. The reporting chart loads separately from the customer and sign-in bundle. Dependencies must preserve the R0 and Cloudflare-only architecture.

## Product language

Use operational language in navigation, forms, records, notifications and Windows setup. Keep engineering fixture and test terminology in engineering records. At public entry points, state that access is read-only and that records are provided for illustration. Keep privacy instructions next to the relevant form.

## Cards and registers

Use a consistent catalogue image frame, title area, rate line and status badge location within each viewport. Keep the same card dimensions when a filter leaves one result. Put photographic disclosures in catalogue information or vehicle details.

Keep status and amount columns stable across records, align indicator dots at the leading edge, and use right-aligned amounts and tabular numerals where supported. Keep register headers aligned with the corresponding values. Use an internal scroll region on compact widths if the complete register needs more horizontal space.

## Visual acceptance

For every UI change, record the application revision, affected surfaces, rendered evidence and limitations in the current QA or workstream record.

1. Compare affected views with the accepted desktop references for palette, type, brand, icons, imagery, spacing and component states. Verify shared token and asset use.
2. Exercise the changed workflows in representative wide and compact layouts. Check keyboard order and visible focus, readable contrast, target sizes, focus return from dialogs, and state labels. Review loading, empty, error, disabled and selected states wherever the change affects them. Verify that reduced-motion preferences are respected.
3. Run focused functional regressions as well as the visual review. Record any owner-approved change to the visual direction with traceable evidence. Obtain owner visual sign-off where the applicable acceptance gate calls for it.
4. For an administrator change on either platform, review the equivalent flow on web and connected Windows. Check discoverability, data definitions and period, access permissions, filter preservation, completion or feedback, and visual consistency in both rendered interfaces. Use the Worker for shared calculations and keep platform-specific presentation native to its interface. Record any role, data or platform constraint and seek owner approval before intentionally deferring parity.
5. Read affected interface copy, accessible names, record labels, feedback and setup text for engineering jargon. Check that public access, illustrative records and image disclosures remain clear at the relevant entry points.
6. Verify card geometry, register alignment, and access to data and actions at standard, maximised and compact sizes. Include a filtered single result and rows with differently sized values.
