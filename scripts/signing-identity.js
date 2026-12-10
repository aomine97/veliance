// scripts/signing-identity.js
// Returns the codesign "-s" argument to use for local builds.
//
// If the stable self-signed identity "Veliance Local Signing" is present in the
// keychain, return it so every build carries the SAME code signature. macOS
// then keeps Screen Recording / Microphone permission across rebuilds (TCC keys
// the grant to the signature, and this one never changes). Create it once with
//   npm run setup:signing
//
// If it's missing (e.g. a fresh machine, or CI), fall back to ad-hoc ("-") —
// which still works, but the permission has to be re-granted after each rebuild.
const { execSync } = require('child_process');

const IDENTITY = 'Veliance Local Signing';

function signingIdentity() {
  if (process.platform !== 'darwin') return '-';
  try {
    // -p codesigning lists usable code-signing identities (incl. untrusted
    // self-signed ones, which print even though they aren't in the -v list).
    const out = execSync('security find-identity -p codesigning', {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore']
    });
    return out.includes(IDENTITY) ? IDENTITY : '-';
  } catch {
    return '-';
  }
}

signingIdentity.IDENTITY = IDENTITY;
module.exports = signingIdentity;
