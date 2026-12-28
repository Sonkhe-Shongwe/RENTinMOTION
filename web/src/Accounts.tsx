import { useEffect, useRef, useState } from "react";
import type { FormEvent } from "react";
import { roleNames } from "../shared/api";
import type { ManagedAccount, Role } from "../shared/api";
import { api, errorText, write } from "./client";
import { AccountSessions } from "./AccountSessions";
import { ConfirmCancellation } from "./Design";

export interface IssuedCredential {
  email: string;
  accessKey?: string;
  recoveryCode?: string;
  signInAgain?: boolean;
}

export function IssuedKey({ credential, close }: { credential: IssuedCredential; close: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [copyMessage, setCopyMessage] = useState("");
  const recoveryLink = credential.recoveryCode ? `${location.origin}/password#code=${credential.recoveryCode}` : "";
  const value = recoveryLink || credential.accessKey || "";
  const label = recoveryLink ? "Password setup link" : "Access key";
  useEffect(() => { dialog.current?.showModal(); }, []);

  return <dialog ref={dialog} className="dialog-panel issued-key" aria-labelledby="issued-key-title" onClose={close}>
    <h2 id="issued-key-title">{label} for {credential.email}</h2>
    <p>{recoveryLink ? "Share this link privately with the account holder. It expires in 30 minutes and can be used once."
      : "Save this key in a password manager or share it securely with the account holder. It is shown once."}</p>
    {credential.signInAgain && <p>Use the new key the next time you sign in.</p>}
    <label>{label}<input readOnly value={value} onFocus={event => event.currentTarget.select()} /></label>
    {copyMessage && <p role="status">{copyMessage}</p>}
    <div className="dialog-actions">
      <button type="button" onClick={() => {
        void navigator.clipboard.writeText(value)
          .then(() => setCopyMessage("Copied."), () => setCopyMessage("Select the value and copy it manually."));
      }}>Copy {recoveryLink ? "link" : "access key"}</button>
      <button type="button" className="primary" onClick={() => dialog.current?.close()}>Done</button>
    </div>
  </dialog>;
}

const accountStatus = (account: ManagedAccount) => !account.enabled ? "Inactive" : account.provisioned ? "Active" : "Setup required";

function RoleSelect({ value, onChange, disabled }: { value: Role; onChange: (role: Role) => void; disabled: boolean }) {
  return <label>Role<select value={value} disabled={disabled} onChange={event => onChange(event.target.value as Role)}>
    {Object.entries(roleNames).map(([role, label]) => <option key={role} value={role}>{label}</option>)}
  </select></label>;
}

function AccountDetails({ account, onSaved, onIssued, onDeleted, passwords }: {
  account: ManagedAccount; onSaved: (account: ManagedAccount) => void; onIssued: (credential: IssuedCredential) => void;
  onDeleted: () => void; passwords: boolean;
}) {
  const [name, setName] = useState(account.displayName);
  const [role, setRole] = useState(account.role);
  const [enabled, setEnabled] = useState(account.enabled);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  const [failure, setFailure] = useState("");
  const [revision, setRevision] = useState(0);
  const heading = useRef<HTMLHeadingElement>(null);
  const path = `/admin/accounts/${account.id}`;
  const trimmedName = name.trim();

  async function save(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setFailure("");
    setMessage("");
    try {
      const result = await write<{ account: ManagedAccount }>(path, {
        displayName: trimmedName === account.displayName ? undefined : trimmedName,
        role: role === account.role ? undefined : role,
        enabled: enabled === account.enabled ? undefined : enabled,
      }, "PATCH");
      setName(result.account.displayName);
      onSaved(result.account);
      setMessage("Account updated.");
      setRevision(value => value + 1);
    } catch (error) { setFailure(errorText(error)); }
    finally { setBusy(false); }
  }

  return <section className="panel inspector account-editor" aria-labelledby="account-selection">
    <h2 className="inspector-title" id="account-selection" ref={heading} tabIndex={-1}>{account.displayName}</h2>
    <div className="account-fields">
      <p>{account.email}{account.currentAccount && " · Your account"}</p>
      <form onSubmit={save}>
        <label>Full name<input value={name} minLength={2} maxLength={100} required disabled={busy || account.currentAccount}
          onChange={event => setName(event.target.value)} /></label>
        <RoleSelect value={role} onChange={setRole} disabled={busy || account.currentAccount} />
        <label>Status<select value={enabled ? "active" : "inactive"} disabled={busy || account.currentAccount}
          onChange={event => setEnabled(event.target.value === "active")}><option value="active">Active</option>
          <option value="inactive">Inactive</option></select></label>
        <button type="submit" disabled={busy || account.currentAccount || trimmedName.length < 2
          || (trimmedName === account.displayName && role === account.role && enabled === account.enabled)}>Save account</button>
      </form>
      {message && <p className="feedback notice" role="status">{message}</p>}
      {failure && <p className="feedback error" role="alert">{failure}</p>}
      <ConfirmCancellation label={passwords ? (account.provisioned ? "Reset password" : "Issue setup link")
        : (account.provisioned ? "Reset access key" : "Issue access key")}
        title={passwords ? "Issue a password link?" : "Issue an access key?"}
        description={passwords ? "The link is valid for 30 minutes. Existing sessions end when the account holder saves the new password."
          : "The current key and active sessions will stop working immediately. A new key will be shown once."}
        dismissLabel="Cancel" confirmLabel={passwords ? "Issue link" : "Generate access key"}
        pendingLabel="Generating…" disabled={busy || (passwords && !account.enabled)}
        onConfirm={async () => {
          const result = await write<Omit<IssuedCredential, "email">>(`${path}/reset`, {});
          if (result.accessKey) onSaved({ ...account, provisioned: true });
          setRevision(value => value + 1);
          onIssued({ ...result, email: account.email });
        }} focusAfter={() => heading.current?.focus()} />
      <AccountSessions path={`${path}/sessions`} refresh={revision} />
      {!account.currentAccount && <div className="account-deletion">
        {account.hasBookings ? <p className="form-hint">This account has rental records. Set it to Inactive to remove access and keep its history.</p>
          : account.hasBookings === false && <ConfirmCancellation label="Delete account" title={`Delete ${account.displayName}?`}
              description="This permanently removes the account and ends its active sessions."
              dismissLabel="Keep account" confirmLabel="Delete account" pendingLabel="Deleting…" disabled={busy}
              onConfirm={async () => { await api(path, { method: "DELETE" }); onDeleted(); }} focusAfter={() => {}} />}
      </div>}
    </div>
  </section>;
}

type Register = { accounts: ManagedAccount[]; page: number; hasNext: boolean };

export function Accounts({ onIssued, passwords }: { onIssued: (credential: IssuedCredential) => void; passwords: boolean }) {
  const [data, setData] = useState<Register | null>(null);
  const [search, setSearch] = useState("");
  const [page, setPage] = useState(1);
  const [revision, setRevision] = useState(0);
  const [selection, setSelection] = useState("");
  const [creating, setCreating] = useState(false);
  const [role, setRole] = useState<Role>("customer");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [createError, setCreateError] = useState("");
  const [notice, setNotice] = useState("");
  const registerHeading = useRef<HTMLHeadingElement>(null);
  const selected = data?.accounts.find(account => account.id === selection) ?? data?.accounts[0];

  useEffect(() => {
    const controller = new AbortController();
    void api<Register>(`/admin/accounts?q=${encodeURIComponent(search)}&page=${page}`, { signal: controller.signal }).then(result => {
      if (!controller.signal.aborted) { setData(result); setError(""); }
    }).catch(failure => { if (!controller.signal.aborted) setError(errorText(failure)); });
    return () => controller.abort();
  }, [page, revision, search]);

  async function create(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const { email, displayName } = Object.fromEntries(new FormData(event.currentTarget));
    setBusy(true);
    setCreateError("");
    setNotice("");
    try {
      const result = await write<{ account: ManagedAccount; accessKey?: string; recoveryCode?: string }>("/admin/accounts", { email, displayName, role });
      setCreating(false);
      setSearch(result.account.email);
      setPage(1);
      setSelection(result.account.id);
      setRevision(value => value + 1);
      onIssued({ email: result.account.email, accessKey: result.accessKey, recoveryCode: result.recoveryCode });
    } catch (failure) { setCreateError(errorText(failure)); }
    finally { setBusy(false); }
  }

  return <div className="desk-grid account-register">
    <section className="panel" aria-labelledby="account-register-title">
      <div className="register-heading"><h2 id="account-register-title" ref={registerHeading} tabIndex={-1}>Account register</h2>
        <button type="button" className="primary" onClick={() => {
          setCreateError(""); setRole("customer"); setCreating(!creating);
        }} disabled={busy}>{creating ? "Return to account details" : "New account"}</button></div>
      <div className="account-search"><label>Search accounts<input type="search" maxLength={120} value={search}
        placeholder="Name or email" onChange={event => { setSearch(event.target.value); setPage(1); }} /></label></div>
      {notice && <div className="register-feedback"><p className="feedback notice" role="status">{notice}</p></div>}
      {error ? <div className="register-feedback"><p className="feedback error" role="alert">{error}</p>
        <button type="button" onClick={() => setRevision(value => value + 1)}>Retry</button></div>
        : !data ? <p className="empty-state" role="status">Loading accounts…</p>
          : data.accounts.length === 0 ? <p className="empty-state">No matching accounts.</p> :
            <div className="table-scroll" role="region" aria-labelledby="account-register-title" tabIndex={0}><table>
              <thead><tr><th scope="col">Account</th><th scope="col" className="status-column">Role</th><th scope="col" className="status-column">Status</th></tr></thead>
              <tbody>{data.accounts.map(account => <tr key={account.id} className={selected?.id === account.id && !creating ? "selected-row" : ""}>
                <th scope="row"><button type="button" className="row-button" aria-pressed={!creating && selected?.id === account.id}
                  onClick={() => { setSelection(account.id); setCreating(false); }}>{account.displayName}<small>{account.email}</small></button></th>
                <td>{roleNames[account.role]}</td><td><span className={`status ${account.enabled && account.provisioned ? "status-returned" : "status-reserved"}`}>{accountStatus(account)}</span></td>
              </tr>)}</tbody>
            </table></div>}
      {data && (data.page > 1 || data.hasNext) && <div className="register-pagination">
        <button type="button" disabled={data.page <= 1} onClick={() => setPage(data.page - 1)}>Previous</button>
        <span>Page {data.page}</span><button type="button" disabled={!data.hasNext} onClick={() => setPage(data.page + 1)}>Next</button>
      </div>}
    </section>
    {creating ? <section className="panel inspector account-editor" aria-labelledby="account-create-title">
      <h2 className="inspector-title" id="account-create-title">New account</h2>
      <div className="account-fields"><form onSubmit={create}>
        <label>Full name<input name="displayName" required minLength={2} maxLength={100} disabled={busy} /></label>
        <label>Email address<input name="email" type="email" required maxLength={254} disabled={busy} /></label>
        <RoleSelect value={role} onChange={setRole} disabled={busy} />
        {createError && <p className="feedback error" role="alert">{createError}</p>}
        <button type="submit" className="primary" disabled={busy}>Create account</button>
      </form></div>
    </section> : selected && <AccountDetails key={selected.id} account={selected} onIssued={onIssued} passwords={passwords}
      onSaved={saved => {
        setData(current => current && { ...current, accounts: current.accounts.map(row => row.id === saved.id ? saved : row) });
        if (saved.displayName !== selected.displayName) setRevision(value => value + 1);
      }} onDeleted={() => {
        setNotice(`${selected.displayName} was deleted.`);
        setData(current => current && { ...current, accounts: current.accounts.filter(row => row.id !== selected.id) });
        if (page > 1 && data?.accounts.length === 1) setPage(page - 1);
        setSelection("");
        setRevision(value => value + 1);
        requestAnimationFrame(() => registerHeading.current?.focus());
      }} />}
  </div>;
}
