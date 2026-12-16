#!/usr/bin/env bash
set -euo pipefail
dir=build/releases
bundle="$dir/fate_defence.aab"
test -s "$bundle"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
# Official Google bundletool release; use a disposable QA-only key, never the upload key.
jar="$stage/bundletool.jar"
curl --fail --silent --show-error --location --retry 2 \
  https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar -o "$jar"
echo "a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29  $jar" | sha256sum --check
keytool -genkeypair -keystore "$stage/test.jks" -alias qa -storepass qa-only -keypass qa-only \
  -dname "CN=Local Fate Defence QA" -keyalg RSA -keysize 2048 -validity 365 >/dev/null
java -Xmx768m -jar "$jar" build-apks --bundle="$bundle" --output="$stage/fate.apks" --mode=universal \
  --ks="$stage/test.jks" --ks-pass=pass:qa-only --ks-key-alias=qa --key-pass=pass:qa-only
python3 - "$stage/fate.apks" "$dir" <<'PY'
import hashlib, json, pathlib, shutil, sys, zipfile
apks, out = map(pathlib.Path, sys.argv[1:])
kit = out / "launch-qa"
kit.mkdir(exist_ok=True)
apk = kit / "fate-defence-qa.apk"
with zipfile.ZipFile(apks) as archive, archive.open("universal.apk") as source, apk.open("wb") as dest:
    shutil.copyfileobj(source, dest)
def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()
metadata = dict(package="com.bluehawhy.fate_defence",
                versionCode=(out / "version.txt").read_text().strip().split("+")[1],
                aabSha256=sha(out / "fate_defence.aab"), apkSha256=sha(apk))
(kit / "release-qa.json").write_text(json.dumps(metadata) + "\n")
shutil.copyfile("tool/android/launch_gate.py", kit / "launch_gate.py")
with zipfile.ZipFile(out / "fate-defence-launch-qa.zip", "w") as archive:
    for name in ("fate-defence-qa.apk", "release-qa.json", "launch_gate.py"):
        archive.write(kit / name, name)
print(json.dumps(metadata))
PY
