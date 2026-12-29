# Hurdadan Zirveye

Telefon için ikinci el araba alıp satma oyunu (Godot 4.8). İsimler ve metinler özgündür; arabaların kaynakları `models/LISANS.md` dosyasında.

- `scripts/game.gd`: kurallar ve kayıt
- `scripts/data.gd`: arabalar, kusurlar, karakterler, metinler
- `scripts/main.gd`: ekranlar ve dokunma
- `scripts/loading.gd`: açılış ve yüklenme perdesi, ipuçları (görseller `kapak/`, `tools/make_cover.py`; logo, simge ve mağaza kapağı `tools/make_marka.py`, kaynağı `tools/logo_kaynak.png`)
- `scripts/bildir.gd`: "Bize yaz" (hata, öneri, soru): mail oyuncunun kendi uygulamasında hazır açılır, adres `Bildir.MAIL`
- Telefonda MSAA açma (`Kit.aa`): Mali çiplerde hafıza kaçırır, telefonu kilitler. Hafıza ölçümü: `BOOT=1 ... tests/hafiza.tscn`
- `scripts/car.gd`, `scripts/car_meta.gd`: arabaların kurulması (modeller `tools/convert_cars.py` ile hazırlanır)
- `scripts/car_physics.gd`, `scripts/pad.gd`, `scripts/tus.gd`: sürüş fiziği; elle çevrilen direksiyon, kademeli pedallar, P-R-N-D kolu ve yuvarlak düğmeler (resimler `tools/make_kumanda.py` ile çizilir)
- `scripts/cabin.gd`, `scripts/gauge.gd`, `scripts/dash_meta.gd`: kontak, sinyal, silecek, radyo... ve çalışan gösterge paneli (yerini `tools/fit_dash.tscn` hesaplar)
- `scripts/skid.gd`: teker izleri
- `scripts/kit.gd`: model deposu ve açılışta ön yükleme
- `scripts/araba.gdshaderinc`, `paint/metal/camlar.gdshader`: araba boyası, metal ve cam (yansımalar `tools/bake_env.gd` + `tools/make_env.py`)
- `scripts/work.gd`: elle yapılan işler (köpük, su, boya tabancası, far cilası, somun sökme, parça takma)
- `scripts/dials.gd`, `scripts/foam.gd`: göstergeler ve tabanca görüntüsü
- `scripts/world.gd`: garaj, mahalle (zemin yüksekliği, duvarlar, yol tarifi), mezat deposu
- `scripts/city.gd`: satıcılar, park hâlindeki arabalar, trafik, ışıklar, kazalar, yayalar
- `scripts/outside.gd`, `scripts/stick.gd`, `scripts/minimap.gd`: yaya gezme, arabayı yerinde inceleme, bulgular, yüz yüze pazarlık
- `scripts/phone.gd`: ilan sitesi, mesajlaşma, şasi sorgu
- `scripts/human.gd`: insanların yürüme ve konuşma hareketi (modeller `tools/make_people.py` ile üretilir)
- `scripts/visit.gd`: alıcının gelip arabaya bakması, yüz yüze satış
- `scripts/room.gd`: garajın içi (yatak, araba yerleri, alet dolabı)
- `scripts/decor.gd`: garajın büyütme basamağına göre içi, dışı ve tabelası
- `scripts/salon.gd`: garajın binası, açılıp kapanan kepenkler; ışığı `tools/make_garaj.py` ile Blender'da pişirilir (kullanımı dosyanın başında)
- `scripts/cami.gd`: şadırvan, cami içi, abdest ve namaz
- `scripts/venue.gd`: Nazar Bayan Kuaförü ve Züleyha Sare Kafe, dışı ve içi
- `scripts/bonds.gd`: sevgili ve Züleyha Sare ile yakınlık, konuşmalar, lüks araba fırsatları (kurallar)
- `scripts/guide.gd`: yeni oyuncuya tanıtım filmi ve ilk arabayı aldırıp sattıran görevler
- `scripts/kural.gd`: hız levhaları, radar, trafik cezası; `scripts/harita.gd`: büyük harita
- `scripts/story.gd`: büyük hikâye (Yadigâr), Deniz ve Kaç Eder? uygulamasının hikâyesi (seviyeyle açılan bölümler)
- `scripts/social.gd`: kuaför, kafe, yanında yürüyen ve yan koltukta oturan sevgili, buluşma ekranı
- `scripts/places.gd`, `scripts/shop.gd`: yedek parçacı, banka, tamirci, ekspertiz, hurdacı, seviye yolu ve aletlerin 3B hâli
- `scripts/race.gd`: gece yarışı (402 metre, elle vites)
- `scripts/konus.gd`: insanların sesi (telefonun Türkçe seslendirmesi), `scripts/ezan.gd`: ezan, `scripts/adim.gd`: ayak sesleri
- `models/sehir/arka.res`, `tepe.png`: avludaki binaların arka yüzleri ve tepe eteklerinin yüksekliği (`tools/make_arka.gd`, sonra `tools/duzelt_izgara.py`); `tests/engel.tscn` bütün haritada görünmez engel, ters duvar ve gömülen yer arar
- `models/cami/`: caminin içi (`tools/make_mosque_art.js`, sonra `tools/make_mosque.py`). Mağazasız APK için şablona seslendirme izni: `tools/konusma_izni.py`
- `scripts/voice.gd`: motor ve egzoz sesi; her modelin kendi kaydı `audio/motor/m_<ad>_*.wav` (`tools/make_engines.py audio/motor m_`), kornası `audio/korna/<ad>.wav` (`tools/make_kornalar.py`)
- `scripts/fragman.gd`: oyunun başındaki hikâye fragmanı, müziği `audio/fragman.ogg` (`tools/make_fragman_ses.py`)
- `models/uzak.glb`: 34 metreden uzaktaki arabaların tek parça hâli (`tools/make_uzak.py`), `tools/mahalle_import.gd`: şehri içeri alırken parçaları birleştirir ve böler
- `models/sticker/`: sticker desenleri (`tools/make_stickers.py`), `models/sehir/lamba.png`: gece ışıkları (`tools/make_lamps.py`)
- `scripts/kilit.gd`: kayıt dosyalarının kilidi (şifre ve imza)
- `scripts/store.gd`: gerçek para (satın alınan haklar, reklam sıklığı, ödüllü reklam), `scripts/ads.gd`: AdMob, `scripts/billing.gd`: Google Play ve App Store
- `scripts/net.gd`: çok oyunculunun temeli (oyuncu kimliği, mesaj zarfı, arkadaş yarışı kodu)
- `addons/`: AdMob ve Google Play Billing eklentileri (MIT), `addons/magaza`: bunları pakete koyar
- `PARA.md`: gelir planı, `YAYIN.md`: mağazaya koyma ve güncelleme, `COKOYUNCULU.md`: çok oyunculu planı, `../GIZLILIK.md`: gizlilik metni
- `scripts/town_data.gd`: çarpışma ızgarası ve eşya yerleri (`tools/make_town.py` şehirle birlikte üretir)
- `scripts/*.gdshader`: yol, duvar, cam, yaprak, deniz görünümü

