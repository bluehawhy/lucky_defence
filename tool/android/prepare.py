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
source = source.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("upload")')
source = source.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(24, flutter.minSdkVersion)")
gradle.write_text(source)

main = app / "src/main"
manifest = main / "AndroidManifest.xml"
xml = manifest.read_text()
if 'android:label="fate_defence"' not in xml:
    raise SystemExit("Unexpected Flutter application label")
xml = xml.replace('android:label="fate_defence"', 'android:label="운명방어대" android:allowBackup="false"')
xml = xml.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.VIBRATE"/>\n    <application', 1)
xml = xml.replace("<activity", '<activity android:screenOrientation="portrait"', 1)
xml = xml.replace("@mipmap/ic_launcher", "@drawable/fate_launcher")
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
shutil.copyfile(Path(__file__).with_name("fate_launcher.xml"), main / "res/drawable/fate_launcher.xml")

props = Path("android/gradle.properties")
props.write_text(re.sub(r"(?m)^org.gradle.jvmargs=.*$", "", props.read_text()) + """
org.gradle.jvmargs=-Xmx1024m -XX:MaxMetaspaceSize=448m -XX:+UseSerialGC -XX:ActiveProcessorCount=2 -Dfile.encoding=UTF-8
org.gradle.workers.max=1
org.gradle.daemon=false
org.gradle.vfs.watch=false
org.gradle.parallel=false
kotlin.compiler.execution.strategy=in-process
""")
