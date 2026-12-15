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
# Install the Flutter Android toolchain before starting the Gradle JVM.
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
ndk=28.2.13676358
if [[ -n "$sdk" && ! -s "$sdk/ndk/$ndk/source.properties" ]]; then
    manager=$(command -v sdkmanager || find "$sdk/cmdline-tools" -name sdkmanager -type f | sort -V | tail -1)
    if [[ -x "$manager" ]]; then
        echo "Preparing NDK $ndk before Gradle"
        # A killed SDK install can leave a partially extracted archive with symlinks.
        # Stage on the SDK volume and only move complete installations into ndk/.
        stage=$(mktemp -d "$sdk/.fate-ndk.XXXXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        cp -r "$sdk/licenses" "$stage/licenses"
        JAVA_OPTS="-Xmx384m -XX:+UseSerialGC" "$manager" --sdk_root="$stage" "ndk;$ndk" </dev/null | tail -c 450
        test -s "$stage/ndk/$ndk/source.properties"
        test -x "$stage/ndk/$ndk/ndk-build"
        mkdir -p "$sdk/ndk"
        if [[ -d "$sdk/ndk/$ndk" && ! -s "$sdk/ndk/$ndk/source.properties" ]]; then
            mv "$sdk/ndk/$ndk" "$stage/partial"
        fi
        mv -T "$stage/ndk/$ndk" "$sdk/ndk/$ndk"
        rm -rf -- "$stage"
        trap - EXIT
        # Release the installer’s cold file cache on small Linux workers.
        python3 - "$sdk/ndk/$ndk" <<'PY'
import os
import sys
from pathlib import Path
if hasattr(os, "posix_fadvise"):
    for path in Path(sys.argv[1]).rglob("*"):
        if path.is_symlink() or not path.is_file() or path.stat().st_size < 65536:
            continue
        try:
            with path.open("rb") as f:
                os.fsync(f.fileno())
                os.posix_fadvise(f.fileno(), 0, 0, os.POSIX_FADV_DONTNEED)
        except OSError:
            continue
PY
    fi
fi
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
