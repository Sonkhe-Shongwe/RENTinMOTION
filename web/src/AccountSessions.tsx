import { useEffect, useRef, useState } from "react";
import type { AccountSession } from "../shared/api";
import { api, errorText, write } from "./client";
import { ConfirmCancellation } from "./Design";

const expiry = new Intl.DateTimeFormat("en-ZA", { dateStyle: "medium", timeStyle: "short" });

export function AccountSessions({ path, refresh = 0 }: { path: string; refresh?: number }) {
  const [sessions, setSessions] = useState<AccountSession[] | null>(null);
  const [failure, setFailure] = useState("");
  const [notice, setNotice] = useState("");
  const [revision, setRevision] = useState(0);
  const heading = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    const controller = new AbortController();
    void api<{ sessions: AccountSession[] }>(path, { signal: controller.signal }).then(data => {
      if (!controller.signal.aborted) { setSessions(data.sessions); setFailure(""); }
    }).catch(error => { if (!controller.signal.aborted) setFailure(errorText(error)); });
    return () => controller.abort();
  }, [path, revision, refresh]);

  async function revoke(sessionId?: string) {
    const result = await write<{ revoked: number }>(path, { sessionId });
    setNotice(result.revoked ? "Access ended for the selected sessions." : "Those sessions have already ended.");
    setRevision(value => value + 1);
  }

  const confirm = (label: string, id?: string) => <ConfirmCancellation label={label}
    title={id ? "End this session?" : "End all other sessions?"} description="Affected devices will need to sign in again."
    dismissLabel="Keep sessions" confirmLabel="End access" pendingLabel="Ending access…" disabled={!sessions}
    onConfirm={() => revoke(id)} focusAfter={() => heading.current?.focus()} />;

  return <section className="account-sessions">
    <h3 ref={heading} tabIndex={-1}>Active sessions</h3>
    {notice && <p className="feedback notice" role="status">{notice}</p>}
    {failure ? <><p className="feedback error" role="alert">{failure}</p>
      <button type="button" onClick={() => setRevision(value => value + 1)}>Retry</button></>
      : !sessions ? <p role="status">Loading sessions…</p>
        : sessions.length === 0 ? <p>No active sessions.</p> : <>
          <ul>{sessions.map(item => <li key={item.id}>
            <div><strong>{item.channel === "desktop" ? "Windows" : "Web browser"}</strong>
              {item.current && <span> · This session</span>}
              <small>Expires {expiry.format(new Date(item.expiresAt))}</small></div>
            {!item.current && confirm("End session", item.id)}
          </li>)}</ul>
          {sessions.some(item => !item.current) && confirm(sessions.some(item => item.current) ? "End other sessions" : "End all sessions")}
        </>}
  </section>;
}
