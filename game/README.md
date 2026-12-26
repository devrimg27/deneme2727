# Al Sat Usta

Telefon için ikinci el araba alıp satma oyunu (Godot 4.5.1). İsimler ve metinler özgündür; arabaların kaynakları `models/LISANS.md` dosyasında.

- `scripts/game.gd`: kurallar ve kayıt
- `scripts/data.gd`: arabalar, kusurlar, karakterler, metinler
- `scripts/main.gd`: ekranlar ve dokunma
- `scripts/car.gd`, `scripts/car_meta.gd`: arabaların kurulması (modeller `tools/convert_cars.py` ile hazırlanır)
- `scripts/car_physics.gd`, `scripts/pad.gd`: sürüş fiziği ve dokunmatik direksiyon
- `scripts/work.gd`: elle yapılan işler (köpük, su, boya tabancası, far cilası, somun sökme, parça takma)
- `scripts/dials.gd`, `scripts/foam.gd`: göstergeler ve tabanca görüntüsü
- `scripts/world.gd`: garaj, mahalle (zemin yüksekliği, duvarlar, yol tarifi), mezat deposu
- `scripts/city.gd`: satıcılar, park hâlindeki arabalar, trafik, yayalar
- `scripts/outside.gd`, `scripts/stick.gd`, `scripts/minimap.gd`: yaya gezme, arabayı yerinde inceleme, bulgular, yüz yüze pazarlık
- `scripts/phone.gd`: ilan sitesi, mesajlaşma, şasi sorgu
- `scripts/human.gd`: insanların yürüme ve konuşma hareketi (modeller `tools/make_people.py` ile üretilir)
- `scripts/town_grid.gd`: çarpışma ızgarası (`tools/make_grid.gd` üretir)

## Test
    godot --headless --path game res://tests/tests.tscn   # PART=kurallar, mezat, dikkatli, dikkatsiz
    SHOTS=/klasor sh game/tests/shots.sh        # PART=1..6 ile parçalar aynı anda koşabilir

## Android
    godot --headless --path game --export-release Android build/al-sat-usta.apk

`android_key/debug.keystore` yalnızca deneme sürümleri içindir (parola: `android`).
Mağaza sürümü ayrı ve gizli bir anahtarla imzalanmalıdır.

Yazı tipi: Baloo 2, SIL Open Font License (`fonts/OFL.txt`).
