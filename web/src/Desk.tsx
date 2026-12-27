import { useEffect, useRef, useState } from "react";
import type { FleetVehicle, InsightPeriod, Session, StaffInsights } from "../shared/api";
import { canReadInsights } from "../shared/api";
import { api, dateLabel, errorText, today } from "./client";
import { BrandSignature, Icon, PageHeading, ProfileAvatar } from "./Design";
import { WorkspaceClock } from "./WorkspaceClock";
import { BookingRegister } from "./BookingRegister";
import { FleetRegister } from "./FleetRegister";
import { DeskInsights, InsightPeriodSelect } from "./DeskInsights";
import type { TrendMeasure } from "./DeskInsights";
import type { BookingView, DeskSection, FleetView } from "./desk-model";
import { vehicleName } from "./desk-model";
import { Accounts } from "./Accounts";
import type { IssuedCredential } from "./Accounts";
import { AccountSessions } from "./AccountSessions";
import { AccountPanel, roleNames } from "./AccountPanel";

const sections = {
  overview: { label: "Overview", icon: "grid", title: "Fleet overview", description: "Manage availability, handovers and rentals that need attention." },
  analytics: { label: "Analytics", icon: "analytics", title: "Rental analytics", description: "Compare performance across periods and see which vehicles drove it." },
  bookings: { label: "Bookings", icon: "clipboard", title: "Bookings", description: "Manage reservations, check-outs and returns." },
  fleet: { label: "Fleet", icon: "car", title: "Fleet", description: "Review availability and manage listing and daily rates." },
  accounts: { label: "Accounts", icon: "accounts", title: "Accounts", description: "Manage account access, roles and active sessions." },
  sessions: { label: "Sessions", icon: "sessions", title: "Sessions", description: "Review where your account is signed in." },
  settings: { label: "My account", icon: "profile", title: "My account", description: "Manage your display name, email and password." },
} as const;

