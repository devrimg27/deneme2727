#!/bin/sh
# Google Play paketi (AAB). Kullanım: sh tools/yayin.sh [test]
#   test: aynı eklentilerle telefona kurulabilen deneme APK'sı, Google'ın deneme reklamlarıyla.
# Gerekenler: Godot 4.5.1 ve dışa aktarma kalıpları, Android SDK (platform 36), internet (dl.google.com).
# Yayın için gizli anahtar: GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER, _PASSWORD. Anahtar depoya girmez.
set -e
cd "$(dirname "$0")/.."
T="${TEMPLATES:-$HOME/.local/share/godot/export_templates/4.5.1.stable}"
rm -rf android/build && mkdir -p android/build build
unzip -qo "$T/android_source.zip" -d android/build
printf '4.5.1.stable' > android/.build_version
touch android/build/.gdignore
# Play, Android 16'yı (36) hedeflemeyi şart koşuyor; Godot 4.5.1 kalıbı 35 ile geliyor.
sed -i "s/compileSdk         : 35/compileSdk         : 36/; s/targetSdk          : 35/targetSdk          : 36/; s/androidGradlePlugin: '8.6.1'/androidGradlePlugin: '8.9.1'/; s/buildTools         : '35.0.0'/buildTools         : '36.0.0'/" android/build/config.gradle
# İnsanların konuşması: oyun telefonun seslendirme hizmetini görebilsin.
sed -i '0,/<application/s##<queries><intent><action android:name="android.intent.action.TTS_SERVICE" /></intent></queries>\n\n    <application#' android/build/AndroidManifest.xml
grep -q TTS_SERVICE android/build/AndroidManifest.xml
if [ "$1" = test ]; then
	cp export_presets.cfg /tmp/presets.$$
	trap 'cp /tmp/presets.$$ export_presets.cfg; rm -f /tmp/presets.$$' EXIT
	sed -i '/^name="Play Store"/,/^\[preset.2\]/ s/export_format=1/export_format=0/; /^name="Play Store"/,/^\[preset.2\]/ s/armeabi-v7a=true/armeabi-v7a=false/' export_presets.cfg
	: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:=$PWD/android_key/debug.keystore}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:=androiddebugkey}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:=android}"
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
	exec_out=build/al-sat-usta-test.apk
else
	# Bedava deneme düğmesi yalnız mağazasız APK içindir.
	sed -n '/^name="Play Store"/,/^\[preset.1.options\]/p' export_presets.cfg | grep -q deneme && { echo "DUR: Play Store paketinde deneme özelliği açık."; exit 1; }
	# Google'ın lisans anahtarı: yanlış yazılırsa ödeyenler paketini alamaz, o yüzden burada açılıp denenir.
	K=$(sed -n 's/^	const KEY := "\(.*\)"$/\1/p' scripts/billing.gd)
	[ -n "$K" ] && printf %s "$K" | base64 -d 2>/dev/null | openssl pkey -pubin -inform DER -noout 2>/dev/null || { echo "DUR: scripts/billing.gd içindeki KEY boş ya da bozuk (Play Console lisans anahtarı)."; exit 1; }
	# Deneme kimliğiyle yayınlanan oyun kuruş kazandırmaz.
	grep -A1 'const REAL' scripts/ads.gd | grep -q '"odul": "ca-app-pub-' || { echo "DUR: scripts/ads.gd içindeki REAL boş, reklam kimlikleri yazılmamış."; exit 1; }
	grep -q 'android/app_id="ca-app-pub-3940256099942544' project.godot && { echo "DUR: project.godot içindeki AdMob uygulama kimliği hâlâ deneme kimliği."; exit 1; }
	case "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" in ""|*debug*) echo "DUR: gizli yayın anahtarı verilmedi."; exit 1;; esac
	exec_out=build/al-sat-usta.aab
fi
godot --headless --path . --export-release "Play Store" "$exec_out"
ls -la "$exec_out"
