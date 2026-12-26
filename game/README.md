# Al Sat Usta

Telefon için ikinci el araba alıp satma oyunu (Godot 4.5.1). İsimler, arabalar ve metinler özgündür.

- `scripts/game.gd`: kurallar ve kayıt
- `scripts/data.gd`: arabalar, kusurlar, karakterler, metinler
- `scripts/main.gd`: ekranlar ve dokunma
- `scripts/car.gd`, `scripts/world.gd`: koddan üretilen 3D modeller

## Test
    godot --headless --path game res://tests/tests.tscn
    SHOTS=/klasor sh game/tests/shots.sh

## Android
    godot --headless --path game --export-release Android build/al-sat-usta.apk

`android_key/debug.keystore` yalnızca deneme sürümleri içindir (parola: `android`).
Mağaza sürümü ayrı ve gizli bir anahtarla imzalanmalıdır.

Yazı tipi: Baloo 2, SIL Open Font License (`fonts/OFL.txt`).
