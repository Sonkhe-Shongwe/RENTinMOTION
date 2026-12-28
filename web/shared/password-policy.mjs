export const minimumPasswordLength = 10;
export const maximumPasswordLength = 128;

const common = new Set([
  "1234567890", "12345678901", "0123456789", "0987654321", "123456789012", "1234567890123", "12345678901234",
  "123456789012345", "1234567890123456", "12345678901234567890", "123456789123456",
  "password12", "password123", "password1234", "password12345", "password123456", "password1234567",
  "passwordpassword", "qwertyuiop", "qwerty1234", "qwertyuiop12345", "qwertyuiopasdfgh",
  "qwertyuiopasdfghjkl", "abcdefghijklmnopqrstuvwxyz", "iloveyou123", "iloveyouiloveyou",
  "letmein123", "letmeinletmeinletmein", "correcthorsebatterystaple", "administrator", "rentinmotion",
  "rentinmotion123", "rentinmotionpassword", "rentinmotionadministrator",
]);

export function passwordLength(text) {
  return Array.from(text.normalize("NFC")).length;
}

export function predictablePassword(text, email = "") {
  const simplify = value => value.toLowerCase().replace(/[^a-z0-9]/g, "");
  const simple = simplify(text);
  return !text.trim() || common.has(simple) || new Set(text).size === 1 || (!!email && simple === simplify(email));
}

// Advisory only. Length and simple patterns give feedback without enforcing a character mix.
export function passwordStrength(text) {
  if (!text) return 0;
  const normalized = text.normalize("NFC");
  const length = passwordLength(normalized);
  const distinct = new Set(normalized.toLowerCase()).size;
  if (length < minimumPasswordLength || length > maximumPasswordLength || distinct < 5 || predictablePassword(normalized)) return 1;
  return length >= 16 && distinct >= 8 ? 3 : 2;
}
