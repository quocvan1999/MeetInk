#!/bin/bash
# Run once: creates the signing keys and stores them in the GitHub repository.
set -euo pipefail
repo=quocvan1999/MeetInk
out="$HOME/MeetInk-signing"
"$(dirname "$0")/generate-keys.sh" "$out"

base64 -i "$out/cert.p12" | gh secret set MACOS_CERT_P12 --repo "$repo"
gh secret set MACOS_CERT_PASSWORD --repo "$repo" < "$out/cert.password"
gh secret set SPARKLE_PRIVATE_KEY --repo "$repo" < "$out/sparkle.private"
gh variable set SPARKLE_PUBLIC_KEY --repo "$repo" < "$out/sparkle.public"

echo "Done. Back up $out somewhere safe: without these keys, installed apps cannot be updated."
