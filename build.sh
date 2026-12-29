#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/app/src/main"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
KEYSTORE_DIR="$ROOT_DIR/keystore"
KEYSTORE_FILE="${KEYSTORE_FILE:-$KEYSTORE_DIR/darkmodetoggle.keystore}"
KEY_ALIAS="${KEY_ALIAS:-darkmodetoggle}"
KEY_PASS="${KEY_PASS:-darkmodetoggle}"
KEYSTORE_PASS="${KEYSTORE_PASS:-$KEY_PASS}"

# Locate Android SDK (Debian apt default or ANDROID_HOME / ANDROID_SDK_ROOT)
SDK_DIR="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/lib/android-sdk}}"
if [[ ! -d "$SDK_DIR" ]]; then
    echo "Error: Android SDK not found at $SDK_DIR" >&2
    exit 1
fi

BUILD_TOOLS_DIR="$(find "$SDK_DIR/build-tools" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1)"
PLATFORM_DIR="$(find "$SDK_DIR/platforms" -mindepth 1 -maxdepth 1 -type d -name 'android-*' 2>/dev/null | sort -V | tail -n 1)"

if [[ -z "$BUILD_TOOLS_DIR" || ! -x "$BUILD_TOOLS_DIR/aapt2" ]]; then
    echo "Error: Android build-tools (with aapt2 and d8) not found under $SDK_DIR/build-tools" >&2
    exit 1
fi
if [[ -z "$PLATFORM_DIR" || ! -f "$PLATFORM_DIR/android.jar" ]]; then
    echo "Error: android.jar not found under $SDK_DIR/platforms" >&2
    exit 1
fi

AAPT2="$BUILD_TOOLS_DIR/aapt2"
D8="$BUILD_TOOLS_DIR/d8"
ZIPALIGN="$BUILD_TOOLS_DIR/zipalign"
APKSIGNER="$BUILD_TOOLS_DIR/apksigner"
ANDROID_JAR="$PLATFORM_DIR/android.jar"

echo "Using SDK:         $SDK_DIR"
echo "Using build-tools: $BUILD_TOOLS_DIR"
echo "Using platform:    $PLATFORM_DIR"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/compiled-res" "$BUILD_DIR/gen" "$BUILD_DIR/classes" "$BUILD_DIR/dex" "$DIST_DIR" "$KEYSTORE_DIR"

# 1. Compile Android resources
"$AAPT2" compile --dir "$SRC_DIR/res" -o "$BUILD_DIR/compiled-res/resources.zip"

# 2. Link resources + manifest into base APK and generate R.java
"$AAPT2" link \
    -I "$ANDROID_JAR" \
    --manifest "$SRC_DIR/AndroidManifest.xml" \
    --java "$BUILD_DIR/gen" \
    -o "$BUILD_DIR/unaligned.apk" \
    "$BUILD_DIR/compiled-res/resources.zip"

# 3. Compile Java sources (including generated R.java)
mapfile -t JAVA_FILES < <(find "$SRC_DIR/java" "$BUILD_DIR/gen" -name '*.java')
javac --release 8 \
    -classpath "$ANDROID_JAR" \
    -d "$BUILD_DIR/classes" \
    "${JAVA_FILES[@]}"

# 4. Convert .class files to classes.dex
mapfile -t CLASS_FILES < <(find "$BUILD_DIR/classes" -name '*.class')
"$D8" \
    --release \
    --min-api 24 \
    --lib "$ANDROID_JAR" \
    --output "$BUILD_DIR/dex" \
    "${CLASS_FILES[@]}"

# 5. Add classes.dex into the APK (using python3 zipfile so no extra 'zip' binary is needed)
python3 -c '
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "a", compression=zipfile.ZIP_DEFLATED) as zf:
    zf.write(sys.argv[2], "classes.dex")
' "$BUILD_DIR/unaligned.apk" "$BUILD_DIR/dex/classes.dex"

# 6. Align APK
"$ZIPALIGN" -f -p 4 "$BUILD_DIR/unaligned.apk" "$BUILD_DIR/aligned.apk"

# 7. Generate signing key once if not present
if [[ ! -f "$KEYSTORE_FILE" ]]; then
    echo "Generating local signing keystore at $KEYSTORE_FILE"
    keytool -genkeypair \
        -keystore "$KEYSTORE_FILE" \
        -storepass "$KEYSTORE_PASS" \
        -keypass "$KEY_PASS" \
        -alias "$KEY_ALIAS" \
        -keyalg RSA \
        -keysize 2048 \
        -validity 10000 \
        -dname "CN=DarkModeToggle, OU=Personal, O=Personal, L=Unknown, ST=Unknown, C=US"
fi

# 8. Sign and verify APK
OUT_APK="$DIST_DIR/DarkModeToggle.apk"
"$APKSIGNER" sign \
    --ks "$KEYSTORE_FILE" \
    --ks-key-alias "$KEY_ALIAS" \
    --ks-pass "pass:$KEYSTORE_PASS" \
    --key-pass "pass:$KEY_PASS" \
    --out "$OUT_APK" \
    "$BUILD_DIR/aligned.apk"

"$APKSIGNER" verify --verbose "$OUT_APK"
echo ""
echo "Built and verified: $OUT_APK ($(du -h "$OUT_APK" | cut -f1))"
