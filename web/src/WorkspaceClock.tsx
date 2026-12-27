import { useEffect, useState } from "react";

const timeZone = "Africa/Johannesburg";
const timeFormat = new Intl.DateTimeFormat("en-ZA", { timeZone, hour: "2-digit", minute: "2-digit", hourCycle: "h23" });
const dateFormat = new Intl.DateTimeFormat("en-ZA", { timeZone, weekday: "short", day: "numeric", month: "short", year: "numeric" });
const currentMinute = () => Math.floor(Date.now() / 60_000) * 60_000;

export function WorkspaceClock() {
  const [minute, setMinute] = useState(currentMinute);
  useEffect(() => {
    const update = () => setMinute(currentMinute());
    const interval = window.setInterval(update, 1_000);
    document.addEventListener("visibilitychange", update);
    return () => {
      window.clearInterval(interval);
      document.removeEventListener("visibilitychange", update);
    };
  }, []);

  const time = timeFormat.format(minute);
  const date = dateFormat.format(minute);
  return <time className="workspace-clock" dateTime={new Date(minute).toISOString()}>
    <span className="clock-label"><span>South Africa · </span>SAST</span>
    <strong>{time}</strong>
    <span className="clock-date">{date}</span>
  </time>;
}
