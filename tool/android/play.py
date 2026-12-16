"""Publish signed Fate Defence bundles only to Google Play internal testing."""
import base64
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import quote, urlencode
from urllib.request import Request, urlopen

PACKAGE = "com.bluehawhy.fate_defence"
ACCOUNT = "fate-defence-uploader@bluewaikiki.iam.gserviceaccount.com"
TOKEN_URL = "https://oauth2.googleapis.com/token"
HOST = "https://androidpublisher.googleapis.com"
ROOT = f"/androidpublisher/v3/applications/{PACKAGE}/edits"


def encoded(obj):
    return base64.urlsafe_b64encode(json.dumps(obj).encode()).rstrip(b"=")


def token():
    key = json.loads(os.environ.pop("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"))
    if key.get("type") != "service_account" or key.get("client_email") != ACCOUNT:
        raise SystemExit("Wrong service account for Fate Defence")
    now = int(time.time())
    header = encoded({"alg": "RS256", "typ": "JWT", "kid": key["private_key_id"]})
    claims = encoded({"iss": ACCOUNT, "aud": TOKEN_URL, "iat": now, "exp": now + 1800,
                      "scope": "https://www.googleapis.com/auth/androidpublisher"})
    signing_input = header + b"." + claims
    with tempfile.NamedTemporaryFile() as f:
        f.write(key["private_key"].encode())
        f.flush()
        signature = subprocess.run(["openssl", "dgst", "-sha256", "-sign", f.name],
                                   input=signing_input, capture_output=True, check=True).stdout
    jwt = signing_input + b"." + base64.urlsafe_b64encode(signature).rstrip(b"=")
    data = urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                      "assertion": jwt.decode()}).encode()
    try:
        with urlopen(TOKEN_URL, data=data, timeout=60) as response:
            return json.load(response)["access_token"]
    except HTTPError as exc:
        raise SystemExit(f"Service account authentication failed (HTTP {exc.code})") from None


def client():
    access = token()
    def call(method, path, data=None):
        media = isinstance(data, bytes)
        headers = {"Authorization": "Bearer " + access,
                   "Content-Type": "application/octet-stream" if media else "application/json"}
        if data is not None and not media:
            data = json.dumps(data).encode()
        request = Request(HOST + path, data=data, headers=headers, method=method)
        try:
            with urlopen(request, timeout=360) as r:
                return json.loads(r.read() or b"{}")
        except HTTPError as exc:
            try:
                message = json.load(exc)["error"]["message"][:500]
            except (KeyError, ValueError, TypeError):
                message = ""
            raise SystemExit(f"Play {method} {path.split('?')[0]} failed (HTTP {exc.code}): {message}") from None

    return call


def main():
    mode = sys.argv[1]
    if mode not in ("check", "draft", "completed"):
        raise SystemExit("Invalid Play operation")
    call = client()
    if mode == "check":
        print(f"OAuth authentication succeeded for {ACCOUNT}. No edit created.")
        return
    bundle = Path("build/releases/fate_defence.aab")
    version = bundle.with_name("version.txt").read_text().strip()
    expected = version.split("+")[1]
    receipt_path = bundle.parent / "launch-qa/launch-check.json"
    try:
        receipt = json.loads(receipt_path.read_text())
        if receipt != {"result": "passed", "versionCode": expected,
                       "aabSha256": hashlib.sha256(bundle.read_bytes()).hexdigest()}:
            raise ValueError("release mismatch")
    except (OSError, ValueError):
        raise SystemExit("No matching device launch check for this exact AAB. Not uploading.") from None
    edit = call("POST", ROOT, {})
    path = ROOT + "/" + quote(edit["id"], safe="")
    committing = False
    try:
        tracks = call("GET", path + "/tracks").get("tracks", [])
        internal = next((t for name in ("internal", "qa") for t in tracks if t["track"] == name), None)
        if not internal:
            raise SystemExit("Configure internal testing in Play Console first.")
        for release in internal.get("releases", []):
            if release["status"] in ("draft", "inProgress", "halted"):
                raise SystemExit("Resolve the pending internal release in Play Console first.")
        payload = bundle.read_bytes()
        uploaded = call("POST", "/upload" + path + "/bundles?uploadType=media", payload)
        if str(uploaded["versionCode"]) != expected or uploaded["sha256"].lower() != hashlib.sha256(payload).hexdigest():
            raise SystemExit("Uploaded version or SHA-256 did not match the local bundle.")
        release = {"versionCodes": [expected], "status": mode, "name": version}
        track = internal["track"]
        call("PUT", path + "/tracks/" + track, {"track": track, "releases": [release]})
        committing = True
        call("POST", path + ":commit")
        print(f"Google Play {PACKAGE} {track} {version} {mode}")
    finally:
        if not committing:
            try:
                call("DELETE", path)
            except (SystemExit, OSError):
                print("Unable to discard temporary edit, it will expire automatically.", file=sys.stderr)


if __name__ == "__main__":
    main()