export function Desk({ session, busy, onIssued, onSignOut, passwords, onNameSaved, onCredentialsSaved }: {
  session: Session; busy: boolean; onIssued: (value: IssuedCredential) => void; onSignOut: () => void; passwords: boolean;
  onNameSaved: (name: string) => void; onCredentialsSaved: () => void;
}) {
  const canReport = canReadInsights(session.role, session.demo);
  const [section, setSection] = useState<DeskSection>(canReport ? "overview" : "bookings");
  const [period, setPeriod] = useState<InsightPeriod>(30);
  const [reportVehicle, setReportVehicle] = useState("");
  const [measure, setMeasure] = useState<TrendMeasure>("booked");
  const [revision, setRevision] = useState(0);
  const [fleet, setFleet] = useState<FleetVehicle[] | null>(null);
  const [fleetError, setFleetError] = useState("");
  const [report, setReport] = useState<{ key: string; data: StaffInsights } | null>(null);
  const [reportError, setReportError] = useState<{ key: string; message: string } | null>(null);
  const [bookingView, setBookingView] = useState<{ key: number; preset: BookingView }>({ key: 0, preset: {} });
  const [fleetView, setFleetView] = useState<{ key: number; preset: FleetView }>({ key: 0, preset: {} });
  const title = useRef<HTMLHeadingElement>(null);
  const scopedVehicle = section === "analytics" ? reportVehicle : "";
  const requestKey = `${period}:${scopedVehicle}:${revision}`;
  const data = report?.key === requestKey ? report.data : null;
  const insightFailure = reportError?.key === requestKey ? reportError.message : "";
  const reportSection = section === "overview" || section === "analytics";
  const reportLoading = canReport && !data && !insightFailure;
  const header = sections[section];
  const operations: DeskSection[] = canReport ? ["overview", "analytics", "fleet", "bookings"] : ["fleet", "bookings"];
  const access: DeskSection[] = session.demo ? [] : [session.role === "administrator" ? "accounts" : "sessions"];
  if (!session.demo && passwords) access.push("settings");
  const accessSection = section === "accounts" || section === "sessions" || section === "settings";

  useEffect(() => {
    const controller = new AbortController();
    void api<{ vehicles: FleetVehicle[] }>("/staff/fleet", { signal: controller.signal })
      .then(result => {
        if (!controller.signal.aborted) { setFleet(result.vehicles); setFleetError(""); }
      })
      .catch(failure => { if (!controller.signal.aborted) setFleetError(errorText(failure)); });
    return () => controller.abort();
  }, [revision]);

  useEffect(() => {
    if (!canReport) return;
    const controller = new AbortController();
    const parameters = new URLSearchParams({ days: String(period) });
    if (scopedVehicle) parameters.set("vehicle", scopedVehicle);
    void api<StaffInsights>(`/staff/insights?${parameters}`, { signal: controller.signal })
      .then(result => { if (!controller.signal.aborted) setReport({ key: requestKey, data: result }); })
      .catch(failure => { if (!controller.signal.aborted) setReportError({ key: requestKey, message: errorText(failure) }); });
    return () => controller.abort();
  }, [canReport, period, scopedVehicle, requestKey]);

  function invalidate() {
    setFleetError("");
    setRevision(value => value + 1);
  }

  function navigate(next: DeskSection) {
    setSection(next);
    requestAnimationFrame(() => title.current?.focus({ preventScroll: false }));
  }

  function openBookings(preset: BookingView) {
    setBookingView(current => ({ key: current.key + 1, preset }));
    navigate("bookings");
  }

  function openFleet(preset: FleetView) {
    setFleetView(current => ({ key: current.key + 1, preset }));
    navigate("fleet");
  }

  return <main id="main" className="desk-shell" tabIndex={-1}>
    <aside className="desk-rail">
      <div className="desk-rail-content">
      <nav className="desk-nav" aria-label="Rental desk sections">
        {[{ label: "Operations", items: operations }, { label: "Account & access", items: access }].filter(group => group.items.length).map(group =>
          <div className="desk-nav-group" role="group" aria-label={group.label} key={group.label}>
            <div className="rail-title" aria-hidden="true">{group.label}</div>
            {group.items.map(key => <button key={key} aria-pressed={section === key} onClick={() => navigate(key)}>
              <Icon name={sections[key].icon} /> {sections[key].label}
            </button>)}
          </div>)}
      </nav>
      <div className="desk-rail-signature"><BrandSignature sidebar /></div>
      <div className="desk-rail-utility">
        <WorkspaceClock />
        <div className="rail-profile"><ProfileAvatar name={session.displayName} />
          <div><strong>{session.displayName}</strong><p>{roleNames[session.role]}</p></div></div>
      </div>
      </div>
    </aside>

    <div className="desk-workspace">
      <PageHeading className="desk-heading" actions={
        <div className="desk-heading-actions">
          {reportSection && data && <p className="report-asof">As of {dateLabel(data.today)} · SAST</p>}
          {session.demo && <span className="mode-label">Read-only access</span>}
          {!accessSection && <button disabled={reportSection && reportLoading} onClick={invalidate}>
            {reportSection && reportLoading ? "Refreshing…" : "Refresh data"}
          </button>}
        </div>
      }>
        <div><h1 id="desk-title" tabIndex={-1} ref={title}>{header.title}</h1><p>{header.description}</p></div>
      </PageHeading>
      {fleetError && <p className="feedback error" role="alert">{fleetError}</p>}
      {reportSection && <>
        {section === "analytics" && <div className="report-toolbar">
          <label className="report-period"><span>Vehicle</span><select value={reportVehicle} onChange={event => setReportVehicle(event.target.value)}>
            <option value="">All vehicles</option>{fleet?.map(vehicle => <option value={vehicle.id} key={vehicle.id}>{vehicleName(vehicle)}</option>)}
          </select></label>
          <InsightPeriodSelect period={period} setPeriod={setPeriod} />
        </div>}
        {insightFailure && <div className="report-state panel"><p className="feedback error" role="alert">{insightFailure}</p><button onClick={invalidate}>Retry report</button></div>}
        {reportLoading && <p className="report-state panel" role="status">Loading fleet reports…</p>}
        {data && <DeskInsights data={data} full={section === "analytics"} measure={measure} setMeasure={setMeasure}
          openBookings={openBookings} openFleet={openFleet} />}
      </>}
      {section === "bookings" && <BookingRegister key={bookingView.key} session={session} vehicles={fleet ?? []} preset={bookingView.preset}
        revision={revision} invalidate={invalidate} currentDay={data?.today ?? today()} />}
      {section === "fleet" && <>
        {canReport && <div className="report-toolbar"><InsightPeriodSelect period={period} setPeriod={setPeriod} /></div>}
        {insightFailure && <p className="feedback error" role="alert">{insightFailure}</p>}
        {reportLoading && <p className="report-state panel" role="status">Updating fleet availability…</p>}
        {fleet ? <FleetRegister key={fleetView.key} session={session} vehicles={fleet} insights={data ?? (report?.data.vehicle ? null : report?.data ?? null)}
          preset={fleetView.preset} openBookings={openBookings} onSaved={saved => {
            setFleet(current => current?.map(item => item.id === saved.id ? saved : item) ?? [saved]);
            invalidate();
          }} /> : !fleetError && <p className="report-state panel" role="status">Loading fleet records…</p>}
      </>}
      {section === "accounts" && session.role === "administrator" && !session.demo && <Accounts onIssued={onIssued} passwords={passwords} />}
      {section === "sessions" && !session.demo && <div className="panel account-fields"><AccountSessions path="/auth/sessions" /></div>}
      {section === "settings" && !session.demo && passwords && <AccountPanel session={session} passwords={passwords}
        busy={busy} onSignOut={onSignOut} onNameSaved={onNameSaved} onCredentialsSaved={onCredentialsSaved} />}
    </div>
  </main>;
}
