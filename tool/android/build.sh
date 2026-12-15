#!/usr/bin/env bash
set -euo pipefail
: "${UPLOAD_KEYSTORE_BASE64:?}" "${UPLOAD_STORE_PASSWORD:?}" "${UPLOAD_KEY_ALIAS:?}" "${UPLOAD_KEY_PASSWORD:?}"
version="${RELEASE_VERSION_INPUT:-}"
if [[ -z "$version" ]]; then
    name=$(awk '/^version:/ { split($2,v,"[+]"); print v[1]; exit }' pubspec.yaml)
    version="$name+$(python3 -c 'import time; print(int(time.time()) - 1577836800)')"
fi
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?\+([1-9][0-9]{0,9})$ ]] && ((BASH_REMATCH[2] <= 2100000000)) || {
    echo 'Use a version such as 0.1.0+220000000 (version code up to 2100000000).' >&2
    exit 2
}
echo "Building com.bluehawhy.fate_defence $version"
python3 tool/android/prepare.py
flutter pub get
umask 077
store=android/app/fate-upload.jks
trap 'rm -f "$store"' EXIT
printf '%s' "$UPLOAD_KEYSTORE_BASE64" | base64 --decode > "$store"
unset UPLOAD_KEYSTORE_BASE64
keytool -list -keystore "$store" -storepass:env UPLOAD_STORE_PASSWORD -alias "$UPLOAD_KEY_ALIAS" >/dev/null
flutter build appbundle --release --build-name="${version%+*}" --build-number="${version##*+}"
mkdir -p build/releases
bundle=build/releases/fate_defence.aab
cp build/app/outputs/bundle/release/app-release.aab "$bundle"
jarsigner -verify "$bundle" > /dev/null
fingerprint=$(keytool -exportcert -keystore "$store" -storepass:env UPLOAD_STORE_PASSWORD -alias "$UPLOAD_KEY_ALIAS" | openssl dgst -sha256)
actual=$(keytool -printcert -rfc -jarfile "$bundle" | openssl x509 -outform DER | openssl dgst -sha256)
[[ $fingerprint == "$actual" ]] || { echo 'Unexpected signing certificate' >&2; exit 1; }
echo "$version" > build/releases/version.txt
