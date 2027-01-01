#!/bin/bash
# Fetches the pinned TinyASR source and models into vendor/ and builds vendor/lib/libtinyasr.a.
# Env: TINYASR_ARCHS, default "aarch64 x86_64".
set -euo pipefail
cd "$(dirname "$0")/.."

commit=388ffb2eb7d3ba39d9c6b39272f2d6a47b1dc454
revision=d65e22a246e70f607b2f0c8d80a8c15d7b58580a
src=vendor/tinyasr

if [ "$(git -C "$src" rev-parse HEAD 2>/dev/null || true)" != "$commit" ]; then
    rm -rf "$src"
    git clone -q --filter=blob:none --no-checkout https://github.com/dkaraush/tinyasr.git "$src"
    git -C "$src" sparse-checkout set src include
    git -C "$src" checkout -q "$commit"
fi

libs=()
for arch in ${TINYASR_ARCHS:-aarch64 x86_64}; do
    target="$arch-apple-darwin"
    MACOSX_DEPLOYMENT_TARGET=26.0 cargo build --manifest-path "$src/Cargo.toml" \
        --release --features c-api --lib --target "$target"
    libs+=("$src/target/$target/release/libtinyasr.a")
done
mkdir -p vendor/lib vendor/models
lipo -create "${libs[@]}" -output vendor/lib/libtinyasr.a

fetch() { # <file> <sha256 of the download>
    local out="vendor/models/${1%.gz}"
    [ -f "$out" ] && return
    curl -sSfL -o "vendor/models/$1" "https://huggingface.co/TelegramMessenger/TinyASR/resolve/$revision/models/$1"
    echo "$2  vendor/models/$1" | shasum -a 256 -c -
    gunzip -f "vendor/models/$1"
}
fetch vi.tzf.gz 57435cb0ccc03aabd571b15fe550dcb5474f7abc75d4e7f541aaa7d5cf6d25fe
fetch silero_vad.onnx.gz 4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13
