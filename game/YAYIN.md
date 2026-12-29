# Mağazaya koyma ve güncelleme

## Hesap sahibinin yapacakları (kimlik ister, başkası yapamaz)
1. **Google Play geliştirici hesabı** (tek seferlik kayıt ücreti). Yeni kişisel hesapta önce 12 kişiyle, aralıksız 14 gün kapalı test şart.
2. **AdMob hesabı.** Uygulama eklenir; bir "ödüllü" ve bir "geçiş" reklam birimi açılır. Gizlilik mesajı (Avrupa izni) da AdMob'da oluşturulur, yoksa reklam gelmeyebilir.
3. **Play Console'da dokuz ürün** (tek seferlik): `motor`, `yukseltme`, `vitrin`, `hepsi`, `reklamsiz`, `koleksiyon`, `govde`, `efsane`, `arazi`. Kimlikler aynen böyle yazılır, sonradan değişmez.
4. iPhone için **Apple Developer hesabı** (yılda 99 dolar) ve son derleme için Mac ya da bulut Mac.

## Paket çıkarmadan önce koda yazılacaklar
- ~~`scripts/ads.gd` içindeki `REAL`: iki reklam birimi kimliği~~ (Android yazıldı; iPhone boş)
- `scripts/billing.gd` içindeki `KEY`: Play Console > Para kazanma kurulumu > Lisanslama sayfasındaki anahtar. Satın almanın imzası bununla denetlenir
- ~~`project.godot` içindeki `admob/general/android/app_id`~~ (yazıldı)
- `sh tools/yayin.sh`: `build/al-sat-usta.aab`. Kimlikler ya da gizli anahtar eksikse kendisi durur.

Deneme APK'sında (`custom_features="deneme"`) paketler bedava açılıp denenir. Bu özellik Play Store paketine konmaz; `yayin.sh` bunu denetler.

## Güncelleme sözü
Play Store güncellemeyi eski oyunun üstüne kurar ve çoğunlukla yalnız değişen kısmı indirir. Bunun bozulmaması için:
- `com.alsatusta.oyun` paket adı **hiç değişmez**.
- Her sürümde `version/code` bir artar.
- Hep aynı yükleme anahtarı kullanılır. Anahtar dosyası ve parolası depoda değil, hesap sahibinde durur (iki ayrı yerde yedekli). Play Uygulama İmzalama açık bırakılır; yükleme anahtarı kaybolursa Google yenisini kabul eder.
- Yeni kayıt alanı `Game.FRESH` içine eklenir, biçim değişirse `_open` eski kaydı çevirir. `tests/eski/` içindeki gerçek eski kayıtlar her testte açılır; her sürümde o sürümün kaydı buraya eklenir.

Tek istisna: elden gönderilen deneme APK'sı başka anahtarla imzalıdır. Mağaza sürümüne geçerken deneme sürümü bir kere silinir; kayıt "Ayarlar > Kayıt ve gizlilik > Kaydımı kopyala" ile taşınır.

## Kilit
Kayıt (`kayit.json`), paket hakları ve taşınan kayıt kodu `scripts/kilit.gd` ile şifreli ve imzalıdır. `SEED` hiç değişmez. Kilitsiz eski dosya yalnız deneme APK'sında açılır; deneme APK'sı dağıtılmamalı, çünkü orada açılan kayıt kilitli kod olarak mağaza sürümüne taşınabilir. Kilit, oyunun kodunu değiştiren birini durdurmaz; çok oyunculuda para ve sonuç sunucuda tutulmalı.

## Mağaza formları
- Yaş anketi: bahisli yarış durdukça "simüle bahis" işaretlenir. Hedef yaş 13 altı seçilmez.
- Reklam içerir: evet. Uygulama içi satın alma: evet.
- Veri güvenliği: AdMob cihaz kimliği ve reklam etkileşimi toplar; oyun başka veri toplamaz.
- Gizlilik adresi: deponun ana dalındaki `GIZLILIK.md`.
- İletişim e-postası: `Nexvorastudioss@gmail.com` (oyundaki "Bize yaz" ile aynı).

## iPhone
`TEAM=... sh tools/ios_hazirla.sh` Xcode projesini çıkarır (Linux'ta denendi, hatasız çıkıyor; Mac'te derlenmedi). Aynı oyun, aynı reklam kodu. Satın alma için Godot'nun InAppStore eklentisi Mac'te derlenip eklenecek; oyundaki karşılığı `Billing.Apple` yazıldı ama gerçek App Store'da denenmedi. Bugün Xcode 26 ve iOS 26 SDK şart.
