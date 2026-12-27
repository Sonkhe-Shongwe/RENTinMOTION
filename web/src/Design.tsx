import { lazy, Suspense } from "react";
import type { ComponentProps, CSSProperties, ReactNode } from "react";
import lockup from "../../spikes/qtquick_p2/assets/brand/lockup-sidebar.svg";
import headerSignature from "../../spikes/qtquick_p2/assets/brand/header-signature.svg";
import sidebarSignature from "../../spikes/qtquick_p2/assets/brand/sidebar-signature.svg";
import car from "../../spikes/qtquick_p2/assets/r2_icons/inverse/car-front.svg?no-inline";
import clipboard from "../../spikes/qtquick_p2/assets/r2_icons/inverse/clipboard-list.svg?no-inline";
import key from "../../spikes/qtquick_p2/assets/r2_icons/inverse/key-round.svg?no-inline";
import chevron from "../../spikes/qtquick_p2/assets/r2_icons/inverse/chevron-right.svg?no-inline";
import grid from "../../spikes/qtquick_p2/assets/r2_icons/inverse/layout-grid.svg?no-inline";
import check from "../../spikes/qtquick_p2/assets/r2_icons/inverse/circle-check.svg?no-inline";
import analytics from "../../spikes/qtquick_p2/assets/r2_icons/inverse/chart-no-axes-combined.svg?no-inline";
import accounts from "../../spikes/qtquick_p2/assets/r2_icons/inverse/users-round.svg?no-inline";
import profile from "../../spikes/qtquick_p2/assets/r2_icons/inverse/circle-user-round.svg?no-inline";
import sessions from "../../spikes/qtquick_p2/assets/r2_icons/inverse/shield-check.svg?no-inline";
import usage from "../../spikes/qtquick_p2/assets/r2_icons/graphite/activity.svg?no-inline";
import calendar from "../../spikes/qtquick_p2/assets/r2_icons/graphite/calendar-clock.svg?no-inline";
import missed from "../../spikes/qtquick_p2/assets/r2_icons/graphite/calendar-x-2.svg?no-inline";
import contract from "../../spikes/qtquick_p2/assets/r2_icons/graphite/receipt-text.svg?no-inline";
import timer from "../../spikes/qtquick_p2/assets/r2_icons/graphite/timer.svg?no-inline";
import home from "../../spikes/qtquick_p2/assets/r2_icons/graphite/house.svg?no-inline";
import desk from "../../spikes/qtquick_p2/assets/r2_icons/graphite/briefcase-business.svg?no-inline";
import signOut from "../../spikes/qtquick_p2/assets/r2_icons/graphite/log-out.svg?no-inline";
import type { Booking } from "../shared/api";
import { images } from "./fleet";

const icons = { car, clipboard, key, chevron, grid, check, analytics, accounts, profile, sessions, usage, calendar, missed, contract, timer, home, desk, signOut };
export type IconName = keyof typeof icons;
export const bookingLabels = { reserved: "Reserved", active: "On rent", returned: "Returned", cancelled: "Cancelled" };
export const bookingStatuses = Object.keys(bookingLabels) as Booking["status"][];

export function Brand({ href }: { href: string }) {
  return <a href={href} className="brand" aria-label="RENTinMOTION home">
    <img src={lockup} alt="" width="168" height="23" />
  </a>;
}

export function BrandSignature({ sidebar = false }: { sidebar?: boolean }) {
  return <img className={`brand-signature ${sidebar ? "brand-signature-rail" : "brand-signature-header"}`}
    src={sidebar ? sidebarSignature : headerSignature} alt="" aria-hidden="true"
    width={sidebar ? 190 : 440} height={sidebar ? 110 : 32} />;
}

export function PageHeading({ children, actions, className = "" }: { children: ReactNode; actions?: ReactNode; className?: string }) {
  return <div className={`page-heading ${className}`}>
    {children}<div className="heading-signature"><BrandSignature /></div>{actions}
  </div>;
}

export function Icon({ name }: { name: IconName }) {
  return <span aria-hidden="true" className="icon" style={{ "--rg-icon": `url(${icons[name]})` } as CSSProperties} />;
}

export function ProfileAvatar({ name }: { name: string }) {
  const initials = name.trim().split(/\s+/u).slice(0, 2).map(word => Array.from(word)[0] ?? "").join("").toUpperCase();
  return <span className="profile-avatar" aria-hidden="true">{initials || <Icon name="profile" />}</span>;
}

export function BookingStatus({ status }: { status: Booking["status"] }) {
  return <span className={`status status-${status}`}>{bookingLabels[status]}</span>;
}

export function VehiclePhoto({ imageKey, name, priority = false, className = "" }: {
  imageKey: string; name: string; priority?: boolean; className?: string;
}) {
  return <figure className={`model-photo ${className}`}>
    {images[imageKey] ?
      <img src={images[imageKey]} alt={name} width="1024" height="680"
        loading={priority ? "eager" : "lazy"} fetchPriority={priority ? "high" : undefined} />
    : <div className="photo-fallback"><Icon name="car" /> Image unavailable</div>}
  </figure>;
}

const CancellationDialog = lazy(() => import("./CancellationDialog"));

export function ConfirmCancellation(props: ComponentProps<typeof CancellationDialog>) {
  return <Suspense fallback={<button type="button" disabled>{props.label}</button>}>
    <CancellationDialog {...props} />
  </Suspense>;
}