## Test
    bash game/tests/hepsi.sh                    # ekran istemeyen bütün testler; GitHub da her değişiklikte bunu çalıştırır (.github/workflows/test.yml)
    godot --headless --path game res://tests/tests.tscn   # PART=kurallar, mezat, dikkatli, dikkatsiz, para
    SHOTS=/klasor sh game/tests/shots.sh        # PART=1..14 ile parçalar aynı anda koşabilir

    godot --headless --path game res://tests/traffic.tscn  # 10 dakikalık trafik: üst üste binme, yoldan çıkma, tıkanma
    godot --headless --path game --fixed-fps 60 res://tests/kural.tscn     # polis, ambulans, radar, ceza (sollama.tscn: yol kapanınca sollama)

    godot --headless --path game res://tests/hiz.tscn      # kurma süreleri ve kare başına işlem
    TUR=6 godot --path game --fixed-fps 60 res://tests/dayan.tscn   # hafıza büyüyor mu, bir karede ne çiziliyor (AYRINTI=1, BOOT=1)
    godot --headless --path game res://tests/fren.tscn     # fren, viraj ve teker izi ölçümü
    godot --headless --path game res://tests/ayak.tscn     # ayaklar yere basıyor mu

## Android
    godot --headless --path game --export-release Android build/al-sat-usta.apk

Bu, reklamsız ve mağazasız deneme APK'sıdır. Reklamlı ve satın almalı paket: `tools/yayin.sh`, iPhone projesi: `tools/ios_hazirla.sh` (bkz. `YAYIN.md`).

`android_key/debug.keystore` yalnızca deneme sürümleri içindir (parola: `android`).
Mağaza sürümü ayrı ve gizli bir anahtarla imzalanmalıdır.

Yazı tipi: Baloo 2, SIL Open Font License (`fonts/OFL.txt`).
