#!/usr/bin/env bash
set -euo pipefail

: "${RUNNER_TEMP:?Run this script on a GitHub-hosted macOS runner}"
: "${IOS_CERTIFICATE_P12_BASE64:?Missing IOS_CERTIFICATE_P12_BASE64}"
: "${IOS_CERTIFICATE_PASSWORD:?Missing IOS_CERTIFICATE_PASSWORD}"
: "${IOS_PROVISIONING_PROFILE_BASE64:?Missing IOS_PROVISIONING_PROFILE_BASE64}"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
temp="$(mktemp -d "$RUNNER_TEMP/kvideo-ios.XXXXXX")"
keychain="$temp/signing.keychain-db"
profile_path=''
cleanup() {
    if [[ -n "$profile_path" ]]; then rm -f -- "$profile_path"; fi
    security delete-keychain "$keychain" >/dev/null 2>&1 || true
    rm -rf -- "$temp"
}
trap cleanup EXIT

python3 - "$temp" <<'PY'
import base64
import os
import sys
from pathlib import Path

root = Path(sys.argv[1])
for key, filename in (
    ("IOS_CERTIFICATE_P12_BASE64", "certificate.p12"),
    ("IOS_PROVISIONING_PROFILE_BASE64", "profile.mobileprovision"),
):
    (root / filename).write_bytes(base64.b64decode("".join(os.environ[key].split()), validate=True))
PY
security cms -D -i "$temp/profile.mobileprovision" -o "$temp/profile.plist"
python3 - "$temp" <<'PY'
import datetime
import plistlib
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
with (root / "profile.plist").open("rb") as f:
    p = plistlib.load(f)

def fail(message):
    raise SystemExit(message)

try:
    team = p["TeamIdentifier"][0]
    uuid = p["UUID"]
    app_id = p["Entitlements"]["application-identifier"]
    expiry = p["ExpirationDate"]
except (KeyError, IndexError, TypeError):
    fail("Provisioning profile is missing required signing metadata.")
if not re.fullmatch(r"[A-Z0-9]{10}", team) or not re.fullmatch(r"[A-Fa-f0-9-]{36}", uuid):
    fail("Invalid signing team or profile identifier.")
prefix, _, bundle = app_id.partition(".")
if not prefix or not re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+", bundle):
    fail("Use an explicit app identifier, not a wildcard profile.")
ent = p["Entitlements"]
if ("iOS" not in p.get("Platform", []) or not p.get("ProvisionedDevices")
        or p.get("ProvisionsAllDevices") or ent.get("get-task-allow") is not False):
    fail("Use an iOS Ad Hoc distribution profile with registered devices.")
now = datetime.datetime.now(expiry.tzinfo) if expiry.tzinfo else datetime.datetime.utcnow()
if expiry <= now:
    fail("The provisioning profile has expired.")
for filename, value in (("team", team), ("uuid", uuid), ("bundle", bundle)):
    (root / filename).write_text(value)
with (root / "ExportOptions.plist").open("wb") as f:
    plistlib.dump({
        "method": "release-testing", "destination": "export", "signingStyle": "manual",
        "signingCertificate": "Apple Distribution", "teamID": team,
        "provisioningProfiles": {bundle: uuid},
        "stripSwiftSymbols": True,
    }, f)
PY
team="$(cat "$temp/team")"
uuid="$(cat "$temp/uuid")"
bundle="$(cat "$temp/bundle")"
password="$(openssl rand -hex 24)"
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security list-keychains -d user -s "$keychain"
security import "$temp/certificate.p12" -P "$IOS_CERTIFICATE_PASSWORD" -k "$keychain" \
    -T /usr/bin/codesign -T /usr/bin/security >/dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" >/dev/null
unset IOS_CERTIFICATE_P12_BASE64 IOS_CERTIFICATE_PASSWORD IOS_PROVISIONING_PROFILE_BASE64 password

profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
profile_path="$profiles/$uuid.mobileprovision"
cp "$temp/profile.mobileprovision" "$profile_path"

dist="$RUNNER_TEMP/kvideo-ios-installable"
mkdir -p "$dist"
xcodebuild -project "$root/KVideoMobile.xcodeproj" -scheme KVideoMobile \
    -configuration Release -destination 'generic/platform=iOS' -archivePath "$temp/KVideoMobile.xcarchive" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY='Apple Distribution' \
    DEVELOPMENT_TEAM="$team" "PROVISIONING_PROFILE_SPECIFIER=$uuid" \
    PRODUCT_BUNDLE_IDENTIFIER="$bundle" CURRENT_PROJECT_VERSION="${GITHUB_RUN_NUMBER:-1}" archive
xcodebuild -exportArchive -archivePath "$temp/KVideoMobile.xcarchive" \
    -exportPath "$temp/export" -exportOptionsPlist "$temp/ExportOptions.plist"
set -- "$temp/export/"*.ipa
if [[ "$#" -ne 1 || ! -f "$1" ]]; then
    echo "Expected exactly one signed IPA." >&2
    exit 1
fi
unzip -tq "$1"
unzip -oq "$1" -d "$temp/unpacked"
codesign --verify --strict "$temp/unpacked/Payload/KVideoMobile.app"
cp "$1" "$dist/KVideo-iOS-AdHoc.ipa"
(cd "$dist" && shasum -a 256 KVideo-iOS-AdHoc.ipa > SHA256SUMS.txt)
