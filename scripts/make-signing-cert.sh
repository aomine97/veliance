#!/bin/bash
# scripts/make-signing-cert.sh
# One-time: create a stable self-signed code-signing identity in your login
# keychain so local Veliance builds always share the same signature. macOS then
# remembers Screen Recording / Microphone permission across rebuilds instead of
# forgetting it every time (ad-hoc signatures change on every build; this one
# doesn't). Safe to re-run — it no-ops if the identity already exists.
#
#   npm run setup:signing      # or: bash scripts/make-signing-cert.sh
#
# The identity is untrusted (it's self-signed) — that's fine: codesign signs
# with it, and TCC keys the permission to its stable certificate, no trust
# needed. Gatekeeper still treats the app as unsigned, same as before.
set -euo pipefail

IDENTITY="Veliance Local Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

if [[ "$(uname)" != "Darwin" ]]; then
  echo "not macOS — nothing to do"; exit 0
fi

if security find-identity -p codesigning 2>/dev/null | grep -q "$IDENTITY"; then
  echo "✓ signing identity already present: $IDENTITY"
  security find-identity -p codesigning | grep "$IDENTITY"
  exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

# Self-signed cert, 10 years, with the codeSigning extended key usage.
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 3650 -nodes \
  -subj "/CN=$IDENTITY/O=Veliance" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" \
  -addext "basicConstraints=critical,CA:false" 2>/dev/null

# -legacy produces a PKCS#12 that macOS's `security import` can read.
openssl pkcs12 -export -legacy -inkey key.pem -in cert.pem -out id.p12 \
  -passout pass:veliance -name "$IDENTITY" 2>/dev/null

# Import key + cert; -A lets codesign use the key without a prompt per build.
security import id.p12 -k "$KEYCHAIN" -P veliance -T /usr/bin/codesign -A

echo "✓ created signing identity: $IDENTITY"
security find-identity -p codesigning | grep "$IDENTITY"
echo
echo "Next: rebuild (npm run pack), then grant Screen Recording ONE more time."
echo "After that the grant sticks across every future rebuild."
