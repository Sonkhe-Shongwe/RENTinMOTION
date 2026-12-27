import { useId, useState } from "react";
import type { Ref } from "react";
import type { Session } from "../shared/api";
import { Icon, PageHeading, ProfileAvatar } from "./Design";
import { AccountSettings } from "./PasswordSettings";
import { AccountSessions } from "./AccountSessions";

export const roleNames = { customer: "Customer", rental_agent: "Rental agent", administrator: "Administrator" };

export function AccountPanel({ session, passwords, busy, workspaceLink, headingRef, notice, error,
  onSignOut, onNameSaved, onCredentialsSaved }: {
  session: Session; passwords: boolean; busy: boolean;
  workspaceLink?: { href: string; label: string; icon: "desk" | "home" };
  headingRef?: Ref<HTMLHeadingElement>; notice?: string; error?: string;
  onSignOut: () => void; onNameSaved: (name: string) => void; onCredentialsSaved: () => void;
}) {
  const id = useId();
  const [detail, setDetail] = useState<"settings" | "sessions" | null>(null);
  const actions = [
    ...(passwords ? [{ key: "settings", icon: "profile", label: "Account settings" } as const] : []),
    { key: "sessions", icon: "sessions", label: "Manage sessions" } as const,
  ];

  return <section className="signed-in-account" aria-labelledby={`${id}-name`} aria-busy={busy}>
    <div className="account-card panel">
      <div className="account-identity">
        <PageHeading>
          <div className="account-person">
            <ProfileAvatar name={session.displayName} />
            <div><h2 id={`${id}-name`} ref={headingRef} tabIndex={-1}>{session.displayName}</h2>
              <p>{roleNames[session.role]}{session.demo && " · Read-only access"}</p></div>
          </div>
        </PageHeading>
        {workspaceLink && <a className="button-link account-destination" href={workspaceLink.href}>
          <Icon name={workspaceLink.icon} />{workspaceLink.label}<Icon name="chevron" />
        </a>}
        {notice && <p className="account-notice" role="status">{notice}</p>}
      </div>

      <div className="account-actions" role="group" aria-label="Account actions">
        {!session.demo && actions.map(action => <button className="account-action" type="button" key={action.key}
          disabled={busy} aria-expanded={detail === action.key} aria-controls={`${id}-${action.key}`}
          onClick={() => setDetail(current => current === action.key ? null : action.key)}>
          <span className="account-action-glyph"><Icon name={action.icon} /></span>{action.label}<Icon name="chevron" />
        </button>)}
        <div className="account-exit">
          <button className="account-action" type="button" disabled={busy} onClick={onSignOut}>
            <span className="account-action-glyph"><Icon name="signOut" /></span>Sign out
          </button>
        </div>
        {error && <p className="feedback error" role="alert">{error}</p>}
      </div>
    </div>
    {!session.demo && <>
      {passwords && <div id={`${id}-settings`} hidden={detail !== "settings"}>
        {detail === "settings" && <AccountSettings displayName={session.displayName}
          onNameSaved={onNameSaved} onCredentialsSaved={onCredentialsSaved} />}
      </div>}
      <div id={`${id}-sessions`} hidden={detail !== "sessions"}>
        {detail === "sessions" && <div className="panel account-fields"><AccountSessions path="/auth/sessions" /></div>}
      </div>
    </>}
  </section>;
}
