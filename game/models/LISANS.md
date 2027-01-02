# Modellerin kaynakları

Hepsi CC BY 4.0 (http://creativecommons.org/licenses/by/4.0/). Değişiklikler: marka rozetleri ve plakalar çıkarıldı, dokular küçültüldü,
parçalar birleştirildi, boya oyunun kendi malzemesiyle değiştirildi (`tools/convert_cars.py`), yüzey normalleri yumuşatıldı (`tools/duzelt_normal.py`), cam fitili ve ayna gibi ufak parçalar eklendi (`tools/make_detay.py`).

| Oyundaki ad | Kaynak | Yapan |
|---|---|---|
| firtina | "130" https://sketchfab.com/3d-models/130-d9485f5360224e9dbaafd24b2eec0f1a | mononofu (https://sketchfab.com/guest248) |
| cekirge | "Ukrainer '79" https://sketchfab.com/3d-models/ukrainer-79-low-poly-model-7129af29b710479ca62cd5376fbc4aa4 | Daniel Zhabotinsky (https://sketchfab.com/DanielZhabotinsky) |
| poyraz | "Milano '95" https://sketchfab.com/3d-models/milano-95-low-poly-model-122a22d210234596ad23623588d0d166 | Daniel Zhabotinsky |
| yoruk | "Fairheaven LT '80" https://sketchfab.com/3d-models/fairheaven-lt-80-low-poly-model-e2678da920cc4be68dbc193727919ffb | Daniel Zhabotinsky |
| lodos | "Kiri '10" https://sketchfab.com/3d-models/kiri-10-low-poly-model-7fd6e15785fa4aa9bfd6e31eb7c97ba6 | Daniel Zhabotinsky |
| kervan | "LCT 3000 '07" https://sketchfab.com/3d-models/lct-3000-07-low-poly-model-3be03b6a43aa41898c9ca806b8787052 | Daniel Zhabotinsky |
| fistik, ruzgar, yayla, karayel, kafile, atmaca, bozkir, kasirga, keci, doruk, minibus, akbaba, makam ambulans (minibus kasasından, `tools/make_ambulans.py`) | "Generic passenger car pack" https://sketchfab.com/3d-models/generic-passenger-car-pack-20f9af9b8a404d5cb022ac6fe87f21f5 | Comrade1280 (https://sketchfab.com/comrade1280) |
| simsek | "Car Concept" https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept (logolar çıkarıldı, `tools/car_concept.py`) | Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH |
| garaj | "Garage" https://sketchfab.com/3d-models/garage-c7a6f6ac23ba4f90abf778ffeb44b7a9 | EugeneUA (https://sketchfab.com/EugeneUA) |

`insan/`: Microsoft Rocketbox Avatar Library (https://github.com/microsoft/Microsoft-Rocketbox), MIT. Kumaş renkleri ve dokular değiştirildi, çokgenler azaltıldı (`tools/make_people.py`). Aynı yerden alınan hareketler de MIT.

> MIT License. Copyright (c) Microsoft Corporation.
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Polis ve ambulans giydirmesi, trafik levhaları bu oyun için çizildi (`tools/make_trafik.py`).

`duvar.png` ve `duvar2.png` (duvar resimleri) oyunun sahibinin ChatGPT ile yaptırdığı resimlerden ayrıldı (`tools/make_duvar.py`, `tools/make_duvar2.py`).

Yön tabelaları, yaya geçidi ve kasis levhaları bu oyun için çizildi (`tools/make_yon.py`); yazı tipi DejaVu Sans Bold (serbest lisans).

CC0 (atıf gerekmez): `mekan/` içindeki kafe ve kuaför eşyaları Poly Haven'dan (`tools/make_interior.py`), dükkân yansımaları (`../env/`) Poly Haven small_hangar_01, çim dokusu ambientCG Grass004 (https://ambientcg.com), gece göğü Poly Haven kloppenheim_02; son ikisi `petroulacl/fps-buildings-env-kit` derlemesinden alındı. `sehir/`, `doku/` ve `../env/` içindeki yüzey dokuları, sokak eşyaları, ağaç kabuğu, ağaç yaprakları (island_tree_02, `tools/make_yaprak.py`) ve gökyüzü Poly Haven'dan (https://polyhaven.com). Binalar, yollar ve tabelalar bu proje için üretildi (`tools/make_town.py`, `tools/make_town_art.py`, `tools/make_props.py`, `tools/make_trees.py`); tabelalardaki adlar hayalîdir.

Sürüş takımı (`../ui/` direksiyon, pedallar, vites, el freni) oyun sahibinin yaptırdığı resimden (`tools/takim_kaynak.png`) kesildi (`tools/make_takim.py`). Mağaza resimleri (`../ui/paket/`) oyunun kendi arabalarından ve bu proje için çizilen motor ve parçalardan hazırlandı (`tools/paket.gd`, `tools/make_paket.py`, `tools/make_paket_parca.py`).

Yüklenme görselleri (`../kapak/`, `tools/make_cover.py`) oyunun kendi arabalarıyla çizildi; arka planları Poly Haven'ın autoshop_01, auto_service, cobblestone_street_night, camdeboo_road ve cedar_bridge_sunset_1 çevreleri (CC0). Logo ve simge oyun sahibinin ChatGPT ile yaptırdığı resimden (`tools/logo_kaynak.png`) hazırlandı (`tools/make_marka.py`). Dükkân rafları (`tools/make_shelves.py`) ve pencereler (`tools/make_windows.py`) bu proje için çizildi. Yoldaki rögar kapağı ve çatlaklar Poly Haven water_manhole_cover ve worn_cracked_plaster ürünlerinden (CC0).

Sürüş modeli (`scripts/car_physics.gd`), Marco Monster'ın "Car Physics for Games" yazısını ve spacejack/carphysics2d (MIT) çalışmasını temel alır.

Garajların içi ve dışı (`tools/make_garaj.py`, `../env/kapi_*.jpg` ve `../env/salon_*` onun çizdiği görüntüler), kafe ve kuaför (`scripts/venue.gd`; vitrin resimleri `tools/vitrin.gd`), cami, abdest ve namaz hareketleri (`scripts/decor.gd`, `scripts/cami.gd`), jantlar, lastikler, sürüş kumandası sesleri ve radyo ezgileri bu proje için üretildi (`tools/carlib.py`, `tools/make_sounds.py`).

Motor ve egzoz sesleri (`audio/motor/`, `tools/make_engines.py`), kornalar (`audio/korna/`, `tools/make_kornalar.py`), fragmanın müziği (`audio/fragman.ogg`, `tools/make_fragman_ses.py`), sticker desenleri (`models/sticker/`, `tools/make_stickers.py`) ve gece ışık haritası (`tools/make_lamps.py`) bu proje için hesapla üretildi; dışarıdan kayıt ya da resim kullanılmadı.

Reklam ve satın alma eklentileri: `addons/admob` (godot-admob-plugin 5.1.0, Poing Studios, MIT) ve `addons/GodotGooglePlayBilling` (3.3.0, Godot topluluğu, MIT). Lisans metinleri klasörlerinde.

`toros.glb`: "Renault 12 model" - malawicasa, CC-BY 4.0 (https://creativecommons.org/licenses/by/4.0/), https://sketchfab.com/3d-models/renault-12-model-2214c85933f3494eafbdebffc3a5ea4c. Değiştirildi: rozetler atıldı, farlar, içi, kapı araları ve modifiye parçaları yeniden çizildi (`tools/make_yerli.py`).

`sahin.glb`, `serce.glb`, `yirtici.glb`, `yaban.glb`, `kartalkaya.glb`, `zirve.glb` ve bütün `kit_*.glb` parçaları bu proje için sıfırdan çizildi (`tools/make_yerli.py`, `tools/make_arazi.py`, `tools/make_kits.py`); hazır model kullanılmadı, marka adı ve amblemi yoktur. `garaj/` içindeki eşyalar ve yüzeyler Poly Haven'dan (CC0, https://polyhaven.com, `tools/make_garaj.py`): Barrel_01, adjustable_wrench, barrel_03, bench_vice_01, boombox, cardboard_box_01, cement_bag, combination_wrench, cross_pein_hammer, drill_press_01, exterior_aircon_unit, garden_hose_wall_mounted_01, hand_truck, handsaw_wood, hanging_industrial_lamp, korean_fire_extinguisher_01, lubricant_spray, metal_jerrycan_green, metal_office_desk, metal_stool_01, metal_tool_chest, metal_toolbox, metal_trash_can, oil_tin, old_military_compressor, old_tyre, pipe_wrench, plastic_broom, plastic_crate_01, plastic_monobloc_chair_01, pliers, portable_welding_cart, power_box_01, rusted_wheel_rim_01, screwdriver, security_camera_01, small_lpg_tank, sofa_03, spray_paint_bottles, steel_frame_shelves_03, tool_cart, trashbag, utility_box_01, vintage_day_bed, wall_clock, wooden_crate_01, wooden_ladder, wooden_stool_01, worn_metal_rack; yüzeyler damaged_plaster, painted_plaster_wall, red_brick_plaster_patch_02, whitewashed_brick, concrete_layers_02, concrete_floor_damaged_01, garage_floor, hangar_concrete_floor, rusty_corrugated_iron, corrugated_iron_02, rough_wood, rusted_shutter, painted_metal_shutter. Kepenk sesi (`../audio/kepenk.wav`, `tools/make_kepenk.py`) hesapla üretildi.

Düğün salonu, ev (`ic/dugun`, `ic/ev`, `tools/make_mekan.py`), gelinlik, damatlık (`tools/make_dugun.py`), gardırop parçaları (`insan/giysi_*`, `tools/make_kiyafet.py`): insanların bedeni ve kumaşların çoğu Microsoft Rocketbox (MIT) kaynaklıdır, etek, duvak, ferace, pardösü, başörtüsü bağlanışları ve kostümler bu proje için çizildi. Beşik ve bebek `tools/make_besik.py` ile, düğün ezgileri `tools/make_dugun_ses.py` ile bu proje için üretildi. Evin ve salonun eşyaları ile pencereden görünen deniz (`../env/deniz.jpg`, illovo_beach_balcony) Poly Haven (CC0).

Cami (`cami/`, dışı `sehir/mahalle.glb` içinde): yapı, çini, halı, kubbe süslemesi, vitray ve ahşap desenleri bu proje için çizildi (`tools/make_mosque.py`, `tools/make_mosque_art.js`). Mermer ve yün dokusu Poly Haven marble_01 ve dirty_carpet (CC0). Yazılar Amiri yazı tipiyle dizildi (The Amiri Project Authors, SIL OFL 1.1); yazı tipi oyuna konmadı.

Kilise (`kilise/`, dışı `sehir/mahalle.glb` içinde): yapı, ikonalar, vitray, mozaik, oyma ve süslemeler bu proje için çizildi, ışığı bu projede pişirildi (`tools/make_kilise.py`, `tools/make_kilise_art.js`). Mermer ve ahşap dokusu Poly Haven (CC0). Çan sesi (`../audio/can.wav`) kayıt değildir, `tools/make_can.py` ile hesaplanarak üretildi.

Hurdalıktaki ezilmiş araba yığınları (`hurda/yigin.glb`): oyundaki arabaların hafif hâllerinden `tools/make_yigin.py` ile üretildi; kaynak modellerin sahipleri ve lisansları bu dosyadaki araba listesindedir.

Ezan (`../audio/ezan.ogg`): "mardin_ezan" - emrahddd, CC0, https://freesound.org/s/168652/. Ayak sesleri (`../audio/adim/`): kaldırım "Walking on pavement" - JohnsonBrandEditing (https://freesound.org/s/244310/), garaj ve asfalt "Footsteps in a Garage", "Footsteps on Asphalt" - tonu.muzic (https://freesound.org/s/877221/, https://freesound.org/s/877223/), çim Kenney Impact Sounds (https://kenney.nl). Hepsi CC0; adımlar tek tek kesildi.

Kaza sesleri (`../audio/kaza1..3.wav`): "Car Crash" - squareal (https://freesound.org/s/237375/), "Car Crash (with Glass)" - magnuswaker (https://freesound.org/s/592388/), "S37-34 Big auto car crash with glass" - craigsmith (https://freesound.org/s/675901/). Hepsi CC0; kısaltıldı.

Trafikteki hafif arabalar (`*_s.glb`), hafif jantlar (`jant_*_s.glb`) ve bazı sokak eşyaları özgün modellerin üçgeni azaltılmış hâlidir (`tools/make_sade.py`); lisansları özgün modelle aynıdır. Kıyafet haritası (`insan/oyuncu_maske.png`, `tools/make_maske.py`), şapkalar, gözlükler ve neon bu proje için çizildi.

Pişmiş ışıklı içler (`ic/`, `../env/mekan_*`: banka, kafe, kuaför, yedek parçacı, galeri, tamirhane, ekspertiz, hurda ambarı, oto yıkama, market; `tools/make_mekan.py`) ile benzinlik sahası ve hurdalık avlusu (`garaj/cephe_3`, `garaj/cephe_4`, `tools/make_istasyon.py`) bu proje için kuruldu ve ışığı bu projede pişirildi; içlerindeki hazır eşya ve yüzey fotoğrafları Poly Haven'dan (CC0, adları bu iki dosyada `put` satırlarında yazar). Tabelalar, kutu ve afiş resimleri uydurma markalarla bu proje için çizildi.

Dükkân içleri (`sehir/dukkan.jpg`, `tools/make_dukkan.py`) bu proje için çizildi; içindeki eşyaların bir kısmı Poly Haven modelleridir (CC0). Açılan kapı, kaput, bagaj ve motorlar (`acik/`, `tools/make_kapak.py`) yukarıdaki araba modellerinin kesilmiş hâlidir, lisansları özgün modelle aynıdır; motor ve bagaj içleri bu proje için çizildi.

Duvar kirleri (`sehir/leke.jpg`, `tools/make_leke.py`): ambientCG Leaking001, 003, 004, 005, 007, 008, 009 (https://ambientcg.com, CC0). Duvar afişleri ve yazılar (`sehir/afis.png`, `tools/make_afis.py`) bu proje için çizildi; adlar ve numaralar hayalîdir.

Konuşmalar (`../audio/ses/`): VoxCPM2 (openbmb/VoxCPM2, Apache-2.0) ile üretildi (`tools/ses_listesi.gd`, `tools/seslendir.py`, `tools/ses_denetle.py`). Sesler yazılı tariften ("altmış yaşında, tok sesli usta" gibi) üretilmiştir, gerçek bir kişinin sesi örnek alınmadı.

Çevre sesleri (`../audio/ortam/`), hepsi CC0, kısaltılıp döngü yapıldı, freesound.org: kafe "Bustling Cafe Ambience" - Talitha5 (509950), gece böceği "Night_crickets_Loopable" - 2887679652 (167304), kuş "Birds" - SomeoneCool15 (423766), şehir "Background traffic noise" - Froey_ (700948), taşlama "Angle Grinder On Metal (2)" - shelbyshark (501172), çekiç "Hammer On Metal Fence" - Gammelsmurfen778 (474005), köpek "Distant Dogs" - IENBA (820267), yağmur "Slowly Raining Loop" - unfa (177479), sağanak "Heavy Rain and gutter" - barkenov (640651), araba tavanında yağmur "Ambiance_Rain_Inside_Car_Close_Roof_Loop" - Nox_Sound (535870), gök gürültüsü "Thunder 08" - Emulius (744723) ve "distant thunder1" - soundman9826 (193333), kar rüzgârı "Wind__Artic__Cold" - cobratronik (117136), havalı tabanca "Impact wrench in the open air" - jacekksiazek (397932).

Yayla dağı, yolu ve köyü (`sehir/dag*`, `sehir/ladin*.glb`, `tools/make_dag.py`) bu proje için kuruldu; yüzey fotoğrafları Poly Haven'dan (https://polyhaven.com, CC0): forrest_ground_01, forest_ground_04, rock_face_03, rustic_stone_wall_02, weathered_brown_planks, wood_plank_wall, roof_slates_02. Zincir sesi (`../audio/zincir.wav`) bu projede üretildi.

Ambulans sireni (`../audio/loop_siren.wav`, `tools/make_siren.py`): "Wail and Yelp" - WBJB1, freesound.org 223824, CC0; kısaltıldı, hoparlör ve sokak yankısı eklendi, döngü yapıldı.

Araç dövmeleri (`sticker/dovmeler.png`, `sticker/dovme_menu.png`, `tools/make_dovme.js`): game-icons.net (Lorc, Delapouite, Skoll, Sbed ve öteki çizerler), CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), https://github.com/game-icons/icons; 24 çizim tek resimde birleştirildi, kenarları uzaklık alanına çevrildi.

Telefon ve harita simgeleri (`ikon.png`, `tools/make_ikon.py`): Fluent Emoji, Copyright (c) Microsoft Corporation, MIT lisansı, https://github.com/microsoft/fluentui-emoji; npm paketi @lobehub/fluent-emoji-3d 1.1.0'dan 71 simge seçilip tek resimde birleştirildi.

Sokak ağaçları (`sehir/agac.glb`, `agac2.glb`, `agac_u.glb`) ve yaprak öbekleri (`sehir/yaprak.png`): Poly Haven "tree_small_02" (CC0, https://polyhaven.com/a/tree_small_02) modelinden `tools/make_agac.py` ile sadeleştirildi.

Yol yamaları (`sehir/yuzey.jpg` 16. katman): `tools/yol_yamasi.py`.

Park etmiş motosiklet (`sehir/motor.glb`) ve scooter (`sehir/skuter.glb`, kırmızısı `skuter2.jpg`): Mint ücretsiz modelleri (CC0, https://mint.gg/free-cc0-3d-models), `tools/make_motor.py` ile sadeleştirildi.
