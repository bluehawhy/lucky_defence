"""Generate the Android host with the Flutter SDK installed on the build worker."""
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

PACKAGE = "com.bluehawhy.fate_defence"
if Path("android").exists():
    raise SystemExit("Android host already exists. Build from a clean checkout.")

with tempfile.TemporaryDirectory() as tmp:
    host = Path(tmp) / "fate_defence"
    subprocess.run([
        "flutter", "create", "--no-pub", "--platforms=android",
        "--org", "com.bluehawhy", "--project-name", "fate_defence", str(host)
    ], check=True)
    shutil.copytree(host / "android", "android")

app = Path("android/app")
gradle = app / "build.gradle.kts"
source = gradle.read_text()
if f'applicationId = "{PACKAGE}"' not in source:
    raise SystemExit("Unexpected Flutter applicationId. Check Android template.")
signing = """
    signingConfigs {
        create("upload") {
            storeFile = file("fate-upload.jks")
            storePassword = System.getenv("UPLOAD_STORE_PASSWORD")
            keyAlias = System.getenv("UPLOAD_KEY_ALIAS")
            keyPassword = System.getenv("UPLOAD_KEY_PASSWORD")
        }
    }
"""
if source.count("buildTypes {") != 1 or source.count('signingConfigs.getByName("debug")') != 1:
    raise SystemExit("Flutter signing template changed. Refusing a debug-signed release.")
source = re.sub(r'^\s*//.*(?:signing|debug keys).*$', '', source, flags=re.MULTILINE)
source = source.replace("buildTypes {", signing + "\n    buildTypes {")
# Keep Flutter's release shrinking and defaults; supplement them with a
# narrow rule for WorkManager's reflection during native process startup.
source = source.replace(
    'signingConfigs.getByName("debug")',
    'signingConfigs.getByName("upload")\n            proguardFiles("fate-workmanager.pro")',
    1,
)
source = source.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(24, flutter.minSdkVersion)")
gradle.write_text(source)
shutil.copyfile(
    Path(__file__).with_name("fate-workmanager.pro"), app / "fate-workmanager.pro",
)

main = app / "src/main"
manifest = main / "AndroidManifest.xml"
xml = manifest.read_text()
if 'android:label="fate_defence"' not in xml:
    raise SystemExit("Unexpected Flutter application label")
xml = xml.replace('android:label="fate_defence"', 'android:label="운명방어대" android:allowBackup="false"')
xml = xml.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.VIBRATE"/>\n    <application', 1)
# Keep Flutter's responsive activity defaults. The game keeps its centered
# portrait board, not a native orientation lock, in landscape and split screen.
if re.search(r'android:(?:screenOrientation|resizeableActivity|minAspectRatio|maxAspectRatio)\s*=', xml):
    raise SystemExit("Unexpected orientation or window-size restriction in Flutter Android template.")
launcher_icon = 'android:icon="@mipmap/ic_launcher"'
round_icon = 'android:roundIcon="@mipmap/ic_launcher"'
if xml.count(launcher_icon) != 1:
    raise SystemExit("Unexpected Flutter launcher icon.")
if "android:roundIcon=" in xml:
    xml = re.sub(r'android:roundIcon="[^"]+"', round_icon, xml, count=1)
else:
    xml = xml.replace(launcher_icon, f"{launcher_icon} {round_icon}", 1)

# Install the existing guardian/die artwork used by the public web app.
icons = Path(__file__).resolve().parents[2] / "design/icons/Android/res"
required_icons = [icons / "mipmap-anydpi-v26/ic_launcher.xml"]
for density in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
    required_icons.extend(
        icons / f"mipmap-{density}/ic_launcher{layer}.png"
        for layer in ("", "_background", "_foreground")
    )
if not all(icon.is_file() for icon in required_icons):
    raise SystemExit("Incomplete Fate Defence launcher icon resources.")
shutil.copytree(icons, main / "res", dirs_exist_ok=True)
admob_app_id = os.environ.get("ADMOB_ANDROID_APP_ID", "")
admob_banner_id = os.environ.get("ADMOB_ANDROID_BANNER_ID", "")
if os.environ.get("ADMOB_TEST_ADS") == "1":
    admob_app_id = "ca-app-pub-3940256099942544~3347511713"
    admob_banner_id = "ca-app-pub-3940256099942544/9214589741"
if admob_app_id or admob_banner_id:
    if not re.fullmatch(r"ca-app-pub-\d+~\d+", admob_app_id) or not re.fullmatch(r"ca-app-pub-\d+/\d+", admob_banner_id):
        raise SystemExit("Set both valid AdMob Android app and banner IDs.")
    xml = xml.replace("</application>",
        f'    <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{admob_app_id}"/>\n    </application>', 1)
    pubspec = Path("pubspec.yaml")
    source = pubspec.read_text()
    if "dependencies:\n" not in source:
        raise SystemExit("Unexpected pubspec dependencies.")
    pubspec.write_text(source.replace("dependencies:\n", "dependencies:\n  google_mobile_ads: 9.3.0\n", 1))
    shutil.copyfile(Path(__file__).with_name("ads_enabled.dart"), Path("lib/ads.dart"))
    print("AdMob Android SDK enabled (test IDs)" if os.environ.get("ADMOB_TEST_ADS") == "1" else "AdMob Android SDK enabled")
manifest.write_text(xml)

props = Path("android/gradle.properties")
props.write_text(re.sub(r"(?m)^org.gradle.jvmargs=.*$", "", props.read_text()) + """
org.gradle.jvmargs=-Xmx1024m -XX:MaxMetaspaceSize=896m -XX:+UseSerialGC -XX:ActiveProcessorCount=2 -Dfile.encoding=UTF-8
org.gradle.workers.max=1
org.gradle.daemon=false
org.gradle.vfs.watch=false
org.gradle.parallel=false
kotlin.compiler.execution.strategy=in-process
""")
