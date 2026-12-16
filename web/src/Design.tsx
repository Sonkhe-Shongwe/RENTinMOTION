import type { CSSProperties } from "react";
import lockup from "../../spikes/qtquick_p2/assets/brand/lockup-sidebar.svg";
import car from "../../spikes/qtquick_p2/assets/r2_icons/inverse/car-front.svg?no-inline";
import clipboard from "../../spikes/qtquick_p2/assets/r2_icons/inverse/clipboard-list.svg?no-inline";
import key from "../../spikes/qtquick_p2/assets/r2_icons/inverse/key-round.svg?no-inline";
import chevron from "../../spikes/qtquick_p2/assets/r2_icons/inverse/chevron-right.svg?no-inline";
import type { Booking } from "../shared/api";
import { images } from "./fleet";

const icons = { car, clipboard, key, chevron };
export const bookingLabels = { reserved: "Reserved", active: "On rent", returned: "Returned", cancelled: "Cancelled" };

export function Brand({ href }: { href: string }) {
  return <a href={href} className="brand" aria-label="RENTinMOTION home">
    <img src={lockup} alt="" width="168" height="23" />
  </a>;
}

export function Icon({ name }: { name: keyof typeof icons }) {
  return <span aria-hidden="true" className="icon" style={{ "--rg-icon": `url(${icons[name]})` } as CSSProperties} />;
}

export function BookingStatus({ status }: { status: Booking["status"] }) {
  return <span className={`status status-${status}`}>{bookingLabels[status]}</span>;
}

export function VehiclePhoto({ imageKey, name, priority = false, className = "" }: {
  imageKey: string; name: string; priority?: boolean; className?: string;
}) {
  return <figure className={`model-photo ${className}`}>
    <img src={images[imageKey]} alt={name} width="1024" height="680"
      loading={priority ? "eager" : "lazy"} fetchPriority={priority ? "high" : undefined} />
    <figcaption>Reference image</figcaption>
  </figure>;
}
