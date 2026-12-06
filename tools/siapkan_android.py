"""Menyiapkan folder android/ hasil `flutter create` di GitHub Actions.

- nama aplikasi, applicationId id.labaku.app
- izin & receiver untuk pengingat harian (flutter_local_notifications)
- desugaring Java (wajib untuk flutter_local_notifications)
- tanda tangan rilis dari android/key.properties (bila ada)
- ikon adaptif & ikon notifikasi (vector, tanpa file gambar)
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "android")
APP = os.path.join(ROOT, "app")
RES = os.path.join(APP, "src", "main", "res")


def baca(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def tulis(p, s):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(s)


def ganti(s, lama, baru, wajib=True):
    if lama not in s:
        if wajib:
            sys.exit(f"Pola tidak ditemukan: {lama!r}")
        return s
    return s.replace(lama, baru, 1)


# ---------- AndroidManifest ----------
mp = os.path.join(APP, "src", "main", "AndroidManifest.xml")
m = baca(mp)
m = re.sub(r'android:label="[^"]*"', 'android:label="LabaKu"', m, count=1)
izin = """    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.INTERNET"/>
    <application"""
m = ganti(m, "    <application", izin)
if "xmlns:tools=" not in m:
    m = m.replace('xmlns:android="http://schemas.android.com/apk/res/android"',
                  'xmlns:android="http://schemas.android.com/apk/res/android"\n    xmlns:tools="http://schemas.android.com/tools"', 1)
receiver = """        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>"""
m = ganti(m, "    </application>", receiver)
tulis(mp, m)

# ---------- build.gradle(.kts) ----------
gp = os.path.join(APP, "build.gradle.kts")
if not os.path.exists(gp):
    sys.exit("android/app/build.gradle.kts tidak ada (Flutter terlalu lama?)")
g = baca(gp)
g = re.sub(r'applicationId = "[^"]*"', 'applicationId = "id.labaku.app"', g, count=1)
g = ganti(g, "compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true")

g = ganti(g, "android {", """val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {""")
g = ganti(g, "    buildTypes {", """    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {""")
g = re.sub(
    r'signingConfig = signingConfigs\.getByName\("debug"\)',
    'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") '
    'else signingConfigs.getByName("debug")\n'
    '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")',
    g, count=1)
g += """
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
"""
# `java.util...` di dalam skrip Kotlin tertutup ekstensi `java` milik Gradle, jadi pakai import.
g = "import java.io.FileInputStream\nimport java.util.Properties\n\n" + g
tulis(gp, g)

tulis(os.path.join(APP, "proguard-rules.pro"), """-keep class com.dexterous.** { *; }
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
""")

# ---------- Ikon ----------
# Gambar dibuat oleh tools/buat_ikon.py (sama dengan ikon Play Store).
import shutil
IKON = os.path.join(os.path.dirname(__file__), "ikon")
for nama in ("ic_launcher_foreground.png", "ic_launcher_background.png"):
    os.makedirs(os.path.join(RES, "drawable-nodpi"), exist_ok=True)
    shutil.copy(os.path.join(IKON, nama), os.path.join(RES, "drawable-nodpi", nama))
# Android lama (< 8.0): ganti ikon bawaan Flutter di semua kepadatan layar.
for folder in os.listdir(RES):
    if folder.startswith("mipmap-") and os.path.exists(os.path.join(RES, folder, "ic_launcher.png")):
        shutil.copy(os.path.join(IKON, "ic_launcher.png"), os.path.join(RES, folder, "ic_launcher.png"))

adaptif = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
"""
tulis(os.path.join(RES, "mipmap-anydpi-v26", "ic_launcher.xml"), adaptif)

tulis(os.path.join(RES, "drawable", "ic_notif.xml"), """<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF"
        android:pathData="M6,2h12a1,1 0 0 1 1,1v18l-2,-1.3 -2,1.3 -2,-1.3 -2,1.3 -2,-1.3 -2,1.3 -2,-1.3V3a1,1 0 0 1 1,-1zM8,7v1.6h8V7zM8,11v1.6h6V11z"/>
</vector>
""")

# Cegah ikon notifikasi terbuang oleh penyusutan resource (dipanggil lewat nama).
tulis(os.path.join(RES, "raw", "keep.xml"), """<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_notif,@drawable/ic_launcher_foreground,@drawable/ic_launcher_background" />
""")

# ---------- android/build.gradle.kts (root) ----------
# Plugin lama (mis. file_picker 8) masih compileSdk 34, padahal dependensinya
# (flutter_plugin_android_lifecycle) mewajibkan >= 36. Paksa semua plugin ke 36.
# Blok harus di awal file: afterEvaluate didaftarkan sebelum evaluationDependsOn(":app").
_rp = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "android", "build.gradle.kts")
with open(_rp, encoding="utf-8") as _f:
    _r = _f.read()
# Lint rilis kadang crash di dalam plugin (mis. in_app_purchase_android): tidak perlu untuk build.
_r = """subprojects {
    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }
    afterEvaluate {
        if (name != "app") {
            extensions.findByName("android")?.withGroovyBuilder { "setCompileSdk"(36) }
        }
    }
}

""" + _r
with open(_rp, "w", encoding="utf-8") as _f:
    _f.write(_r)

print("Android siap.")
print(baca(gp))
