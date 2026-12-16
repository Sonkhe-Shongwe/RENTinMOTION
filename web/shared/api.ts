export type Role = "administrator" | "rental_agent" | "customer";
export type DemoExperience = "operations" | "customer";

export interface Session {
  displayName: string;
  role: Role;
  demo: boolean;
  expiresAt: string;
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
