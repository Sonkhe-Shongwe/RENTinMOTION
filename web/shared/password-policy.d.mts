export const minimumPasswordLength: number;
export const maximumPasswordLength: number;
export function passwordLength(text: string): number;
export function predictablePassword(text: string, email?: string): boolean;
export function passwordStrength(text: string): 0 | 1 | 2 | 3;
