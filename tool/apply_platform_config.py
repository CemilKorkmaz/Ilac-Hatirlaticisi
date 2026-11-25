#!/usr/bin/env python3
"""Adds the Android bits that flutter_local_notifications needs.

`flutter create` generates a plain Android project. Scheduled local
notifications additionally need:

  * a few permissions in AndroidManifest.xml (boot + exact alarms),
  * two receivers so the plugin can show/reschedule notifications,
  * Java 8+ API desugaring in app/build.gradle(.kts).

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

# App Store, Mayıs 2024'ten beri "required reason API" kullanan uygulamalardan
# PrivacyInfo.xcprivacy istiyor. shared_preferences (UserDefaults) bu kapsamda.
PRIVACY_MANIFEST = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>NSPrivacyTracking</key>
\t<false/>
\t<key>NSPrivacyTrackingDomains</key>
\t<array/>
\t<key>NSPrivacyCollectedDataTypes</key>
\t<array/>
\t<key>NSPrivacyAccessedAPITypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>NSPrivacyAccessedAPIType</key>
\t\t\t<string>NSPrivacyAccessedAPICategoryUserDefaults</string>
\t\t\t<key>NSPrivacyAccessedAPITypeReasons</key>
\t\t\t<array>
\t\t\t\t<string>CA92.1</string>
\t\t\t</array>
\t\t</dict>
\t</array>
</dict>
</plist>
"""

# flutter_local_notifications planlanan bildirimleri Gson ile serileştiriyor;
# R8 bu sınıfları silerse hatırlatmalar sessizce çalışmaz.
PROGUARD_RULES = """# flutter_local_notifications: planlanan bildirimler Gson ile serileştirilir.
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-dontwarn com.google.gson.**
-dontwarn com.dexterous.**
"""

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

    # 3) R8 (kod + kaynak küçültme). Play, Şubat 2027'den itibaren bekliyor.
    if "isMinifyEnabled" not in text and "minifyEnabled" not in text:
        release = re.search(r"buildTypes\s*\{[\s\S]*?release\s*\{", text)
        if release:
            if is_kotlin:
                inject = (
                    "\n            isMinifyEnabled = true"
                    "\n            isShrinkResources = true"
                    '\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")'
                )
            else:
                inject = (
                    "\n            minifyEnabled true"
                    "\n            shrinkResources true"
                    '\n            proguardFiles getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro"'
                )
            end = release.end()
            text = text[:end] + inject + text[end:]
        else:
            warnings.append("could not find a release buildType in build.gradle (R8 skipped)")

    # 4) compileSdk must be at least 35 for the notifications plugin
    match = re.search(r"compileSdk(?:\s*=\s*|\s+)(\d+)", text)
    if match and int(match.group(1)) < 35:
        text = text.replace(match.group(0), match.group(0).replace(match.group(1), "35"))
        changes.append("build.gradle: compileSdk bumped to 35")

    if text != original:
        path.write_text(text, encoding="utf-8")
        changes.append(f"{path.name}: desugaring + R8")

    proguard = path.parent / "proguard-rules.pro"
    if "isMinifyEnabled" in text or "minifyEnabled" in text:
        if not proguard.exists():
            proguard.write_text(PROGUARD_RULES, encoding="utf-8")
            changes.append("proguard-rules.pro: notification keep rules")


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


def patch_ios_info_plist() -> None:
    """ITSAppUsesNonExemptEncryption — yoksa TestFlight "Missing Compliance"da kalır."""
    plist = ROOT / "ios/Runner/Info.plist"
    if not plist.exists():
        return
    text = plist.read_text(encoding="utf-8")
    if "ITSAppUsesNonExemptEncryption" in text:
        return
    idx = text.rfind("</dict>")
    if idx == -1:
        warnings.append("ios Info.plist has no closing </dict> (export compliance skipped)")
        return
    text = text[:idx] + "\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>\n" + text[idx:]
    plist.write_text(text, encoding="utf-8")
    changes.append("ios/Runner/Info.plist: ITSAppUsesNonExemptEncryption")


# pbxproj'a eklenecek dosyanın kimlikleri (24 haneli hex, şablonla çakışmıyor)
PBX_BUILD_ID = "A1B2C3D4E5F60718293A4B5C"
PBX_FILE_ID = "A1B2C3D4E5F60718293A4B5D"
PRIVACY_FILE_NAME = "PrivacyInfo.xcprivacy"


def patch_ios_privacy_manifest() -> None:
    """PrivacyInfo.xcprivacy dosyasını yazar ve Xcode projesine resource olarak ekler."""
    ios = ROOT / "ios"
    if not ios.exists():
        return

    manifest = ios / "Runner" / PRIVACY_FILE_NAME
    if not manifest.exists():
        manifest.write_text(PRIVACY_MANIFEST, encoding="utf-8")
        changes.append(f"ios/Runner/{PRIVACY_FILE_NAME}: oluşturuldu")

    pbxproj = ios / "Runner.xcodeproj" / "project.pbxproj"
    if not pbxproj.exists():
        warnings.append("project.pbxproj not found (privacy manifest not linked)")
        return

    text = pbxproj.read_text(encoding="utf-8")
    if PRIVACY_FILE_NAME in text:
        return

    anchors = {
        "build": ("/* Begin PBXBuildFile section */\n",
                  f"\t\t{PBX_BUILD_ID} /* {PRIVACY_FILE_NAME} in Resources */ = {{isa = PBXBuildFile; fileRef = {PBX_FILE_ID} /* {PRIVACY_FILE_NAME} */; }};\n"),
        "file": ("/* Begin PBXFileReference section */\n",
                 f"\t\t{PBX_FILE_ID} /* {PRIVACY_FILE_NAME} */ = {{isa = PBXFileReference; lastKnownFileType = text.xml; path = {PRIVACY_FILE_NAME}; sourceTree = \"<group>\"; }};\n"),
        "group": ("1498D2331E8E89220040F4C2 /* GeneratedPluginRegistrant.m */,\n",
                  f"\t\t\t\t{PBX_FILE_ID} /* {PRIVACY_FILE_NAME} */,\n"),
        "phase": ("3B3967161E833CAA004F5970 /* AppFrameworkInfo.plist in Resources */,\n",
                  f"\t\t\t\t{PBX_BUILD_ID} /* {PRIVACY_FILE_NAME} in Resources */,\n"),
    }

    patched = text
    for key, (anchor, insert) in anchors.items():
        if anchor not in patched:
            warnings.append(
                f"project.pbxproj anchor '{key}' bulunamadı — {PRIVACY_FILE_NAME} "
                "Xcode'da elle Runner target'ına eklenmeli"
            )
            return
        patched = patched.replace(anchor, anchor + insert, 1)

    pbxproj.write_text(patched, encoding="utf-8")
    changes.append("Runner.xcodeproj: PrivacyInfo.xcprivacy resource olarak eklendi")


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
    patch_ios_display_name()
    patch_ios_info_plist()
    patch_ios_privacy_manifest()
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
