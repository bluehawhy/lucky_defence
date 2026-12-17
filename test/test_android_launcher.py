import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

REPO = Path(__file__).resolve().parents[1]
RESOURCES = Path("design/icons/Android/res")
ANDROID = "{http://schemas.android.com/apk/res/android}"
DENSITIES = {
    "mdpi": (48, 108), "hdpi": (72, 162), "xhdpi": (96, 216),
    "xxhdpi": (144, 324), "xxxhdpi": (192, 432),
}

# Only stub Flutter's scaffold output; prepare.py and the artwork are real.
FLUTTER_TEMPLATE = r"""
from pathlib import Path
import sys
host = Path(sys.argv[-1]) / "android"
app = host / "app"
main = app / "src/main"
legacy = main / "res/mipmap-mdpi"
legacy.mkdir(parents=True)
(legacy / "ic_launcher.png").write_bytes(b"Flutter default icon")
(main / "AndroidManifest.xml").write_text('''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <application android:label="fate_defence" android:icon="@mipmap/ic_launcher">
    <activity android:name=".MainActivity" />
  </application>
</manifest>
''')
(app / "build.gradle.kts").write_text('''
android {
  defaultConfig {
    applicationId = "com.bluehawhy.fate_defence"
    minSdk = flutter.minSdkVersion
  }
  buildTypes {
    release { signingConfig = signingConfigs.getByName("debug") }
  }
}
''')
(host / "gradle.properties").write_text("org.gradle.jvmargs=-Xmx4G\n")
"""


def prepare_android(work, *, ads=False, omit=None, orientation_locked=False):
    shutil.copytree(REPO / RESOURCES, work / RESOURCES)
    shutil.copytree(REPO / "tool/android", work / "tool/android")
    shutil.copytree(REPO / "lib", work / "lib")
    shutil.copyfile(REPO / "pubspec.yaml", work / "pubspec.yaml")
    if omit is not None:
        (work / RESOURCES / omit).unlink()

    bin_dir = work / "bin"
    bin_dir.mkdir()
    flutter = bin_dir / "flutter"
    template = FLUTTER_TEMPLATE
    if orientation_locked:
        template = template.replace('android:name=".MainActivity"',
                                    'android:name=".MainActivity" android:screenOrientation="portrait"')
    flutter.write_text(f"#!{sys.executable}\n{template}")
    flutter.chmod(0o700)
    env = {key: value for key, value in os.environ.items() if not key.startswith("ADMOB_")}
    env["PATH"] = str(bin_dir) + os.pathsep + env["PATH"]
    if ads:
        env["ADMOB_TEST_ADS"] = "1"
    result = subprocess.run(
        [sys.executable, "-B", "tool/android/prepare.py"],
        cwd=work, env=env, capture_output=True, text=True,
    )
    return result, work / "android/app/src/main"


class AndroidLauncherTest(unittest.TestCase):
    def test_android_host_keeps_responsive_defaults(self):
        with tempfile.TemporaryDirectory() as tmp:
            result, main = prepare_android(Path(tmp))
            self.assertEqual(result.returncode, 0, result.stderr)
            xml = ET.parse(main / "AndroidManifest.xml")
            for element in (xml.find("application"), xml.find("application/activity")):
                for attr in ("screenOrientation", "resizeableActivity", "minAspectRatio", "maxAspectRatio"):
                    self.assertNotIn(ANDROID + attr, element.attrib)

    def test_android_host_rejects_a_new_template_orientation_lock(self):
        with tempfile.TemporaryDirectory() as tmp:
            result, _ = prepare_android(Path(tmp), orientation_locked=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("orientation or window-size restriction", result.stderr)

    def check_launcher(self, ads):
        with tempfile.TemporaryDirectory() as tmp:
            result, main = prepare_android(Path(tmp), ads=ads)
            self.assertEqual(result.returncode, 0, result.stderr)
            app = ET.parse(main / "AndroidManifest.xml").getroot().find("application")
            for attr in ("icon", "roundIcon"):
                self.assertEqual(app.attrib[ANDROID + attr], "@mipmap/ic_launcher")
            self.assertFalse((main / "res/drawable/fate_launcher.xml").exists())

            adaptive = ET.parse(main / "res/mipmap-anydpi-v26/ic_launcher.xml").getroot()
            self.assertEqual(adaptive.tag, "adaptive-icon")
            for layer, asset in (
                ("background", "ic_launcher_background"),
                ("foreground", "ic_launcher_foreground"),
                ("monochrome", "ic_launcher_foreground"),
            ):
                self.assertEqual(adaptive.find(layer).attrib[ANDROID + "drawable"], f"@mipmap/{asset}")

            for density, (legacy, adaptive) in DENSITIES.items():
                for suffix, size in (("", legacy), ("_background", adaptive), ("_foreground", adaptive)):
                    image = Path(f"mipmap-{density}/ic_launcher{suffix}.png")
                    built = (main / "res" / image).read_bytes()
                    self.assertEqual(built, (REPO / RESOURCES / image).read_bytes())
                    self.assertEqual(built[:8], b"\x89PNG\r\n\x1a\n")
                    self.assertEqual(struct.unpack(">2I", built[16:24]), (size, size))

    def test_legacy_adaptive_and_themed_without_ads(self):
        self.check_launcher(False)

    def test_test_admob_build_keeps_the_same_launcher(self):
        self.check_launcher(True)

    def test_release_adds_workmanager_reflection_keep_rules(self):
        with tempfile.TemporaryDirectory() as tmp:
            result, main = prepare_android(Path(tmp), ads=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            app = main.parent.parent
            gradle = (app / "build.gradle.kts").read_text()
            self.assertRegex(
                gradle, r'release\s*\{[^}]*proguardFiles\("fate-workmanager\.pro"\)',
            )
            rules = (app / "fate-workmanager.pro").read_text()
            self.assertEqual(rules, (REPO / "tool/android/fate-workmanager.pro").read_text())
            self.assertNotIn("-dontshrink", rules)
            for name in ("WorkDatabase", "WorkDatabase_Impl"):
                self.assertRegex(rules, rf"-keep class androidx\.work\.impl\.{name}\s*\{{\s*<init>\(\);")

    def test_missing_branded_image_does_not_leave_flutter_placeholder(self):
        with tempfile.TemporaryDirectory() as tmp:
            result, _ = prepare_android(Path(tmp), omit="mipmap-mdpi/ic_launcher.png")
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Incomplete Fate Defence launcher icon resources", result.stderr)


if __name__ == "__main__":
    unittest.main()
