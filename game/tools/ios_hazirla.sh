#!/bin/sh
# iPhone projesi: AdMob'un iOS dosyalarını indirir, build/ios içine Xcode projesi çıkarır.
# Son derleme ve App Store'a yükleme Mac'te, Xcode 26 ve Apple Developer hesabıyla yapılır.
# Kullanım: TEAM=Apple takım kimliği sh tools/ios_hazirla.sh
set -e
cd "$(dirname "$0")/.."
# Eklentinin 4.8 dosyası henüz yok, en yakını 4.7.2.
V=$(sed -n 's/^version="\(.*\)"/\1/p' addons/admob/plugin.cfg)
D=addons/admob/ios/bin
if [ ! -f $D/package.gd ]; then
	curl -fsSL -o /tmp/admob_ios.zip "https://github.com/poingstudios/godot-admob-plugin/releases/download/v$V/ios-template-v4.7.2.zip"
	mkdir -p $D && unzip -qo /tmp/admob_ios.zip 'ads/*' package.gd -d $D
fi
cp export_presets.cfg /tmp/presets.$$
trap 'cp /tmp/presets.$$ export_presets.cfg; rm -f /tmp/presets.$$' EXIT
sed -i.bak "s/app_store_team_id=\"\"/app_store_team_id=\"${TEAM:?Apple takım kimliği gerekli}\"/" export_presets.cfg
rm -f export_presets.cfg.bak
mkdir -p build/ios
godot --headless --path . --export-release iOS build/ios/al-sat-usta.ipa
godot --headless --path . --script res://tools/ios_reklam.gd
grep -q PoingGodotAdMobDeps build/ios/al-sat-usta.xcodeproj/project.pbxproj || { echo "Google reklam paketi projeye bağlanmadı"; exit 1; }
