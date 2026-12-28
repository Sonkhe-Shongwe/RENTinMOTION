export type Role = "administrator" | "rental_agent" | "customer";
export type DemoExperience = "operations" | "customer";

export interface Session {
  displayName: string;
  role: Role;
  demo: boolean;
  expiresAt: string;
}

export const roleNames: Record<Role, string> = {
  administrator: "Administrator",
  rental_agent: "Rental agent",
  customer: "Customer",
};

export interface ManagedAccount {
  id: string;
  email: string;
  displayName: string;
  role: Role;
  enabled: boolean;
  provisioned: boolean;
  currentAccount: boolean;
  hasBookings: boolean;
}

export interface AccountSession {
  id: string;
  channel: "browser" | "desktop";
  expiresAt: string;
  current: boolean;
}

export interface Vehicle {
  id: string;
  make: string;
  model: string;
  kind: "car" | "motorcycle";
  dailyRateCents: number;
  imageKey: string;
}

export interface FleetVehicle extends Vehicle {
  listed: number;
}

export interface TripDates {
  pickup: string;
  returnDue: string;
}

export interface Quote extends TripDates {
  vehicleId: string;
  days: number;
  dailyRateCents: number;
  totalCents: number;
}

export type BookingAction = "cancel" | "check-out" | "return";

export interface Booking {
  id: string;
  vehicleId: string;
  pickup: string;
  returnDue: string;
  status: "reserved" | "active" | "returned" | "cancelled";
  dailyRateCents: number;
  checkedOutAt: string | null;
  returnedAt: string | null;
  vehicleName?: string;
  customerName?: string;
}

export const insightPeriods = [7, 30, 90] as const;
export type InsightPeriod = typeof insightPeriods[number];
export type OperationsQueue = "overdue" | "upcoming" | "pastPickup";
export type FleetAvailability = "available" | "onRent" | "reserved" | "outOfService";

export interface PeriodTotals {
  starts: number;
  cancellations: number;
  bookedValueCents: number;
  returnedValueCents: number;
  occupiedDays: number;
}

export interface InsightDay extends PeriodTotals { date: string }
export interface VehicleInsight extends PeriodTotals {
  id: string;
  name: string;
  availability: FleetAvailability;
  nextPickup: string | null;
  utilisationPercent: number;
  previousBookedValueCents?: number;
}

export interface InsightInterval extends PeriodTotals {
  from: string;
  through: string;
  bookingCount: number;
  utilisationPercent: number;
  dayCount?: number;
}

export const contractLengths = { short: "1–2 days", standard: "3–6 days", extended: "7+ days" } as const;
export type ContractLength = keyof typeof contractLengths;

export type InsightTotals = PeriodTotals & { bookingCount: number; cancellationPercent: number; utilisationPercent: number };

export interface StaffInsights {
  start: string;
  today: string;
  period: InsightPeriod;
  demo: boolean;
  days: InsightDay[];
  intervals: InsightInterval[];
  summary: InsightTotals & {
    available: number;
    registered: number;
    availableWithoutStarts: string[];
  };
  vehicle?: string;
  idleVehicleIds?: string[];
  previous?: { start: string; through: string; hasRecords: boolean; summary: InsightTotals; intervals: InsightInterval[] };
  contracts?: { averageDays: number | null; lengths: Record<ContractLength, number> };
  vehicles: VehicleInsight[];
  queues: Record<OperationsQueue, {
    total: number;
    bookings: Pick<Booking, "id" | "vehicleId" | "vehicleName" | "pickup" | "returnDue">[];
  }>;
}

export const canReadInsights = (role: Role, demo: boolean) => role === "administrator" || (role === "rental_agent" && demo);

export type StaffBookingFilter = Booking["status"] | OperationsQueue | "all" | "booked" | "usage";
export type StaffBookingSort = "pickup" | "returnDue" | "vehicle" | "customer" | "value";
export interface StaffBooking extends Booking { bookedValueCents: number; vehicleOnRent: number }
export interface StaffBookingPage { bookings: StaffBooking[]; total: number; page: number; pageSize: number }
