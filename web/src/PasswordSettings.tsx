import { useEffect, useId, useState } from "react";
import type { FormEvent } from "react";
import { api, errorText, write } from "./client";
import { PageHeading } from "./Design";
import { maximumPasswordLength, minimumPasswordLength, passwordLength, passwordStrength } from "../shared/password-policy.mjs";

export function SecretField({ label, name, autocomplete, minimum, disabled, showStrength = false }: {
  label: string; name: string; autocomplete: "current-password" | "new-password";
  minimum?: number; disabled: boolean; showStrength?: boolean;
}) {
  const [revealed, setRevealed] = useState(false);
  const [strength, setStrength] = useState<ReturnType<typeof passwordStrength>>(0);
  const meter = useId();
  return <div className="secret-field">
    <label>{label}<input name={name} type={revealed ? "text" : "password"} autoComplete={autocomplete}
      aria-describedby={showStrength ? meter : undefined}
      onChange={showStrength ? event => setStrength(passwordStrength(event.currentTarget.value)) : undefined}
      minLength={minimum} maxLength={256} required={minimum !== undefined} disabled={disabled} /></label>
    <button type="button" aria-pressed={revealed} disabled={disabled} onClick={() => setRevealed(!revealed)}>
      {revealed ? "Hide" : "Show"}<span className="visually-hidden"> {label.toLowerCase()}</span>
    </button>
    {showStrength && <div className="password-strength" data-strength={strength}>
      <div className="password-strength-track" aria-hidden="true">{[1, 2, 3].map(level => <span key={level} data-filled={level <= strength} />)}</div>
      <p id={meter} role="status">{strength ? `Password strength: ${["", "Weak", "Medium", "Strong"][strength]}`
        : `Use at least ${minimumPasswordLength} characters.`}</p>
    </div>}
  </div>;
}

function confirmed(form: HTMLFormElement) {
  const values = Object.fromEntries(new FormData(form));
  if (values.newPassword !== values.confirmPassword) throw new Error("The two passwords must match.");
  if (typeof values.newPassword === "string" && values.newPassword) {
    const length = passwordLength(values.newPassword);
    if (length < minimumPasswordLength || length > maximumPasswordLength) {
      throw new Error(`Choose a password between ${minimumPasswordLength} and ${maximumPasswordLength} characters.`);
    }
  }
  return values;
}

export function AccountSettings({ displayName, onNameSaved, onCredentialsSaved }: {
  displayName: string; onNameSaved: (name: string) => void; onCredentialsSaved: () => void;
}) {
  const [saving, setSaving] = useState(false);
  const [draftName, setDraftName] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);
  const [failure, setFailure] = useState("");

  async function saveName(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const name = new FormData(event.currentTarget).get("displayName");
    setSaving(true);
    setSaved(false);
    setFailure("");
    try {
      const result = await write<{ displayName: string }>("/auth/settings", { displayName: name }, "PATCH");
      onNameSaved(result.displayName);
      setDraftName(null);
      setSaved(true);
    } catch (error) { setFailure(errorText(error)); }
    finally { setSaving(false); }
  }

  return <div className="account-settings">
    <section className="panel account-fields" aria-label="Profile">
      <h2>Profile</h2>
      <form onSubmit={saveName}>
        <label>Display name<input name="displayName" autoComplete="name" value={draftName ?? displayName}
          minLength={2} maxLength={100} disabled={saving} required onChange={event => {
            setDraftName(event.currentTarget.value === displayName ? null : event.currentTarget.value);
            setSaved(false);
            setFailure("");
          }} /></label>
        <button className="primary" disabled={saving}>Save display name</button>
        {saved && <p className="feedback notice" role="status">Display name saved.</p>}
        {failure && <p className="feedback error" role="alert">{failure}</p>}
      </form>
    </section>
    <PasswordSettings onSaved={onCredentialsSaved} />
  </div>;
}

function PasswordSettings({ onSaved }: { onSaved: () => void }) {
  const [profile, setProfile] = useState<{ email: string; hasPassword: boolean }>();
  const [feedback, setFeedback] = useState("");
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState("");
  useEffect(() => {
    const controller = new AbortController();
    void api<{ email: string; hasPassword: boolean }>("/auth/settings", { signal: controller.signal })
      .then(setProfile, error => { if (!controller.signal.aborted) setFailure(errorText(error)); });
    return () => controller.abort();
  }, []);

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setBusy(true);
    setFailure("");
    setFeedback("");
    try {
      const { email, currentCredential, newPassword } = confirmed(event.currentTarget);
      const result = await write<{ signInAgain: boolean }>("/auth/settings", { email, currentCredential, newPassword });
      if (result.signInAgain) onSaved();
      else setFeedback("Your sign-in details are already up to date.");
    } catch (error) { setFailure(error instanceof Error ? error.message : errorText(error)); }
    finally { setBusy(false); }
  }

  return <section className="panel account-fields" aria-label="Sign-in details">
    <h2>Sign-in details</h2>
    {failure && <p className="feedback error" role="alert">{failure}</p>}
    {feedback && <p className="feedback notice" role="status">{feedback}</p>}
    {profile && <form onSubmit={save}>
      <label>Email address<input name="email" type="email" autoComplete="username" maxLength={254}
        defaultValue={profile.email} disabled={busy} required /></label>
      <SecretField label={profile.hasPassword ? "Current password" : "Existing access key"} name="currentCredential"
        autocomplete="current-password" minimum={1} disabled={busy} />
      <SecretField label="New password" name="newPassword" autocomplete="new-password"
        minimum={profile.hasPassword ? undefined : minimumPasswordLength} disabled={busy} showStrength />
      <SecretField label="Confirm new password" name="confirmPassword" autocomplete="new-password"
        minimum={profile.hasPassword ? undefined : minimumPasswordLength} disabled={busy} />
      <p className="form-hint">{profile.hasPassword ? "Leave both new password fields blank to change only your email. " : ""}
        Saving a change ends your existing sessions.</p>
      <button className="primary" disabled={busy}>Save sign-in details</button>
    </form>}
  </section>;
}

export function PasswordRecovery() {
  const [code, setCode] = useState(() => new URLSearchParams(window.location.hash.slice(1)).get("code") ?? "");
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState("");
  useEffect(() => {
    if (window.location.hash) history.replaceState(null, "", window.location.pathname);
  }, []);

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setBusy(true);
    setFailure("");
    try {
      const { newPassword } = confirmed(event.currentTarget);
      await write("/auth/recover", { code, password: newPassword });
      setCode("");
      setSaved(true);
    } catch (error) { setFailure(error instanceof Error ? error.message : errorText(error)); }
    finally { setBusy(false); }
  }

  return <main id="main" className="shell desk-entry" tabIndex={-1}>
    <PageHeading><h1>{saved ? "Password saved" : "Set your password"}</h1></PageHeading>
    <section className="panel account-fields">
      {saved ? <><p>Use your email and new password to sign in.</p><a href="/desk">Rental desk</a>
        <a href="/#access">Customer sign-in</a></>
        : !code ? <p>Ask an administrator for a new password setup link.</p>
        : <form onSubmit={save}>
          <SecretField label="New password" name="newPassword" autocomplete="new-password" minimum={minimumPasswordLength} disabled={busy} showStrength />
          <SecretField label="Confirm password" name="confirmPassword" autocomplete="new-password" minimum={minimumPasswordLength} disabled={busy} />
          <p className="form-hint">This link can be used once.</p>
          {failure && <p className="feedback error" role="alert">{failure}</p>}
          <button className="primary" disabled={busy}>Save password</button>
        </form>}
    </section>
  </main>;
}
