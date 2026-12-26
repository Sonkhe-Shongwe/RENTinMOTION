import { DurableObject } from "cloudflare:workers";
import { Buffer } from "node:buffer";
import { randomBytes, scryptSync, timingSafeEqual } from "node:crypto";

const settings = { N: 32768, r: 8, p: 3, maxmem: 48 * 1024 * 1024 };
const format = /^scrypt-v1:([0-9a-f]{32}):([0-9a-f]{64})$/;
// Non-secret fixed input used to give unknown accounts the same KDF work.
const dummySalt = Buffer.alloc(16);
const dummyHash = Buffer.alloc(32);

export class PasswordVerifier extends DurableObject {
  derive(password: string): string {
    const salt = randomBytes(16);
    return `scrypt-v1:${salt.toString("hex")}:${scryptSync(password, salt, 32, settings).toString("hex")}`;
  }

  check(password: string, verifier: string | null): boolean {
    const match = verifier?.match(format);
    const salt = match ? Buffer.from(match[1], "hex") : dummySalt;
    const saved = match ? Buffer.from(match[2], "hex") : dummyHash;
    const equal = timingSafeEqual(scryptSync(password, salt, 32, settings), saved);
    return !!match && equal;
  }
}
