# Gerçek telefon denemesinin paketi: oyunun aynısı, açılınca kendini ölçer (scripts/lab.gd). sh tools/lab_paket.sh <çıkan.apk>
# Mağazaya ya da oyuncuya gitmez; depodaki deneme anahtarıyla imzalanır.
set -e
cd "$(dirname "$0")/.."; OUT=$1; T=$(mktemp -d); V=${GODOT_SABLON:-$HOME/.local/share/godot/export_templates/4.8.stable}
cp export_presets.cfg "$T/keep"; trap 'cp "$T/keep" export_presets.cfg; rm -rf "$T"' EXIT
python3 -I tools/konusma_izni.py "$V/android_release.apk" "$T/a.apk"; python3 -I tools/deneme_izni.py "$T/a.apk" "$T/b.apk"
sed -i "s/armeabi-v7a=true/armeabi-v7a=false/; 0,/^custom_features=\"deneme\"/s//custom_features=\"deneme,lab\"/; 0,/^gradle_build.use_gradle_build=false/s##custom_template/release=\"$T/b.apk\"\ngradle_build/use_gradle_build=false#" export_presets.cfg
grep -q '"deneme,lab"' export_presets.cfg
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$PWD/android_key/debug.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
godot --headless --path . --export-release Android "$OUT" 2>&1 | grep -E "ERROR|rror:" | head || true
which apksigner > /dev/null || PATH="$PATH:$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
python3 -I tools/apk_kucult.py "$OUT"
ls -la "$OUT"
