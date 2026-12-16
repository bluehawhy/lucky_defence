import json
from pathlib import Path
import tempfile
import unittest

from tool.android.launch_gate import GateFailure, MARKER, PACKAGE, digest, verify


class VirtualDevice:
    def __init__(self):
        self.now = 0
        self.version = "261216006"
        self.lobby = True
        self.crash = False
        self.has_package = False
        self.exit_at = None
        self.foreground = True
        self.calls = []

    def sleep(self, step):
        self.now += step

    def __call__(self, *args, **opts):
        self.calls.append(args)
        if args[0] == "get-state":
            return "device"
        if "getprop" in args:
            return "1"
        if "path" in args:
            return "package:/old.apk" if self.has_package else ""
        if args[0] == "install":
            return "Success"
        if "package" in args:
            return f"  versionCode={self.version} minSdk=24"
        if args[-1].startswith("date "):
            return "12-16 10:31:00.000"
        if "start" in args:
            return "Status: ok"
        if "-b" in args:
            return f"Process: {PACKAGE}, PID: 230\nFailed androidx.work.impl.WorkDatabase" if self.crash else ""
        if "pidof" in args:
            return "" if self.exit_at is not None and self.now >= self.exit_at else "230"
        if args[0] == "logcat":
            return MARKER if self.lobby else ""
        if "activities" in args and self.foreground:
            return f"topResumedActivity=ActivityRecord{{ u0 {PACKAGE}/.MainActivity}}"
        return ""


class AndroidLaunchGateTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.kit = Path(tmp.name)
        apk = self.kit / "fate-defence-qa.apk"
        apk.write_bytes(b"fixture")
        (self.kit / "release-qa.json").write_text(json.dumps(dict(
            package=PACKAGE, versionCode="261216006", aabSha256="1" * 64, apkSha256=digest(apk))))
        self.dev = VirtualDevice()

    def launch(self):
        return verify(self.kit, self.dev, lambda: self.dev.now, self.dev.sleep)

    def test_lobby_same_process_10_seconds_and_foreground_pass(self):
        self.assertEqual(self.launch(), {"result": "passed", "versionCode": "261216006",
                                         "aabSha256": "1" * 64})
        self.assertGreaterEqual(self.dev.now, 10)

    def test_work_database_provider_crash_blocks_release(self):
        self.dev.crash = True
        with self.assertRaisesRegex(GateFailure, r"WorkDatabase"):
            self.launch()

    def test_lobby_timeout_blocks_release(self):
        self.dev.lobby = False
        with self.assertRaisesRegex(GateFailure, "15 seconds"):
            self.launch()

    def test_exit_after_lobby_blocks_release(self):
        self.dev.exit_at = 4
        with self.assertRaisesRegex(GateFailure, "after reaching"):
            self.launch()

    def test_background_app_is_not_a_pass(self):
        self.dev.foreground = False
        with self.assertRaisesRegex(GateFailure, "foreground"):
            self.launch()

    def test_existing_install_never_touched(self):
        self.dev.has_package = True
        with self.assertRaisesRegex(GateFailure, "already installed"):
            self.launch()
        self.assertFalse(any("install" in a or "uninstall" in a or "force-stop" in a for a in self.dev.calls))

    def test_reject_wrong_installed_version_and_tampered_kit(self):
        self.dev.version = "261216005"
        with self.assertRaisesRegex(GateFailure, "Installed version"):
            self.launch()
        (self.kit / "fate-defence-qa.apk").write_bytes(b"unexpected")
        with self.assertRaisesRegex(GateFailure, "does not match"):
            self.launch()
