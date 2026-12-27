import { lazy, Suspense, useEffect, useRef, useState } from "react";
import type { FormEvent } from "react";
import type { Session } from "../shared/api";
import { api, ApiError, errorText, write } from "./client";
import { Customer } from "./Customer";
import { Brand, Icon, PageHeading } from "./Design";
import { IssuedKey } from "./Accounts";
import type { IssuedCredential } from "./Accounts";
import { AccountSessions } from "./AccountSessions";
import { AccountSettings, PasswordRecovery, SecretField } from "./PasswordSettings";

const onDesk = window.location.pathname === "/desk" || window.location.pathname === "/desk/";
const onRecovery = window.location.pathname.replace(/\/$/, "") === "/password";
const deskModule = onDesk ? import("./Desk") : null;
const Desk = lazy(() => (deskModule ?? import("./Desk")).then(module => ({ default: module.Desk })));

export function App() {
  const [session, setSession] = useState<Session | null>(null);
  const [busy, setBusy] = useState(true);
  const [notice, setNotice] = useState("");
  const [error, setError] = useState("");
  const [issued, setIssued] = useState<IssuedCredential | null>(null);
  const [showSessions, setShowSessions] = useState(false);
  const [showSettings, setShowSettings] = useState(false);
  const [passwords, setPasswords] = useState(false);
  const [legacy, setLegacy] = useState(false);
  const heading = useRef<HTMLHeadingElement>(null);
  const authVersion = useRef(0);

  useEffect(() => {
    const controller = new AbortController();
    const refreshSession = async () => {
      const version = authVersion.current;
      try {
        const data = await api<{ session: Session }>("/auth/session", { signal: controller.signal });
        if (!controller.signal.aborted && authVersion.current === version) setSession(data.session);
      } catch (failure) {
        if (controller.signal.aborted || authVersion.current !== version) return;
        if (failure instanceof ApiError && failure.status === 401) setSession(null);
        else setError(errorText(failure));
      } finally {
        if (!controller.signal.aborted && authVersion.current === version) setBusy(false);
      }
    };
    void refreshSession();
    void api<{ passwords: boolean }>("/auth/options", { signal: controller.signal })
      .then(data => { if (!controller.signal.aborted) setPasswords(data.passwords); }, () => undefined);
    window.addEventListener("focus", refreshSession);
    return () => {
      controller.abort();
      window.removeEventListener("focus", refreshSession);
    };
  }, []);

  useEffect(() => {
    if (!session) return;
    const timeout = window.setTimeout(() => {
      setSession(null);
      setNotice("Your session has expired. Sign in to continue.");
    }, Math.max(0, Date.parse(session.expiresAt) - Date.now()));
    return () => window.clearTimeout(timeout);
  }, [session]);

  async function authenticate(path: string, body: unknown) {
    authVersion.current += 1;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      const result = await write<{ session: Session | null }>(path, body);
      setSession(result.session);
      setNotice(result.session ? `Signed in as ${result.session.displayName}.` : "Signed out.");
      if (result.session && onDesk && result.session.role !== "customer") {
        requestAnimationFrame(() => document.getElementById("desk-title")?.focus());
      } else {
        requestAnimationFrame(() => heading.current?.focus());
      }
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      authVersion.current += 1;
      setBusy(false);
    }
  }

  function signIn(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const { email, secret } = Object.fromEntries(new FormData(event.currentTarget));
    void authenticate("/auth/login", passwords && !legacy ? { email, password: secret } : { email, accessKey: secret });
  }

  function credentialsSaved() {
    authVersion.current += 1;
    setSession(null);
    setShowSettings(false);
    setLegacy(false);
    setNotice("Sign in again with your updated details.");
  }

  function nameSaved(displayName: string) {
    authVersion.current += 1;
    setSession(current => current && { ...current, displayName });
    setNotice("");
  }

  function showKey(value: IssuedCredential) {
    setIssued(value);
    if (value.signInAgain) {
      authVersion.current += 1;
      setSession(null);
      setNotice("Your previous sessions have ended.");
    }
  }

  const access = <section id="access" className={`access panel ${session ? "access-signed-in" : ""}`} aria-labelledby="access-title" aria-busy={busy}>
    <div className="access-intro"><div className="access-symbol"><Icon name="key" /></div>
      <PageHeading><h2 id="access-title" ref={heading} tabIndex={-1}>{session ? session.displayName : (onDesk ? "Staff sign-in" : "My account")}</h2></PageHeading>
      {session ? <>
        <p>{session.role === "customer" ? "Customer" : (session.role === "administrator" ? "Administrator" : "Rental agent")}{session.demo && " · Read-only access"}</p>
        {onDesk && session.role === "customer" && <p><a href="/#bookings">Go to the customer site</a> or sign out to enter the rental desk.</p>}
        {!onDesk && session.role !== "customer" && <p><a href="/desk">Open the rental desk</a></p>}
      </> : <p>{onDesk ? "Access the booking register, fleet and rental workflows." : "Sign in to reserve a vehicle and manage your bookings."}</p>}
      {notice && <p className="feedback notice" role="status">{notice}</p>}
    </div>
    {session ? <div className="access-fields"><button disabled={busy} onClick={() => { setShowSessions(false); void authenticate("/auth/logout", {}); }}>Sign out</button>
      {!session.demo && <><button type="button" aria-expanded={showSessions} onClick={() => setShowSessions(!showSessions)}>Manage sessions</button>
        {showSessions && <AccountSessions path="/auth/sessions" key={session.expiresAt} />}</>}
      {!session.demo && passwords && <><button type="button" aria-expanded={showSettings}
        onClick={() => setShowSettings(!showSettings)}>Account settings</button>
        {showSettings && <AccountSettings displayName={session.displayName}
          onNameSaved={nameSaved} onCredentialsSaved={credentialsSaved} />}</>}
      {error && <p className="feedback error" role="alert">{error}</p>}</div> : <div className="access-fields">
      <form onSubmit={signIn}>
        <label>Email address<input name="email" type="email" autoComplete="username" maxLength={254} required disabled={busy} /></label>
        <SecretField key={legacy ? "legacy" : "default"} label={passwords && !legacy ? "Password" : "Access key"}
          name="secret" autocomplete="current-password" minimum={1} disabled={busy} />
        {error && <p className="feedback error" role="alert">{error}</p>}
        <button className="primary" disabled={busy}>{busy ? "Please wait…" : "Sign in"} <Icon name="chevron" /></button>
      </form>
      {passwords && <div className="demo-entry">
        <p className="form-hint">Need a password reset? Contact an administrator for a private reset link.</p>
        <button type="button" disabled={busy} onClick={() => setLegacy(!legacy)}>
          {legacy ? "Use password" : "Use existing access key"}
        </button>
      </div>}
      <div className="demo-entry"><p>Public access is read-only. Rental records shown here are for illustration.</p><button className="demo-button" disabled={busy} onClick={() => void authenticate("/auth/demo", { experience: onDesk ? "operations" : "customer" })}>
        {onDesk ? "Explore rental desk" : "Explore customer account"}
      </button></div>
    </div>}
  </section>;

  const viewingDesk = onDesk && !!session && session.role !== "customer";
  return <div className={onDesk ? "page desk-page" : "page customer-page"}>
    <a href="#main" className="skip">Skip to content</a>
    <header className="site-header"><div className="shell">
      <Brand href={onDesk ? "/desk" : "/"} />
      <nav aria-label="Main navigation">
        {onDesk ? <a href="/"><Icon name="home" /> Customer site</a> : <><a href="#fleet"><Icon name="car" /> Fleet</a><a href="#quote" className="header-quote"><Icon name="contract" /> Get a quote</a>
          {session?.role === "customer" && <a href="#bookings"><Icon name="clipboard" /> My bookings</a>}<a href="/desk"><Icon name="desk" /> Rental desk</a></>}
        {viewingDesk ? <button disabled={busy} onClick={() => void authenticate("/auth/logout", {})}>Sign out</button>
          : !onDesk && <a className="account-link" href="#access"><Icon name={session ? "profile" : "key"} /> {session ? "Account" : "Sign in"}</a>}
      </nav>
    </div></header>
    {onRecovery ? <PasswordRecovery /> : viewingDesk ? <>
      {error && <p className="shell feedback error" role="alert">{error}</p>}
      <Suspense fallback={<p className="shell report-state" role="status">Loading the rental desk…</p>}>
        <Desk key={`${session.role}-${session.expiresAt}`} session={session} onIssued={showKey}
          passwords={passwords} onNameSaved={nameSaved} onCredentialsSaved={credentialsSaved} />
      </Suspense>
    </>
      : onDesk ? <main id="main" className="shell desk-entry" tabIndex={-1}><PageHeading><h1>Rental desk</h1></PageHeading>{access}</main>
      : <Customer session={session} access={access} />}
    <footer className="shell site-footer"><p>Illustrative vehicle photography. Honda CB500F image by <a href="https://commons.wikimedia.org/wiki/File:2021_Honda_CB500F.jpg">Chanokchon</a>, resized and re-encoded under <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA 4.0</a>. <a href="/radix-ui-license.txt">Dialog licence</a> · <a href="/recharts-license.txt">Chart licence</a>.</p></footer>
    {issued && <IssuedKey credential={issued} close={() => setIssued(null)} />}
  </div>;
}
