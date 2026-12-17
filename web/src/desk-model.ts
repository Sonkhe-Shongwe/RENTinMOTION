import type { FleetAvailability, FleetVehicle, OperationsQueue, StaffBookingFilter } from "../shared/api";

export type DeskSection = "overview" | "analytics" | "bookings" | "fleet";
export type BookingView = {
  status?: StaffBookingFilter;
  from?: string;
  through?: string;
  vehicle?: string;
  bookingId?: string;
};
export type FleetView = { vehicleId?: string; availability?: FleetAvailability };

export const availabilityLabels: Record<FleetAvailability, string> = {
  available: "Available", onRent: "On rent", reserved: "Reserved", outOfService: "Out of service",
};
export const availabilityStyles: Record<FleetAvailability, string> = {
  available: "status-returned", onRent: "status-active", reserved: "status-reserved", outOfService: "",
};
export const queueLabels: Record<OperationsQueue, string> = {
  overdue: "Overdue returns", upcoming: "Upcoming pickups", pastPickup: "Past pickups",
};
export const vehicleName = (vehicle: FleetVehicle) => `${vehicle.make} ${vehicle.model}`;
export const utilisation = (occupied: number, capacity: number) => capacity ? Math.round(1000 * occupied / capacity) / 10 : 0;
