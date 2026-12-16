export class ApiError extends Error {
  constructor(readonly status: number, message: string) { super(message); }
}

export async function api<T>(path: string, options?: RequestInit): Promise<T> {
  const response = await fetch(`/api${path}`, options);
  const data: unknown = await response.json().catch(() => null);
  if (!response.ok || !data) {
    const message = data && typeof data === "object" && "message" in data ? data.message : undefined;
    throw new ApiError(response.status, typeof message === "string" ? message : "The service is temporarily unavailable.");
  }
  return data as T;
}

export function write<T>(path: string, body: unknown, method = "POST") {
  return api<T>(path, {
    method, headers: { "Content-Type": "application/json" }, body: JSON.stringify(body),
  });
}

export function errorText(error: unknown) {
  return error instanceof ApiError ? error.message : "The connection was interrupted. Try again.";
}

const money = new Intl.NumberFormat("en-GB", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const calendar = new Intl.DateTimeFormat("en-ZA", { day: "numeric", month: "short", year: "numeric", timeZone: "Africa/Johannesburg" });
export const currency = (cents: number) => `R\u00a0${money.format(cents / 100)}`;
export const dateLabel = (date: string) => calendar.format(new Date(date));
export const today = () => new Date(Date.now() + 7_200_000).toISOString().slice(0, 10);
