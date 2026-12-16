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

export interface Booking {
  id: string;
  vehicleId: string;
  pickup: string;
  returnDue: string;
  status: "reserved" | "active" | "returned" | "cancelled";
  dailyRateCents: number;
}
