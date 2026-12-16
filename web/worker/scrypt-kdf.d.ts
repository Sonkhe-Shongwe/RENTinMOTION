// scrypt-kdf 4 ships an ESM default class despite declaring named exports.
declare module "scrypt-kdf" {
  const Scrypt: { verify(key: string | Uint8Array, passphrase: string): Promise<boolean> };
  export default Scrypt;
}
