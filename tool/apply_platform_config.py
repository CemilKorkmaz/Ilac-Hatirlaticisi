#!/usr/bin/env python3
"""Adds the Android bits that flutter_local_notifications needs.

`flutter create` generates a plain Android project. Scheduled local
notifications additionally need:

  * a few permissions in AndroidManifest.xml (boot + exact alarms),
  * two receivers so the plugin can show/reschedule notifications,
  * Java 8+ API desugaring in app/build.gradle(.kts).

It also wires up release signing: when `android/key.properties` exists the
release build is signed with that upload key (needed for Google Play);
without the file the build keeps using Flutter's debug key.

The script is idempotent: running it twice changes nothing.
Usage:  python3 tool/apply_platform_config.py
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "android/app/src/main/AndroidManifest.xml"
BUILD_GRADLE_KTS = ROOT / "android/app/build.gradle.kts"
BUILD_GRADLE = ROOT / "android/app/build.gradle"
SETTINGS_GRADLE_KTS = ROOT / "android/settings.gradle.kts"
SETTINGS_GRADLE = ROOT / "android/settings.gradle"

DESUGAR_DEPENDENCY = "com.android.tools:desugar_jdk_libs:2.1.4"

# Launcher'da görünen ad (flutter create proje adını yazar: ilac_hatirlaticisi)
APP_LABEL = "İlaç Hatırlatıcı"

PERMISSIONS = (
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.SCHEDULE_EXACT_ALARM",
)

RECEIVERS = """        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
"""

SIGNING_MARKER = "release signing (tool/apply_platform_config.py)"

# Appended to the end of app/build.gradle(.kts) so it overrides the template's
# `signingConfig = debug` no matter how the template is laid out.
# The .kts version parses key.properties by hand: `java.util.Properties` does
# not resolve there because `java` is the Java plugin extension in the script.
SIGNING_BLOCK_KTS = f"""
// --- {SIGNING_MARKER} ---
// android/key.properties varsa release derlemesi yükleme anahtarıyla imzalanır.
val uploadKeyPropertiesFile = rootProject.file("key.properties")
if (uploadKeyPropertiesFile.exists()) {{
    val uploadKey: Map<String, String> = uploadKeyPropertiesFile.readLines()
        .map {{ it.trim() }}
        .filter {{ it.isNotEmpty() && !it.startsWith("#") && it.contains("=") }}
        .associate {{ it.substringBefore("=").trim() to it.substringAfter("=").trim() }}
    android {{
        signingConfigs {{
            create("upload") {{
                storeFile = file(uploadKey.getValue("storeFile"))
                storePassword = uploadKey.getValue("storePassword")
                keyAlias = uploadKey.getValue("keyAlias")
                keyPassword = uploadKey.getValue("keyPassword")
            }}
        }}
        buildTypes {{
            getByName("release") {{
                signingConfig = signingConfigs.getByName("upload")
            }}
        }}
    }}
}}
"""

SIGNING_BLOCK_GROOVY = f"""
// --- {SIGNING_MARKER} ---
// android/key.properties varsa release derlemesi yükleme anahtarıyla imzalanır.
def uploadKeyPropertiesFile = rootProject.file("key.properties")
if (uploadKeyPropertiesFile.exists()) {{
    def uploadKeyProperties = new Properties()
    uploadKeyPropertiesFile.withInputStream {{ uploadKeyProperties.load(it) }}
    android {{
        signingConfigs {{
            upload {{
                storeFile file(uploadKeyProperties['storeFile'])
                storePassword uploadKeyProperties['storePassword']
                keyAlias uploadKeyProperties['keyAlias']
                keyPassword uploadKeyProperties['keyPassword']
            }}
        }}
        buildTypes {{
            release {{
                signingConfig signingConfigs.upload
            }}
        }}
    }}
}}
"""

changes: list[str] = []
warnings: list[str] = []


def patch_manifest() -> None:
    if not MANIFEST.exists():
        warnings.append(f"{MANIFEST.relative_to(ROOT)} not found (run flutter create first)")
        return
    text = MANIFEST.read_text(encoding="utf-8")
    original = text

    missing = [p for p in PERMISSIONS if f'android:name="{p}"' not in text]
    if missing:
        block = "".join(f'    <uses-permission android:name="{p}" />\n' for p in missing)
        if "<application" not in text:
            warnings.append("AndroidManifest.xml has no <application> tag, skipping")
            return
        injected, count = re.subn(
            r"\n([ \t]*)<application",
            lambda m: "\n" + block + "\n" + m.group(1) + "<application",
            text,
            count=1,
        )
        text = injected if count else text.replace("<application", block + "\n    <application", 1)

    # Launcher adı: <application android:label="...">
    text = re.sub(
        r'(<application[^>]*?android:label=")[^"]*(")',
        lambda m: m.group(1) + APP_LABEL + m.group(2),
        text,
        count=1,
    )

    if "ScheduledNotificationReceiver" not in text:
        text = text.replace("    </application>", RECEIVERS + "    </application>", 1)
        if text == original:
            text = text.replace("</application>", RECEIVERS + "</application>", 1)

    if text != original:
        MANIFEST.write_text(text, encoding="utf-8")
        changes.append("AndroidManifest.xml: permissions + receivers + app label")


def _insert_after(pattern: str, text: str, snippet: str) -> str:
    match = re.search(pattern, text, re.MULTILINE)
    if not match:
        return text
    end = match.end()
    return text[:end] + snippet + text[end:]


def patch_gradle() -> None:
    path = BUILD_GRADLE_KTS if BUILD_GRADLE_KTS.exists() else BUILD_GRADLE
    if not path.exists():
        warnings.append("android/app/build.gradle(.kts) not found (run flutter create first)")
        return
    text = path.read_text(encoding="utf-8")
    is_kotlin = path.suffix == ".kts"
    original = text

    # 1) core library desugaring flag
    flag = "isCoreLibraryDesugaringEnabled = true" if is_kotlin else "coreLibraryDesugaringEnabled true"
    if "CoreLibraryDesugaringEnabled" not in text and "coreLibraryDesugaringEnabled" not in text:
        if re.search(r"compileOptions\s*\{", text):
            text = _insert_after(r"compileOptions\s*\{", text, f"\n        {flag}")
        elif re.search(r"\bandroid\s*\{", text):
            text = _insert_after(
                r"\bandroid\s*\{",
                text,
                f"\n    compileOptions {{\n        {flag}\n"
                "        sourceCompatibility = JavaVersion.VERSION_11\n"
                "        targetCompatibility = JavaVersion.VERSION_11\n    }\n",
            )
        else:
            warnings.append("could not find a place for compileOptions in build.gradle")

    # 2) desugar_jdk_libs dependency
    if "desugar_jdk_libs" not in text:
        dependency = (
            f'    coreLibraryDesugaring("{DESUGAR_DEPENDENCY}")'
            if is_kotlin
            else f"    coreLibraryDesugaring '{DESUGAR_DEPENDENCY}'"
        )
        if re.search(r"^dependencies\s*\{", text, re.MULTILINE):
            text = _insert_after(r"^dependencies\s*\{", text, f"\n{dependency}")
        else:
            text = text.rstrip() + f"\n\ndependencies {{\n{dependency}\n}}\n"

    # 3) compileSdk must be at least 35 for the notifications plugin
    match = re.search(r"compileSdk(?:\s*=\s*|\s+)(\d+)", text)
    if match and int(match.group(1)) < 35:
        text = text.replace(match.group(0), match.group(0).replace(match.group(1), "35"))
        changes.append("build.gradle: compileSdk bumped to 35")

    if text != original:
        path.write_text(text, encoding="utf-8")
        changes.append(f"{path.name}: desugaring enabled")


def patch_release_signing() -> None:
    """Release imzası: android/key.properties varsa onu kullan."""
    path = BUILD_GRADLE_KTS if BUILD_GRADLE_KTS.exists() else BUILD_GRADLE
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    if SIGNING_MARKER in text:
        return
    block = SIGNING_BLOCK_KTS if path.suffix == ".kts" else SIGNING_BLOCK_GROOVY
    path.write_text(text.rstrip() + "\n" + block, encoding="utf-8")
    changes.append(f"{path.name}: release signing via key.properties")


def patch_ios_display_name() -> None:
    """iOS ana ekranda görünen ad (CFBundleDisplayName)."""
    plist = ROOT / "ios/Runner/Info.plist"
    if not plist.exists():
        return
    text = plist.read_text(encoding="utf-8")
    updated = re.sub(
        r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
        lambda m: m.group(1) + APP_LABEL + m.group(2),
        text,
        count=1,
    )
    if updated != text:
        plist.write_text(updated, encoding="utf-8")
        changes.append("ios/Runner/Info.plist: CFBundleDisplayName")


def check_agp() -> None:
    path = SETTINGS_GRADLE_KTS if SETTINGS_GRADLE_KTS.exists() else SETTINGS_GRADLE
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    match = re.search(r"com\.android\.application[\"']?\s*\)?\s*version\s*[\"']([\d.]+)[\"']", text)
    if match:
        version = match.group(1)
        if tuple(int(part) for part in version.split(".")[:2]) < (8, 6):
            warnings.append(
                f"Android Gradle Plugin {version} is older than 8.6 — the notifications "
                "plugin recommends 8.6 or newer (android/settings.gradle(.kts))."
            )


def main() -> int:
    if not (ROOT / "android").exists():
        print("android/ yok — önce `flutter create . --platforms=android,ios` çalıştır.")
        return 1

    patch_manifest()
    patch_gradle()
    patch_release_signing()
    patch_ios_display_name()
    check_agp()

    if changes:
        for change in changes:
            print(f"  ✅ {change}")
    else:
        print("  ℹ️  Android tarafı zaten hazır, değişiklik yapılmadı.")
    for warning in warnings:
        print(f"  ⚠️  {warning}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
