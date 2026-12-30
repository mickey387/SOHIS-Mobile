#!/usr/bin/env bash
set -euo pipefail
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Brak Android SDK}}"
tools="$sdk/build-tools/35.0.0"
jar="$sdk/platforms/android-35/android.jar"
mkdir -p build/classes build/dex
"$tools/aapt2" link -I "$jar" --manifest AndroidManifest.xml -o build/base.apk
find src -name '*.java' -print0 | xargs -0 javac -encoding UTF-8 -source 8 -target 8 -bootclasspath "$jar" -d build/classes
jar cf build/classes.jar -C build/classes .
"$tools/d8" --min-api 26 --lib "$jar" --output build/dex build/classes.jar
cp build/base.apk build/un-aligned.apk
(cd build/dex && zip -q ../un-aligned.apk classes*.dex)
"$tools/zipalign" -f -p 4 build/un-aligned.apk build/aligned.apk
if [[ -n "${SOHIS_ANDROID_KEYSTORE_B64:-}" ]]; then
  printf '%s' "$SOHIS_ANDROID_KEYSTORE_B64" | base64 --decode > build/signing.keystore
  ks=build/signing.keystore; alias="${SOHIS_ANDROID_KEY_ALIAS:?Brak aliasu}"
  export KS_PASS="${SOHIS_ANDROID_KEYSTORE_PASS:?Brak hasła}"
  export KEY_PASS="${SOHIS_ANDROID_KEY_PASS:-$KS_PASS}"
else
  ks=build/test.keystore; alias=sohis-test
  export KS_PASS=sohis-test-2020; export KEY_PASS="$KS_PASS"
  [[ -f "$ks" ]] || keytool -genkeypair -keystore "$ks" -storepass "$KS_PASS" -keypass "$KEY_PASS" -alias "$alias" -keyalg RSA -keysize 2048 -validity 3650 -dname "CN=SOHIS Test"
fi
"$tools/apksigner" sign --ks "$ks" --ks-key-alias "$alias" --ks-pass env:KS_PASS --key-pass env:KEY_PASS --out build/SOHIS-Mobile-0.20.0-TEST.apk build/aligned.apk
"$tools/apksigner" verify --verbose build/SOHIS-Mobile-0.20.0-TEST.apk
