#!/usr/bin/env bash
# 构建 mi-card-shortcut：仅用 Android SDK 命令行工具，无需 Gradle。
set -e

# ===== 按需修改：指向你本机的 Android SDK 与 JDK =====
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
if [ -n "$ANDROID_SDK_ROOT" ]; then SDK="$ANDROID_SDK_ROOT"; fi
JDK="${JAVA_HOME:-$HOME/jdk-21}"

# 自动挑选可用的 build-tools / platform（优先高版本）
BT=$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1)
PLATFORM=$(ls -d "$SDK"/platforms/android-* 2>/dev/null | sort -V | tail -1)
if [ -z "$BT" ] || [ -z "$PLATFORM" ]; then
  echo "找不到 Android SDK build-tools 或 platform，请设置 ANDROID_HOME。" >&2
  exit 1
fi

AAPT2="$BT/aapt2.exe"
[ -f "$AAPT2" ] || AAPT2="$BT/aapt2"
D8="$BT/d8.bat"
[ -f "$D8" ] || D8="$BT/d8"
ZIPALIGN="$BT/zipalign.exe"
[ -f "$ZIPALIGN" ] || ZIPALIGN="$BT/zipalign"
APKSIGNER="$BT/apksigner.bat"
[ -f "$APKSIGNER" ] || APKSIGNER="$BT/apksigner"
AJAR="$PLATFORM/android.jar"
JAVAC="$JDK/bin/javac.exe"
[ -f "$JAVAC" ] || JAVAC="$JDK/bin/javac"
KEYTOOL="$JDK/bin/keytool.exe"
[ -f "$KEYTOOL" ] || KEYTOOL="$JDK/bin/keytool"

export JAVA_HOME="$JDK"
export PATH="$JDK/bin:$PATH"

cd "$(dirname "$0")"
rm -rf build && mkdir -p build/res build/classes build/dex build/gen

echo "[1/7] aapt2 compile resources"
"$AAPT2" compile --dir app/res -o build/res.zip

echo "[2/7] aapt2 link manifest + resources"
"$AAPT2" link \
  --manifest app/src/AndroidManifest.xml \
  -I "$AJAR" \
  -R build/res.zip \
  --auto-add-overlay \
  --java build/gen \
  --min-sdk-version 26 --target-sdk-version 35 \
  -o build/base.apk

echo "[3/7] javac"
"$JAVAC" -source 8 -target 8 -classpath "$AJAR" \
  -d build/classes app/src/com/example/cardjump/CardLauncherActivity.java

echo "[4/7] d8 dex"
"$D8" --lib "$AJAR" --output build/dex/ build/classes/com/example/cardjump/*.class

echo "[5/7] assemble apk (dex + resources, arsc uncompressed)"
python - <<'PY'
import zipfile
m = zipfile.ZipFile("build/base.apk")
items = {n: m.read(n) for n in m.namelist()}
m.close()
items["classes.dex"] = open("build/dex/classes.dex", "rb").read()
out = zipfile.ZipFile("build/unsigned_raw.apk", "w", zipfile.ZIP_DEFLATED)
for n, data in items.items():
    # targetSdk 30+ 要求 resources.arsc 与 Manifest 不压缩并对齐
    ct = zipfile.ZIP_STORED if n in ("resources.arsc", "AndroidManifest.xml") else zipfile.ZIP_DEFLATED
    out.writestr(n, data, compress_type=ct)
out.close()
print("  packed:", len(items), "entries")
PY

echo "[6/7] zipalign"
"$ZIPALIGN" -f 4 build/unsigned_raw.apk build/aligned.apk

echo "[7/7] sign"
KS="debug.jks"
if [ ! -f "$KS" ]; then
  "$KEYTOOL" -genkeypair -v -keystore "$KS" -alias cardshortcut \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass 123456 -keypass 123456 \
    -dname "CN=CardShortcut, OU=Tools, O=WorkBuddy, L=CN, ST=CN, C=CN" >/dev/null 2>&1
fi
"$APKSIGNER" sign --ks "$KS" --ks-key-alias cardshortcut \
  --ks-pass pass:123456 --key-pass pass:123456 \
  --out mi-card-shortcut.apk build/aligned.apk

echo "DONE: $(pwd)/mi-card-shortcut.apk"
