"""Cold-launch the exact release APK on an explicitly selected test device."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import time

PACKAGE = "com.bluehawhy.fate_defence"
MARKER = "FATE_STARTUP_LOBBY_READY"


class GateFailure(RuntimeError):
    pass


def digest(path):
    with Path(path).open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


class Adb:
    def __init__(self, serial, executable="adb"):
        self.command = [executable, "-s", serial]

    def __call__(self, *args, allow_fail=False, timeout=12):
        result = subprocess.run(self.command + list(args), text=True, capture_output=True,
                                timeout=timeout, errors="replace")
        if result.returncode and not allow_fail:
            raise GateFailure(f"ADB failed ({args[0]}). Verify USB debugging/device authorization.")
        return result.stdout.strip() if result.returncode == 0 else ""


def verify(kit, adb, clock=time.monotonic, sleep=time.sleep):
    meta = json.loads((kit / "release-qa.json").read_text())
    apk = kit / "fate-defence-qa.apk"
    if (meta.get("package") != PACKAGE or not re.fullmatch(r"[1-9][0-9]{0,9}", meta["versionCode"])
            or not re.fullmatch(r"[a-f0-9]{64}", meta["aabSha256"])
            or digest(apk) != meta["apkSha256"]):
        raise GateFailure("QA kit does not match its release manifest.")
    if adb("get-state") != "device" or adb("shell", "getprop", "sys.boot_completed") != "1":
        raise GateFailure("No booted, authorized test device.")
    # Never uninstall or replace an existing Play install or its player data.
    if adb("shell", "pm", "path", PACKAGE, allow_fail=True):
        raise GateFailure("Fate Defence is already installed. Use an empty test device/profile.")
    if "Success" not in adb("install", str(apk.resolve()), timeout=180):
        raise GateFailure("QA APK installation was not confirmed.")
    installed = adb("shell", "dumpsys", "package", PACKAGE)
    if re.search(r"\bversionCode=" + meta["versionCode"] + r"\b", installed) is None:
        raise GateFailure("Installed version does not match this AAB.")
    adb("shell", "am", "force-stop", PACKAGE)
    since = adb("shell", "date '+%m-%d %H:%M:%S.000'")
    if not re.fullmatch(r"\d\d-\d\d \d\d:\d\d:\d\d\.000", since):
        raise GateFailure("Cannot identify a fresh Android log window.")
    deadline = clock() + 15
    started = adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity", timeout=16)
    if not re.search(r"(?m)^Status:\s*ok\s*$", started):
        raise GateFailure("Android did not start MainActivity successfully.")
    seen_pid = ""
    while clock() < deadline:
        check_crash(adb, since)
        pid = adb("shell", "pidof", PACKAGE, allow_fail=True)
        if seen_pid and pid != seen_pid:
            raise GateFailure("Game process exited/restarted before the lobby.")
        if pid.isdigit():
            seen_pid = pid
            logs = adb("logcat", "-d", "-T", since, f"--pid={pid}", "-s", "flutter:I")
            if MARKER in logs:
                break
        sleep(.4)
    else:
        raise GateFailure("Lobby did not render within 15 seconds.")

    stable_until = clock() + 10
    while clock() < stable_until:
        check_crash(adb, since)
        if adb("shell", "pidof", PACKAGE, allow_fail=True) != seen_pid:
            raise GateFailure("Game process exited/restarted after reaching the lobby.")
        sleep(.5)
    check_crash(adb, since)
    if adb("shell", "pidof", PACKAGE, allow_fail=True) != seen_pid:
        raise GateFailure("Game process did not survive the observation window.")
    activities = adb("shell", "dumpsys", "activity", "activities")
    if not any(PACKAGE + "/.MainActivity" in line or PACKAGE + "/" + PACKAGE + ".MainActivity" in line
               for line in activities.splitlines()
               if re.search(r"(?:\btopResumedActivity|\bmResumedActivity|\bResumedActivity)\s*[:=]", line)):
        raise GateFailure("The game lobby is not the foreground activity.")
    return {"result": "passed", "versionCode": meta["versionCode"], "aabSha256": meta["aabSha256"]}


def check_crash(adb, since):
    log = adb("logcat", "-b", "crash", "-d", "-T", since, "-v", "brief")
    # Read platform crash summaries, but don't emit unrelated logs or raw messages.
    if re.search(r"(?:\bProcess:\s*|>>>\s*)" + re.escape(PACKAGE) + r"(?:\s*[,<]|\b)", log):
        detail = " (Android WorkDatabase)" if "androidx.work.impl.WorkDatabase" in log else ""
        raise GateFailure("Android reports a game process crash" + detail + ".")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", required=True, help="Exact serial from adb devices (dedicated test device)")
    parser.add_argument("--kit", type=Path, default=Path("."))
    parser.add_argument("--adb", default="adb")
    args = parser.parse_args()
    receipt = args.kit / "launch-check.json"
    try:
        receipt.unlink(missing_ok=True)
        result = verify(args.kit, Adb(args.serial, args.adb))
        receipt.write_text(json.dumps(result) + "\n")
        print(json.dumps(result))
    except (GateFailure, KeyError, ValueError, TypeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"Launch check failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
