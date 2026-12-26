# Al Sat Usta

Telefon için ikinci el araba alıp satma oyunu (Godot 4.5.1). İsimler ve metinler özgündür; arabaların kaynakları `models/LISANS.md` dosyasında.

- `scripts/game.gd`: kurallar ve kayıt
- `scripts/data.gd`: arabalar, kusurlar, karakterler, metinler
- `scripts/main.gd`: ekranlar ve dokunma
- `scripts/car.gd`, `scripts/car_meta.gd`: arabaların kurulması (modeller `tools/convert_cars.py` ile hazırlanır)
- `scripts/car_physics.gd`, `scripts/pad.gd`: sürüş fiziği ve dokunmatik direksiyon
- `scripts/work.gd`: elle yapılan işler (köpük, su, boya tabancası, far cilası, somun sökme, parça takma)
- `scripts/dials.gd`, `scripts/foam.gd`: göstergeler ve tabanca görüntüsü
- `scripts/world.gd`: garaj, sokaklar, sürülebilen mahalle, mezat deposu

## Test
    godot --headless --path game res://tests/tests.tscn
    SHOTS=/klasor sh game/tests/shots.sh        # PART=1..5 ile parçalar aynı anda koşabilir

## Android
    godot --headless --path game --export-release Android build/al-sat-usta.apk

`android_key/debug.keystore` yalnızca deneme sürümleri içindir (parola: `android`).
Mağaza sürümü ayrı ve gizli bir anahtarla imzalanmalıdır.

Yazı tipi: Baloo 2, SIL Open Font License (`fonts/OFL.txt`).
