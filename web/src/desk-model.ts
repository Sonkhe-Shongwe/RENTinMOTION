import type { ContractLength, FleetAvailability, FleetVehicle, OperationsQueue, StaffBookingFilter } from "../shared/api";

export type DeskSection = "overview" | "analytics" | "bookings" | "fleet" | "accounts" | "sessions" | "settings";
export type BookingView = {
  status?: StaffBookingFilter;
  from?: string;
  through?: string;
  vehicle?: string;
  bookingId?: string;
  length?: ContractLength;
};
export type FleetView = { vehicleId?: string; availability?: FleetAvailability; withoutUse?: boolean };

export const availabilityLabels: Record<FleetAvailability, string> = {
  available: "Available", onRent: "On rent", reserved: "Reserved", outOfService: "Out of service",
};
export const availabilityStyles: Record<FleetAvailability, string> = {
  available: "status-returned", onRent: "status-active", reserved: "status-reserved", outOfService: "",
};
export const queueLabels: Record<OperationsQueue, string> = {
  overdue: "Overdue returns", upcoming: "Upcoming pickups", pastPickup: "Missed pickups",
};
export const vehicleName = (vehicle: FleetVehicle) => `${vehicle.make} ${vehicle.model}`;
