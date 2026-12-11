#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
javac -d "$tmp" app/src/main/java/io/github/surpriseyou/kvideo/ServerAddress.java tests/ServerAddressTest.java
java -cp "$tmp" io.github.surpriseyou.kvideo.ServerAddressTest
