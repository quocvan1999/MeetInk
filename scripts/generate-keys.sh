#!/bin/bash
# Writes a self-signed code signing certificate and a Sparkle EdDSA key pair into a new folder.
set -euo pipefail
out=${1:?usage: generate-keys.sh <new-folder>}
[ -e "$out" ] && { echo "$out already exists; refusing to overwrite keys." >&2; exit 1; }
umask 077
mkdir -p "$out"

cat > "$out/cert.cnf" <<CNF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = MeetInk Self-Signed
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF

# /usr/bin/openssl (LibreSSL) writes a .p12 that `security import` can read.
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$out/cert.cnf" \
    -keyout "$out/cert.key" -out "$out/cert.pem" 2>/dev/null
/usr/bin/openssl rand -hex 24 | tr -d '\n' > "$out/cert.password"
/usr/bin/openssl pkcs12 -export -inkey "$out/cert.key" -in "$out/cert.pem" \
    -out "$out/cert.p12" -passout "file:$out/cert.password"
rm "$out/cert.key" "$out/cert.cnf"

cat > "$out/keygen.swift" <<'SWIFT'
import CryptoKit
import Foundation

let key = Curve25519.Signing.PrivateKey()
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try key.rawRepresentation.base64EncodedString()
    .write(to: folder.appendingPathComponent("sparkle.private"), atomically: false, encoding: .utf8)
try key.publicKey.rawRepresentation.base64EncodedString()
    .write(to: folder.appendingPathComponent("sparkle.public"), atomically: false, encoding: .utf8)
SWIFT
swift "$out/keygen.swift" "$out"
rm "$out/keygen.swift"
